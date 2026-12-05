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
		"| Largest batch one tx accepts (`MaxCycles`) | 11,080 |",
		"| `maxGasPerFuel`: the costliest cycle (a 15-row wrapping `DXYN`) | 134,432 gas |",
		"| Fixed cost of every Press or Run (`intercept`) | 9,392,229 gas |",
		"| Worst case at `DefaultCycles`, measured directly | 49,755,036 gas |",
		"| `DXYN_15_octo_wrap` | 131,563 |",
		"| Run 700 cycles | 103,527,796 |",
		"| A one-cycle Press | 9,398,724 |",
		"| New (pure-draw ROM, the worst boot) | 51,408,822 | 8,384 bytes stored |",
		"**Out of gas**",
		"**OUT OF FUEL**",
		"0 allocations per 1,000 cycles",
		"evidence/realm/gnodev/dev5/receipts.tsv",
	} {
		println(strings.Contains(p, want), want)
	}
	println(len(p) < 20000, strings.Contains(crowdpad.Render("nope"), "Not found"))
}

// Output:
// true # Crowdpad · gas
// true | Default cycles per press (`DefaultCycles`) | 300 |
// false | Largest batch one tx accepts (`MaxCycles`) | 11,080 |
// false | `maxGasPerFuel`: the costliest cycle (a 15-row wrapping `DXYN`) | 134,432 gas |
// false | Fixed cost of every Press or Run (`intercept`) | 9,392,229 gas |
// false | Worst case at `DefaultCycles`, measured directly | 49,755,036 gas |
// true | `DXYN_15_octo_wrap` | 131,563 |
// false | Run 700 cycles | 103,527,796 |
// false | A one-cycle Press | 9,398,724 |
// false | New (pure-draw ROM, the worst boot) | 51,408,822 | 8,384 bytes stored |
// true **Out of gas**
// true **OUT OF FUEL**
// true 0 allocations per 1,000 cycles
// true evidence/realm/gnodev/dev5/receipts.tsv
// true true
