# Compile a field search from source

Give both backends the same ordinary Idriç function
`find_delimiter : InputSpan → Bits32`. Byte zero selects tab, line feed
or comma. Return the first matching payload offset in 0 through 255.
Return 256 for an invalid selector or an exhausted search. A failed
checked read also fails the search. The caller gets one result byte on
success and keeps its previous byte on any failure.

The input belongs to the caller. The only primitive needed is
`read_byte : InputSpan → Bits32 → Bits32`. Function calls, literal
matches, arithmetic and tail recursion should come from the compiler.
No emitter imports or target branches belong in the search.

Link the generated Android objects into the existing freestanding
delimiter test on ARMv7 and AArch64. Run every selector, final-byte
match, truncation and failure case. Changing the comma in the source
must fail the caller. Unsupported programs must fail at compilation
without emitting assembly. Keep the earlier hand-built example as a
separate test of the representation. Never fall back to it here.

The next example advances several pieces of state together. Longer
term, the video decoder needs more than a single byte of output and
read-only input.

## Locate an Annex B start code

[StartCode.idric](StartCode.idric) exports `find_start_code : InputSpan → Bits32`.
Find the first `00 00 01` triple starting at offset 0 through 255. The
offset identifies the triple itself, so `00 00 00 01` yields 1. Return
256 at the search limit. An incomplete window fails the checked read.
Both failures must leave the destination untouched.

At offset `n` the window holds the bytes at `n + 1` and `n`, in that
order. Read the byte at `n + 2`. The first two bytes sum to zero exactly
when both are zero. Multiplying their sum by 256 and adding the third
byte gives 1 exactly for a start code. On a miss the next call needs the
new byte and the **old** first argument of the pair. Updating the pair
in place from left to right would duplicate the new byte.

Link each generated object to [check_start.c](check_start.c). Its reference
compares three bytes directly. Check the status, offset and guard bytes
for every representable offset and its one-byte truncation, a first match
just beyond the limit, overlapping zero runs, repeated prefixes and short
binary inputs. The 1,544 calls include all 1,024 five-byte sequences
over `00`, `01`, `03` and `ff`. A generated loop that overwrites the
first window argument before reading its old value will incorrectly
report a match for `03 03 00 01 ff`. This checks only the start code.
Parsing the following NAL is a separate operation.

With an Annex B stream, compare every search to the reference and
continue just after the matched triple. A full unsuccessful window
advances by 256 bytes, retaining the last two bytes for the next probe.

## Measure the absolute difference between two samples

`sample_distance : InputSpan → Bits32` takes two bytes. A difference
greater than 255 means unsigned subtraction wrapped. Negate that
difference to recover the magnitude. The result is always a byte.
Compare against ordinary integer absolute difference for all 65,536
pairs. An accidental signed comparison would misclassify every pair
with the smaller sample first.

## Thumb run

The local run used Idriç `e9262d6d3`, Clang 19.1.7 and QEMU 10.0.13
with a Cortex-A9 CPU. The API install omitted two transitive modules,
`Compiler.MathematicalExport` and `Compiler.MathematicalIR`. Adding
that same compiler's `_/build/ttc` to `IDRIS2_PATH` supplied both.
CI uses the repository's pinned `0e8cfdd11`.

All 1,545 delimiter probes, 1,544 start-code probes and 65,536 sample
pairs passed. The caller also agreed on every window of both A1 APK
streams. The camera stream contained 152 triples in 2,165,871 bytes.
The x264 stream contained 601 in 1,527,591 bytes. This measures parsing
correctness under emulation. It gives no device timing.

Changing comma to period gave exit 1. Repeating the newest byte in
the recursive call gave exit 3. In a separate run I changed one load
in the generated Thumb assembly to copy the new byte in place of the
old window byte. The same caller again exited 3. Five well-typed
rejection fixtures each failed compilation without emitting assembly.
