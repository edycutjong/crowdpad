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

// Gas-derived constants. MEASURED_BY scripts/measure.sh — see params comment
// block below for the receipts each value comes from.
const (
	// defaultCycles: min(600, (50M - intercept) / maxGasPerFuel), rounded
	// down to a multiple of CyclesPerFrame.
	defaultCycles = 340
	// maxCycles: (1.5B - intercept) / maxGasPerFuel, rounded down to a
	// multiple of CyclesPerFrame (the 3B block MaxGas, 2x margin).
	maxCycles = 11370
)

// Cost figures printed on the pages. MEASURED in P1c (gnodev at the Onyx
// commit, identical gas params); receipts in evidence/realm/.
const (
	machineDepositGNOT = "1"         // storage deposit of New / Fork
	pressGasWanted     = "30000000"  // -gas-wanted for a default press
	pressGasFee        = "30000"     // ugnot at 1 ugnot / 1,000 gas
	pressMaxDeposit    = "200000"    // ugnot cap on a press's storage delta
)
