// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_gas

// The /gas page is generated from receipts: its headline numbers equal the
// receipt files (evidence/realm/gnodev/dev5/receipts.tsv and dev1/constants.txt),
// and it is a real route.
package z_gas

import (
	"strings"

	crowdpad "gno.land/r/nym-crowdpad001/crowdpad/v1"
)

func main(cur realm) {
	p := crowdpad.Render("gas")
	for _, want := range []string{
		"# Crowdpad · gas",
		"| Default cycles per press (`DefaultCycles`) | 300 |",
		"| Largest batch one tx accepts (`MaxCycles`) | 11,100 |",
		"| `maxGasPerFuel`: the costliest cycle (a 15-row wrapping `DXYN`) | 134,113 gas |",
		"| Fixed cost of every Press or Run (`intercept`) | 11,215,312 gas |",
		"a private `Run` of the costliest ROM, measured directly | 51,321,487 gas |",
		"| The same ROM as a first press on the shared arcade (adds the cooldown write) | 53,081,887 gas |",
		"| Design budget that `DefaultCycles` must fit: the private `Run` above | 53,000,000 gas |",
		"| `DXYN_15_octo_wrap` | 131,563 |",
		"| A one-cycle Press | 10,946,654 |",
		"| Press on the shared arcade, worst-case ROM, 300 cycles | 53,081,887 |",
		"| The finishing Press (writes the score) |",
		"| New (pure-draw ROM, the worst boot) |",
		"**Out of gas**",
		"**OUT OF FUEL**",
		"0 allocations per 1,000 cycles",
		"evidence/realm/gnodev/dev13/{constants.txt,receipts.tsv,p1d/receipts.tsv}",
		"-gas-wanted 60000000 -gas-fee 72000ugnot -max-deposit 400000ugnot",
		"`-gas-wanted 25000000 -gas-fee 30000ugnot` is enough",
		"The fee is the `-gas-fee` you set, paid whole",
		"[`evidence/realm/gnodev/dev13/constants.txt`]",
		"[`evidence/realm/gnodev/dev13/p1d/receipts.tsv`]",
	} {
		println(strings.Contains(p, want), want)
	}
	// No receipt link may point at an older run than the numbers on the page.
	println(!strings.Contains(p, "gnodev/dev1/"), !strings.Contains(p, "gnodev/dev5/"))
	println(len(p) < 20000, strings.Contains(crowdpad.Render("nope"), "Not found"))
}

// Output:
// true # Crowdpad · gas
// true | Default cycles per press (`DefaultCycles`) | 300 |
// true | Largest batch one tx accepts (`MaxCycles`) | 11,100 |
// true | `maxGasPerFuel`: the costliest cycle (a 15-row wrapping `DXYN`) | 134,113 gas |
// true | Fixed cost of every Press or Run (`intercept`) | 11,215,312 gas |
// true a private `Run` of the costliest ROM, measured directly | 51,321,487 gas |
// true | The same ROM as a first press on the shared arcade (adds the cooldown write) | 53,081,887 gas |
// true | Design budget that `DefaultCycles` must fit: the private `Run` above | 53,000,000 gas |
// true | `DXYN_15_octo_wrap` | 131,563 |
// true | A one-cycle Press | 10,946,654 |
// true | Press on the shared arcade, worst-case ROM, 300 cycles | 53,081,887 |
// true | The finishing Press (writes the score) |
// true | New (pure-draw ROM, the worst boot) |
// true **Out of gas**
// true **OUT OF FUEL**
// true 0 allocations per 1,000 cycles
// true evidence/realm/gnodev/dev13/{constants.txt,receipts.tsv,p1d/receipts.tsv}
// true -gas-wanted 60000000 -gas-fee 72000ugnot -max-deposit 400000ugnot
// true `-gas-wanted 25000000 -gas-fee 30000ugnot` is enough
// true The fee is the `-gas-fee` you set, paid whole
// true [`evidence/realm/gnodev/dev13/constants.txt`]
// true [`evidence/realm/gnodev/dev13/p1d/receipts.tsv`]
// true true
// true true
