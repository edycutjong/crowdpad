// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_ids

// Ids and the admin: the admin is the compile-time deployer key, and
// only the canonical spelling of an id names a machine or a ROM, so a padded
// id cannot slip past the fork-over-itself guard.
package z_ids

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"

	crowdpad "gno.land/r/nym-crowdpad001/crowdpad/v1"
)

var alice = testutils.TestAddress("alice")

// Wait for a key, jump back to wait again.
const loopHex = "f20a1200"

func fails(f func()) string {
	{
		r := revive(f)
		if r == nil {
			{
				return "no panic"
			}
		}
		return r.(string)
	}
}

func main(cur realm) {
	println("admin is the deployer:", crowdpad.Admin() == address("g187uq7s9g4npp5v8kx0x2dtzzw8c0ay0jjmj0eg"))
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	rom := crowdpad.Upload(cross(cur), "Loop", "team", "CC0-1.0", "vip", "", loopHex)

	testing.SetRealm(testing.NewUserRealm(alice))
	a := crowdpad.New(cross(cur), rom)
	b := crowdpad.New(cross(cur), rom)
	println(a, b)

	// Padded or signed spellings name nothing.
	println(fails(func() { crowdpad.Fork(cross(cur), "00000000000"+a, a) }))
	println(fails(func() { crowdpad.Fork(cross(cur), a, "0"+a) }))
	println(fails(func() { crowdpad.Press(cross(cur), "+"+a, 5, 10) }))
	println(fails(func() { crowdpad.New(cross(cur), "0"+rom) }))
	println(fails(func() { crowdpad.Reset(cross(cur), a, "0"+rom) }))
	println(fails(func() { crowdpad.Fork(cross(cur), a, a) }))
	println(strings.HasPrefix(crowdpad.Render("m/0"+a), "# Not found"), strings.HasPrefix(crowdpad.Render("rom/0"+rom), "# Not found"))
	page := crowdpad.Render("m/" + a)
	println(strings.HasPrefix(page, "# Crowdpad · machine "+a))
	// A running private machine: the fee warning comes before the first key, the custom press offers the private cap,
	// and the fork-over form is there.
	fee, key := strings.Index(page, "Signing with gnokey?"), strings.Index(page, "func=Press")
	println(fee > 0 && fee < key, strings.Contains(page, "(1-11090)"), strings.Contains(page, `<gno-form exec="Fork">`))

	// The canonical spelling still works, and forking over your other machine is fine.
	println(crowdpad.Fork(cross(cur), a, b) == b, strings.Join(crowdpad.MachinesOf(alice), ","))

	// Relabel: admin only, checked like Upload, bytes and review state unchanged.
	println(fails(func() { crowdpad.Relabel(cross(cur), rom, "Mine", "me", "MIT", "vip", "") }))
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	println(fails(func() { crowdpad.Relabel(cross(cur), rom, "Loop", "team", "CC0-1.0", "schip", "") }))
	crowdpad.Relabel(cross(cur), rom, "Key loop", "the Crowdpad authors", "CC0-1.0", "octo", "5:go")
	name, lic, prof, size := crowdpad.RomInfo(rom)
	println(name, lic, prof, size, crowdpad.RomByHash("5d5f0ef40c41bb7b5a8bce3e2a0a2b29e9e64a5d0b9a43a4b9e8b52c1a3cf06a") == "")
	println(strings.Contains(crowdpad.Render("rom/"+rom), "5:go"))
	// FX1E does not mask I (VIP): the registers panel prints all four hex digits.
	big := crowdpad.Upload(cross(cur), "Big I", "test", "CC0-1.0", "vip", "", "afff6001f01e1206")
	bm := crowdpad.New(cross(cur), big)
	println("I past 0xFFF:", strings.Contains(crowdpad.Render("m/"+bm), "I  0x1000"))

	// A ROM that never waits runs out of batch: the shared arcade says press (it has no Run), a private machine says Run.
	spin := crowdpad.Upload(cross(cur), "Spin", "test", "CC0-1.0", "vip", "", "70011200")
	sh := crowdpad.SetShared(cross(cur), spin)
	pm := crowdpad.New(cross(cur), spin)
	sp := crowdpad.Render("m/" + sh)
	println("out of fuel:", strings.Contains(sp, "OUT OF FUEL (press a key to continue)"), !strings.Contains(sp, "resume with Run"), strings.Contains(crowdpad.Render("m/"+pm), "OUT OF FUEL (resume with Run)"))
	// The private custom press says the press pair covers DefaultCycles only; the shared one does not offer more.
	// Every call button on a running machine page has its fee warning: the keys, Reset beside Run, Fork.
	println("running page warnings:", strings.Contains(page, "Run uses the keys' flags above. **Signing with gnokey?** Reset opens gnoweb's call page"),
		strings.Contains(page, "**Signing with gnokey?** The button opens gnoweb's call page"), strings.Count(page, "-gas-wanted 70000000 -gas-fee 84000ugnot"))
	println("custom press scope:", strings.Contains(crowdpad.Render("m/"+pm), "covers 300 cycles; a larger batch needs up to"), !strings.Contains(sp, "a larger batch"))

}

// Output:
// admin is the deployer: true
// 1 2
// crowdpad: no machine with id "000000000001"
// crowdpad: no machine with id "01"
// crowdpad: no machine with id "+1"
// crowdpad: no ROM with id "01"
// crowdpad: no ROM with id "01"
// crowdpad: cannot fork machine 1 over itself
// true true
// true
// true true true
// true 1,2
// crowdpad: only the admin can call Relabel
// crowdpad: profile must be "vip" or "octo"
// Key loop CC0-1.0 octo 4 true
// true
// I past 0xFFF: true
// out of fuel: true true true
// running page warnings: true true 2
// custom press scope: true true
