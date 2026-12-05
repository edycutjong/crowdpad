#!/usr/bin/env bash
# Redeploy Crowdpad from nothing, in one command (testnet-reset insurance; also the freeze deploy):
#   scripts/redeploy.sh <net> <channel>       net gnodev | onyx · channel final | devN
#   1. scripts/deploy.sh     p/chip8 + r/crowdpad by transaction; Admin() and the deployed bytes are checked
#   2. scripts/seed.sh       ROMs 1-2 (skipped when RomByHash finds them) + SetTeam for the team's second key
#   3. scripts/open-final.sh shared arcade + the exhibit walked to step 20 of scripts/exhibit-path.tsv, then SetExhibit
# Every step is idempotent (already-deployed packages, registered ROMs, an open arcade or exhibit are skipped), so
# after a testnet reset or a failed run the same command brings the realm back to the submitted state.
# Then: scripts/open-final.sh prints the exhibit id; check the home page at 1280 and 390 px.
# Env: as deploy.sh (GNOKEY, GNOHOME, KEY), GNODEV_RPC for a second gnodev. Logs: evidence/deploy/<net>/<channel>/redeploy-*.log
set -euo pipefail
NET=${1:?net}; CH=${2:?channel}
root="$(cd "$(dirname "$0")/.." && pwd)"
out="$root/evidence/deploy/$NET/$CH"; mkdir -p "$out"
ts=$(date -u +%Y%m%dT%H%M%SZ)
for s in deploy seed open-final; do
  echo "== $s.sh $NET $CH"
  "$root/scripts/$s.sh" "$NET" "$CH" 2>&1 | tee -a "$out/redeploy-$ts.log"
done
echo "redeploy $NET $CH: done (log evidence/deploy/$NET/$CH/redeploy-$ts.log)"
