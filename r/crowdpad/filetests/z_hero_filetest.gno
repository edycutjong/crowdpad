// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_hero

// The hero (the home page's first viewport): the claim always opens the page;
// the picture is the exhibit (else the shared arcade, else none) as an SVG
// monitor whose bezel readouts are drawn with the machine's own font sprites;
// then the three-step strip, the share quote, and a finish's share line.
package z_hero

import (
	"encoding/base64"
	"strings"
	"testing"

	crowdpad "gno.land/r/nym-crowdpad001/crowdpad/v1"
)

const mazeHex = "00e0a35e603c611cd014660067006a6322b42324fe0a886089704e0279ff4e0879014e0478ff4e067801222e12146f0f8f854f0000ee6f078f954f0000ee80808063819081738011400000ee8c808d902312f065617f8012400100ee8b0023248680879023243a007aff4b02133a227200ee63034e0212984e0812988c604e047cff4e067c018d707dff22d87d0173ff43001296128a00ee8d704e027dff4e087d018c607cff22d87c0173ff430012b212a600ee8d707dff62038c607cff630322d87c0173ff430012cc12c07d0172ff420012d612ba00ee6f0f8fc54f0000ee6f078fd54f0000ee2312f06561808102310000ee618080112312f055308100ee80c0800e800e81d0811e811ea364d01400eea36b81d0811e811e811e811e81c4f11e00ee8060800e800e70018170811e811e7101a362d01200ee00e0a35e601e6107d014a368fa33f265631b640ef129d3457305f229d34581a06001135c60909060c0c0f0f0f0f00000000000000100000000000100000000000001010001000101010001000101010100000000000001000000010000000001000001010101010001010101010100010000000000000000010000000000000000010101010101000100010100010101000000000000010000000100000000010000010101000000010000000101000102"

const quick7 = "600161071204" // V0 = 1, V1 = 7, jump to itself: finishes during boot

// hero decodes the SVG of the first image whose alt text starts with alt.
func hero(page, alt string) string {
	_, rest, ok := strings.Cut(page, "!["+alt)
	if !ok {
		return ""
	}
	_, rest, _ = strings.Cut(rest, "](data:image/svg+xml;base64,")
	enc, _, _ := strings.Cut(rest, ")")
	b, err := base64.StdEncoding.DecodeString(enc)
	if err != nil {
		return "bad base64"
	}
	return string(b)
}

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	home := crowdpad.Render("")
	println("empty:", strings.Contains(home, "computed this. No server of ours, no off-chain emulator."), strings.Contains(home, "data:image"))

	maze := crowdpad.Upload(cross(cur), "Maze Walker", "the Crowdpad authors", "CC0-1.0", "vip", "2:▲ 4:◀ 6:▶ 8:▼", mazeHex)
	waiter := crowdpad.Upload(cross(cur), "Waiter", "team", "CC0-1.0", "vip", "", "f00a1200")
	sh := crowdpad.SetShared(cross(cur), waiter)
	println("shared only:", strings.Contains(crowdpad.Render(""), "![the shared arcade, machine "+sh+": Waiter, frame "))

	ex := crowdpad.New(cross(cur), maze)
	crowdpad.Press(cross(cur), ex, 6, crowdpad.DefaultCycles())
	crowdpad.SetExhibit(cross(cur), ex)
	home = crowdpad.Render("")
	fh := crowdpad.FrameHash(ex)
	println("frame:", fh[:16]) // step 1 of scripts/exhibit-path.tsv
	svg := hero(home, "the exhibit, machine "+ex+": Maze Walker, frame "+fh[:12])
	println("svg:", strings.HasPrefix(svg, "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 70 42'"), strings.HasSuffix(svg, "</svg>"),
		!strings.Contains(svg, "<script"), !strings.Contains(svg, "<animate"))
	// Bezel, right: "7AEF28CA" in the CHIP-8 font. Its first glyph, 7 = F0 10 20 40 40, read from the machine's memory.
	_, right, _ := strings.Cut(svg, "fill='#B08D57' shape-rendering='crispEdges'><path d='")
	println("hash glyph 7:", strings.HasPrefix(right, "M0 0h4v1h-4zM3 1h1v1h-1zM2 2h1v1h-1zM1 3h1v1h-1zM1 4h1v1h-1zM"))
	println("caption:", strings.Contains(home, "frame `"+fh[:12]+"`"), strings.Contains(home, "1 move in, last tx at height"), strings.Contains(home, "# Crowdpad\n\nA CHIP-8 computer inside a Gno realm. Fork anyone"),
		strings.Index(home, "computed this. No server of ours, no off-chain emulator.") < strings.Index(home, "## The exhibit"))
	println("how:", strings.Count(home, "<gno-columns-sep>"), strings.Contains(home, "</gno-columns>"),
		strings.Contains(home, "runs 300 CHIP-8 cycles of `p/chip8` (all 35 opcodes decoded, 4 KB RAM) per keypress by default (a custom press on your own machine: up to 11,090; the shared arcade: at most 300)"))
	println("share:", strings.Contains(home, "> Crowdpad: Maze Walker, machine "+ex+" at 1 move (frame "+fh[:12]+"). Every frame was computed on-chain. Fork this position and keep playing: "),
		strings.Contains(home, "/r/nym-crowdpad001/crowdpad/v1:m/"+ex+"\n"))
	println("machine page share:", strings.Contains(crowdpad.Render("m/"+ex), "Share this position (triple-click the quote to select it):\n\n> Crowdpad: Maze Walker, machine "+ex+" at 1 move"))

	// A hidden exhibit ROM: the hero falls back to the shared arcade.
	crowdpad.Hide(cross(cur), maze, true)
	println("hidden exhibit:", strings.Contains(crowdpad.Render(""), "![the shared arcade, machine "+sh+": Waiter"), !strings.Contains(crowdpad.Render(""), "![the exhibit"))

	// A finish: the machine page offers the score line.
	q := crowdpad.Upload(cross(cur), "Quick", "team", "CC0-1.0", "vip", "", quick7)
	f := crowdpad.New(cross(cur), q)
	println("finish:", strings.Contains(crowdpad.Render("m/"+f), "Share this finish (triple-click the quote to select it):\n\n> I finished Quick on Crowdpad: score 7 in 0 moves (machine "+f+", frame "))
}

// Output:
// empty: true false
// shared only: true
// frame: 7aef28cab7fa7206
// svg: true true true true
// hash glyph 7: true
// caption: true true true true
// how: 2 true true
// share: true true
// machine page share: true
// hidden exhibit: true true
// finish: true
