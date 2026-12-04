package chip8

import (
	"strconv"
	"strings"
)

// Screen colours ("Lantern phosphor"). Background is night wood; a pixel lit
// in both frames is amber phosphor; a pixel this transaction drew is
// white-hot; a pixel this transaction erased keeps a dim afterglow.
const (
	ColorBackground = "#14110D"
	ColorPersisted  = "#FFB000"
	ColorDrawn      = "#FFF1C9"
	ColorErased     = "#8C5A14"
)

// SVG renders fb as a 640x320 SVG with three pixel states measured against
// prev: persisted (lit in both), drawn (lit only in fb) and erased (lit only
// in prev). Pass prev = fb for a plain frame. Each state is one <path> of
// run-length merged 1x1 cells, so the output stays small for dense frames.
// Pure: strings and strconv only, deterministic byte for byte.
func SVG(fb, prev [Height]uint64) string {
	var both, drawn, erased [Height]uint64
	for r := 0; r < Height; r++ {
		both[r] = fb[r] & prev[r]
		drawn[r] = fb[r] &^ prev[r]
		erased[r] = prev[r] &^ fb[r]
	}
	var b strings.Builder
	b.WriteString("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 64 32' width='640' height='320' shape-rendering='crispEdges'>")
	b.WriteString("<rect width='64' height='32' fill='" + ColorBackground + "'/>")
	writePath(&b, erased, ColorErased)
	writePath(&b, both, ColorPersisted)
	writePath(&b, drawn, ColorDrawn)
	b.WriteString("</svg>")
	return b.String()
}

// writePath appends one <path> covering the lit cells of rows, or nothing if none are lit.
func writePath(b *strings.Builder, rows [Height]uint64, color string) {
	d := PathData(rows)
	if d == "" {
		return
	}
	b.WriteString("<path fill='" + color + "' d='" + d + "'/>")
}

// PathData returns SVG path data drawing every lit cell of rows as
// run-length merged rectangles: "M<x> <y>h<n>v1h-<n>z" per horizontal run.
func PathData(rows [Height]uint64) string {
	var b strings.Builder
	for y := 0; y < Height; y++ {
		row := rows[y]
		x := 0
		for x < Width {
			if row&(uint64(1)<<uint(63-x)) == 0 {
				x++
				continue
			}
			start := x
			for x < Width && row&(uint64(1)<<uint(63-x)) != 0 {
				x++
			}
			n := strconv.Itoa(x - start)
			b.WriteString("M" + strconv.Itoa(start) + " " + strconv.Itoa(y) + "h" + n + "v1h-" + n + "z")
		}
	}
	return b.String()
}
