# ARM/Thumb backend tests

The backend test suite is layered so failures point at the contract that broke.

- `make source-test` — typecheck the backend and verify source-ABI rejection diagnostics.
- `make lowering-test` — compile real `.idric` fixtures and inspect required Thumb/VFP lowering.
- `make assembly-test` — assemble Android-target ELF32 ARM objects and inspect ABI attributes, symbols, and undefined references. A deliberately unresolved word must fail the same empty-output test and identify the missing symbol.
- `make semantic-test` — link generated assembly into a no-libc ARM executable and execute it under QEMU with exact Float32 bit checks.
- `make determinism-test` — compile the same fixture twice and require byte-identical emitted assembly.
- `make test` / `make verify` — run the complete suite.

`tests/source/` contains acceptance-boundary fixtures. `tests/arm/backend_selftest.S` is the runtime oracle for generated code. Each semantic failure exits with a distinct nonzero code so the failing primitive or ABI case is identifiable.

Exact Float32 checks currently include ordinary arithmetic, signed zero, exact fractional/negative results, buffer loads, identity/unused arguments, and the four-register one-word softfp argument boundary. NaN payload behavior is intentionally not asserted until that bit-level contract is specified.


## Signed FP8 and positive-only storage

`make fp8-semantic` runs two freestanding Thumb programs under QEMU.

- `fp8_source.S` calls ordinary source operators separately from the
  renderer primitives. Two consecutive additions of half a step at one
  distinguish rounding after each operation from a final cast. The test
  also checks all 256 unsigned storage midpoints and rejects invalid
  inputs, including zero produced by subtracting equal values.
- `fp8_oracle.S` constructs expected binary32 words independently of the
  backend. It checks all 512 signed codes, 502 finite encodes, and the
  exact midpoint and both binary32 neighbors at 498 signed boundaries.
  It also checks finite overflow, subnormal underflow and all eight
  NaN re-encodings.
- The same oracle calls each ordinary signed operator for every finite
  ordered input pair, including both signs of zero. That gives 64,516
  E4M3 pairs and 61,504 E5M2 pairs, or 504,080 calls. Both paths use
  VFP for the one binary32 operation. The reference decodes from the
  table and binary-searches adjacent midpoints for the nearest result,
  independently of the compiler's conversion routines.

`make fp8-mutations` runs both clean programs and builds a second compiler
in an isolated directory. Only ordinary E4M3 addition is redirected to
subtraction. The renderer selftest must still pass, while the ordinary
source test must exit at check 21. Five separate edits to emitted code
break midpoint handling, E4M3 and E5M2 NaN decoding, finite overflow and
storage refusal. Each copy must link and exit at its intended check
(4, 6, 16, 8 and 40 respectively). `make verify` includes this target.
The workflow additionally compiles the source acceptance helper, which
requires fresh output for the positive case and checks six rejection
diagnostics, nonzero status and absence of assembly.

## E3M2 observational residual measurements

`make e3m2-observe` executes E3M2 arithmetic in the generated Thumb program and
prints the reference value, observed E3M2 value, and numerical residual
(`observed - reference`). The numerical residual is deliberately not a pass/fail
criterion.

The cases include add/subtract/multiply/divide, square, cube, square root, the recovered 14-by-26 Dakota sweep measurement-model Jacobian, a planar rotation using
the same steering-ratio angle as the caster work, and the two-position caster
multiplier. The runner only fails if the program cannot execute or does not emit
the expected number of observation payloads.


The Jacobian observation deliberately quantizes all 364 named partial
derivatives before executing a 14-by-26 matrix-vector product. At the current
E3M2 scale, 278 of the 364 matrix entries become zero; that loss is reported as
part of the measurement rather than treated as a test failure.

## OotomoE5M3 observational residual measurements

`make ootomo_e5m3-observe` exercises the Ootomo-Naruse unsigned OotomoE5M3 storage
conversion without inventing native OotomoE5M3 arithmetic. Positive arithmetic cases
are stored as OotomoE5M3, decoded to Float32 for the operation, stored back to OotomoE5M3,
then decoded for observation. The runner prints reference, observed value, and
the numerical residual (`observed - reference`) without grading that residual.

The same 14-by-26 Dakota measurement-model Jacobian is exercised with nonzero
magnitudes stored as OotomoE5M3. Because this OotomoE5M3 has neither a sign bit nor a
distinguished zero, signs and structural zeros are carried as separate test
metadata. The matrix-vector multiply and accumulation are Float32, and the
signed result remains Float32 rather than being forced into an unsigned storage
format.

The rotation and caster cases use the same physical inputs as the E3M2 observer.
