package crowdpad

// Limits.
const (
	MaxMachinesPerAddress = 4  // New and Fork alike (spec A11)
	MaxUploadsPerAddress  = 10 // spec A10

	maxNameLen    = 40
	maxAuthorLen  = 40
	maxLicenceLen = 40
	maxKeyMapLen  = 96

	galleryPageSize = 20 // ROMs per gallery page
	disasmPageRows  = 64 // instructions per rom/<id> page
)

// Gas bound (spec A12), from receipts, not chosen by hand:
// evidence/realm/gnodev/dev1/{receipts.tsv,constants.txt}, produced by
// scripts/measure-realm.sh on gnodev built from the Onyx commit (same gas
// parameters as onyx-1).
//
//	maxGasPerFuel = 134,432 gas: one cycle of a ROM that does nothing but
//	                15-row wrapping DXYN draws (the costliest fuel unit)
//	intercept     = 9,392,229 gas: tx base + loading the machine + storing it
//
// A Press or Run of DefaultCycles therefore costs at most about 49.72M gas
// (<= the 50M design budget) whatever the ROM does. New and Reset also boot
// DefaultCycles and create or rewrite the machine: the same pure-draw ROM's
// New used 56,692,164 gas.
const (
	// defaultCycles = min(600, (50M - intercept) / maxGasPerFuel), rounded
	// down to a multiple of CyclesPerFrame: 300 cycles = half a virtual second.
	defaultCycles = 300
	// maxCycles = (1.5B - intercept) / maxGasPerFuel, rounded down: the 3B
	// block MaxGas (which also caps one tx) with a 2x margin.
	maxCycles = 11080
)

// Cost figures printed on the pages, from the same receipts.
const (
	// Storage deposit at 100 ugnot/byte: New 8,392-8,836 bytes, Fork 11,334
	// bytes (the fork's first machine for a new address).
	newDepositGNOT  = "0.9"
	forkDepositGNOT = "1.1"
	// -max-deposit for New and Fork: the 1.2 GNOT gate (spec A11).
	machineMaxDeposit = "1200000"
	// New / Reset / Fork: worst measured 56.7M (New of a pure-draw ROM); 70M leaves margin.
	newGasWanted = "70000000"
	newGasFee    = "70000"
	// A worst-case DefaultCycles press needs <= 49.8M gas; 60M leaves margin.
	// The fee is what -gas-fee says, at Onyx's 1 ugnot per 1,000 gas.
	pressGasWanted = "60000000"
	pressGasFee    = "60000"
	// Press/Run storage deltas measured 0-622 bytes (dev1); cap at 2,000 bytes.
	pressMaxDeposit = "200000"
	// Seed-ROM presses measured 9.5-14.7M gas (dev1 receipts.tsv, dev2 demo-presses.txt).
	typicalPressGas = "9.5-15M"
)
