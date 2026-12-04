// Oracle 1: third-party self-checking test ROMs.
//
// Each ROM below was written by someone else to test CHIP-8 interpreters and
// draws its own verdict (check marks, crosses, error codes) on the screen.
// The test runs the unmodified ROM on p/chip8 with the `vip` profile and
// compares our 64x32 framebuffer, pixel for pixel, with the expected-screen
// image the ROM's author published upstream (decoded from the PNG at test
// time, never re-drawn by us). No reference emulator written by us is
// involved. The ROM bytes and images live in third_party/ with their licences.
package conformance

import (
	"fmt"
	"image"
	"image/png"
	"os"
	"strings"
	"testing"

	"crowdpad.local/chip8"
)

// step is one part of a key script.
type step struct {
	hold   []uint8 // keys held down for the whole step via SetKey, released after
	press  int     // key for one Press(k, cycles) call; -1 = none
	cycles int64   // fuel for the step
	until  chip8.Status
}

// romCase is one row of the oracle-1 table.
type romCase struct {
	ID        string
	File      string // under third_party/
	Suite     string // upstream suite, licence, link
	Profile   string
	Poke1FF   byte // Timendus' documented automation hook: menu choice at 0x1FF
	Script    []step
	Want      string // upstream expected-screen image, under third_party/
	OnLighter bool   // lit CHIP-8 pixels are the lighter of the image's two colours
	Note      string
}

const (
	timendus = "Timendus chip8-test-suite v4.3 @ 29996e2 · GPL-3.0 · github.com/Timendus/chip8-test-suite"
	corax    = "corax89 chip8-test-rom @ 6a2cc38 · MIT · github.com/corax89/chip8-test-rom"
)

// runUntilHalt runs with no key held until the ROM parks itself on a
// jump-to-self (Halted), the way every one of these ROMs ends.
func runUntilHalt(budget int64) []step {
	return []step{{press: -1, cycles: budget, until: chip8.Halted}}
}

var oracle1 = []romCase{
	{ID: "T1", File: "timendus/1-chip8-logo.ch8", Suite: timendus, Profile: "vip",
		Script: runUntilHalt(10_000), Want: "timendus/pictures/chip-8-logo.png", OnLighter: true,
		Note: "splash screen; upstream: ends in an endless loop after 39 instructions"},
	{ID: "T2", File: "timendus/2-ibm-logo.ch8", Suite: timendus, Profile: "vip",
		Script: runUntilHalt(10_000), Want: "timendus/pictures/ibm-logo.png", OnLighter: true,
		Note: "00E0, 6XNN, ANNN, 7XNN, DXYN, 1NNN"},
	{ID: "T3", File: "timendus/3-corax+.ch8", Suite: timendus, Profile: "vip",
		Script: runUntilHalt(100_000), Want: "timendus/pictures/corax+.png", OnLighter: true,
		Note: "opcode self-check, every tile must read as a check mark"},
	{ID: "T4", File: "timendus/4-flags.ch8", Suite: timendus, Profile: "vip",
		Script: runUntilHalt(100_000), Want: "timendus/pictures/flags.png", OnLighter: true,
		Note: "VF carry/borrow/shift-out for 8XY1-8XYE and 7XNN, incl. VF as an operand"},
	{ID: "T5", File: "timendus/5-quirks.ch8", Suite: timendus, Profile: "vip", Poke1FF: 1,
		Script: []step{{press: -1, cycles: 2_000_000, until: chip8.WaitingKey}}, Want: "timendus/pictures/quirks.png", OnLighter: true,
		Note: "platform 1 (CHIP-8) selected through 0x1FF; checks VF reset, memory, display wait, clipping, shifting, jumping"},
	{ID: "T6a", File: "timendus/6-keypad.ch8", Suite: timendus, Profile: "vip", Poke1FF: 1,
		Script: []step{{hold: []uint8{1, 6}, press: -1, cycles: 50_000}}, Want: "timendus/pictures/keypad-down.png", OnLighter: true,
		Note: "EX9E with keys 1 and 6 held (upstream image: 'pressing keys 1 and 6')"},
	{ID: "T6b", File: "timendus/6-keypad.ch8", Suite: timendus, Profile: "vip", Poke1FF: 2,
		Script: []step{{hold: []uint8{1, 6}, press: -1, cycles: 50_000}}, Want: "timendus/pictures/keypad-up.png", OnLighter: true,
		Note: "EXA1 with keys 1 and 6 held (upstream image: 'pressing keys 1 and 6')"},
	{ID: "T6c", File: "timendus/6-keypad.ch8", Suite: timendus, Profile: "vip", Poke1FF: 3,
		Script: []step{
			{press: -1, cycles: 50_000, until: chip8.WaitingKey}, // reach FX0A ("PRESS ANY KEY")
			{press: 5, cycles: 600},                              // one Press tx: down, held, released
			{press: -1, cycles: 600, until: chip8.WaitingKey},    // draws the verdict, waits again
		}, Want: "timendus/pictures/keypad-getkey.png", OnLighter: true,
		Note: "FX0A through Press: must halt, keep the delay timer running, and wait for release"},
	{ID: "C1", File: "corax89/test_opcode.ch8", Suite: corax, Profile: "vip",
		Script: runUntilHalt(100_000), Want: "corax89/test_rom.png", OnLighter: false,
		Note: "original corax89 ROM; its README image is drawn dark-on-light"},
}

type o1Result struct {
	romCase
	Cycles     int64
	State      string
	Mismatch   int
	FrameHash  string
	WantHash   string
	Pass       bool
	Ours, Exp  [chip8.Height]uint64
	ScaleNote  string
}

var o1Results []o1Result

func loadROM(t *testing.T, rel string) []byte {
	t.Helper()
	b, err := os.ReadFile("third_party/" + rel)
	if err != nil {
		t.Fatal(err)
	}
	return b
}

func lum(c [3]uint32) uint32 { return (299*c[0] + 587*c[1] + 114*c[2]) / 1000 }

// expectedScreen decodes an upstream screenshot into a 64x32 bitmap. The
// image must be an exact integer scale of 64x32; each cell is read at its
// centre and classified by luminance against the midpoint of the image's
// darkest and lightest cell centres.
func expectedScreen(t *testing.T, rel string, onLighter bool) ([chip8.Height]uint64, string) {
	t.Helper()
	f, err := os.Open("third_party/" + rel)
	if err != nil {
		t.Fatal(err)
	}
	defer f.Close()
	img, err := png.Decode(f)
	if err != nil {
		t.Fatal(err)
	}
	b := img.Bounds()
	if b.Dx()%chip8.Width != 0 || b.Dy()%chip8.Height != 0 || b.Dx()/chip8.Width != b.Dy()/chip8.Height {
		t.Fatalf("%s: %dx%d is not an integer scale of 64x32", rel, b.Dx(), b.Dy())
	}
	s := b.Dx() / chip8.Width
	var ls [chip8.Height][chip8.Width]uint32
	lo, hi := ^uint32(0), uint32(0)
	for y := 0; y < chip8.Height; y++ {
		for x := 0; x < chip8.Width; x++ {
			ls[y][x] = cellLum(img, b, x*s+s/2, y*s+s/2)
			lo, hi = min(lo, ls[y][x]), max(hi, ls[y][x])
		}
	}
	mid := (lo + hi) / 2
	var fb [chip8.Height]uint64
	for y := 0; y < chip8.Height; y++ {
		for x := 0; x < chip8.Width; x++ {
			if (ls[y][x] > mid) == onLighter {
				fb[y] |= 1 << (63 - uint(x))
			}
		}
	}
	return fb, fmt.Sprintf("%dx%d = %dx scale", b.Dx(), b.Dy(), s)
}

func cellLum(img image.Image, b image.Rectangle, x, y int) uint32 {
	r, g, bl, _ := img.At(b.Min.X+x, b.Min.Y+y).RGBA()
	return lum([3]uint32{r >> 8, g >> 8, bl >> 8})
}

func runCase(t *testing.T, c romCase) (*chip8.Machine, int64, chip8.Status) {
	t.Helper()
	q, err := chip8.Profile(c.Profile)
	if err != nil {
		t.Fatal(err)
	}
	rom := loadROM(t, c.File)
	m, err := chip8.New(rom, q, chip8.RomSeed(rom))
	if err != nil {
		t.Fatal(err)
	}
	if c.Poke1FF != 0 {
		m.Mem[0x1FF] = c.Poke1FF
	}
	var total int64
	st := chip8.Running
	for i, s := range c.Script {
		var used int64
		switch {
		case s.press >= 0:
			used, st = m.Press(uint8(s.press), s.cycles)
		default:
			for _, k := range s.hold {
				m.SetKey(k, true)
			}
			used, st = m.Step(s.cycles)
			for _, k := range s.hold {
				m.SetKey(k, false)
			}
		}
		total += used
		if s.until != 0 && st != s.until {
			t.Errorf("%s step %d: ended %s after %d cycles, want %s", c.ID, i, st, used, s.until)
		}
		if st == chip8.Trapped {
			t.Errorf("%s: trapped at %s: %s", c.ID, chip8.Hex4(m.FaultPC), m.Fault)
			break
		}
	}
	return m, total, st
}

func TestOracle1(t *testing.T) {
	for _, c := range oracle1 {
		t.Run(c.ID, func(t *testing.T) {
			m, cycles, st := runCase(t, c)
			want, scale := expectedScreen(t, c.Want, c.OnLighter)
			mis := 0
			for y := 0; y < chip8.Height; y++ {
				d := m.FB[y] ^ want[y]
				for ; d != 0; d &= d - 1 {
					mis++
				}
			}
			r := o1Result{romCase: c, Cycles: cycles, State: st.String(), Mismatch: mis,
				FrameHash: m.FrameHash(), WantHash: chip8.FrameHash(want), Pass: mis == 0,
				Ours: m.FB, Exp: want, ScaleNote: scale}
			o1Results = append(o1Results, r)
			if mis != 0 {
				t.Errorf("%s: %d of 2048 pixels differ from upstream %s after %d cycles (%s)\n%s",
					c.ID, mis, c.Want, cycles, st, sideBySide(m.FB, want))
			}
		})
	}
}

// sideBySide prints ours | expected: '#' lit, '.' dark, 'X'/'o' lit/dark where the two differ.
func sideBySide(ours, exp [chip8.Height]uint64) string {
	var b strings.Builder
	b.WriteString("ours" + strings.Repeat(" ", 61) + "upstream\n")
	for y := 0; y < chip8.Height; y++ {
		for _, fb := range [][chip8.Height]uint64{ours, exp} {
			for x := 0; x < chip8.Width; x++ {
				bit := uint64(1) << (63 - uint(x))
				switch {
				case (ours[y]^exp[y])&bit != 0 && fb[y]&bit != 0:
					b.WriteByte('X') // lit here, dark in the other
				case (ours[y]^exp[y])&bit != 0:
					b.WriteByte('o') // dark here, lit in the other
				case fb[y]&bit != 0:
					b.WriteByte('#')
				default:
					b.WriteByte('.')
				}
			}
			b.WriteByte(' ')
		}
		b.WriteByte('\n')
	}
	return b.String()
}
