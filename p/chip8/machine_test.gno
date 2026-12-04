package chip8

import (
	"crypto/sha256"
	"encoding/hex"
	"strings"
	"testing"
)

func TestProfiles(t *testing.T) {
	vip := mustProfile("vip")
	want := Quirks{VFReset: true, MemIncI: true, DisplayWait: true, Clipping: true, ShiftVY: true, JumpVX: false, CyclesPerFrame: 10}
	if vip != want {
		t.Errorf("vip = %v, want %v", vip, want)
	}
	octo := mustProfile("octo")
	want = Quirks{VFReset: false, MemIncI: true, DisplayWait: false, Clipping: false, ShiftVY: true, JumpVX: false, CyclesPerFrame: 10}
	if octo != want {
		t.Errorf("octo = %v, want %v", octo, want)
	}
	for _, bad := range []string{"", "VIP", "schip", "xochip", "chip8"} {
		if _, err := Profile(bad); err == nil {
			t.Errorf("Profile(%q) accepted", bad)
		}
	}
	if p := Profiles(); len(p) != 2 || p[0] != DefaultProfile || p[1] != "octo" {
		t.Errorf("Profiles() = %v", p)
	}
}

func TestLoad(t *testing.T) {
	q := mustProfile("vip")
	if _, err := New(nil, q, 1); err == nil {
		t.Error("empty ROM accepted")
	}
	if _, err := New(make([]byte, MaxRomSize+1), q, 1); err == nil {
		t.Error("3585-byte ROM accepted")
	}
	big := make([]byte, MaxRomSize)
	big[MaxRomSize-1] = 0xEE
	m, err := New(big, q, 1)
	if err != nil {
		t.Fatalf("3584-byte ROM rejected: %s", err.Error())
	}
	if m.Mem[0xFFF] != 0xEE || m.Mem[FontAddr] != 0xF0 || m.Mem[FontAddr+79] != 0x80 || m.PC != RomAddr {
		t.Error("ROM, font or PC not where expected")
	}
	if m.Wait != NoKey || m.WaitKey != NoKey || m.LastKey != NoKey || m.State != Running {
		t.Error("fresh machine not idle")
	}
	bad := q
	bad.CyclesPerFrame = 0
	if _, err := New([]byte{0x12, 0x00}, bad, 1); err == nil {
		t.Error("CyclesPerFrame 0 accepted")
	}
	// Load resets everything in place.
	m = boot(prog(0x6105, 0xD015), q)
	m.Step(5)
	m.Keys = 0xFFFF
	m.LastKey = 4
	if err := m.Load(prog(0x6107), mustProfile("octo"), 9); err != nil {
		t.Fatal(err.Error())
	}
	if m.V[1] != 0 || m.FB != [Height]uint64{} || m.Cycle != 0 || m.Keys != 0 || m.LastKey != NoKey || m.Seed != 9 || m.Q.DisplayWait {
		t.Error("Load did not reset the machine")
	}
	// A zero Machine that never went through Load traps instead of dividing by zero.
	var z Machine
	if used, st := z.Step(10); used != 0 || st != Trapped || z.Fault != FaultNotLoaded {
		t.Errorf("zero machine: used %d status %s fault %s", used, st.String(), z.Fault.String())
	}
}

func TestRomSeed(t *testing.T) {
	// Expected values computed outside this package (Python hashlib).
	if s := RomSeed([]byte("crowdpad")); s != 0x9c5108ad227c3c63 {
		t.Errorf("RomSeed(crowdpad) = %x", s)
	}
	if s := RomSeed([]byte{0x12, 0x00}); s != 0x08da7c45cb204377 {
		t.Errorf("RomSeed(1200) = %x", s)
	}
	m := boot(prog(0xC1FF), mustProfile("vip"))
	if m.Seed != 1 {
		t.Errorf("seed not taken from New: %x", m.Seed)
	}
	// seed 0 means "derive it from the ROM", so every New of a ROM matches.
	z, _ := New(prog(0x1200), mustProfile("vip"), 0)
	if z.Seed != 0x08da7c45cb204377 {
		t.Errorf("seed 0 did not derive RomSeed: %x", z.Seed)
	}
}

func TestCXNNDeterministic(t *testing.T) {
	code := prog(0xC1FF, 0xC2FF, 0xC3FF, 0x1206)
	seed := RomSeed(code)
	a, _ := New(code, mustProfile("vip"), seed)
	b, _ := New(code, mustProfile("vip"), seed)
	a.Step(10)
	b.Step(10)
	if a.V != b.V || a.Seed != b.Seed {
		t.Error("same ROM and seed drew different numbers")
	}
	c, _ := New(code, mustProfile("vip"), seed+1)
	c.Step(10)
	if c.V == a.V {
		t.Error("a different seed drew the same three numbers")
	}
}

func TestTimers(t *testing.T) {
	code := prog(0x6000, 0x1200) // a two-instruction loop, never halts
	m := boot(code, mustProfile("vip"))
	m.DT, m.ST = 60, 100
	used, st := m.Step(600)
	if used != 600 || st != OutOfFuel {
		t.Fatalf("used %d status %s", used, st.String())
	}
	if m.DT != 0 || m.ST != 40 || m.Cycle != 600 {
		t.Errorf("600 cycles = 60 frames: DT %d (want 0) ST %d (want 40) Cycle %d", m.DT, m.ST, m.Cycle)
	}
	// Splitting the same 600 cycles into odd batches ticks the same.
	n := boot(code, mustProfile("vip"))
	n.DT, n.ST = 60, 100
	for _, f := range []int64{7, 3, 13, 77, 500} {
		n.Step(f)
	}
	if n.DT != m.DT || n.ST != m.ST || n.Cycle != m.Cycle {
		t.Errorf("batched run differs: DT %d ST %d Cycle %d", n.DT, n.ST, n.Cycle)
	}
}

func TestDisplayWait(t *testing.T) {
	vip := mustProfile("vip")
	m := boot(prog(0xD011, 0x1202), vip)
	m.DT = 5
	if used, st := m.Step(1); used != 1 || st != OutOfFuel || m.Idle != 9 || m.Cycle != 1 {
		t.Fatalf("Step(1): used %d %s Idle %d Cycle %d", used, st.String(), m.Idle, m.Cycle)
	}
	if used, st := m.Step(5); used != 5 || st != OutOfFuel || m.Idle != 4 || m.Cycle != 6 {
		t.Fatalf("Step(5): used %d %s Idle %d Cycle %d", used, st.String(), m.Idle, m.Cycle)
	}
	// The 4 owed idle cycles are paid first, then 0x202 jumps to itself.
	if used, st := m.Step(100); used != 5 || st != Halted || m.Idle != 0 || m.Cycle != 11 {
		t.Fatalf("Step(100): used %d %s Idle %d Cycle %d", used, st.String(), m.Idle, m.Cycle)
	}
	if m.DT != 4 {
		t.Errorf("one frame boundary crossed while idling: DT %d, want 4", m.DT)
	}
	// Flag off: no idle.
	off := vip
	off.DisplayWait = false
	o := boot(prog(0xD011, 0x1202), off)
	if used, _ := o.Step(1); used != 1 || o.Idle != 0 {
		t.Errorf("DisplayWait off: used %d Idle %d", used, o.Idle)
	}
	// A draw that ends exactly on a frame boundary owes nothing.
	e := boot(prog(0xD011, 0x6000), vip)
	e.Cycle = 9
	if used, _ := e.Step(1); used != 1 || e.Idle != 0 {
		t.Errorf("draw on a boundary: used %d Idle %d", used, e.Idle)
	}
	// At most one sprite per frame: a draw loop gets one draw per 10 cycles with
	// the wait, one per 3 cycles without.
	loop := prog(0xD011, 0x7101, 0x1200)
	w := boot(loop, vip)
	if used, _ := w.Step(100); used != 100 || w.V[1] != 9 {
		t.Errorf("display wait on: used %d, loop count %d (want 100, 9)", used, w.V[1])
	}
	f := boot(loop, off)
	if used, _ := f.Step(100); used != 100 || f.V[1] != 33 {
		t.Errorf("display wait off: used %d, loop count %d (want 100, 33)", used, f.V[1])
	}
}

func TestFuelNeverOvershot(t *testing.T) {
	loop := prog(0xD011, 0x7101, 0x1200)
	for _, fuel := range []int64{0, 1, 2, 9, 10, 11, 37, 600} {
		m := boot(loop, mustProfile("vip"))
		for i := 0; i < 5; i++ {
			before := m.Cycle
			used, _ := m.Step(fuel)
			if used > fuel || used < 0 {
				t.Errorf("Step(%d) used %d", fuel, used)
			}
			if int64(m.Cycle-before) != used {
				t.Errorf("Step(%d): clock moved %d, fuel used %d", fuel, m.Cycle-before, used)
			}
		}
	}
}

func TestPressFX0A(t *testing.T) {
	vip := mustProfile("vip")
	// FX0A reached while the key is down: latched in phase 1, the rest of the
	// 60-cycle hold passes with the key down, release completes FX0A, then
	// the jump-to-self: 1 + 59 + 1 cycles.
	m := boot(prog(0xF10A, 0x1202), vip)
	used, st := m.Press(5, 100)
	if used != 61 || m.Cycle != 61 || st != Halted || m.V[1] != 5 || !m.KeyRead || m.LastKey != 5 || m.Keys != 0 || m.Wait != NoKey {
		t.Errorf("press then halt: used %d %s V1 %d KeyRead %v Keys %x Wait %d", used, st.String(), m.V[1], m.KeyRead, m.Keys, m.Wait)
	}
	// Release completes FX0A even with no fuel left.
	m = boot(prog(0xF10A, 0x1202), vip)
	used, st = m.Press(5, 1)
	if used != 1 || st != OutOfFuel || m.V[1] != 5 || m.Wait != NoKey || m.PC != 0x202 {
		t.Errorf("press with 1 cycle: used %d %s V1 %d Wait %d PC %x", used, st.String(), m.V[1], m.Wait, m.PC)
	}
	// Zero cycles: nothing runs, nothing is carried.
	m = boot(prog(0xF10A), vip)
	used, st = m.Press(5, 0)
	if used != 0 || st != OutOfFuel || m.PC != 0x200 || m.Keys != 0 {
		t.Errorf("press with 0 cycles: used %d %s PC %x Keys %x", used, st.String(), m.PC, m.Keys)
	}
	// The ROM is busy for the whole hold window and reaches FX0A after the
	// release: the press is not read, and the wait idles out the batch (the
	// clock keeps running); the next press delivers its key.
	ops := make([]uint16, 0, 72)
	for i := 0; i < 70; i++ {
		ops = append(ops, 0x6000)
	}
	ops = append(ops, 0xF10A, 0x128E) // FX0A at 0x28C, then jump to self
	m = boot(prog(ops...), vip)
	used, st = m.Press(5, 100)
	if used != 100 || m.Cycle != 100 || st != WaitingKey || m.KeyRead || m.LastKey != 5 || m.Keys != 0 || m.WaitKey != NoKey {
		t.Errorf("busy ROM: used %d %s KeyRead %v Keys %x WaitKey %d", used, st.String(), m.KeyRead, m.Keys, m.WaitKey)
	}
	used, st = m.Press(7, 100)
	if used != 61 || st != Halted || m.V[1] != 7 || !m.KeyRead || m.LastKey != 7 {
		t.Errorf("next press: used %d %s V1 %d KeyRead %v", used, st.String(), m.V[1], m.KeyRead)
	}
	// A halted machine ignores presses but records the key echo.
	used, st = m.Press(3, 100)
	if used != 0 || st != Halted || m.LastKey != 3 || m.KeyRead {
		t.Errorf("press on halted: used %d %s LastKey %d", used, st.String(), m.LastKey)
	}
}

func TestSetKeyLatch(t *testing.T) {
	m := boot(prog(0xF30A, 0x1202), mustProfile("vip"))
	if _, st := m.Step(10); st != WaitingKey {
		t.Fatalf("status %s", st.String())
	}
	m.SetKey(0x1C, true) // high bits ignored: key C
	if m.WaitKey != 0xC || m.Wait != 3 {
		t.Fatalf("latch: WaitKey %d Wait %d", m.WaitKey, m.Wait)
	}
	m.SetKey(2, true) // a second key does not replace the latch
	m.SetKey(2, false)
	if m.Wait != 3 || m.WaitKey != 0xC {
		t.Fatalf("releasing another key completed the wait")
	}
	m.SetKey(0xC, false)
	if m.Wait != NoKey || m.V[3] != 0xC {
		t.Fatalf("release did not complete: Wait %d V3 %d", m.Wait, m.V[3])
	}
	if used, st := m.Step(10); used != 1 || st != Halted {
		t.Errorf("after the wait: used %d %s", used, st.String())
	}
}

func TestHoldWindow(t *testing.T) {
	// 0x200 V1 = 5; 0x202 skip if key V1 up; 0x204 V2++; 0x206 jump 0x202.
	code := prog(0x6105, 0xE1A1, 0x7201, 0x1202)
	m := boot(code, mustProfile("vip"))
	m.Press(5, 600)
	if m.V[2] != 20 || !m.KeyRead {
		t.Errorf("key held 6 frames = 60 cycles: V2 = %d (want 20), KeyRead %v", m.V[2], m.KeyRead)
	}
	s := boot(code, mustProfile("vip"))
	s.Press(5, 30)
	if s.V[2] != 10 {
		t.Errorf("a 30-cycle press holds 30 cycles: V2 = %d (want 10)", s.V[2])
	}
	// A key the ROM never asks about is not read.
	n := boot(code, mustProfile("vip"))
	if used, st := n.Press(4, 100); used != 100 || st != OutOfFuel || n.KeyRead || n.V[2] != 0 {
		t.Errorf("unread key: used %d %s KeyRead %v V2 %d", used, st.String(), n.KeyRead, n.V[2])
	}
	// Run clears the key echo.
	m.Run(10)
	if m.LastKey != NoKey || m.KeyRead || m.Keys != 0 {
		t.Errorf("Run kept the key echo: LastKey %d KeyRead %v", m.LastKey, m.KeyRead)
	}
}

func TestFork(t *testing.T) {
	code := prog(0xC10F, 0xF129, 0xD015, 0xE19E, 0x1200)
	m, _ := New(code, mustProfile("vip"), 0)
	m.V[1] = 0
	m.Press(5, 37)
	m.Keys = 1 << 5 // simulate a key still down
	f := m.Fork()
	if f.LastKey != NoKey || f.KeyRead || f.Keys != 0 {
		t.Errorf("fork inherited the key echo: LastKey %d KeyRead %v Keys %x", f.LastKey, f.KeyRead, f.Keys)
	}
	if f.FrameHash() != m.FrameHash() || f.Seed != m.Seed || f.Cycle != m.Cycle || f.Mem != m.Mem {
		t.Error("fork does not match its source")
	}
	m.Keys = 0
	m.Run(300)
	f.Run(300)
	if string(f.Snapshot()) != string(m.Snapshot()) {
		t.Error("fork and source diverged on the same input")
	}
}

// TestStaleLatchCleared: a machine left waiting in FX0A with a latched key
// still down (only possible through direct SetKey calls) must not carry that
// key into Press, Run or Fork.
func TestStaleLatchCleared(t *testing.T) {
	stale := func() *Machine {
		m := boot(prog(0xF10A, 0x1202), mustProfile("vip"))
		m.Step(1)
		m.SetKey(2, true) // latched, never released (below the keys pressed next)
		if m.WaitKey != 2 || m.Wait != 1 {
			t.Fatalf("setup: WaitKey %d Wait %d", m.WaitKey, m.Wait)
		}
		return m
	}
	p := stale()
	p.Press(4, 100)
	if p.V[1] != 4 || p.Keys != 0 {
		t.Errorf("Press delivered V1 = %d (want 4, the pressed key), Keys %x", p.V[1], p.Keys)
	}
	r := stale()
	if _, st := r.Run(100); st != WaitingKey || r.WaitKey != NoKey || r.Keys != 0 {
		t.Errorf("Run kept the stale latch: %s WaitKey %d Keys %x", st.String(), r.WaitKey, r.Keys)
	}
	f := stale().Fork()
	if f.WaitKey != NoKey || f.Keys != 0 || f.Wait != 1 {
		t.Errorf("Fork kept the stale latch: WaitKey %d Keys %x Wait %d", f.WaitKey, f.Keys, f.Wait)
	}
}

func TestStickyStops(t *testing.T) {
	h := boot(prog(0x1200), mustProfile("vip"))
	h.Step(5)
	if used, st := h.Step(5); used != 0 || st != Halted {
		t.Errorf("halted machine ran again: used %d %s", used, st.String())
	}
	if used, st := h.Run(5); used != 0 || st != Halted {
		t.Errorf("Run on halted: used %d %s", used, st.String())
	}
	tr := boot(prog(0x8128), mustProfile("vip"))
	tr.Step(5)
	cyc := tr.Cycle
	if used, st := tr.Step(5); used != 0 || st != Trapped || tr.Cycle != cyc {
		t.Errorf("trapped machine ran again: used %d %s", used, st.String())
	}
}

func TestUnknownOpcodesTrap(t *testing.T) {
	// SCHIP / XO-CHIP / undefined words: all refused, none half-executed.
	unknown := []uint16{0x5121, 0x512F, 0x8128, 0x812C, 0x812F, 0x9121, 0xE19F, 0xE1A2, 0xE1FF, 0xF100, 0xF101, 0xF102, 0xF130, 0xF13A, 0xF175, 0xF185, 0xF1FF}
	for _, op := range unknown {
		if c := Class(op); c != "" {
			t.Errorf("Class(%s) = %s, want none", Hex4(op), c)
		}
		m := boot(prog(op), mustProfile("vip"))
		m.V[1], m.V[2] = 3, 4
		used, st := m.Step(5)
		if used != 1 || st != Trapped || m.Fault != FaultUnknownOpcode || m.FaultPC != 0x200 || m.V[1] != 3 || m.V[0xF] != 0 {
			t.Errorf("%s: used %d %s fault %s", Hex4(op), used, st.String(), m.Fault.String())
		}
	}
	for _, op := range []uint16{0x00FD, 0x00FE, 0x00C1, 0x0FFF} {
		m := boot(prog(op), mustProfile("vip"))
		if _, st := m.Step(1); st != Trapped || m.Fault != FaultMachineCode {
			t.Errorf("%s: %s fault %s, want machine-code trap", Hex4(op), st.String(), m.Fault.String())
		}
	}
}

func TestFrameHash(t *testing.T) {
	m := boot(prog(0x1200), mustProfile("vip"))
	// Expected values computed outside this package (Python hashlib).
	if h := m.FrameHash(); h != "5341e6b2646979a70e57653007a1f310169421ec9bdd9f1a5648f75ade005af1" {
		t.Errorf("empty frame hash %s", h)
	}
	m.FB[0] = 1 << 63
	if h := m.FrameHash(); h != "84cd11fd4d28f21c91b609d25791cf1d47658bcde950faefdcf9b00d2ce89e43" {
		t.Errorf("pixel (0,0) frame hash %s", h)
	}
	if !m.Pixel(0, 0) || m.Pixel(1, 0) || !m.Pixel(64, 32) || !m.Pixel(-64, -32) {
		t.Error("Pixel lookup or wrap wrong")
	}
	m.FB[31] = 1 // (63, 31)
	if !m.Pixel(-1, -1) || m.Pixel(-2, -1) {
		t.Error("Pixel(-1, -1) must wrap to (63, 31)")
	}
}

func TestSVG(t *testing.T) {
	var zero [Height]uint64
	head := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 64 32' width='640' height='320' shape-rendering='crispEdges'><rect width='64' height='32' fill='#14110D'/>"
	if s := SVG(zero, zero); s != head+"</svg>" {
		t.Errorf("empty SVG = %s", s)
	}
	var one [Height]uint64
	one[0] = 1 << 63
	if s := SVG(one, zero); s != head+"<path fill='#FFF1C9' d='M0 0h1v1h-1z'/></svg>" {
		t.Errorf("drawn pixel SVG = %s", s)
	}
	if s := SVG(zero, one); s != head+"<path fill='none' stroke='#8C5A14' stroke-width='.24' d='M0.12 0.12h.76v.76h-.76z'/></svg>" {
		t.Errorf("erased pixel SVG = %s", s)
	}
	if s := SVG(one, one); s != head+"<path fill='#FFB000' d='M0 0h1v1h-1z'/></svg>" {
		t.Errorf("persisted pixel SVG = %s", s)
	}
	var rows [Height]uint64
	rows[5] = 0xFF00000000000001
	rows[31] = ^uint64(0)
	if d := PathData(rows); d != "M0 5h8v1h-8zM63 5h1v1h-1zM0 31h64v1h-64z" {
		t.Errorf("PathData = %s", d)
	}
	if d := OutlineData(rows); d != "M0.12 5.12h7.76v.76h-7.76zM63.12 5.12h.76v.76h-.76zM0.12 31.12h63.76v.76h-63.76z" {
		t.Errorf("OutlineData = %s", d)
	}
	// Order: erased under persisted under drawn.
	var prev [Height]uint64
	prev[0] = 0xC000000000000000 // (0,0) (1,0)
	cur := one                   // (0,0)
	cur[1] = 1 << 63             // (0,1)
	s := SVG(cur, prev)
	ie, ip, id := strings.Index(s, "#8C5A14"), strings.Index(s, "#FFB000"), strings.Index(s, "#FFF1C9")
	if ie < 0 || ip < 0 || id < 0 || !(ie < ip && ip < id) {
		t.Errorf("path order wrong: %s", s)
	}
}

func TestDisasm(t *testing.T) {
	cases := []struct {
		op   uint16
		want string
	}{
		{0x0123, "SYS 0x123"}, {0x00E0, "CLS"}, {0x00EE, "RET"}, {0x1228, "JP 0x228"}, {0x2ABC, "CALL 0xABC"},
		{0x3A05, "SE VA, 0x05"}, {0x4BFF, "SNE VB, 0xFF"}, {0x5120, "SE V1, V2"}, {0x6C7F, "LD VC, 0x7F"},
		{0x7D01, "ADD VD, 0x01"}, {0x8120, "LD V1, V2"}, {0x8121, "OR V1, V2"}, {0x8122, "AND V1, V2"},
		{0x8123, "XOR V1, V2"}, {0x8124, "ADD V1, V2"}, {0x8125, "SUB V1, V2"}, {0x8126, "SHR V1, V2"},
		{0x8127, "SUBN V1, V2"}, {0x812E, "SHL V1, V2"}, {0x9120, "SNE V1, V2"}, {0xA050, "LD I, 0x050"},
		{0xB300, "JP V0, 0x300"}, {0xC10F, "RND V1, 0x0F"}, {0xD12F, "DRW V1, V2, F"}, {0xE59E, "SKP V5"},
		{0xE5A1, "SKNP V5"}, {0xF007, "LD V0, DT"}, {0xF00A, "LD V0, K"}, {0xF015, "LD DT, V0"},
		{0xF018, "LD ST, V0"}, {0xF01E, "ADD I, V0"}, {0xF029, "LD F, V0"}, {0xF033, "LD B, V0"},
		{0xFF55, "LD [I], VF"}, {0xFF65, "LD VF, [I]"}, {0x8128, "DW 0x8128"}, {0xF130, "DW 0xF130"},
	}
	seen := map[string]bool{}
	for _, c := range cases {
		if got := Disasm(c.op); got != c.want {
			t.Errorf("Disasm(%s) = %q, want %q", Hex4(c.op), got, c.want)
		}
		seen[Class(c.op)] = true
	}
	for _, op := range Opcodes() {
		if !seen[op] {
			t.Errorf("no disassembly case for %s", op)
		}
	}
}

// rng is a test-only xorshift for generating programs and inputs.
type rng struct{ s uint64 }

func (r *rng) next() uint64 {
	r.s ^= r.s << 13
	r.s ^= r.s >> 7
	r.s ^= r.s << 17
	return r.s
}

func (r *rng) n(k int) int { return int(r.next() % uint64(k)) }

// randomProgram builds n valid-looking CHIP-8 instructions with jumps and
// calls that stay inside the program, so runs last long enough to matter.
func randomProgram(r *rng, n int) []byte {
	ops := make([]uint16, n)
	for i := range ops {
		x, y := uint16(r.n(16)), uint16(r.n(16))
		target := uint16(RomAddr + 2*r.n(n))
		var op uint16
		switch r.n(14) {
		case 0:
			op = 0x00E0
		case 1:
			op = 0x1000 | target
		case 2:
			op = 0x2000 | target
		case 3:
			op = 0x3000 | x<<8 | uint16(r.n(256))
		case 4:
			op = 0x6000 | x<<8 | uint16(r.n(256))
		case 5:
			op = 0x7000 | x<<8 | uint16(r.n(256))
		case 6:
			alu := []uint16{0, 1, 2, 3, 4, 5, 6, 7, 0xE}
			op = 0x8000 | x<<8 | y<<4 | alu[r.n(len(alu))]
		case 7:
			op = 0xA000 | uint16(0x050+r.n(0xF00))
		case 8:
			op = 0xC000 | x<<8 | uint16(r.n(256))
		case 9:
			op = 0xD000 | x<<8 | y<<4 | uint16(r.n(16))
		case 10:
			op = 0xE09E | x<<8
		case 11:
			misc := []uint16{0x07, 0x0A, 0x15, 0x18, 0x1E, 0x29, 0x33, 0x55, 0x65}
			op = 0xF000 | x<<8 | misc[r.n(len(misc))]
		case 12:
			op = 0x00EE
		default:
			op = 0x4000 | x<<8 | uint16(r.n(256))
		}
		ops[i] = op
	}
	return prog(ops...)
}

// drive applies the same scripted inputs to a machine.
func drive(m *Machine, r *rng) {
	switch r.n(3) {
	case 0:
		m.Press(uint8(r.n(16)), int64(r.n(200)))
	case 1:
		m.Run(int64(r.n(200)))
	default:
		m.Step(int64(r.n(37)))
	}
}

// TestSnapshotRoundTrip: Restore(Snapshot(m)) then N inputs == N inputs on m
// (and so does a plain value copy, which is what Fork stores).
func TestSnapshotRoundTrip(t *testing.T) {
	gen := &rng{s: 0xC0FFEE}
	for p := 0; p < 24; p++ {
		q := mustProfile(Profiles()[p%2])
		code := randomProgram(gen, 24+gen.n(40))
		m, _ := New(code, q, RomSeed(code))
		warm := &rng{s: uint64(p + 1)}
		for i := 0; i < 1+warm.n(6); i++ {
			drive(m, warm)
		}
		snap := m.Snapshot()
		if len(snap) != SnapshotSize {
			t.Fatalf("snapshot length %d, want %d", len(snap), SnapshotSize)
		}
		var r Machine
		if err := r.Restore(snap); err != nil {
			t.Fatalf("program %d: restore: %s", p, err.Error())
		}
		if r != *m {
			t.Fatalf("program %d: restored machine differs", p)
		}
		c := *m
		in1, in2, in3 := &rng{s: uint64(1000 + p)}, &rng{s: uint64(1000 + p)}, &rng{s: uint64(1000 + p)}
		for i := 0; i < 8; i++ {
			drive(m, in1)
			drive(&r, in2)
			drive(&c, in3)
			if string(m.Snapshot()) != string(r.Snapshot()) || string(m.Snapshot()) != string(c.Snapshot()) {
				t.Fatalf("program %d diverged after input %d", p, i)
			}
		}
	}
}

func TestRestoreRejects(t *testing.T) {
	m := boot(prog(0x6105, 0x1202), mustProfile("vip"))
	m.Step(3)
	good := m.Snapshot()
	mutate := func(off int, v byte) []byte {
		b := make([]byte, len(good))
		copy(b, good)
		b[off] = v
		return b
	}
	spOff := 1 + MemSize + 16 + 4 + StackDepth*2
	pcOff := 1 + MemSize + 16 + 2
	waitOff := spOff + 3 + Height*8 + 2 // Wait, then WaitKey
	idleOff := waitOff + 2 + 8          // 4 bytes, big-endian
	seedOff := idleOff + 4
	tail := SnapshotSize - 1 - 2 // flags byte offset
	cases := map[string][]byte{
		"short":            good[:len(good)-1],
		"version":          mutate(0, 2),
		"SP 17":            mutate(spOff, 17),
		"flags":            mutate(tail, 0x40),
		"CyclesPerFrame 0": append(append([]byte{}, good[:SnapshotSize-2]...), 0, 0),
		"state 7":          mutate(SnapshotSize-3-2-1-1, 7),
		"PC 0x1200":        mutate(pcOff, 0x12),
		"stack 0xF000":     mutate(pcOff+2, 0xF0),
		"seed 0":           zeroSeed(good, seedOff),
		"latch, no wait":   mutate(waitOff+1, 3),
		"idle >= frame":    mutate(idleOff+3, 10),
		"fault, running":   mutate(SnapshotSize-6, byte(FaultStackOverflow)),
		"FaultPC 0xF000":   mutate(SnapshotSize-5, 0xF0),
	}
	for name, b := range cases {
		target := boot(prog(0x6107), mustProfile("octo"))
		before := target.Snapshot()
		if err := target.Restore(b); err == nil {
			t.Errorf("%s: accepted", name)
		}
		if string(target.Snapshot()) != string(before) {
			t.Errorf("%s: machine changed on a rejected restore", name)
		}
	}
}

func zeroSeed(good []byte, off int) []byte {
	b := make([]byte, len(good))
	copy(b, good)
	for i := 0; i < 8; i++ {
		b[off+i] = 0
	}
	return b
}

// TestGoldenWorkload pins the exact end state of a fixed program under both
// profiles. The same constants must hold under gno test and go test; a
// mismatch means the two runners compute different machines.
func TestGoldenWorkload(t *testing.T) {
	code := prog(
		0x6A00,         // 200 VA = 0
		0xC10F,         // 202 V1 = rnd & F
		0xF129,         // 204 I = font(V1)
		0xC23F,         // 206 V2 = rnd & 3F
		0xC31F,         // 208 V3 = rnd & 1F
		0xD235,         // 20A draw digit at (V2, V3)
		0x2210,         // 20C call 210
		0x1202,         // 20E loop
		0x7A01,         // 210 VA += 1
		0x8BA0,         // 212 VB = VA
		0x8BA4,         // 214 VB += VA
		0x8BAE,         // 216 VB = VA << 1
		0xA300,         // 218 I = 300
		0xFB33,         // 21A BCD VB
		0xF265,         // 21C V0..V2 = [I], I += 3
		0x00EE,         // 21E return
	)
	want := map[string][2]string{
		"vip":  {"e0214f14513870a87c5060572d98b1ffd6c00cb7875e6c559718d8aaa2601456", "d9d548511dd70ac6eab35ae223b16075079c425413a20721c87f4d72f80b5874"},
		"octo": {"1470614e0931b9112d8089cddfaf32054f674b5b79ca5f1f507d9598b08667ad", "ae5247b2b220280f8992ecdc451ff288b2b8c0f00709db3d63e84f826c5ade44"},
	}
	for _, name := range Profiles() {
		m, _ := New(code, mustProfile(name), RomSeed(code))
		m.Step(5000)
		sum := sha256.Sum256(m.Snapshot())
		got := [2]string{m.FrameHash(), hex.EncodeToString(sum[:])}
		if m.Cycle != 5000 || (name == "vip" && m.V[0xA] != 250) || (name == "octo" && m.V[0xA] != 77) {
			// vip: display wait makes each 15-instruction loop take 2 frames, 5000/20 = 250 calls;
			// octo: no wait, 5000/15 = 333 calls, VA wraps to 333 - 256 = 77.
			t.Errorf("%s: cycle %d VA %d", name, m.Cycle, m.V[0xA])
		}
		if w := want[name]; got != w {
			t.Errorf("%s: got %v, want %v", name, got, w)
		}
	}
}
