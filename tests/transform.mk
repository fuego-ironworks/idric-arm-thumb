# Shared execution and file checks for independent instruction selectors.
TRANSFORM_OUT := build/exec/h264-transform
TRANSFORM_PROGRAM := $(TRANSFORM_EXAMPLE)/H264Transform.idric
TRANSFORM_BODY := --source-dir $(TRANSFORM_EXAMPLE) $(TRANSFORM_PROGRAM)
TRANSFORM_OBJCOPY ?= $(if $(findstring /,$(ARM_CLANG)),$(dir $(ARM_CLANG)))llvm-objcopy
TRANSFORM_OBJDUMP ?= $(if $(findstring /,$(ARM_CLANG)),$(dir $(ARM_CLANG)))llvm-objdump
TRANSFORM_LINK += -fuse-ld=lld -nostdlib -static -Wl,-e,_start -Wl,--no-dynamic-linker

.PHONY: transform-test transform-replay
transform-test: transform-source
	rm -f $(TRANSFORM_ASSEMBLY) build/exec/h264-repeat.$(TRANSFORM_SUFFIX).S
	$(TRANSFORM_COMPILE) $(TRANSFORM_BODY) -o h264-transform
	$(TRANSFORM_COMPILE) $(TRANSFORM_BODY) -o h264-repeat
	cmp $(TRANSFORM_ASSEMBLY) build/exec/h264-repeat.$(TRANSFORM_SUFFIX).S
	$(TRANSFORM_ANDROID) -fPIC -c $(TRANSFORM_ASSEMBLY) -o $(TRANSFORM_OUT).o
	nm -u $(TRANSFORM_OUT).o > $(TRANSFORM_OUT).undefined
	test ! -s $(TRANSFORM_OUT).undefined
	$(TRANSFORM_OBJDUMP) -d $(TRANSFORM_OUT).o > $(TRANSFORM_OUT).dis
	grep -E '[[:space:]]asr(\.w)?[[:space:]]' $(TRANSFORM_OUT).dis
	$(TRANSFORM_ANDROID) -c $(TRANSFORM_EXAMPLE)/records.S -o $(TRANSFORM_OUT)-records.o
	$(TRANSFORM_OBJCOPY) --dump-section .input=$(TRANSFORM_OUT).in --dump-section .expected=$(TRANSFORM_OUT).out $(TRANSFORM_OUT)-records.o
	test "$$(wc -c < $(TRANSFORM_OUT).in)" -eq 576
	test "$$(wc -c < $(TRANSFORM_OUT).out)" -eq 960
	$(TRANSFORM_LINK) $(TRANSFORM_ASSEMBLY) $(TRANSFORM_CALLER) -o $(TRANSFORM_OUT)-test
	$(TRANSFORM_QEMU) $(TRANSFORM_OUT)-test < $(TRANSFORM_OUT).in > $(TRANSFORM_OUT).bin
	cmp $(TRANSFORM_OUT).out $(TRANSFORM_OUT).bin
	sha256sum $(TRANSFORM_PROGRAM) $(TRANSFORM_ASSEMBLY) $(TRANSFORM_OUT).o $(TRANSFORM_OUT)-test $(TRANSFORM_OUT).bin
	head -c 47 $(TRANSFORM_OUT).in > $(TRANSFORM_OUT)-short.in
	@status=0; $(TRANSFORM_QEMU) $(TRANSFORM_OUT)-test < $(TRANSFORM_OUT)-short.in > $(TRANSFORM_OUT)-short.bin || status=$$?; test $$status -eq 1
	test ! -s $(TRANSFORM_OUT)-short.bin
	# A successful, full-length run with zero-filling shifts must disagree.
	sed 's/asr/lsr/g' $(TRANSFORM_ASSEMBLY) > $(TRANSFORM_OUT)-logical.S
	$(TRANSFORM_LINK) $(TRANSFORM_OUT)-logical.S $(TRANSFORM_CALLER) -o $(TRANSFORM_OUT)-logical
	$(TRANSFORM_QEMU) $(TRANSFORM_OUT)-logical < $(TRANSFORM_OUT).in > $(TRANSFORM_OUT)-logical.bin
	test "$$(wc -c < $(TRANSFORM_OUT)-logical.bin)" -eq 960
	@status=0; cmp -s $(TRANSFORM_OUT).out $(TRANSFORM_OUT)-logical.bin || status=$$?; test $$status -eq 1

# Optional full replay of the two pinned x86 reference corpora.
transform-replay: transform-test
	test -n "$(TRANSFORM_CASES)"
	cd "$(TRANSFORM_CASES)" && sha256sum -c "$(abspath $(TRANSFORM_EXAMPLE))/cases.sha256"
	$(TRANSFORM_QEMU) $(TRANSFORM_OUT)-test < "$(TRANSFORM_CASES)/corpus.in" > $(TRANSFORM_OUT)-clips.bin
	cmp "$(TRANSFORM_CASES)/corpus.out" $(TRANSFORM_OUT)-clips.bin
	$(TRANSFORM_QEMU) $(TRANSFORM_OUT)-test < "$(TRANSFORM_CASES)/stress.in" > $(TRANSFORM_OUT)-stress.bin
	cmp "$(TRANSFORM_CASES)/stress.out" $(TRANSFORM_OUT)-stress.bin
	sha256sum $(TRANSFORM_OUT)-clips.bin $(TRANSFORM_OUT)-stress.bin
