GODOT ?= $(or $(shell command -v godot || command -v godot4),$(firstword $(wildcard $(HOME)/src/godot/bin/godot.*.editor.*)))
PYTHON ?= python3
VENV ?= .venv
GD := main.gd src tests
export GODOT

.PHONY: setup import run format lint test benchmark check
setup:
	$(PYTHON) -m venv "$(VENV)"
	"$(VENV)/bin/python" -m pip install -r requirements-dev.txt
import:
	$(PYTHON) tools/check.py import
run:
	"$(GODOT)" --path .
format:
	"$(VENV)/bin/gdformat" $(GD)
lint:
	"$(VENV)/bin/gdformat" --check $(GD)
	"$(VENV)/bin/gdlint" $(GD)
test: import
	$(PYTHON) tools/check.py test
benchmark: import
	$(PYTHON) tools/check.py benchmark
check: lint test
.PHONY: visual
visual: import
	$(PYTHON) tools/check.py visual
