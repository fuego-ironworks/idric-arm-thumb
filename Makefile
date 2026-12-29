IDRIC ?= idris2
IDRIC_REVISION ?= ad674be3e
ARM_CLANG ?= clang
ARM_TARGET ?= armv7a-linux-androideabi21
ARM_EXEC_TARGET ?= armv7a-linux-gnueabihf
QEMU_ARM ?= qemu-arm
NM ?= nm

BACKEND_SOURCES := $(wildcard src/Backend/ARMThumb/*.idr) src/RendererPrimitives.idr backend.ipkg
DRIVER := build/exec/idric-arm-thumb
PRINT_ASCII_ASSEMBLY := build/exec/print-ascii.arm-thumb.S
PRINT_ASCII_EXEC := build/exec/print-ascii
PRINT_ASCII_STDOUT := build/exec/print-ascii.stdout
PRINT_ASCII_EXPECTED := build/exec/print-ascii.expected
AFFINE_ASSEMBLY := build/exec/affine.arm-thumb.S
AFFINE_OBJECT := build/exec/affine.arm-thumb.o
OPERATIONS_ASSEMBLY := build/exec/operations.arm-thumb.S
OPERATIONS_OBJECT := build/exec/operations.arm-thumb.o
SCALARS_ASSEMBLY := build/exec/scalars.arm-thumb.S
SCALARS_OBJECT := build/exec/scalars.arm-thumb.o
SELFTEST := build/exec/backend-selftest
SCALAR_SELFTEST := build/exec/scalar-selftest
E3M2_OBSERVER := build/exec/e3m2-observer
OOTOMO_E5M3_OBSERVER := build/exec/ootomo_e5m3-observer
INVALID_INT_LOG := build/exec/invalid-int.log
TOO_MANY_ARGS_LOG := build/exec/too-many-args.log
INVALID_RESULT_LOG := build/exec/invalid-result.log
DETERMINISM_A := build/exec/determinism-a.arm-thumb.S
DETERMINISM_B := build/exec/determinism-b.arm-thumb.S

.PHONY: check-compiler check driver print-ascii print-ascii-test examples inspect \
	reject reject-invalid-int reject-too-many-args reject-invalid-result assemble abi \
	semantic scalar-semantic fp8-semantic fp8-mutations fp8-lowering-mutation determinism source-test lowering-test assembly-test semantic-test \
	determinism-test numerical-test branching-spec-test e3m2-observe ootomo_e5m3-observe test verify clean

# Keep the nm command separate so a tool error fails even the negative case.
# A named control must fail the same emptiness test and expose that symbol.
define check_symbols
	$(NM) -u $(1) > $(1).undefined
	$(if $(2),! )test ! -s $(1).undefined
	$(if $(2),grep -w '$(2)' $(1).undefined)
endef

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
	$(call check_symbols,$(PRINT_ASCII_EXEC))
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

$(SCALARS_ASSEMBLY): $(DRIVER) examples/Scalars.idric
	IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir examples examples/Scalars.idric -o scalars

examples: $(AFFINE_ASSEMBLY) $(OPERATIONS_ASSEMBLY) $(SCALARS_ASSEMBLY)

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
	grep -q '^bits8_add_test:' $(SCALARS_ASSEMBLY)
	grep -q '^float16_add_test:' $(SCALARS_ASSEMBLY)
	grep -q '^e4m3_add_test:' $(SCALARS_ASSEMBLY)
	grep -q '^e5m2_add_test:' $(SCALARS_ASSEMBLY)
	grep -q '^e3m2_add_test:' $(SCALARS_ASSEMBLY)
	grep -q '^float16_source_add_test:' $(SCALARS_ASSEMBLY)
	grep -q '^e4m3_source_add_test:' $(SCALARS_ASSEMBLY)
	grep -q '^e5m2_source_add_test:' $(SCALARS_ASSEMBLY)
	grep -q '^e3m2_source_add_test:' $(SCALARS_ASSEMBLY)
	grep -q '^ootomo_e5m3_to_f32_test:' $(SCALARS_ASSEMBLY)
	grep -q '^\.Lscalar_decode_generic:' $(SCALARS_ASSEMBLY)
	grep -q '^\.Lscalar_encode_generic:' $(SCALARS_ASSEMBLY)
	grep -q 'uxtb' $(SCALARS_ASSEMBLY)
	grep -q 'uxth' $(SCALARS_ASSEMBLY)
	grep -q 'vsub.f32' $(OPERATIONS_ASSEMBLY)
	grep -q 'vdiv.f32' $(OPERATIONS_ASSEMBLY)
	grep -q 'vneg.f32' $(OPERATIONS_ASSEMBLY)
	grep -q 'vabs.f32' $(OPERATIONS_ASSEMBLY)
	grep -q 'vsqrt.f32' $(OPERATIONS_ASSEMBLY)
	grep -Eq 'add\.w[[:space:]]+r0, r0, r1, lsl #2' $(OPERATIONS_ASSEMBLY)
	grep -q 'movw' $(OPERATIONS_ASSEMBLY)

reject-invalid-int: $(DRIVER) tests/source/InvalidInt.idric
	@rm -f build/exec/invalid_int.arm-thumb.S
	@! IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir tests/source \
		tests/source/InvalidInt.idric -o invalid_int > $(INVALID_INT_LOG) 2>&1
	grep -q 'arm-thumb rejected source ABI' $(INVALID_INT_LOG)
	grep -q 'unsupported source primitive type' $(INVALID_INT_LOG)
	@test ! -e build/exec/invalid_int.arm-thumb.S

reject-too-many-args: $(DRIVER) tests/source/TooManyArgs.idric
	@rm -f build/exec/too_many_args.arm-thumb.S
	@! IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir tests/source \
		tests/source/TooManyArgs.idric -o too_many_args > $(TOO_MANY_ARGS_LOG) 2>&1
	grep -q 'arm-thumb rejected source ABI' $(TOO_MANY_ARGS_LOG)
	grep -q 'more than four one-word arguments' $(TOO_MANY_ARGS_LOG)
	@test ! -e build/exec/too_many_args.arm-thumb.S

reject-invalid-result: $(DRIVER) tests/source/InvalidResult.idric
	@rm -f build/exec/invalid_result.arm-thumb.S
	@! IDRIS2_PATH="$(CURDIR)/build/ttc:$${IDRIS2_PATH}" \
		./$(DRIVER) --cg arm-thumb --source-dir tests/source \
		tests/source/InvalidResult.idric -o invalid_result > $(INVALID_RESULT_LOG) 2>&1
	grep -q 'arm-thumb rejected source ABI' $(INVALID_RESULT_LOG)
	grep -q 'result must be a supported scalar value' $(INVALID_RESULT_LOG)
	@test ! -e build/exec/invalid_result.arm-thumb.S

reject: reject-invalid-int reject-too-many-args reject-invalid-result

$(AFFINE_OBJECT): $(AFFINE_ASSEMBLY)
	$(ARM_CLANG) --target=$(ARM_TARGET) -c -fPIC -march=armv7-a -mthumb \
		-mfpu=vfpv3-d16 -mfloat-abi=softfp $(AFFINE_ASSEMBLY) -o $(AFFINE_OBJECT)

$(OPERATIONS_OBJECT): $(OPERATIONS_ASSEMBLY)
	$(ARM_CLANG) --target=$(ARM_TARGET) -c -fPIC -march=armv7-a -mthumb \
		-mfpu=vfpv3-d16 -mfloat-abi=softfp $(OPERATIONS_ASSEMBLY) -o $(OPERATIONS_OBJECT)

$(SCALARS_OBJECT): $(SCALARS_ASSEMBLY)
	$(ARM_CLANG) --target=$(ARM_TARGET) -c -fPIC -march=armv7-a -mthumb \
		-mfpu=vfpv3-d16 -mfloat-abi=softfp $(SCALARS_ASSEMBLY) -o $(SCALARS_OBJECT)

assemble: $(AFFINE_OBJECT) $(OPERATIONS_OBJECT) $(SCALARS_OBJECT)

abi: assemble
	file $(AFFINE_OBJECT) | grep -q 'ELF 32-bit.*ARM'
	file $(OPERATIONS_OBJECT) | grep -q 'ELF 32-bit.*ARM'
	file $(SCALARS_OBJECT) | grep -q 'ELF 32-bit.*ARM'
	readelf -h $(AFFINE_OBJECT) | grep -q 'Class:.*ELF32'
	readelf -h $(AFFINE_OBJECT) | grep -q 'Machine:.*ARM'
	readelf -A $(AFFINE_OBJECT) | grep -q 'Tag_THUMB_ISA_use: Thumb-2'
	readelf -A $(AFFINE_OBJECT) | grep -q 'Tag_FP_arch: VFPv3-D16'
	readelf -sW $(AFFINE_OBJECT) | grep -q 'evaluate_affine'
	readelf -sW $(OPERATIONS_OBJECT) | grep -q 'float32_load_test'
	readelf -sW $(OPERATIONS_OBJECT) | grep -q 'float32_fourth'
	readelf -sW $(OPERATIONS_OBJECT) | grep -q 'float32_sum_four'
	readelf -sW $(SCALARS_OBJECT) | grep -q 'float16_add_test'
	readelf -sW $(SCALARS_OBJECT) | grep -q 'e4m3_add_test'
	readelf -sW $(SCALARS_OBJECT) | grep -q 'ootomo_e5m3_to_f32_test'
	$(call check_symbols,$(AFFINE_OBJECT))
	$(call check_symbols,$(OPERATIONS_OBJECT))
	$(call check_symbols,$(SCALARS_OBJECT))
	printf '%s\n' '.word deliberately_unresolved' | $(ARM_CLANG) --target=$(ARM_TARGET) \
		-c -x assembler - -o build/exec/unresolved.o
	$(call check_symbols,build/exec/unresolved.o,deliberately_unresolved)

$(SELFTEST): $(AFFINE_ASSEMBLY) $(OPERATIONS_ASSEMBLY) tests/arm/backend_selftest.S
	$(ARM_CLANG) --target=$(ARM_EXEC_TARGET) -fuse-ld=lld -nostdlib -static \
		-march=armv7-a -mthumb -mfpu=vfpv3-d16 -mfloat-abi=softfp \
		-Wl,-e,_start -Wl,--no-dynamic-linker \
		$(AFFINE_ASSEMBLY) $(OPERATIONS_ASSEMBLY) tests/arm/backend_selftest.S \
		-o $(SELFTEST)

semantic: $(SELFTEST)
	file $(SELFTEST) | grep -q 'ELF 32-bit.*ARM'
	$(QEMU_ARM) -cpu cortex-a9 $(SELFTEST)

$(SCALAR_SELFTEST): $(SCALARS_ASSEMBLY) tests/arm/scalar_selftest.S
	$(ARM_CLANG) --target=$(ARM_EXEC_TARGET) -fuse-ld=lld -nostdlib -static \
		-march=armv7-a -mthumb -mfpu=vfpv3-d16 -mfloat-abi=softfp \
		-Wl,-e,_start -Wl,--no-dynamic-linker \
		$(SCALARS_ASSEMBLY) tests/arm/scalar_selftest.S -o $(SCALAR_SELFTEST)

scalar-semantic: $(SCALAR_SELFTEST)
	file $(SCALAR_SELFTEST) | grep -q 'ELF 32-bit.*ARM'
	$(QEMU_ARM) -cpu cortex-a9 $(SCALAR_SELFTEST)

# Both programs link only the generated exports and a freestanding test.
FP8_LINK = $(ARM_CLANG) --target=$(ARM_EXEC_TARGET) -fuse-ld=lld -nostdlib -static \
	-march=armv7-a -mthumb -mfpu=vfpv3-d16 -mfloat-abi=softfp \
	-Wl,-e,_start -Wl,--no-dynamic-linker

build/exec/fp8-%: $(SCALARS_ASSEMBLY) tests/arm/fp8_%.S
	$(FP8_LINK) $^ -o $@

fp8-semantic: build/exec/fp8-source build/exec/fp8-oracle
	$(QEMU_ARM) -cpu cortex-a9 build/exec/fp8-source
	$(QEMU_ARM) -cpu cortex-a9 build/exec/fp8-oracle

# A code generator with only the ordinary E4M3 addition rule changed
# must still pass the renderer tests and fail the source test at exit 21.
override LOWERING_COPY := build/fp8-wrong-add
# Treat the isolated build as a single job. A dry run has no copy to enter.
COPY_MAKE = $(MAKE) -j1
LOWERING_SOURCE := src/Backend/ARMThumb/Lower.idr
COPY_IDRIC := $(if $(findstring /,$(IDRIC)),$(abspath $(IDRIC)),$(IDRIC))

fp8-lowering-mutation: fp8-semantic
	rm -rf $(LOWERING_COPY)
	mkdir -p $(LOWERING_COPY)/examples
	cp -R src Makefile backend.ipkg $(LOWERING_COPY)/
	cp examples/Scalars.idric $(LOWERING_COPY)/examples/
	sed '/low_precision_source_name "e4m3_add"/s/AddNarrow/SubtractNarrow/' \
		$(LOWERING_SOURCE) > $(LOWERING_COPY)/$(LOWERING_SOURCE)
	@! cmp -s $(LOWERING_SOURCE) $(LOWERING_COPY)/$(LOWERING_SOURCE)
	$(COPY_MAKE) -C $(LOWERING_COPY) IDRIC="$(COPY_IDRIC)" $(SCALARS_ASSEMBLY)
	$(FP8_LINK) $(LOWERING_COPY)/$(SCALARS_ASSEMBLY) tests/arm/scalar_selftest.S -o $(LOWERING_COPY)/renderer
	$(QEMU_ARM) -cpu cortex-a9 $(LOWERING_COPY)/renderer
	$(FP8_LINK) $(LOWERING_COPY)/$(SCALARS_ASSEMBLY) tests/arm/fp8_source.S -o $(LOWERING_COPY)/source
	@status=0; $(QEMU_ARM) -cpu cortex-a9 $(LOWERING_COPY)/source || status=$$?; \
	echo "fault-source-add exited $$status (expected 21)"; test "$$status" -eq 21

# For the conversion faults, change a copy of the generated assembly.
# Require a changed, linkable program and the precise assertion exit.
comma := ,
define reject_mutation
	sed -E '$(2)' $(SCALARS_ASSEMBLY) > build/exec/fault-$(1).S
	@! cmp -s $(SCALARS_ASSEMBLY) build/exec/fault-$(1).S
	$(FP8_LINK) build/exec/fault-$(1).S tests/arm/fp8_$(3).S -o build/exec/fault-$(1)
	@status=0; $(QEMU_ARM) -cpu cortex-a9 build/exec/fault-$(1) || status=$$?; \
	echo "fault-$(1) exited $$status (expected $(4))"; test "$$status" -eq $(4)
endef

fp8-mutations: fp8-lowering-mutation
	$(call reject_mutation,ties,s/beq +(\.Lscalar_encode_(normal|sub)_rounded)/b \1/,oracle,4)
	$(call reject_mutation,nan,/^\.Lscalar_decode_e4_nan:/$(comma)/pop\.w/s/0x7fc0/0x7f80/,oracle,6)
	$(call reject_mutation,e5-nan,/^\.Lscalar_decode_ieee_special:/$(comma)/^\.Lscalar_decode_special_finish:/s/(orr\.w +r0.*)r1/\1r0/,oracle,16)
	$(call reject_mutation,overflow,s/bgt +\.Lscalar_encode_overflow/bgt .Lscalar_encode_zero/,oracle,8)
	$(call reject_mutation,storage,s/bhs +\.Lscalar_ootomo_refused/nop/,source,40)

$(E3M2_OBSERVER): $(SCALARS_ASSEMBLY) tests/arm/e3m2_observer.S
	$(ARM_CLANG) --target=$(ARM_EXEC_TARGET) -fuse-ld=lld -nostdlib -static \
		-march=armv7-a -mthumb -mfpu=vfpv3-d16 -mfloat-abi=softfp \
		-Wl,-e,_start -Wl,--no-dynamic-linker \
		$(SCALARS_ASSEMBLY) tests/arm/e3m2_observer.S -o $(E3M2_OBSERVER)

e3m2-observe: $(E3M2_OBSERVER)
	python3 tests/arm/observe_e3m2.py "$(QEMU_ARM)" "$(E3M2_OBSERVER)"

$(OOTOMO_E5M3_OBSERVER): $(SCALARS_ASSEMBLY) tests/arm/ootomo_e5m3_observer.S
	$(ARM_CLANG) --target=$(ARM_EXEC_TARGET) -fuse-ld=lld -nostdlib -static \
		-march=armv7-a -mthumb -mfpu=vfpv3-d16 -mfloat-abi=softfp \
		-Wl,-e,_start -Wl,--no-dynamic-linker \
		$(SCALARS_ASSEMBLY) tests/arm/ootomo_e5m3_observer.S -o $(OOTOMO_E5M3_OBSERVER)

ootomo_e5m3-observe: $(OOTOMO_E5M3_OBSERVER)
	python3 tests/arm/observe_ootomo_e5m3.py "$(QEMU_ARM)" "$(OOTOMO_E5M3_OBSERVER)"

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

numerical-test: scalar-semantic fp8-mutations e3m2-observe ootomo_e5m3-observe source-test lowering-test assembly-test semantic-test determinism-test

# The boring green gate: one real Idriç source program, one Thumb executable,
# exact one-byte observable behavior.
test: print-ascii-test numerical-test branching-spec-test

verify: test

clean:
	rm -rf build
