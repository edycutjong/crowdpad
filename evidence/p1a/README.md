# p/chip8 test and gas evidence

Raw output of the checks run on `p/chip8`. Regenerate everything with the
commands below (gno built from commit `296f29ac3`, the version Onyx runs;
`GNOROOT` pointing at that checkout).

| File | Command | What it shows |
|---|---|---|
| `gno-test.log` | `gno test -v ./p/chip8` | 22/22 tests pass under GnoVM, incl. the opcode table (97 cases at P1a, 98 now, see `../p5b/test-sh.log`; each of the 35 opcode patterns has at least 2; 0NNN is decoded and refused, as in Octo, so its cases test the trap) |
| `go-test.log` | `scripts/gomirror.sh`, then `go test -v` in the mirror | the same 22 tests pass under Go, on the same files plus a 2-line generated header (comment + blank line) |
| `mutation.log` | `scripts/mutate.sh` | 34 deliberate bugs (carry, borrow, shifts, clipping, wrap, collision, RNG, timers, display wait, key latch and stale-key clearing, snapshot validation, SVG, pixel wrap), each one applied alone: all 34 make the suite fail (P1a; 35 now, see `../conformance/README.md`) |
| `gas-vm-raw.log`, `gas-vm.tsv` | `gno test -v ./bench/gas`, then `bench/gas/ladder.py` | GnoVM gas per fuel unit for 33 opcode classes, after optimisation (00EE is measured paired with 2NNN; FX0A waits for a key, so it has no loop to measure) |
| `gas-vm-before-opt*.{log,tsv}` | same, with the `p/chip8` code of commit `b09c4b9` | the first 27 of those classes before the hot-loop and `draw` optimisation |

`TestGoldenWorkload` pins the frame hash and the SHA-256 of the full machine
snapshot after 5,000 cycles of a fixed program under both profiles. The same
constants pass under both runners, so GnoVM and Go compute the same machine.
The `FrameHash`, `RomSeed` and CXNN expected values in the tests were computed
outside the package with Python's `hashlib` and a separate xorshift.

## Gas per fuel unit (GnoVM, `gno test`)

These numbers come from the GnoVM gas meter inside `gno test`. They are not
chain receipts: a transaction also pays a fixed intercept (tx base, object
load, store) measured on gnodev on Day 0 and to be re-measured on Onyx.
Each figure is `(gas(5,500 cycles) - gas(500 cycles)) / 5,000`, so setup
cost cancels out.

| Opcode class | gas per fuel (before) | gas per fuel (after) |
|---|---|---|
| DXYN, 15 rows, octo profile, wrapping both edges (costliest) | 191,188 | 131,563 |
| FX65 / FX55, X = F (16 bytes) | 74,390 / 74,118 | 69,953 / 69,680 |
| simple opcodes (00E0 … FX33) | 21,549 – 34,277 | 17,112 – 29,840 |
| DXYN, 15 rows, vip profile (clip + display wait idle) | 11,310 | 10,167 |

With display wait on (the `vip` default), each DXYN is followed by idle cycles
that cost fuel but almost no gas, so a vip draw is cheap per fuel unit. The
costliest unit is a wrapping 15-row draw under the `octo` profile.
