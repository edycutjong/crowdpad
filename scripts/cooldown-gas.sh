#!/usr/bin/env bash
# Gas of a FIRST press on the shared arcade (it writes a cooldown entry into the lastShared AVL tree) as the tree
# grows: N addresses have pressed once each, then a new address presses. Measured inside `gno test` (same GnoVM gas
# meter as the chain at the Onyx commit) as gas(setup + press) - gas(setup), from evidence/realm/cooldown/template.gno.txt.
# The ROM is a 2-instruction key wait, so the difference between rows is the tree, not the program.
#   scripts/cooldown-gas.sh [N ...]   (default 1 16 256 1024 4096)  -> evidence/realm/cooldown/cooldown-gas.tsv
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root/r/crowdpad"
tpl="$root/evidence/realm/cooldown/template.gno.txt"
tmp="filetests/z_cooldowntmp_filetest.gno"
trap 'rm -f "$tmp"' EXIT
gasof() { sed -e "s/NADDR/$1/" -e "s/PRESS/$2/" "$tpl" > "$tmp"
  local g; g=$(gno test -v . 2>&1 | grep 'z_cooldowntmp' | grep -o 'gas: [0-9]*' | head -1 | grep -o '[0-9]*')
  [ -n "$g" ] || { echo "no gas line for N=$1 PRESS=$2" >&2; gno test -v . 2>&1 | grep -A20 z_cooldowntmp >&2; exit 1; }
  echo "$g"; }
out="$root/evidence/realm/cooldown/cooldown-gas.tsv"
printf 'addresses_in_tree\tfirst_press_gas\tsetup_gas\n' > "$out"
for n in ${@:-1 16 256 1024 4096}; do
  s=$(gasof "$n" 0); p=$(gasof "$n" 1)
  printf '%s\t%s\t%s\n' "$n" "$((p - s))" "$s" >> "$out"
done
column -t -s$'\t' "$out"
