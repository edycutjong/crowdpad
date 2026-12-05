# gnodev2: the shipped bytes on a local chain with chain id `onyx-1`

`gnodev2` is a second local gnodev built at the Onyx commit 296f29ac3 (`gnodev-buildinfo.txt`), started with
`-chain-id onyx-1` (RPC `127.0.0.1:46657`), so the realm's `onyx-1` branches (the "Validators computed this" hero, Onyx
share links, the Onyx RPC hint) run before Onyx. It is a single node: that hero line is the chain-id branch
rendering, not a validator set. Every run deployed commit `851d5eb` (`../../deploy/gnodev2/*/staged-sha256.txt`, 10 deployed realm files equal
to their staged copies in `verify-bytes.txt`). `scripts/*.sh gnodev2 <channel>` reproduces it.

| Directory | What ran | Shows |
|---|---|---|
| `final-opened/` | `scripts/redeploy.sh gnodev2 final` (deploy, seed, shared arcade, exhibit walked to step 20), then the pages read with `gnokey query vm/qrender` | `render/*.md`: home, the exhibit (`m/2`), its free preview of key 6, the arcade (`m/1`), `gas`, `rom/1`, `rom/2`, as the Onyx realm will print them (SVG data elided). `render/timing.tsv`: response time of each page on this local node (gnoweb 0.008 to 0.046 s, qrender about 0.2 s); Onyx's own times are measured there. The receipts in this directory came after the exhibit was opened, so they are not compared below |
| `final/`, `dev31/` | the same steps on each path, `deploy.sh`, `seed.sh`, `measure-realm.sh`, `p1d.sh`: `final` on a fresh gnodev2 (blocks 3 to 137), then `dev31` on that same chain straight after (blocks 139 on) | the effect of the package path alone (below) |

## What the path changes (same bytes, same steps)

`final` (`r/nym-crowdpad001/crowdpad/v1`) against `dev31` (`r/nym-crowdpad001/dev31/crowdpad/v1`), row by row:

- **gas:** the final path uses **37,243 to 44,933 less gas** on every successful call (26 + 36 rows; 44,229 on 33 of the 62),
  and less on the 7 deliberate failures. Its package path is shorter.
- **storage:** 59 of 69 rows equal. Of the other 10, nine store **18 bytes less** on the final path; `Hide`, which frees
  storage, frees 6 bytes fewer (−2,164 against −2,170).

So for gas, and for every call that adds storage (the only calls a deposit is charged for), receipts from a rehearsal
path are an upper bound for the final path: flags and deposit caps generated from a rehearsal (on Onyx,
`scripts/onyx-first-deploy.sh dev0`) do not fall short on the final package.

## What the bytes changed since the table's source run

`dev31` against `../gnodev/dev23/` (the run `r/crowdpad/gas_table.gno` is generated from): storage equal in all 69
rows; gas **+51,251 on every successful call** (+27,689 on the 7 deliberate failures). Against `../gnodev/dev30/`:
+31,499 per successful call. The realm's pages grew (the board's ranking, the fee warning's placement, the `:gas`
note on the two meters), and every call loads the realm's code. Together with the path: the final package at these
bytes measured **+6,318 to +14,008 gas** per successful call against the dev23 table.
