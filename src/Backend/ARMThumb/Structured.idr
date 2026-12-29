module Backend.ARMThumb.Structured

-- Thumb for structured, imperative kernels. r4/r5 hold input and byte count,
-- r6 the optional reference, r7 the destination. r11 addresses the stack
-- arena across local calls. r12 is the dedicated address temporary.
import Data.String

public export
data Span = InputBytes | ReferenceBytes | OutputBytes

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
  frameBytes : Int
  planeBytes : Int
  slotCount : Int
  tableSize : Int
  tableCount : Int

ins : List String -> List String
ins = map ("    " ++)

load_number : String -> Integer -> List String
load_number dest n =
  if n < 0 || n > 4294967295 then [".error \"invalid word constant\""] else
    ins (["movw " ++ dest ++ ", #" ++ show (mod n 65536)] ++
      (if n < 65536 then [] else ["movt " ++ dest ++ ", #" ++ show (div n 65536)]))

comparison : String -> String -> String -> List String
comparison code a b = ["cmp " ++ a ++ ", " ++ b, "mov.w " ++ a ++ ", #0",
                       "it " ++ code, "mov" ++ code ++ " " ++ a ++ ", #1"]

binary : Binary -> String -> String -> List String
binary op a b = let apply = \opcode => [opcode ++ " " ++ a ++ ", " ++ a ++ ", " ++ b] in
  case op of
    Plus => apply "add.w"
    Minus => apply "sub.w"
    Times => apply "mul"
    Both => apply "and.w"
    EitherBits => apply "orr.w"
    Shift => apply "lsl.w"
    UnsignedRight => apply "lsr.w"
    SignedRight => apply "asr.w"
    Same => comparison "eq" a b
    Different => comparison "ne" a b
    Below => comparison "lt" a b
    AtMost => comparison "le" a b
    Above => comparison "gt" a b
    AtLeast => comparison "ge" a b

home : Layout -> Int -> String
home layout index =
  if index >= 0 && index < layout.slotCount
    then "[r11, #" ++ show (4*index) ++ "]"
    else "invalid_slot"

table : Layout -> Int -> String -> List String
table layout number index =
  if number < 0 || number >= layout.tableCount then [".error \"invalid array\""] else
    load_number "r12" (cast layout.tableSize) ++
    ins ["cmp " ++ index ++ ", r12", "bhs.w .Lfailed",
         "addw r12, r11, #" ++ show (4*(layout.slotCount+number*layout.tableSize))]

buffer : Layout -> Span -> String -> (List String, String)
buffer layout InputBytes index =
  (ins ["cmp " ++ index ++ ", r5", "bhs.w .Lfailed"], "r4")
buffer layout region index =
  let (check, base) = case region of
                         ReferenceBytes => (the (List String) ["cmp r6, #0", "beq.w .Lfailed"], "r6")
                         _ => ([], "r7")
   in (load_number "r12" (cast layout.planeBytes) ++
       ins (check ++ ["cmp " ++ index ++ ", r12", "bhs.w .Lfailed"]), base)

emit_value : Layout -> List String -> Value -> List String
emit_value layout [] _ = [".error \"expression exceeds seven live registers\""]
emit_value layout (a::rest) (Literal n) = load_number a n
emit_value layout (a::rest) (Local index) =
  ins ["ldr " ++ a ++ ", " ++ home layout index]
emit_value layout (a::rest) InputSize = ins ["mov " ++ a ++ ", r5"]
emit_value layout (a::rest) HasReference =
  ins ["cmp r6, #0", "mov.w " ++ a ++ ", #0", "it ne", "movne " ++ a ++ ", #1"]
emit_value layout regs@(a::rest) (ByteAt region index) =
  let (guard, base) = buffer layout region a in
    emit_value layout regs index ++ guard ++ ins ["ldrb " ++ a ++ ", [" ++ base ++ ", " ++ a ++ "]"]
emit_value layout regs@(a::rest) (WordAt number index) =
  emit_value layout regs index ++ table layout number a ++
    ins ["ldr " ++ a ++ ", [r12, " ++ a ++ ", lsl #2]"]
-- Constant arrays follow the program. A PC-relative displacement works
-- beyond ADR's immediate range and needs no loader relocations. Register
-- ADD reads the Thumb PC (the address of that instruction plus four).
emit_value layout regs@(a::rest) (Lookup name index) =
  let label = ".Llookup_" ++ name
      delta = "(" ++ label ++ " - (1f + 4))" in
    emit_value layout regs index ++
    ins ["movw r12, #:lower16:" ++ label ++ "_length",
         "cmp " ++ a ++ ", r12", "bhs.w .Lfailed",
         "movw r12, #:lower16:" ++ delta, "movt r12, #:upper16:" ++ delta,
         "1: add r12, pc", "ldr " ++ a ++ ", [r12, " ++ a ++ ", lsl #2]"]
emit_value layout [a] (Combine _ _ _) = [".error \"expression too deep\""]
emit_value layout regs@(a::b::rest) (Combine op x y) =
  emit_value layout regs x ++ emit_value layout (b::rest) y ++ ins (binary op a b)

registers : List String
registers = ["r0","r1","r2","r3","r8","r9","r10"]

run : Layout -> Value -> List String
run layout = emit_value layout registers

pair : Layout -> Value -> Value -> List String
pair layout x y = run layout x ++ emit_value layout (drop 1 registers) y

test : Layout -> Value -> String -> List String
test layout cond target =
  run layout cond ++ ins ["cmp r0, #0", "beq.w " ++ target]

-- Labels derive from structural paths. The generated functions share
-- caller-owned scratch, with balanced local calls and one reject exit.
mutual
  steps : Layout -> String -> Int -> List Step -> List String
  steps layout path number [] = []
  steps layout path number (first::rest) =
    step layout (path ++ "_" ++ show number) first ++ steps layout path (number+1) rest

  step : Layout -> String -> Step -> List String
  step layout path (SetLocal (Local index) value) =
    run layout value ++ ins ["str r0, " ++ home layout index]
  step layout path (SetLocal _ _) = [".error \"local destination required\""]
  step layout path (SetWord number index value) =
    pair layout index value ++ table layout number "r0" ++ ins ["str r1, [r12, r0, lsl #2]"]
  step layout path (SetByte index value) =
    let (guard, base) = buffer layout OutputBytes "r0" in
      pair layout index value ++ guard ++ ins ["strb r1, [" ++ base ++ ", r0]"]
  step layout path (Require cond) = test layout cond ".Lfailed"
  step layout path (Call name) = ins ["bl .Lproc_" ++ name]
  step layout path (Decide cond yes no) =
    test layout cond (path ++ "_else") ++ steps layout (path ++ "a") 0 yes ++
    ["    b.w " ++ path ++ "_end", path ++ "_else:"] ++
    steps layout (path ++ "b") 0 no ++ [path ++ "_end:"]
  step layout path (While cond body) =
    [path ++ ":"] ++ test layout cond (path ++ "_end") ++
    steps layout (path ++ "w") 0 body ++ ["    b.w " ++ path, path ++ "_end:"]

procedure : Layout -> (String, List Step) -> List String
procedure layout (name, body) =
  [".thumb_func", ".Lproc_" ++ name ++ ":", "    push {r12, lr}"] ++
  steps layout (".L" ++ name) 0 body ++ ins ["pop {r12, pc}"]

constant_array : (String, List Integer) -> List String
constant_array (name, values) =
  let label = ".Llookup_" ++ name
      count = length values
   in if count == 0 || count > 65535 || any (\v => v < -2147483648 || v > 4294967295) values
      then [".error \"invalid constant array\""]
      else [".p2align 2", ".equ " ++ label ++ "_length, " ++ show count, label ++ ":"] ++
           ins (map (\v => ".word " ++ show v) values)

export
emit_with_tables : Layout -> String -> List Step -> List (String, List Step) ->
                   List (String, List Integer) -> String
emit_with_tables layout symbol body helpers arrays =
  let bytes = layout.frameBytes
      frame = show bytes
      required = 4 * (layout.slotCount + layout.tableCount * layout.tableSize)
   in if bytes < required || bytes > 4092 || mod bytes 8 /= 4
        then ".error \"invalid workspace layout\""
        else unlines $
          [".syntax unified", ".arch armv7-a", ".thumb", ".text", ".p2align 2",
           ".global " ++ symbol, ".type " ++ symbol ++ ", %function", ".thumb_func", symbol ++ ":"] ++
          ins ["push {r4-r11, lr}", "subw sp, sp, #" ++ frame, "mov r11, sp",
               "mov r4, r0", "mov r5, r1", "mov r6, r2", "mov r7, r3",
               "cmp r4, #0", "beq.w .Lfailed", "cmp r7, #0", "beq.w .Lfailed"] ++
          steps layout ".Lentry" 0 body ++
          ins ["movs r0, #0", "b .Lreturn"] ++ [".Lfailed:", "    movs r0, #1", ".Lreturn:"] ++
          ins ["mov sp, r11", "addw sp, sp, #" ++ frame, "pop {r4-r11, pc}"] ++
          concatMap (procedure layout) helpers ++
          concatMap constant_array arrays ++
          [".size " ++ symbol ++ ", .-" ++ symbol, ".section .note.GNU-stack,\"\",%progbits"]

export
emit_structured : Layout -> String -> List Step -> List (String, List Step) -> String
emit_structured layout symbol body helpers =
  emit_with_tables layout symbol body helpers []
