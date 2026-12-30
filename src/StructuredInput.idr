module StructuredInput

%default total

||| The caller supplies a pointer and an unsigned length together.
export
data InputSpan : Type where [external]

||| Zero-extend one byte. Out of bounds aborts this kernel before output.
export %extern read_byte : InputSpan -> Bits32 -> Bits32
