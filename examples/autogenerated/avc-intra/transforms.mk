.PHONY: transforms
build/transforms.S: TransformChecks.idric Shared.idr Reconstruct.idr build/backend
	IDRIS2_PATH="$(CURDIR)/build/ttc" $(IDRIC) --build-dir build/transforms -o generate TransformChecks.idric
	build/transforms/exec/generate > $@.tmp
	mv $@.tmp $@

build/transform-check: transform_words.S build/transforms.S
	$(LINK) $^ -o $@

transforms: build/transform-check
	$(QEMU_ARM) -cpu cortex-a9 $<
