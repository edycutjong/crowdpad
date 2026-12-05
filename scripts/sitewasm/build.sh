#!/usr/bin/env bash
# Compile p/chip8 to WebAssembly for the landing page (site/). The .gno files are copied byte for byte
# (after a one-line header) into a throwaway Go package, the same way scripts/gomirror.sh feeds `go test`.
# Output: site/assets/chip8.wasm + wasm_exec.js (from the Go toolchain that built it) + chip8-src.sha256.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"; root="$(cd "$here/../.." && pwd)"; src="$root/p/chip8"
out="${1:-$root/site/assets}"; mkdir -p "$out"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
cp "$here/main.go" "$here/go.mod" "$tmp/"; mkdir "$tmp/chip8"
for f in "$src"/*.gno; do case "$f" in *_test.gno) continue;; esac
  b="$(basename "$f" .gno)"; { echo "// Code generated from p/chip8/$b.gno. DO NOT EDIT."; echo; cat "$f"; } > "$tmp/chip8/$b.go"; done
( cd "$tmp" && GOOS=js GOARCH=wasm go build -trimpath -ldflags="-s -w" -o "$out/chip8.wasm" . )
cp "$(go env GOROOT)/lib/wasm/wasm_exec.js" "$out/wasm_exec.js"
( cd "$root" && shasum -a 256 $(ls p/chip8/*.gno | grep -v _test) ) > "$out/chip8-src.sha256"
echo "$out/chip8.wasm $(wc -c < "$out/chip8.wasm") bytes · $(go version | awk '{print $3}')"
