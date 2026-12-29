# H.264 4×4 integer inverse transform and luma reconstruction

## Purpose and type-system sketch

Start with one 4×4 block of signed, already scaled coefficients and 16
8-bit predictions. End with the signed residuals and the reconstructed
luma before deblocking. This is the ordinary 4×4 path with transform
bypass disabled. There is no entropy decoder or inverse quantizer here.

* Each of four pure projections maps four signed values to one signed
  value. Apply them to rows, then columns. First-pass sums are never
  normalized. An arithmetic right shift by one rounds negative odds
  toward minus infinity.
* Normalize a second-pass sum to a residual by adding 32 and shifting
  arithmetically by six. Reconstruct by adding the predicted byte and
  clipping the sum to [0,255]. Observe both outputs so that saturation
  cannot hide transform mistakes.
* Signed 16-bit coefficient inputs have magnitude at most 32,768.
  The first and second passes have magnitude at most 114,688 and
  401,408 respectively by the triangle inequality. Int32 suffices for
  both passes, rounding and clipping. Zero input preserves the prediction.
* The caller widens coefficients, routes row/column arguments through
  the four-register ABI, and writes results. Only the caller performs
  I/O. Reject incomplete input records. The exported leaf interface
  expresses widths, while the caller must respect the stated domains.

## Idriç attempt

Compile [H264Transform.idric](H264Transform.idric) with the Idriç pin in
dependencies.lock. ARMv7 already has a Word32 representation for Int32,
but the current scalar lowering accepts only Bits32 addition, subtraction
and logical right shift. Signed right shift needs its own instruction
selection and the same constant-count validation as logical shifts.

The unchanged [starting backend](https://github.com/fuego-ironworks/idric-arm-thumb/commit/436ee63ebc89c672909757d7c3052ef92f8f4c2a)
rejected the checked source at `%op +Int32(v0, v2)`. This patch shares
the low-word addition, subtraction and AND instructions with Bits32.
The IR now distinguishes arithmetic from logical shifts and rejects
nonconstant counts or counts outside 0–31. There is no C fallback.
The pinned frontend uses ASCII subtraction in this source.

The [Linux caller](../../../tests/arm/h264_transform.S) takes repeated
48-byte records on stdin. Each contains 16 little-endian signed
halfwords and 16 prediction bytes in raster order. Each 80-byte result
contains 16 little-endian signed words followed by 16 reconstructed
bytes. The caller sign-extends the input and transposes after each pass.
Four calls compute a row and another four a column. Each output also
needs one normalization and one reconstruction call, 64 calls per block.

## Build and replay

Use absolute paths in the following environment on x86-64 Linux. These
were the settings used locally, expressed relative to the named roots.
The compiler and matching API must already be built.

| Variable | Value |
| --- | --- |
| IDRIC | `<Idric>/_/build/exec/idris2` at 0e8cfdd1106ebdeffd01b6c519880ea3afc7dc35 |
| IDRIS2_PATH | `<Idric>/_/build/ttc` |
| IDRIS2_PREFIX | The prefix containing matching installed libraries under `idris2-0.8.0` |
| PATH | Prepend Chez Scheme 10.4.1 bin and LLVM 19 bin |
| ARM_CLANG | `<LLVM>/bin/clang`, beside llvm-objdump, llvm-objcopy and LLD |
| QEMU_ARM | Absolute path to qemu-arm |
| TRANSFORM_CASES | Directory containing corpus.in, corpus.out, stress.in, stress.out |

`make -C /absolute/arm transform-test` needs no TRANSFORM_CASES.
It typechecks, emits assembly twice, compares both outputs, disassembles
the Android object and runs the freestanding Linux test under QEMU.
[records.S](records.S) holds three pre-deblocking OpenH264 observations
from the [synthetic Android assets](https://github.com/isomorphisms/android-NDK/commit/31b7a97abb097d291c7ca23c6f985f0cc35acdcc),
seven DC controls, an odd-negative half and a pass-order discriminator.
Only strictly interior reference pixels are used to infer residuals by
subtracting the prediction.

`make -C /absolute/arm transform-replay` also verifies
[the four file digests](cases.sha256) and compares every byte with the
two full reference outputs. They come from the companion x86 example's
`replay.pi` and `stress.pi`. Record names are given above. The 4,402
matrix tests include deliberate out-of-profile intermediate widths.

## Observations

Clang 19.1.7 targeting armv7a-linux-androideabi21 produced ELF32 ARM
without undefined helpers. The high coefficient enters `inverse_first`
in r3. It spills to SP+12, reloads into r0 and shifts using
`ea4f 0060` (asr.w r0, r0, #1). The projections each allocate 40 bytes,
normalization 24 and reconstruction 80. All arithmetic stays in 32 bits.

Linux ARM under QEMU 10.0.13 Cortex-A9 matched all 12 standalone records,
16,476 OpenH264 blocks (5,282 at 720p and 11,194 at 1080p) and 4,402
matrix cases. Replacing ASR with LSR changed 258 of 960 standalone bytes.
The backend rejected a checked shift by 32. The existing `make verify`
suite also passed, including all 4,096 NEON prediction bytes. These are
separate from Android execution, physical A1 results or speed measurements.

| File in build/exec | SHA-256 |
| --- | --- |
| h264-transform.arm-thumb.S | `8cbdea3eb8480cfbbdc23f7a2a9591de07f96da37f7279ab8d131f0813114f4d` |
| h264-transform.o | `c5811850c22d36c9a93e88a115d4786ce5fbac2054990ab5f9675b722c475bd5` |
| h264-transform-test | `6bcf941234c1e9a953f07e1c9e29fd8261f51cc71f2dfc7970d75db01bf0dc48` |

## First remaining capability

A multi-result row would share common sums and avoid four separate
loads of each input. Expose four checked Int32 outputs to a caller-owned
buffer. Require the same block replay and verify that the new code writes
exactly 16 bytes per row, including with guard words on both sides.
