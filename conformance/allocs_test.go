package conformance

import (
	"testing"

	"crowdpad.local/chip8"
)

// TestHotLoopAllocations pins "no hot-loop allocations" (P1d, gas page): once
// a machine is loaded, running cycles allocates nothing, for a pure-draw ROM
// (the costliest fuel unit), an ALU/jump loop and a key-wait loop, under both
// quirk profiles. Go-only: testing.AllocsPerRun does not exist in GnoVM.
func TestHotLoopAllocations(t *testing.T) {
	roms := map[string][]byte{
		// I = font, then forever: DXYN 15 rows at (V0, V0), next row set; wraps at the edges.
		"draw-wrap": {0xA0, 0x50, 0x70, 0x07, 0xD0, 0x0F, 0x12, 0x02},
		// V1 += V2; V1 ^= V3... (8124 8313 8432), then 4400 skips the next jump when V4 != 0;
		// both paths jump back to 0x204.
		"alu-loop": {0x61, 0x01, 0x62, 0x03, 0x81, 0x24, 0x83, 0x13, 0x84, 0x32, 0x44, 0x00, 0x12, 0x04, 0x12, 0x04},
		// wait for a key, then back to wait again.
		"key-wait": {0xF2, 0x0A, 0x12, 0x00},
	}
	for name, rom := range roms {
		for _, prof := range []string{"vip", "octo"} {
			q, err := chip8.Profile(prof)
			if err != nil {
				t.Fatal(err)
			}
			m, err := chip8.New(rom, q, 1)
			if err != nil {
				t.Fatal(err)
			}
			m.Run(100) // warm up
			c0 := m.Cycle
			n := testing.AllocsPerRun(50, func() { m.Run(1000) })
			if m.Cycle <= c0 || m.State != chip8.Running {
				t.Fatalf("%s/%s: the machine did not run (cycle %d -> %d, state %v)", name, prof, c0, m.Cycle, m.State)
			}
			if n != 0 {
				t.Errorf("%s/%s: %v allocations per Run(1000), want 0", name, prof, n)
			}
			t.Logf("%s/%s: %v allocations per Run(1000)", name, prof, n)
		}
	}
}
