VERSION ?= dev
COMMIT := $(shell git rev-parse --short HEAD 2>/dev/null || echo "unknown")
LDFLAGS := -X github.com/achronon/cvps/internal/version.Version=$(VERSION) \
           -X github.com/achronon/cvps/internal/version.Commit=$(COMMIT)
PLATFORMS := darwin-amd64 darwin-arm64 linux-amd64 linux-arm64

.DEFAULT_GOAL := build
.PHONY: help setup check test build build-all $(PLATFORMS) run release rollback lint clean install

help: ## List the targets
	@grep -hE '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{ printf "%-10s %s\n", $$1, $$2 }'

setup: ## Download the Go modules
	go mod download

check: test build-all ## Run everything CI requires

test: ## Run the tests
	go test -v ./...

build: ## Build bin/cvps for this machine
	go build -ldflags "$(LDFLAGS)" -o bin/cvps ./cmd/cvps

build-all: $(PLATFORMS) ## Build the four CI platforms into dist/

$(PLATFORMS):
	VERSION=$(VERSION) scripts/build-platform.sh $(word 1,$(subst -, ,$@)) $(word 2,$(subst -, ,$@)) dist/cvps-$@

run: ## Run from source: make run ARGS="status --all"
	go run ./cmd/cvps $(ARGS)

release: ## Not done here, prints where releases come from
	@echo "release: Achronon/claudevps publishes the releases from its cli/ folder. See docs/distribution.md." >&2; exit 2

rollback: ## Not done here, prints how to go back to an older version
	@echo "rollback: nothing is deployed from here. Install an older release with CVPS_VERSION=<tag> sh scripts/install.sh" >&2; exit 2

lint: ## Run golangci-lint (not part of CI)
	golangci-lint run

clean: ## Remove bin/ and dist/
	rm -rf bin/ dist/

install: build ## Copy the build to /usr/local/bin
	cp bin/cvps /usr/local/bin/
