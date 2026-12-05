# `final` paths on gnodev (P4 freeze rehearsal)

The submitted paths, `gno.land/p/nym-crowdpad001/chip8/v0` and `gno.land/r/nym-crowdpad001/crowdpad/v1`, deployed by
`scripts/redeploy.sh gnodev final` (gnodev built from the Onyx commit `296f29ac3`). Onyx waits on the faucet.

| Run | Chain | Result |
|---|---|---|
| `redeploy-20261205T041819Z.log` | the long-running gnodev (127.0.0.1:26657) | deployed, seeded, arcade + exhibit opened in 16 s; the exhibit reached step 20 of `scripts/exhibit-path.tsv` with frame `6279342f9adbd3b1`, the hash recorded on dev20 |
| second run (same chain) | same | 0 transactions: both packages skipped, both ROMs found by `RomByHash`, team mark, arcade and exhibit already set |
| `reset-rehearsal-run1.log` | a **second, empty gnodev** (127.0.0.1:26757, `GNODEV_RPC`): what a testnet reset leaves | the same one command rebuilt the realm in 16.7 s; the cached exhibit id from the first chain was detected as gone and its receipts moved to `stale-20261205T042005Z/`; the exhibit again showed frame `6279342f9adbd3b1` |
| `reset-rehearsal-run2.log` | same empty-then-rebuilt chain | 0 transactions |

`shots-reset/`: home and machine 2 of the rebuilt chain at 1280 and 390 px (`shots.json`: HTTP 200, no horizontal
scroll, what sits above the fold), taken by `evidence/deploy/shots.py`. Routes `""`, `:m/1`, `:m/2`, `:rom/1`, `:rom/2`,
`:gas` and `:owner?addr=…` all answered 200 on both chains. The `open-exhibit-*` receipts beside this file are the
reset rehearsal's; the first chain's are in `stale-20261205T042005Z/`.
