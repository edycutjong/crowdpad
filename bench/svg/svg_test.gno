// Package chip8svgbench measures GnoVM gas of chip8.SVG on dense and sparse frames. Measurement tool, not deployed.
package chip8svgbench

import (
	"testing"

	chip8 "gno.land/p/nym-crowdpad001/chip8/v0"
)

func dense() (fb, prev [chip8.Height]uint64) {
	x := uint64(0x9E3779B97F4A7C15)
	for r := range fb {
		x ^= x << 13
		x ^= x >> 7
		x ^= x << 17
		fb[r] = x
		x ^= x << 13
		x ^= x >> 7
		x ^= x << 17
		prev[r] = x
	}
	return
}

func TestSVGBase(t *testing.T)  { dense() }
func TestSVGDense(t *testing.T) { fb, prev := dense(); _ = chip8.SVG(fb, prev) }
// 10 renders, so the per-call figure is gas/10 minus setup.
func TestSVGDense10(t *testing.T) {
	fb, prev := dense()
	for i := 0; i < 10; i++ {
		_ = chip8.SVG(fb, prev)
	}
}
func TestSVGSparse10(t *testing.T) {
	var fb [chip8.Height]uint64
	for r := 8; r < 24; r++ {
		fb[r] = 0x00FF00FF00FF0000
	}
	for i := 0; i < 10; i++ {
		_ = chip8.SVG(fb, fb)
	}
}
