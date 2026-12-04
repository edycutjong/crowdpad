#!/usr/bin/env bash
# Day-0 check 5 (CLI half): time keypress tx -> new frame visible in gnoweb.
#   input-loop.sh <label> <rpc> <chain-id> <gnoweb-base-url> [runs]
set -euo pipefail
NET=$1; RPC=$2; CHAIN=$3; WEB=$4; RUNS=${5:-5}
GNOHOME=${GNOHOME:-$HOME/.config/gno/crowdpad}; GNOKEY=${GNOKEY:-gnokey}
A=g187uq7s9g4npp5v8kx0x2dtzzw8c0ay0jjmj0eg; PKG=${PKG:-gno.land/r/$A/day0b}
ms() { python3 -c 'import time;print(int(time.time()*1000))'; }
cycles() { curl -s "$WEB/${PKG#gno.land/}:svg/$A" | grep -o 'cycles [0-9]*' | head -1 | cut -d' ' -f2; }
echo "# input loop · $NET · $(date -u +%FT%TZ) · Press(5,100) via gnokey, then poll gnoweb until the cycle counter moves"
echo -e "run\tbefore\tafter\ttx_ms\tframe_visible_ms\ttotal_ms"
for i in $(seq 1 "$RUNS"); do
  b=$(cycles); t0=$(ms)
  "$GNOKEY" maketx call -pkgpath "$PKG" -func Press -args 5 -args 100 -gas-fee 20000ugnot -gas-wanted 20000000 \
    -chainid "$CHAIN" -remote "$RPC" -broadcast -insecure-password-stdin -home "$GNOHOME" crowdpad-deployer \
    < "$GNOHOME/.password" > /tmp/press.$$ 2>&1 || { cat /tmp/press.$$; exit 1; }
  t1=$(ms); a=$b
  while [ "$a" = "$b" ]; do a=$(cycles); done
  t2=$(ms)
  echo -e "$i\t$b\t$a\t$((t1-t0))\t$((t2-t1))\t$((t2-t0))"
done
