#!/usr/bin/env bash
# Render budget (spec A22), worst-case content, deterministic: gas of Render(route) inside `gno test`
# = gas of (setup + Render) minus gas of (setup only), from evidence/render/budget_template.gno.txt.
# Setup: 41 ROMs (20 listed incl. eight 3,584-byte ROMs, 20 unreviewed), a dense-frame shared arcade + exhibit
# + wall, a full 10-entry score board. Gates: home <= 400 KB, render gas <= 1,000 M (a third of QueryMaxGas 3 B; was 300 M, see specs/progress.md Decisions).
#   scripts/render-budget.sh          -> evidence/render/render-budget.tsv
# Wall-clock time of the real pages on a node (Onyx gnoweb p90 over 10 loads) is a separate, Onyx-only measurement.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root/r/crowdpad"
tpl="$root/evidence/render/budget_template.gno.txt"
tmp="filetests/z_budgettmp_filetest.gno"
trap 'rm -f "$tmp"' EXIT
run() { sed "s/WHICH/$1/" "$tpl" > "$tmp"
  gno test -v . 2>&1 | grep -A8 'z_budgettmp' > "/tmp/budget-$1.txt" || true
  local g e; g=$(grep -o 'gas: [0-9]*' "/tmp/budget-$1.txt" | head -1 | grep -o '[0-9]*'); e=$(grep -o 'elapsed: [0-9.]*' "/tmp/budget-$1.txt" | head -1 | grep -o '[0-9.]*$'); local b; b=$(grep -o 'bytes [0-9]*' "/tmp/budget-$1.txt" | head -1 | grep -o '[0-9]*' || true)
  [ -n "$g" ] || { echo "no gas line for $1" >&2; cat "/tmp/budget-$1.txt" >&2; exit 1; }
  echo "$g ${b:-0} $e"; }
read -r base _ base_t < <(run none)
out="$root/evidence/render/render-budget.tsv"
printf 'route\tbytes\trender_gas\tgate_gas\tpass\tsetup_gas\tvm_seconds_over_setup\n' > "$out"
for w in home machine-dense machine-preview shared rom-max-p1 rom-max-p28 rom-board gas owner; do
  read -r g b t < <(run $w)
  d=$((g-base)); pass=yes; { [ "$d" -le 1000000000 ] && [ "$b" -le 400000 ]; } || pass=NO
  printf '%s\t%s\t%s\t1000000000\t%s\t%s\t%s\n' "$w" "$b" "$d" "$pass" "$base" "$(python3 -c "print(max(0, round($t-$base_t,2)))")" >> "$out"
done
column -t -s$'\t' "$out"
