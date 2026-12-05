// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_wall

// The positions wall (A23: the 4 most recently touched machines, move-to-front,
// one entry per machine, reviewed ROMs only) and the read-only key preview
// (A25: a copy of the machine runs inside Render; nothing is stored).
package z_wall

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"

	crowdpad "gno.land/r/nym-crowdpad001/crowdpad/v1"
)

var (
	alice = testutils.TestAddress("alice")
	bob   = testutils.TestAddress("bob")
)

const mazeHex = "00e0a35e603c611cd014660067006a6322b42324fe0a886089704e0279ff4e0879014e0478ff4e067801222e12146f0f8f854f0000ee6f078f954f0000ee80808063819081738011400000ee8c808d902312f065617f8012400100ee8b0023248680879023243a007aff4b02133a227200ee63034e0212984e0812988c604e047cff4e067c018d707dff22d87d0173ff43001296128a00ee8d704e027dff4e087d018c607cff22d87c0173ff430012b212a600ee8d707dff62038c607cff630322d87c0173ff430012cc12c07d0172ff420012d612ba00ee6f0f8fc54f0000ee6f078fd54f0000ee2312f06561808102310000ee618080112312f055308100ee80c0800e800e81d0811e811ea364d01400eea36b81d0811e811e811e811e81c4f11e00ee8060800e800e70018170811e811e7101a362d01200ee00e0a35e601e6107d014a368fa33f265631b640ef129d3457305f229d34581a06001135c60909060c0c0f0f0f0f00000000000000100000000000100000000000001010001000101010001000101010100000000000001000000010000000001000001010101010001010101010100010000000000000000010000000000000000010101010101000100010100010101000000000000010000000100000000010000010101000000010000000101000102"

// A finished-at-boot ROM (V0 = 1, jump to itself): a stopped machine.
const stopHex = "60011202"

func fails(f func()) string {
	{
		r := revive(f)
		if r == nil {
			{
				return "no panic"
			}
		}
		return r.(string)
	}
}

// wall returns the machine ids on the home page's positions wall, left to right.
func wall() string {
	home := crowdpad.Render("")
	_, after, _ := strings.Cut(home, "## Positions wall")
	before, _, _ := strings.Cut(after, "\n## ")
	const marker = "](/r/nym-crowdpad001/crowdpad/v1:m/"
	out := ""
	rest := before
	for {
		k := strings.Index(rest, marker)
		if k < 0 {
			break
		}
		rest = rest[k+len(marker):]
		out += rest[:1] + " "
	}
	return strings.TrimSpace(out)
}

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	maze := crowdpad.Upload(cross(cur), "Maze Walker", "test", "CC0-1.0", "vip", "2:^ 4:< 6:> 8:v", mazeHex)
	stop := crowdpad.Upload(cross(cur), "Stopper", "test", "CC0-1.0", "vip", "", "60011202")
	println("empty wall:", strings.Contains(crowdpad.Render(""), "No machine yet"))

	testing.SetRealm(testing.NewUserRealm(alice))
	a := crowdpad.New(cross(cur), maze)
	b := crowdpad.New(cross(cur), maze)
	testing.SetRealm(testing.NewUserRealm(bob))
	c := crowdpad.New(cross(cur), maze)
	println("order after 3 New:", wall())
	testing.SetRealm(testing.NewUserRealm(alice))
	crowdpad.Press(cross(cur), a, 6, crowdpad.DefaultCycles())
	println("press moves a to the front:", wall())
	crowdpad.Press(cross(cur), a, 6, crowdpad.DefaultCycles())
	println("one entry per machine:", wall())
	d := crowdpad.New(cross(cur), maze)
	testing.SetRealm(testing.NewUserRealm(bob))
	e := crowdpad.Fork(cross(cur), a, "")
	println("capped at 4:", wall(), "(ids", a, b, c, d, e, ")")

	// Unreviewed ROMs never reach the wall.
	testing.SetRealm(testing.NewUserRealm(bob))
	u := crowdpad.Upload(cross(cur), "Mine", "bob", "CC0-1.0", "vip", "", "60021202")
	_ = u
	// Hiding a ROM removes its machines from the wall.
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	crowdpad.Hide(cross(cur), maze, true)
	println("hidden ROM, wall:", strings.Contains(crowdpad.Render(""), "No machine yet"))
	crowdpad.Hide(cross(cur), maze, false)

	// Preview: shows the frame a key would make; stores nothing.
	testing.SetRealm(testing.NewUserRealm(alice))
	hash := crowdpad.FrameHash(a)
	p := crowdpad.Render("m/" + a + "?preview=6")
	println("preview labelled:", strings.Contains(p, "computed by this node's VM, not a transaction"), strings.Contains(p, "If you press 6"))
	println("preview changed nothing:", crowdpad.FrameHash(a) == hash, strings.Contains(crowdpad.Render("m/"+a), "2 moves"), strings.Contains(p, "2 moves"))
	println("bad key:", strings.Contains(crowdpad.Render("m/"+a+"?preview=16"), "must be 0-15"), strings.Contains(crowdpad.Render("m/"+a+"?preview=x"), "must be 0-15"))
	println("preview keypad:", strings.Count(p, "m/"+a+"?preview="))
	println("no preview param:", !strings.Contains(crowdpad.Render("m/"+a), "If you press"))
	// A stopped machine: no preview keypad.
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	s := crowdpad.New(cross(cur), stop)
	sp := crowdpad.Render("m/" + s + "?preview=3")
	println("stopped:", strings.Contains(sp, "HALTED"), strings.Contains(sp, "no key changes it"), !strings.Contains(sp, "If you press"))

	// --- more rules ---
	// An unreviewed ROM's machine (its uploader's) never reaches the wall; Run and Reset move a machine to the front.
	testing.SetRealm(testing.NewUserRealm(bob))
	um := crowdpad.New(cross(cur), u)
	println("unreviewed machine off the wall:", !strings.Contains(wall(), um), wall())
	testing.SetRealm(testing.NewUserRealm(alice))
	crowdpad.Run(cross(cur), b, 50)
	println("run moves b to the front:", wall())
	crowdpad.Reset(cross(cur), d, "")
	println("reset moves d to the front:", wall())

	// Preview branches: a key the Maze Walker ignores at the start shows the same frame; a move key shows a new one;
	// absurd numbers are refused.
	pm := crowdpad.Render("m/" + a + "?preview=5")
	pw := crowdpad.Render("m/" + a + "?preview=8")
	println("preview same frame:", strings.Contains(pm, "Same frame") || strings.Contains(pw, "Same frame"),
		"after-press frame:", strings.Contains(pm, "after the press") || strings.Contains(pw, "after the press"))
	println("preview huge:", strings.Contains(crowdpad.Render("m/"+a+"?preview=99999999999"), "must be 0-15"))

	// A preview chain: each preview link adds a key (up to 4); the sequence runs on one copy; nothing is stored.
	h := crowdpad.FrameHash(a)
	pc := crowdpad.Render("m/" + a + "?preview=6,6")
	println("chain:", strings.Contains(pc, "If you press 6 → 6"), strings.Contains(pc, "m/"+a+"?preview=6,6,2)"), strings.Contains(pc, "Start over"), crowdpad.FrameHash(a) == h)
	println("chain escaped comma:", strings.Contains(crowdpad.Render("m/"+a+"?preview=6%2C6"), "If you press 6 → 6"))
	p4 := crowdpad.Render("m/" + a + "?preview=6,6,6,6")
	println("chain full:", strings.Contains(p4, "The chain is full: the keys below start a new one."), !strings.Contains(pc, "The chain is full"))
	println("chain of 4:", strings.Contains(p4, "If you press 6 → 6 → 6 → 6"), "links extending it:", strings.Count(p4, "?preview=6,6,6,6,"), "keypad:", strings.Count(p4, "m/"+a+"?preview="))
	println("chain refused:", strings.Contains(crowdpad.Render("m/"+a+"?preview=1,2,3,4,5"), "must be 0-15"), strings.Contains(crowdpad.Render("m/"+a+"?preview=1,,2"), "must be 0-15"), strings.Contains(crowdpad.Render("m/"+a+"?preview=1,16"), "must be 0-15"))

	// Presses on an unreviewed ROM's machine (any number) never move the wall; it remembers more machines than it
	// shows, so hiding the ROM of the 4 shown leaves the next listed machine on it.
	testing.SetRealm(testing.NewUserRealm(bob))
	wu := crowdpad.Upload(cross(cur), "Waiter", "bob", "CC0-1.0", "vip", "", "f00a1200") // waits for a key, forever
	wm := crowdpad.New(cross(cur), wu)
	for i := 0; i < 4; i++ {
		crowdpad.Press(cross(cur), wm, 5, 10)
	}
	println("unreviewed presses keep the wall:", wall())
	testing.SetRealm(testing.NewUserRealm(alice))
	crowdpad.Press(cross(cur), a, 5, 10)
	crowdpad.Press(cross(cur), b, 5, 10)
	crowdpad.Press(cross(cur), d, 5, 10)
	testing.SetRealm(testing.NewUserRealm(bob))
	crowdpad.Press(cross(cur), c, 5, 10)
	println("four maze machines in front:", wall())
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	crowdpad.Hide(cross(cur), maze, true)
	println("hide them, the next one shows:", wall())
	println("wall fork warning:", strings.Contains(crowdpad.Render(""), "**Signing with gnokey?** A Fork button opens gnoweb's call page"))
	crowdpad.Hide(cross(cur), maze, false)
}

// Output:
// empty wall: true
// order after 3 New: 3 2 1
// press moves a to the front: 1 3 2
// one entry per machine: 1 3 2
// capped at 4: 5 4 1 3 (ids 1 2 3 4 5 )
// hidden ROM, wall: true
// preview labelled: true true
// preview changed nothing: true true true
// bad key: true true
// preview keypad: 16
// no preview param: true
// stopped: true true true
// unreviewed machine off the wall: true 6 5 4 1
// run moves b to the front: 2 6 5 4
// reset moves d to the front: 4 2 6 5
// preview same frame: true after-press frame: true
// preview huge: true
// chain: true true true true
// chain escaped comma: true
// chain full: true true
// chain of 4: true links extending it: 0 keypad: 16
// chain refused: true true true
// unreviewed presses keep the wall: 4 2 6 5
// four maze machines in front: 3 4 2 1
// hide them, the next one shows: 6
// wall fork warning: true
