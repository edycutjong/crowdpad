// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_ids

// Ids and the admin (a2a r03): the admin is the compile-time deployer key, and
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
	println(fee > 0 && fee < key, strings.Contains(page, "(1-11100)"), strings.Contains(page, `<gno-form exec="Fork">`))

	// The canonical spelling still works, and forking over your other machine is fine.
	println(crowdpad.Fork(cross(cur), a, b) == b)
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
// true
