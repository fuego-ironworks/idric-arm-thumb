module Backend.Structured

-- A program describes the data and the work. Targets own instruction
-- selection, pointer width, register conventions and frame alignment.
import Data.List

%default total

public export
data Span = InputBytes | ReferenceBytes | OutputBytes

-- Arithmetic wraps modulo 2^32. Ordered comparisons use signed words.
-- A register shift uses the low byte of the count. For 32..255 the
-- result is zero, or the replicated sign bit for SignedRight.
public export
data Binary = Plus | Minus | Times | Both | EitherBits | Shift | UnsignedRight | SignedRight
            | Same | Different | Below | AtMost | Above | AtLeast

public export
data Value = Literal Integer
           | Local Int
           | InputSize
           | HasReference
           | ByteAt Span Value
           | WordAt Int Value
           | Lookup String Value
           | Combine Binary Value Value

public export
Num Value where
  fromInteger = Literal
  (+) = Combine Plus
  (*) = Combine Times

public export
Neg Value where
  negate v = Combine Minus 0 v
  (-) = Combine Minus

public export
data Step = SetLocal Value Value
          | SetWord Int Value Value
          | SetByte Value Value
          | Require Value
          | Decide Value (List Step) (List Step)
          | While Value (List Step)
          | Call String

public export
record Layout where
  constructor Memory
  spanBytes : Int
  slotCount : Int
  tableSize : Int
  tableCount : Int

-- spanBytes is the required size of the output and optional reference.
-- The input has its own run-time length. Helpers share the local slots
-- and mutable word tables. Constants are immutable indexed word arrays.
public export
record Program where
  constructor Kernel
  entry_name : String
  memory : Layout
  entry_steps : List Step
  procedures : List (String, List Step)
  constants : List (String, List Integer)

-- A binary evaluation holds its left result while evaluating the right.
-- Keep that order whenever it fits. Otherwise delay a simple, infallible
-- operand and compute the other side first, without changing the operator
-- or reassociating the tree. Indexed reads retain their relative order.
fits_left_first : Nat -> Value -> Bool
fits_left_first Z _ = False
fits_left_first slots@(S remaining) (Combine _ left right) =
  fits_left_first slots left && fits_left_first remaining right
fits_left_first slots (ByteAt _ index) = fits_left_first slots index
fits_left_first slots (WordAt _ index) = fits_left_first slots index
fits_left_first slots (Lookup _ index) = fits_left_first slots index
fits_left_first _ _ = True

export
delay_left : Nat -> Value -> Value -> Bool
delay_left remaining left right =
  case left of
    Local _ => not (fits_left_first remaining right)
    Literal _ => not (fits_left_first remaining right)
    _ => False

-- Work in unbounded integers until a target has checked its frame limit.
export
workspace_bytes : Layout -> Integer
workspace_bytes layout =
  4 * (cast layout.slotCount + cast layout.tableCount * cast layout.tableSize)

identifier : String -> Bool
identifier name =
  case unpack name of
    [] => False
    first :: rest => (isAlpha first || first == '_') &&
                     all (\c => isAlphaNum c || c == '_') rest

unique_names : List String -> Bool
unique_names [] = True
unique_names (name :: rest) =
  identifier name && not (elem name rest) && unique_names rest

in_range : Int -> Int -> Bool
in_range index count = index >= 0 && index < count

check_value : Program -> Value -> Bool
check_value program (Literal n) = n >= 0 && n <= 4294967295
check_value program (Local index) = in_range index program.memory.slotCount
check_value program InputSize = True
check_value program HasReference = True
check_value program (ByteAt _ index) = check_value program index
check_value program (WordAt number index) =
  in_range number program.memory.tableCount && check_value program index
check_value program (Lookup name index) =
  elem name (map fst program.constants) && check_value program index
check_value program (Combine _ left right) =
  check_value program left && check_value program right

-- Walk both arms, including unreachable statements. A missing helper
-- or a bad slot is a compilation error even on a path the fixture skips.
mutual
  check_steps : Program -> List Step -> Either String (List String)
  check_steps program [] = Right []
  check_steps program (step :: rest) = do
    here <- check_step program step
    later <- check_steps program rest
    pure (here ++ later)

  check_step : Program -> Step -> Either String (List String)
  check_step program (Call name) =
    if elem name (map fst program.procedures)
      then Right [name] else Left "unknown helper"
  check_step program (SetLocal dest@(Local _) value) =
    if check_value program dest && check_value program value
      then Right [] else Left "invalid local assignment"
  check_step program (SetLocal _ _) = Left "local destination required"
  check_step program (SetWord number index value) =
    if check_value program (WordAt number index) && check_value program value
      then Right [] else Left "invalid word assignment"
  check_step program (SetByte index value) =
    if check_value program index && check_value program value
      then Right [] else Left "invalid byte assignment"
  check_step program (Require cond) =
    if check_value program cond then Right [] else Left "invalid condition"
  check_step program (Decide cond yes no) =
    if check_value program cond
      then do
        on_true <- check_steps program yes
        on_false <- check_steps program no
        pure (on_true ++ on_false)
      else Left "invalid condition"
  check_step program (While cond body) =
    if check_value program cond
      then check_steps program body
      else Left "invalid condition"

-- Peel off all leaf procedures at each iteration. No local call may
-- recurse into a workspace which it already owns.
acyclic : Nat -> List (String, List String) -> Bool
acyclic _ [] = True
acyclic Z _ = False
acyclic (S fuel) graph =
  let names = map fst graph
      live = filter (\(_, calls) => any (\name => elem name names) calls) graph
   in length live < length graph && acyclic fuel live

valid_array : (String, List Integer) -> Bool
valid_array (_, values) =
  not (null values) && length values <= 65535 &&
    all (\v => v >= -2147483648 && v <= 4294967295) values

-- The caller still supplies disjoint regions of the promised sizes.
-- This structural pass does not prove local initialization or termination.
export
validate : Program -> Either String ()
validate program = do
  let layout = program.memory
  when (layout.spanBytes <= 0 || cast {to=Integer} layout.spanBytes > 4294967295 ||
        layout.slotCount < 0 || layout.tableCount < 0 || layout.tableSize < 0 ||
        (layout.tableCount > 0 && layout.tableSize == 0))
       (Left "invalid workspace layout")
  unless (identifier program.entry_name && unique_names (map fst program.procedures) &&
          unique_names (map fst program.constants)) (Left "invalid or duplicate name")
  unless (all valid_array program.constants) (Left "invalid constant array")
  _ <- check_steps program program.entry_steps
  graph <- traverse (\(name, body) => do
                        calls <- check_steps program body
                        pure (name, calls)) program.procedures
  unless (acyclic (length graph) graph) (Left "recursive helper")
