IDRIC ?= idris2
IDRIC_REVISION ?= 0e8cfdd11
ARM_CLANG ?= clang
ARM_TARGET ?= armv7a-linux-androideabi21
ARM_EXEC_TARGET ?= armv7a-linux-gnueabihf
QEMU_ARM ?= qemu-arm
ARM_OBJDUMP ?= $(dir $(ARM_CLANG))llvm-objdump
CORPUS ?=

BACKEND_SOURCES := $(wildcard src/Backend/ARMThumb/*.idr) src/RendererPrimitives.idr backend.ipkg renderer-primitives.ipkg
DRIVER := build/exec/idric-arm-thumb
PRINT_ASCII_ASSEMBLY := build/exec/print-ascii.arm-thumb.S
PRINT_ASCII_EXEC := build/exec/print-ascii
PRINT_ASCII_STDOUT := build/exec/print-ascii.stdout
PRINT_ASCII_EXPECTED := build/exec/print-ascii.expected
AFFINE_ASSEMBLY := build/exec/affine.arm-thumb.S
AFFINE_OBJECT := build/exec/affine.arm-thumb.o
OPERATIONS_ASSEMBLY := build/exec/operations.arm-thumb.S
OPERATIONS_OBJECT := build/exec/operations.arm-thumb.o
SELFTEST := build/exec/backend-selftest
INVALID_INT_LOG := build/exec/invalid-int.log
TOO_MANY_ARGS_LOG := build/exec/too-many-args.log
INVALID_RESULT_LOG := build/exec/invalid-result.log
DETERMINISM_A := build/exec/determinism-a.arm-thumb.S
DETERMINISM_B := build/exec/determinism-b.arm-thumb.S

.PHONY: check-compiler check driver print-ascii print-ascii-test examples inspect \
	reject reject-invalid-int reject-too-many-args reject-invalid-result assemble abi \
	semantic determinism source-test lowering-test assembly-test semantic-test \
	determinism-test numerical-test branching-spec-test test verify clean

check-compiler:
	@$(IDRIC) --version | grep -q '$(IDRIC_REVISION)' || { \
		echo "Expected Idriç compiler revision $(IDRIC_REVISION)"; \
		$(IDRIC) --version; \
		exit 1; \
	}

check: check-compiler
	$(IDRIC) --typecheck backend.ipkg

driver: $(DRIVER)

$(DRIVER): $(BACKEND_SOURCES)
	IDRIS2_INC_CGS= $(IDRIC) --typecheck renderer-primitives.ipkg
	$(IDRIC) --build backend.ipkg

$(PRINT_ASCII_ASSEMBLY): $(DRIVER) tests/characters/PrintASCII.idric
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir tests/characters \
		tests/characters/PrintASCII.idric -o print-ascii

$(PRINT_ASCII_EXEC): $(PRINT_ASCII_ASSEMBLY)
	$(ARM_CLANG) --target=$(ARM_EXEC_TARGET) -fuse-ld=lld -nostdlib -static \
		-march=armv7-a -mthumb -Wl,-e,_start -Wl,--no-dynamic-linker \
		$(PRINT_ASCII_ASSEMBLY) -o $(PRINT_ASCII_EXEC)

print-ascii: $(PRINT_ASCII_EXEC)

print-ascii-test: check-compiler $(PRINT_ASCII_EXEC)
	file $(PRINT_ASCII_EXEC) | grep -q 'ELF 32-bit.*ARM'
	readelf -h $(PRINT_ASCII_EXEC) | grep -q 'Class:.*ELF32'
	readelf -h $(PRINT_ASCII_EXEC) | grep -q 'Machine:.*ARM'
	readelf -A $(PRINT_ASCII_EXEC) | grep -q 'Tag_THUMB_ISA_use: Thumb-2'
	readelf -sW $(PRINT_ASCII_EXEC) | grep -q '_start'
	@test -z "$$(nm -u $(PRINT_ASCII_EXEC))"
	@set -e; \
	$(QEMU_ARM) -cpu cortex-a9 $(PRINT_ASCII_EXEC) > $(PRINT_ASCII_STDOUT); \
	printf 'x' > $(PRINT_ASCII_EXPECTED); \
	if ! cmp -s $(PRINT_ASCII_EXPECTED) $(PRINT_ASCII_STDOUT); then \
		echo 'PrintASCII output bytes differed; expected 78, got:'; \
		od -An -tx1 $(PRINT_ASCII_STDOUT); \
		exit 1; \
	fi; \
	test "$$(wc -c < $(PRINT_ASCII_STDOUT))" -eq 1

$(AFFINE_ASSEMBLY): $(DRIVER) examples/Affine.idric
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir examples examples/Affine.idric -o affine

$(OPERATIONS_ASSEMBLY): $(DRIVER) examples/Operations.idric
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir examples examples/Operations.idric -o operations

examples: $(AFFINE_ASSEMBLY) $(OPERATIONS_ASSEMBLY)

inspect: examples
	grep -q '^evaluate_affine:' $(AFFINE_ASSEMBLY)
	grep -q 'vmul.f32' $(AFFINE_ASSEMBLY)
	grep -q 'vadd.f32' $(AFFINE_ASSEMBLY)
	grep -q '^\.arch armv7-a' $(AFFINE_ASSEMBLY)
	grep -q '^\.thumb' $(AFFINE_ASSEMBLY)
	grep -q '^\.fpu vfpv3-d16' $(AFFINE_ASSEMBLY)
	grep -q '^float32_sub_test:' $(OPERATIONS_ASSEMBLY)
	grep -q '^float32_div_test:' $(OPERATIONS_ASSEMBLY)
	grep -q '^float32_neg_test:' $(OPERATIONS_ASSEMBLY)
	grep -q '^float32_abs_test:' $(OPERATIONS_ASSEMBLY)
	grep -q '^float32_sqrt_test:' $(OPERATIONS_ASSEMBLY)
	grep -q '^float32_load_test:' $(OPERATIONS_ASSEMBLY)
	grep -q '^float32_load_second:' $(OPERATIONS_ASSEMBLY)
	grep -q '^float32_identity:' $(OPERATIONS_ASSEMBLY)
	grep -q '^float32_first:' $(OPERATIONS_ASSEMBLY)
	grep -q '^float32_fourth:' $(OPERATIONS_ASSEMBLY)
	grep -q '^float32_sum_four:' $(OPERATIONS_ASSEMBLY)
	grep -q 'vsub.f32' $(OPERATIONS_ASSEMBLY)
	grep -q 'vdiv.f32' $(OPERATIONS_ASSEMBLY)
	grep -q 'vneg.f32' $(OPERATIONS_ASSEMBLY)
	grep -q 'vabs.f32' $(OPERATIONS_ASSEMBLY)
	grep -q 'vsqrt.f32' $(OPERATIONS_ASSEMBLY)
	grep -Eq 'add\.w[[:space:]]+r0, r0, r1, lsl #2' $(OPERATIONS_ASSEMBLY)
	grep -q 'movw' $(OPERATIONS_ASSEMBLY)

reject-invalid-int: $(DRIVER) tests/source/InvalidInt.idric
	@set -e; \
	if IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir tests/source \
		tests/source/InvalidInt.idric -o invalid_int > $(INVALID_INT_LOG) 2>&1; then \
		cat $(INVALID_INT_LOG); \
		echo 'Expected 64-bit Int source ABI to be rejected'; \
		exit 1; \
	fi
	grep -q 'arm-thumb rejected source ABI' $(INVALID_INT_LOG)
	grep -q 'unsupported source primitive type' $(INVALID_INT_LOG)
	test ! -e build/exec/invalid_int.arm-thumb.S

reject-too-many-args: $(DRIVER) tests/source/TooManyArgs.idric
	@set -e; \
	if IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir tests/source \
		tests/source/TooManyArgs.idric -o too_many_args > $(TOO_MANY_ARGS_LOG) 2>&1; then \
		cat $(TOO_MANY_ARGS_LOG); \
		echo 'Expected five-word source ABI to be rejected'; \
		exit 1; \
	fi
	grep -q 'arm-thumb rejected source ABI' $(TOO_MANY_ARGS_LOG)
	grep -q 'more than four one-word arguments' $(TOO_MANY_ARGS_LOG)
	test ! -e build/exec/too_many_args.arm-thumb.S

reject-invalid-result: $(DRIVER) tests/source/InvalidResult.idric
	@set -e; \
	if IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir tests/source \
		tests/source/InvalidResult.idric -o invalid_result > $(INVALID_RESULT_LOG) 2>&1; then \
		cat $(INVALID_RESULT_LOG); \
		echo 'Expected pointer result ABI to be rejected'; \
		exit 1; \
	fi
	grep -q 'arm-thumb rejected source ABI' $(INVALID_RESULT_LOG)
	grep -q 'result must be RendererPrimitives.Float32 or a 32-bit word' $(INVALID_RESULT_LOG)
	test ! -e build/exec/invalid_result.arm-thumb.S

reject: reject-invalid-int reject-too-many-args reject-invalid-result

$(AFFINE_OBJECT): $(AFFINE_ASSEMBLY)
	$(ARM_CLANG) --target=$(ARM_TARGET) -c -fPIC -march=armv7-a -mthumb \
		-mfpu=vfpv3-d16 -mfloat-abi=softfp $(AFFINE_ASSEMBLY) -o $(AFFINE_OBJECT)

$(OPERATIONS_OBJECT): $(OPERATIONS_ASSEMBLY)
	$(ARM_CLANG) --target=$(ARM_TARGET) -c -fPIC -march=armv7-a -mthumb \
		-mfpu=vfpv3-d16 -mfloat-abi=softfp $(OPERATIONS_ASSEMBLY) -o $(OPERATIONS_OBJECT)

assemble: $(AFFINE_OBJECT) $(OPERATIONS_OBJECT)

abi: assemble
	file $(AFFINE_OBJECT) | grep -q 'ELF 32-bit.*ARM'
	file $(OPERATIONS_OBJECT) | grep -q 'ELF 32-bit.*ARM'
	readelf -h $(AFFINE_OBJECT) | grep -q 'Class:.*ELF32'
	readelf -h $(AFFINE_OBJECT) | grep -q 'Machine:.*ARM'
	readelf -A $(AFFINE_OBJECT) | grep -q 'Tag_THUMB_ISA_use: Thumb-2'
	readelf -A $(AFFINE_OBJECT) | grep -q 'Tag_FP_arch: VFPv3-D16'
	readelf -sW $(AFFINE_OBJECT) | grep -q 'evaluate_affine'
	readelf -sW $(OPERATIONS_OBJECT) | grep -q 'float32_load_test'
	readelf -sW $(OPERATIONS_OBJECT) | grep -q 'float32_fourth'
	readelf -sW $(OPERATIONS_OBJECT) | grep -q 'float32_sum_four'
	@test -z "$$(nm -u $(AFFINE_OBJECT))"
	@test -z "$$(nm -u $(OPERATIONS_OBJECT))"

$(SELFTEST): $(AFFINE_ASSEMBLY) $(OPERATIONS_ASSEMBLY) tests/arm/backend_selftest.S
	$(ARM_CLANG) --target=$(ARM_EXEC_TARGET) -fuse-ld=lld -nostdlib -static \
		-march=armv7-a -mthumb -mfpu=vfpv3-d16 -mfloat-abi=softfp \
		-Wl,-e,_start -Wl,--no-dynamic-linker \
		$(AFFINE_ASSEMBLY) $(OPERATIONS_ASSEMBLY) tests/arm/backend_selftest.S \
		-o $(SELFTEST)

semantic: $(SELFTEST)
	file $(SELFTEST) | grep -q 'ELF 32-bit.*ARM'
	$(QEMU_ARM) -cpu cortex-a9 $(SELFTEST)

$(DETERMINISM_A): $(DRIVER) examples/Operations.idric
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir examples examples/Operations.idric -o determinism-a

$(DETERMINISM_B): $(DRIVER) examples/Operations.idric
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir examples examples/Operations.idric -o determinism-b

determinism: $(DETERMINISM_A) $(DETERMINISM_B)
	@cmp -s $(DETERMINISM_A) $(DETERMINISM_B) || { \
		diff -u $(DETERMINISM_A) $(DETERMINISM_B); \
		echo 'ARM Thumb assembly changed across identical compilations'; \
		exit 1; \
	}

branching-spec-test: check-compiler driver
	IDRIC="$(IDRIC)" bash tests/branching/check-current-boundary.sh

source-test: check reject
lowering-test: inspect
assembly-test: abi
semantic-test: semantic
determinism-test: determinism

# Preserve the broader numerical suite, but do not let it block the first
# executable-program milestone while its inherited failures are being repaired.
numerical-test: source-test lowering-test assembly-test semantic-test determinism-test

# The boring green gate: one real Idriç source program, one Thumb executable,
# exact one-byte observable behavior.
test: print-ascii-test numerical-test branching-spec-test

verify: test

clean:
	rm -rf build

# ARM-1: arithmetic comes only from the real source/ANF driver. The separate
# host oracle supplies data; the assembly harness reports actual result bytes.
WORD_ASSEMBLY := $(CURDIR)/build/exec/word-kernels.arm-thumb.S
WORD_OBJECT := $(CURDIR)/build/exec/word-kernels.arm-thumb.o
WORD_ORACLE := $(CURDIR)/build/exec/word-oracle
WORD_RUNNER := $(CURDIR)/build/exec/word-runner
WORD_VECTORS := $(CURDIR)/build/exec/word-vectors.S
WORD_EXPECTED := $(CURDIR)/build/exec/word-expected.bin
WORD_SELFTEST := $(CURDIR)/build/exec/word-selftest
WORD_GENERATED := $(CURDIR)/examples/autogenerated/mul-word-kernels
WORD_CORPUS_VECTORS := $(CURDIR)/build/exec/word-corpus-vectors.S
WORD_CORPUS_EXPECTED := $(CURDIR)/build/exec/word-corpus-expected.bin
WORD_CORPUS_REFUSALS := $(CURDIR)/build/exec/word-corpus-refusals.tsv
WORD_CORPUS_SELFTEST := $(CURDIR)/build/exec/word-corpus-selftest

.PHONY: mul-word-test mul-word-reject mul-word-mutants mul-word-identities
mul-word-identities: $(DRIVER)
	test -n "$(CORPUS)"
	test "$(filter /%,$(CORPUS))" = "$(CORPUS)"
	sha256sum "$(CORPUS)" > build/exec/word-shared-corpus.sha256
	grep -F '96e5ce0181dc92b269e444bc63c8f63684c56ad476474094b193ce4cd474f5f3' build/exec/word-shared-corpus.sha256
$(WORD_ASSEMBLY): $(DRIVER) tests/source/WordKernels.idric
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" ./$(DRIVER) --cg arm-thumb --source-dir tests/source tests/source/WordKernels.idric -o word-kernels

$(WORD_ORACLE): $(WORD_GENERATED)/Oracle.idr
	$(IDRIC) --cg chez --source-dir $(WORD_GENERATED) --output-dir $(CURDIR)/build/exec $< -o word-oracle

$(WORD_RUNNER): $(WORD_GENERATED)/Run.idr
	$(IDRIC) --cg chez --source-dir $(WORD_GENERATED) --output-dir $(CURDIR)/build/exec $< -o word-runner

$(WORD_VECTORS): $(WORD_ORACLE)
	$< words $(WORD_EXPECTED) > $@

$(WORD_CORPUS_VECTORS): $(WORD_ORACLE) | mul-word-identities
	$< corpus $(CORPUS) $(WORD_CORPUS_EXPECTED) $(WORD_CORPUS_REFUSALS) > $@

$(WORD_OBJECT): $(WORD_ASSEMBLY)
	$(ARM_CLANG) --target=$(ARM_TARGET) -c -fPIC -march=armv7-a -mthumb -mfpu=vfpv3-d16 -mfloat-abi=softfp $< -o $@

$(WORD_SELFTEST): $(WORD_ASSEMBLY) $(WORD_VECTORS) tests/arm/word_selftest.S
	$(ARM_CLANG) --target=$(ARM_EXEC_TARGET) -fuse-ld=lld -nostdlib -static -march=armv7-a -mthumb -mfpu=vfpv3-d16 -mfloat-abi=softfp -Wl,-e,_start -Wl,--no-dynamic-linker $(WORD_ASSEMBLY) $(WORD_VECTORS) tests/arm/word_selftest.S -o $@

$(WORD_CORPUS_SELFTEST): $(WORD_ASSEMBLY) $(WORD_CORPUS_VECTORS) tests/arm/word_selftest.S
	$(ARM_CLANG) --target=$(ARM_EXEC_TARGET) -fuse-ld=lld -nostdlib -static -march=armv7-a -mthumb -mfpu=vfpv3-d16 -mfloat-abi=softfp -Wl,-e,_start -Wl,--no-dynamic-linker $(WORD_ASSEMBLY) $(WORD_CORPUS_VECTORS) tests/arm/word_selftest.S -o $@

mul-word-reject: $(DRIVER) $(WORD_RUNNER)
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" $(WORD_RUNNER) reject $(CURDIR)/$(DRIVER) tests/source/WordShiftInvalid.idric word-shift-invalid $(CURDIR)/build/exec/word-shift-invalid
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" $(WORD_RUNNER) reject $(CURDIR)/$(DRIVER) tests/source/WordShiftDynamic.idric word-shift-dynamic $(CURDIR)/build/exec/word-shift-dynamic
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" $(WORD_RUNNER) reject-proof $(CURDIR)/$(DRIVER) tests/source/WordShiftInvalid.idric word-shift-corrupted $(CURDIR)/build/exec/word-shift-corrupted

mul-word-mutants: $(WORD_SELFTEST) $(WORD_RUNNER)
	mkdir -p $(CURDIR)/build/exec/word-mutants
	$(WORD_RUNNER) mutants $(ARM_CLANG) $(QEMU_ARM) $(WORD_ASSEMBLY) $(WORD_VECTORS) $(CURDIR)/tests/arm/word_selftest.S $(WORD_EXPECTED) $(CURDIR)/build/exec/word-mutants

mul-word-test: check-compiler mul-word-identities $(WORD_OBJECT) $(WORD_SELFTEST) $(WORD_CORPUS_SELFTEST) $(WORD_RUNNER) mul-word-reject mul-word-mutants
	readelf -h $(WORD_OBJECT) > build/exec/word.elf-header
	readelf -A $(WORD_OBJECT) > build/exec/word.attributes
	readelf -sW $(WORD_OBJECT) > build/exec/word.symbols
	$(ARM_OBJDUMP) -d $(WORD_SELFTEST) > build/exec/word.disassembly
	$(IDRIC) --version > build/exec/word-compiler-version.txt
	$(ARM_CLANG) --version > build/exec/word-assembly-toolchain.txt
	$(QEMU_ARM) --version > build/exec/word-execution-toolchain.txt
	readelf -h $(WORD_OBJECT) | grep -q 'Class:.*ELF32'
	readelf -h $(WORD_OBJECT) | grep -q 'Machine:.*ARM'
	readelf -A $(WORD_OBJECT) | grep -q 'Tag_THUMB_ISA_use: Thumb-2'
	test -z "$$(nm -u $(WORD_OBJECT))"
	test -z "$$(nm -u $(WORD_SELFTEST))"
	test -z "$$(nm -u $(WORD_CORPUS_SELFTEST))"
	grep -q 'umull' $(WORD_ASSEMBLY)
	grep -q 'adc.w' $(WORD_ASSEMBLY)
	grep -q 'sbc.w' $(WORD_ASSEMBLY)
	$(WORD_RUNNER) one $(QEMU_ARM) $(WORD_SELFTEST) $(WORD_EXPECTED) $(WORD_SELFTEST)
	$(WORD_RUNNER) one $(QEMU_ARM) $(WORD_CORPUS_SELFTEST) $(WORD_CORPUS_EXPECTED) $(WORD_CORPUS_SELFTEST)
	sha256sum tests/source/WordKernels.idric $(WORD_ASSEMBLY) $(WORD_OBJECT) $(WORD_SELFTEST) $(WORD_VECTORS) $(WORD_EXPECTED) > build/exec/word-identities.sha256
	sha256sum $(WORD_CORPUS_SELFTEST) $(WORD_CORPUS_VECTORS) $(WORD_CORPUS_EXPECTED) $(WORD_CORPUS_REFUSALS) >> build/exec/word-identities.sha256
	grep -F '1a2f9555466d898bc55e13ca49b218ca4dea6703357f80de7596346fd6eddc60' build/exec/word-identities.sha256
	grep -F '63866745e070fbc9d4c86c80c7f766ec7628095d9259df9130d4c2724423e4ac' build/exec/word-identities.sha256
	grep -F 'ad6ef7d1405c1b9d8f989828f276e2de71f8b862217313aa37fe50c7bb89dd79' build/exec/word-identities.sha256

# Compare actual ARM bytes to the 16 independently decoded reference pictures.
H264_EXAMPLE := examples/autogenerated/h264-luma
H264_OUTPUT := build/exec/h264
H264_FLAGS := -march=armv7-a -mthumb -mfpu=neon -mfloat-abi=softfp
H264_LINK := $(ARM_CLANG) --target=$(ARM_EXEC_TARGET) $(H264_FLAGS) -fuse-ld=lld -nostdlib -static -Wl,-e,_start -Wl,--no-dynamic-linker

.PHONY: h264-test h264-reject h264-source
verify: h264-test

# A backend diagnostic alone can also be produced for a frontend hole.
# Check the positive and negative programs independently before lowering.
h264-source: $(DRIVER)
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" $(IDRIC) --source-dir $(H264_EXAMPLE) --check $(H264_EXAMPLE)/H264Luma.idric
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" $(IDRIC) --source-dir tests/source --check tests/source/InvalidPackedShift.idric
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" $(IDRIC) --source-dir tests/source --check tests/source/InvalidPackedArgument.idric

$(H264_OUTPUT).arm-thumb.S: $(DRIVER) $(H264_EXAMPLE)/H264Luma.idric | h264-source
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" ./$(DRIVER) --cg arm-thumb --source-dir $(H264_EXAMPLE) $(H264_EXAMPLE)/H264Luma.idric -o h264

h264-reject: h264-source
	@rm -f $(H264_OUTPUT)-bad-shift.arm-thumb.S $(H264_OUTPUT)-bad-argument.arm-thumb.S
	! IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" ./$(DRIVER) --cg arm-thumb --source-dir tests/source tests/source/InvalidPackedShift.idric -o h264-bad-shift > $(H264_OUTPUT)-bad-shift.log 2>&1
	grep -F 'Invalid packed narrowing shift for Halfwords: 9' $(H264_OUTPUT)-bad-shift.log
	test ! -e $(H264_OUTPUT)-bad-shift.arm-thumb.S
	! IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" ./$(DRIVER) --cg arm-thumb --source-dir tests/source tests/source/InvalidPackedArgument.idric -o h264-bad-argument > $(H264_OUTPUT)-bad-argument.log 2>&1
	grep -F 'packed blocks are return-only' $(H264_OUTPUT)-bad-argument.log
	test ! -e $(H264_OUTPUT)-bad-argument.arm-thumb.S

h264-test: check-compiler $(H264_OUTPUT).arm-thumb.S h264-reject
	$(ARM_CLANG) --target=$(ARM_TARGET) $(H264_FLAGS) -fPIC -c $(H264_OUTPUT).arm-thumb.S -o $(H264_OUTPUT).o
	readelf -A $(H264_OUTPUT).o | grep 'Tag_Advanced_SIMD_arch: NEON'
	test -z "$$(nm -u $(H264_OUTPUT).o)"
	$(H264_LINK) $(H264_OUTPUT).arm-thumb.S tests/arm/h264_selftest.S -o $(H264_OUTPUT)-test
	$(QEMU_ARM) -cpu cortex-a9 $(H264_OUTPUT)-test > $(H264_OUTPUT)-actual.bin
	test "$$(wc -c < $(H264_OUTPUT)-actual.bin)" -eq 4096
	od -An -v -tx1 -w64 $(H264_OUTPUT)-actual.bin | tr -d ' ' > $(H264_OUTPUT)-actual.hex
	cmp $(H264_EXAMPLE)/reference.hex $(H264_OUTPUT)-actual.hex
	sha256sum $(H264_OUTPUT)-actual.bin
	# With the rounding step removed, the same successful execution must disagree.
	sed 's/vqrshrun.s16/vqshrun.s16/g' $(H264_OUTPUT).arm-thumb.S > $(H264_OUTPUT)-truncated.S
	$(H264_LINK) $(H264_OUTPUT)-truncated.S tests/arm/h264_selftest.S -o $(H264_OUTPUT)-truncated
	$(QEMU_ARM) -cpu cortex-a9 $(H264_OUTPUT)-truncated > $(H264_OUTPUT)-truncated.bin
	test "$$(wc -c < $(H264_OUTPUT)-truncated.bin)" -eq 4096
	@status=0; cmp -s $(H264_OUTPUT)-actual.bin $(H264_OUTPUT)-truncated.bin || status=$$?; test $$status -eq 1

# Same checked Int32 leaves and stream protocol as the A64 selector.
TRANSFORM_EXAMPLE := examples/autogenerated/h264-transform
TRANSFORM_ASSEMBLY := build/exec/h264-transform.arm-thumb.S
TRANSFORM_CALLER := tests/arm/h264_transform.S
TRANSFORM_ANDROID := $(ARM_CLANG) --target=$(ARM_TARGET) -march=armv7-a -mthumb -mfloat-abi=softfp
TRANSFORM_LINK := $(ARM_CLANG) --target=$(ARM_EXEC_TARGET) -march=armv7-a -mthumb -mfloat-abi=softfp
TRANSFORM_QEMU := $(QEMU_ARM) -cpu cortex-a9
TRANSFORM_COMPILE := ./$(DRIVER) --cg arm-thumb
TRANSFORM_SUFFIX := arm-thumb

.PHONY: transform-source
verify: transform-test
transform-source: check-compiler $(DRIVER)
	$(IDRIC) --check --source-dir $(TRANSFORM_EXAMPLE) $(TRANSFORM_EXAMPLE)/H264Transform.idric
	$(IDRIC) --check --source-dir tests/source tests/source/InvalidSignedShift.idric
	rm -f build/exec/bad-signed-shift.arm-thumb.S
	! $(TRANSFORM_COMPILE) --source-dir tests/source tests/source/InvalidSignedShift.idric -o bad-signed-shift > build/exec/bad-signed-shift.log 2>&1
	grep -F 'Word shifts require a constant count from 0 through 31' build/exec/bad-signed-shift.log
	test ! -e build/exec/bad-signed-shift.arm-thumb.S

include tests/transform.mk
