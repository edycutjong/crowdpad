#!/usr/bin/env bash
# Day-0 kill test, checks 2/3/5 (CLI part): send real txs to the stub realm and
# keep every raw gnokey receipt. Re-runnable against any network.
#
#   measure.sh <network-label> <rpc> <chain-id> [gas-fee-per-1000-gas-in-ugnot]
#
# Keys live outside the repo: GNOHOME (default ~/.config/gno/crowdpad), password
# file $GNOHOME/.password. Key names: crowdpad-deployer (machine A) and
# crowdpad-player2 (machine B, for the second-machine storage deposit).
set -euo pipefail

NET=${1:?network label}; RPC=${2:?rpc}; CHAIN=${3:?chain id}; PRICE=${4:-1}
GNOHOME=${GNOHOME:-$HOME/.config/gno/crowdpad}
GNOKEY=${GNOKEY:-gnokey}
PKG=${PKG:-gno.land/r/g187uq7s9g4npp5v8kx0x2dtzzw8c0ay0jjmj0eg/day0}
OUT="$(cd "$(dirname "$0")" && pwd)/receipts/$NET"
mkdir -p "$OUT"
SUMMARY="$OUT/summary.tsv"
[ -f "$SUMMARY" ] || printf 'label\tkey\tfunc\targs\tgas_wanted\tgas_used\tstorage_delta_bytes\tstorage_fee_ugnot\ttotal_cost_ugnot\theight\twall_ms\ttx_hash\n' > "$SUMMARY"

# call <label> <key> <func> <gas-wanted> [args...]
call() {
  local label=$1 key=$2 fn=$3 gw=$4; shift 4
  local fee=$(( (gw * PRICE + 999) / 1000 ))
  local argv=()
  for a in "$@"; do argv+=(-args "$a"); done
  local t0 t1 f="$OUT/$label.txt"
  t0=$(python3 -c 'import time;print(int(time.time()*1000))')
  {
    echo "# $label · $NET · $(date -u +%FT%TZ)"
    echo "# gnokey maketx call -pkgpath $PKG -func $fn ${argv[*]:-} -gas-wanted $gw -gas-fee ${fee}ugnot -chainid $CHAIN -remote $RPC $key"
    "$GNOKEY" maketx call -pkgpath "$PKG" -func "$fn" "${argv[@]}" \
      -gas-fee "${fee}ugnot" -gas-wanted "$gw" -chainid "$CHAIN" -remote "$RPC" \
      -broadcast -insecure-password-stdin -home "$GNOHOME" "$key" < "$GNOHOME/.password" 2>&1 | grep -v rthc_
  } > "$f" || true
  t1=$(python3 -c 'import time;print(int(time.time()*1000))')
  echo "# wall_ms $((t1 - t0))" >> "$f"
  python3 - "$f" "$label" "$key" "$fn" "$*" "$gw" "$((t1 - t0))" >> "$SUMMARY" <<'PY'
import re, sys
f, label, key, fn, args, gw, wall = sys.argv[1:]
t = open(f).read()
g = lambda p: (re.search(p, t) or [None, ""])[1]
ok = "OK!" in t
print("\t".join([label + ("" if ok else " (FAILED)"), key, fn, args.replace(" ", ","), gw,
                 g(r"GAS USED:\s+(\d+)"), g(r"STORAGE DELTA:\s+(-?\d+)"),
                 g(r"STORAGE FEE:\s+(-?\d+)"), g(r"TOTAL TX COST:\s+(\d+)"),
                 g(r"HEIGHT:\s+(\d+)"), wall, g(r"TX HASH:\s+(\S+)")]))
PY
  tail -1 "$SUMMARY"
}

# Fees are charged on gas WANTED (flat), so on a real network ask for little
# more than the gnodev slope predicts: 6M base + 30k per opcode covers the
# measured 4.3M + ~27k/opcode with headroom. GW_FIXED=<n> overrides (gnodev
# runs used 3,000,000,000 = Onyx consensus MaxGas per block, to show the cap).
gw_for() { echo "${GW_FIXED:-$(( 6000000 + 30000 * $1 ))}"; }

call new-A        crowdpad-deployer New   20000000
for n in 100 200 500 1000 2000 5000 10000 20000; do
  call "run-A-n$n" crowdpad-deployer Run "$(gw_for "$n")" "$n"
done
call press-A-5-100 crowdpad-deployer Press 20000000 5 100
call new-B        crowdpad-player2  New   20000000
call run-B-n100   crowdpad-player2  Run   20000000 100
