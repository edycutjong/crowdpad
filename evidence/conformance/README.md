# Conformance evidence

Everything here is produced by commands, not written by hand.

| File | Produced by | What it shows |
|---|---|---|
| `conformance.md` | `scripts/conformance.sh` (go test, `CONFORMANCE_EVIDENCE` set) | the conformance table: oracle 1 (third-party test ROMs, self-checking and logo, vs their authors' screenshots), oracle 2 (instruction traces vs c-octo, named ROMs + 1,500 random programs per profile), ROMs 1-2 |
| `results.json` | same run | the same results, machine-readable (frame hashes, cycle counts, per-class counts) |
| `oracle1-screens.txt` | same run | our 64x32 screen next to the upstream image for every oracle-1 case |
| `go-test.log` | same run | the full `go test -v` output |
| `gno-test-golden.log` | `scripts/conformance.sh` (gno test) | the golden filetests replayed inside the GnoVM (gno @ 296f29ac3, the Onyx commit) |
| `mutation-unit.log` | `scripts/mutate.sh` | 35 deliberate bugs (the 34 from evidence/p1a plus one for the FX0A clock) against p/chip8's own tests: 35 caught |
| `mutation-conformance.log` | `scripts/mutate.sh conformance` | the same 35 mutants against the `conformance/` suite alone (the third-party oracles plus our golden and ROM tests; no `p/chip8` unit tests) (`go test -short`: oracle 2 runs 100 random programs per profile instead of 1,500) |

## What the oracles do not see

- `mutation-conformance.log`: the oracles catch every instruction-semantics mutant except stack depth (16 → 15:
  c-octo's own stack is 12 deep, so the differential stops before depth 13). The 14 other survivors are API-layer
  behaviour the oracles do not exercise (Press hold window and key echo, Fork, Snapshot/Restore validation, Pixel, SVG);
  the unit suite catches all 35.
- Oracle 2 compares registers, I, stack depth, timers and the screen, not the whole of memory; memory differences show
  up only once a program reads them back. It steps one instruction at a time (`Step(1)`): the batched paths (`Run`,
  `Press`, the O(1) idle jumps) are covered by oracle 1, the ROM tests and the golden filetests.
- Quirk flags are compared as the two named profiles (`vip`, `octo`), not flag by flag; per-flag behaviour is in the
  unit tests.
- The CXNN mutants are caught only because the harness reproduces the documented xorshift stream: that is a
  consistency check, not independent evidence about randomness.

## Licences

`oracle1-screens.txt` shows each upstream expected image as 64x32 ASCII next to ours. The Timendus rows are derived from
GPL-3.0 images in `conformance/third_party/timendus/` (licence there); the corax89 row from an MIT image
(`conformance/third_party/corax89/LICENSE`).

Reproduce: `scripts/conformance.sh` (needs go, cc, and gno with `GNOROOT` at gnolang/gno `296f29ac3`).
