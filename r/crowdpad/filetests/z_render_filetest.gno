// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_render

// Every route renders: home (latest move, New buttons, gallery), m/<id>,
// rom/<id> with paginated disassembly, owner?addr=, and a not-found page.
package z_render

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

func has(page string, parts ...string) {
	for _, p := range parts {
		if !strings.Contains(page, p) {
			println("MISSING:", p)
			return
		}
	}
	println("ok")
}

func main(cur realm) {
	title, maze := seed(cur)
	home := crowdpad.Render("")
	has(home, "# Crowdpad", "No machine yet", "## Start your own machine", "label=\"New · Maze Walker\"",
		"func=New&romID="+title, "<gno-form path=\"owner\">", "## ROM gallery", "| [Maze Walker](/r/nym-crowdpad001/crowdpad/v1:rom/2) | the Crowdpad authors | CC0\\-1\\.0 | vip | 491 B | 0 |")

	testing.SetRealm(testing.NewUserRealm(alice))
	id := crowdpad.New(cross(cur), title)
	crowdpad.Press(cross(cur), id, 5, crowdpad.DefaultCycles())
	home = crowdpad.Render("")
	has(home, "## Latest move", "![machine 1 screen](data:image/svg+xml;base64,", "key 5 read", "label=\"Fork this position\"")

	m := crowdpad.Render("m/" + id)
	has(m, "### Owner controls", "| <gno-button", "label=\"C\"", "<gno-select name=\"key\" value=\"5\" selected=\"true\" />", "|:-:|:-:|:-:|:-:|", "### Registers", "```\nV0 ", "  V1 ", "\nstack",
		"### Next instructions", "<- PC", "-gas-wanted 1_000_000_000", "gnokey maketx call \\\n  -pkgpath gno.land/r/nym-crowdpad001/crowdpad/v1 \\\n  -func Press -args 1 -args 5 -args 300")
	println(strings.Count(m, "<gno-button href=\"/r/nym-crowdpad001/crowdpad/v1$help&func=Press"))

	r := crowdpad.Render("rom/" + maze)
	has(r, "# Crowdpad · ROM 2 · “Maze Walker”", "| Licence | CC0\\-1\\.0 |", "| Key map | 2:▲ 4:◀ 6:▶ 8:▼ |", "| Size | 491 bytes |",
		"Page 1 of 4.", "0x200  ", "[next page](/r/nym-crowdpad001/crowdpad/v1:rom/2?page=2)", "## Hexdump")
	has(crowdpad.Render("rom/"+maze+"?page=4"), "Page 4 of 4.", "[previous page]", "0x3EA  ")
	has(crowdpad.Render("owner?addr="+alice.String()), "| [1](/r/nym-crowdpad001/crowdpad/v1:m/1) | “Crowdpad Title” |", "1 of 4 machines.")
	has(crowdpad.Render("owner?addr="+bob.String()), "None yet.")
	has(crowdpad.Render("owner?addr=nope"), "not a valid address")
	has(crowdpad.Render("m/42"), "# Not found")
	has(crowdpad.Render("zzz"), "# Not found")
}

// Output:
// ok
// ok
// ok
// 16
// ok
// ok
// ok
// ok
// ok
// ok
// ok
