package day0sanity

import "testing"

var cases = []struct {
	name string
	ok   func() bool
}{
	{"add 0+0", func() bool { s, c := Add8(0, 0); return s == 0 && c == 0 }},
	{"add 1+1", func() bool { s, c := Add8(1, 1); return s == 2 && c == 0 }},
	{"add 255+1", func() bool { s, c := Add8(255, 1); return s == 0 && c == 1 }},
	{"add 255+255", func() bool { s, c := Add8(255, 255); return s == 254 && c == 1 }},
	{"add 128+128", func() bool { s, c := Add8(128, 128); return s == 0 && c == 1 }},
	{"add 127+1", func() bool { s, c := Add8(127, 1); return s == 128 && c == 0 }},
	{"add 200+100", func() bool { s, c := Add8(200, 100); return s == 44 && c == 1 }},
	{"add 100+155", func() bool { s, c := Add8(100, 155); return s == 255 && c == 0 }},
	{"add 100+156", func() bool { s, c := Add8(100, 156); return s == 0 && c == 1 }},
	{"add 0+255", func() bool { s, c := Add8(0, 255); return s == 255 && c == 0 }},
	{"add 15+240", func() bool { s, c := Add8(15, 240); return s == 255 && c == 0 }},
	{"add 16+240", func() bool { s, c := Add8(16, 240); return s == 0 && c == 1 }},
	{"add 1+254", func() bool { s, c := Add8(1, 254); return s == 255 && c == 0 }},
	{"add 2+254", func() bool { s, c := Add8(2, 254); return s == 0 && c == 1 }},
	{"add 250+10", func() bool { s, c := Add8(250, 10); return s == 4 && c == 1 }},
	{"add 10+250", func() bool { s, c := Add8(10, 250); return s == 4 && c == 1 }},
	{"add 99+99", func() bool { s, c := Add8(99, 99); return s == 198 && c == 0 }},
	{"add 170+85", func() bool { s, c := Add8(170, 85); return s == 255 && c == 0 }},
	{"add 171+85", func() bool { s, c := Add8(171, 85); return s == 0 && c == 1 }},
	{"add 64+192", func() bool { s, c := Add8(64, 192); return s == 0 && c == 1 }},
	{"sub 5-3", func() bool { s, f := Sub8(5, 3); return s == 2 && f == 1 }},
	{"sub 3-5", func() bool { s, f := Sub8(3, 5); return s == 254 && f == 0 }},
	{"sub 0-0", func() bool { s, f := Sub8(0, 0); return s == 0 && f == 1 }},
	{"sub 0-1", func() bool { s, f := Sub8(0, 1); return s == 255 && f == 0 }},
	{"sub 255-255", func() bool { s, f := Sub8(255, 255); return s == 0 && f == 1 }},
	{"sub 255-0", func() bool { s, f := Sub8(255, 0); return s == 255 && f == 1 }},
	{"sub 1-255", func() bool { s, f := Sub8(1, 255); return s == 2 && f == 0 }},
	{"sub 128-127", func() bool { s, f := Sub8(128, 127); return s == 1 && f == 1 }},
	{"sub 127-128", func() bool { s, f := Sub8(127, 128); return s == 255 && f == 0 }},
	{"sub 200-199", func() bool { s, f := Sub8(200, 199); return s == 1 && f == 1 }},
	{"sub 10-10", func() bool { s, f := Sub8(10, 10); return s == 0 && f == 1 }},
	{"sub 9-10", func() bool { s, f := Sub8(9, 10); return s == 255 && f == 0 }},
	{"shr 0", func() bool { s, f := Shr8(0); return s == 0 && f == 0 }},
	{"shr 1", func() bool { s, f := Shr8(1); return s == 0 && f == 1 }},
	{"shr 255", func() bool { s, f := Shr8(255); return s == 127 && f == 1 }},
	{"shr 128", func() bool { s, f := Shr8(128); return s == 64 && f == 0 }},
	{"shl 0", func() bool { s, f := Shl8(0); return s == 0 && f == 0 }},
	{"shl 1", func() bool { s, f := Shl8(1); return s == 2 && f == 0 }},
	{"shl 255", func() bool { s, f := Shl8(255); return s == 254 && f == 1 }},
	{"shl 128", func() bool { s, f := Shl8(128); return s == 0 && f == 1 }},
	{"row 0x0^0xff@0", func() bool { r, h := Row(0x0, 0xff, 0); return r == 0xff00000000000000 && h == false }},
	{"row 0x0^0xff@56", func() bool { r, h := Row(0x0, 0xff, 56); return r == 0xff && h == false }},
	{"row 0x0^0xff@60", func() bool { r, h := Row(0x0, 0xff, 60); return r == 0xf && h == false }},
	{"row 0xff00000000000000^0x80@0", func() bool { r, h := Row(0xff00000000000000, 0x80, 0); return r == 0x7f00000000000000 && h == true }},
	{"row 0x0^0x81@63", func() bool { r, h := Row(0x0, 0x81, 63); return r == 0x1 && h == false }},
	{"row 0xf^0xf@56", func() bool { r, h := Row(0xf, 0xf, 56); return r == 0x0 && h == true }},
	{"mem 0x0", func() bool { var m Mem; m.Poke(0x0, 1); return m.Peek(0x0) == 1 }},
	{"mem 0xfff", func() bool { var m Mem; m.Poke(0xfff, 2); return m.Peek(0xfff) == 2 }},
	{"mem 0x1000", func() bool { var m Mem; m.Poke(0x1000, 3); return m.Peek(0x0) == 3 }},
	{"mem 0xffff", func() bool { var m Mem; m.Poke(0xffff, 4); return m.Peek(0xfff) == 4 }},
}

func TestTable50(t *testing.T) {
	if len(cases) != 50 {
		t.Fatalf("want 50 cases, have %d", len(cases))
	}
	for _, c := range cases {
		if !c.ok() {
			t.Errorf("FAIL %s", c.name)
		}
	}
}

// TestUint8Wrap checks wraparound directly, without helpers.
func TestUint8Wrap(t *testing.T) {
	var x uint8 = 255
	x++
	if x != 0 {
		t.Fatalf("uint8 255+1 = %d, want 0", x)
	}
	var y uint8 = 0
	y--
	if y != 255 {
		t.Fatalf("uint8 0-1 = %d, want 255", y)
	}
	var w uint16 = 0xFFFF
	w += 2
	if w != 1 {
		t.Fatalf("uint16 wrap = %d", w)
	}
}
