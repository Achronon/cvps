#!/usr/bin/env bash
# Build cvps for one platform: build-platform.sh <goos> <goarch> <output>
# VERSION and COMMIT can be set by the caller.
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "Usage: $0 <goos> <goarch> <output>" >&2
  exit 2
fi

VERSION="${VERSION:-dev}"
COMMIT="${COMMIT:-$(git rev-parse --short HEAD 2>/dev/null || echo unknown)}"
DATE="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
PKG=github.com/achronon/cvps/internal/version

GOOS="$1" GOARCH="$2" CGO_ENABLED=0 go build \
  -ldflags "-X ${PKG}.Version=${VERSION} -X ${PKG}.Commit=${COMMIT} -X ${PKG}.Date=${DATE}" \
  -o "$3" ./cmd/cvps
