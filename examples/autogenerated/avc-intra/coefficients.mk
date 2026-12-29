.PHONY: coefficients
build/coefficients.S: CoeffChecks.idric Shared.idr Cavlc.idr build/backend
	IDRIS2_PATH="$(CURDIR)/build/ttc" $(IDRIC) --build-dir build/coefficients -o generate CoeffChecks.idric
	build/coefficients/exec/generate > $@.tmp
	mv $@.tmp $@

build/coefficient-check: coefficient_words.S build/coefficients.S
	$(LINK) $^ -o $@

coefficients: build/coefficient-check
	$(QEMU_ARM) -cpu cortex-a9 $<
