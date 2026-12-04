// Package day0b is (day0 with a base64 SVG display path) the Day-0 kill-test stub for Crowdpad. It is NOT the
// product: it exists to measure, on gnodev and on the Onyx testnet,
//
//   - gas per Run(n) for a real CHIP-8-style fetch/decode switch that XORs a
//     15-row sprite into a [32]uint64 framebuffer and writes a [4096]byte
//     memory field (check 2);
//   - the storage deposit of a fresh machine and of a mutated one (check 3);
//   - two display paths for a 64x32 frame on gnoweb (check 4);
//   - a tx-link keypad calling Press(cur, key, cycles) (check 5).
package day0b

import (
	"encoding/base64"
	"strconv"
	"strings"

	"gno.land/p/moul/txlink/v0"
	"gno.land/p/nt/avl/v0"
)

// Machine is a minimal CHIP-8 machine shape: the real interpreter lives in
// p/chip8 later; this one only runs the synthetic loop below.
type Machine struct {
	Mem    [4096]byte
	V      [16]uint8
	I      uint16
	PC     uint16
	FB     [32]uint64 // 32 rows x 64 columns, one bit per pixel
	Keys   uint16
	Cycles uint64
	Draws  uint64
	Hits   uint64 // sprite collisions (VF=1)
}

// loop is a 7-opcode program, every opcode a real CHIP-8 encoding:
//
//	200: 7001  V0 += 1
//	202: 7103  V1 += 3
//	204: A400  I = 0x400
//	206: F033  BCD(V0) -> Mem[I..I+2]   (memory write every pass)
//	208: A300  I = 0x300
//	20A: D01F  draw 15-row sprite at (V0, V1), XOR + collision
//	20C: 1200  jump 0x200
var loop = []byte{0x70, 0x01, 0x71, 0x03, 0xA4, 0x00, 0xF0, 0x33, 0xA3, 0x00, 0xD0, 0x1F, 0x12, 0x00}

// sprite is 15 rows (the CHIP-8 maximum) of a crowd-pad glyph.
var sprite = []byte{0x3C, 0x42, 0x81, 0xA5, 0x81, 0x99, 0x42, 0x3C, 0x18, 0x3C, 0x7E, 0xFF, 0x7E, 0x3C, 0x18}

var machines = avl.NewTree() // address string -> *Machine

func newMachine() *Machine {
	m := &Machine{PC: 0x200}
	copy(m.Mem[0x200:], loop)
	copy(m.Mem[0x300:], sprite)
	return m
}

// New gives the caller a fresh machine (overwrites any previous one).
func New(cur realm) {
	machines.Set(cur.Previous().Address().String(), newMachine())
}

// Run executes n opcodes on the caller's machine.
func Run(cur realm, n int) {
	m := mustGet(cur.Previous().Address().String())
	step(m, n)
}

// Press sets key (0..15) as held and runs cycles opcodes.
func Press(cur realm, key int, cycles int) {
	if key < 0 || key > 15 {
		panic("key must be 0..15")
	}
	m := mustGet(cur.Previous().Address().String())
	m.Keys = uint16(1) << uint(key)
	step(m, cycles)
}

func mustGet(k string) *Machine {
	v, ok := machines.Get(k).(*Machine)
	if !ok || v == nil {
		panic("no machine for caller: call New first")
	}
	return v
}

func step(m *Machine, n int) {
	if n < 1 || n > 100000 {
		panic("n must be 1..100000")
	}
	for i := 0; i < n; i++ {
		op := uint16(m.Mem[m.PC&0xFFF])<<8 | uint16(m.Mem[(m.PC+1)&0xFFF])
		m.PC += 2
		x := (op >> 8) & 0xF
		y := (op >> 4) & 0xF
		nn := uint8(op & 0xFF)
		nnn := op & 0xFFF
		switch op & 0xF000 {
		case 0x1000:
			m.PC = nnn
		case 0x6000:
			m.V[x] = nn
		case 0x7000:
			m.V[x] += nn // uint8 wraps, no carry flag
		case 0x8000:
			if op&0xF == 0x4 {
				s := uint16(m.V[x]) + uint16(m.V[y])
				m.V[x] = uint8(s)
				if s > 0xFF {
					m.V[0xF] = 1
				} else {
					m.V[0xF] = 0
				}
			}
		case 0xA000:
			m.I = nnn
		case 0xD000:
			draw(m, m.V[x], m.V[y], int(op&0xF))
		case 0xF000:
			if nn == 0x33 {
				v := m.V[x]
				m.Mem[m.I&0xFFF] = v / 100
				m.Mem[(m.I+1)&0xFFF] = (v / 10) % 10
				m.Mem[(m.I+2)&0xFFF] = v % 10
			}
		default:
			panic("unknown opcode " + strconv.Itoa(int(op)))
		}
		m.Cycles++
	}
}

// draw XORs an 8xN sprite at (vx, vy) with wrap-around origin and clipping at
// the right/bottom edge; VF = 1 on any collision.
func draw(m *Machine, vx, vy uint8, rows int) {
	x0 := int(vx) % 64
	y0 := int(vy) % 32
	m.V[0xF] = 0
	for r := 0; r < rows; r++ {
		yy := y0 + r
		if yy >= 32 {
			break
		}
		b := uint64(m.Mem[(int(m.I)+r)&0xFFF])
		// sprite byte at columns x0..x0+7; column 0 is the MSB of the row word
		var mask uint64
		if x0 <= 56 {
			mask = b << uint(56-x0)
		} else {
			mask = b >> uint(x0-56) // clipped at the right edge
		}
		if m.FB[yy]&mask != 0 {
			m.V[0xF] = 1
			m.Hits++
		}
		m.FB[yy] ^= mask
	}
	m.Draws++
}

// ---- Render -------------------------------------------------------------

// Render paths:
//
//	""            index + machine list
//	"svg/<addr>"  display path (a): markdown image with an SVG data: URI
//	"blk/<addr>"  display path (b): Unicode half-blocks in a code block
func Render(path string) string {
	parts := strings.SplitN(path, "/", 2)
	if len(parts) == 2 && (parts[0] == "svg" || parts[0] == "blk") {
		v, ok := machines.Get(parts[1]).(*Machine)
		if !ok || v == nil {
			return "# no machine at " + parts[1]
		}
		var out strings.Builder
		out.WriteString("# Day-0 stub, display path " + parts[0] + "\n\n")
		if parts[0] == "svg" {
			out.WriteString(svgFrame(v))
		} else {
			out.WriteString(blockFrame(v))
		}
		out.WriteString("\n\ncycles " + strconv.FormatUint(v.Cycles, 10) +
			" · draws " + strconv.FormatUint(v.Draws, 10) +
			" · PC 0x" + strconv.FormatUint(uint64(v.PC), 16) + "\n\n")
		out.WriteString(keypad())
		return out.String()
	}
	var out strings.Builder
	out.WriteString("# Day-0 stub\n\n[New](" + txlink.Call("New") + ")\n\n")
	machines.Iterate("", "", func(k string, _ any) bool {
		out.WriteString("- " + k + ": [svg](:svg/" + k + ") · [blocks](:blk/" + k + ")\n")
		return false
	})
	return out.String()
}

func keypad() string {
	// CHIP-8 COSMAC layout: 1 2 3 C / 4 5 6 D / 7 8 9 E / A 0 B F
	rows := [][]int{{1, 2, 3, 12}, {4, 5, 6, 13}, {7, 8, 9, 14}, {10, 0, 11, 15}}
	var out strings.Builder
	for _, row := range rows {
		for j, k := range row {
			if j > 0 {
				out.WriteString(" ")
			}
			out.WriteString("[" + strings.ToUpper(strconv.FormatInt(int64(k), 16)) + "](" +
				txlink.Call("Press", "key", strconv.Itoa(k), "cycles", "100") + ")")
		}
		out.WriteString("\n\n")
	}
	return out.String()
}

func pixel(m *Machine, x, y int) bool {
	return m.FB[y]&(uint64(1)<<uint(63-x)) != 0
}

// svgFrame emits one <path> of 1x1 unit squares (run-length merged per row),
// base64-encoded into a data: URI inside a markdown image.
func svgFrame(m *Machine) string {
	var p strings.Builder
	for y := 0; y < 32; y++ {
		x := 0
		for x < 64 {
			if !pixel(m, x, y) {
				x++
				continue
			}
			s := x
			for x < 64 && pixel(m, x, y) {
				x++
			}
			p.WriteString("M" + strconv.Itoa(s) + " " + strconv.Itoa(y) + "h" + strconv.Itoa(x-s) + "v1h-" + strconv.Itoa(x-s) + "z")
		}
	}
	svg := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 64 32' width='640' height='320' shape-rendering='crispEdges'>" +
		"<rect width='64' height='32' fill='#10140f'/><path fill='#9cff57' d='" + p.String() + "'/></svg>"
	// gnoweb drops a percent-encoded SVG data: URI (src="") but keeps the
	// ;base64 form — measured on Day 0, see evidence/day0/README.md.
	return "![frame](data:image/svg+xml;base64," + base64.StdEncoding.EncodeToString([]byte(svg)) + ")"
}

// blockFrame packs two pixel rows per text line with ▀ ▄ █ and spaces.
func blockFrame(m *Machine) string {
	var out strings.Builder
	out.WriteString("```\n")
	for y := 0; y < 32; y += 2 {
		for x := 0; x < 64; x++ {
			top, bot := pixel(m, x, y), pixel(m, x, y+1)
			switch {
			case top && bot:
				out.WriteString("█")
			case top:
				out.WriteString("▀")
			case bot:
				out.WriteString("▄")
			default:
				out.WriteString(" ")
			}
		}
		out.WriteString("\n")
	}
	out.WriteString("```")
	return out.String()
}
