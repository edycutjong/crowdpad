// ROMs 1-2: Crowdpad's own ROMs (CC0-1.0), roms/title.8o and roms/maze.8o,
// assembled by scripts/roms.sh with Octo's node CLI. Acceptance checks: the
// title card changes the screen on every press; Maze Walker is playable with
// 2/4/6/8 and finishes with the score-board convention (V0 = 1, V1 = score,
// jump to self).
package conformance

import (
	"math/rand"
	"os"
	"testing"

	"crowdpad.local/chip8"
)

// cycleBudget is the per-transaction cycle estimate in evidence/p1a:
// min(600, (50 M gas - intercept) / costliest per-fuel gas).
// Every press of ROMs 1-2 must finish its work inside it.
const cycleBudget = 340

func ownROM(t *testing.T, name string) []byte {
	t.Helper()
	b, err := os.ReadFile("../roms/" + name)
	if err != nil {
		t.Fatalf("%v (run scripts/roms.sh)", err)
	}
	return b
}

// minCycles finds the smallest n for which act(fork, n) leaves the fork
// waiting on FX0A (or halted): the work one transaction must cover.
func minCycles(m *chip8.Machine, act func(*chip8.Machine, int64) chip8.Status) int64 {
	lo, hi := int64(0), int64(20000)
	done := func(n int64) bool {
		f := m.Fork()
		st := act(&f, n)
		return st == chip8.Halted || st == chip8.WaitingKey && f.Wait >= 0
	}
	if !done(hi) {
		return -1
	}
	for lo < hi {
		mid := (lo + hi) / 2
		if done(mid) {
			hi = mid
		} else {
			lo = mid + 1
		}
	}
	return hi
}

func boot(t *testing.T, rom []byte, prof string) (*chip8.Machine, int64) {
	t.Helper()
	q, _ := chip8.Profile(prof)
	m, err := chip8.New(rom, q, chip8.RomSeed(rom))
	if err != nil {
		t.Fatal(err)
	}
	need := minCycles(m, func(f *chip8.Machine, n int64) chip8.Status { _, st := f.Run(n); return st })
	if _, st := m.Run(600); st != chip8.WaitingKey {
		t.Fatalf("boot did not reach the key wait in 600 cycles: %s", st)
	}
	return m, need
}

func press(m *chip8.Machine, k uint8) (int64, chip8.Status) {
	need := minCycles(m, func(f *chip8.Machine, n int64) chip8.Status { _, st := f.Press(k, n); return st })
	_, st := m.Press(k, 600)
	return need, st
}

type romRun struct {
	ROM, Profile  string
	Bytes         int
	BootCycles    int64
	MaxPress      int64
	Presses       int
	Keys          []int // ints, not []uint8: encoding/json writes []uint8 as base64
	Hashes        []string
	FinalV0       int
	FinalV1       int
	FinalState    string
	ShortestSteps int
}

var romRuns []romRun

func TestTitleROM(t *testing.T) {
	rom := ownROM(t, "title.ch8")
	for _, prof := range chip8.Profiles() {
		t.Run(prof, func(t *testing.T) {
			m, bootNeed := boot(t, rom, prof)
			run := romRun{ROM: "title.ch8", Profile: prof, Bytes: len(rom), BootCycles: bootNeed}
			// 16 consecutive presses, every key once, then 0 and 5 again:
			// from the 11th press on, each new member replaces the oldest.
			keys := []uint8{1, 2, 3, 0xC, 4, 5, 6, 0xD, 7, 8, 9, 0xE, 0xA, 0, 0xB, 0xF, 0, 5}
			prev := m.FrameHash()
			for i, k := range keys {
				need, st := press(m, k)
				h := m.FrameHash()
				if st != chip8.WaitingKey {
					t.Fatalf("press %d (key %X): %s", i+1, k, st)
				}
				if h == prev {
					t.Errorf("press %d (key %X) left the screen unchanged", i+1, k)
				}
				if int(m.V[5]) != i+1 {
					t.Errorf("press %d: count v5 = %d", i+1, m.V[5])
				}
				if need > run.MaxPress {
					run.MaxPress = need
				}
				run.Keys = append(run.Keys, int(k))
				run.Hashes = append(run.Hashes, h)
				prev = h
			}
			run.Presses = len(keys)
			run.FinalState = "waiting for the next key"
			if run.MaxPress > cycleBudget || bootNeed > cycleBudget {
				t.Errorf("title needs %d cycles per press, %d to boot; budget %d", run.MaxPress, bootNeed, cycleBudget)
			}
			romRuns = append(romRuns, run)
			t.Logf("title %s: %d B, boot %d cycles, max %d cycles per press over %d presses", prof, len(rom), bootNeed, run.MaxPress, len(keys))
		})
	}
	// every key changes at least one pixel from the booted screen
	m, _ := boot(t, rom, "vip")
	for k := uint8(0); k < 16; k++ {
		f := m.Fork()
		f.Press(k, 600)
		if f.FrameHash() == m.FrameHash() {
			t.Errorf("key %X changes nothing from the booted title", k)
		}
	}
}

// mazeGrid reads the 16x8 maze from the ROM's last 128 bytes.
func mazeGrid(t *testing.T, rom []byte) [8][16]byte {
	t.Helper()
	var g [8][16]byte
	d := rom[len(rom)-128:]
	for y := 0; y < 8; y++ {
		for x := 0; x < 16; x++ {
			g[y][x] = d[y*16+x]
			if g[y][x] > 2 {
				t.Fatalf("maze byte (%d,%d) = %d", x, y, g[y][x])
			}
		}
	}
	return g
}

// shortest is a BFS from (0,0) to the exit; it returns the key sequence.
func shortest(g [8][16]byte) []uint8 {
	type pt struct{ x, y int }
	moves := []struct {
		dx, dy int
		k      uint8
	}{{0, -1, 2}, {-1, 0, 4}, {1, 0, 6}, {0, 1, 8}}
	from := map[pt]pt{}
	key := map[pt]uint8{}
	q := []pt{{0, 0}}
	seen := map[pt]bool{{0, 0}: true}
	var exit *pt
	for len(q) > 0 && exit == nil {
		p := q[0]
		q = q[1:]
		for _, mv := range moves {
			n := pt{p.x + mv.dx, p.y + mv.dy}
			if n.x < 0 || n.x > 15 || n.y < 0 || n.y > 7 || seen[n] || g[n.y][n.x] == 1 {
				continue
			}
			seen[n], from[n], key[n] = true, p, mv.k
			if g[n.y][n.x] == 2 {
				exit = &n
				break
			}
			q = append(q, n)
		}
	}
	if exit == nil {
		return nil
	}
	var ks []uint8
	for p := *exit; p != (pt{0, 0}); p = from[p] {
		ks = append([]uint8{key[p]}, ks...)
	}
	return ks
}

func TestMazeROM(t *testing.T) {
	rom := ownROM(t, "maze.ch8")
	g := mazeGrid(t, rom)
	path := shortest(g)
	if path == nil {
		t.Fatal("maze has no route to the lantern")
	}
	for _, prof := range chip8.Profiles() {
		t.Run(prof, func(t *testing.T) {
			m, bootNeed := boot(t, rom, prof)
			run := romRun{ROM: "maze.ch8", Profile: prof, Bytes: len(rom), BootCycles: bootNeed, ShortestSteps: len(path)}
			// not steps: out of bounds (2, 4), a wall (8), not a move key (5)
			for _, k := range []uint8{2, 4, 8, 5} {
				before := m.FrameHash()
				v := m.V
				if _, st := press(m, k); st != chip8.WaitingKey || m.FrameHash() != before || m.V[0xA] != v[0xA] || m.V[6] != v[6] || m.V[7] != v[7] {
					t.Errorf("key %X at the start should change nothing: %s, steps %d", k, st, m.V[0xA])
				}
			}
			prev := m.FrameHash()
			for i, k := range path {
				need, st := press(m, k)
				h := m.FrameHash()
				if h == prev {
					t.Errorf("step %d (key %X) changed no pixel", i+1, k)
				}
				if need > run.MaxPress {
					run.MaxPress = need
				}
				want := chip8.WaitingKey
				if i == len(path)-1 {
					want = chip8.Halted
				}
				if st != want {
					t.Fatalf("step %d (key %X): %s, want %s", i+1, k, st, want)
				}
				run.Keys = append(run.Keys, int(k))
				run.Hashes = append(run.Hashes, h)
				prev = h
			}
			run.Presses = len(path)
			run.FinalV0, run.FinalV1, run.FinalState = int(m.V[0]), int(m.V[1]), m.State.String()
			if m.V[0] != 1 || int(m.V[1]) != 99-len(path) {
				t.Errorf("finish: V0 = %d, V1 = %d; want 1, %d", m.V[0], m.V[1], 99-len(path))
			}
			if run.MaxPress > cycleBudget || bootNeed > cycleBudget {
				t.Errorf("maze needs %d cycles per step, %d to boot; budget %d", run.MaxPress, bootNeed, cycleBudget)
			}
			romRuns = append(romRuns, run)
			t.Logf("maze %s: %d B, boot %d cycles, shortest route %d steps, max %d cycles per step, score %d", prof, len(rom), bootNeed, len(path), run.MaxPress, m.V[1])
		})
	}
}

// mazeScreen is the screen the rules predict: revealed walls as 4x4 blocks,
// the lantern ring at (60,28), the 2x2 player at (4px+1, 4py+1), XOR-drawn.
func mazeScreen(g [8][16]byte, seen *[8][16]bool, px, py int) [chip8.Height]uint64 {
	var fb [chip8.Height]uint64
	flip := func(x, y int) { fb[y] ^= 1 << (63 - uint(x)) }
	for cy := 0; cy < 8; cy++ {
		for cx := 0; cx < 16; cx++ {
			if seen[cy][cx] && g[cy][cx] == 1 {
				for d := 0; d < 16; d++ {
					flip(4*cx+d%4, 4*cy+d/4)
				}
			}
		}
	}
	for r, bits := range []byte{0x60, 0x90, 0x90, 0x60} {
		for b := 0; b < 4; b++ {
			if bits&(0x80>>b) != 0 {
				flip(60+b, 28+r)
			}
		}
	}
	for d := 0; d < 4; d++ {
		flip(4*px+1+d%2, 4*py+1+d/2)
	}
	return fb
}

// TestMazeRandomWalk plays 300 games against a plain model of the rules:
// position, walls, screen edges, the step counter and its floor at 0, the
// fog of war (every cell within one step of a visited cell is shown) and
// the finish. Each game is guided toward the lantern with its own
// probability (else a random key), so games finish with many different
// scores and some exhaust the counter. After every press the whole screen
// must equal the model's.
func TestMazeRandomWalk(t *testing.T) {
	rom := ownROM(t, "maze.ch8")
	g := mazeGrid(t, rom)
	// BFS distance to the lantern, for the guide
	var dist [8][16]int
	for y := range dist {
		for x := range dist[y] {
			dist[y][x] = -1
		}
	}
	type pt struct{ x, y int }
	q := []pt{{15, 7}}
	dist[7][15] = 0
	dirs := []struct {
		dx, dy int
		k      uint8
	}{{0, -1, 2}, {-1, 0, 4}, {1, 0, 6}, {0, 1, 8}}
	for len(q) > 0 {
		p := q[0]
		q = q[1:]
		for _, d := range dirs {
			n := pt{p.x + d.dx, p.y + d.dy}
			if n.x >= 0 && n.x < 16 && n.y >= 0 && n.y < 8 && g[n.y][n.x] != 1 && dist[n.y][n.x] < 0 {
				dist[n.y][n.x] = dist[p.y][p.x] + 1
				q = append(q, n)
			}
		}
	}
	r := rand.New(rand.NewSource(7))
	finished, floor := 0, 0
	scores := map[int]bool{}
	for _, prof := range chip8.Profiles() {
		booted, _ := boot(t, rom, prof)
		for game := 0; game < 150; game++ {
			m := booted.Fork()
			guide := []float64{0.95, 0.8, 0.6, 0.1, 0}[game%5]
			var seen [8][16]bool
			reveal := func(x, y int) {
				for dy := -1; dy <= 1; dy++ {
					for dx := -1; dx <= 1; dx++ {
						if x+dx >= 0 && x+dx < 16 && y+dy >= 0 && y+dy < 8 {
							seen[y+dy][x+dx] = true
						}
					}
				}
			}
			px, py, steps := 0, 0, 99
			reveal(0, 0)
			if m.FB != mazeScreen(g, &seen, px, py) {
				t.Fatalf("%s: booted screen differs from the model", prof)
			}
			for p := 0; p < 400; p++ {
				var k uint8
				if r.Float64() < guide {
					for _, d := range dirs {
						nx, ny := px+d.dx, py+d.dy
						if nx >= 0 && nx < 16 && ny >= 0 && ny < 8 && dist[ny][nx] >= 0 && dist[ny][nx] < dist[py][px] {
							k = d.k
						}
					}
				} else {
					k = uint8(r.Intn(16))
				}
				nx, ny := px, py
				switch k {
				case 2:
					ny--
				case 8:
					ny++
				case 4:
					nx--
				case 6:
					nx++
				}
				moved := (nx != px || ny != py) && nx >= 0 && nx < 16 && ny >= 0 && ny < 8 && g[ny][nx] != 1
				_, st := m.Press(k, 600)
				if moved {
					px, py = nx, ny
					if steps > 0 {
						steps--
					}
					reveal(px, py)
				}
				if int(m.V[6]) != px || int(m.V[7]) != py || int(m.V[0xA]) != steps {
					t.Fatalf("%s game %d press %d: ROM at (%d,%d) steps %d, model (%d,%d) steps %d", prof, game, p, m.V[6], m.V[7], m.V[0xA], px, py, steps)
				}
				if g[py][px] == 2 {
					if st != chip8.Halted || m.V[0] != 1 || int(m.V[1]) != steps {
						t.Fatalf("%s game %d: finish %s V0 %d V1 %d, want HALTED 1 %d", prof, game, st, m.V[0], m.V[1], steps)
					}
					finished++
					scores[steps] = true
					break
				}
				if st != chip8.WaitingKey {
					t.Fatalf("%s game %d press %d: %s", prof, game, p, st)
				}
				if m.FB != mazeScreen(g, &seen, px, py) {
					t.Fatalf("%s game %d press %d (key %X): screen differs from the model\n%s", prof, game, p, k, sideBySide(m.FB, mazeScreen(g, &seen, px, py)))
				}
				if steps == 0 && p > 0 {
					floor++
				}
			}
		}
	}
	if finished < 100 || len(scores) < 5 || floor == 0 {
		t.Errorf("weak walk: %d finishes, %d distinct scores, %d presses at the floor", finished, len(scores), floor)
	}
	t.Logf("300 games: %d reached the lantern with %d distinct scores; %d presses made at the step floor (0)", finished, len(scores), floor)
}
