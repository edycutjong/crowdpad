#!/usr/bin/env bash
# Seed the ROM registry: Upload ROMs 1-2 (CC0-1.0, roms/*.ch8) unless the
# same bytes are already registered (idempotent by SHA-256, RomByHash), and
# mark the team's second key with SetTeam (its board entries read "(team)").
#   scripts/seed.sh <net> <channel>      receipts: evidence/deploy/<net>/<channel>/seed-*.txt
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
seed() { # seed <file> <name> <keymap>
  local f=$1 name=$2 km=$3 hx h id
  hx=$(xxd -p "$root/roms/$f" | tr -d '\n'); h=$(shasum -a 256 "$root/roms/$f" | cut -d' ' -f1)
  id=$("$GNOKEY" query vm/qeval -data "$RPATH.RomByHash(\"$h\")" -remote "$RPC" 2>&1 | grep -o 'data: ("[0-9]*"' | grep -o '[0-9]\+' || true)
  if [ -n "$id" ]; then echo "  $f already registered as ROM $id"; return; fi
  { echo "# $(date -u +%FT%TZ) Upload $name ($f, sha256 $h)"
    "$GNOKEY" maketx call -pkgpath "$RPATH" -func Upload -args "$name" -args "the Crowdpad authors" -args "CC0-1.0" \
      -args vip -args "$km" -args "$hx" -gas-fee 60000ugnot -gas-wanted 60000000 -max-deposit 2000000ugnot \
      -chainid "$CHAIN" -remote "$RPC" -broadcast -insecure-password-stdin -home "$GNOHOME" "$KEY" < "$GNOHOME/.password" 2>&1 | grep -v rthc_
  } > "$out/seed-${f%.ch8}.txt"
  grep -E '^(OK|GAS USED|STORAGE DELTA|TX HASH)|Error|^\(' "$out/seed-${f%.ch8}.txt" | sed "s/^/  $f: /"
  grep -q '^OK!' "$out/seed-${f%.ch8}.txt" || { echo "FAILED: Upload $f" >&2; exit 1; }
}
seed title.ch8 "Crowdpad Title" ""
seed maze.ch8 "Maze Walker" "2:▲ 4:◀ 6:▶ 8:▼"
# The team's second key plays in rehearsals and the video: label it on every board.
if "$GNOKEY" query vm/qeval -data "$RPATH.IsTeam(\"$CROWDPAD_PLAYER2\")" -remote "$RPC" 2>&1 | grep -q '(true bool)'; then
  echo "  $CROWDPAD_PLAYER2 already marked team"
else
  "$GNOKEY" maketx call -pkgpath "$RPATH" -func SetTeam -args "$CROWDPAD_PLAYER2" -args true -gas-fee 30000ugnot -gas-wanted 30000000 \
    -chainid "$CHAIN" -remote "$RPC" -broadcast -insecure-password-stdin -home "$GNOHOME" "$KEY" < "$GNOHOME/.password" 2>&1 | grep -v rthc_ > "$out/seed-team.txt"
  grep -q '^OK!' "$out/seed-team.txt" || { echo "FAILED: SetTeam $CROWDPAD_PLAYER2 (see $out/seed-team.txt)" >&2; exit 1; }
  echo "  $CROWDPAD_PLAYER2 marked team"
fi
