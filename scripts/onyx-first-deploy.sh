#!/usr/bin/env bash
# First Onyx deploy (P1c), one command, once the deployer key holds testnet GNOT:
#   1. namespace nym-crowdpad001 + chip8 + realm to the devN channel (scripts/deploy.sh),
#      timing how long the gpao oracle takes to enable the inert package
#   2. probe: Admin() must be the deployer, and the deployed bytes must equal the staged copy (both in deploy.sh)
#   3. seed ROMs 1-2 (scripts/seed.sh)
#   4. receipts on Onyx (scripts/measure-realm.sh): New / Press / Run / Fork / worst-case draw
#   5. A17 timer with a brand-new key (evidence/realm/onboard.sh)
#   6. screenshots + layout measurements of the Onyx gnoweb pages at 1280 and 390 px
#   7. P1d rehearsal: shared arcade, exhibit, fork-and-finish, score board, render budget (evidence/realm/p1d.sh)
#      + its screenshots (evidence/realm/shots-p1d.py)
#
#   scripts/onyx-first-deploy.sh [devN]          (default dev0; a rehearsal channel, never final: its
#                                                 measure/p1d steps create machines the final realm must not hold)
# Resumable: each step writes evidence/deploy/onyx/<channel>/.done-<step> when it succeeds and is skipped on a re-run,
# so a run that stops after the (immutable) realm deploy continues where it stopped. deploy.sh itself skips packages
# that are already deployed. Delete a .done-<step> file to redo that step.
# Exit 3 if the deployer has no balance (fund it from the Onyx faucet).
set -euo pipefail
CH=${1:-dev0}
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/scripts/paths.sh"
case "$CH" in final) echo "onyx-first-deploy.sh rehearses on a devN channel; the final realm goes up with scripts/deploy.sh onyx final, scripts/seed.sh onyx final, then scripts/open-final.sh onyx final" >&2; exit 2 ;; esac
crowdpad_paths "$CH" || exit 2
export GNOKEY=${GNOKEY:-gnokey}
RPC=https://rpc.onyx.testnets.gno.land:443; WEB=https://onyx.testnets.gno.land
D=$CROWDPAD_DEPLOYER; P2=$CROWDPAD_PLAYER2
bal() { "$GNOKEY" query "auth/accounts/$1" -remote "$RPC" 2>&1 | grep -o '"coins": *"[0-9]*ugnot"' | grep -o '[0-9]*' || echo 0; }
out="$root/evidence/deploy/onyx/$CH"; mkdir -p "$out"
step() { # step <name> <command...>: run once; a re-run skips it after success
  local name=$1; shift
  if [ -e "$out/.done-$name" ]; then echo "== $name: done earlier, skipped"; return; fi
  echo "== $name"; "$@"; touch "$out/.done-$name"
}
b=$(bal $D)
echo "deployer balance: ${b} ugnot"
# Budget (gnodev receipts): packages ~15.6 GNOT deposit (chip8 29,945 B + realm 125,793 B), seed ~1.3,
# measure 18 calls x 0.12 fee + ~5 deposits, p1d ~65 calls x 0.07 + ~3 deposits, player2 3, onboard 2: ~40 GNOT. Gate at 60
# for a fresh run (a resumed run needs less).
[ -e "$out/.done-deploy" ] || [ "$b" -ge 60000000 ] || { echo "need >= 60 GNOT on $D (fund it from the Onyx faucet)"; exit 3; }
# deploy.sh also probes Admin() == deployer and checks the deployed bytes against the staged copy.
step deploy "$root/scripts/deploy.sh" onyx "$CH"
step seed "$root/scripts/seed.sh" onyx "$CH"
fund_p2() { # player2 needs funds for the Fork receipt; send 3 GNOT if it has less than 2.
  if [ "$(bal $P2)" -lt 2000000 ]; then
    "$GNOKEY" maketx send -to "$P2" -send 3000000ugnot -gas-fee 2000ugnot -gas-wanted 2000000 -chainid onyx-1 -remote "$RPC" \
      -broadcast -insecure-password-stdin -home "${GNOHOME:-$HOME/.config/gno/crowdpad}" crowdpad-deployer \
      < "${GNOHOME:-$HOME/.config/gno/crowdpad}/.password" 2>&1 | grep -v rthc_ > "$out/send-player2.txt" || true
    # Same success test as deploy.sh: no OK! receipt, no .done marker (step stops here).
    grep -q '^OK!' "$out/send-player2.txt" || { echo "FAILED: send to $P2 (see $out/send-player2.txt)" >&2; exit 1; }
  fi
}
step fund-player2 fund_p2
step measure "$root/scripts/measure-realm.sh" onyx "$CH"
mkdir -p "$root/evidence/realm/onyx/$CH/shots" "$root/evidence/realm/onyx/$CH/p1d/shots"
onboard() { "$root/evidence/realm/onboard.sh" "$RPC" onyx-1 "$WEB" "$RPATH" | tee "$root/evidence/realm/onyx/$CH/onboard.tsv"; }
step onboard onboard
step shots python3 "$root/evidence/realm/shots.py" "$root/evidence/realm/onyx/$CH/shots" "$WEB" "$RURL" "$D"
p1d() { "$root/evidence/realm/p1d.sh" onyx "$CH" | tee "$root/evidence/realm/onyx/$CH/p1d-summary.txt"; }
step p1d p1d
shots_p1d() {
  local ids; ids=$(grep -o 'shared=[0-9]* exhibit=[0-9]* fork=[0-9]* maze=[0-9]*' "$root/evidence/realm/onyx/$CH/p1d/ids.txt")
  eval "$(echo "$ids" | tr ' ' '\n' | sed 's/^/P1D_/')"
  python3 "$root/evidence/realm/shots-p1d.py" "$root/evidence/realm/onyx/$CH/p1d/shots" "$WEB" "$RURL" "$P1D_shared" "$P1D_exhibit" "$P1D_fork" "$P1D_maze"
}
step shots-p1d shots_p1d
echo "done: $WEB$RURL"
