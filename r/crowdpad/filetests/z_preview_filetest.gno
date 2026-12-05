// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_preview

// The free preview predicts the committed frame: from the exhibit
// position (Maze Walker, step 20 of scripts/exhibit-path.tsv), the preview of
// key 6 prints a frame hash; a visitor forks the exhibit, presses 6 on the
// fork, and the committed frame has the same hash, which is also the frame of
// step 21 of gnodev run dev20 (d7b95c8941a067d3). The exhibit's own page
// offers no keypad, Run, Reset or custom press: they would revert for anyone
// but the admin.
package z_preview

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"

	crowdpad "gno.land/r/nym-crowdpad001/crowdpad/v1"
)

var (
	admin = address("g187uq7s9g4npp5v8kx0x2dtzzw8c0ay0jjmj0eg")
	alice = testutils.TestAddress("alice")
)

const mazeHex = "00e0a35e603c611cd014660067006a6322b42324fe0a886089704e0279ff4e0879014e0478ff4e067801222e12146f0f8f854f0000ee6f078f954f0000ee80808063819081738011400000ee8c808d902312f065617f8012400100ee8b0023248680879023243a007aff4b02133a227200ee63034e0212984e0812988c604e047cff4e067c018d707dff22d87d0173ff43001296128a00ee8d704e027dff4e087d018c607cff22d87c0173ff430012b212a600ee8d707dff62038c607cff630322d87c0173ff430012cc12c07d0172ff420012d612ba00ee6f0f8fc54f0000ee6f078fd54f0000ee2312f06561808102310000ee618080112312f055308100ee80c0800e800e81d0811e811ea364d01400eea36b81d0811e811e811e811e81c4f11e00ee8060800e800e70018170811e811e7101a362d01200ee00e0a35e601e6107d014a368fa33f265631b640ef129d3457305f229d34581a06001135c60909060c0c0f0f0f0f00000000000000100000000000100000000000001010001000101010001000101010100000000000001000000010000000001000001010101010001010101010100010000000000000000010000000000000000010101010101000100010100010101000000000000010000000100000000010000010101000000010000000101000102"

var keys = []int{6, 6, 8, 8, 4, 4, 8, 8, 6, 6, 6, 6, 6, 6, 8, 8, 6, 6, 2, 2}

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(admin))
	maze := crowdpad.Upload(cross(cur), "Maze Walker", "the Crowdpad authors", "CC0-1.0", "vip", "2:▲ 4:◀ 6:▶ 8:▼", mazeHex)
	ex := crowdpad.New(cross(cur), maze)
	for _, k := range keys {
		crowdpad.Press(cross(cur), ex, k, crowdpad.DefaultCycles())
	}
	crowdpad.SetExhibit(cross(cur), ex)

	page := crowdpad.Render("m/" + ex + "?preview=6")
	at := strings.Index(page, "` after the press") // the preview's line: Frame `<predicted>` after the press, `<now>` now.
	ok := at >= 16
	predicted := page[at-16 : at]
	println("preview hash:", ok, predicted)
	println("exhibit page fork-only:", strings.Contains(page, "### Fork-only"), !strings.Contains(page, "func=Press"),
		!strings.Contains(page, "func=Run"), !strings.Contains(page, "func=Reset"), strings.Contains(page, "func=Fork"))
	println("one fee warning:", strings.Count(page, "**Signing with gnokey?**") == 1)

	testing.SetRealm(testing.NewUserRealm(alice))
	fork := crowdpad.Fork(cross(cur), ex, "")
	crowdpad.Press(cross(cur), fork, 6, crowdpad.DefaultCycles())
	committed := crowdpad.FrameHash(fork)[:16]
	println("committed hash:", committed, committed == predicted)
	println("exhibit unchanged:", crowdpad.FrameHash(ex)[:16])
	home := crowdpad.Render("")
	_, lab, _ := strings.Cut(home, `label="Try key `)
	lab, _, _ = strings.Cut(lab, `"`)
	println("home try-free link:", strings.Contains(home, "m/"+ex+"?preview="), lab)
	// The home page's one fee warning sits right under the hero's Fork button, its first func= link, before any other.
	w, f := strings.Index(home, "**Signing with gnokey?**"), strings.Index(home, "func=")
	println("home warning under the first button:", strings.Count(home, "**Signing with gnokey?**") == 1, f > 0 && f < w,
		strings.Contains(home[f:f+80], "func=Fork"), !strings.Contains(home[f+10:w], "func="))
}

// Output:
// preview hash: true d7b95c8941a067d3
// exhibit page fork-only: true true true true true
// one fee warning: true
// committed hash: d7b95c8941a067d3 true
// exhibit unchanged: 6279342f9adbd3b1
// home try-free link: true 6▶ free, no wallet
// home warning under the first button: true true true true
