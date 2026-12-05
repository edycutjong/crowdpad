# `final` paths on gnodev (P4 freeze rehearsal)

The submitted paths, `gno.land/p/nym-crowdpad001/chip8/v0` and `gno.land/r/nym-crowdpad001/crowdpad/v1`, deployed by
`scripts/redeploy.sh gnodev final` (gnodev built from the Onyx commit `296f29ac3`). Onyx waits on the faucet.
Deployed packages are immutable, so each new set of bytes was rehearsed on a fresh, empty gnodev (`GNODEV_RPC=127.0.0.1:26757`),
which is also what a testnet reset leaves behind.

| Run | Chain | Bytes | Result |
|---|---|---|---|
| `redeploy-20261205T041819Z.log` | the long-running gnodev (127.0.0.1:26657) | P4 before QA round 1 | deployed, seeded, arcade + exhibit opened in 16 s; exhibit at step 20 of `scripts/exhibit-path.tsv`, frame `6279342f9adbd3b1` (the hash recorded on dev20). Routes `""`, `:m/1`, `:m/2`, `:rom/2`, `:gas` answered 200 (curl) |
| `redeploy-20261205T041835Z.log` | same | same | 0 transactions (packages skipped, ROMs found by `RomByHash`, team mark, arcade and exhibit already set) |
| `reset-rehearsal-run1.log`, `-run2.log` | empty gnodev #1 | same | rebuilt in 16.7 s; the cached exhibit id from the first chain was detected as gone (receipts to `stale-20261205T042005Z/`); same exhibit frame; run 2: 0 transactions |
| `reset-rehearsal2-run1.log`, `-run2.log` | empty gnodev #2 | after QA round 1 (= dev26) | run 1: 28 transactions, stale exhibit receipts moved to `stale-20261205T042958Z/`, exhibit frame `6279342f9adbd3b1`; run 2: 0 transactions |
| `reset-rehearsal3-run1.log`, `-run2.log` | empty gnodev #3 | **the current bytes** (after QA round 2, = dev28) | run 1: 28 transactions, stale exhibit receipts moved to `stale-20261205T043804Z/`, exhibit frame `6279342f9adbd3b1`; run 2: 0 transactions |

`shots/`: all seven routes of the current bytes on empty gnodev #3 (`""`, `:m/1`, `:m/2`, `:rom/1`, `:rom/2`, `:gas`,
`:owner?addr=…`) at 1280 and 390 px, taken by `evidence/deploy/shots.py`: `shots.json` records HTTP 200 and no horizontal
scroll for all 14, and what sits above the fold (home: title, the monitor, the claim, both buttons, at both widths).
The `open-exhibit-*` receipts beside this file are those of empty gnodev #3; earlier chains' are in the `stale-*/` folders.
