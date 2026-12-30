# Intra pictures from an independent encoder

## Type sketch

The input to decode_intra is one unescaped IDR slice including its NAL header and byte length. The output is one disjoint writable YUV420p picture, 320×240, 115200 bytes. Return zero only after reading the stop bit, padding and all macroblocks. The caller checks the stream configuration, sizes and framing. The generated Thumb function uses a fixed workspace and no OS services.

A token selects zero to sixteen coefficients and zero to three trailing ones. Each 4×4 coefficient array is indexed in raster order. Decode residuals using neighbouring nonzero counts. Predict from available reconstructed pixels and clip to 8 bits after adding the inverse transform. The test is equality of every output byte with FFmpeg on the same x264 stream. FFmpeg and x264 run on the build host only.

We need bounded lookup of immutable decoding tables in the structured ARM emitter. The previous emitter only has mutable stack tables. Keep the code generator independent of any particular entropy code.

## From x264 to ARM

The build host feeds the same [CC0 recording](https://github.com/shotstack/test-media/blob/b790a2b72325feecd189291c52663ed8123b1839/captioning/README.md)
as the [reference-frame example](../avc-player/attempt.md) to stock x264 through FFmpeg.
The ultrafast preset, single thread, key interval of one and fixed QP 26 give
a single independently coded I slice per picture. Each uses 300 Intra16×16
macroblocks. Both planes of chroma have AC and DC coefficients. Filtering
is disabled in the stream. No bitstream edits, decoded samples or encoder
decisions are passed to the generated program.

[Intra.idric](Intra.idric) exports the shared `intra_program`.
[Generate.idric](Generate.idric) selects the Thumb emitter. [Shared.idr](Shared.idr)
supplies the bounded bit reader. [Cavlc.idr](Cavlc.idr) turns the codewords
in [ITU-T H.264 (11/2007)](https://www.itu.int/rec/T-REC-H.264-200711-S/en)
section 9.2 into prefix trees at generation time. Decoding selects the
coefficient token by neighbouring counts, reads signs, adaptive suffixes
and zero runs, then restores raster order. [Reconstruct.idr](Reconstruct.idr)
implements the spatial prediction and inverse scaling and transforms from
sections 8.3 and 8.5. Zero-AC tiles use only their DC adjustment.

The structured emitter's new Lookup operation uses an unsigned length check
and a PC-relative table address. The same read-only words accompany the
function in an Android shared library and a freestanding ARM executable.
The routine has no system calls or external symbols. Its stack workspace
reserves 3,460 bytes plus saved registers and eight bytes per nested helper.
The caller must provide a valid nonoverlapping output buffer and check
parameter sets. The harness scans for IDR units. The Android adapter checks
framing, configuration and order separately.

## Verification

Run `make verify` here with IDRIC set to the pinned compiler executable
and ARM_CLANG and QEMU_ARM pointing to the host assembler driver and ARM
emulator. The target regenerates [decode_intra.S](decode_intra.S), compares
the entire listing, runs 19 coefficient cases, four constant-table boundary
cases and the prediction and transform checks. It rejects every slice with
its last byte missing, poisons the output and then decodes the intact slice.
An independent FFmpeg decode of the same compressed bytes supplies the
reference for all 17,280,000 output bytes. Use `make stress` for flat colour,
testsrc2, moving checkerboards with different phases for Y, U and V, and
seeded noise. Each stream is 150 frames.

The first full comparison found a mismatch at byte 25. The last two outputs
of the luma DC Hadamard pass were exchanged. The regression vectors now
distinguish those outputs in both directions. Reintroducing the exchange
fails the transform test. During generation, the compiler also rejected an
unbounded recursive code tree. Bounding it by the longest 16-bit code
allowed the totality check to pass.

With Idriç 0e8cfdd11, FFmpeg 7.1.6 and Cortex-A9 emulation, the first clip
produced these values. Exact x264 output can change across installations.

| Item | Bytes | SHA-256 |
| --- | ---: | --- |
| Annex B | 1527591 | 597dc126eadfdec89ad450c7654a5da65d1b179316dd94cb6ba298aabb4b9cff |
| ARM listing | 71072 | 72c8ecebb8ad0455cd0dd99a3ea0c25a896a790e27c8d33bbceccae29258fad5 |
| Decoded YUV | 17280000 | 60caf893c521db6f4f25702245a5c008deaf3add70ce5ccb72bd0cb1282d5df3 |

A second ten-second segment without the optional encoder message and the
four stress streams also matched the independent reference. All 900 truncated
slices were rejected. The original IDR plus 149 P pictures still pass their
separate test. The formats remain distinct. This x264 path cannot decode
I4×4, P or B slices, CABAC, other quantizers, enabled deblocking or arbitrary
MP4 files. A useful next test is an x264 stream that mixes 4×4 and 16×16
luma prediction while retaining these CAVLC and transform checks.
