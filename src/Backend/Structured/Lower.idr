module Backend.Structured.Lower

import Backend.Structured
import Compiler.ANF
import Control.Monad.State
import Core.TT
import Data.List
import Data.Vect

%default covering

export
input_name : String -> Name
input_name leaf = NS (mkNamespace "StructuredInput") (UN (Basic leaf))

-- A span is never represented as a word, even on a 32-bit target.
data Argument = Input | Scalar Value

Environment : Type
Environment = List (Int, Argument)

Definitions : Type
Definitions = List (Name, Administrative_Normal_Form_Definition)

Build : Type -> Type
Build = StateT Int (Either String)

reject : String -> Build a
reject message = lift (Left message)

-- Stop expanding direct calls before exceeding either target's frame.
fresh : Build Value
fresh = do
  index <- get
  when (index >= 1020) (reject "structured workspace exhausted")
  put (index + 1)
  pure (Local index)

argument : Environment -> Administrative_Normal_Form_Variable -> Build Argument
argument environment (Administrative_Normal_Form_Local_Variable index) =
  case lookup index environment of
    Just value => pure value
    Nothing => reject ("unknown local " ++ show index)
argument _ _ = reject "erased argument"

scalar : Environment -> Administrative_Normal_Form_Variable -> Build Value
scalar environment variable = do
  Scalar value <- argument environment variable
    | Input => reject "input span used as a word"
  pure value

-- Bool tags are Bits8 and the primitive comparison before intToBool
-- yields machine Int 0 or 1. No general machine Int arithmetic is allowed.
literal : Constant -> Build Value
literal (B32 value) = pure (Literal (cast value))
literal (B8 value) = pure (Literal (cast value))
literal (I 0) = pure 0
literal (I 1) = pure 1
literal other = reject ("unsupported literal " ++ show other)

-- Move unsigned order onto the signed word order used by the emitters.
ordered : Binary -> Value -> Value -> Value
ordered operation left right =
  Combine operation (left + 2147483648) (right + 2147483648)

binary : PrimFn 2 -> Build (Value -> Value -> Value)
binary (Add Bits32Type) = pure (Combine Plus)
binary (Sub Bits32Type) = pure (Combine Minus)
binary (Mul Bits32Type) = pure (Combine Times)
binary (BAnd Bits32Type) = pure (Combine Both)
binary (BOr Bits32Type) = pure (Combine EitherBits)
binary (EQ Bits32Type) = pure (Combine Same)
binary (LT Bits32Type) = pure (ordered Below)
binary (LTE Bits32Type) = pure (ordered AtMost)
binary (GT Bits32Type) = pure (ordered Above)
binary (GTE Bits32Type) = pure (ordered AtLeast)
binary other = reject ("unsupported binary operation " ++ show other)

-- A variable is either the unique input or an already evaluated word.
-- Snapshot every word before updating any loop parameter, including
-- when two arguments exchange positions.
snapshot : Argument -> Build (Argument, List Step)
snapshot Input = pure (Input, [])
snapshot (Scalar value) = do
  slot <- fresh
  pure (Scalar slot, [SetLocal slot value])

assign : (Argument, Argument) -> Build (List Step)
assign (Input, Input) = pure []
assign (Scalar destination, Scalar value) = pure [SetLocal destination value]
assign _ = reject "tail call changes the representation of a parameter"

record FunctionScope where
  constructor InFunction
  current : Name
  callers : List Name
  formals : List Argument
  running : Maybe Value

-- A let right-hand side never inherits the tail position of its body.
tail_call : Name -> Administrative_Normal_Form -> Bool
tail_call name (Administrative_Normal_Form_Named_Function_Application _ Nothing called _) =
  name == called
tail_call name (Administrative_Normal_Form_Binding _ _ _ body) = tail_call name body
tail_call name (Administrative_Normal_Form_Constant_Case _ _ alternatives fallback) =
  any (\(Make_Administrative_Normal_Form_Constant_Alternative _ body) => tail_call name body) alternatives ||
  maybe False (tail_call name) fallback
tail_call _ _ = False

repeat_loop : FunctionScope -> Bool -> List Argument -> Build (List Step)
repeat_loop scope tail_position arguments = do
  unless (tail_position && isJust scope.running) (reject "non-tail recursion")
  unless (length arguments == length scope.formals) (reject "tail call arity")
  copies <- traverse snapshot arguments
  moves <- traverse assign (zip scope.formals (map fst copies))
  pure (concatMap snd copies ++ concat moves)

mutual
  -- Each invocation gets its own lexical environment. Only a self tail
  -- call reuses the existing slots and becomes a back edge.
  invoke : Definitions -> List Name -> Name -> List Argument -> Value -> Build (List Step)
  invoke definitions callers name arguments destination = do
    when (elem name callers) (reject ("mutual recursion through " ++ show name))
    Just (Make_Administrative_Normal_Form_Function indices body) <- pure (lookup name definitions)
      | _ => reject ("missing function body for " ++ show name)
    unless (length indices == length arguments) (reject ("arity of " ++ show name))
    if tail_call name body
      then do
        copies <- traverse snapshot arguments
        running <- fresh
        let formals = map fst copies
        let scope = InFunction name callers formals (Just running)
        steps <- lower definitions scope (zip indices formals) True destination body
        pure (concatMap snd copies ++ [SetLocal running 1, While running steps])
      else lower definitions (InFunction name callers arguments Nothing)
                 (zip indices arguments) True destination body

  lower : Definitions -> FunctionScope -> Environment -> Bool -> Value ->
          Administrative_Normal_Form -> Build (List Step)
  lower definitions scope environment tail_position destination expression = do
    let stop : List Step = case scope.running of
                 Just flag => if tail_position then [SetLocal flag 0] else []
                 Nothing => []
    let store : Value -> Build (List Step) = \value => pure (SetLocal destination value :: stop)
    case expression of
      Administrative_Normal_Form_Variable_Expression _ variable =>
        store !(scalar environment variable)
      Administrative_Normal_Form_Primitive_Value _ constant =>
        store !(literal constant)
      Administrative_Normal_Form_Primitive_Operation _ Nothing operation [left, right] => do
        combine <- binary operation
        store (combine !(scalar environment left) !(scalar environment right))
      Administrative_Normal_Form_External_Primitive _ Nothing name [span, index] => do
        unless (name == input_name "read_byte") (reject ("unsupported external " ++ show name))
        Input <- argument environment span
          | _ => reject "read_byte requires the input span"
        store (ByteAt InputBytes !(scalar environment index))
      Administrative_Normal_Form_Binding _ index (Administrative_Normal_Form_Variable_Expression _ variable) body => do
        value <- argument environment variable
        lower definitions scope ((index, value) :: environment) tail_position destination body
      Administrative_Normal_Form_Binding _ index value body => do
        slot <- fresh
        first <- lower definitions scope environment False slot value
        rest <- lower definitions scope ((index, Scalar slot) :: environment) tail_position destination body
        pure (first ++ rest)
      Administrative_Normal_Form_Named_Function_Application _ Nothing name variables => do
        arguments <- traverse (argument environment) variables
        if name == scope.current
          then repeat_loop scope tail_position arguments
          else do
            steps <- invoke definitions (scope.current :: scope.callers) name arguments destination
            pure (steps ++ stop)
      Administrative_Normal_Form_Constant_Case _ variable alternatives fallback => do
        test <- scalar environment variable
        let branch = lower definitions scope environment tail_position destination
        other <- case fallback of
                   Just body => branch body
                   Nothing => pure [Require 0]
        alternatives_for branch test alternatives other
      _ => reject ("unsupported expression in " ++ show scope.current ++ ": " ++ show expression)

  alternatives_for : (Administrative_Normal_Form -> Build (List Step)) ->
                     Value -> List Administrative_Normal_Form_Constant_Alternative ->
                     List Step -> Build (List Step)
  alternatives_for branch test [] fallback = pure fallback
  alternatives_for branch test
      (Make_Administrative_Normal_Form_Constant_Alternative constant body :: rest) fallback = do
    match <- literal constant
    yes <- branch body
    no <- alternatives_for branch test rest fallback
    pure [Decide (Combine Same test match) yes no]

export
lower_function : List (Name, Administrative_Normal_Form_Definition) ->
                 Name -> String -> Either String Program
lower_function definitions name symbol = do
  let result = Local 0
  (slots, steps) <- runStateT 1 (invoke definitions [] name [Input] result)
  -- Commit one byte only after all reads and both range checks succeed.
  let finish = [Require (Combine AtLeast result 0), Require (Combine AtMost result 255),
                SetByte 0 result]
  pure (Kernel symbol (Memory 1 slots 0 0) (steps ++ finish) [] [])
