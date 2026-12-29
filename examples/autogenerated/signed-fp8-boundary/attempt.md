# Signed FP8 and the unsigned research codec at the ARM source boundary

Work envelope: https://github.com/isomorphisms/flexible-pipes/issues/83

## Types and purpose

E4M3 and E5M2 are different signed eight-bit numerical codebooks. Their
conversion and arithmetic functions keep their respective types. OotomoE5M3
is a separate positive-only eight-bit storage codec. It has conversion
functions but no arithmetic instance, implicit conversion to FP8, or bare
E5M3 compatibility alias at the ARM ABI.

Required signatures include E4M3 → E4M3, E5M2 → E5M2,
OotomoE5M3 → RendererPrimitives.Float32, and
RendererPrimitives.Float32 → OotomoE5M3Encoding. The latter is a checked
word. Payloads 0 through 255 preserve every storage code, and 256 signals
that the input was outside [2⁻¹⁵, 2¹⁷). Observation has type
OotomoE5M3Encoding → RendererPrimitives.Float32 and yields quiet NaN on
refusal. A checked word cannot be passed directly to the raw byte decoder.

The source arithmetic probes have type F → F → F for each of E4M3 and
E5M2. They include (x + h) + h with h equal to half the spacing at 1.
Rounding at each operation leaves 1 unchanged. Rounding only once moves
one code above 1.

A function returning E4M3 cannot return an E5M2 or OotomoE5M3 value.
A historical Prelude E5M3 parameter must produce the named ambiguity
diagnostic before any ARM assembly is emitted.

Two further tests exercise distinct refusals. A test-local UE5M3 wrapper
around Bits8 has type UE5M3 → UE5M3 at the export and must be rejected by
the ABI. It supplies no PTX implementation. A proposed OotomoE5M3 →
OotomoE5M3 → OotomoE5M3 addition must fail to find a Num instance.

The eight negative `.idric` fixtures deliberately violate these boundaries. The
positive control is the existing checked `examples/Scalars.idric`, including
the signed E4M3/E5M2 source arithmetic exports and explicit storage exports.

## Host acceptance interface

`CheckBoundaries.idr` is an explicit Idris compatibility helper for the pinned
historical compiler API. It executes the actual source compiler, requires a
successful positive control, and checks each rejected fixture's nonzero status,
specific type diagnostic, and absent assembly artifact. It is not a substitute
ARM implementation or a Python/Bash test script.

The historical parser at Idriç ad674be3e2f0eade5cd007c419a0f0c048548d6a
accepts the older source vocabulary and predates canonical Text/Number/≟.
The `.idr` compatibility helper deliberately retains String and == at this
boundary; the test programs remain `.idric`. No canonical compiler integration
is inferred. System.run is the pinned library's process/capture interface:
argv is escaped by System.Escape, and its sole additional shell operation is
fixed stderr-to-stdout capture. No authored shell procedure is supplied.

## Verification and remaining language work

The required `verify` workflow checks out the actual PR head, compiles this
helper with the pinned compiler, then runs the positive and negative source
controls. Its logs are the execution evidence, not this attempt record.
The source-to-Thumb and QEMU tests run first, including checks of the
ordinary operators on every finite pair, independent codebooks and
deliberately broken copies. The substitution test rebuilds the compiler
with only the E4M3 Prelude addition rule changed to subtraction and asks
the original renderer test and the ordinary source test to distinguish it.

The first compiled rejection helper exposed a historical driver failure:
an output-generation UserError could be printed while the process exited zero.
The backend now catches its output-generation failure, reports it, and exits
nonzero. The original nonzero-status assertion is retained. The helper also
prints captured compiler output if that assertion fails again.

The next compiler boundary is canonical Idriç's owned Float32 source/IR
contract. The current canonical FP8 reference types and the historical
Float32/Float16 prelude are distinct lines. A canonical-source-to-ARM receipt
requires reconciling that compiler seam rather than importing the historical
branch wholesale or substituting Double. Host helper execution, assembly,
QEMU, and physical device behavior remain separate evidence levels.

## Construction at the ARM export

The pinned .idr compiler API calls its binary32 primitive Float. The .idric
spelling Float means Float16, so these sources use Binary32Carrier, a transparent
alias for the primitive defined in the existing .idr compatibility module. Use the nominal
Prelude e4m3_from_float or e5m2_from_float before the ordinary addition.
A carrier at 17/16 or 9/8, respectively, first rounds to one. Subtracting
one must then produce zero. The next binary32 value must produce 1/8 or 1/4.
The Thumb test includes both signs, and separate exports observe a conversion
back to Float. A raw constructor cannot reinterpret a Float word as a byte.
Both negative exports must fail for that reason and leave no assembly.

This change covers ARM lowering against the pinned API. It does not make
the raw record constructors private on other compiler backends or provide
a maintained replacement Prelude package.
