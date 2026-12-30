.DEFAULT_GOAL := verify
IDRIC ?= idris2
ARM_CLANG ?= clang
QEMU_ARM ?= qemu-arm
IR := ../../../src/Backend/Structured.idr ../../../src/Backend/Structured/Assembly.idr
BACKEND := ../../../src/Backend/ARMThumb/Structured.idr
FLAGS := -march=armv7-a -mthumb -mfloat-abi=softfp

.PHONY: verify
build/backend: $(IR) $(BACKEND) Makefile
	mkdir -p build
	$(IDRIC) --source-dir ../../../src --build-dir "$(CURDIR)/build" --check $(BACKEND)
	touch $@

build/search.S: Generate.idric Search.idr build/backend
	IDRIS2_PATH="$(CURDIR)/build/ttc" $(IDRIC) --build-dir build -o generate Generate.idric
	build/exec/generate > $@.tmp
	mv $@.tmp $@

build/contract/exec/contract: Check.idr Contract.idr build/backend
	IDRIS2_PATH="$(CURDIR)/build/ttc" $(IDRIC) --build-dir build/contract -o contract Check.idr

build/words.S: build/contract/exec/contract
	$< words > $@.tmp
	mv $@.tmp $@

build/%.o: build/%.S
	$(ARM_CLANG) --target=armv7a-linux-androideabi33 $(FLAGS) -fPIC -c $< -o $@
	nm -u $@ > $@.undefined && test ! -s $@.undefined

build/check: check.c build/search.o build/words.o
	$(ARM_CLANG) --target=armv7a-linux-gnueabihf $(FLAGS) -ffreestanding -fno-stack-protector \
	  -Wall -Wextra -Werror -nostdlib -static -fuse-ld=lld -Wl,-e,_start $^ -o $@

verify: build/check build/contract/exec/contract
	build/contract/exec/contract
	$(QEMU_ARM) -cpu cortex-a9 build/check
