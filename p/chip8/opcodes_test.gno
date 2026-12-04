package chip8

import (
	"strconv"
	"testing"
)

// The opcode table. Every case loads prog at 0x200, runs setup, then
// Step(n) (n = 0 means 1), and checks the machine. runCase refuses a case
// whose instruction at 0x200 is not of the pattern in `op` (via Class), and
// TestOpcodeCoverage checks that every one of the 35 patterns has >= 2
// cases. One FX0A case starts in the wait state with PC already past the
// FX0A at 0x200, to test how Step resumes it.

type opCase struct {
	op    string               // pattern under test, e.g. "8XY4"
	name  string               // what this case pins down
	prog  []byte               // loaded at 0x200
	prof  string               // "" = vip, or "octo"
	quirk func(q *Quirks)      // optional change to the profile
	setup func(m *Machine)     // optional state before the step
	n     int64                // fuel; 0 means 1
	want  func(m *Machine, used int64, st Status) string
}

func prog(ops ...uint16) []byte {
	b := make([]byte, 0, len(ops)*2)
	for _, op := range ops {
		b = append(b, byte(op>>8), byte(op))
	}
	return b
}

func mustProfile(name string) Quirks {
	q, err := Profile(name)
	if err != nil {
		panic(err.Error())
	}
	return q
}

func boot(code []byte, q Quirks) *Machine {
	m, err := New(code, q, 1)
	if err != nil {
		panic(err.Error())
	}
	return m
}

func hx(v int) string { return "0x" + strconv.FormatInt(int64(v), 16) }

func eq(name string, got, want int) string {
	if got == want {
		return ""
	}
	return name + " = " + hx(got) + ", want " + hx(want)
}

func first(msgs ...string) string {
	for _, s := range msgs {
		if s != "" {
			return s
		}
	}
	return ""
}

func stIs(st, want Status) string {
	if st == want {
		return ""
	}
	return "status " + st.String() + ", want " + want.String()
}

func trapped(m *Machine, st Status, f Fault, pc int) string {
	return first(stIs(st, Trapped), eq("Fault", int(m.Fault), int(f)), eq("FaultPC", int(m.FaultPC), pc))
}

func setV(pairs ...int) func(m *Machine) {
	return func(m *Machine) {
		for i := 0; i+1 < len(pairs); i += 2 {
			m.V[pairs[i]] = uint8(pairs[i+1])
		}
	}
}

func pcIs(m *Machine, pc int) string { return eq("PC", int(m.PC), pc) }

func vIs(m *Machine, r, want int) string { return eq("V"+strconv.FormatInt(int64(r), 16), int(m.V[r]), want) }

var opTable = []opCase{
	// 0NNN: SYS (native 1802 code) is decoded and refused, as Octo does.
	{op: "0NNN", name: "SYS 0x123 traps", prog: prog(0x0123),
		want: func(m *Machine, u int64, st Status) string { return trapped(m, st, FaultMachineCode, 0x200) }},
	{op: "0NNN", name: "0000 (empty memory) traps", prog: prog(0x0000), n: 5,
		want: func(m *Machine, u int64, st Status) string {
			return first(trapped(m, st, FaultMachineCode, 0x200), eq("used", int(u), 1))
		}},
	{op: "0NNN", name: "SCHIP 00FF (hires) traps", prog: prog(0x00FF),
		want: func(m *Machine, u int64, st Status) string { return trapped(m, st, FaultMachineCode, 0x200) }},

	// 00E0: clear screen.
	{op: "00E0", name: "clears a full screen", prog: prog(0x00E0),
		setup: func(m *Machine) {
			for r := range m.FB {
				m.FB[r] = ^uint64(0)
			}
		},
		want: func(m *Machine, u int64, st Status) string {
			for r := range m.FB {
				if m.FB[r] != 0 {
					return "row " + strconv.Itoa(r) + " not cleared"
				}
			}
			return first(pcIs(m, 0x202), stIs(st, OutOfFuel))
		}},
	{op: "00E0", name: "leaves registers and VF alone", prog: prog(0x00E0), setup: setV(0xF, 7, 3, 9),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 0xF, 7), vIs(m, 3, 9)) }},

	// 00EE: return.
	{op: "00EE", name: "returns after a call", prog: prog(0x00EE),
		setup: func(m *Machine) { m.Stack[0] = 0x2A0; m.SP = 1 },
		want: func(m *Machine, u int64, st Status) string { return first(pcIs(m, 0x2A0), eq("SP", int(m.SP), 0)) }},
	{op: "00EE", name: "empty stack traps", prog: prog(0x00EE),
		want: func(m *Machine, u int64, st Status) string { return trapped(m, st, FaultStackUnderflow, 0x200) }},
	{op: "2NNN", name: "call then return lands after the call", prog: prog(0x2204, 0x6101, 0x00EE), n: 3,
		want: func(m *Machine, u int64, st Status) string {
			// 0x200 CALL 0x204 -> 0x204 RET -> 0x202 LD V1,1
			return first(pcIs(m, 0x204), vIs(m, 1, 1), eq("SP", int(m.SP), 0))
		}},

	// 1NNN: jump.
	{op: "1NNN", name: "jumps", prog: prog(0x1208),
		want: func(m *Machine, u int64, st Status) string { return first(pcIs(m, 0x208), stIs(st, OutOfFuel)) }},
	{op: "1NNN", name: "jump to self halts", prog: prog(0x1200), n: 50,
		want: func(m *Machine, u int64, st Status) string {
			return first(stIs(st, Halted), eq("used", int(u), 1), pcIs(m, 0x200), eq("FaultPC", int(m.FaultPC), 0x200))
		}},
	{op: "1NNN", name: "jump to 0xFFF stays in 12 bits", prog: prog(0x1FFF),
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0xFFF) }},

	// 2NNN: call.
	{op: "2NNN", name: "pushes the return address", prog: prog(0x2300),
		want: func(m *Machine, u int64, st Status) string {
			return first(pcIs(m, 0x300), eq("SP", int(m.SP), 1), eq("Stack[0]", int(m.Stack[0]), 0x202))
		}},
	{op: "2NNN", name: "17th nested call traps", prog: prog(0x2300),
		setup: func(m *Machine) { m.SP = StackDepth },
		want:  func(m *Machine, u int64, st Status) string { return trapped(m, st, FaultStackOverflow, 0x200) }},
	{op: "2NNN", name: "recursion fills 16 levels then traps", prog: prog(0x2200), n: 100,
		want: func(m *Machine, u int64, st Status) string {
			return first(trapped(m, st, FaultStackOverflow, 0x200), eq("SP", int(m.SP), 16), eq("used", int(u), 17))
		}},

	// 3XNN / 4XNN / 5XY0 / 9XY0: skips.
	{op: "3XNN", name: "skips when equal", prog: prog(0x3342), setup: setV(3, 0x42),
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x204) }},
	{op: "3XNN", name: "no skip when different", prog: prog(0x3342), setup: setV(3, 0x41),
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x202) }},
	{op: "4XNN", name: "skips when different", prog: prog(0x4442), setup: setV(4, 0x41),
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x204) }},
	{op: "4XNN", name: "no skip when equal", prog: prog(0x4442), setup: setV(4, 0x42),
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x202) }},
	{op: "5XY0", name: "skips when VX == VY", prog: prog(0x5120), setup: setV(1, 9, 2, 9),
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x204) }},
	{op: "5XY0", name: "no skip when VX != VY", prog: prog(0x5120), setup: setV(1, 9, 2, 8),
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x202) }},
	{op: "9XY0", name: "skips when VX != VY", prog: prog(0x9120), setup: setV(1, 9, 2, 8),
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x204) }},
	{op: "9XY0", name: "no skip when VX == VY", prog: prog(0x9120), setup: setV(1, 9, 2, 9),
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x202) }},

	// 6XNN / 7XNN.
	{op: "6XNN", name: "loads a byte", prog: prog(0x6A7F),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 0xA, 0x7F), pcIs(m, 0x202)) }},
	{op: "6XNN", name: "VF is writable", prog: prog(0x6F01),
		want: func(m *Machine, u int64, st Status) string { return vIs(m, 0xF, 1) }},
	{op: "7XNN", name: "adds", prog: prog(0x7105), setup: setV(1, 0x10),
		want: func(m *Machine, u int64, st Status) string { return vIs(m, 1, 0x15) }},
	{op: "7XNN", name: "wraps and leaves VF alone", prog: prog(0x7102), setup: setV(1, 0xFF, 0xF, 5),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x01), vIs(m, 0xF, 5)) }},

	// 8XY0..8XY3.
	{op: "8XY0", name: "copies VY", prog: prog(0x8120), setup: setV(2, 0x33),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x33), vIs(m, 2, 0x33)) }},
	{op: "8XY0", name: "into VF", prog: prog(0x8F10), setup: setV(1, 7),
		want: func(m *Machine, u int64, st Status) string { return vIs(m, 0xF, 7) }},
	{op: "8XY1", name: "OR, vip resets VF", prog: prog(0x8121), setup: setV(1, 0xF0, 2, 0x0F, 0xF, 5),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0xFF), vIs(m, 0xF, 0)) }},
	{op: "8XY1", name: "OR, octo keeps VF", prog: prog(0x8121), prof: "octo", setup: setV(1, 0xF0, 2, 0x0F, 0xF, 5),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0xFF), vIs(m, 0xF, 5)) }},
	{op: "8XY2", name: "AND, vip resets VF", prog: prog(0x8122), setup: setV(1, 0xFC, 2, 0x3F, 0xF, 5),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x3C), vIs(m, 0xF, 0)) }},
	{op: "8XY2", name: "AND, octo keeps VF", prog: prog(0x8122), prof: "octo", setup: setV(1, 0xFC, 2, 0x3F, 0xF, 5),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x3C), vIs(m, 0xF, 5)) }},
	{op: "8XY3", name: "XOR, vip resets VF", prog: prog(0x8123), setup: setV(1, 0xFF, 2, 0x0F, 0xF, 5),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0xF0), vIs(m, 0xF, 0)) }},
	{op: "8XY3", name: "XOR, octo keeps VF", prog: prog(0x8123), prof: "octo", setup: setV(1, 0xFF, 2, 0x0F, 0xF, 5),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0xF0), vIs(m, 0xF, 5)) }},

	// 8XY4: VF = carry, written after the sum.
	{op: "8XY4", name: "carry", prog: prog(0x8124), setup: setV(1, 0xFF, 2, 0x01),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x00), vIs(m, 0xF, 1)) }},
	{op: "8XY4", name: "no carry", prog: prog(0x8124), setup: setV(1, 0x10, 2, 0x20, 0xF, 9),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x30), vIs(m, 0xF, 0)) }},
	{op: "8XY4", name: "VF as X ends with the flag", prog: prog(0x8F14), setup: setV(0xF, 0xFF, 1, 0x01),
		want: func(m *Machine, u int64, st Status) string { return vIs(m, 0xF, 1) }},
	{op: "8XY4", name: "VF as Y is read before the flag", prog: prog(0x81F4), setup: setV(1, 0x80, 0xF, 0x80),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x00), vIs(m, 0xF, 1)) }},

	// 8XY5: VX = VX - VY, VF = NOT borrow.
	{op: "8XY5", name: "no borrow", prog: prog(0x8125), setup: setV(1, 5, 2, 3),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 2), vIs(m, 0xF, 1)) }},
	{op: "8XY5", name: "borrow", prog: prog(0x8125), setup: setV(1, 3, 2, 5),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0xFE), vIs(m, 0xF, 0)) }},
	{op: "8XY5", name: "equal is no borrow", prog: prog(0x8125), setup: setV(1, 5, 2, 5),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0), vIs(m, 0xF, 1)) }},
	{op: "8XY5", name: "VF as X ends with the flag", prog: prog(0x8F15), setup: setV(0xF, 3, 1, 5),
		want: func(m *Machine, u int64, st Status) string { return vIs(m, 0xF, 0) }},

	// 8XY6: shift right, VF = shifted-out bit.
	{op: "8XY6", name: "vip shifts VY into VX", prog: prog(0x8126), setup: setV(1, 0x40, 2, 0x03),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x01), vIs(m, 0xF, 1), vIs(m, 2, 0x03)) }},
	{op: "8XY6", name: "ShiftVY off shifts VX in place", prog: prog(0x8126),
		quirk: func(q *Quirks) { q.ShiftVY = false }, setup: setV(1, 0x04, 2, 0x03),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x02), vIs(m, 0xF, 0)) }},
	{op: "8XY6", name: "VF as X ends with the flag", prog: prog(0x8F16), setup: setV(0xF, 0x00, 1, 0x05),
		want: func(m *Machine, u int64, st Status) string { return vIs(m, 0xF, 1) }},

	// 8XY7: VX = VY - VX, VF = NOT borrow.
	{op: "8XY7", name: "no borrow", prog: prog(0x8127), setup: setV(1, 3, 2, 5),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 2), vIs(m, 0xF, 1)) }},
	{op: "8XY7", name: "borrow", prog: prog(0x8127), setup: setV(1, 5, 2, 3),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0xFE), vIs(m, 0xF, 0)) }},
	{op: "8XY7", name: "VF as X ends with the flag", prog: prog(0x8F17), setup: setV(0xF, 9, 1, 2),
		want: func(m *Machine, u int64, st Status) string { return vIs(m, 0xF, 0) }},

	// 8XYE: shift left, VF = shifted-out bit.
	{op: "8XYE", name: "vip shifts VY, bit out", prog: prog(0x812E), setup: setV(1, 0, 2, 0x81),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x02), vIs(m, 0xF, 1)) }},
	{op: "8XYE", name: "vip shifts VY, no bit out", prog: prog(0x812E), setup: setV(2, 0x41),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x82), vIs(m, 0xF, 0)) }},
	{op: "8XYE", name: "ShiftVY off shifts VX in place", prog: prog(0x812E),
		quirk: func(q *Quirks) { q.ShiftVY = false }, setup: setV(1, 0xC0, 2, 0x01),
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x80), vIs(m, 0xF, 1)) }},

	// ANNN / BNNN.
	{op: "ANNN", name: "loads I", prog: prog(0xA123),
		want: func(m *Machine, u int64, st Status) string { return eq("I", int(m.I), 0x123) }},
	{op: "ANNN", name: "loads I = 0xFFF", prog: prog(0xAFFF),
		want: func(m *Machine, u int64, st Status) string { return eq("I", int(m.I), 0xFFF) }},
	{op: "BNNN", name: "jumps to NNN + V0", prog: prog(0xB300), setup: setV(0, 4, 3, 9),
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x304) }},
	{op: "BNNN", name: "JumpVX: XNN + VX", prog: prog(0xB300), quirk: func(q *Quirks) { q.JumpVX = true },
		setup: setV(0, 4, 3, 9),
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x309) }},
	{op: "BNNN", name: "jump to self halts", prog: prog(0xB1FE), setup: setV(0, 2), n: 9,
		want: func(m *Machine, u int64, st Status) string { return first(stIs(st, Halted), eq("used", int(u), 1)) }},

	// CXNN: xorshift64 (13, 7, 17), top byte, AND NN. Expected values computed
	// outside this package from seed 0x0123456789ABCDEF: 0x3F, 0x60, 0xC6, 0xBD.
	{op: "CXNN", name: "first draw, mask 0xFF", prog: prog(0xC1FF, 0xC2FF, 0xC3FF, 0xC4FF), n: 4,
		setup: func(m *Machine) { m.Seed = 0x0123456789ABCDEF },
		want: func(m *Machine, u int64, st Status) string {
			return first(vIs(m, 1, 0x3F), vIs(m, 2, 0x60), vIs(m, 3, 0xC6), vIs(m, 4, 0xBD), eq("Seed>>56", int(m.Seed>>56), 0xBD))
		}},
	{op: "CXNN", name: "mask applies", prog: prog(0xC10F, 0xC2F0), n: 2,
		setup: func(m *Machine) { m.Seed = 0x0123456789ABCDEF },
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0x0F), vIs(m, 2, 0x60)) }},
	{op: "CXNN", name: "mask 0x00 gives 0 but still advances", prog: prog(0xC100, 0xC2FF), n: 2,
		setup: func(m *Machine) { m.Seed = 0x0123456789ABCDEF; m.V[1] = 0x77 },
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 0), vIs(m, 2, 0x60)) }},

	// DXYN: XOR draw, collision, wrap, clip.
	{op: "DXYN", name: "draws font 0 at the origin", prog: prog(0xD015), setup: func(m *Machine) { m.I = FontAddr },
		want: func(m *Machine, u int64, st Status) string {
			return first(eq("row0", int(m.FB[0]>>56), 0xF0), eq("row1", int(m.FB[1]>>56), 0x90),
				eq("row4", int(m.FB[4]>>56), 0xF0), eq("row5", int(m.FB[5]>>56), 0), vIs(m, 0xF, 0))
		}},
	{op: "DXYN", name: "drawing twice erases with collision", prog: prog(0xD015, 0xD015), n: 2,
		quirk: func(q *Quirks) { q.DisplayWait = false }, setup: func(m *Machine) { m.I = FontAddr },
		want: func(m *Machine, u int64, st Status) string {
			for r := 0; r < 5; r++ {
				if m.FB[r] != 0 {
					return "row " + strconv.Itoa(r) + " not erased"
				}
			}
			return vIs(m, 0xF, 1)
		}},
	{op: "DXYN", name: "start coordinates wrap", prog: prog(0xD011), setup: func(m *Machine) {
		m.I = 0x300
		m.Mem[0x300] = 0x80
		m.V[0] = 64 + 3
		m.V[1] = 32 + 2
	},
		want: func(m *Machine, u int64, st Status) string {
			return first(chkPix(m, 3, 2, true), eq("lit rows", litRows(m), 1))
		}},
	{op: "DXYN", name: "vip clips at the right edge", prog: prog(0xD011), setup: func(m *Machine) {
		m.I = 0x300
		m.Mem[0x300] = 0xFF
		m.V[0] = 60
	},
		want: func(m *Machine, u int64, st Status) string { return rowIs(m, 0, 0x000000000000000F) }},
	{op: "DXYN", name: "x = 56 fits exactly, nothing clipped or wrapped", prog: prog(0xD011), setup: func(m *Machine) {
		m.I = 0x300
		m.Mem[0x300] = 0xFF
		m.V[0] = 56
	},
		want: func(m *Machine, u int64, st Status) string { return rowIs(m, 0, 0x00000000000000FF) }},
	{op: "DXYN", name: "vip at x = 63 keeps one pixel", prog: prog(0xD011), setup: func(m *Machine) {
		m.I = 0x300
		m.Mem[0x300] = 0xFF
		m.V[0] = 63
	},
		want: func(m *Machine, u int64, st Status) string { return rowIs(m, 0, 0x0000000000000001) }},
	{op: "DXYN", name: "octo at x = 63 wraps seven pixels", prog: prog(0xD011), prof: "octo", setup: func(m *Machine) {
		m.I = 0x300
		m.Mem[0x300] = 0xFF
		m.V[0] = 63
	},
		want: func(m *Machine, u int64, st Status) string { return rowIs(m, 0, -0x01FFFFFFFFFFFFFF) }},
	{op: "DXYN", name: "octo wraps at the right edge", prog: prog(0xD011), prof: "octo", setup: func(m *Machine) {
		m.I = 0x300
		m.Mem[0x300] = 0xFF
		m.V[0] = 60
	},
		want: func(m *Machine, u int64, st Status) string { return rowIs(m, 0, -0x0FFFFFFFFFFFFFF1) }},
	{op: "DXYN", name: "vip clips at the bottom", prog: prog(0xD015), setup: func(m *Machine) {
		m.I = FontAddr
		m.V[1] = 30
	},
		want: func(m *Machine, u int64, st Status) string { return eq("lit rows", litRows(m), 2) }},
	{op: "DXYN", name: "octo wraps at the bottom", prog: prog(0xD015), prof: "octo", setup: func(m *Machine) {
		m.I = FontAddr
		m.V[1] = 30
	},
		want: func(m *Machine, u int64, st Status) string {
			return first(eq("lit rows", litRows(m), 5), eq("row0", int(m.FB[0]>>56), 0x90), eq("row2", int(m.FB[2]>>56), 0xF0))
		}},
	{op: "DXYN", name: "N = 0 draws nothing, VF = 0", prog: prog(0xD010), setup: func(m *Machine) {
		m.I = FontAddr
		m.V[0xF] = 1
	},
		want: func(m *Machine, u int64, st Status) string { return first(eq("lit rows", litRows(m), 0), vIs(m, 0xF, 0)) }},
	{op: "DXYN", name: "VF as a coordinate is read before the flag", prog: prog(0xDF01), setup: func(m *Machine) {
		m.I = 0x300
		m.Mem[0x300] = 0x80
		m.V[0xF] = 7
	},
		want: func(m *Machine, u int64, st Status) string { return first(chkPix(m, 7, 0, true), vIs(m, 0xF, 0)) }},

	// EX9E / EXA1: key skips; X selects the key by its low nibble.
	{op: "EX9E", name: "skips when the key is down", prog: prog(0xE19E), setup: func(m *Machine) { m.V[1] = 5; m.Keys = 1 << 5 },
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x204) }},
	{op: "EX9E", name: "no skip when the key is up", prog: prog(0xE19E), setup: func(m *Machine) { m.V[1] = 5; m.Keys = 1 << 4 },
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x202) }},
	{op: "EX9E", name: "uses the low nibble of VX", prog: prog(0xE19E), setup: func(m *Machine) { m.V[1] = 0x15; m.Keys = 1 << 5 },
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x204) }},
	{op: "EXA1", name: "skips when the key is up", prog: prog(0xE1A1), setup: func(m *Machine) { m.V[1] = 5 },
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x204) }},
	{op: "EXA1", name: "no skip when the key is down", prog: prog(0xE1A1), setup: func(m *Machine) { m.V[1] = 5; m.Keys = 1 << 5 },
		want: func(m *Machine, u int64, st Status) string { return pcIs(m, 0x202) }},

	// FX07 / FX15 / FX18: timers.
	{op: "FX07", name: "reads DT", prog: prog(0xF107), setup: func(m *Machine) { m.DT = 0x20 },
		want: func(m *Machine, u int64, st Status) string { return vIs(m, 1, 0x20) }},
	{op: "FX07", name: "reads DT = 0", prog: prog(0xF107), setup: setV(1, 9),
		want: func(m *Machine, u int64, st Status) string { return vIs(m, 1, 0) }},
	{op: "FX15", name: "sets DT", prog: prog(0xF115), setup: setV(1, 0x3C),
		want: func(m *Machine, u int64, st Status) string { return eq("DT", int(m.DT), 0x3C) }},
	{op: "FX15", name: "DT ticks once per frame", prog: prog(0xF115, 0x6000, 0x6000, 0x6000, 0x6000, 0x6000, 0x6000, 0x6000, 0x6000, 0x6000, 0x6000),
		n: 10, setup: setV(1, 0x3C),
		want: func(m *Machine, u int64, st Status) string { return first(eq("DT", int(m.DT), 0x3B), eq("Cycle", int(m.Cycle), 10)) }},
	{op: "FX18", name: "sets ST", prog: prog(0xF118), setup: setV(1, 0x09),
		want: func(m *Machine, u int64, st Status) string { return eq("ST", int(m.ST), 9) }},
	{op: "FX18", name: "ST ticks to 0 and stays there", prog: prog(0xF118, 0x6000, 0x1202), n: 40, setup: setV(1, 1),
		want: func(m *Machine, u int64, st Status) string {
			return first(eq("ST", int(m.ST), 0), eq("Cycle", int(m.Cycle), 40), stIs(st, OutOfFuel))
		}},

	// FX0A: wait for a key press and release.
	{op: "FX0A", name: "waits; the clock keeps running", prog: prog(0xF10A), n: 100,
		want: func(m *Machine, u int64, st Status) string {
			return first(stIs(st, WaitingKey), eq("used", int(u), 100), eq("Wait", int(m.Wait), 1), pcIs(m, 0x202), eq("Cycle", int(m.Cycle), 100))
		}},
	{op: "FX0A", name: "DT and ST tick while it waits (Timendus keypad test 3)", prog: prog(0xF10A), n: 53, setup: func(m *Machine) { m.DT = 5; m.ST = 6 },
		want: func(m *Machine, u int64, st Status) string {
			return first(stIs(st, WaitingKey), eq("DT", int(m.DT), 0), eq("ST", int(m.ST), 1), eq("Cycle", int(m.Cycle), 53))
		}},
	{op: "FX0A", name: "a key already down latches", prog: prog(0xF10A), n: 100, setup: func(m *Machine) { m.Keys = 1<<9 | 1<<12 },
		want: func(m *Machine, u int64, st Status) string {
			return first(stIs(st, WaitingKey), eq("WaitKey", int(m.WaitKey), 9))
		}},
	{op: "FX0A", name: "completes once the latched key is up", prog: prog(0xF10A, 0x6201), n: 100,
		setup: func(m *Machine) { m.Wait = 3; m.WaitKey = 7; m.PC = 0x202 },
		want: func(m *Machine, u int64, st Status) string {
			return first(vIs(m, 3, 7), eq("Wait", int(m.Wait), -1), vIs(m, 2, 1))
		}},

	// FX1E / FX29 / FX33.
	{op: "FX1E", name: "adds VX to I, VF untouched", prog: prog(0xF11E), setup: func(m *Machine) { m.I = 0x100; m.V[1] = 0x10; m.V[0xF] = 3 },
		want: func(m *Machine, u int64, st Status) string { return first(eq("I", int(m.I), 0x110), vIs(m, 0xF, 3)) }},
	{op: "FX1E", name: "past 0xFFF no VF overflow flag", prog: prog(0xF11E), setup: func(m *Machine) { m.I = 0xFFF; m.V[1] = 1 },
		want: func(m *Machine, u int64, st Status) string { return first(eq("I", int(m.I), 0x1000), vIs(m, 0xF, 0)) }},
	{op: "FX29", name: "font address of digit A", prog: prog(0xF129), setup: setV(1, 0xA),
		want: func(m *Machine, u int64, st Status) string { return eq("I", int(m.I), FontAddr+50) }},
	{op: "FX29", name: "uses the low nibble", prog: prog(0xF129), setup: setV(1, 0x1F),
		want: func(m *Machine, u int64, st Status) string { return eq("I", int(m.I), FontAddr+75) }},
	{op: "FX33", name: "BCD of 255", prog: prog(0xF133), setup: func(m *Machine) { m.I = 0x300; m.V[1] = 255 },
		want: func(m *Machine, u int64, st Status) string {
			return first(eq("[I]", int(m.Mem[0x300]), 2), eq("[I+1]", int(m.Mem[0x301]), 5), eq("[I+2]", int(m.Mem[0x302]), 5), eq("I", int(m.I), 0x300))
		}},
	{op: "FX33", name: "BCD of 7", prog: prog(0xF133), setup: func(m *Machine) { m.I = 0x300; m.V[1] = 7 },
		want: func(m *Machine, u int64, st Status) string {
			return first(eq("[I]", int(m.Mem[0x300]), 0), eq("[I+1]", int(m.Mem[0x301]), 0), eq("[I+2]", int(m.Mem[0x302]), 7))
		}},

	// FX55 / FX65: VIP increments I by X + 1.
	{op: "FX55", name: "stores V0..V2, I += 3", prog: prog(0xF255), setup: func(m *Machine) { m.I = 0x300; m.V[0], m.V[1], m.V[2], m.V[3] = 1, 2, 3, 4 },
		want: func(m *Machine, u int64, st Status) string {
			return first(eq("[0x300]", int(m.Mem[0x300]), 1), eq("[0x302]", int(m.Mem[0x302]), 3), eq("[0x303]", int(m.Mem[0x303]), 0), eq("I", int(m.I), 0x303))
		}},
	{op: "FX55", name: "MemIncI off leaves I", prog: prog(0xF255), quirk: func(q *Quirks) { q.MemIncI = false },
		setup: func(m *Machine) { m.I = 0x300; m.V[2] = 3 },
		want: func(m *Machine, u int64, st Status) string { return first(eq("[0x302]", int(m.Mem[0x302]), 3), eq("I", int(m.I), 0x300)) }},
	{op: "FX55", name: "X = 0 stores one byte", prog: prog(0xF055), setup: func(m *Machine) { m.I = 0x300; m.V[0], m.V[1] = 9, 8 },
		want: func(m *Machine, u int64, st Status) string {
			return first(eq("[0x300]", int(m.Mem[0x300]), 9), eq("[0x301]", int(m.Mem[0x301]), 0), eq("I", int(m.I), 0x301))
		}},
	{op: "FX65", name: "loads V0..V2, I += 3", prog: prog(0xF265), setup: func(m *Machine) {
		m.I = 0x300
		m.Mem[0x300], m.Mem[0x301], m.Mem[0x302], m.Mem[0x303] = 7, 8, 9, 10
	},
		want: func(m *Machine, u int64, st Status) string {
			return first(vIs(m, 0, 7), vIs(m, 2, 9), vIs(m, 3, 0), eq("I", int(m.I), 0x303))
		}},
	{op: "FX65", name: "MemIncI off leaves I", prog: prog(0xF265), quirk: func(q *Quirks) { q.MemIncI = false },
		setup: func(m *Machine) { m.I = 0x300; m.Mem[0x301] = 8 },
		want: func(m *Machine, u int64, st Status) string { return first(vIs(m, 1, 8), eq("I", int(m.I), 0x300)) }},
	{op: "FX65", name: "addresses wrap past 0xFFF", prog: prog(0xF165), setup: func(m *Machine) { m.I = 0xFFF; m.Mem[0xFFF] = 0xAB },
		want: func(m *Machine, u int64, st Status) string {
			return first(vIs(m, 0, 0xAB), vIs(m, 1, int(m.Mem[0])), eq("I", int(m.I), 0x1001))
		}},
}

// rowIs compares a whole framebuffer row. want is the row's bits as an
// int64 (negative when column 0 is lit), so cases can be written as literals.
func rowIs(m *Machine, r int, want int64) string {
	if m.FB[r] == uint64(want) {
		return ""
	}
	return "row " + strconv.Itoa(r) + " = " + Hex4(uint16(m.FB[r]>>48)) + Hex4(uint16(m.FB[r]>>32)) + Hex4(uint16(m.FB[r]>>16)) + Hex4(uint16(m.FB[r])) +
		", want " + Hex4(uint16(uint64(want)>>48)) + Hex4(uint16(uint64(want)>>32)) + Hex4(uint16(uint64(want)>>16)) + Hex4(uint16(uint64(want)))
}

func chkPix(m *Machine, x, y int, lit bool) string {
	if m.Pixel(x, y) == lit {
		return ""
	}
	return "pixel (" + strconv.Itoa(x) + "," + strconv.Itoa(y) + ") wrong"
}

func litRows(m *Machine) int {
	n := 0
	for r := range m.FB {
		if m.FB[r] != 0 {
			n++
		}
	}
	return n
}

func runCase(c opCase) string {
	q := mustProfile("vip")
	if c.prof != "" {
		q = mustProfile(c.prof)
	}
	if c.quirk != nil {
		c.quirk(&q)
	}
	m := boot(c.prog, q)
	if c.setup != nil {
		c.setup(m)
	}
	if got := Class(m.OpAt(RomAddr)); got != c.op {
		return "first instruction " + Hex4(m.OpAt(RomAddr)) + " is " + got + ", case says " + c.op
	}
	n := c.n
	if n == 0 {
		n = 1
	}
	used, st := m.Step(n)
	if used > n {
		return "Step used more fuel than given"
	}
	return c.want(m, used, st)
}

func TestOpcodeTable(t *testing.T) {
	for _, c := range opTable {
		if msg := runCase(c); msg != "" {
			t.Errorf("%s %s: %s", c.op, c.name, msg)
		}
	}
}

// TestOpcodeCoverage proves the count: the pattern list has exactly 35
// distinct entries, each has >= 2 table cases, and no case names a pattern
// outside the list. (runCase separately rejects a case whose instruction at
// 0x200 does not match its pattern.)
func TestOpcodeCoverage(t *testing.T) {
	ops := Opcodes()
	if len(ops) != 35 {
		t.Fatalf("Opcodes() has %d entries, want 35", len(ops))
	}
	count := map[string]int{}
	for _, op := range ops {
		if count[op] != 0 {
			t.Fatalf("duplicate pattern %s", op)
		}
		count[op] = 0
	}
	for _, c := range opTable {
		if _, ok := count[c.op]; !ok {
			t.Errorf("case %q files under unknown pattern %s", c.name, c.op)
			continue
		}
		count[c.op]++
	}
	min := 1 << 30
	for _, op := range ops {
		if count[op] < 2 {
			t.Errorf("%s has %d cases, want >= 2", op, count[op])
		}
		if count[op] < min {
			min = count[op]
		}
	}
	t.Logf("opcode table: %d cases over %d opcodes, min %d per opcode", len(opTable), len(ops), min)
}
