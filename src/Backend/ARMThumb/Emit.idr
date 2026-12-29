module Backend.ARMThumb.Emit

import Backend.ARMThumb.IR
import Backend.ARMThumb.Lower
import Data.String

%default total

private
slot_address : Local -> String
slot_address local =
  "[sp, #" ++ show (local.frame_slot * 4) ++ "]"

private
load_word : String -> Local -> List String
load_word register local =
  ["        ldr     " ++ register ++ ", " ++ slot_address local]

private
store_word : String -> Local -> List String
store_word register local =
  ["        str     " ++ register ++ ", " ++ slot_address local]

private
load_float : String -> Local -> List String
load_float register local =
  ["        vldr    " ++ register ++ ", " ++ slot_address local]

private
store_float : String -> Local -> List String
store_float register local =
  ["        vstr    " ++ register ++ ", " ++ slot_address local]

private
materialise_word32 : Int -> List String
materialise_word32 value =
  let unsigned_value = if value < 0 then value + 4294967296 else value
      low_half = unsigned_value `mod` 65536
      high_half = unsigned_value `div` 65536
  in
    [ "        movw    r0, #" ++ show low_half
    , "        movt    r0, #" ++ show high_half
    ]

private
float_binary_mnemonic : FloatBinaryOperation -> String
float_binary_mnemonic AddFloat32 = "vadd.f32"
float_binary_mnemonic SubtractFloat32 = "vsub.f32"
float_binary_mnemonic MultiplyFloat32 = "vmul.f32"
float_binary_mnemonic DivideFloat32 = "vdiv.f32"

private
float_unary_mnemonic : FloatUnaryOperation -> String
float_unary_mnemonic NegateFloat32 = "vneg.f32"
float_unary_mnemonic AbsoluteFloat32 = "vabs.f32"
float_unary_mnemonic SquareRootFloat32 = "vsqrt.f32"

-- Packed temporaries stay in d0-d7, all caller-saved. VLD1 with no
-- alignment qualifier also handles unaligned byte indices and odd strides.
private
address : Local -> String
address local = "        addw    r2, sp, #" ++ show (4 * local.frame_slot)

private
reload : String -> Local -> List String
reload registers local =
  [address local, "        vld1.8  {" ++ registers ++ "}, [r2]"]

private
spill : String -> Local -> List String
spill registers local =
  [address local, "        vst1.8  {" ++ registers ++ "}, [r2]"]

private
copy_registers : Representation -> String
copy_registers Bytes = "d0"
copy_registers Halfwords = "d0-d1"
copy_registers _ = "d0-d3"

private
combine_halfwords : String -> Local -> Local -> Local -> List String
combine_halfwords opcode destination left right =
  reload "d0-d1" left ++ reload "d2-d3" right ++
  ["        " ++ opcode ++ " q0, q0, q1"] ++ spill "d0-d1" destination

private
combine_words : String -> Local -> Local -> Local -> List String
combine_words opcode destination left right =
  reload "d0-d3" left ++ reload "d4-d7" right ++
  ["        " ++ opcode ++ " q0, q0, q2", "        " ++ opcode ++ " q1, q1, q3"] ++
  spill "d0-d3" destination

private
emit_packed : PackedOperation -> Local -> Local -> Local -> List String
emit_packed LoadBytes destination buffer index =
  load_word "r0" buffer ++ load_word "r1" index ++
  ["        add.w   r0, r0, r1", "        vld1.8  {d0}, [r0]"] ++ spill "d0" destination
emit_packed RoundedMean destination left right =
  reload "d0" left ++ reload "d1" right ++
  ["        vrhadd.u8 d0, d0, d1"] ++ spill "d0" destination
emit_packed AddLongBytes destination left right =
  reload "d0" left ++ reload "d1" right ++
  ["        vaddl.u8 q1, d0, d1"] ++ spill "d2-d3" destination
emit_packed AddHalfwords destination left right =
  combine_halfwords "vadd.i16" destination left right
emit_packed SubtractHalfwords destination left right =
  combine_halfwords "vsub.i16" destination left right
emit_packed ScaleHalfwords destination source factor =
  reload "d0-d1" source ++ load_word "r1" factor ++
  ["        vdup.16 q1, r1", "        vmul.i16 q0, q0, q1"] ++ spill "d0-d1" destination
emit_packed AddLongHalfwords destination left right =
  reload "d0-d1" left ++ reload "d2-d3" right ++
  ["        vaddl.s16 q2, d0, d2", "        vaddl.s16 q3, d1, d3"] ++ spill "d4-d7" destination
emit_packed AddWords destination left right =
  combine_words "vadd.i32" destination left right
emit_packed SubtractWords destination left right =
  combine_words "vsub.i32" destination left right
emit_packed ScaleWords destination source factor =
  reload "d0-d3" source ++ load_word "r1" factor ++
  ["        vdup.32 q2, r1", "        vmul.i32 q0, q0, q2", "        vmul.i32 q1, q1, q2"] ++
  spill "d0-d3" destination

private
emit_instruction : Instruction -> List String
emit_instruction (Copy destination source) =
  if home_words source.representation == 1
    then load_word "r0" source ++ store_word "r0" destination
    else let registers = copy_registers source.representation in
      reload registers source ++ spill registers destination
emit_instruction (Packed operation destination left right) =
  emit_packed operation destination left right
emit_instruction (Narrow destination source count) =
  (if source.representation == Halfwords
    then reload "d2-d3" source ++
         ["        vqrshrun.s16 d0, q1, #" ++ show count]
    else reload "d0-d3" source ++
         [ "        vqrshrun.s32 d4, q0, #" ++ show count
         , "        vqrshrun.s32 d5, q1, #" ++ show count
         , "        vqmovn.u16 d0, q2"
         ]) ++ spill "d0" destination
emit_instruction (WordConstant destination value) =
  materialise_word32 value ++ store_word "r0" destination
emit_instruction (WordBinary operation destination left right) =
  load_word "r0" left ++ load_word "r1" right ++
  (case operation of
    AddWord32 => ["        add.w   r0, r0, r1"]
    SubtractWord32 => ["        sub.w   r0, r0, r1"]
    AndWord32 => ["        and.w   r0, r0, r1"]
    OrWord32 => ["        orr.w   r0, r0, r1"]
    XorWord32 => ["        eor.w   r0, r0, r1"]
    MultiplyWord32Low => ["        mul     r0, r0, r1"]
    MultiplyWord32High => ["        umull   r2, r3, r0, r1", "        mov     r0, r3"]
    AddWord32Carry => ["        adds.w  r2, r0, r1", "        movw    r0, #0", "        adc.w   r0, r0, r0"]
    SubtractWord32Borrow => ["        cmp     r0, r1", "        movw    r0, #0", "        sbc.w   r0, r0, r0", "        rsb.w   r0, r0, #0"]
  ) ++ store_word "r0" destination
emit_instruction (WordShift kind destination source count) =
  load_word "r0" source ++
  (if count == 0 then [] else
    ["        " ++ (case kind of
       LogicalLeft => "lsl.w"
       LogicalRight => "lsr.w"
       ArithmeticRight => "asr.w") ++
     "   r0, r0, #" ++ show count]) ++ store_word "r0" destination
emit_instruction (LoadFloat32 destination buffer index) =
  load_word "r0" buffer ++
  load_word "r1" index ++
  [ "        add.w   r0, r0, r1, lsl #2"
  , "        vldr    s0, [r0]"
  ] ++
  store_float "s0" destination
emit_instruction (FloatBinary operation destination left right) =
  load_float "s0" left ++
  load_float "s1" right ++
  [ "        " ++ float_binary_mnemonic operation ++ " s0, s0, s1" ] ++
  store_float "s0" destination
emit_instruction (FloatUnary operation destination value) =
  load_float "s0" value ++
  [ "        " ++ float_unary_mnemonic operation ++ " s0, s0" ] ++
  store_float "s0" destination

private
emit_instructions : List Instruction -> List String
emit_instructions [] = []
emit_instructions (instruction :: rest) =
  emit_instruction instruction ++ emit_instructions rest

private
argument_registers : List String
argument_registers = ["r0", "r1", "r2", "r3"]

private
store_arguments : List Local -> List String -> List String
store_arguments [] registers = []
store_arguments (argument :: rest) (register :: registers) =
  store_word register argument ++ store_arguments rest registers
store_arguments arguments [] = []

private
expect_representation : String -> Representation -> Local -> Either String ()
expect_representation role expected local =
  if local.representation == expected
    then Right ()
    else Left (role ++ " expected " ++ show expected ++ ", but got " ++ show local)

private
validate_local_home : LeafFunction -> Local -> Either String ()
validate_local_home function local =
  if local.frame_slot < 0 || (local.frame_slot + home_words local.representation) * 4 > function.frame_bytes
    then
      Left
        ("Local " ++ show local ++ " is outside the " ++
         show function.frame_bytes ++ "-byte frame")
    else Right ()

private
validate_instruction : LeafFunction -> Instruction -> Either String ()
validate_instruction function (Copy destination source) = do
  validate_local_home function destination
  validate_local_home function source
  if destination.representation == source.representation
    then Right ()
    else Left "Copy operands have different representations"
validate_instruction function (WordConstant destination value) = do
  validate_local_home function destination
  expect_representation "Word constant" Word32 destination
  if value >= -2147483648 && value <= 4294967295
    then Right ()
    else Left ("Word constant is outside a 32-bit representation: " ++ show value)
validate_instruction function (WordBinary operation destination left right) = do
  validate_local_home function destination
  validate_local_home function left
  validate_local_home function right
  expect_representation "Word result" Word32 destination
  expect_representation "Word left operand" Word32 left
  expect_representation "Word right operand" Word32 right
validate_instruction function (WordShift kind destination source count) = do
  validate_local_home function destination
  validate_local_home function source
  expect_representation "Word shift result" Word32 destination
  expect_representation "Word shift source" Word32 source
  if count >= 0 && count <= 31 then Right ()
    else Left "Word shift count must be from 0 through 31"
validate_instruction function (Packed operation destination left right) = do
  validate_local_home function destination
  validate_local_home function left
  validate_local_home function right
  let (first, second, result) = packed_signature operation
  expect_representation "Packed result" result destination
  expect_representation "Packed first operand" first left
  expect_representation "Packed second operand" second right
validate_instruction function (Narrow destination source count) = do
  validate_local_home function destination
  validate_local_home function source
  expect_representation "Narrow result" Bytes destination
  if valid_narrow_shift source.representation count then Right ()
    else Left "Invalid packed narrowing instruction"
validate_instruction function (LoadFloat32 destination buffer index) = do
  validate_local_home function destination
  validate_local_home function buffer
  validate_local_home function index
  expect_representation "Buffer load result" Float32 destination
  expect_representation "Buffer load pointer" Float32Pointer buffer
  expect_representation "Buffer load index" Word32 index
validate_instruction function (FloatBinary operation destination left right) = do
  validate_local_home function destination
  validate_local_home function left
  validate_local_home function right
  expect_representation "Float binary result" Float32 destination
  expect_representation "Float binary left operand" Float32 left
  expect_representation "Float binary right operand" Float32 right
validate_instruction function (FloatUnary operation destination value) = do
  validate_local_home function destination
  validate_local_home function value
  expect_representation "Float unary result" Float32 destination
  expect_representation "Float unary operand" Float32 value

private
validate_instructions : LeafFunction -> List Instruction -> Either String ()
validate_instructions function [] = Right ()
validate_instructions function (instruction :: rest) = do
  validate_instruction function instruction
  validate_instructions function rest

private
validate_arguments : LeafFunction -> List Local -> Either String ()
validate_arguments function [] = Right ()
validate_arguments function (argument :: rest) = do
  validate_local_home function argument
  if home_words argument.representation == 1 then validate_arguments function rest
    else Left "Packed arguments are unsupported"

private
validate_leaf_for_emission : LeafFunction -> Either String ()
validate_leaf_for_emission function = do
  _ <- validate_external_symbol function.external_symbol
  if function.frame_bytes <= 0 ||
     function.frame_bytes > (if function.result.representation == Bytes then 4088 else 1024) ||
     function.frame_bytes `mod` 8 /= 0
    then
      Left
        ("ARM Thumb leaf frame must be 8-byte aligned and between 8 and " ++
         "the addressing limit, got " ++ show function.frame_bytes)
    else Right ()
  if length function.arguments > 4
    then Left "ARM Thumb softfp leaves admit at most four one-word arguments"
    else Right ()
  validate_arguments function function.arguments
  validate_instructions function function.instructions
  validate_local_home function function.result
  if elem function.result.representation [Float32, Word32, Bytes]
    then Right () else Left "Function result must be Float32, a 32-bit word or ByteBlock"

||| Emit Android armeabi-v7a Thumb-2. Arguments cross the softfp C ABI as
||| raw one-word values in r0-r3; VFPv3-D16 is used inside numerical leaves.
public export
emit_leaf : LeafFunction -> Either String String
emit_leaf function = do
  validate_leaf_for_emission function
  let packed_result = function.result.representation == Bytes
  let subtract_frame = if packed_result then "subw" else "sub.w"
  let restore_frame = if packed_result then "addw" else "add.w"
  let return_value = if packed_result
        then [address function.result, "        ldm     r2, {r0, r1}"]
        else load_word "r0" function.result
  Right (unlines
    ((if packed_result then ["        .fpu neon"] else []) ++
     [ ""
     , "        .p2align 2"
     , "        .global " ++ function.external_symbol
     , "        .type " ++ function.external_symbol ++ ", %function"
     , "        .thumb_func"
     , function.external_symbol ++ ":"
     , "        " ++ subtract_frame ++ "   sp, sp, #" ++ show function.frame_bytes
     ] ++
     store_arguments function.arguments argument_registers ++
     emit_instructions function.instructions ++
     return_value ++
     [ "        " ++ restore_frame ++ "   sp, sp, #" ++ show function.frame_bytes
     , "        bx      lr"
     , "        .size " ++ function.external_symbol ++ ", .-" ++ function.external_symbol
     ]))

public export
assembly_header : String
assembly_header =
  unlines
    [ ".syntax unified"
    , ".arch armv7-a"
    , ".fpu vfpv3-d16"
    , ".thumb"
    , ".text"
    , ""
    , "@ Runtime-free Idriç numerical leaves for Android armeabi-v7a."
    , "@ C ABI: softfp at the boundary, hardware Float32 internally."
    ]

public export
assembly_footer : String
assembly_footer =
  "\n.section .note.GNU-stack,\"\",%progbits\n"
