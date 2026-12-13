#!/usr/bin/env bash
# Mutation check: apply one deliberate bug at a time to the Go mirror of
# p/chip8 and confirm the tests fail. Source files are never touched.
#   scripts/mutate.sh              -> p/chip8's own tests (go test in the mirror)
#   scripts/mutate.sh conformance  -> the third-party oracles only
#                                     (conformance/, go test -short: oracle 1,
#                                     oracle 2 named ROMs + 100 random programs)
#   scripts/mutate.sh realm        -> r/crowdpad's guards against its own filetests
#                                     (gno test on a copy of p/ and r/ in a temp workspace)
set -uo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
target="${1:-unit}"
caught=0; total=0

if [ "$target" = realm ]; then
  # Each mutant removes or loosens one guard of the realm; at least one z_*_filetest must fail.
  realm_mutants=(  # file @ from @ to @ label ("@" because the guards contain "|")
    'crowdpad.gno@	if b.Owner != who {@	if false {@mustOwn: only the owner presses, runs, resets or forks into a machine'
    "crowdpad.gno@	if len(id) == 0 || len(id) > 12 || id[0] == '0' {@	if len(id) == 0 || len(id) > 12 {@canonID: 07 and 7 are not one machine"
    'shared.gno@	if who != admin {@	if false {@mustAdmin: admin-only entrypoints'
    'shared.gno@left > 0 {@left > 1 {@shared arcade cooldown, off by one'
    'shared.gno@m.V[0] != 1@m.V[0] != 0@the finish convention reads v0 = 1'
    'shared.gno@	if b.Owner != admin {@	if false {@the exhibit must be a machine the admin owns'
    'shared.gno@	if r.Hidden || !r.Reviewed {@	if false {@the shared arcade runs reviewed ROMs only'
    'registry.gno@	if caller(cur) != admin {@	if false {@Hide: only the admin reviews or hides'
    'registry.gno@		Reviewed: who == admin,@		Reviewed: true,@uploads by anyone else start unreviewed'
    'registry.gno@	if n >= MaxUploadsPerAddress {@	if n > MaxUploadsPerAddress {@upload cap, off by one'
    'registry.gno@	if prev := RomByHash(h); prev != "" {@	if prev := RomByHash(h); false && prev != "" {@the same bytes register once'
    'machines.gno@	if !r.Reviewed && who != r.Uploader && who != admin {@	if false {@unreviewed ROMs run only for their uploader and the admin'
    'params.gno@MaxMachinesPerAddress = 4 @MaxMachinesPerAddress = 5 @the machine cap is 4 per address'
    'machines.gno@		panic("crowdpad: ROM " + r.ID + " is hidden by the admin; its machines cannot be forked")@		_ = 0@a hidden ROM cannot have its machines forked'
  )
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  fresh() { rm -rf "$tmp/ws"; mkdir -p "$tmp/ws/r" "$tmp/ws/p"
            cp "$root/gnowork.toml" "$tmp/ws/"; cp -R "$root/p/chip8" "$tmp/ws/p/"; cp -R "$root/r/crowdpad" "$tmp/ws/r/"; }
  # Control: the unmutated copy must pass, or every mutant below would count as caught for nothing.
  fresh
  if ! (cd "$tmp/ws" && gno test ./r/crowdpad >"$tmp/out" 2>&1); then
    echo "BASELINE FAILS: the unmutated copy does not pass gno test ./r/crowdpad"; tail -20 "$tmp/out"; exit 2
  fi
  echo "baseline: the unmutated copy passes"
  for spec in "${realm_mutants[@]}"; do
    IFS='@' read -r file from to label <<<"$spec"
    fresh
    from_lit="$from"; to_lit="$to"
    total=$((total+1))
    f="$tmp/ws/r/crowdpad/$file"
    if [ "$(grep -cF -- "$from_lit" "$f")" != 1 ]; then echo "MISSING  $label (pattern not found once)"; continue; fi
    FROM="$from_lit" TO="$to_lit" perl -0pi -e 's/\Q$ENV{FROM}\E/$ENV{TO}/' "$f"
    if (cd "$tmp/ws" && gno test ./r/crowdpad >"$tmp/out" 2>&1); then
      echo "SURVIVED $label"
    elif failed="$(grep -oE -- '--- FAIL: \./r/crowdpad/z_[a-z]+_filetest' "$tmp/out" | sed 's|.*/||; s|_filetest||' | sort -u | tr '\n' ' ')" && [ -n "$failed" ]; then
      # Caught only when a named filetest fails; a mutant that stops the package from building proves nothing.
      echo "CAUGHT   $label  (by ${failed% })"; caught=$((caught+1))
    else
      echo "NO TEST  $label (gno test failed without a failing filetest: a build error?)"; grep -m3 -iE 'error|undefined|declared' "$tmp/out"
    fi
  done
  echo "realm mutants caught: $caught/$total"
  [ "$caught" -eq "$total" ]
  exit
fi
mutants=(
  "chip8.go|m.V[0xF] = boolByte(vx >= vy)|m.V[0xF] = boolByte(vx > vy)|8XY5 borrow off by one"
  "chip8.go|m.V[0xF] = uint8(sum >> 8)|m.V[0xF] = uint8(sum >> 9)|8XY4 carry lost"
  "chip8.go|		m.V[x] = src >> 1|		m.V[x] = src >> 2|8XY6 shift amount"
  "chip8.go|		m.V[x] = vy - vx|		m.V[x] = vx - vy|8XY7 operands swapped"
  "chip8.go|			m.I += uint16(x) + 1|			m.I += uint16(x)|FX55/FX65 I increment"
  "chip8.go|		back = 64|		back = 64 - x|DXYN horizontal clipping"
  "chip8.go|			rows = Height - y|			rows = Height - y + 1|DXYN vertical clipping"
  "chip8.go|(y + r) \& (Height - 1)|(y + r) \& (Height - 2)|DXYN vertical wrap"
  "chip8.go|	if hit != 0 {|	if hit == 0 {|DXYN collision flag"
  "chip8.go|	m.V[x] = uint8(s>>56) \& nn|	m.V[x] = uint8(s) \& nn|CXNN byte choice"
  "chip8.go|	s ^= s >> 7|	s ^= s >> 9|CXNN xorshift constant"
  "chip8.go|	if target == pc {|	if target == pc+2 {|halt detection"
  "chip8.go|	if m.SP >= StackDepth {|	if m.SP > StackDepth-2 {|stack depth"
  "chip8.go|	m.Keys \&^= 1 << k|	m.Keys \&^= 0|key release"
  "chip8.go|				m.Idle = uint32(cpf - r)|				m.Idle = uint32(cpf - r - 1)|display wait length"
  "chip8.go|		if m.Cycle%cpf == 0 {|		if m.Cycle%cpf == 1 {|timer tick phase"
  "chip8.go|	hold := 6 \* int64(m.Q.CyclesPerFrame)|	hold := 5 * int64(m.Q.CyclesPerFrame)|press hold window"
  "chip8.go|		m.V[0xF] = src \& 1|		m.V[0xF] = src >> 7|8XY6 flag bit"
  "chip8.go|		m.Mem[(m.I+1)\&0x0FFF] = v / 10 % 10|		m.Mem[(m.I+1)\&0x0FFF] = v / 10|FX33 tens digit"
  "chip8.go|		m.I = FontAddr + uint16(m.V[x]\&0x0F)\*5|		m.I = FontAddr + uint16(m.V[x]\&0x0F)*4|FX29 font stride"
  "chip8.go|			if k == m.LastKey {|			if k != m.LastKey {|KeyRead on latch"
  "chip8.go|	m.dropKeys()|	_ = 0|Press drops stale keys"
  "chip8.go|	c.dropKeys()|	_ = 0|Fork drops stale keys"
  "chip8.go|	m.Keys = 0|	_ = 0|dropKeys releases keys"
  "chip8.go|	if m.Wait >= 0 {|	if m.Wait > 15 {|dropKeys forgets the latch"
  "chip8.go|	return m.FB[((y%Height)+Height)%Height]|	return m.FB[y%Height]|Pixel negative wrap"
  "snapshot.go|	case n.Wait == NoKey \&\& n.WaitKey != NoKey:|	case false:|Restore latch check"
  "snapshot.go|	case uint64(n.Idle) >= uint64(n.Q.CyclesPerFrame):|	case false:|Restore idle check"
  "snapshot.go|(n.Fault != FaultNone) != (n.State == Trapped)|false|Restore fault/state check"
  "snapshot.go|	case n.PC > 0x0FFF, n.FaultPC > 0x0FFF:|	case n.PC > 0x0FFF:|Restore FaultPC check"
  "snapshot.go|	case n.Seed == 0:|	case false:|Restore seed check"
  "quirks.go|			VFReset:        true,|			VFReset:        false,|vip VFReset value"
  "snapshot.go|	b = put64(b, m.Seed)|	b = put64(b, m.Cycle)|snapshot field"
  "svg.go|	writePath(\&b, drawn, ColorDrawn)|	writePath(\&b, drawn, ColorPersisted)|SVG drawn colour"
  "chip8.go|					m.advance(uint64(fuel - used))|					m.advance(0)|FX0A wait keeps the clock running"
)
if [ "$target" = conformance ]; then
  run() { (cd "$root/conformance" && go test -short -count=1 ./... >/dev/null 2>&1); }
else
  run() { (cd "$out" && go test -count=1 ./... >/dev/null 2>&1); }
fi
# Control: the unmutated mirror must pass, or every mutant below would count as caught for nothing.
out="$("$root/scripts/gomirror.sh")"
if ! run; then echo "BASELINE FAILS: the unmutated mirror does not pass ($target)"; exit 2; fi
echo "baseline: the unmutated mirror passes ($target)"
for spec in "${mutants[@]}"; do
  IFS='|' read -r file from to label <<<"$spec"
  out="$("$root/scripts/gomirror.sh")"
  from_lit="$(printf '%s' "$from" | sed 's/\\//g')"
  to_lit="$(printf '%s' "$to" | sed 's/\\//g')"
  total=$((total+1))
  if ! grep -qF -- "$from_lit" "$out/$file"; then echo "MISSING  $label (pattern not found)"; continue; fi
  FROM="$from_lit" TO="$to_lit" perl -0pi -e 's/\Q$ENV{FROM}\E/$ENV{TO}/' "$out/$file"
  if run; then
    echo "SURVIVED $label"
  else
    echo "CAUGHT   $label"; caught=$((caught+1))
  fi
done
"$root/scripts/gomirror.sh" >/dev/null
echo "mutants caught: $caught/$total"
[ "$caught" -eq "$total" ]
