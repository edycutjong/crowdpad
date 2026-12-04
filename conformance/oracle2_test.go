// Oracle 2: differential traces against a third-party emulator.
//
// oracle2/octotrace.c wraps c-octo's emulator core (John Earnest, MIT,
// third_party/c-octo/octo_emulator.h, unmodified) in a 50-line harness that
// prints the machine state before every instruction. The same trace is taken
// from p/chip8 and the two are compared line by line, then the framebuffers.
//
// Only one value is fed to c-octo from our side: the CXNN random stream, which
// is implementation-defined (p/chip8 documents a seeded xorshift64). The
// comparison runs inside the CHIP-8 contract both emulators implement; where
// they legitimately differ outside it (c-octo is a SUPER-CHIP/XO-CHIP
// emulator with 64 KB of RAM, a 12-deep stack and its font at 0x000), the
// trace stops before that instruction (c-octo is never run past it) and the
// stop is counted by reason, citing the c-octo source line.
package conformance

import (
	"bufio"
	"bytes"
	"fmt"
	"math/rand"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"sync"
	"testing"

	"crowdpad.local/chip8"
)

var (
	harnessOnce sync.Once
	harnessPath string
	harnessErr  error
)

// harness compiles oracle2/octotrace.c once per test binary.
func harness(t *testing.T) string {
	t.Helper()
	harnessOnce.Do(func() {
		dir, err := os.MkdirTemp("", "octotrace")
		if err != nil {
			harnessErr = err
			return
		}
		harnessPath = filepath.Join(dir, "octotrace")
		cc := os.Getenv("CC")
		if cc == "" {
			cc = "cc"
		}
		out, err := exec.Command(cc, "-O2", "-Wall", "-o", harnessPath, "oracle2/octotrace.c").CombinedOutput()
		if err != nil {
			harnessErr = fmt.Errorf("compile octotrace: %v\n%s", err, out)
		}
	})
	if harnessErr != nil {
		t.Fatal(harnessErr)
	}
	return harnessPath
}

// quirkFlags maps a p/chip8 Quirks value onto c-octo's six option flags.
func quirkFlags(q chip8.Quirks) string {
	b := func(v bool) byte {
		if v {
			return '1'
		}
		return '0'
	}
	return string([]byte{b(!q.ShiftVY), b(!q.MemIncI), b(q.JumpVX), b(q.VFReset), b(q.Clipping), b(q.DisplayWait)})
}

type trace struct {
	lines []string // one per executed instruction: state before it
	end   string   // WAIT, HALT <msg>, TRAP <fault>, END
	fb    [chip8.Height]uint64
}

func stateLine(pc, op uint16, v [16]uint8, i uint16, sp, dt, st uint8) string {
	var b strings.Builder
	fmt.Fprintf(&b, "%03X %04X ", pc, op)
	for _, r := range v {
		fmt.Fprintf(&b, "%02X", r)
	}
	fmt.Fprintf(&b, " %03X %d %d %d", i, sp, dt, st)
	return b.String()
}

// ours runs p/chip8 instruction by instruction (Step(1); display-wait idle
// cycles are paid one Step(1) at a time and print nothing) for at most max
// instructions.
func ours(rom []byte, q chip8.Quirks, seed uint64, poke byte, keys uint16, script []uint8, max int) trace {
	m, err := chip8.New(rom, q, seed)
	if err != nil {
		return trace{end: "LOAD " + err.Error()}
	}
	if poke != 0 {
		m.Mem[0x1FF] = poke
	}
	for k := uint8(0); k < 16; k++ {
		if keys&(1<<k) != 0 {
			m.SetKey(k, true)
		}
	}
	var tr trace
	for len(tr.lines) < max {
		if m.State == chip8.Trapped {
			tr.end = "TRAP " + m.Fault.String()
			break
		}
		if m.Wait >= 0 && len(script) > 0 {
			// the next scripted key goes down and up with no time passing
			// (c-octo's runner does the same on key-up)
			m.SetKey(script[0], true)
			m.SetKey(script[0], false)
			script = script[1:]
			continue
		}
		if m.Wait >= 0 {
			tr.end = "WAIT"
			break
		}
		if m.Idle > 0 {
			m.Step(1)
			continue
		}
		pc := m.PC & 0x0FFF
		tr.lines = append(tr.lines, stateLine(pc, m.OpAt(pc), m.V, m.I, m.SP, m.DT, m.ST))
		m.Step(1)
		if m.State == chip8.Halted {
			tr.end = "HALTED (jump to self)"
			break
		}
	}
	if tr.end == "" {
		if m.State == chip8.Trapped {
			tr.end = "TRAP " + m.Fault.String()
		} else if m.Wait >= 0 {
			tr.end = "WAIT"
		} else {
			tr.end = "END"
		}
	}
	tr.fb = m.FB
	return tr
}

// theirs runs the c-octo harness for exactly steps instructions.
func theirs(t *testing.T, romPath string, q chip8.Quirks, seed uint64, poke byte, keys uint16, script []uint8, steps int) trace {
	t.Helper()
	args := []string{romPath, strconv.Itoa(steps), strconv.FormatUint(seed, 16),
		strconv.Itoa(int(q.CyclesPerFrame)), quirkFlags(q)}
	args = append(args, strconv.Itoa(int(poke)), strconv.FormatUint(uint64(keys), 16), scriptHex(script))
	out, err := exec.Command(harness(t), args...).Output()
	if err != nil {
		t.Fatalf("octotrace %v: %v", args, err)
	}
	var tr trace
	sc := bufio.NewScanner(bytes.NewReader(out))
	sc.Buffer(make([]byte, 1<<20), 1<<20)
	row := -1
	for sc.Scan() {
		l := sc.Text()
		switch {
		case row >= 0:
			v, err := strconv.ParseUint(l, 16, 64)
			if err != nil {
				t.Fatalf("octotrace FB row %q: %v", l, err)
			}
			tr.fb[row] = v
			row++
		case l == "FB":
			row = 0
		case l == "WAIT" || l == "END" || strings.HasPrefix(l, "HALT"):
			tr.end = l
		default:
			tr.lines = append(tr.lines, l)
		}
	}
	return tr
}

// line is one parsed trace line.
type line struct {
	pc, op, i  uint16
	v          [16]uint8
	sp, dt, st int
}

func parse(l string) line {
	f := strings.Fields(l)
	var r line
	p := func(s string, base int) uint64 { v, _ := strconv.ParseUint(s, base, 64); return v }
	r.pc, r.op, r.i = uint16(p(f[0], 16)), uint16(p(f[1], 16)), uint16(p(f[3], 16))
	r.sp, r.dt, r.st = int(p(f[4], 10)), int(p(f[5], 10)), int(p(f[6], 10))
	for k := 0; k < 16; k++ {
		r.v[k] = uint8(p(f[2][2*k:2*k+2], 16))
	}
	return r
}

// Each out-of-contract rule names the c-octo source line
// (third_party/c-octo/octo_emulator.h) where c-octo leaves CHIP-8.
const (
	whyPC     = "PC outside 0x200-0xFFD (c-octo: 64 KB RAM, octo_emulator.h:272; its fonts at 0x000-0x0EF, :314-315)"
	whyXO     = "SUPER-CHIP/XO-CHIP opcode (c-octo runs it, octo_emulator.h:443-452 and :387-400; p/chip8 traps)"
	whyDXY0   = "DXY0 (c-octo draws a 16x16 SUPER-CHIP sprite, octo_emulator.h:416; CHIP-8 draws 0 rows)"
	why5N     = "5XYN/9XYN with N != 0 (c-octo ignores N, octo_emulator.h:461,465; p/chip8 traps)"
	whyDepth  = "call depth > 12 (c-octo halts, octo_emulator.h:473; p/chip8 allows 16)"
	whyEmpty  = "return with an empty stack (c-octo reads ret[-1], octo_emulator.h:442; p/chip8 traps)"
	whyKey    = "EX9E/EXA1 with VX > 15 (no such key: c-octo reads it as up, octo_emulator.h:447-448; p/chip8 uses the low 4 bits)"
	whyBNNN   = "BNNN target past 0xFFF (c-octo: 64 KB, octo_emulator.h:467; p/chip8 wraps)"
	whySkip   = "skip over F000 (XO-CHIP double-width skip, octo_emulator.h:368)"
	whyPastI  = "memory access past 0xFFF through I (c-octo: 64 KB, octo_emulator.h:272; p/chip8 wraps)"
	whyLowMem = "memory below 0x0F0 outside the font (c-octo keeps its fonts there, octo_emulator.h:314-315)"
	whyFontI  = "I moved past the digit font after FX29 (fonts sit at different addresses, octo_emulator.h:395 vs p/chip8 0x050)"
)

// outOfContract reports why an instruction leaves the CHIP-8 contract that
// both emulators implement identically, judged on c-octo's view of the state
// before it (I in c-octo's address space; mem = our memory, identical to
// c-octo's from 0x200 up while in contract), or "" if it is inside the contract.
func outOfContract(l line, q chip8.Quirks, fontMode bool, mem *[chip8.MemSize]byte) string {
	op, x, n := l.op, int(l.op>>8&0xF), int(l.op&0xF)
	if l.pc < 0x200 || l.pc > 0xFFD {
		return whyPC
	}
	switch {
	case op&0xFFF0 == 0x00C0 || op&0xFFF0 == 0x00D0 || op >= 0x00FB && op <= 0x00FF || op == 0xF000 ||
		op&0xF00F == 0x5002 || op&0xF00F == 0x5003 || op&0xF0FF == 0xF001 || op&0xF0FF == 0xF002 ||
		op&0xF0FF == 0xF03A || op&0xF0FF == 0xF075 || op&0xF0FF == 0xF085 || op&0xF0FF == 0xF030:
		return whyXO
	case op&0xF000 == 0xD000 && n == 0:
		return whyDXY0
	case op&0xF000 == 0x5000 && n != 0 || op&0xF000 == 0x9000 && n != 0:
		return why5N
	case op&0xF000 == 0x2000 && l.sp >= 12:
		return whyDepth
	case op == 0x00EE && l.sp == 0:
		return whyEmpty
	case op&0xF0FF == 0xE09E && l.v[x] > 15 || op&0xF0FF == 0xE0A1 && l.v[x] > 15:
		return whyKey
	case op&0xF000 == 0xB000:
		r := 0
		if q.JumpVX {
			r = int(op >> 8 & 0xF)
		}
		if int(op&0xFFF)+int(l.v[r]) > 0xFFF {
			return whyBNNN
		}
	}
	if o := op >> 12; o == 3 || o == 4 || o == 5 || o == 9 || o == 0xE {
		if int(l.pc)+3 < chip8.MemSize && mem[l.pc+2] == 0xF0 && mem[l.pc+3] == 0x00 {
			return whySkip
		}
	}
	// Memory reached through I.
	lo, hi, write := -1, -1, false
	switch {
	case op&0xF000 == 0xD000:
		lo, hi = int(l.i), int(l.i)+n-1
	case op&0xF0FF == 0xF033:
		lo, hi, write = int(l.i), int(l.i)+2, true
	case op&0xF0FF == 0xF055:
		lo, hi, write = int(l.i), int(l.i)+x, true
	case op&0xF0FF == 0xF065:
		lo, hi = int(l.i), int(l.i)+x
	}
	if lo >= 0 {
		switch {
		case hi > 0xFFF:
			return whyPastI
		case fontMode && (write || hi >= 0x050):
			return whyFontI
		case !fontMode && lo < 0x0F0:
			return whyLowMem
		}
	}
	return ""
}

type diffResult struct {
	compared int            // instructions compared
	stop     string         // out-of-contract reason, "" if none
	end      string         // how both runs ended
	mismatch string         // first difference, "" if none
	classes  map[string]int // compared instructions per opcode class
}

// differential compares p/chip8 with c-octo on one ROM for at most max
// instructions. The stop point (first out-of-contract instruction) is found
// on our trace first, so c-octo is only ever run inside the contract.
func differential(t *testing.T, romPath string, rom []byte, q chip8.Quirks, seed uint64, poke byte, keys uint16, script []uint8, max int) diffResult {
	t.Helper()
	res := diffResult{classes: map[string]int{}}
	a := ours(rom, q, seed, poke, keys, script, max)

	// Replay our machine alongside to keep `mem` current (self-modifying
	// code, FX33/FX55 writes), and find the stop point.
	m, _ := chip8.New(rom, q, seed)
	if poke != 0 {
		m.Mem[0x1FF] = poke
	}
	for k := uint8(0); k < 16; k++ {
		if keys&(1<<k) != 0 {
			m.SetKey(k, true)
		}
	}
	fontMode := false
	stopAt := len(a.lines)
	rs := script
	for k := range a.lines {
		for m.Wait >= 0 && len(rs) > 0 {
			m.SetKey(rs[0], true)
			m.SetKey(rs[0], false)
			rs = rs[1:]
		}
		la := parse(a.lines[k])
		if fontMode {
			la.i = (la.i - chip8.FontAddr) & 0xFFF // c-octo's view of I
		}
		if why := outOfContract(la, q, fontMode, &m.Mem); why != "" {
			res.stop, stopAt = why, k
			break
		}
		switch {
		case la.op&0xF0FF == 0xF029:
			fontMode = true
		case la.op&0xF000 == 0xA000:
			fontMode = false
		}
		for m.Idle > 0 {
			m.Step(1)
		}
		m.Step(1)
	}
	if stopAt < len(a.lines) {
		a = ours(rom, q, seed, poke, keys, script, stopAt) // our state at the stop
	}
	b := theirs(t, romPath, q, seed, poke, keys, script, stopAt)

	fontMode = false
	n := min(len(a.lines), len(b.lines))
	for k := 0; k < n; k++ {
		la, lb := parse(a.lines[k]), parse(b.lines[k])
		wantI := lb.i
		if fontMode {
			wantI = (lb.i + chip8.FontAddr) & 0xFFF
		}
		if la.pc != lb.pc || la.op != lb.op || la.v != lb.v || la.i != wantI || la.sp != lb.sp || la.dt != lb.dt || la.st != lb.st {
			res.mismatch = fmt.Sprintf("instruction %d:\n  p/chip8 %s\n  c-octo  %s (font offset applied to I: %v)", k, a.lines[k], b.lines[k], fontMode)
			res.compared = k
			return res
		}
		res.classes[chip8.Class(lb.op)]++
		switch {
		case lb.op&0xF0FF == 0xF029:
			fontMode = true
		case lb.op&0xF000 == 0xA000:
			fontMode = false
		}
		res.compared = k + 1
	}
	if len(a.lines) != len(b.lines) {
		res.mismatch = fmt.Sprintf("trace lengths differ: p/chip8 %d (%s), c-octo %d (%s)", len(a.lines), a.end, len(b.lines), b.end)
		return res
	}
	if res.stop == "" {
		switch {
		case strings.HasPrefix(a.end, "TRAP") && strings.HasPrefix(b.end, "HALT"):
			res.end = "both refuse the instruction: p/chip8 traps (" + strings.TrimPrefix(a.end, "TRAP ") + "), c-octo halts"
		case a.end == "WAIT" && b.end == "WAIT":
			res.end = "both wait for a key (FX0A)"
		case strings.HasPrefix(a.end, "HALTED") && b.end == "END":
			res.end = "p/chip8 parks on a jump-to-self; c-octo keeps looping on it"
		case a.end == "END" && b.end == "END":
			res.end = "instruction budget reached"
		default:
			res.mismatch = fmt.Sprintf("end states differ: p/chip8 %s, c-octo %s", a.end, b.end)
			return res
		}
	}
	if a.fb != b.fb {
		res.mismatch = fmt.Sprintf("framebuffers differ after %d instructions:\n%s", res.compared, sideBySide(a.fb, b.fb))
	}
	return res
}

type o2Row struct {
	ID, ROM, Profile string
	Compared         int
	End              string
	Pass             bool
	Detail           string
}

var o2Rows []o2Row

// oracle2ROMs are the named ROMs traced against c-octo.
var oracle2ROMs = []struct {
	id, file string
	poke     byte
	max      int
	script   []uint8 // keys answering successive FX0A waits
}{
	{"T1", "third_party/timendus/1-chip8-logo.ch8", 0, 100_000, nil},
	{"T2", "third_party/timendus/2-ibm-logo.ch8", 0, 100_000, nil},
	{"T3", "third_party/timendus/3-corax+.ch8", 0, 100_000, nil},
	{"T4", "third_party/timendus/4-flags.ch8", 0, 100_000, nil},
	{"T5", "third_party/timendus/5-quirks.ch8", 1, 400_000, nil},
	{"T6", "third_party/timendus/6-keypad.ch8", 0, 100_000, nil},
	{"T7", "third_party/timendus/7-beep.ch8", 0, 100_000, nil},
	{"C1", "third_party/corax89/test_opcode.ch8", 0, 100_000, nil},
	{"R1", "../roms/title.ch8", 0, 100_000, []uint8{1, 2, 3, 0xC, 4, 5, 6, 0xD, 7, 8, 9, 0xE, 0xA, 0, 0xB, 0xF, 0, 5}},
	// Maze Walker: two bumps and a non-move key, then the shortest route
	// (BFS over the ROM's own maze, appended in TestOracle2ROMs) to the finish
	{"R2", "../roms/maze.ch8", 0, 100_000, []uint8{2, 8, 5}},
}

func scriptHex(s []uint8) string {
	b := make([]byte, len(s))
	for i, k := range s {
		b[i] = "0123456789ABCDEF"[k&0xF]
	}
	return string(b)
}

func TestOracle2ROMs(t *testing.T) {
	for _, r := range oracle2ROMs {
		for _, prof := range chip8.Profiles() {
			t.Run(r.id+"/"+prof, func(t *testing.T) {
				q, _ := chip8.Profile(prof)
				rom, err := os.ReadFile(r.file)
				if err != nil {
					t.Fatal(err)
				}
				script := r.script
				if r.id == "R2" {
					script = append(append([]uint8{}, script...), shortest(mazeGrid(t, rom))...)
				}
				res := differential(t, r.file, rom, q, chip8.RomSeed(rom), r.poke, 0, script, r.max)
				row := o2Row{ID: r.id, ROM: r.file, Profile: prof, Compared: res.compared, Pass: res.mismatch == ""}
				row.End = res.end
				if res.stop != "" {
					row.End = "stopped: " + res.stop
				}
				row.Detail = res.mismatch
				o2Rows = append(o2Rows, row)
				if res.mismatch != "" {
					t.Errorf("%s %s: %s", r.id, prof, res.mismatch)
				}
				t.Logf("%s %s: %d instructions identical; %s", r.id, prof, res.compared, row.End)
			})
		}
	}
}

// randomProgram generates a CHIP-8 program biased toward the opcodes and
// operands where emulators disagree: ALU flags, shifts, BCD, load/store,
// sprites at the screen edges, timers, calls and computed jumps.
func randomProgram(r *rand.Rand, words int) []byte {
	b := make([]byte, 0, 2*words+4)
	end := 0x200 + 2*words
	target := func() uint16 { return uint16(0x200 + 2*r.Intn(words)) }
	reg := func() uint16 { return uint16(r.Intn(16)) }
	emit := func(ops ...uint16) {
		for _, op := range ops {
			b = append(b, byte(op>>8), byte(op))
		}
	}
	// I is 0 at boot; point it into program memory first (c-octo keeps its
	// font at 0x000, p/chip8 keeps zeros there).
	emit(0xA000 | uint16(0x200+r.Intn(end-0x200)))
	for len(b) < 2*words {
		x, y := reg(), reg()
		nn := uint16(r.Intn(256))
		addr := uint16(0x200 + r.Intn(end-0x200))
		switch c := r.Intn(100); {
		case c < 6:
			emit(0x1000 | target())
		case c < 11:
			emit(0x2000 | target())
		case c < 12:
			emit(0x00EE)
		case c < 14:
			emit(0x00E0)
		case c < 20:
			emit([]uint16{0x3000, 0x4000}[r.Intn(2)] | x<<8 | nn)
		case c < 23:
			emit([]uint16{0x5000, 0x9000}[r.Intn(2)] | x<<8 | y<<4)
		case c < 31:
			emit(0x6000 | x<<8 | nn)
		case c < 37:
			emit(0x7000 | x<<8 | nn)
		case c < 59:
			emit(0x8000 | x<<8 | y<<4 | []uint16{0, 1, 2, 3, 4, 5, 6, 7, 0xE}[r.Intn(9)])
		case c < 64:
			emit(0xA000 | addr)
		case c < 66:
			emit(0xB000 | target())
		case c < 70:
			emit(0xC000 | x<<8 | nn)
		case c < 80:
			emit(0xD000 | x<<8 | y<<4 | uint16(1+r.Intn(15)))
		case c < 83:
			emit(0xE000 | x<<8 | []uint16{0x9E, 0xA1}[r.Intn(2)])
		case c < 86:
			// a digit: FX29 then a 5-row draw, then I back into program memory
			// (c-octo keeps its font at 0x000, ours at 0x050; see outOfContract)
			emit(0xF029|x<<8, 0xD005|x<<8|y<<4, 0xA000|addr)
		case c < 87:
			emit(0xF00A | x<<8)
		default:
			emit(0xF000 | x<<8 | []uint16{0x07, 0x15, 0x18, 0x1E, 0x33, 0x55, 0x65}[r.Intn(7)])
		}
	}
	return b
}

type fuzzStats struct {
	Programs, Instructions, Mismatches int
	Ends                               map[string]int
	Classes                            map[string]int // compared instructions per opcode class
}

var fuzz = map[string]*fuzzStats{}

func TestOracle2Random(t *testing.T) {
	programs := 1500
	if testing.Short() {
		programs = 100
	}
	dir := t.TempDir()
	for _, prof := range chip8.Profiles() {
		q, _ := chip8.Profile(prof)
		st := &fuzzStats{Ends: map[string]int{}, Classes: map[string]int{}}
		fuzz[prof] = st
		r := rand.New(rand.NewSource(20261207))
		for p := 0; p < programs; p++ {
			rom := randomProgram(r, 16+r.Intn(240))
			path := filepath.Join(dir, "r.ch8")
			if err := os.WriteFile(path, rom, 0o644); err != nil {
				t.Fatal(err)
			}
			seed := r.Uint64() | 1
			keys := uint16(0)
			for k := r.Intn(4); k > 0; k-- {
				keys |= 1 << uint(r.Intn(16))
			}
			res := differential(t, path, rom, q, seed, 0, keys, nil, 5000)
			for c, k := range res.classes {
				st.Classes[c] += k
			}
			st.Programs++
			st.Instructions += res.compared
			key := res.end
			if res.stop != "" {
				key = "stopped: " + res.stop
			}
			if res.mismatch != "" {
				st.Mismatches++
				key = "MISMATCH"
				if st.Mismatches <= 3 {
					t.Errorf("%s program %d (%d words, seed %x): %s\nrom % X", prof, p, len(rom)/2, seed, res.mismatch, rom)
				}
			}
			st.Ends[key]++
		}
		keys := make([]string, 0, len(st.Ends))
		for k := range st.Ends {
			keys = append(keys, k)
		}
		sort.Strings(keys)
		for _, k := range keys {
			t.Logf("%s: %5d programs end: %s", prof, st.Ends[k], k)
		}
		t.Logf("%s: %d random programs, %d instructions compared, %d mismatches", prof, st.Programs, st.Instructions, st.Mismatches)
		missing := []string{}
		for _, c := range chip8.Opcodes() {
			if st.Classes[c] == 0 && c != "0NNN" {
				missing = append(missing, c)
			}
		}
		if len(missing) > 0 {
			t.Errorf("%s: opcode classes never compared: %v", prof, missing)
		}
	}
}
