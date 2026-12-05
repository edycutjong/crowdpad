package conformance

import (
	"fmt"
	"os"
	"path/filepath"
	"testing"

	"crowdpad.local/chip8"
)

// TestMazeWalkerSolution finds the shortest route through Maze Walker by
// breadth-first search over machine states (one Press of 300 cycles per key,
// exactly what the keypad links send), checks the finish convention the realm
// scores (Halted, V0 = 1, score V1 = 99 - steps), and writes the key sequence
// to evidence/p1d/maze-solution.txt. The realm's score board test and the
// gnodev rehearsal replay this sequence.
func TestMazeWalkerSolution(t *testing.T) {
	rom, err := os.ReadFile("../roms/maze.ch8")
	if err != nil {
		t.Fatal(err)
	}
	q, _ := chip8.Profile("vip")
	m0, err := chip8.New(rom, q, chip8.RomSeed(rom))
	if err != nil {
		t.Fatal(err)
	}
	m0.Run(300) // boot, as the realm's New does
	type node struct {
		m    chip8.Machine
		keys []int
	}
	type pos struct{ x, y uint8 }
	seen := map[pos]bool{{m0.V[6], m0.V[7]}: true}
	queue := []node{{m: m0.Fork()}}
	for len(queue) > 0 {
		cur := queue[0]
		queue = queue[1:]
		for _, k := range []int{6, 8, 2, 4} {
			m := cur.m.Fork()
			m.Press(uint8(k), 300)
			p := pos{m.V[6], m.V[7]}
			keys := append(append([]int(nil), cur.keys...), k)
			if m.State == chip8.Halted {
				if m.V[0] != 1 {
					t.Fatalf("halted with V0=%d, want the finish convention V0=1", m.V[0])
				}
				if int(m.V[1]) != 99-len(keys) {
					t.Fatalf("score V1=%d after %d steps, want %d", m.V[1], len(keys), 99-len(keys))
				}
				s := fmt.Sprintf("steps %d score %d keys", len(keys), m.V[1])
				for _, k := range keys {
					s += fmt.Sprintf(" %d", k)
				}
				t.Log(s)
				dir := filepath.Join("..", "evidence", "p1d")
				_ = os.MkdirAll(dir, 0o755)
				if err := os.WriteFile(filepath.Join(dir, "maze-solution.txt"), []byte(s+"\n"), 0o644); err != nil {
					t.Fatal(err)
				}
				return
			}
			if m.State == chip8.Trapped || seen[p] {
				continue
			}
			seen[p] = true
			queue = append(queue, node{m: m.Fork(), keys: keys})
		}
	}
	t.Fatal("no route found")
}
