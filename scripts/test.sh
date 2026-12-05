#!/usr/bin/env bash
# Run the p/chip8 test suite under both runners, and the r/crowdpad filetests: gno test, then go test on
# the mirror (same files, plus a 2-line generated header). Needs `gno` on PATH and GNOROOT pointing at a
# gnolang/gno checkout (Onyx runs commit 296f29ac3).
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
echo "== gno test ./p/chip8"
gno test -v ./p/chip8
echo "== gno lint + gno test ./r/crowdpad (realm filetests)"
gno lint ./r/crowdpad
gno test -v ./r/crowdpad
echo "== the exhibit path (scripts/exhibit-path.tsv) equals the replay filetest's expected output"
diff <(awk -F'\t' '/^[0-9]/ {print $1, $3}' scripts/exhibit-path.tsv) \
     <(sed -n '/^\/\/ Output:$/,$p' r/crowdpad/filetests/z_replay_filetest.gno | sed -n 's|^// \([0-9]* [0-9a-f]*\)$|\1|p') \
  || { echo "exhibit-path.tsv and z_replay_filetest.gno disagree" >&2; exit 1; }
echo "== the /gas table matches its receipts"
python3 scripts/measure.py --check
echo "== go vet + go test (mirror of p/chip8)"
out="$(scripts/gomirror.sh)"
(cd "$out" && go vet ./... && go test -count=1 -v ./...)
