#!/usr/bin/env bash
# First Onyx deploy (P1c), one command, once the deployer key holds testnet GNOT:
#   1. namespace nym-crowdpad001 + chip8 + realm to the devN channel (scripts/deploy.sh),
#      timing how long the gpao oracle takes to enable the inert package
#   2. probe: Admin() must be the deployer (init ran with the creator as origin caller)
#   3. seed ROMs 1-2 (scripts/seed.sh)
#   4. receipts on Onyx (scripts/measure-realm.sh): New / Press / Run / Fork / worst-case draw
#   5. A17 timer with a brand-new key (evidence/realm/onboard.sh)
#   6. screenshots + layout measurements of the Onyx gnoweb pages at 1280 and 390 px
#   7. P1d rehearsal: shared arcade, exhibit, fork-and-finish, score board, render budget (evidence/realm/p1d.sh)
#      + its screenshots (evidence/realm/shots-p1d.py)
#
#   scripts/onyx-first-deploy.sh [devN]          (default dev0)
# Exit 3 if the deployer has no balance (fund it from the Onyx faucet).
set -euo pipefail
CH=${1:-dev0}
root="$(cd "$(dirname "$0")/.." && pwd)"
export GNOKEY=${GNOKEY:-gnokey}
RPC=https://rpc.onyx.testnets.gno.land:443; WEB=https://onyx.testnets.gno.land
D=g187uq7s9g4npp5v8kx0x2dtzzw8c0ay0jjmj0eg; P2=g1jzpsk0dusuwyy2hfv4p6nln6yedg3x9c7af2sn
R=gno.land/r/nym-crowdpad001/$CH/crowdpad/v1
bal() { "$GNOKEY" query "auth/accounts/$1" -remote "$RPC" 2>&1 | grep -o '"coins": *"[0-9]*ugnot"' | grep -o '[0-9]*' || echo 0; }
b=$(bal $D)
echo "deployer balance: ${b} ugnot"
# Budget (gnodev receipts): packages ~15.6 GNOT deposit (chip8 29,945 B + realm 125,793 B), seed ~1.3,
# measure 18 calls x 0.12 fee + ~5 deposits, p1d ~65 calls x 0.07 + ~3 deposits, player2 3, onboard 2: ~40 GNOT. Gate at 60.
[ "$b" -ge 60000000 ] || { echo "need >= 60 GNOT on $D (fund it from the Onyx faucet)"; exit 3; }
out="$root/evidence/deploy/onyx/$CH"; mkdir -p "$out"
"$root/scripts/deploy.sh" onyx "$CH"
"$GNOKEY" query vm/qeval -data "$R.Admin()" -remote "$RPC" 2>&1 | grep -v rthc_ | tee "$out/probe-admin.txt"
grep -q "$D" "$out/probe-admin.txt" || { echo "PROBE FAILED: Admin() is not the deployer" >&2; exit 1; }
"$root/scripts/seed.sh" onyx "$CH"
# player2 needs funds for the Fork receipt; send 3 GNOT if it has less than 2.
if [ "$(bal $P2)" -lt 2000000 ]; then
  "$GNOKEY" maketx send -to "$P2" -send 3000000ugnot -gas-fee 2000ugnot -gas-wanted 2000000 -chainid onyx-1 -remote "$RPC" \
    -broadcast -insecure-password-stdin -home "${GNOHOME:-$HOME/.config/gno/crowdpad}" crowdpad-deployer \
    < "${GNOHOME:-$HOME/.config/gno/crowdpad}/.password" | grep -v rthc_ > "$out/send-player2.txt"
fi
"$root/scripts/measure-realm.sh" onyx "$CH"
mkdir -p "$root/evidence/realm/onyx/$CH"
"$root/evidence/realm/onboard.sh" "$RPC" onyx-1 "$WEB" "$R" | tee "$root/evidence/realm/onyx/$CH/onboard.tsv"
mkdir -p "$root/evidence/realm/onyx/$CH/shots"
python3 "$root/evidence/realm/shots.py" "$root/evidence/realm/onyx/$CH/shots" "$WEB" "/r/nym-crowdpad001/$CH/crowdpad/v1" "$D" > /dev/null
"$root/evidence/realm/p1d.sh" onyx "$CH" | tee "$root/evidence/realm/onyx/$CH/p1d-summary.txt"
ids=$(grep -o 'shared=[0-9]* exhibit=[0-9]* fork=[0-9]* maze=[0-9]*' "$root/evidence/realm/onyx/$CH/p1d/ids.txt")
eval "$(echo "$ids" | tr ' ' '\n' | sed 's/^/P1D_/')"
mkdir -p "$root/evidence/realm/onyx/$CH/p1d/shots"
python3 "$root/evidence/realm/shots-p1d.py" "$root/evidence/realm/onyx/$CH/p1d/shots" "$WEB" "/r/nym-crowdpad001/$CH/crowdpad/v1" "$P1D_shared" "$P1D_exhibit" "$P1D_fork" "$P1D_maze" > /dev/null
echo "done: $WEB/r/nym-crowdpad001/$CH/crowdpad/v1"
