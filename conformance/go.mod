module crowdpad.local/conformance

go 1.25

require crowdpad.local/chip8 v0.0.0

// ../.gomirror/chip8 is p/chip8 copied byte for byte by scripts/gomirror.sh
// (run scripts/conformance.sh, which regenerates it first).
replace crowdpad.local/chip8 => ../.gomirror/chip8
