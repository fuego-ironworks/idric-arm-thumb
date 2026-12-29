module Backend.ARMThumb.IR

import Data.String

%default total

||| Unboxed local representations. Packed values always have eight lanes.
public export
data Representation
  = Word32
  | Float32
  | Float32Pointer
  | BytePointer
  | Bytes
  | Halfwords
  | Words

public export
Eq Representation where
  Word32 == Word32 = True
  Float32 == Float32 = True
  Float32Pointer == Float32Pointer = True
  BytePointer == BytePointer = True
  Bytes == Bytes = True
  Halfwords == Halfwords = True
  Words == Words = True
  _ == _ = False

public export
Show Representation where
  show Word32 = "Word32"
  show Float32 = "Float32"
  show Float32Pointer = "Float32Pointer"
  show BytePointer = "BytePointer"
  show Bytes = "Bytes"
  show Halfwords = "Halfwords"
  show Words = "Words"

public export
home_words : Representation -> Int
home_words Bytes = 2
home_words Halfwords = 4
home_words Words = 8
home_words _ = 1

public export
data PackedOperation
  = LoadBytes
  | RoundedMean
  | AddLongBytes
  | AddHalfwords
  | SubtractHalfwords
  | ScaleHalfwords
  | AddLongHalfwords
  | AddWords
  | SubtractWords
  | ScaleWords

public export
Show PackedOperation where
  show LoadBytes = "load_bytes"
  show RoundedMean = "rounded_mean_bytes"
  show AddLongBytes = "add_long_bytes"
  show AddHalfwords = "add_halfwords"
  show SubtractHalfwords = "subtract_halfwords"
  show ScaleHalfwords = "scale_halfwords"
  show AddLongHalfwords = "add_long_halfwords"
  show AddWords = "add_words"
  show SubtractWords = "subtract_words"
  show ScaleWords = "scale_words"

||| Shared by constraint inference and the final independent IR check.
public export
packed_signature : PackedOperation -> (Representation, Representation, Representation)
packed_signature LoadBytes = (BytePointer, Word32, Bytes)
packed_signature RoundedMean = (Bytes, Bytes, Bytes)
packed_signature AddLongBytes = (Bytes, Bytes, Halfwords)
packed_signature AddHalfwords = (Halfwords, Halfwords, Halfwords)
packed_signature SubtractHalfwords = (Halfwords, Halfwords, Halfwords)
packed_signature ScaleHalfwords = (Halfwords, Word32, Halfwords)
packed_signature AddLongHalfwords = (Halfwords, Halfwords, Words)
packed_signature AddWords = (Words, Words, Words)
packed_signature SubtractWords = (Words, Words, Words)
packed_signature ScaleWords = (Words, Word32, Words)

public export
valid_narrow_shift : Representation -> Int -> Bool
valid_narrow_shift Halfwords count = count >= 1 && count <= 8
valid_narrow_shift Words count = count >= 1 && count <= 16
valid_narrow_shift _ count = False

||| A validated ANF local. Slot numbers are in four-byte units.
public export
record Local where
  constructor MkLocal
  anf_variable : Int
  frame_slot : Int
  representation : Representation

public export
Show Local where
  show local =
    "v" ++ show local.anf_variable ++
    ":" ++ show local.representation ++
    "@" ++ show local.frame_slot

public export
data WordBinaryOperation
  = AddWord32
  | SubtractWord32
  | AndWord32
  | OrWord32
  | XorWord32
  | MultiplyWord32Low
  | MultiplyWord32High
  | AddWord32Carry
  | SubtractWord32Borrow

public export
Show WordBinaryOperation where
  show AddWord32 = "add-word32"
  show SubtractWord32 = "subtract-word32"
  show AndWord32 = "and-word32"
  show OrWord32 = "or-word32"
  show XorWord32 = "xor-word32"
  show MultiplyWord32Low = "multiply-word32-low"
  show MultiplyWord32High = "multiply-word32-high"
  show AddWord32Carry = "add-word32-carry"
  show SubtractWord32Borrow = "subtract-word32-borrow"

public export
data FloatBinaryOperation
  = AddFloat32
  | SubtractFloat32
  | MultiplyFloat32
  | DivideFloat32

public export
Show FloatBinaryOperation where
  show AddFloat32 = "add"
  show SubtractFloat32 = "subtract"
  show MultiplyFloat32 = "multiply"
  show DivideFloat32 = "divide"

public export
data FloatUnaryOperation
  = NegateFloat32
  | AbsoluteFloat32
  | SquareRootFloat32

public export
Show FloatUnaryOperation where
  show NegateFloat32 = "negate"
  show AbsoluteFloat32 = "absolute"
  show SquareRootFloat32 = "square-root"

public export
data WordShiftKind = LogicalLeft | LogicalRight | ArithmeticRight

public export
Show WordShiftKind where
  show LogicalLeft = "shift-left"
  show LogicalRight = "shift-right"
  show ArithmeticRight = "arithmetic-right"

||| Validated runtime-free straight-line IR. Each instruction fixes the
||| representation required of its operands before assembly emission.
public export
data Instruction
  = Copy Local Local
  | WordConstant Local Int
  | WordBinary WordBinaryOperation Local Local Local
  | WordShift WordShiftKind Local Local Int
  | Packed PackedOperation Local Local Local
  | Narrow Local Local Int
  | LoadFloat32 Local Local Local
  | FloatBinary FloatBinaryOperation Local Local Local
  | FloatUnary FloatUnaryOperation Local Local

public export
Show Instruction where
  show (Copy destination source) =
    show destination ++ " = copy " ++ show source
  show (WordConstant destination value) =
    show destination ++ " = word " ++ show value
  show (WordBinary operation destination left right) =
    show destination ++ " = " ++ show operation ++ " " ++ show left ++ " " ++ show right
  show (WordShift kind destination source count) =
    show destination ++ " = " ++ show kind ++ " " ++
    show source ++ " by " ++ show count
  show (Packed operation destination left right) =
    show destination ++ " = " ++ show operation ++ " " ++ show left ++ " " ++ show right
  show (Narrow destination source count) =
    show destination ++ " = round-to-bytes " ++ show source ++ " by " ++ show count
  show (LoadFloat32 destination buffer index) =
    show destination ++ " = load " ++ show buffer ++ "[" ++ show index ++ "]"
  show (FloatBinary operation destination left right) =
    show destination ++ " = " ++ show operation ++
    " " ++ show left ++ " " ++ show right
  show (FloatUnary operation destination value) =
    show destination ++ " = " ++ show operation ++ " " ++ show value

||| One C-callable, closure-free numerical leaf.
public export
record LeafFunction where
  constructor MkLeafFunction
  external_symbol : String
  arguments : List Local
  instructions : List Instruction
  result : Local
  frame_bytes : Int

public export
render_ir : LeafFunction -> String
render_ir function =
  unlines
    ([ "function " ++ function.external_symbol
     , "arguments: " ++ show function.arguments
     ] ++
     map (\instruction => "  " ++ show instruction) function.instructions ++
     [ "return " ++ show function.result
     , "frame-bytes: " ++ show function.frame_bytes
     ])
