#!/usr/bin/env bash
# Assemble roms/*.8o into roms/*.ch8 with Octo's node CLI (John Earnest, MIT),
# pinned to the commit below and cached outside the repo.
#   scripts/roms.sh          assemble (writes roms/*.ch8)
#   scripts/roms.sh --check  assemble to a temp dir and fail if a committed .ch8 differs
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
octo_commit=76f816c8e36891478e1caf5209d85a95d16a38dc
cache="${XDG_CACHE_HOME:-$HOME/.cache}/crowdpad/octo"
if [ ! -d "$cache/.git" ]; then
  git clone -q https://github.com/JohnEarnest/Octo.git "$cache"
fi
git -C "$cache" fetch -q origin "$octo_commit" 2>/dev/null || true
git -C "$cache" checkout -q "$octo_commit"
out="$root/roms"
[ "${1:-}" = "--check" ] && out="$(mktemp -d)"
status=0
for src in "$root"/roms/*.8o; do
  name="$(basename "$src" .8o)"
  node "$cache/octo" "$src" "$out/$name.ch8"
  printf '%-8s %5d bytes  sha256 %s\n' "$name" "$(wc -c < "$out/$name.ch8")" "$(shasum -a 256 "$out/$name.ch8" | cut -d' ' -f1)"
  if [ "${1:-}" = "--check" ] && ! cmp -s "$out/$name.ch8" "$root/roms/$name.ch8"; then
    echo "STALE: roms/$name.ch8 does not match roms/$name.8o (run scripts/roms.sh)"; status=1
  fi
done
exit $status
