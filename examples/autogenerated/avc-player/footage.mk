# Host fixture only. No FFmpeg or encoder code enters the phone.
# CC0, Scott Ko. Source, attribution and license at
# https://github.com/shotstack/test-media/blob/b790a2b72325feecd189291c52663ed8123b1839/captioning/README.md
FOOTAGE_REF := b790a2b72325feecd189291c52663ed8123b1839
FOOTAGE_URL := https://raw.githubusercontent.com/shotstack/test-media/$(FOOTAGE_REF)/captioning/scott-ko.mp4
FOOTAGE_SHA256 := 265d97f2e38d25fbd1876d944461da631389851962b6353367e54f880b5bcb65
FOOTAGE_FILTER := fps=15,crop=1440:1080:440:0,scale=320:240:flags=bilinear+accurate_rnd+bitexact:in_color_matrix=bt709:out_color_matrix=bt601,format=yuv420p
HOST_CC ?= cc
FFMPEG ?= ffmpeg

camera.yuv:
	mkdir -p build
	curl -fsSL --retry 3 '$(FOOTAGE_URL)' -o build/recording.mp4
	echo '$(FOOTAGE_SHA256)  build/recording.mp4' | sha256sum -c -
	$(FFMPEG) -nostdin -v error -xerror -y -threads 1 -i build/recording.mp4 \
	  -map 0:v:0 -an -sn -dn -vf '$(FOOTAGE_FILTER)' -frames:v 150 -f rawvideo build/input.yuv
	test "$$(wc -c < build/input.yuv)" -eq 17280000
	mv build/input.yuv $@

build/encode: encode.c
	mkdir -p build
	$(HOST_CC) -O3 -std=c11 -Wall -Wextra -Werror $< -o $@

camera.264 build/reconstructed.yuv &: build/encode camera.yuv
	build/encode camera.yuv build/pending.264 build/pending.yuv
	mv build/pending.yuv build/reconstructed.yuv
	mv build/pending.264 camera.264

build/ffmpeg.yuv: camera.264
	mkdir -p build
	$(FFMPEG) -nostdin -v error -xerror -y -i $< -map 0:v:0 -pix_fmt yuv420p -f rawvideo build/decoded.yuv
	test "$$(wc -c < build/decoded.yuv)" -eq 17280000
	mv build/decoded.yuv $@

.PHONY: verify-footage
verify-footage: build/ffmpeg.yuv build/reconstructed.yuv
	cmp build/ffmpeg.yuv build/reconstructed.yuv
	sha256sum camera.yuv camera.264 build/ffmpeg.yuv
