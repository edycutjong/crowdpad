# r/crowdpad receipts (P1c)

Every gas, deposit and timing figure the realm prints or the README quotes comes from the files here.
All runs so far are on **gnodev built from the Onyx commit `296f29ac3`** (every gas-relevant parameter equals
onyx-1, see `../day0/onyx-params.txt`). Onyx receipts land in `onyx/` when the deployer key is funded
(`scripts/onyx-first-deploy.sh`).

| Dir | Realm build | What |
|---|---|---|
| `gnodev/dev0/` | first layout: the machine stored as a `chip8.Machine` struct | superseded: a New cost 14,732 bytes (1.47 GNOT) and a Fork 16,656 bytes (1.67 GNOT), over the 1.2 GNOT gate |
| `gnodev/dev1/` | machine stored as its `chip8.Snapshot()` bytes, `Prev` packed to 256 bytes (boot batch was still 340 cycles) | `receipts.tsv` + one raw gnokey output per call; `constants.txt` derives DefaultCycles and MaxCycles |
| `gnodev/dev2/` | same storage layout | `demo-presses.txt`: gas of the demo machines' presses |
| `gnodev/dev5/` | current code (commit `a44b433`; later commits change only comments in `params.gno`; source + staged hashes in `../deploy/gnodev/dev5/staged-sha256.txt`) | full rehearsal of `scripts/onyx-first-deploy.sh`'s steps: `receipts.tsv` (same slope as dev1, plus a direct 300-cycle worst case), `onboard.tsv` (A17), `shots/` (1280 px and 390 px, `measurements.json`) |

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
