.DEFAULT_GOAL := verify
IDRIC ?= idris2
ARM_CLANG ?= clang
QEMU_ARM ?= qemu-arm
FFMPEG ?= ffmpeg
ARM_FLAGS := -march=armv7-a -mthumb -mfloat-abi=softfp
ASSEMBLE := $(ARM_CLANG) --target=armv7a-linux-androideabi33 $(ARM_FLAGS) -fPIC
LINK := $(ARM_CLANG) --target=armv7a-linux-gnueabihf $(ARM_FLAGS) -fuse-ld=lld -nostdlib -static -Wl,-e,_start
IR := ../../../src/Backend/Structured.idr ../../../src/Backend/Structured/Assembly.idr
BACKEND := ../../../src/Backend/ARMThumb/Structured.idr
INPUT ?= ../avc-player/camera.yuv
X264 := -c:v libx264 -preset ultrafast -threads 1 -profile:v baseline -x264-params keyint=1:qp=26:ipratio=1:no-deblock=1:chroma-qp-offset=0:psy=0:aud=1

.PHONY: verify check-source regenerate replay
../avc-player/camera.yuv:
	$(MAKE) -C ../avc-player camera.yuv

camera.264: $(INPUT) Makefile
	mkdir -p build
	test "$$(wc -c < "$<")" -eq 17280000
	$(FFMPEG) -nostdin -hide_banner -y -xerror -pix_fmt yuv420p -s 320x240 -r 15 -f rawvideo -i "$<" \
	  -an $(X264) -f h264 build/encoded.264
	mv build/encoded.264 $@

build/ffmpeg.yuv: camera.264
	mkdir -p build
	$(FFMPEG) -nostdin -v error -y -xerror -f h264 -i $< -pix_fmt yuv420p -f rawvideo build/reference.yuv
	test "$$(wc -c < build/reference.yuv)" -eq 17280000
	mv build/reference.yuv $@

build/backend: $(IR) $(BACKEND) Makefile
	mkdir -p build
	$(IDRIC) --source-dir ../../../src --build-dir "$(CURDIR)/build" --check $(BACKEND)
	touch $@

build/generated.S: Generate.idric Intra.idric Reconstruct.idr Shared.idr Cavlc.idr build/backend
	IDRIS2_PATH="$(CURDIR)/build/ttc" $(IDRIC) --build-dir build -o generate Generate.idric
	build/exec/generate > build/listing.tmp
	mv build/listing.tmp $@

check-source: build/generated.S
	cmp decode_intra.S $<

regenerate: build/generated.S
	cp $< decode_intra.S

build/intra.o: decode_intra.S
	mkdir -p build
	$(ASSEMBLE) -c $< -o $@
	test -z "$$(nm -u $@)"

build/replay: camera.264 replay.S build/intra.o
	$(LINK) replay.S build/intra.o -o $@

replay: build/replay build/ffmpeg.yuv
	$(QEMU_ARM) -cpu cortex-a9 build/replay > build/arm.yuv
	cmp build/ffmpeg.yuv build/arm.yuv
	sha256sum camera.264 decode_intra.S build/intra.o build/arm.yuv

include coefficients.mk
include transforms.mk
verify: check-source coefficients transforms replay

# Optional expensive cases. Share the generated object and avoid writing
# anything over the standard camera fixture or its reference output.
flat := color=0x14af36:s=320x240:r=15
moving := testsrc2=size=320x240:rate=15
checker := nullsrc=size=320x240:rate=15,geq=lum='16+219*mod(floor((X+7*N)/3)+floor((Y+5*N)/3),2)':cb='16+224*mod(floor((X+N)/2)+floor((Y+2*N)/5),2)':cr='16+224*mod(floor((X+N)/4)+floor((Y+N)/3),2)'
noise := nullsrc=size=320x240:rate=15,noise=alls=100:allf=t:all_seed=731
.PHONY: stress flat moving checker noise
stress: flat moving checker noise
flat moving checker noise: build/intra.o replay.S
	mkdir -p build/$@
	$(FFMPEG) -nostdin -v error -y -xerror -f lavfi -i "$($@)" -frames:v 150 $(X264) -f h264 build/$@/camera.264
	$(FFMPEG) -nostdin -v error -y -xerror -i build/$@/camera.264 -pix_fmt yuv420p -f rawvideo build/$@/reference.yuv
	$(LINK) '-DSTREAM_FILE="build/$@/camera.264"' replay.S build/intra.o -o build/$@/replay
	$(QEMU_ARM) -cpu cortex-a9 build/$@/replay > build/$@/arm.yuv
	cmp build/$@/reference.yuv build/$@/arm.yuv
