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
	// A fork of a finished machine is Halted; pressing it changes nothing.
	f3 := crowdpad.Fork(cross(cur), f, "")
	before := crowdpad.Scoreboard(rom)
	crowdpad.Press(cross(cur), f3, 15, 100)
	println("finished fork stays put:", crowdpad.Scoreboard(rom) == before, strings.Contains(crowdpad.Render("m/"+f3), "HALTED"))

	// The team's own finish is labelled and ranks last here (score 1).
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	crowdpad.Press(cross(cur), team, 1, 100)
	println(strings.Contains(crowdpad.Scoreboard(rom), " 1 1 "+team))

	// Pages.
	home := crowdpad.Render("")
	println(strings.Contains(home, "The exhibit: “Arcade” mid-game"), strings.Contains(home, "Fork this position"),
		strings.Contains(home, "fork-only"), strings.Contains(home, "The shared arcade"), strings.Contains(home, "(team)"))
	m := crowdpad.Render("m/" + sh)
	println(strings.Contains(m, "Shared arcade: anyone can press"), strings.Contains(m, "Run ▸"), strings.Contains(m, "owned by the realm") || strings.Contains(m, "the realm owns it"))
	println(strings.Contains(crowdpad.Render("rom/"+rom), "Score board"))
	println(strings.Contains(crowdpad.Render("m/"+team), "It finished: V0 = 1, score (V1) 1."))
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
// finished fork stays put: true true
// true
// true true true true true
// true false true
// true
// true
