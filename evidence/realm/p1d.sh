#!/usr/bin/env bash
# P1d rehearsal on a deployed realm: shared arcade, exhibit, fork-and-finish, score board, render budget.
#   evidence/realm/p1d.sh <net> <channel>       (seed.sh must have run: Maze Walker + title are registered)
# Receipts: evidence/realm/<net>/<channel>/p1d/{receipts.tsv,NN-*.txt,render-budget.tsv,board.txt}
# Every call uses the flags the pages print, so the rehearsal also proves them.
# A call that panics is recorded (status FAIL + the panic text), not fatal: the cooldown demo needs it.
set -uo pipefail
NET=${1:?net}; CH=${2:?channel}
root="$(cd "$(dirname "$0")/../.." && pwd)"
GNOKEY=${GNOKEY:-gnokey}; GNOHOME=${GNOHOME:-$HOME/.config/gno/crowdpad}
case "$NET" in
  gnodev) RPC=127.0.0.1:26657; CHAIN=dev ;;
  onyx)   RPC=https://rpc.onyx.testnets.gno.land:443; CHAIN=onyx-1 ;;
  gnodev2) RPC=${GNODEV_RPC:-127.0.0.1:46657}; CHAIN=onyx-1 ;;   # a second gnodev started with -chain-id onyx-1 (renders the onyx-1 branches before Onyx)
  *) exit 2 ;;
esac
. "$root/scripts/paths.sh"; crowdpad_paths "$CH" || exit 2
out="$root/evidence/realm/$NET/$CH/p1d"; mkdir -p "$out"
tsv="$out/receipts.tsv"; echo -e "label\tkey\tfunc\targs\tstatus\tgas_used\tstorage_delta_bytes\theight\tresult_or_panic" > "$tsv"
n=0; D=crowdpad-deployer; P2=crowdpad-player2
# The flags the pages print, read from the generated table (scripts/measure.py --check fails if this stops being so).
tbl() { grep -o "^	$1 = \"[0-9]*\"" "$root/r/crowdpad/gas_table.gno" | grep -o '[0-9]*'; }
call() { # call <label> <key> <func> <args...> -> prints the return value; status in $LASTSTATUS
  local label=$1 key=$2 fn=$3; shift 3
  local a=() x; for x in "$@"; do a+=(-args "$x"); done
  # Press/Run use pressGasWanted/pressGasFee/pressMaxDeposit; everything else newGasWanted/newGasFee/machineMaxDeposit.
  local gw=$(tbl newGasWanted) gf=$(tbl newGasFee) md=$(tbl machineMaxDeposit)
  case "$fn" in Press|Run) gw=$(tbl pressGasWanted); gf=$(tbl pressGasFee); md=$(tbl pressMaxDeposit) ;; esac
  n=$((n+1)); local f="$out/$(printf %02d $n)-$label.txt"
  { echo "# $(date -u +%FT%TZ) $fn $* (key $key)"
    "$GNOKEY" maketx call -pkgpath "$RPATH" -func "$fn" ${a[@]+"${a[@]}"} -gas-fee ${gf}ugnot -gas-wanted $gw \
      -max-deposit ${md}ugnot -chainid "$CHAIN" -remote "$RPC" -broadcast -insecure-password-stdin \
      -home "$GNOHOME" "$key" < "$GNOHOME/.password" 2>&1 | grep -v rthc_; } > "$f"
  local gas sd h res
  gas=$(grep -o 'GAS USED: *[0-9]*' "$f" | grep -o '[0-9]*$' || echo 0)
  sd=$(grep -o 'STORAGE DELTA: *-\?[0-9]*' "$f" | grep -o '\-\?[0-9]*$' || echo 0)
  h=$(grep -o 'HEIGHT: *[0-9]*' "$f" | grep -o '[0-9]*$' || echo -)
  if grep -q '^OK!' "$f"; then LASTSTATUS=OK; res=$(grep -m1 -o '^("[^"]*" string)' "$f" | grep -o '"[^"]*"' | tr -d '"' || true)
  else LASTSTATUS=FAIL; res=$(grep -m1 -o 'crowdpad: [^"]*' "$f" | head -1 || true); [ -n "$res" ] || res=$(grep -m1 'Data:' "$f" || true); fi
  echo -e "$label\t$key\t$fn\t$*\t$LASTSTATUS\t$gas\t$sd\t$h\t${res:--}" >> "$tsv"
  echo "$res"
}
q() { "$GNOKEY" query vm/qeval -data "$RPATH.$1" -remote "$RPC" 2>&1 | grep -v rthc_; }
romid() { q "RomByHash(\"$(shasum -a 256 "$root/roms/$1" | cut -d' ' -f1)\")" | grep -o '"[0-9]\+"' | tr -d '"'; }
MAZE=$(romid maze.ch8); [ -n "$MAZE" ] || { echo "seed the ROMs first (scripts/seed.sh)" >&2; exit 1; }
KEYS=($(sed 's/.*keys //' "$root/evidence/p1d/maze-solution.txt"))   # shortest route, from TestMazeWalkerSolution
echo "route: ${KEYS[*]} (${#KEYS[@]} steps)"

# 1. shared arcade + a short press
SH=$(call set-shared $D SetShared "$MAZE")
call shared-press-p2-1 $P2 Press "$SH" "${KEYS[0]}" 300 >/dev/null
call shared-press-p2-2-too-soon $P2 Press "$SH" "${KEYS[1]}" 300 >/dev/null     # expect FAIL: cooldown
call shared-press-deployer $D Press "$SH" "${KEYS[1]}" 300 >/dev/null           # another address is not blocked
call shared-run-p2 $P2 Run "$SH" 100 >/dev/null                                   # expect FAIL: no Run on the shared arcade
call shared-press-cycles-301 $P2 Press "$SH" 6 301 >/dev/null                     # expect FAIL: batch cap
# 2. the exhibit: a deployer machine walked 14 steps into the maze, then pinned
EX=$(call new-exhibit $D New "$MAZE")
for i in $(seq 0 13); do call exhibit-press-$i $D Press "$EX" "${KEYS[$i]}" 300 >/dev/null; done
call set-exhibit-not-admin $P2 SetExhibit "$EX" >/dev/null                        # expect FAIL
call set-exhibit $D SetExhibit "$EX" >/dev/null
call set-exhibit-shared $D SetExhibit "$SH" >/dev/null                            # expect FAIL: not admin-owned
call shared-fork-into-p2 $P2 Fork "$EX" "$SH" >/dev/null                          # expect FAIL: nobody can fork over the shared arcade
# 3. player2 forks the exhibit position and finishes the maze on the fork
FK=$(call fork-exhibit $P2 Fork "$EX" "")
for i in $(seq 14 $((${#KEYS[@]}-1))); do call fork-press-$i $P2 Press "$FK" "${KEYS[$i]}" 300 >/dev/null; done
call fork-press-after-finish $P2 Press "$FK" 6 300 >/dev/null                      # expect FAIL: a Halted machine refuses presses
q "Scoreboard(\"$MAZE\")" | tee "$out/board.txt"
# 4. render budget: every route, bytes and wall time (vm/qrender)
echo -e "route\tbytes\tseconds" > "$out/render-budget.tsv"
for r in "" "m/$SH" "m/$EX" "m/$FK" "rom/$MAZE" "gas" "owner?addr=$("$GNOKEY" list -home "$GNOHOME" 2>/dev/null | grep -o 'addr: [a-z0-9]*' | head -1 | cut -d' ' -f2)"; do
  t0=$(python3 -c 'import time;print(time.time())')
  b=$("$GNOKEY" query vm/qrender -data "${RPATH}:$r" -remote "$RPC" 2>&1 | grep -v rthc_ | wc -c | tr -d ' ')
  t1=$(python3 -c 'import time;print(time.time())')
  echo -e "${r:-home}\t$b\t$(python3 -c "print(round($t1-$t0,2))")" >> "$out/render-budget.tsv"
done
echo "shared=$SH exhibit=$EX fork=$FK maze=$MAZE" | tee "$out/ids.txt"
cut -f1,5,6,7,9 "$tsv" | column -t -s$'\t' | cut -c1-200
