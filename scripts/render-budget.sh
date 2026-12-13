#!/usr/bin/env bash
# Render budget (spec A22), heavy content (dense frames; --stress: checkerboard frames), deterministic: gas of Render(route) inside `gno test`
# = gas of (setup + Render) minus gas of (setup only), from evidence/render/budget_template.gno.txt.
# Setup: 42 ROMs (21 listed incl. eight 3,584-byte ROMs, 21 unreviewed), a shared arcade, exhibit and wall of
# dense-frame machines one key in (all four wall slots), a full 10-entry score board, and a machine of the costliest ROM measured on Onyx
# (700 x D01F, unreviewed: anyone can make one) whose free 4-key preview is route machine-preview-draw4.
# --stress: the same, but the shared arcade, exhibit and wall run a checkerboard ROM (the most SVG runs a frame can have,
# and every pixel changes per key, so the afterglow is maximal too). Its gate is the node's own query budget,
# DefaultQueryMaxGas 3,000 M (gno.land/pkg/sdk/vm/keeper.go at the Onyx commit; a node may set its own), because the
# 1,000 M design gate does not hold there: the home page measured 2,367 M on 2026-12-13. Only the admin can make such a
# page: the exhibit and the shared arcade are set by the admin, and the wall shows machines of reviewed ROMs only. Gates: home <= 400 KB, render gas <= 1,000 M (a third of QueryMaxGas 3 B; it was 300 M until the shared arcade, score board and wall
# made the home page the heaviest query, which still leaves a 3x margin under the node's limit).
#   scripts/render-budget.sh          -> evidence/render/render-budget.tsv; exit 1 if any route fails a gate
#   scripts/render-budget.sh --stress -> evidence/render/render-budget-stress.tsv (gate 3,000 M, same 400 KB)
# Wall-clock time of the real pages on a node (Onyx gnoweb p90 over 10 loads) is a separate, Onyx-only measurement.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root/r/crowdpad"
tpl="$root/evidence/render/budget_template.gno.txt"
tmp="filetests/z_budgettmp_filetest.gno"
trap 'rm -f "$tmp"' EXIT
stress=false; gate=1000000000; out="$root/evidence/render/render-budget.tsv"
if [ "${1:-}" = --stress ]; then stress=true; gate=3000000000; out="$root/evidence/render/render-budget-stress.tsv"; fi
run() { sed -e "s/WHICH/$1/" -e "s/STRESS/$stress/" "$tpl" > "$tmp"
  gno test -v . 2>&1 | grep -A8 'z_budgettmp' > "/tmp/budget-$1.txt" || true
  local g e; g=$(grep -o 'gas: [0-9]*' "/tmp/budget-$1.txt" | head -1 | grep -o '[0-9]*'); e=$(grep -o 'elapsed: [0-9.]*' "/tmp/budget-$1.txt" | head -1 | grep -o '[0-9.]*$'); local b; b=$(grep -o 'bytes [0-9]*' "/tmp/budget-$1.txt" | head -1 | grep -o '[0-9]*' || true)
  [ -n "$g" ] || { echo "no gas line for $1" >&2; cat "/tmp/budget-$1.txt" >&2; exit 1; }
  [ -n "$e" ] || { echo "no elapsed time for $1" >&2; cat "/tmp/budget-$1.txt" >&2; exit 1; }
  # Every real route prints its byte count; a missing one must fail, not read as 0 bytes.
  if [ "$1" = none ]; then b=0; else [ -n "$b" ] || { echo "no byte count for $1" >&2; cat "/tmp/budget-$1.txt" >&2; exit 1; }; fi
  echo "$g $b $e"; }
read -r base _ base_t < <(run none)
printf 'route\tbytes\trender_gas\tgate_gas\tpass\tsetup_gas\tvm_seconds_over_setup\n' > "$out"
for w in home exhibit machine-dense machine-preview machine-preview4 machine-preview-draw4 shared rom-max-p1 rom-max-p28 rom-board gas owner; do
  read -r g b t < <(run $w)
  d=$((g-base)); pass=yes; { [ "$d" -le "$gate" ] && [ "$b" -le 400000 ]; } || pass=NO
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$w" "$b" "$d" "$gate" "$pass" "$base" "$(python3 -c "print(max(0, round($t-$base_t,2)))")" >> "$out"
done
column -t -s$'\t' "$out"
# The gate fails the run (CI runs this script in both modes): any route over 400 KB or over its gas gate.
if awk -F'\t' 'NR > 1 && $5 != "yes" { bad = 1 } END { exit !bad }' "$out"; then
  echo "RENDER BUDGET FAILED: a route is over 400 KB or $((gate / 1000000)) M gas (see $out)" >&2; exit 1
fi
