# r/crowdpad receipts (P1c, P1d)

Every gas, deposit and timing figure the realm prints or the README quotes comes from the files here.
All runs so far are on **gnodev built from the Onyx commit `296f29ac3`** (every gas-relevant parameter equals
onyx-1, see `../day0/onyx-params.txt`). Onyx receipts land in `onyx/` when the deployer key is funded
(`scripts/onyx-first-deploy.sh`).

| Dir | Realm build | What |
|---|---|---|
| `gnodev/dev0/` | first layout: the machine stored as a `chip8.Machine` struct | superseded: a New cost 14,732 bytes (1.47 GNOT) and a Fork 16,656 bytes (1.67 GNOT), over the 1.2 GNOT gate |
| `gnodev/dev1/` | machine stored as its `chip8.Snapshot()` bytes, `Prev` packed to 256 bytes (boot batch was still 340 cycles) | `receipts.tsv` + one raw gnokey output per call; `constants.txt` derives DefaultCycles and MaxCycles |
| `gnodev/dev2/` | same storage layout | `demo-presses.txt`: gas of the demo machines' presses |
| `gnodev/dev5/` | the P1c code (commit `a44b433`; the commits right after it changed only comments in `params.gno`; source + staged hashes in `../deploy/gnodev/dev5/staged-sha256.txt`) | full rehearsal of `scripts/onyx-first-deploy.sh`'s steps: `receipts.tsv` (same slope as dev1, plus a direct 300-cycle worst case), `onboard.tsv` (A17), `shots/` (1280 px and 390 px, `measurements.json`) |
| `gnodev/dev12/` | commit `4fa04af` (the realm grew: fixed admin, canonical ids, boot finishes, SetTeam, Relabel, fork-over form) | deploy-script rehearsal: `../deploy/gnodev/dev12/deploy-run1.log` (deployed; its byte check misparsed the qfile output, fixed) and `deploy-run2.log` (skipped both deployed packages, admin probe, 9/9 realm files byte-identical in `verify-bytes.txt`), `seed-*.txt` + `seed-team.txt` (a second seed run registered nothing; its console output was not kept, dev14 keeps both); then `receipts.tsv` and `p1d/` |
| `gnodev/dev13/` | deployed from commit `66203ab` (source + staged hashes in `../deploy/gnodev/dev13/staged-sha256.txt`) | the run `r/crowdpad/gas_table.gno` is generated from (`scripts/measure.py`), same steps as dev12 |
| `gnodev/dev14/` | commit `cebd3dd` (Scoreboard guard, fee margin) | proof that the generated table describes the code that ships: `../deploy/gnodev/dev14/deploy-run1.log` + `deploy-run2.log` (second run skipped both packages), `verify-bytes.txt` 9/9 byte-identical, `probe-admin.txt`, `seed-run1.log` + `seed-run2.log` (second run registered nothing). `receipts.tsv` is identical to dev13's row for row (25/25 gas and storage); in `p1d/receipts.tsv` 13 of 43 rows differ by 14-31 gas (block heights stored in the state). Regenerating the table from dev14 changes only the run directory's name, so it stays on dev13 |
| `gnodev/dev15/` | commit `61fcc5b` (the realm grew again: fee warning on every call button, wall filtered on entry, chained preview, (replayed) board rows) | intercept 12,087,791 gas (was 11,215,312), `MaxCycles` 11,100 → 11,090 (`params.gno` follows the receipts), the costliest ROM at `DefaultCycles` 52,193,966 as a private `Run` and 53,096,181 as a first shared press; deploy and seed twice each (`../deploy/gnodev/dev15/`), `verify-bytes.txt` 9/9 |
| `gnodev/dev16/` | commit `385c3cb` (the dev15 table in the realm) | `receipts.tsv` equal to dev15's in gas and storage on all 25 rows, `p1d/receipts.tsv` on all 43, `constants.txt` identical; deploy and seed twice each, `verify-bytes.txt` 9/9 |
| `../deploy/gnodev/dev17/` | commit `385c3cb` | first `scripts/open-final.sh` rehearsal: deploy and seed once, `open-run1.log` (SetShared, then New + one press + SetExhibit, every receipt OK!), `open-run2.log` (all three skipped) |
| `gnodev/dev18/` | commit `357c246` (Reset warning beside every Reset button, full-chain note; `measure-realm.sh` now also sends a worst-case `Reset`) | the run `r/crowdpad/gas_table.gno` is generated from (`scripts/measure.py`): same intercept, slope and `MaxCycles` as dev15; `reset-drawwall` 51,078,494 gas, −554 B, under the New/Fork/Reset pair (70,000,000); deploy and seed twice each, `verify-bytes.txt` 9/9 |
| `gnodev/dev19/` | the P1f realm bytes, deployed from commit `fec263b` (the dev18 table in the realm) | proof that the generated table describes the code that ships: `receipts.tsv` equals dev18's in gas and storage on all 26 rows (block heights differ), `constants.txt` identical; in `p1d/receipts.tsv` 14 of 43 rows differ by 14-31 gas (block heights are stored in the state, as between dev13 and dev14), so regenerating from dev19 would change one printed figure, the finishing press, by 31 gas (15,396,110 → 15,396,141), and the run directory's name; the table stays on dev18. Deploy and seed twice each (second runs skipped both packages and registered nothing), `verify-bytes.txt` 9/9, `probe-admin.txt` = the deployer |
| `../deploy/gnodev/dev20/` | commit `fec263b` + the `open-final.sh` empty-reply fix | `scripts/open-final.sh` on a freshly seeded realm: `open-run1.log` opened the arcade and the exhibit (every receipt OK!), `open-run2.log` skipped all three. The first attempt on this channel stopped before any tx (`vm/qeval` prints an empty string as `( string)`, which the stricter reply check had refused); fixed in the same commit as this row |
| `../deploy/gnodev/dev21/`, `dev22/` | P4: the hero home page (`render_hero.gno`; machine pages still drew the plain screen) and the exhibit path (`scripts/exhibit-path.tsv`) | `scripts/redeploy.sh gnodev dev21` (deploy + seed + open in one command, 18 s): the exhibit was walked to step 20 and showed frame `6279342f9adbd3b1`, the hash recorded on dev20; the second run (`redeploy-20261205T040544Z.log`) sent 0 transactions (both packages skipped, both ROMs found by `RomByHash`, team mark, arcade and exhibit already set). dev22 = the same after the hero polish |
| `gnodev/dev23/` | P4 realm bytes (hero, monitor screens on every page) with the dev18 table | **the run `r/crowdpad/gas_table.gno` is generated from since P4**: the hero made the realm package larger, and every call now costs 86,544 gas more than on dev18 (86,575 for the Fork; storage identical on all 26 rows): `receipts.tsv` + `p1d/receipts.tsv` + `constants.txt` (`maxCycles` stays 11,090, the fit at 300 cycles 52,408,235 ≤ the 53 M budget) |
| `gnodev/dev24/` | the P4 bytes before QA round 1's copy fixes (the dev23 table in the realm) | the same equality check as dev26 below, on those bytes: `receipts.tsv` equals dev23's in gas and storage on all 26 rows and `p1d/receipts.tsv` on all 43, `constants.txt` identical; regenerating from dev24 changes only the run directory's name, so the table stays on dev23 |
| `../deploy/gnodev/dev25/` | P4 after QA round 1 (claim follow-up, the tagline under the H1, scanlines at 10 %) | `scripts/redeploy.sh` again, for screenshots before the gas re-check |
| `gnodev/dev26/` | the bytes after QA round 1 (the dev23 table in the realm) | the same equality check as dev28 below, on those bytes: `receipts.tsv` equals dev23's row by row in gas and storage on all 26 rows and `p1d/receipts.tsv` on all 43 (the copy fixes did not move the per-call cost), `constants.txt` identical, `../deploy/gnodev/dev26/verify-bytes.txt` 10 files same; regenerating from dev26 changes only the run directory's name, so the table stays on dev23 |
| `../deploy/gnodev/dev27/`, `dev29/` | dev26's bytes and dev28's bytes, opened by `scripts/redeploy.sh` (arcade + exhibit) on the long-running gnodev | live local copies for review |
| `gnodev/dev28/` | the realm bytes after QA round 2 (QA round 2: the how-it-works cycles sentence prints the default, the custom-press cap and the shared cap from the realm's constants; the dev23 table in the realm) | proof that the generated table describes the code that ships: `receipts.tsv` equals dev23's row by row in gas and storage on all 26 rows and `p1d/receipts.tsv` on all 43, `constants.txt` identical; source hashes equal dev29's and the `final` rehearsal's (`../deploy/gnodev/*/staged-sha256.txt`); regenerating from dev28 changes only the run directory's name, so the table stays on dev23 |
| `gnodev2/` | **the current realm bytes** (commit 851d5eb), on a second gnodev started with chain id `onyx-1` | the onyx-1 pages as Onyx will print them (`final-opened/render/`), and two measurements: the final path against a rehearsal path with the same bytes (37,243 to 44,933 less gas per successful call; nine rows store 18 bytes less, `Hide` frees 6 fewer) and the rehearsal path against dev23, the table's source (storage equal in all 69 rows, +51,251 gas per successful call); see `gnodev2/README.md` |

## Storage deposit per machine (100 ugnot per byte)

| Call | dev0 (struct) | dev1 / dev5 (snapshot) |
|---|--:|--:|
| New (Maze Walker) | 14,732 B | 8,836 / 8,820 B = 0.88 GNOT |
| New (Crowdpad Title, same owner) | 14,288 B | 8,392 / 8,380 B = 0.84 GNOT |
| Fork (by a second address) | 16,656 B | 11,334 / 11,334 B = 1.13 GNOT |

The snapshot layout costs about 2.8 M more gas per transaction (restore + snapshot): Press with 1 cycle went from
6,593,630 to 9,365,504 gas. That buys 0.5 GNOT less deposit per machine and keeps every machine under the gate.

## Gas bound (`gnodev/dev1/constants.txt`)

- Costliest fuel unit: a ROM of 700 consecutive `D01F` (15-row draw, wrapping, octo profile: no display wait).
  `Run` 340 cycles = 55,099,075 gas, 700 cycles = 103,494,559 → **134,432 gas per cycle**.
- Intercept 9,392,229 gas (tx base + load + restore + snapshot + store).
- **DefaultCycles = 300** = min(600, ⌊(50 M − intercept) / 134,432⌋) rounded down to a multiple of 10.
  Measured directly in dev5: `Run` 300 cycles of the pure-draw ROM = **49,755,036 gas** (≤ 50 M). Both seed ROMs fit: Maze Walker needs ≤ 299 cycles per step
  (boot 292), the title ≤ 199 per press (P1b, `../conformance/`).
- **MaxCycles = 11,080** = ⌊(1.5 B − intercept) / 134,432⌋ rounded down to a multiple of 10.
- Typical presses on the seed ROMs: 9.5–14.7 M gas (dev1 + dev5 `receipts.tsv`, dev2 `demo-presses.txt`).
- New, Reset and Fork create or rewrite a machine: New of the pure-draw ROM used 51,408,822 gas (dev5; 56,692,164 in
  dev1, whose boot batch was 340 cycles), so the pages print `-gas-wanted 70000000` for them and 60,000,000 for Press/Run.
- The probe ROM is uploaded by the admin (so it starts reviewed) and hidden again by the last call of the script.

## A17: fresh key → own machine → first keypress (`gnodev/dev5/onboard.tsv`)

`onboard.sh` creates a brand-new key, funds it with 2 GNOT from the deployer (the faucet stand-in), looks up Maze
Walker's ROM id by hash, calls `New` and `Press(id, 6, 300)` with that key (each checked), then polls the gnoweb page
(60 s cap) until it shows `key 6 read`. Three runs: **2.29–3.15 s** end to end. This is machine time on a local chain with ~0.5 s per transaction. On Onyx
each transaction waits for a block (median gap 3.38 s, Day-0), and the faucet's hCaptcha is a human step;
the Onyx timing is pending the faucet drip.

## Pages (`gnodev/dev5/shots/`)

No horizontal scroll on any route at 390 px; the keypad is a 4×4 table at 1280 px and 390 px (`perRow` = 4,4,4,4 at
both widths; at 390 px the four arrow-labelled keys of Maze Walker wrap their label onto two lines inside the button).
The screen is a base64 SVG `data:` URI, 630 bytes (maze) to 3,154 bytes (title) of `src`. `screen-390-grayscale.png`:
drawn pixels read white, persisted grey, erased pixels as hollow outlines. gnoweb's rendered HTML is 58–77 KB per page.
A keypad link opens gnoweb's `$help` call page prefilled (`id`, `key`, `cycles=300`); the gnokey command gnoweb prints
there uses `-gas-fee 1000000ugnot -gas-wanted 1_000_000_000` (`measurements.json` → `txlink-*`), which is why the
machine page prints the tight figures beside the keypad.

## P1d: shared arcade, exhibit, fork-and-finish, score board, wall, preview, /gas (`gnodev/dev10/`)

`p1d.sh` (run by `onyx-first-deploy.sh` too) drives every P1d feature through `gnokey` on a freshly deployed channel
(dev10 = the build of the P1d QA-round-1 commit; `gnodev/dev10/receipts.tsv` is `measure-realm.sh` on it, `p1d/receipts.tsv` has one row per call, status OK or FAIL with the panic text, and the raw output
sits beside it):

| What | Receipt rows | Result |
|---|---|---|
| `SetShared(Maze Walker)`, a press by player2, the same address again | `set-shared`, `shared-press-p2-1`, `shared-press-p2-2-too-soon` | the second press fails: "slow down: 1 more block(s)" |
| another address presses at once; Run, a 301-cycle press, a fork over the shared id | `shared-press-deployer`, `shared-run-p2`, `shared-press-cycles-301`, `shared-fork-into-p2` | the first succeeds; the other three fail with their reasons |
| exhibit: deployer machine 14 steps in, `SetExhibit`; a non-admin and the shared id are refused | `new-exhibit`, `exhibit-press-*`, `set-exhibit*` | home opens on it |
| player2 forks the exhibit and finishes Maze Walker on the fork (shortest route, 30 steps: `../p1d/maze-solution.txt`, found by `conformance/maze_solve_test.go`) | `fork-exhibit`, `fork-press-*`, `fork-press-after-finish` | `board.txt`: `1 g1jzps… 69 30 7` (on the current bytes the same entry prints `team …`: team keys are unranked, `gnodev2/final/p1d/board.txt`), score 99 − 30 = 69 credited to player2; one more press on the halted machine changes nothing |

Render budget (spec A22, deterministic gas inside `gno test`): `../render/render-budget.tsv`, produced
by `scripts/render-budget.sh` with dense frames (the font sprite piled up by XOR, one key in) on the shared arcade, the exhibit
and all four wall slots: home page 151 KB, 896 M gas, +0.2 s VM time; `m/<id>?preview=k` 325 M; a 3,584-byte ROM's disassembly page 250 M;
every other route at most 367 M, including a free 4-key preview on a machine of the costliest ROM measured on Onyx (700 back-to-back
`D01F`, 1,200 cycles re-run inside the query: 216 M; anyone can upload such a ROM and open its page). The gate is 1,000 M (a third of a node's default 3 B query budget, `DefaultQueryMaxGas`; it
was 300 M until the shared arcade, score board and wall made the home page the heaviest query). A dense frame is not the worst
frame: `scripts/render-budget.sh --stress` (`../render/render-budget-stress.tsv`) runs a checkerboard ROM there instead (1,024
lit one-pixel runs, and each key swaps the frame for its inverse, so the afterglow adds 1,024 erased runs), and the home page then costs 2,367 M gas and 339 KB: inside the 3 B query
budget, over the 1,000 M design gate (the exhibit's preview page 939 M). Only the admin can build that page: it picks the
exhibit and the shared arcade, and the wall shows machines of reviewed ROMs only. On onyx-1 the exhibit and the shared arcade
run Maze Walker, and the gallery lists two ROMs, Maze Walker and the title card (home page, 2026-12-13). `gnodev/dev10/p1d/render-budget.tsv`
is the same routes on the deployed seed content through `vm/qrender` (bytes and wall seconds on gnodev: home 11–12 KB, 0.2 s).
Screenshots at 1280 px and 390 px of home, the shared arcade, the exhibit, a preview, a finished fork, the ROM board and
`/gas`: `gnodev/dev10/p1d/shots/` (no horizontal scroll on any page, `measurements.json`).

`/gas` is generated: `scripts/measure.py` reads `../p1a/gas-vm.tsv` and ONE run (`gnodev/dev10`: `receipts.tsv`, `constants.txt`, `p1d/receipts.tsv`)
into `r/crowdpad/gas_table.gno` (CI runs `measure.py --check`), and fails if `params.gno`'s `defaultCycles`/`maxCycles` disagree
with the receipts. `evidence/p1d/allocs.log`: 0 allocations per 1,000 cycles in three hot loops under both profiles
(`conformance/allocs_test.go`, Go only).

### The fixed cost grew in P1d (`gnodev/dev10/constants.txt`, derived by `scripts/measure.py` from `dev10/receipts.tsv`)

Every call loads the realm package, and the realm doubled in size in P1d (68,624 → ~106 KB stored), so the fixed cost per Press or Run went
from 9,392,229 to **10,856,352 gas** (a call with no machine in it, `hide-drawwall`: 7.63 M → 8.22 M; `press-cycles-1`: 9.40 M → 10.59 M).
`maxGasPerFuel` stays ~134 k (**134,113** from this run's 340 → 700 slope; the P1c figure 134,432 came from dev1).
At `DefaultCycles` = 300 the costliest ROM measured **50,962,527** gas as a private `Run` and **52,796,373** as a first press on the shared
arcade (it also writes the cooldown entry), so the design budget is now 53 M (was 50 M; the old rule would have given 290 cycles and broken
Maze Walker's 299-cycle steps). `MaxCycles` 11,080 → **11,100**. Deposits: New 8,406–9,322 B in dev10 (the exhibit's New in dev11 stored 9,784 B; the pages print 0.98 GNOT = that figure + 5 %), Fork 11,362 B
(1.14 GNOT measured, printed as 1.20 = + 5 %, at the 1.2 gate); a Press stores 0–2,493 B (the printed `-max-deposit` is 400,000 ugnot; the first P1d draft printed 200,000, which a first
shared press or a finishing press exceeds: QA round 1). The P1c sections above keep their dev1/dev5 numbers; this section supersedes them.

`gnodev/dev11/p1d/` is the same rehearsal on the build of the following commit with every call using the flags the pages print
(Press/Run `-gas-wanted 60000000 -gas-fee 60000ugnot -max-deposit 400000ugnot`, everything else 70 M / 70,000 / 1.2 GNOT): 37 calls OK, the 6
intentional refusals FAIL with their messages, the finishing press stored 2,493 B inside the 4,000 B cap, the first Fork 11,362 B inside 12,000.
