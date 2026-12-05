// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_replay

// Replay: the exhibit opening of scripts/open-final.sh (Maze Walker from New,
// then 20 presses of DefaultCycles) in a fresh realm gives, step by step, the
// frame hashes recorded on gnodev dev20 in scripts/exhibit-path.tsv
// (scripts/test.sh compares the two). The same keys give the same frames on
// any node: the open script checks FrameHash before every press.
package z_replay

import (
	"testing"

	crowdpad "gno.land/r/nym-crowdpad001/crowdpad/v1"
)

var admin = address("g187uq7s9g4npp5v8kx0x2dtzzw8c0ay0jjmj0eg")

const mazeHex = "00e0a35e603c611cd014660067006a6322b42324fe0a886089704e0279ff4e0879014e0478ff4e067801222e12146f0f8f854f0000ee6f078f954f0000ee80808063819081738011400000ee8c808d902312f065617f8012400100ee8b0023248680879023243a007aff4b02133a227200ee63034e0212984e0812988c604e047cff4e067c018d707dff22d87d0173ff43001296128a00ee8d704e027dff4e087d018c607cff22d87c0173ff430012b212a600ee8d707dff62038c607cff630322d87c0173ff430012cc12c07d0172ff420012d612ba00ee6f0f8fc54f0000ee6f078fd54f0000ee2312f06561808102310000ee618080112312f055308100ee80c0800e800e81d0811e811ea364d01400eea36b81d0811e811e811e811e81c4f11e00ee8060800e800e70018170811e811e7101a362d01200ee00e0a35e601e6107d014a368fa33f265631b640ef129d3457305f229d34581a06001135c60909060c0c0f0f0f0f00000000000000100000000000100000000000001010001000101010001000101010100000000000001000000010000000001000001010101010001010101010100010000000000000000010000000000000000010101010101000100010100010101000000000000010000000100000000010000010101000000010000000101000102"

// keys of steps 1-20 (scripts/exhibit-path.tsv)
var keys = []int{6, 6, 8, 8, 4, 4, 8, 8, 6, 6, 6, 6, 6, 6, 8, 8, 6, 6, 2, 2}

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(admin))
	maze := crowdpad.Upload(cross(cur), "Maze Walker", "the Crowdpad authors", "CC0-1.0", "vip", "2:▲ 4:◀ 6:▶ 8:▼", mazeHex)
	id := crowdpad.New(cross(cur), maze)
	println(0, crowdpad.FrameHash(id)[:16])
	for i, k := range keys {
		crowdpad.Press(cross(cur), id, k, crowdpad.DefaultCycles())
		println(i+1, crowdpad.FrameHash(id)[:16])
	}
}

// Output:
// 0 44eec34ded7944d7
// 1 7aef28cab7fa7206
// 2 baa343ab9e589688
// 3 2f9b20f2e28e7d9e
// 4 6407f651a8e49372
// 5 7f58ee6ec331342b
// 6 af78880b76a09717
// 7 fabe441f86bac2ef
// 8 48e0ff7c5c6b67a1
// 9 e2a0dc72aadad6b0
// 10 09bc0276c2335cc3
// 11 921ef040d4eeb692
// 12 9a29f0c151769cd4
// 13 b02520d7e2bde897
// 14 dea96ef34593caf8
// 15 a2c8a790feab858f
// 16 a27186a297d5f715
// 17 129643e6417d3310
// 18 029392606d3864a4
// 19 12702436abe21fb1
// 20 6279342f9adbd3b1
