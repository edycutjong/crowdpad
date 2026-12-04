// Package day0sanity checks the GnoVM integer and array semantics a CHIP-8
// interpreter depends on (Day-0 check 6). Not the product.
package day0sanity

// Add8 returns a+b wrapped to 8 bits and the carry (CHIP-8 8XY4).
func Add8(a, b uint8) (uint8, uint8) {
	s := a + b
	if s < a {
		return s, 1
	}
	return s, 0
}

// Sub8 returns a-b wrapped and NOT-borrow (CHIP-8 8XY5: VF=1 when a>=b).
func Sub8(a, b uint8) (uint8, uint8) {
	if a >= b {
		return a - b, 1
	}
	return a - b, 0
}

// Shr8 returns a>>1 and the shifted-out bit (8XY6).
func Shr8(a uint8) (uint8, uint8) { return a >> 1, a & 1 }

// Shl8 returns a<<1 wrapped and the shifted-out bit (8XYE).
func Shl8(a uint8) (uint8, uint8) { return a << 1, a >> 7 }

// Row XORs an 8-bit sprite byte into a 64-bit row at column x (clipped).
func Row(row uint64, b uint8, x int) (uint64, bool) {
	var mask uint64
	if x <= 56 {
		mask = uint64(b) << uint(56-x)
	} else {
		mask = uint64(b) >> uint(x-56)
	}
	return row ^ mask, row&mask != 0
}

// Mem is a fixed 4 KB array; Poke wraps the address to 12 bits.
type Mem [4096]byte

func (m *Mem) Poke(addr uint16, v byte) { m[addr&0xFFF] = v }
func (m *Mem) Peek(addr uint16) byte    { return m[addr&0xFFF] }
