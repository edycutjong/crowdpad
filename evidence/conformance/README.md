# Conformance evidence (P1b)

Everything here is produced by commands, not written by hand.

| File | Produced by | What it shows |
|---|---|---|
| `conformance.md` | `scripts/conformance.sh` (go test, `CONFORMANCE_EVIDENCE` set) | the conformance table: oracle 1 (self-checking test ROMs vs their authors' screenshots), oracle 2 (instruction traces vs c-octo, named ROMs + random programs), ROMs 1-2 |
| `results.json` | same run | the same results, machine-readable (frame hashes, cycle counts, per-class counts) |
| `oracle1-screens.txt` | same run | our 64x32 screen next to the upstream image for every oracle-1 case |
| `go-test.log` | same run | the full `go test -v` output |
| `gno-test-golden.log` | `scripts/conformance.sh` (gno test) | the golden filetests replayed inside the GnoVM (gno @ 296f29ac3, the Onyx commit) |
| `mutation-conformance.log` | `scripts/mutate.sh conformance` | the 35 P1a mutants run against the third-party oracles alone (no unit tests): 20 caught |

Reading `mutation-conformance.log`: the oracles catch every instruction-semantics mutant except stack depth (16 → 15:
c-octo's own stack is 12 deep, so the differential stops before it). The 14 other survivors are API-layer behaviour
the oracles do not exercise (Press hold window and key echo, Fork, Snapshot/Restore validation, Pixel, SVG); the unit
suite catches all 35 (`scripts/mutate.sh`, P1a evidence). The CXNN mutants are caught only because the harness
reproduces the documented xorshift stream: that is a consistency check, not independent evidence about randomness.

Reproduce: `scripts/conformance.sh` (needs go, cc, and gno with `GNOROOT` at gnolang/gno `296f29ac3`).
