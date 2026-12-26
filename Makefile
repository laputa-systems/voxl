.DEFAULT_GOAL := help

.PHONY: help
help:
	@printf '%s\n' 'make lint: run cargo check (in the shell.nix environment in a container), Oxlint and the TypeScript type check' 'make test: run the Rust tests' 'make ci-fetch: fetch and build in the shell.nix environment in a container' 'make test-ci: run make test with no network in that environment, after make ci-fetch' 'make ci: ci-fetch, then test-ci' 'make clean: remove local build outputs'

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
NIX_PATH_CI ?= nixpkgs=channel:nixos-25.11

# The Rust check needs the native libraries from shell.nix, so it runs in the same container as
# test-ci, with and without the default features (PulseAudio). The web checks run on the
# host: install the packages first with pnpm install --frozen-lockfile.
CHECK_CI = CARGO_BUILD_WARNINGS=deny cargo check --all-targets --locked
CHECK_CI_RUN = $(CHECK_CI) && $(CHECK_CI) --no-default-features

.PHONY: lint
lint: lint-web lint-rust

.PHONY: lint-web
lint-web:
	pnpm run lint
	pnpm run typecheck

.PHONY: lint-rust
lint-rust:
	docker run --rm -v "$(CURDIR):/src" -w /src -e NIX_PATH=$(NIX_PATH_CI) $(NIX_IMAGE) \
	  nix-shell --arg withRust true --run '$(CHECK_CI_RUN)'

.PHONY: test
test:
	cargo test --locked

# ci-fetch is the only step with network access: it evaluates nixpkgs, fetches the crates and
# builds. test-ci then runs the tests in a container with no network. The two share the Nix
# store and the home directory (the Cargo registry and the evaluated nixpkgs) as volumes, so
# the offline run needs nothing from the network. Run make ci-fetch first (make ci does both).
NIX_CI_VOLUMES ?= -v voxl-ci-nix:/nix -v voxl-ci-root:/root

.PHONY: ci-fetch
ci-fetch:
	docker run --rm $(NIX_CI_VOLUMES) -v "$(CURDIR):/src" -w /src -e NIX_PATH=$(NIX_PATH_CI) $(NIX_IMAGE) \
	  nix-shell --arg withRust true --run 'cargo build --all-targets --locked'

.PHONY: test-ci
test-ci:
	docker run --rm --network none $(NIX_CI_VOLUMES) -v "$(CURDIR):/src" -w /src -e NIX_PATH=$(NIX_PATH_CI) -e CARGO_NET_OFFLINE=true $(NIX_IMAGE) \
	  nix-shell --arg withRust true --run 'make test'

.PHONY: ci
ci: ci-fetch
	$(MAKE) test-ci
