// PKGPATH: gno.land/r/nym-crowdpad001/crowdpad/v1/filetests/z_readonly

// Another realm cannot write into the slice MachinesOf returns (the owner
// list byOwner holds): the GnoVM refuses the write, so the getter needs no copy.
package z_readonly

import (
	"testing"

	crowdpad "gno.land/r/nym-crowdpad001/crowdpad/v1"
)

func main(cur realm) {
	testing.SetRealm(testing.NewUserRealm(crowdpad.Admin()))
	rom := crowdpad.Upload(cross(cur), "Waiter", "test", "CC0-1.0", "vip", "", "f00a1200")
	crowdpad.New(cross(cur), rom)
	mine := crowdpad.MachinesOf(crowdpad.Admin())
	println(mine[0])
	mine[0] = "x"
	println("not reached")
}

// Output:
// 1

// Error:
// cannot directly modify readonly tainted object (use a method or crossing function): mine<VPBlock(1,2)>[(const (0 int))]
