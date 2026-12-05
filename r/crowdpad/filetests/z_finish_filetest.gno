// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_finish

// Finishes: a ROM that finishes inside its boot batch scores on
// New; a finish on an unreviewed ROM is recorded and its board shows once
// the admin reviews the ROM; the machine page says "on the board" only when
// the entry is on it.
package z_finish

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

// V0 = 1, V1 = 7, jump to itself: finishes in 3 cycles, during boot.
const quick7 = "600161071204"

// The same with V1 = 9.
const quick9 = "600161091204"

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

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	r7 := crowdpad.Upload(cross(cur), "Quick", "team", "CC0-1.0", "vip", "", quick7)

	// A boot finish scores, with 0 moves, for the address that sent New.
	testing.SetRealm(testing.NewUserRealm(alice))
	a := crowdpad.New(cross(cur), r7)
	println(strings.HasPrefix(crowdpad.Scoreboard(r7), "1 "+alice.String()+" 7 0 "+a))
	page := crowdpad.Render("m/" + a)
	println(strings.Contains(page, "That score is on the ROM's board."))
	// Halted: no keypad, no Run, no custom press; Reset is offered.
	println(strings.Contains(page, "func=Press"), strings.Contains(page, `exec="Press"`), strings.Contains(page, "func=Run"), strings.Contains(page, `label="Reset"`))

	// A second finish by the same address with the same score is recorded
	// once per machine but does not replace the board entry.
	a2 := crowdpad.New(cross(cur), r7)
	println(len(strings.Split(strings.TrimSpace(crowdpad.Scoreboard(r7)), "\n")))
	println(strings.Contains(crowdpad.Render("m/"+a2), "is not in the board's top 10"))

	// Unreviewed: bob uploads and finishes his own ROM; the board stays hidden.
	testing.SetRealm(testing.NewUserRealm(bob))
	r9 := crowdpad.Upload(cross(cur), "Quick nine", "bob", "MIT", "vip", "", quick9)
	b := crowdpad.New(cross(cur), r9)
	println(crowdpad.Scoreboard(r9) == "")
	println(strings.Contains(crowdpad.Render("m/"+b), "the ROM's board shows once the admin reviews the ROM"))
	println(strings.Contains(crowdpad.Render("rom/"+r9), "the board shows once the admin reviews the ROM"))

	// The admin reviews it: the recorded finish appears.
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	crowdpad.Hide(cross(cur), r9, false)
	println(strings.HasPrefix(crowdpad.Scoreboard(r9), "1 "+bob.String()+" 9 0 "+b))
	println(strings.Contains(crowdpad.Render("m/"+b), "That score is on the ROM's board."))

	// Team keys: the admin marks bob as a team key; his entry is labelled.
	bobTag := bob.String()[len(bob.String())-4:] + "` (team)"
	println(crowdpad.IsTeam(crowdpad.Admin()), crowdpad.IsTeam(bob), strings.Contains(crowdpad.Render("rom/"+r9), bobTag))
	crowdpad.SetTeam(cross(cur), bob, true)
	println(crowdpad.IsTeam(bob), strings.Contains(crowdpad.Render("rom/"+r9), bobTag))
	testing.SetRealm(testing.NewUserRealm(bob))
	println(fails(func() { crowdpad.SetTeam(cross(cur), alice, true) }))

	// Team rows go after every outside player and carry no rank: alice ties bob's 9 in 0 moves and is #1.
	testing.SetRealm(testing.NewUserRealm(alice))
	crowdpad.New(cross(cur), r9)
	sb, rr := crowdpad.Scoreboard(r9), crowdpad.Render("rom/"+r9)
	println("team after outside:", strings.HasPrefix(sb, "1 "+alice.String()+" 9 0 "), strings.Contains(sb, "\nteam "+bob.String()+" 9 0 "),
		strings.Contains(rr, "| – | `"), strings.Index(rr, "| 1 | ") < strings.Index(rr, bobTag), strings.Contains(rr, "listed after every outside player and not ranked"))
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))

	// Hidden again: the board is hidden, the entry kept. Unknown or non-canonical ids read as an empty board.
	crowdpad.Hide(cross(cur), r9, true)
	println(crowdpad.Scoreboard(r9) == "", crowdpad.Scoreboard("999") == "", crowdpad.Scoreboard("0"+r7) == "")

	// A machine reset to another ROM no longer shows its finish: the row keeps the score and moves, marked (replayed),
	// with no link; Scoreboard keeps its five fields.
	w := crowdpad.Upload(cross(cur), "Waiter", "team", "CC0-1.0", "vip", "", "f00a1200")
	testing.SetRealm(testing.NewUserRealm(alice))
	println("live row linked:", strings.Contains(crowdpad.Render("rom/"+r7), "| 7 | 0 | ["+a+"]("))
	crowdpad.Reset(cross(cur), a, w)
	rp := crowdpad.Render("rom/" + r7)
	println("stopped page reset warning:", strings.Contains(page, "Keys do nothing until its owner resets it.\n"), strings.Count(page, "**Signing with gnokey?**") == 1)
	println("reset row:", strings.Contains(rp, "| 7 | 0 | "+a+" (replayed) |"), strings.HasPrefix(crowdpad.Scoreboard(r7), "1 "+alice.String()+" 7 0 "+a+"\n"))
}

// Output:
// true
// true
// false false false true
// 1
// true
// true
// true
// true
// true
// true
// true false false
// true true
// crowdpad: only the admin can call SetTeam
// team after outside: true true true true true
// true true true
// live row linked: true
// stopped page reset warning: true true
// reset row: true true
