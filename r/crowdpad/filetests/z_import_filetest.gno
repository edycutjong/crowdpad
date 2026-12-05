// PKGPATH: gno.land/r/nym-crowdpad001/importer

// The README's "Use the interpreter from your own realm" example, verbatim,
// run by the GnoVM from a realm that is not Crowdpad. It boots
// Maze Walker (roms/maze.ch8), runs 300 cycles, presses key 6 and prints the
// status and the frame hash: the same frame as step 1 of the realm's exhibit
// path (New, then key 6; z_replay and gnodev run dev20 both print 7aef28cab7fa7206).
package importer

import (
	"encoding/hex"

	chip8 "gno.land/p/nym-crowdpad001/chip8/v0"
)

const mazeHex = "00e0a35e603c611cd014660067006a6322b42324fe0a886089704e0279ff4e0879014e0478ff4e067801222e12146f0f8f854f0000ee6f078f954f0000ee80808063819081738011400000ee8c808d902312f065617f8012400100ee8b0023248680879023243a007aff4b02133a227200ee63034e0212984e0812988c604e047cff4e067c018d707dff22d87d0173ff43001296128a00ee8d704e027dff4e087d018c607cff22d87c0173ff430012b212a600ee8d707dff62038c607cff630322d87c0173ff430012cc12c07d0172ff420012d612ba00ee6f0f8fc54f0000ee6f078fd54f0000ee2312f06561808102310000ee618080112312f055308100ee80c0800e800e81d0811e811ea364d01400eea36b81d0811e811e811e811e81c4f11e00ee8060800e800e70018170811e811e7101a362d01200ee00e0a35e601e6107d014a368fa33f265631b640ef129d3457305f229d34581a06001135c60909060c0c0f0f0f0f00000000000000100000000000100000000000001010001000101010001000101010100000000000001000000010000000001000001010101010001010101010100010000000000000000010000000000000000010101010101000100010100010101000000000000010000000100000000010000010101000000010000000101000102"

func demo(rom []byte) string {
	q, _ := chip8.Profile("vip")                 // "vip" or "octo": the quirk presets
	m, err := chip8.New(rom, q, chip8.RomSeed(rom)) // a *Machine; the seed feeds CXNN
	if err != nil { panic(err) }
	m.Run(300)                                   // 300 cycles, no key held
	used, st := m.Press(6, 300)                  // hold key 6, release, run the rest of 300 cycles
	_ = used                                     // st is Running, WaitingKey, Halted, Trapped or OutOfFuel
	return st.String() + " " + m.FrameHash()     // m.Pixel(x, y) reads the 64x32 screen
}

func main() {
	rom, err := hex.DecodeString(mazeHex)
	if err != nil {
		panic(err)
	}
	println(demo(rom))
}

// Output:
// WAITING FOR KEY 7aef28cab7fa720632f6ef2b53d54c320b2a87be10b7ca4139ae0757d09fc5c8
