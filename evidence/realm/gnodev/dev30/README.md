# dev30: the bytes that ship, after the page fixes of 2026-12-05 (gnodev at the Onyx commit 296f29ac3)

Same run as dev23 (`scripts/measure-realm.sh gnodev dev30`, then `evidence/realm/p1d.sh gnodev dev30`), on the realm at commit
8fa7d9e (render-only changes: one fee warning per page, a fork-only exhibit page, the free-key hero button, chain-id fallbacks).

Compared row by row with dev23 (the source of the gas table, `r/crowdpad/gas_table.gno`):

| Rows | Storage | Gas |
|---|---|---|
| 26 measure + 43 rehearsal = 69 | identical in 69 / 69 | **+19,752** on each of the 62 successful calls, +10,691 on each of the 7 calls that fail on purpose |

The realm's code grew, and loading it costs the same small amount on every call; nothing a CHIP-8 cycle costs changed.
The gas table stays on dev23 until the Onyx receipts replace it: `scripts/deploy.sh` refuses the final Onyx deploy until
`gas_table.gno` is regenerated from an Onyx run of these bytes.
