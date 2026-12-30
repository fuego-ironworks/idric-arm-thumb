.DEFAULT_GOAL := verify
include footage.mk

IDRIC ?= idris2
ARM_CLANG ?= clang
QEMU_ARM ?= qemu-arm
ARM_FLAGS := -march=armv7-a -mthumb -mfloat-abi=softfp
ASSEMBLE := $(ARM_CLANG) --target=armv7a-linux-androideabi33 $(ARM_FLAGS) -fPIC
LINK := $(ARM_CLANG) --target=armv7a-linux-gnueabihf $(ARM_FLAGS) -fuse-ld=lld -nostdlib -static -Wl,-e,_start
IR := ../../../src/Backend/Structured.idr ../../../src/Backend/Structured/Assembly.idr
BACKEND := ../../../src/Backend/ARMThumb/Structured.idr

.PHONY: verify regenerate check-source replay
# Keep a reviewable listing so APK packaging does not require a second bootstrap.
# Recompile both sources and check every byte of that listing before replay.
build/generated.S: Generate.idric Decode.idric $(IR) $(BACKEND) Makefile
	mkdir -p build
	$(IDRIC) --source-dir ../../../src --build-dir "$(CURDIR)/build" --check $(BACKEND)
	IDRIS2_PATH="$(CURDIR)/build/ttc" $(IDRIC) --build-dir build -o generate Generate.idric
	build/exec/generate > build/listing.tmp
	mv build/listing.tmp $@

regenerate: build/generated.S
	cp $< decode_picture.S

check-source: build/generated.S
	cmp decode_picture.S $<

build/decoder.o: decode_picture.S
	mkdir -p build
	$(ASSEMBLE) -c $< -o $@
	test -z "$$(nm -u $@)"

build/replay: camera.264 replay.S build/decoder.o
	$(LINK) replay.S build/decoder.o -o $@

replay: build/replay build/ffmpeg.yuv
	$(QEMU_ARM) -cpu cortex-a9 build/replay > build/arm.yuv
	test "$$(wc -c < build/arm.yuv)" -eq 17280000
	cmp build/ffmpeg.yuv build/arm.yuv
	sha256sum decode_picture.S build/decoder.o build/arm.yuv

verify: check-source verify-footage replay
