#!/usr/bin/env bash
# A17 timer: a brand-new key goes funded -> own machine -> first keypress, via gnokey,
# and the new frame is visible on the gnoweb page. The faucet step is a transfer from the
# deployer on gnodev (on Onyx it is the hCaptcha faucet: a human step, timed separately).
#   onboard.sh <rpc> <chain-id> <gnoweb-base> <realm-path>     (prints a TSV to stdout)
set -euo pipefail
RPC=$1; CHAIN=$2; WEB=$3; R=$4
GNOKEY=${GNOKEY:-gnokey}; DH=${GNOHOME:-$HOME/.config/gno/crowdpad}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
ms() { python3 -c 'import time;print(int(time.time()*1000))'; }
t0=$(ms)
printf 'onboard-pw\nonboard-pw\n' | "$GNOKEY" add -insecure-password-stdin -home "$T" fresh > "$T/add.txt" 2>&1
A=$("$GNOKEY" list -home "$T" 2>/dev/null | grep -o 'addr: g1[0-9a-z]*' | cut -d' ' -f2)
t1=$(ms)
"$GNOKEY" maketx send -to "$A" -send 5000000ugnot -gas-fee 2000ugnot -gas-wanted 2000000 -chainid "$CHAIN" -remote "$RPC" \
  -broadcast -insecure-password-stdin -home "$DH" crowdpad-deployer < "$DH/.password" > "$T/send.txt" 2>&1
t2=$(ms)
id=$(echo onboard-pw | "$GNOKEY" maketx call -pkgpath "$R" -func New -args 2 -gas-fee 60000ugnot -gas-wanted 60000000 \
  -max-deposit 1200000ugnot -chainid "$CHAIN" -remote "$RPC" -broadcast -insecure-password-stdin -home "$T" fresh 2>&1 | grep -o '^("[0-9]*"' | tr -d '("')
t3=$(ms)
echo onboard-pw | "$GNOKEY" maketx call -pkgpath "$R" -func Press -args "$id" -args 6 -args 300 -gas-fee 60000ugnot -gas-wanted 60000000 \
  -max-deposit 200000ugnot -chainid "$CHAIN" -remote "$RPC" -broadcast -insecure-password-stdin -home "$T" fresh > "$T/press.txt" 2>&1
t4=$(ms)
until curl -s "$WEB${R#gno.land}:m/$id" | grep -q 'key 6 read'; do sleep 0.2; done
t5=$(ms)
echo -e "address\tmachine\tkey_ms\tfund_ms\tnew_ms\tpress_ms\tframe_visible_ms\ttotal_ms"
echo -e "$A\t$id\t$((t1-t0))\t$((t2-t1))\t$((t3-t2))\t$((t4-t3))\t$((t5-t4))\t$((t5-t0))"
