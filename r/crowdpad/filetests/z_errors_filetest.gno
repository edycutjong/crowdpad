// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_errors

// Every rejected input names what was wrong; a non-admin upload starts
// unreviewed and only the admin can review or hide.
package z_errors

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
	testing.SetRealm(testing.NewUserRealm(alice))
	id := crowdpad.New(cross(cur), maze)
	println(fails(func() { crowdpad.Press(cross(cur), id, 16, 100) }))
	println(fails(func() { crowdpad.Press(cross(cur), id, -1, 100) }))
	println(fails(func() { crowdpad.Press(cross(cur), id, 5, 0) }))
	println(fails(func() { crowdpad.Press(cross(cur), id, 5, crowdpad.MaxCycles()+1) }))
	println(fails(func() { crowdpad.Run(cross(cur), "99", 10) }))
	println(fails(func() { crowdpad.New(cross(cur), "77") }))
	println(fails(func() { crowdpad.Reset(cross(cur), id, "77") }))

	// Registry validation.
	up := func(name, lic, prof, km, hx string) func() {
		return func() { crowdpad.Upload(cross(cur), name, "me", lic, prof, km, hx) }
	}
	println(fails(up("x", "", "vip", "", "00E0")))
	println(fails(up("", "MIT", "vip", "", "00E0")))
	println(fails(up("x", "MIT", "schip", "", "00E0")))
	println(fails(up("x", "MIT", "vip", "", "zz")))
	println(fails(up("x", "MIT", "vip", "", "00")))
	println(fails(up("x", "MIT", "vip", "", strings.Repeat("00", 3585))))
	println(fails(up("x", "MIT", "vip", "G:up", "00E0")))
	println(fails(up("x", "MIT", "vip", "2:up 2:dn", "00E0")))
	println(fails(up("x", "MIT", "vip", "2:toolong", "00E0")))
	println(fails(up("a|b", "MIT", "vip", "", "00E0")))
	println(fails(up("x", "MIT", "vip", "", mazeHex)))

	// A non-admin upload is unreviewed: text only, no New button on the home page.
	inj := crowdpad.Upload(cross(cur), "<gno-form exec=\"Hide\"> [x](javascript:1)", "me", "MIT", "", "", "1200")
	home := crowdpad.Render("")
	println("unreviewed", inj, strings.Contains(home, "### Unreviewed uploads"), strings.Contains(home, "<gno-form exec=\"Hide\">"))
	println(strings.Contains(home, "func=New&romID="+inj))
	println(fails(func() { crowdpad.Hide(cross(cur), inj, false) }))
	for i := 0; i < 9; i++ {
		crowdpad.Upload(cross(cur), "r", "me", "MIT", "", "", "12"+strings.Repeat("0", 2)+strings.Repeat("e0", i+1))
	}
	println(fails(up("x", "MIT", "vip", "", "6001")))

	testing.SetRealm(testing.NewUserRealm(adm))
	crowdpad.Hide(cross(cur), inj, false)
	println(strings.Contains(crowdpad.Render(""), "func=New&romID="+inj))
	crowdpad.Hide(cross(cur), title, true)
	testing.SetRealm(testing.NewUserRealm(alice))
	println(fails(func() { crowdpad.New(cross(cur), title) }))
	println(strings.Contains(crowdpad.Render(""), "func=New&romID="+title))
}

// Output:
// crowdpad: key must be 0-15 (hex keypad 0-F), got 16
// crowdpad: key must be 0-15 (hex keypad 0-F), got -1
// crowdpad: cycles must be 1-11080 (default 300), got 0
// crowdpad: cycles must be 1-11080 (default 300), got 11081
// crowdpad: no machine with id "99"
// crowdpad: no ROM with id "77"
// crowdpad: no ROM with id "77"
// crowdpad: licence is required
// crowdpad: name is required
// crowdpad: profile must be "vip" or "octo"
// crowdpad: romHex is not valid hex
// crowdpad: a ROM must be 2-3584 bytes, got 1
// crowdpad: a ROM must be 2-3584 bytes, got 3585
// crowdpad: keyMap entries look like 2:^ (hex key, colon, 1-4 characters), got "G:up"
// crowdpad: keyMap names key 2 twice
// crowdpad: keyMap entries look like 2:^ (hex key, colon, 1-4 characters), got "2:toolong"
// crowdpad: name has a control character or '|'
// crowdpad: these bytes are already registered as ROM 2
// unreviewed 3 true false
// false
// crowdpad: only the admin can review or hide ROMs
// crowdpad: g1v9kxjcm9ta047h6lta047h6lta047h6lzd40gh has uploaded 10 ROMs (the cap)
// true
// crowdpad: ROM 1 is hidden by the admin
// false
