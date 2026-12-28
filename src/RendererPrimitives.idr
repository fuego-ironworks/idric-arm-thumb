module RendererPrimitives

%default total

||| Explicit unboxed renderer scalar used at the ARM ABI seam.
export
data Float32 : Type where [external]

||| Caller-owned contiguous Float32 memory. The backend assumes a non-null,
||| suitably aligned pointer and an in-bounds Int32 index at the FFI boundary.
export
data Float32Buffer : Type where [external]

export %extern float32_buffer_load : Float32Buffer -> Int32 -> Float32

export %extern float32_add : Float32 -> Float32 -> Float32
export %extern float32_subtract : Float32 -> Float32 -> Float32
export %extern float32_multiply : Float32 -> Float32 -> Float32
export %extern float32_divide : Float32 -> Float32 -> Float32

export %extern float32_negate : Float32 -> Float32
export %extern float32_absolute : Float32 -> Float32
export %extern float32_square_root : Float32 -> Float32

export %extern word32_multiply_high : Bits32 -> Bits32 -> Bits32
export %extern word32_add_carry : Bits32 -> Bits32 -> Bits32
export %extern word32_subtract_borrow : Bits32 -> Bits32 -> Bits32

||| Caller supplies a valid, readable byte range for each indexed load.
export
data ByteBuffer : Type where [external]

||| Eight lanes in increasing address order. Only ByteBlock may cross
||| the softfp return boundary (r0:r1 on little-endian ARMv7).
export
data ByteBlock : Type where [external]
export
data HalfwordBlock : Type where [external]
export
data WordBlock : Type where [external]

export %extern load_bytes : ByteBuffer -> Bits32 -> ByteBlock
export %extern rounded_mean_bytes : ByteBlock -> ByteBlock -> ByteBlock
export %extern add_long_bytes : ByteBlock -> ByteBlock -> HalfwordBlock
export %extern add_halfwords : HalfwordBlock -> HalfwordBlock -> HalfwordBlock
export %extern subtract_halfwords : HalfwordBlock -> HalfwordBlock -> HalfwordBlock
export %extern scale_halfwords : HalfwordBlock -> Bits32 -> HalfwordBlock
export %extern add_long_halfwords : HalfwordBlock -> HalfwordBlock -> WordBlock
export %extern add_words : WordBlock -> WordBlock -> WordBlock
export %extern subtract_words : WordBlock -> WordBlock -> WordBlock
export %extern scale_words : WordBlock -> Bits32 -> WordBlock

||| Constant shift, signed rounding, saturation to unsigned bytes.
export %extern round_halfwords_to_bytes : HalfwordBlock -> Bits32 -> ByteBlock
export %extern round_words_to_bytes : WordBlock -> Bits32 -> ByteBlock
