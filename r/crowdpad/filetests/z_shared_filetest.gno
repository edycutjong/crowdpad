// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_shared

// The shared arcade (anyone presses, cooldown, no Run, reset only once
// stopped and only to its own ROM), the exhibit (admin-owned, fork-only) and
// the score board (finish = jump to itself with V0 = 1, score = V1, one entry
// per address, ties by moves).
package z_shared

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

// A test ROM: wait for a key (FX0A into V2), then V0 = 1, V1 = V2, and jump
// to itself. The score is the key you pressed.
//
//	0x200 F20A   0x202 6001   0x204 8120   0x206 1206
const arcadeHex = "f20a600181201206"

// A ROM that never finishes: wait for a key, jump back to wait again.
const loopHex = "f20a1200"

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
	rom := crowdpad.Upload(cross(cur), "Arcade", "test", "CC0-1.0", "vip", "", arcadeHex)
	loop := crowdpad.Upload(cross(cur), "Loop", "test", "CC0-1.0", "vip", "", loopHex)
	println("no shared yet:", crowdpad.SharedID() == "", crowdpad.Cooldown())
	println(fails(func() { crowdpad.Press(cross(cur), "9", 1, 100) }))

	// Only the admin sets the shared arcade, the cooldown and the exhibit.
	testing.SetRealm(testing.NewUserRealm(alice))
	println(fails(func() { crowdpad.SetShared(cross(cur), rom) }))
	println(fails(func() { crowdpad.SetCooldown(cross(cur), 5) }))
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	println(fails(func() { crowdpad.SetCooldown(cross(cur), 1001) }))
	println(fails(func() { crowdpad.SetShared(cross(cur), "99") }))
	sh := crowdpad.SetShared(cross(cur), loop)
	println("shared:", sh == crowdpad.SharedID(), crowdpad.SharedID())

	// Cooldown, on a ROM that keeps running: the panic names the blocks left.
	testing.SetRealm(testing.NewUserRealm(alice))
	crowdpad.Press(cross(cur), sh, 3, 100)
	println(fails(func() { crowdpad.Press(cross(cur), sh, 3, 100) }))
	testing.SkipHeights(1)
	println(fails(func() { crowdpad.Press(cross(cur), sh, 3, 100) }))
	testing.SkipHeights(1)
	crowdpad.Press(cross(cur), sh, 3, 100)
	println("moves:", strings.Contains(crowdpad.Render("m/"+sh), "2 moves"))
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	crowdpad.SetCooldown(cross(cur), 3)
	println("cooldown:", crowdpad.Cooldown())
	crowdpad.SetCooldown(cross(cur), 2)
	// Re-point the shared arcade to the finishing ROM: same id, history cleared.
	println("repointed:", crowdpad.SetShared(cross(cur), rom) == sh, strings.Contains(crowdpad.Render("m/"+sh), "0 moves"), crowdpad.Scoreboard(rom) == "")

	// The exhibit must be an admin-owned machine (never the shared arcade).
	team := crowdpad.New(cross(cur), rom)
	println(fails(func() { crowdpad.SetExhibit(cross(cur), sh) }))
	crowdpad.SetExhibit(cross(cur), team)
	println("exhibit:", crowdpad.ExhibitID() == team)

	testing.SkipHeights(5)
	// Anyone can press the shared arcade; nobody can Run, fork over or
	// press it beyond the batch cap.
	testing.SetRealm(testing.NewUserRealm(alice))
	println(fails(func() { crowdpad.Run(cross(cur), sh, 100) }))
	println(fails(func() { crowdpad.Press(cross(cur), sh, 3, crowdpad.DefaultCycles()+1) }))
	println(fails(func() { crowdpad.Fork(cross(cur), team, sh) }))
	println(fails(func() { crowdpad.Reset(cross(cur), sh, "") }))
	crowdpad.Press(cross(cur), sh, 3, 100)
	println(crowdpad.Scoreboard(rom) != "", strings.Contains(crowdpad.Scoreboard(rom), " 3 1 "+sh))
	// Cooldown: alice must wait; blocks pass; the machine is Halted now.
	println(fails(func() { crowdpad.Press(cross(cur), sh, 4, 100) }))
	testing.SkipHeights(2)
	println(fails(func() { crowdpad.Press(cross(cur), sh, 4, 100) }))

	// While it is stopped, the home block and the machine page put the Reset warning beside the Reset button.
	_, stoppedBlock, _ := strings.Cut(crowdpad.Render(""), "## The shared arcade")
	stoppedHome := strings.Contains(stoppedBlock, "**Signing with gnokey?** Reset opens gnoweb's call page")
	stoppedPage := strings.Contains(crowdpad.Render("m/"+sh), "(anyone can). **Signing with gnokey?** Reset opens gnoweb's call page")
	// Anyone resets a stopped shared arcade, only to its own ROM.
	testing.SetRealm(testing.NewUserRealm(bob))
	println(fails(func() { crowdpad.Reset(cross(cur), sh, loop) }))
	crowdpad.Reset(cross(cur), sh, "")
	crowdpad.Press(cross(cur), sh, 9, 100)
	board := crowdpad.Scoreboard(rom)
	println(strings.HasPrefix(board, "1 "+bob.String()+" 9 1 "), strings.Contains(board, "\n2 "+alice.String()+" 3 1 "))

	// Alice improves on her own fork lineage: forks the shared arcade after a
	// reset, presses 12; a worse later run (5) does not replace it.
	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SkipHeights(5)
	crowdpad.Reset(cross(cur), sh, "")
	f := crowdpad.Fork(cross(cur), sh, "")
	crowdpad.Press(cross(cur), f, 12, 100)
	println(strings.HasPrefix(crowdpad.Scoreboard(rom), "1 "+alice.String()+" 12 1 "), len(strings.Split(strings.TrimSpace(crowdpad.Scoreboard(rom)), "\n")))
	f2 := crowdpad.Fork(cross(cur), sh, "")
	crowdpad.Press(cross(cur), f2, 5, 100)
	println(len(strings.Split(strings.TrimSpace(crowdpad.Scoreboard(rom)), "\n")), strings.HasPrefix(crowdpad.Scoreboard(rom), "1 "+alice.String()+" 12 1 "))
	// A fork of a finished machine is Halted; pressing it reverts and changes nothing.
	f3 := crowdpad.Fork(cross(cur), f, "")
	before := crowdpad.Scoreboard(rom)
	println(fails(func() { crowdpad.Press(cross(cur), f3, 15, 100) }))
	println("finished fork stays put:", crowdpad.Scoreboard(rom) == before, strings.Contains(crowdpad.Render("m/"+f3), "HALTED"))
	println("fork credit:", strings.Contains(crowdpad.Render("m/"+f), "(the shared arcade)"), strings.Contains(crowdpad.Render("m/"+f3), ") by `"+alice.String()[:8]+"…"))

	// The team's own finish is labelled and ranks last here (score 1).
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	crowdpad.Press(cross(cur), team, 1, 100)
	println(strings.Contains(crowdpad.Scoreboard(rom), " 1 1 "+team))

	// Pages.
	home := crowdpad.Render("")
	println(strings.Contains(home, "The exhibit: “Arcade” mid-game"), strings.Contains(home, "Fork this position"),
		strings.Contains(home, "fork-only"), strings.Contains(home, "The shared arcade"), strings.Contains(home, "(team)"))
	m := crowdpad.Render("m/" + sh)
	println("shared form never offers the private cap:", !strings.Contains(m, "(1-11090)"))
	println(strings.Contains(m, "Shared arcade: anyone can press"), strings.Contains(m, "Run ▸"), strings.Contains(m, "owned by the realm") || strings.Contains(m, "the realm owns it"))
	println(strings.Contains(crowdpad.Render("rom/"+rom), "Score board"))
	println(strings.Contains(crowdpad.Render("m/"+team), "It finished: V0 = 1, score (V1) 1."))

	// --- more rules ---
	// Alice improves her own record by resetting her finished machine and finishing again:
	// Reset clears the Scored flag, so the better run is recorded.
	testing.SetRealm(testing.NewUserRealm(alice))
	crowdpad.Reset(cross(cur), f, "")
	crowdpad.Press(cross(cur), f, 14, 100)
	println("reset clears Scored:", strings.HasPrefix(crowdpad.Scoreboard(rom), "1 "+alice.String()+" 14 1 "))

	// Ties break by fewer moves; the board keeps the top 10 only (an 11th address drops the lowest).
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	two := crowdpad.Upload(cross(cur), "Arcade 2", "test", "CC0-1.0", "vip", "", arcadeHex+"0000")
	dave := testutils.TestAddress("dave")
	erin := testutils.TestAddress("erin")
	testing.SetRealm(testing.NewUserRealm(dave))
	d := crowdpad.New(cross(cur), two)
	crowdpad.Run(cross(cur), d, 100) // a wasted move
	crowdpad.Press(cross(cur), d, 7, 100)
	testing.SetRealm(testing.NewUserRealm(erin))
	e := crowdpad.New(cross(cur), two)
	crowdpad.Press(cross(cur), e, 7, 100)
	b2 := crowdpad.Scoreboard(two)
	println("tie: fewer moves first:", strings.HasPrefix(b2, "1 "+erin.String()+" 7 1 "), strings.Contains(b2, "\n2 "+dave.String()+" 7 2 "))
	for i := 1; i <= 10; i++ {
		testing.SetRealm(testing.NewUserRealm(testutils.TestAddress("p" + string(rune('a'+i)))))
		id := crowdpad.New(cross(cur), two)
		crowdpad.Press(cross(cur), id, 5+i/2, 100) // scores 5..10; the 12 addresses so far
	}
	println("top 10 only:", len(strings.Split(strings.TrimSpace(crowdpad.Scoreboard(two)), "\n")))

	// A hidden ROM's machine keeps running for its owner, but a finish records nothing.
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	three := crowdpad.Upload(cross(cur), "Arcade 3", "test", "CC0-1.0", "vip", "", arcadeHex+"00000000")
	h := crowdpad.New(cross(cur), three)
	crowdpad.Hide(cross(cur), three, true)
	crowdpad.Press(cross(cur), h, 9, 100)
	println("hidden finish records nothing:", crowdpad.Scoreboard(three) == "", strings.Contains(crowdpad.Render("m/"+h), "HALTED"))

	// SetShared refuses hidden and unreviewed ROMs; a hidden shared ROM freezes the arcade.
	testing.SetRealm(testing.NewUserRealm(bob))
	mine := crowdpad.Upload(cross(cur), "Mine", "bob", "CC0-1.0", "vip", "", "f20a1200aaaa")
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	println(fails(func() { crowdpad.SetShared(cross(cur), mine) }))
	println(fails(func() { crowdpad.SetShared(cross(cur), three) }))
	crowdpad.SetShared(cross(cur), loop)
	crowdpad.Hide(cross(cur), loop, true)
	testing.SetRealm(testing.NewUserRealm(bob))
	testing.SkipHeights(5)
	println(fails(func() { crowdpad.Press(cross(cur), sh, 1, 100) }))
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	crowdpad.Hide(cross(cur), loop, false)

	// A Trapped shared arcade: pressing panics "reset first"; anyone can Reset it (it traps again at boot).
	trap := crowdpad.Upload(cross(cur), "Trap", "test", "CC0-1.0", "vip", "", "0123")
	crowdpad.SetShared(cross(cur), trap)
	testing.SetRealm(testing.NewUserRealm(bob))
	testing.SkipHeights(5)
	println(strings.Contains(fails(func() { crowdpad.Press(cross(cur), sh, 1, 100) }), "TRAPPED"))
	crowdpad.Reset(cross(cur), sh, "")
	println("trapped reset ok:", strings.Contains(crowdpad.Render("m/"+sh), "TRAPPED"))

	// SetCooldown is enforced at the value set; 0 never blocks.
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	crowdpad.SetShared(cross(cur), loop)
	crowdpad.SetCooldown(cross(cur), 3)
	testing.SetRealm(testing.NewUserRealm(erin))
	testing.SkipHeights(5)
	crowdpad.Press(cross(cur), sh, 1, 100)
	testing.SkipHeights(2)
	println(strings.Contains(fails(func() { crowdpad.Press(cross(cur), sh, 1, 100) }), "1 more block"))
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	crowdpad.SetCooldown(cross(cur), 0)
	testing.SetRealm(testing.NewUserRealm(erin))
	crowdpad.Press(cross(cur), sh, 1, 100)
	crowdpad.Press(cross(cur), sh, 1, 100)
	println("cooldown 0 never blocks")

	// The preview works on the shared arcade, and a hidden exhibit ROM drops the exhibit block.
	println(strings.Contains(crowdpad.Render("m/"+sh+"?preview=3"), "If you press 3"))
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	crowdpad.Hide(cross(cur), rom, true)
	println("hidden exhibit ROM:", !strings.Contains(crowdpad.Render(""), "The exhibit"), strings.Contains(crowdpad.Render(""), "The shared arcade"))
	// A non-admin cannot choose the exhibit; a hidden shared ROM shows a notice instead of a keypad.
	testing.SetRealm(testing.NewUserRealm(alice))
	println(fails(func() { crowdpad.SetExhibit(cross(cur), team) }))
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	crowdpad.Hide(cross(cur), loop, true)
	hp := crowdpad.Render("")
	println("hidden shared ROM:", strings.Contains(hp, "The admin hid its ROM: it waits for a new `SetShared`"), !strings.Contains(hp, "func=Press"))
	// The home page's shared keypad carries the fee warning above its keys; the New row says what a call link charges.
	crowdpad.Hide(cross(cur), loop, false)
	hf := crowdpad.Render("")
	_, block, _ := strings.Cut(hf, "## The shared arcade")
	block, _, _ = strings.Cut(block, "\n## ")
	fee := strings.Index(block, "**Signing with gnokey?**")
	println("home keypad fee line:", fee >= 0, fee < strings.Index(block, "func=Press"), strings.Contains(hf, "The button opens gnoweb's call page, whose printed command pays a fee of 1 GNOT"))
	println("stopped arcade reset warning:", stoppedHome, stoppedPage)
}

// Output:
// no shared yet: true 2
// crowdpad: no machine with id "9"
// crowdpad: only the admin can call SetShared
// crowdpad: only the admin can call SetCooldown
// crowdpad: cooldown must be 0-1000 blocks, got 1001
// crowdpad: no ROM with id "99"
// shared: true 1
// crowdpad: slow down: 2 more block(s) until g1v9kxjcm9ta047h6lta047h6lta047h6lzd40gh can press the shared arcade again
// crowdpad: slow down: 1 more block(s) until g1v9kxjcm9ta047h6lta047h6lta047h6lzd40gh can press the shared arcade again
// moves: true
// cooldown: 3
// repointed: true true true
// crowdpad: the exhibit must be a machine the admin owns (so only the admin can advance it); machine 1 is owned by g1tvk7y6ezr0lkmfj30t85e99wzfff0c5mnaa69h
// exhibit: true
// crowdpad: no Run on the shared arcade (anyone could burn its fuel with no key): press a key instead
// crowdpad: the shared arcade takes at most 300 cycles per press, got 301
// crowdpad: machine 1 is the shared arcade: anyone can press it, nobody owns it; fork it to play your own copy
// crowdpad: the shared arcade is still running: Reset opens once it is HALTED or TRAPPED
// true true
// crowdpad: the shared arcade is HALTED: reset it first (anyone can Reset it)
// crowdpad: the shared arcade is HALTED: reset it first (anyone can Reset it)
// crowdpad: the shared arcade can only be reset to its current ROM 1; the admin re-points it with SetShared
// true true
// true 2
// 2 true
// crowdpad: machine 5 is HALTED: keys do nothing until its owner resets it (Reset reloads the ROM, or loads another)
// finished fork stays put: true true
// fork credit: true true
// true
// true true true true true
// shared form never offers the private cap: true
// true false true
// true
// true
// reset clears Scored: true
// tie: fewer moves first: true true
// top 10 only: 10
// hidden finish records nothing: true true
// crowdpad: ROM 5 must be reviewed and not hidden to run as the shared arcade
// crowdpad: ROM 4 must be reviewed and not hidden to run as the shared arcade
// crowdpad: the admin hid the shared arcade's ROM; it waits for a new SetShared
// true
// trapped reset ok: true
// true
// cooldown 0 never blocks
// true
// hidden exhibit ROM: true true
// crowdpad: only the admin can call SetExhibit
// hidden shared ROM: true true
// home keypad fee line: true true true
// stopped arcade reset warning: true true
