module Backend.ARMThumb.Lower

import Backend.ARMThumb.IR
import Compiler.ANF
import Core.Name
import Core.Name.Namespace
import Core.TT.Primitive
import Core.TT.Term
import Data.Vect

%default covering

private
max_locals : Int
max_locals = 256

private
data RepresentationConstraint
  = HasRepresentation Int Representation
  | SameRepresentation Int Int

private
data RawInstruction
  = RawCopy Int Int
  | RawWordConstant Int Int
  | RawWordBinary WordBinaryOperation Int Int Int
  | RawWordShift WordShiftKind Int Int Int
  | RawPacked PackedOperation Int Int Int
  | RawNarrow Int Int Int
  | RawLoadFloat32 Int Int Int
  | RawFloatBinary FloatBinaryOperation Int Int Int
  | RawFloatUnary FloatUnaryOperation Int Int

private
record BuildState where
  constructor MkBuildState
  bound_variables : List Int
  local_count : Int
  raw_instructions_reversed : List RawInstruction
  constraints : List RepresentationConstraint

private
empty_state : BuildState
empty_state = MkBuildState [] 0 [] []

private
is_ascii_letter : Char -> Bool
is_ascii_letter character =
  (character >= 'A' && character <= 'Z') ||
  (character >= 'a' && character <= 'z')

private
is_ascii_digit : Char -> Bool
is_ascii_digit character =
  character >= '0' && character <= '9'

private
is_symbol_start : Char -> Bool
is_symbol_start character =
  is_ascii_letter character || character == '_'

private
is_symbol_rest : Char -> Bool
is_symbol_rest character =
  is_symbol_start character || is_ascii_digit character

public export
validate_external_symbol : String -> Either String String
validate_external_symbol symbol =
  case unpack symbol of
    [] => Left "An exported ARM symbol cannot be empty"
    first :: rest =>
      if is_symbol_start first && all is_symbol_rest rest
        then Right symbol
        else Left ("Invalid C-compatible ARM symbol `" ++ symbol ++ "`")

private
renderer_name : String -> Name
renderer_name leaf =
  NS (mkNamespace "RendererPrimitives") (UN (Basic leaf))

private
data RendererPrimitive
  = BufferLoad
  | PackedBinary PackedOperation
  | NarrowBytes Representation
  | WordBinaryPrimitive WordBinaryOperation
  | Binary FloatBinaryOperation
  | Unary FloatUnaryOperation

private
renderer_primitive : Name -> Maybe RendererPrimitive
renderer_primitive name =
  if name == renderer_name "load_bytes" then Just (PackedBinary LoadBytes)
  else if name == renderer_name "rounded_mean_bytes" then Just (PackedBinary RoundedMean)
  else if name == renderer_name "add_long_bytes" then Just (PackedBinary AddLongBytes)
  else if name == renderer_name "add_halfwords" then Just (PackedBinary AddHalfwords)
  else if name == renderer_name "subtract_halfwords" then Just (PackedBinary SubtractHalfwords)
  else if name == renderer_name "scale_halfwords" then Just (PackedBinary ScaleHalfwords)
  else if name == renderer_name "add_long_halfwords" then Just (PackedBinary AddLongHalfwords)
  else if name == renderer_name "add_words" then Just (PackedBinary AddWords)
  else if name == renderer_name "subtract_words" then Just (PackedBinary SubtractWords)
  else if name == renderer_name "scale_words" then Just (PackedBinary ScaleWords)
  else if name == renderer_name "round_halfwords_to_bytes" then Just (NarrowBytes Halfwords)
  else if name == renderer_name "round_words_to_bytes" then Just (NarrowBytes Words)
  else if name == renderer_name "word32_multiply_high"
    then Just (WordBinaryPrimitive MultiplyWord32High)
    else if name == renderer_name "word32_add_carry"
      then Just (WordBinaryPrimitive AddWord32Carry)
      else if name == renderer_name "word32_subtract_borrow"
        then Just (WordBinaryPrimitive SubtractWord32Borrow)
    else if name == renderer_name "float32_buffer_load"
    then Just BufferLoad
    else if name == renderer_name "float32_add"
      then Just (Binary AddFloat32)
      else if name == renderer_name "float32_subtract"
        then Just (Binary SubtractFloat32)
        else if name == renderer_name "float32_multiply"
          then Just (Binary MultiplyFloat32)
          else if name == renderer_name "float32_divide"
            then Just (Binary DivideFloat32)
            else if name == renderer_name "float32_negate"
              then Just (Unary NegateFloat32)
              else if name == renderer_name "float32_absolute"
                then Just (Unary AbsoluteFloat32)
                else if name == renderer_name "float32_square_root"
                  then Just (Unary SquareRootFloat32)
                  else Nothing

private
add_constraint : RepresentationConstraint -> BuildState -> BuildState
add_constraint constraint
               (MkBuildState bound next instructions constraints) =
  MkBuildState bound next instructions (constraint :: constraints)

private
add_instruction : RawInstruction -> BuildState -> BuildState
add_instruction instruction
                (MkBuildState bound next instructions constraints) =
  MkBuildState bound next (instruction :: instructions) constraints

private
bind_variable : String -> Int -> BuildState -> Either String BuildState
bind_variable role variable
              (MkBuildState bound next instructions constraints) =
  if elem variable bound
    then
      Left
        (role ++ " v" ++ show variable ++
         " is already defined in this numerical leaf")
    else if next >= max_locals
      then
        Left
          ("The numerical leaf needs more than " ++ show max_locals ++
           " ANF locals")
      else
        Right
          (MkBuildState
            (variable :: bound)
            (next + 1)
            instructions
            constraints)

private
require_bound : String -> Int -> BuildState -> Either String ()
require_bound role variable state =
  if elem variable state.bound_variables
    then Right ()
    else Left (role ++ " reads unbound Administrative_Normal_Form local v" ++ show variable)

private
bind_arguments :
  List Int ->
  List Representation ->
  BuildState ->
  Either String BuildState
bind_arguments [] [] state = Right state
bind_arguments (argument :: rest) (representation :: representations) state = do
  with_argument <- bind_variable "Argument" argument state
  bind_arguments
    rest
    representations
    (add_constraint (HasRepresentation argument representation) with_argument)
bind_arguments variables representations state =
  Left
    ("Source ABI describes " ++ show (length representations) ++
     " arguments, but Administrative_Normal_Form contains " ++ show (length variables))

private
add_copy : Int -> Int -> BuildState -> BuildState
add_copy destination source state =
  add_instruction (RawCopy destination source)
    (add_constraint (SameRepresentation destination source) state)

private
add_word_constant : Int -> Int -> BuildState -> BuildState
add_word_constant destination value state =
  add_instruction (RawWordConstant destination value)
    (add_constraint (HasRepresentation destination Word32) state)

private
add_buffer_load : Int -> Int -> Int -> BuildState -> BuildState
add_buffer_load destination buffer index state =
  add_instruction (RawLoadFloat32 destination buffer index)
    (add_constraint (HasRepresentation destination Float32)
      (add_constraint (HasRepresentation buffer Float32Pointer)
        (add_constraint (HasRepresentation index Word32) state)))

private
add_float_binary :
  FloatBinaryOperation -> Int -> Int -> Int -> BuildState -> BuildState
add_float_binary operation destination left right state =
  add_instruction (RawFloatBinary operation destination left right)
    (add_constraint (HasRepresentation destination Float32)
      (add_constraint (HasRepresentation left Float32)
        (add_constraint (HasRepresentation right Float32) state)))

private
add_float_unary :
  FloatUnaryOperation -> Int -> Int -> BuildState -> BuildState
add_float_unary operation destination value state =
  add_instruction (RawFloatUnary operation destination value)
    (add_constraint (HasRepresentation destination Float32)
      (add_constraint (HasRepresentation value Float32) state))

private
add_word_binary :
  WordBinaryOperation -> Int -> Int -> Int -> BuildState -> BuildState
add_word_binary operation destination left right state =
  add_instruction (RawWordBinary operation destination left right)
    (add_constraint (HasRepresentation destination Word32)
      (add_constraint (HasRepresentation left Word32)
        (add_constraint (HasRepresentation right Word32) state)))

private
lower_word_binary :
  WordBinaryOperation -> Int -> Int -> Int -> BuildState -> Either String BuildState
lower_word_binary operation destination left right state = do
  require_bound "Word left operand" left state
  require_bound "Word right operand" right state
  with_destination <- bind_variable "Word destination" destination state
  Right (add_word_binary operation destination left right with_destination)

private
word_constant_value : Int -> List RawInstruction -> Maybe Int
word_constant_value variable [] = Nothing
word_constant_value variable (RawWordConstant destination value :: rest) =
  if variable == destination then Just value else word_constant_value variable rest
word_constant_value variable (_ :: rest) = word_constant_value variable rest

private
lower_word_shift :
  WordShiftKind -> Int -> Int -> Int -> BuildState -> Either String BuildState
lower_word_shift kind destination source count_variable state = do
  require_bound "Word shift source" source state
  require_bound "Word shift count" count_variable state
  case word_constant_value count_variable state.raw_instructions_reversed of
    Nothing => Left "Word shifts require a constant count from 0 through 31"
    Just count =>
      if count < 0 || count > 31
        then Left "Word shifts require a constant count from 0 through 31"
        else do
          with_destination <- bind_variable "Word shift destination" destination state
          Right (add_instruction (RawWordShift kind destination source count)
            (add_constraint (HasRepresentation destination Word32)
              (add_constraint (HasRepresentation source Word32) with_destination)))

private
lower_external :
  Int -> Name -> List Administrative_Normal_Form_Variable -> BuildState -> Either String BuildState
lower_external destination name arguments state =
  case renderer_primitive name of
    Nothing =>
      Left
        ("Unsupported external primitive `" ++ show name ++
         "`; renderer intrinsics are matched by exact fully qualified name")
    Just (PackedBinary operation) =>
      case arguments of
        [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right] => do
          require_bound "Packed left operand" left state
          require_bound "Packed right operand" right state
          bound <- bind_variable "Packed destination" destination state
          let (first, second, result) = packed_signature operation
          Right (add_instruction (RawPacked operation destination left right)
            (add_constraint (HasRepresentation destination result)
              (add_constraint (HasRepresentation left first)
                (add_constraint (HasRepresentation right second) bound))))
        _ => Left "Packed operation requires two locals"
    Just (NarrowBytes width) =>
      case arguments of
        [Administrative_Normal_Form_Local_Variable source, Administrative_Normal_Form_Local_Variable amount] => do
          require_bound "Narrow source" source state
          require_bound "Narrow shift" amount state
          Just count <- pure (word_constant_value amount state.raw_instructions_reversed)
            | Nothing => Left "Packed narrowing requires a constant shift"
          if valid_narrow_shift width count
            then do
              bound <- bind_variable "Narrow destination" destination state
              Right (add_instruction (RawNarrow destination source count)
                (add_constraint (HasRepresentation destination Bytes)
                  (add_constraint (HasRepresentation source width) bound)))
            else Left ("Invalid packed narrowing shift for " ++ show width ++ ": " ++ show count)
        _ => Left "Packed narrowing requires two locals"
    Just (WordBinaryPrimitive operation) =>
      case arguments of
        [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right] => lower_word_binary operation destination left right state
        _ => Left "Word intrinsic requires two local operands"
    Just BufferLoad =>
      case arguments of
        [Administrative_Normal_Form_Local_Variable buffer, Administrative_Normal_Form_Local_Variable index] => do
          require_bound "Float32 buffer load" buffer state
          require_bound "Float32 buffer index" index state
          with_destination <- bind_variable "Let destination" destination state
          Right (add_buffer_load destination buffer index with_destination)
        _ =>
          Left
            ("Renderer primitive `" ++ show name ++
             "` requires two local operands, got " ++ show arguments)
    Just (Binary operation) =>
      case arguments of
        [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right] => do
          require_bound (show operation ++ " left operand") left state
          require_bound (show operation ++ " right operand") right state
          with_destination <- bind_variable "Let destination" destination state
          Right (add_float_binary operation destination left right with_destination)
        _ =>
          Left
            ("Renderer primitive `" ++ show name ++
             "` requires two local operands, got " ++ show arguments)
    Just (Unary operation) =>
      case arguments of
        [Administrative_Normal_Form_Local_Variable value] => do
          require_bound (show operation ++ " operand") value state
          with_destination <- bind_variable "Let destination" destination state
          Right (add_float_unary operation destination value with_destination)
        _ =>
          Left
            ("Renderer primitive `" ++ show name ++
             "` requires one local operand, got " ++ show arguments)

private
lower_value : Int -> Administrative_Normal_Form -> BuildState -> Either String BuildState
lower_value destination (Administrative_Normal_Form_Variable_Expression _ (Administrative_Normal_Form_Local_Variable source)) state = do
  require_bound "Copy" source state
  with_destination <- bind_variable "Let destination" destination state
  Right (add_copy destination source with_destination)
lower_value destination (Administrative_Normal_Form_Primitive_Value _ (I32 value)) state = do
  with_destination <- bind_variable "Let destination" destination state
  Right (add_word_constant destination (cast value) with_destination)
lower_value destination (Administrative_Normal_Form_Primitive_Value _ (B32 value)) state = do
  with_destination <- bind_variable "Let destination" destination state
  Right (add_word_constant destination (cast value) with_destination)
-- Int32 and Bits32 share these low-word operations, but differ on shift right.
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (Add Int32Type) [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right]) state =
  lower_word_binary AddWord32 destination left right state
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (Sub Int32Type) [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right]) state =
  lower_word_binary SubtractWord32 destination left right state
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (BAnd Int32Type) [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right]) state =
  lower_word_binary AndWord32 destination left right state
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (ShiftR Int32Type) [Administrative_Normal_Form_Local_Variable source, Administrative_Normal_Form_Local_Variable count]) state =
  lower_word_shift ArithmeticRight destination source count state
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (Add Bits32Type) [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right]) state =
  lower_word_binary AddWord32 destination left right state
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (Sub Bits32Type) [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right]) state =
  lower_word_binary SubtractWord32 destination left right state
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (Mul Bits32Type) [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right]) state =
  lower_word_binary MultiplyWord32Low destination left right state
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (BAnd Bits32Type) [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right]) state =
  lower_word_binary AndWord32 destination left right state
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (BOr Bits32Type) [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right]) state =
  lower_word_binary OrWord32 destination left right state
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (BXOr Bits32Type) [Administrative_Normal_Form_Local_Variable left, Administrative_Normal_Form_Local_Variable right]) state =
  lower_word_binary XorWord32 destination left right state
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (ShiftL Bits32Type) [Administrative_Normal_Form_Local_Variable source, Administrative_Normal_Form_Local_Variable count]) state =
  lower_word_shift LogicalLeft destination source count state
lower_value destination (Administrative_Normal_Form_Primitive_Operation _ Nothing (ShiftR Bits32Type) [Administrative_Normal_Form_Local_Variable source, Administrative_Normal_Form_Local_Variable count]) state =
  lower_word_shift LogicalRight destination source count state
lower_value destination (Administrative_Normal_Form_Primitive_Value _ (I value)) state =
  Left
    ("Idriç Int is 64-bit in the pinned compiler; use Int32 in this " ++
     "one-word ARMv7 ABI (got literal " ++ show value ++ ")")
lower_value destination (Administrative_Normal_Form_External_Primitive _ _ name arguments) state =
  lower_external destination name arguments state
lower_value destination expression state =
  Left
    ("Unsupported Administrative_Normal_Form value in the runtime-free numerical subset: " ++
     show expression)

private
lower_assignment : Int -> Administrative_Normal_Form -> BuildState -> Either String BuildState
lower_assignment destination (Administrative_Normal_Form_Binding _ nested_destination nested_value body) state = do
  after_nested <- lower_assignment nested_destination nested_value state
  lower_assignment destination body after_nested
lower_assignment destination value state = lower_value destination value state

private
fresh_variable_from : Int -> List Int -> Int
fresh_variable_from candidate used =
  if elem candidate used then fresh_variable_from (candidate + 1) used else candidate

private
collect_tail : Administrative_Normal_Form -> BuildState -> Either String (BuildState, Int)
collect_tail (Administrative_Normal_Form_Binding _ destination value body) state = do
  after_value <- lower_assignment destination value state
  collect_tail body after_value
collect_tail (Administrative_Normal_Form_Variable_Expression _ (Administrative_Normal_Form_Local_Variable result)) state = do
  require_bound "Return" result state
  Right (state, result)
collect_tail expression state = do
  let result = fresh_variable_from 0 state.bound_variables
  after_value <- lower_value result expression state
  Right (after_value, result)

private
relations : Int -> List RepresentationConstraint -> (List Int, List Representation)
relations variable [] = ([], [])
relations variable (HasRepresentation constrained representation :: rest) =
  let (neighbours, representations) = relations variable rest in
    if variable == constrained
      then (neighbours, representation :: representations)
      else (neighbours, representations)
relations variable (SameRepresentation left right :: rest) =
  let (neighbours, representations) = relations variable rest in
    if variable == left
      then (right :: neighbours, representations)
      else if variable == right
        then (left :: neighbours, representations)
        else (neighbours, representations)

private
insert_representation : Representation -> List Representation -> List Representation
insert_representation representation representations =
  if elem representation representations then representations
  else representation :: representations

private
insert_representations : List Representation -> List Representation -> List Representation
insert_representations [] accumulated = accumulated
insert_representations (representation :: rest) accumulated =
  insert_representations rest (insert_representation representation accumulated)

private
walk_constraints :
  List RepresentationConstraint -> List Int -> List Int ->
  List Representation -> List Representation
walk_constraints constraints [] visited found = found
walk_constraints constraints (variable :: pending) visited found =
  if elem variable visited
    then walk_constraints constraints pending visited found
    else
      let (neighbours, direct) = relations variable constraints
          found_now = insert_representations direct found
      in walk_constraints constraints (neighbours ++ pending)
           (variable :: visited) found_now

private
infer_representation :
  List RepresentationConstraint -> Int -> Either String Representation
infer_representation constraints variable =
  case walk_constraints constraints [variable] [] [] of
    [] => Left ("No unboxed representation can be inferred for Administrative_Normal_Form local v" ++ show variable)
    [representation] => Right representation
    representations =>
      Left
        ("Administrative_Normal_Form local v" ++ show variable ++
         " has conflicting representations: " ++ show representations)

private
find_slot : Int -> List (Int, Int) -> Either String Int
find_slot variable [] = Left ("Internal error: no dense frame slot for v" ++ show variable)
find_slot variable ((candidate, slot) :: rest) =
  if variable == candidate then Right slot else find_slot variable rest

private
resolve_local :
  List (Int, Int) -> List RepresentationConstraint -> Int -> Either String Local
resolve_local slots constraints variable = do
  slot <- find_slot variable slots
  representation <- infer_representation constraints variable
  Right (MkLocal variable slot representation)

private
expect_representation : String -> Representation -> Local -> Either String ()
expect_representation role expected local =
  if local.representation == expected
    then Right ()
    else
      Left
        (role ++ " expected " ++ show expected ++
         ", but " ++ show local ++ " has " ++ show local.representation)

private
resolve_instruction :
  List (Int, Int) -> List RepresentationConstraint -> RawInstruction ->
  Either String Instruction
resolve_instruction slots constraints (RawCopy destination source) = do
  destination_local <- resolve_local slots constraints destination
  source_local <- resolve_local slots constraints source
  if destination_local.representation == source_local.representation
    then Right (Copy destination_local source_local)
    else Left "Internal error: copy representation constraint was not solved"
resolve_instruction slots constraints (RawWordConstant destination value) = do
  destination_local <- resolve_local slots constraints destination
  expect_representation "Word constant" Word32 destination_local
  Right (WordConstant destination_local value)
resolve_instruction slots constraints (RawWordBinary operation destination left right) = do
  destination_local <- resolve_local slots constraints destination
  left_local <- resolve_local slots constraints left
  right_local <- resolve_local slots constraints right
  expect_representation "Word binary result" Word32 destination_local
  expect_representation "Word binary left operand" Word32 left_local
  expect_representation "Word binary right operand" Word32 right_local
  Right (WordBinary operation destination_local left_local right_local)
resolve_instruction slots constraints (RawWordShift kind destination source count) = do
  destination_local <- resolve_local slots constraints destination
  source_local <- resolve_local slots constraints source
  expect_representation "Word shift result" Word32 destination_local
  expect_representation "Word shift source" Word32 source_local
  Right (WordShift kind destination_local source_local count)
resolve_instruction slots constraints (RawPacked operation destination left right) = do
  result <- resolve_local slots constraints destination
  first <- resolve_local slots constraints left
  second <- resolve_local slots constraints right
  Right (Packed operation result first second)
resolve_instruction slots constraints (RawNarrow destination source count) = do
  result <- resolve_local slots constraints destination
  value <- resolve_local slots constraints source
  Right (Narrow result value count)
resolve_instruction slots constraints (RawLoadFloat32 destination buffer index) = do
  destination_local <- resolve_local slots constraints destination
  buffer_local <- resolve_local slots constraints buffer
  index_local <- resolve_local slots constraints index
  expect_representation "Buffer load result" Float32 destination_local
  expect_representation "Buffer load pointer" Float32Pointer buffer_local
  expect_representation "Buffer load index" Word32 index_local
  Right (LoadFloat32 destination_local buffer_local index_local)
resolve_instruction slots constraints (RawFloatBinary operation destination left right) = do
  destination_local <- resolve_local slots constraints destination
  left_local <- resolve_local slots constraints left
  right_local <- resolve_local slots constraints right
  expect_representation "Float binary result" Float32 destination_local
  expect_representation "Float binary left operand" Float32 left_local
  expect_representation "Float binary right operand" Float32 right_local
  Right (FloatBinary operation destination_local left_local right_local)
resolve_instruction slots constraints (RawFloatUnary operation destination value) = do
  destination_local <- resolve_local slots constraints destination
  value_local <- resolve_local slots constraints value
  expect_representation "Float unary result" Float32 destination_local
  expect_representation "Float unary operand" Float32 value_local
  Right (FloatUnary operation destination_local value_local)

private
resolve_instructions :
  List (Int, Int) -> List RepresentationConstraint -> List RawInstruction ->
  Either String (List Instruction)
resolve_instructions slots constraints [] = Right []
resolve_instructions slots constraints (instruction :: rest) = do
  resolved <- resolve_instruction slots constraints instruction
  more <- resolve_instructions slots constraints rest
  Right (resolved :: more)

private
resolve_locals :
  List (Int, Int) -> List RepresentationConstraint -> List Int ->
  Either String (List Local)
resolve_locals slots constraints [] = Right []
resolve_locals slots constraints (variable :: rest) = do
  local <- resolve_local slots constraints variable
  more <- resolve_locals slots constraints rest
  Right (local :: more)

private
aligned_frame_bytes : Int -> Int
aligned_frame_bytes slots =
  let bytes = slots * 4 in
    if bytes <= 8 then 8
    else if bytes `mod` 8 == 0 then bytes else bytes + 4

-- Copies can inherit their width from a later constraint. Lay out the
-- frame after solving widths, in the original ANF binding order.
private
layout_homes : List RepresentationConstraint -> List Int -> Int ->
               Either String (List (Int, Int), Int)
layout_homes constraints [] next = Right ([], next)
layout_homes constraints (variable :: rest) next = do
  width <- infer_representation constraints variable
  (homes, limit) <- layout_homes constraints rest (next + home_words width)
  Right ((variable, next) :: homes, limit)

private
resolve_function :
  String -> List Int -> Int -> Representation -> BuildState ->
  Either String LeafFunction
resolve_function symbol argument_variables result_variable result_representation state = do
  (homes, limit) <- layout_homes state.constraints (reverse state.bound_variables) 0
  arguments <- resolve_locals homes state.constraints argument_variables
  instructions <-
    resolve_instructions homes state.constraints
      (reverse state.raw_instructions_reversed)
  result <- resolve_local homes state.constraints result_variable
  expect_representation "Function result" result_representation result
  Right
    (MkLeafFunction symbol arguments instructions result
      (aligned_frame_bytes limit))

||| Validate and lower one exported Administrative_Normal_Form function into representation-tagged IR.
public export
lower_leaf :
  String -> List Representation -> Representation -> Administrative_Normal_Form_Definition ->
  Either String LeafFunction
lower_leaf requested_symbol argument_representations result_representation
           (Make_Administrative_Normal_Form_Function argument_variables body) = do
  symbol <- validate_external_symbol requested_symbol
  if result_representation /= Float32 && result_representation /= Word32 && result_representation /= Bytes
    then
      Left
        ("Export `" ++ symbol ++
         "` must return Float32, ByteBlock or a 32-bit word, got " ++
         show result_representation)
    else if length argument_variables > 4
      then Left ("Export `" ++ symbol ++ "` has more than four 32-bit softfp ABI arguments")
      else do
        with_arguments <- bind_arguments argument_variables argument_representations empty_state
        (collected, result_variable) <- collect_tail body with_arguments
        let with_result = add_constraint
              (HasRepresentation result_variable result_representation) collected
        resolve_function symbol argument_variables result_variable result_representation with_result
lower_leaf requested_symbol argument_representations result_representation definition =
  Left
    ("Export `" ++ requested_symbol ++
     "` is not a runtime-free function: " ++ show definition)
