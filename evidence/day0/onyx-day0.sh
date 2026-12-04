#!/usr/bin/env bash
# One-shot Onyx half of the Day-0 kill test, run once the deployer key holds
# faucet GNOT (faucet.gno.land is behind hCaptcha: a human step).
#   1. addpkg the day0b stub to Onyx and time how long gpao takes to enable it
#   2. measure.sh onyx  (gas, fees, storage deposit of two machines)
#   3. input-loop.sh onyx (keypress tx -> new frame on Onyx gnoweb)
#   4. shots.py against Onyx gnoweb (display path, desktop + 390 px)
# Budget: < 5 GNOT (tight gas-wanted; deposits ~1 GNOT per machine + ~1.5 GNOT code).
set -euo pipefail
cd "$(dirname "$0")"
RPC=https://rpc.onyx.testnets.gno.land:443; CHAIN=onyx-1; WEB=https://onyx.testnets.gno.land
GNOHOME=${GNOHOME:-$HOME/.config/gno/crowdpad}; GNOKEY=${GNOKEY:-gnokey}; export GNOHOME GNOKEY
A=g187uq7s9g4npp5v8kx0x2dtzzw8c0ay0jjmj0eg; PKG=gno.land/r/$A/day0b; export PKG
OUT=receipts/onyx; mkdir -p "$OUT"
"$GNOKEY" query "bank/balances/$A" -remote "$RPC" | tee "$OUT/balance-before.txt"
ms() { python3 -c 'import time;print(int(time.time()*1000))'; }
status() { "$GNOKEY" query vm/qpkgmeta_json -data "$PKG" -remote "$RPC" 2>/dev/null | grep -o '"status":"[a-z]*"' | cut -d'"' -f4; }
if [ "$(status)" != "live" ]; then
  t0=$(ms)
  "$GNOKEY" maketx addpkg -pkgpath "$PKG" -pkgdir stub/r/day0b -gas-fee 25000ugnot -gas-wanted 25000000 \
    -max-deposit 3000000ugnot -chainid "$CHAIN" -remote "$RPC" -broadcast -insecure-password-stdin \
    -home "$GNOHOME" crowdpad-deployer < "$GNOHOME/.password" 2>&1 | grep -v rthc_ | tee "$OUT/addpkg-day0b.txt"
  t1=$(ms)
  while [ "$(status)" != "live" ]; do sleep 1; [ $(( $(ms) - t1 )) -gt 600000 ] && { echo "not enabled after 10 min: $(status)"; exit 2; }; done
  t2=$(ms)
  echo -e "addpkg_ms\t$((t1-t0))\napprove_after_inclusion_ms\t$((t2-t1))" | tee "$OUT/gpao-approval.tsv"
fi
# A second key needs funds for machine B: 5 GNOT from the deployer.
P2=$("$GNOKEY" list -home "$GNOHOME" | grep crowdpad-player2 | grep -o 'addr: g1[a-z0-9]*' | cut -d' ' -f2)
"$GNOKEY" maketx send -to "$P2" -send 5000000ugnot -gas-fee 2000ugnot -gas-wanted 2000000 -chainid "$CHAIN" \
  -remote "$RPC" -broadcast -insecure-password-stdin -home "$GNOHOME" crowdpad-deployer < "$GNOHOME/.password" > "$OUT/send-player2.txt" 2>&1
./measure.sh onyx "$RPC" "$CHAIN" 1
./input-loop.sh onyx "$RPC" "$CHAIN" "$WEB" 5 | tee "$OUT/input-loop.tsv"
mkdir -p display; python3 shots.py display "$WEB" onyx- > display/onyx-measurements.json || true
"$GNOKEY" query "bank/balances/$A" -remote "$RPC" | tee "$OUT/balance-after.txt"
