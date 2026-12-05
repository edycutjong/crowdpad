// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_fork

// Fork copies a position exactly (same frame hash, moves, lineage) into a
// machine the caller owns; the source never changes. Reset zeroes history.
package z_fork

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
	testing.SetRealm(testing.NewUserRealm(alice))
	a := crowdpad.New(cross(cur), maze)
	crowdpad.Press(cross(cur), a, 6, crowdpad.DefaultCycles())
	crowdpad.Press(cross(cur), a, 8, crowdpad.DefaultCycles())
	ha := crowdpad.FrameHash(a)

	testing.SetRealm(testing.NewUserRealm(bob))
	f := crowdpad.Fork(cross(cur), a, "")
	println("fork", f, "same frame:", crowdpad.FrameHash(f) == ha)
	page := crowdpad.Render("m/" + f)
	println(strings.Contains(page, "forked from [machine 1]"), strings.Contains(page, "2 moves"), strings.Contains(page, ") by `"+alice.String()[:8]+"…"))
	println(fails(func() { crowdpad.Press(cross(cur), a, 8, 100) }))

	for _, k := range []int{4, 2, 6, 8} { // the first key that is not a wall
		crowdpad.Press(cross(cur), f, k, crowdpad.DefaultCycles())
		if crowdpad.FrameHash(f) != ha {
			break
		}
	}
	println("bob moved on:", crowdpad.FrameHash(f) != ha, "alice untouched:", crowdpad.FrameHash(a) == ha)
	println(strings.Contains(crowdpad.Render("m/"+a), "1 fork"))

	// Fork over one of your own machines: no new machine.
	t := crowdpad.New(cross(cur), title)
	g := crowdpad.Fork(cross(cur), a, t)
	println("into own:", g == t, crowdpad.FrameHash(t) == ha, len(crowdpad.MachinesOf(bob)))
	println(fails(func() { crowdpad.Fork(cross(cur), t, t) }))

	// Cap: 4 machines per address, New and Fork alike.
	crowdpad.New(cross(cur), title)
	crowdpad.Fork(cross(cur), a, "")
	println(len(crowdpad.MachinesOf(bob)))
	println(fails(func() { crowdpad.New(cross(cur), title) }))
	println(fails(func() { crowdpad.Fork(cross(cur), a, "") }))
	testing.SetRealm(testing.NewUserRealm(alice))
	println(fails(func() { crowdpad.Fork(cross(cur), a, t) }))

	// Reset: same ROM, history zeroed, boots again.
	crowdpad.Reset(cross(cur), a, "")
	page = crowdpad.Render("m/" + a)
	println(strings.Contains(page, "0 moves"), strings.Contains(page, "0 forks"))
	// Reset swapping the ROM.
	crowdpad.Reset(cross(cur), a, title)
	println(strings.Contains(crowdpad.Render("m/"+a), "“Crowdpad Title”"))
}

// Output:
// fork 2 same frame: true
// true true true
// crowdpad: machine 1 belongs to g1v9kxjcm9ta047h6lta047h6lta047h6lzd40gh; fork it to play your own copy
// bob moved on: true alice untouched: true
// true
// into own: true true 2
// crowdpad: cannot fork machine 3 over itself
// 4
// crowdpad: g1vfhkyh6lta047h6lta047h6lta047h6l03vdhu already owns 4 machines (the cap); Reset one to load another ROM
// crowdpad: g1vfhkyh6lta047h6lta047h6lta047h6l03vdhu already owns 4 machines (the cap); fork over one of them with into=<its id>
// crowdpad: machine 3 belongs to g1vfhkyh6lta047h6lta047h6lta047h6l03vdhu; fork it to play your own copy
// true true
// true
