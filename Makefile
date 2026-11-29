SHELL := /bin/bash

SHELL_SOURCES := scripts/cleanup.sh scripts/lib/common.sh scripts/cleanup/*.sh

.PHONY: check syntax lint test format-check format

check: syntax lint test

syntax:
	bash -n $(SHELL_SOURCES) tests/*.bats

lint:
	shellcheck $(SHELL_SOURCES)

test:
	bats tests

format-check:
	shfmt -i 2 -d $(SHELL_SOURCES)

format:
	shfmt -i 2 -w $(SHELL_SOURCES)
