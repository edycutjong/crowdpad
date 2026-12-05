// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_rules

// Review gating, escaping after review, invisible characters, halted machines,
// key echo on Fork/Reset, and fork counting.
package z_rules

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

// ROMs 1-2 (CC0-1.0, build/roms/), hex of the committed .ch8 bytes.
const titleHex = "00e069046a01a2ded9a77907a2e5d9a77907a2ecd9a77907a2f3d9a77907a2fad9a77907a301d9a77907a308d9a77907a2fad9a7a30f69046a09d9a17908493c1244123aa310692e6a0dd9ad6936d9ad6500660067ff22c2f80a225e125847ff1266827022b4828022b4878022c2750122c2a34df61ef06540ff1284840022a8229cd9a5848022a8229cd9a5a34df61e8080f0557601460a660000ee8960899e899e79046a1a00ee61018142a3204101a32500eea32af21ef21ef165a31dd01300eea34af533f26569046a0df029d9a57905f129d9a57905f229d9a500ee70888080808870f08888f0a0908870888888888870888888a8a8a850f08888888888f0f08888f0808080708888f8888888ff44000000440000004400000044e0a0e040e040e0a040e040a0a032182e0c320c360c2e10321036102e14321436142e1836183a0c3a103a143a18000000ffffffffffffffffffff"
const mazeHex = "00e0a35e603c611cd014660067006a6322b42324fe0a886089704e0279ff4e0879014e0478ff4e067801222e12146f0f8f854f0000ee6f078f954f0000ee80808063819081738011400000ee8c808d902312f065617f8012400100ee8b0023248680879023243a007aff4b02133a227200ee63034e0212984e0812988c604e047cff4e067c018d707dff22d87d0173ff43001296128a00ee8d704e027dff4e087d018c607cff22d87c0173ff430012b212a600ee8d707dff62038c607cff630322d87c0173ff430012cc12c07d0172ff420012d612ba00ee6f0f8fc54f0000ee6f078fd54f0000ee2312f06561808102310000ee618080112312f055308100ee80c0800e800e81d0811e811ea364d01400eea36b81d0811e811e811e811e81c4f11e00ee8060800e800e70018170811e811e7101a362d01200ee00e0a35e601e6107d014a368fa33f265631b640ef129d3457305f229d34581a06001135c60909060c0c0f0f0f0f00000000000000100000000000100000000000001010001000101010001000101010100000000000001000000010000000001000001010101010001010101010100010000000000000000010000000000000000010101010101000100010100010101000000000000010000000100000000010000010101000000010000000101000102"

func seed(cur realm) (string, string) {
	{
		testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
		t := crowdpad.Upload(cross(cur), "Crowdpad Title", "the Crowdpad authors", "CC0-1.0", "vip", "", titleHex)
		m := crowdpad.Upload(cross(cur), "Maze Walker", "the Crowdpad authors", "CC0-1.0", "vip", "2:▲ 4:◀ 6:▶ 8:▼", mazeHex)
		return t, m
	}
}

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
	title, maze := seed(cur)
	adm := crowdpad.Admin()

	// Unreviewed: text only, runnable by its uploader only, no New button on its page.
	testing.SetRealm(testing.NewUserRealm(alice))
	inj := crowdpad.Upload(cross(cur), "<gno-form exec=\"Hide\">", "me", "MIT", "", "", "1200")
	println(strings.Contains(crowdpad.Render("rom/"+inj), "Unreviewed: only its uploader"), strings.Contains(crowdpad.Render("rom/"+inj), "func=New"))
	own := crowdpad.New(cross(cur), inj)
	testing.SetRealm(testing.NewUserRealm(bob))
	println(fails(func() { crowdpad.New(cross(cur), inj) }))
	println(fails(func() { crowdpad.Fork(cross(cur), own, "") }))
	println(fails(func() { crowdpad.Upload(cross(cur), "a\u202Eb", "me", "MIT", "", "", "6001") }))
	println(fails(func() { crowdpad.Upload(cross(cur), "ok", "me", "MIT", "", "2:\u200Bx", "6001") }))

	// Reviewed: the name is still escaped in the gallery.
	testing.SetRealm(testing.NewUserRealm(adm))
	crowdpad.Hide(cross(cur), inj, false)
	home := crowdpad.Render("")
	println(strings.Contains(home, "(/r/nym-crowdpad001/crowdpad/v1:rom/3) |"), strings.Contains(home, "<gno-form exec=\"Hide\">"))

	// "1200" jumps to itself: HALTED at boot; a press or a run reverts with the reason and changes nothing.
	testing.SetRealm(testing.NewUserRealm(alice))
	h0 := crowdpad.FrameHash(own)
	println(fails(func() { crowdpad.Press(cross(cur), own, 5, 300) }))
	println(fails(func() { crowdpad.Run(cross(cur), own, 300) }))
	page := crowdpad.Render("m/" + own)
	println(strings.Contains(page, "`HALTED · cycle 1 "), strings.Contains(page, "0 moves"), crowdpad.FrameHash(own) == h0)

	// Key echo: a fork never inherits it; Reset clears it and the lineage.
	m := crowdpad.New(cross(cur), maze)
	crowdpad.Press(cross(cur), m, 6, 300)
	println(strings.Contains(crowdpad.Render("m/"+m), "key 6 read"))
	testing.SetRealm(testing.NewUserRealm(bob))
	f := crowdpad.Fork(cross(cur), m, "")
	println(strings.Contains(crowdpad.Render("m/"+f), "key 6"))
	crowdpad.Press(cross(cur), f, 6, 300)
	crowdpad.Reset(cross(cur), f, "")
	page = crowdpad.Render("m/" + f)
	println(strings.Contains(page, "key 6"), strings.Contains(page, "forked from"), strings.Contains(page, "0 moves"))

	// Only a fork into a NEW machine counts (it costs a deposit and one of the 4 slots); forking over your own
	// machine, again and again, does not inflate the counter.
	crowdpad.Fork(cross(cur), m, f)
	crowdpad.Fork(cross(cur), m, f)
	println(strings.Contains(crowdpad.Render("m/"+m), "1 fork "), strings.Contains(crowdpad.Render("m/"+m), "2 forks"))
	// A second fork into a new machine (even the same address) counts, bounded by the cap of 4 machines.
	crowdpad.Fork(cross(cur), m, "")
	println(strings.Contains(crowdpad.Render("m/"+m), "2 forks"), strings.Contains(crowdpad.Render("m/"+m), "forking over one of your own machines does not add to it"))

	// A hidden ROM's machines keep running for their owner but cannot be forked.
	testing.SetRealm(testing.NewUserRealm(adm))
	crowdpad.Hide(cross(cur), maze, true)
	testing.SetRealm(testing.NewUserRealm(alice))
	crowdpad.Press(cross(cur), m, 8, 300)
	testing.SetRealm(testing.NewUserRealm(bob))
	println(fails(func() { crowdpad.Fork(cross(cur), m, "") }))
	_ = title
}

// Output:
// true false
// crowdpad: ROM 3 is unreviewed: only its uploader and the admin can run it until the admin reviews it
// crowdpad: ROM 3 is unreviewed: only its uploader and the admin can run it until the admin reviews it
// crowdpad: name has an invisible or direction-changing character
// crowdpad: keyMap label has an invisible or direction-changing character
// true false
// crowdpad: machine 1 is HALTED: keys do nothing until its owner resets it (Reset reloads the ROM, or loads another)
// crowdpad: machine 1 is HALTED: keys do nothing until its owner resets it (Reset reloads the ROM, or loads another)
// true true true
// true
// false
// false false true
// true false
// true true
// crowdpad: ROM 2 is hidden by the admin; its machines cannot be forked
