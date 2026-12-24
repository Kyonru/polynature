TUA ?= tua
LOVE ?= love
ZENSICAL ?= zensical
DEMO = examples/tua

.PHONY: test prepare check build run docs
test:
	"$(LOVE)" . --test

prepare:
	mkdir -p $(DEMO)/src/polytrees $(DEMO)/src/polytrees3d
	cp -R polytrees/. $(DEMO)/src/polytrees/
	cp -R polytrees3d/. $(DEMO)/src/polytrees3d/

check: prepare
	cd $(DEMO) && "$(TUA)" fmt --check && "$(TUA)" check

build: check
	cd $(DEMO) && "$(TUA)" build

run: build
	"$(LOVE)" $(DEMO)/build

docs:
	"$(ZENSICAL)" build --clean

.PHONY: capture test-tua
capture: build
	python3 tests/check_tua.py --capture --love "$(LOVE)"

test-tua: build
	python3 tests/check_tua.py --tua "$(TUA)" --love "$(LOVE)"
