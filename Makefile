.DEFAULT_GOAL := help

.PHONY: help
help:
	@printf '%s\n' 'make test: run the Rust tests' 'make test-ci: run make test in the shell.nix environment in a container' 'make clean: remove local build outputs'

.PHONY: clean
clean:
	@for parent in ./bench; do \
	  if test -L "$$parent"; then \
	    printf 'make clean: %s must be a local directory\n' "$$parent" >&2; exit 1; \
	  fi; \
	done
	@for artifact in ./target; do \
	  if test -L "$$artifact" || { test -e "$$artifact" && ! test -d "$$artifact"; }; then \
	    printf 'make clean: %s must be a local build directory\n' "$$artifact" >&2; exit 1; \
	  fi; \
	done
	@for artifact in ./bench/loadgen ./bench/rootlat; do \
	  if test -L "$$artifact" || { test -e "$$artifact" && ! test -f "$$artifact"; }; then \
	    printf 'make clean: %s must be a local build output\n' "$$artifact" >&2; exit 1; \
	  fi; \
	done
	rm -rf -- ./target ./bench/loadgen ./bench/rootlat

NIX_IMAGE ?= nixos/nix:2.36.0@sha256:746280551ddc1c72177d1a597c05eacac86dfaa18d5d649bf86411278bcd5470
NIX_PATH_CI ?= nixpkgs=channel:nixos-25.05

.PHONY: test
test:
	cargo test --locked

.PHONY: test-ci
test-ci:
	docker run --rm -v "$(CURDIR):/src" -w /src -e NIX_PATH=$(NIX_PATH_CI) $(NIX_IMAGE) \
	  nix-shell --arg withRust true --run 'make test'
