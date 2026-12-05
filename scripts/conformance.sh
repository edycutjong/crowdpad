#!/usr/bin/env bash
# Run the conformance suite and regenerate build/evidence/conformance/:
#   1. oracle 1 + oracle 2 + ROM acceptance + golden check under go test
#      (writes conformance.md, results.json, oracle1-screens.txt, go-test.log)
#   2. the golden filetests under gno test (gno-test-golden.log)
# Needs: go, a C compiler (cc), gno on PATH with GNOROOT (Onyx: gnolang/gno @ 296f29ac3).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
ev="$root/evidence/conformance"
mkdir -p "$ev"
"$root/scripts/gomirror.sh" >/dev/null
echo "== go test ./conformance (oracles 1-2, ROMs 1-2, golden check)"
(cd "$root/conformance" && CONFORMANCE_EVIDENCE="$ev" go test -count=1 -v ./... 2>&1) | tee "$ev/go-test.log" | grep -E '^(--- |ok|FAIL|PASS)' || true
grep -q '^ok' "$ev/go-test.log"
echo "== gno test ./conformance/golden"
(cd "$root" && gno test -v ./conformance/golden 2>&1) | tee "$ev/gno-test-golden.log" | grep -E '^(--- |ok|FAIL)'
grep -q '^ok' "$ev/gno-test-golden.log"
echo "evidence: ${ev#"$root"/}/conformance.md"
