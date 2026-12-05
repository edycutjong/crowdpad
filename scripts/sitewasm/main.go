//go:build js && wasm

// The landing's replay: p/chip8 compiled to WebAssembly. Mirrors what the realm does:
// boot = Load(rom, Profile(p), 0) + Run(DefaultCycles); press = Prev := FB; Press(key, cycles).
package main

import (
	"strconv"
	"syscall/js"

	"crowdpad.local/site/chip8"
)

var (
	m    *chip8.Machine
	prev [chip8.Height]uint64
)

func fbHex(fb [chip8.Height]uint64) string {
	const hx = "0123456789abcdef"
	b := make([]byte, 0, chip8.Height*16)
	for _, v := range fb {
		for i := 60; i >= 0; i -= 4 {
			b = append(b, hx[(v>>uint(i))&0xF])
		}
	}
	return string(b)
}

func result(used int64, st chip8.Status) map[string]any {
	return map[string]any{
		"hash": m.FrameHash(), "svg": chip8.SVG(m.FB, prev), "fb": fbHex(m.FB), "prevfb": fbHex(prev),
		"status": st.String(), "used": strconv.FormatInt(used, 10), "pc": int(m.PC),
	}
}

func errObj(e error) map[string]any { return map[string]any{"error": e.Error()} }

func main() {
	api := map[string]any{
		"boot": js.FuncOf(func(_ js.Value, a []js.Value) any {
			rom := make([]byte, a[0].Get("length").Int())
			js.CopyBytesToGo(rom, a[0])
			q, err := chip8.Profile(a[1].String())
			if err != nil {
				return errObj(err)
			}
			m = new(chip8.Machine)
			if err := m.Load(rom, q, 0); err != nil {
				return errObj(err)
			}
			used, st := m.Run(int64(a[2].Int()))
			prev = [chip8.Height]uint64{} // boot: Prev = nil, which the realm renders as a blank prev (r/crowdpad prevFB)
			return result(used, st)
		}),
		"press": js.FuncOf(func(_ js.Value, a []js.Value) any {
			prev = m.FB
			used, st := m.Press(uint8(a[0].Int()), int64(a[1].Int()))
			return result(used, st)
		}),
		"snapshot": js.FuncOf(func(_ js.Value, _ []js.Value) any {
			s := m.Snapshot()
			u := js.Global().Get("Uint8Array").New(len(s))
			js.CopyBytesToJS(u, s)
			return u
		}),
		"restore": js.FuncOf(func(_ js.Value, a []js.Value) any {
			s := make([]byte, a[0].Get("length").Int())
			js.CopyBytesToGo(s, a[0])
			n := new(chip8.Machine)
			if err := n.Restore(s); err != nil {
				return errObj(err)
			}
			m = n
			prev = m.FB
			return result(0, m.State)
		}),
	}
	js.Global().Set("chip8wasm", js.ValueOf(api))
	if cb := js.Global().Get("onChip8Ready"); cb.Type() == js.TypeFunction {
		cb.Invoke()
	}
	select {}
}
