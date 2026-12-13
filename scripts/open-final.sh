#!/usr/bin/env bash
# Open the arcade on a seeded realm: the shared arcade and the exhibit on Maze Walker, so the home page shows
# what the product is (exhibit, shared keypad, wall, board) instead of a two-ROM gallery.
#   scripts/open-final.sh <net> <channel>      after deploy.sh + seed.sh; receipts: evidence/deploy/<net>/<channel>/open-*.txt
# Idempotent: SetShared only while SharedID() is empty; the exhibit machine is created once (its id is kept in
# open-exhibit-id.txt), then walked along scripts/exhibit-path.tsv (Maze Walker's first 20 steps, DefaultCycles() read
# from the realm): before every press the script reads FrameHash(id) from the chain, finds which step of the path the
# machine is at and presses the next key, so a re-run never presses twice and an off-path machine stops the script.
# SetExhibit only while ExhibitID() is empty and only once the machine shows step 20's frame.
# Touches Maze Walker only: no synthetic ROM, no measurement machines (those stay on devN rehearsal channels).
# Gas flags come from r/crowdpad/gas_table.gno (generated from receipts), never typed here.
set -euo pipefail
NET=${1:?net}; CH=${2:?channel}
root="$(cd "$(dirname "$0")/.." && pwd)"
GNOKEY=${GNOKEY:-gnokey}; GNOHOME=${GNOHOME:-$HOME/.config/gno/crowdpad}; KEY=${KEY:-crowdpad-deployer}
case "$NET" in
  gnodev) RPC=${GNODEV_RPC:-127.0.0.1:26657}; CHAIN=dev ;;   # GNODEV_RPC: a second gnodev (reset rehearsal)
  onyx)   RPC=https://rpc.onyx.testnets.gno.land:443; CHAIN=onyx-1 ;;
  gnodev2) RPC=${GNODEV_RPC:-127.0.0.1:46657}; CHAIN=onyx-1 ;;   # a second gnodev started with -chain-id onyx-1 (renders the onyx-1 branches before Onyx)
  *) exit 2 ;;
esac
. "$root/scripts/paths.sh"
crowdpad_paths "$CH" || exit 2
out="$root/evidence/deploy/$NET/$CH"; mkdir -p "$out"
tbl() { grep -oE "^[[:space:]]*$1[[:space:]]*=[[:space:]]*\"[0-9]+\"" "$root/r/crowdpad/gas_table.gno" | grep -oE '[0-9]+' || true; }
NEW_W=$(tbl newGasWanted); NEW_F=$(tbl newGasFee); NEW_D=$(tbl machineMaxDeposit)
PRESS_W=$(tbl pressGasWanted); PRESS_F=$(tbl pressGasFee); PRESS_D=$(tbl pressMaxDeposit)
SEED_W=$(tbl seedGasWanted); SEED_F=$(tbl seedGasFee)
for v in NEW_W NEW_F NEW_D PRESS_W PRESS_F PRESS_D SEED_W SEED_F; do [ -n "${!v}" ] || { echo "gas_table.gno has no value for $v" >&2; exit 1; }; done
# qstr <expr>: the string an exported getter returns. A failed query or a reply without a string must stop the
# script: reading it as "" would make SetShared re-point (and clear) a live shared arcade. Call it as VAR=$(qstr ...)
# so set -e sees the failure.
qstr() { local o
  o=$("$GNOKEY" query vm/qeval -data "$RPATH.$1" -remote "$RPC" 2>&1) || { echo "query $1 failed: $o" >&2; exit 1; }
  if grep -q '^data: ( string)$' <<<"$o"; then return; fi # vm/qeval prints an empty string as "( string)"
  grep -q '^data: ("[^"]*" string)' <<<"$o" || { echo "query $1: no string in the reply: $o" >&2; exit 1; }
  sed -n 's/^data: ("\([^"]*\)" string).*/\1/p' <<<"$o" | head -1; }
call() { # call <receipt> <gas-wanted> <fee> <deposit> <func> <args...>: fails unless the receipt says OK!
  local f="$out/open-$1.txt" w=$2 fee=$3 dep=$4 fn=$5; shift 5
  local a=(); for x in "$@"; do a+=(-args "$x"); done
  { echo "# $(date -u +%FT%TZ) $fn $*"
    "$GNOKEY" maketx call -pkgpath "$RPATH" -func "$fn" "${a[@]}" -gas-wanted "$w" -gas-fee "${fee}ugnot" -max-deposit "${dep}ugnot" \
      -chainid "$CHAIN" -remote "$RPC" -broadcast -insecure-password-stdin -home "$GNOHOME" "$KEY" < "$GNOHOME/.password" 2>&1 | grep -v rthc_ || true
  } > "$f"
  grep -E '^(OK|GAS USED|STORAGE DELTA|TX HASH)|Error' "$f" | sed "s/^/  $fn: /" || true
  grep -q '^OK!' "$f" || { echo "FAILED: $fn (see $f)" >&2; exit 1; }
}
h=$(shasum -a 256 "$root/roms/maze.ch8" | cut -d' ' -f1)
MAZE=$(qstr "RomByHash(\"$h\")")
[ -n "$MAZE" ] || { echo "Maze Walker (sha256 $h) is not registered on $RPATH: run scripts/seed.sh $NET $CH first" >&2; exit 1; }
CYC=$("$GNOKEY" query vm/qeval -data "$RPATH.DefaultCycles()" -remote "$RPC" 2>&1 | grep -o 'data: ([0-9]* int)' | grep -o '[0-9]\+' || true)
[ -n "$CYC" ] || { echo "no DefaultCycles() from $RPATH" >&2; exit 1; }
echo "  Maze Walker is ROM $MAZE; DefaultCycles $CYC"

SH=$(qstr 'SharedID()')
if [ -n "$SH" ]; then
  echo "  shared arcade already open: machine $SH"
else
  call shared "$NEW_W" "$NEW_F" "$NEW_D" SetShared "$MAZE"
  SH=$(qstr 'SharedID()'); echo "  shared arcade: machine $SH"
fi

EXS=$(qstr 'ExhibitID()')
if [ -n "$EXS" ]; then
  echo "  exhibit already set: machine $EXS"
else
  idf="$out/open-exhibit-id.txt"
  newf="$out/open-exhibit-new.txt"
  # A cached id must still be one of the deployer's machines on THIS chain: after a testnet reset (or on a fresh gnodev)
  # the old receipts describe a chain that is gone, so they move aside to stale-<time>/ and the exhibit is made again.
  if [ -s "$idf" ]; then
    mine=$("$GNOKEY" query vm/qeval -data "$RPATH.MachinesOf(\"$CROWDPAD_DEPLOYER\")" -remote "$RPC" 2>&1) \
      || { echo "query MachinesOf failed: $mine" >&2; exit 1; }
    if ! grep -q "(\"$(cat "$idf")\" string)" <<<"$mine"; then
      st="$out/stale-$(date -u +%Y%m%dT%H%M%SZ)"; mkdir -p "$st"
      mv "$out"/open-exhibit-* "$st"/
      echo "  cached exhibit machine $(cat "$st/open-exhibit-id.txt") is not on this chain (reset?): receipts moved to ${st#$root/}"
    fi
  fi
  if [ ! -s "$idf" ]; then
    # A New that succeeded earlier (OK! receipt kept) is never sent again: its id is parsed from that receipt.
    { [ -e "$newf" ] && grep -q '^OK!' "$newf"; } || call exhibit-new "$NEW_W" "$NEW_F" "$NEW_D" New "$MAZE"
    { grep -o '^("[0-9]*" string)' "$newf" | grep -o '[0-9]\+' || true; } > "$idf"
    [ -s "$idf" ] || { echo "FAILED: no machine id in $newf" >&2; exit 1; }
  fi
  EX=$(cat "$idf")
  path="$root/scripts/exhibit-path.tsv"; last=$(awk -F'\t' '/^[0-9]/ {n=$1} END {print n}' "$path")
  # Every press must move the machine to a later step: a press that lands (OK!) without advancing it stops the
  # script before it pays for another one, so the walk sends at most $last presses.
  prev=-1
  while :; do
    fh=$(qstr "FrameHash(\"$EX\")"); fh=${fh:0:16}
    at=$(awk -F'\t' -v h="$fh" '/^[0-9]/ && $3 == h {print $1}' "$path")
    [ -n "$at" ] || { echo "FAILED: machine $EX shows frame $fh, which is on no step of $path" >&2; exit 1; }
    [ "$(printf '%s\n' "$at" | wc -l)" -eq 1 ] || { echo "FAILED: frame $fh is on more than one step of $path ($(echo $at)): fix the path" >&2; exit 1; }
    [ "$at" -gt "$prev" ] || { echo "FAILED: machine $EX is still at step $at after the press toward step $((prev + 1)): stopping before another paid press" >&2; exit 1; }
    prev=$at
    [ "$at" -lt "$last" ] || break
    nk=$(awk -F'\t' -v n=$((at + 1)) '/^[0-9]/ && $1 == n {print $2}' "$path")
    rf="$out/open-exhibit-press-$(printf %02d $((at + 1))).txt"
    # A press already recorded as OK is never sent again (and its receipt never overwritten): if the chain still
    # shows the step before it, the read is stale or the chain was reset; stop and let a human look.
    if [ -e "$rf" ] && grep -q '^OK!' "$rf"; then
      echo "FAILED: ${rf#$root/} records an OK press, but machine $EX reads as step $at (stale read or reset?): nothing sent" >&2; exit 1
    fi
    call "exhibit-press-$(printf %02d $((at + 1)))" "$PRESS_W" "$PRESS_F" "$PRESS_D" Press "$EX" "$nk" "$CYC"
    # Read after write: wait (up to 60 s) until the RPC shows a new frame, so a node that lags behind the one that
    # took the tx does not read as "still at step $at".
    for _ in $(seq 1 20); do
      nfh=$(qstr "FrameHash(\"$EX\")"); [ "${nfh:0:16}" != "$fh" ] && break; sleep 3
    done
  done
  echo "  exhibit machine $EX is at step $last of the path (frame $fh)"
  call exhibit-set "$SEED_W" "$SEED_F" "$PRESS_D" SetExhibit "$EX"
  echo "  exhibit: machine $EX"
fi
