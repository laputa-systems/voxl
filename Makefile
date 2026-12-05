NIX_IMAGE ?= nixos/nix:2.36.0@sha256:746280551ddc1c72177d1a597c05eacac86dfaa18d5d649bf86411278bcd5470
NIX_PATH_CI ?= nixpkgs=channel:nixos-25.05

.PHONY: test
test:
	cargo test --locked

.PHONY: test-ci
test-ci:
	docker run --rm -v "$(CURDIR):/src" -w /src -e NIX_PATH=$(NIX_PATH_CI) $(NIX_IMAGE) \
	  nix-shell --arg withRust true --run 'make test'
