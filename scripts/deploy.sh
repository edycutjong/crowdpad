#!/usr/bin/env bash
# Deploy p/chip8 and r/crowdpad to a network, by transaction (also on gnodev:
# genesis -extra-root loading failed typecheck on Day 0).
#
#   scripts/deploy.sh <net> <channel>
#     net      gnodev | onyx
#     channel  devN (rehearsal) or final
#
# Deployed paths (gno requires the package name to equal the path element
# before a vN suffix, so a rehearsal gets a devN prefix, not a devN version):
#   final: gno.land/p/nym-crowdpad001/chip8/v0       gno.land/r/nym-crowdpad001/crowdpad/v1
#   devN:  gno.land/p/nym-crowdpad001/devN/chip8/v0  gno.land/r/nym-crowdpad001/devN/crowdpad/v1
# The same bytes go to devN first, then final (freeze safety).
# The realm's import of chip8 is rewritten to the deployed chip8 path in a
# staging copy; the repo files are never edited. Test files never deploy.
# An already-deployed chip8 path is skipped (deployed packages are immutable).
#
# Env: GNOKEY (default gnokey), GNOHOME (default ~/.config/gno/crowdpad, with
# a .password file), KEY (default crowdpad-deployer).
# Receipts: evidence/deploy/<net>/<channel>/.
set -euo pipefail
NET=${1:?net}; CH=${2:?channel}
root="$(cd "$(dirname "$0")/.." && pwd)"
GNOKEY=${GNOKEY:-gnokey}; GNOHOME=${GNOHOME:-$HOME/.config/gno/crowdpad}; KEY=${KEY:-crowdpad-deployer}
case "$NET" in
  gnodev) RPC=127.0.0.1:26657; CHAIN=dev ;;
  onyx)   RPC=https://rpc.onyx.testnets.gno.land:443; CHAIN=onyx-1 ;;
  *) echo "unknown net $NET" >&2; exit 2 ;;
esac
NS=nym-crowdpad001
case "$CH" in
  final) PPATH=gno.land/p/$NS/chip8/v0; RPATH=gno.land/r/$NS/crowdpad/v1 ;;
  dev[0-9]*) PPATH=gno.land/p/$NS/$CH/chip8/v0; RPATH=gno.land/r/$NS/$CH/crowdpad/v1 ;;
  *) echo "channel must be devN or final" >&2; exit 2 ;;
esac
RV=$CH
SRCP=gno.land/p/$NS/chip8/v0   # the import path in the repo
out="$root/evidence/deploy/$NET/$RV"; mkdir -p "$out"
stage=$(mktemp -d); trap 'rm -rf "$stage"' EXIT
mkdir -p "$stage/p" "$stage/r"
for f in "$root"/p/chip8/*.gno; do case "$f" in *_test.gno|*_filetest.gno) ;; *) cp "$f" "$stage/p/";; esac; done
for f in "$root"/r/crowdpad/*.gno; do case "$f" in *_test.gno|*_filetest.gno) ;; *) cp "$f" "$stage/r/";; esac; done
printf 'module = "%s"\ngno = "0.9"\n' "$PPATH" > "$stage/p/gnomod.toml"
printf 'module = "%s"\ngno = "0.9"\n' "$RPATH" > "$stage/r/gnomod.toml"
sed -i.bak "s#\"$SRCP\"#\"$PPATH\"#" "$stage"/r/*.gno && rm -f "$stage"/r/*.bak
grep -q "\"$PPATH\"" "$stage"/r/*.gno || { echo "import rewrite failed" >&2; exit 1; }
{ echo "# commit $(git -C "$root" rev-parse HEAD)$([ -z "$(git -C "$root" status --porcelain -- p/chip8 r/crowdpad)" ] || echo ' +uncommitted changes')"
  echo "# source (repo) hashes:"; (cd "$root" && shasum -a 256 p/chip8/*.gno r/crowdpad/*.gno | grep -v _test.gno)
  echo "# staged hashes (the chip8 import path rewritten to $PPATH):"; (cd "$stage" && shasum -a 256 p/*.gno r/*.gno)
} > "$out/staged-sha256.txt"

tx() { # tx <label> <gnokey maketx args...>
  local label=$1; shift
  echo "# $(date -u +%FT%TZ) gnokey maketx $*" > "$out/$label.txt"
  "$GNOKEY" maketx "$@" -chainid "$CHAIN" -remote "$RPC" -broadcast -insecure-password-stdin \
    -home "$GNOHOME" "$KEY" < "$GNOHOME/.password" 2>&1 | grep -v rthc_ >> "$out/$label.txt" || true
  grep -E 'GAS USED|STORAGE|HEIGHT|TX HASH|EVENTS|Error|error' "$out/$label.txt" | head -8 | sed "s/^/  $label: /" || true
  if grep -q 'Error =--' "$out/$label.txt" || ! grep -q '^OK!' "$out/$label.txt"; then
    echo "FAILED: $label (see $out/$label.txt)" >&2; exit 1
  fi
}
exists() { "$GNOKEY" query vm/qfile -data "$1" -remote "$RPC" 2>&1 | grep -q '\.gno'; }

# 1. Namespace (free on Onyx; a repeat registration fails harmlessly).
if ! "$GNOKEY" query vm/qeval -data "gno.land/r/sys/users.ResolveName(\"$NS\")" -remote "$RPC" 2>&1 | grep -qi 'g187uq7s9g4npp5v8kx0x2dtzzw8c0ay0jjmj0eg'; then
  tx namespace call -pkgpath gno.land/r/sys/namereg/v0 -func Register -args "$NS" -gas-fee 40000ugnot -gas-wanted 40000000
fi
# 2. chip8 (skip if that path is already deployed).
if exists "$PPATH"; then echo "  $PPATH already deployed: skipped"; else
  tx addpkg-chip8 addpkg -pkgpath "$PPATH" -pkgdir "$stage/p" -gas-fee 60000ugnot -gas-wanted 60000000 -max-deposit 10000000ugnot
fi
# 3. realm.
tx addpkg-crowdpad addpkg -pkgpath "$RPATH" -pkgdir "$stage/r" -gas-fee 200000ugnot -gas-wanted 200000000 -max-deposit 20000000ugnot
# 4. Wait for live (Onyx parks new packages until the gpao oracle enables them).
t0=$(date +%s); live=no
for i in $(seq 1 ${LIVE_POLLS:-120}); do
  meta=$("$GNOKEY" query vm/qpkgmeta_json -data "$RPATH" -remote "$RPC" 2>&1 | tr -d ' ' | grep -o '"status":"[a-z]*"' || true)
  if echo "$meta" | grep -q '"live"' && exists "$RPATH"; then live=yes; break; fi
  sleep 5
done
echo -e "net\t$NET\nchip8\t$PPATH\nrealm\t$RPATH\nlive_wait_s\t$(( $(date +%s) - t0 ))\nmeta\t${meta:-n/a}" | tee "$out/summary.tsv"
[ "$live" = yes ] || { echo "NOT LIVE after $(( $(date +%s) - t0 )) s: $RPATH (${meta:-no status})" >&2; exit 1; }
"$GNOKEY" query vm/qeval -data "$RPATH.DefaultCycles()" -remote "$RPC" 2>&1 | grep -v rthc_ | tee "$out/qeval-defaultcycles.txt"
