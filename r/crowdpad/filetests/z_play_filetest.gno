// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_play

// New boots a machine to its first frame; Press and Run advance it; the realm
// computes exactly what the pure interpreter computes off-chain.
package z_play

import (
	"encoding/hex"
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	chip8 "gno.land/p/nym-crowdpad001/chip8/v0"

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
	_, maze := seed(cur)
	testing.SetRealm(testing.NewUserRealm(alice))
	id := crowdpad.New(cross(cur), maze)
	println("machine", id, "rom", maze)

	// The same steps on the pure interpreter, off-chain.
	rom, _ := hex.DecodeString(mazeHex)
	q, _ := chip8.Profile("vip")
	m, _ := chip8.New(rom, q, 0)
	_, st := m.Run(int64(crowdpad.DefaultCycles()))
	println("boot:", st.String(), crowdpad.FrameHash(id) == m.FrameHash())

	keys := []int{6, 8, 8, 6, 2}
	for _, k := range keys {
		crowdpad.Press(cross(cur), id, k, crowdpad.DefaultCycles())
		m.Press(uint8(k), int64(crowdpad.DefaultCycles()))
	}
	println("after 5 presses:", crowdpad.FrameHash(id) == m.FrameHash())
	crowdpad.Run(cross(cur), id, 100)
	m.Run(100)
	println("after Run:", crowdpad.FrameHash(id) == m.FrameHash())

	page := crowdpad.Render("m/" + id)
	println(strings.Contains(page, "# Crowdpad · machine 1 · “Maze Walker”"))
	println(strings.Contains(page, "![machine 1 screen](data:image/svg+xml;base64,"))
	println(strings.Contains(page, "WAITING KEY · cycle "))
	println(strings.Contains(page, "6 moves"))
	println(strings.Contains(page, `label="6 ▶"`))
	println(strings.Contains(page, "$help&func=Press&cycles=300&id=1&key=6") || strings.Contains(page, "func=Press"))
	println(strings.Contains(page, "<gno-form exec=\"Press\">"))
	println(strings.Contains(page, "PC=0x"))
}

// Output:
// machine 1 rom 2
// boot: WAITING FOR KEY true
// after 5 presses: true
// after Run: true
// true
// true
// true
// true
// true
// true
// true
// true
