#!/usr/bin/env bash
# Gas and storage receipts for the deployed realm (P1c). Every number the
# realm prints (DefaultCycles, MaxCycles, deposit, press gas) comes from here.
#   scripts/measure-realm.sh <net> <channel>   -> evidence/realm/<net>/<channel>/{*.txt,receipts.tsv}
# Needs a fresh channel (the deployer makes 3 machines, player2 1; the cap is 4). Also creates the shared arcade on the
# worst-case ROM (P1d), which evidence/realm/p1d.sh then re-points.
# Calls (deployer key unless noted):
#   New(maze) · 6 Press on maze (FX0A-waiting turn-based ROM) · New(title) · 4 Press on title
#   Run(title, 340) · Fork(maze machine) by player2 · Press(cycles=1) · Reset(drawwall machine)
#   worst case: Upload "drawwall" (octo profile, so no display wait: I=font 0, then 700 x D01F, a
#   15-row draw wrapping at the edges, then a jump back to the first draw), New, Run n = 10, 100, 340,
#   300, 700: every cycle after the first is a full wrapping draw, the costliest fuel unit (P1a ladder);
#   then Hide the probe ROM so it never appears in the gallery.
set -euo pipefail
NET=${1:?net}; CH=${2:?channel}
root="$(cd "$(dirname "$0")/.." && pwd)"
GNOKEY=${GNOKEY:-gnokey}; GNOHOME=${GNOHOME:-$HOME/.config/gno/crowdpad}
case "$NET" in
  gnodev) RPC=127.0.0.1:26657; CHAIN=dev ;;
  onyx)   RPC=https://rpc.onyx.testnets.gno.land:443; CHAIN=onyx-1 ;;
  gnodev2) RPC=${GNODEV_RPC:-127.0.0.1:46657}; CHAIN=onyx-1 ;;   # a second gnodev started with -chain-id onyx-1 (renders the onyx-1 branches before Onyx)
  *) exit 2 ;;
esac
. "$root/scripts/paths.sh"; crowdpad_paths "$CH" || exit 2
out="$root/evidence/realm/$NET/$CH"; mkdir -p "$out"
tsv="$out/receipts.tsv"
[ -f "$tsv" ] || echo -e "label\tkey\tfunc\targs\tgas_used\tstorage_delta_bytes\tstorage_fee_ugnot\theight\tresult" > "$tsv"
cnt="$out/.n"; [ -f "$cnt" ] || echo 0 > "$cnt"
call() { # call <label> <key> <func> <args...>  -> echoes the return value
  local label=$1 key=$2 fn=$3; shift 3
  local a=() x; for x in "$@"; do a+=(-args "$x"); done
  local n; n=$(( $(cat "$cnt") + 1 )); echo $n > "$cnt"; local f="$out/$(printf %02d $n)-$label.txt"
  { echo "# $(date -u +%FT%TZ) $fn $* (key $key)"
    "$GNOKEY" maketx call -pkgpath "$RPATH" -func "$fn" ${a[@]+"${a[@]}"} -gas-fee 120000ugnot -gas-wanted 120000000 \
      -max-deposit 5000000ugnot -chainid "$CHAIN" -remote "$RPC" -broadcast -insecure-password-stdin \
      -home "$GNOHOME" "$key" < "$GNOHOME/.password" 2>&1 | grep -v rthc_; } > "$f"
  local gas sd sf h res
  gas=$(grep -o 'GAS USED: *[0-9]*' "$f" | grep -o '[0-9]*$' || echo ERR)
  sd=$(grep -o 'STORAGE DELTA: *-\?[0-9]*' "$f" | grep -o '\-\?[0-9]*$' || echo 0)
  sf=$(grep -o 'STORAGE FEE: *[0-9]*' "$f" | grep -o '[0-9]*$' || echo 0)
  h=$(grep -o 'HEIGHT: *[0-9]*' "$f" | grep -o '[0-9]*$' || echo -)
  res=$(grep -m1 -o '^("[^"]*" string)' "$f" | grep -o '"[^"]*"' | tr -d '"' || true)
  echo -e "$label\t$key\t$fn\t$*\t$gas\t$sd\t$sf\t$h\t${res:--}" >> "$tsv"
  [ "$gas" = ERR ] && { echo "FAILED: $label (see $f)" >&2; grep -m3 'Data:\|log:' "$f" >&2; exit 1; }
  echo "$res"
}
romid() { "$GNOKEY" query vm/qeval -data "$RPATH.RomByHash(\"$(shasum -a 256 "$root/roms/$1" | cut -d' ' -f1)\")" -remote "$RPC" 2>&1 | grep -o '"[0-9]\+"' | tr -d '"'; }
MAZE=$(romid maze.ch8); TITLE=$(romid title.ch8)
[ -n "$MAZE" ] && [ -n "$TITLE" ] || { echo "seed the ROMs first (scripts/seed.sh)" >&2; exit 1; }
P2=crowdpad-player2; D=crowdpad-deployer; C=$("$GNOKEY" query vm/qeval -data "$RPATH.DefaultCycles()" -remote "$RPC" 2>&1 | grep -o '([0-9]* int)' | grep -o '[0-9]*')
maze=$(call new-maze $D New "$MAZE")
for k in 6 8 8 6 2 4; do call press-maze-$k $D Press "$maze" $k "$C" >/dev/null; done
title=$(call new-title $D New "$TITLE")
for k in 5 6 7 C; do call press-title-$k $D Press "$title" $((16#$k)) "$C" >/dev/null; done
call run-title $D Run "$title" "$C" >/dev/null
call press-cycles-1 $D Press "$maze" 6 1 >/dev/null
call fork-maze-by-p2 $P2 Fork "$maze" "" >/dev/null
# worst case: draw wall (A050, 700 x D01F, 1202), octo profile
wall="a050$(printf 'd01f%.0s' $(seq 1 700))1202"
dl=$("$GNOKEY" query vm/qeval -data "$RPATH.RomByHash(\"$(printf '%s' "$wall" | xxd -r -p | shasum -a 256 | cut -d' ' -f1)\")" -remote "$RPC" 2>&1 | grep -o '"[0-9]\+"' | tr -d '"' || true)
[ -n "$dl" ] || dl=$(call upload-drawwall $D Upload "drawwall (gas probe)" "the Crowdpad authors" "CC0-1.0" octo "" "$wall")
w=$(call new-drawwall $D New "$dl")
for c in 10 100 300 340 700; do call run-drawwall-$c $D Run "$w" $c >/dev/null; done
# Reset reboots a machine (DefaultCycles) and stores it: the pure-draw ROM is its worst case.
call reset-drawwall $D Reset "$w" "" >/dev/null
# P1d: the same worst-case ROM as the shared arcade, one default press by another address (adds the cooldown write
# on top of the private-machine Press cost). p1d.sh re-points the shared arcade to Maze Walker afterwards.
sh=$(call set-shared-drawwall $D SetShared "$dl")
call shared-press-drawwall-300 $P2 Press "$sh" 5 "$C" >/dev/null
# The probe is admin-uploaded (so reviewed); delist it so it never shows on the judged pages.
call hide-drawwall $D Hide "$dl" true >/dev/null
cut -f1,3,5,6 "$tsv" | column -t
