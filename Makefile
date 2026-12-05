.DEFAULT_GOAL := help

.PHONY: help
help:
	@printf '%s\n' 'make clean: remove local build outputs'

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
