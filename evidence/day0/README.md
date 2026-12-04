# Day-0 measurements

Before writing the interpreter we measured what a CHIP-8 machine costs inside a
Gno realm. Every number below comes from a raw file in this folder.

## Toolchain and network

| | value | source |
|---|---|---|
| Network | Onyx testnet, chain id `onyx-1`, RPC `https://rpc.onyx.testnets.gno.land:443` | `onyx-params.txt` |
| Onyx runs | gno `v1.8.1-rc.1`, commit `296f29ac3a70e2110bdc84c0975aa43625b31132` | `misc/deployments/onyx.gno.land/UPGRADES.md` on `chain/mainnet` |
| Local toolchain | `gno`, `gnokey`, `gnodev` built from that same commit (Go 1.25.9 via `GOTOOLCHAIN=auto`) | |
| Gas parameters | every gas-relevant param on gnodev equals Onyx (storage price 100 ugnot/byte, depth costs, tx size cost, gas price 1 ugnot / 1,000 gas) | `onyx-params.txt` |
| Per-tx gas cap | consensus `MaxGas` 3,000,000,000 per block | `onyx-params.txt` |
| Deploy policy | `code_submission_policy = inert`: a new package is parked until the approval oracle enables it; CLA enforcement currently disabled | `onyx-params.txt` |

Receipts in `receipts/gnodev/` and `receipts/gnodev-tight/` were produced on a
local gnodev chain, not on Onyx. The gas meter is the same code with the same
parameters, so gas and storage bytes carry over; fees are computed at Onyx's
current gas price. `onyx-day0.sh` repeats the whole run on Onyx once the key is
funded, writing to `receipts/onyx/`.

## The stub

`stub/r/day0` is a realm with one machine per caller. `Run(n)` executes `n` real
CHIP-8 opcodes through a `switch op & 0xF000` decode. The loop is 7 opcodes long
and includes a 15-row `DXYN` sprite XOR into a `[32]uint64` framebuffer and an
`FX33` write into a `[4096]byte` memory array. `stub/r/day0b` is the same code
with a base64 SVG display path.

## Gas per transaction (`receipts/gnodev/summary.tsv`)

Least-squares fit over 8 runs: **gas ≈ 3,990,565 + 27,016 × opcodes**. The
largest residual is 296,948 gas.

| opcodes in one tx | gas used | fee at 1 ugnot / 1,000 gas, gas-wanted = used |
|---:|---:|---:|
| 100 | 6,989,117 | 0.0070 GNOT |
| 200 | 9,219,648 | 0.0092 GNOT |
| 500 | 17,629,618 | 0.0176 GNOT |
| 1,000 | 30,863,801 | 0.0309 GNOT |
| 2,000 | 57,872,556 | 0.0579 GNOT |
| 5,000 | 139,108,376 | 0.1391 GNOT |
| 10,000 | 274,134,340 | 0.2741 GNOT |
| 20,000 | 544,329,381 | 0.5443 GNOT |

- The 3,000,000,000 per-block cap fits about **110,897 opcodes** in one tx.
- `Press(5, 100)` used 6,357,759 gas.
- Fees are charged on gas *wanted*, not gas used. gnoweb's generated command
  asks for 1,000,000,000 gas (1 GNOT per call), so the quickstart must give a
  tight `-gas-wanted`. `receipts/gnodev-tight/` repeats every call with
  `6,000,000 + 30,000 × n` against `day0b`. All 12 calls succeeded. Every
  `Run`/`Press` used 4,037–4,085 more gas than in run 1 (the longer package
  path), and the second-key `New` used 4,874 more. The first `New` differs by
  759,927 because on `day0b` it replaced an existing machine (storage −35
  bytes), which is a different operation.

## Storage deposit (`receipts/gnodev/new-*.txt`)

| tx | storage delta | deposit at 100 ugnot/byte |
|---|---:|---:|
| `New` (first machine) | 8,491 bytes | 0.849 GNOT |
| `New` (second machine, second key) | 9,473 bytes | 0.947 GNOT |
| `Run(100)` after `New` | 35–45 bytes | 0.0035–0.0045 GNOT |
| `Run(n ≥ 200)` afterwards | 0 bytes | 0 |

A full 4 KB machine per address costs less than 1 GNOT of refundable deposit.

## Display path (`display/`)

Both paths were rendered by the gnoweb built from the Onyx commit and
screenshotted at 1280 px and 390 px (`shots.py`, `display/measurements.json`).

| path | result |
|---|---|
| SVG `data:` URI, percent-encoded | gnoweb drops it: `<img src="">` (`pct-svg-*.png`) |
| SVG `data:` URI, base64 | renders: natural 640×320, shown at 642×322 on desktop and 358×180 at 390 px, no horizontal scroll (`b64-svg-*.png`) |
| Unicode half-blocks in a code block | renders, but with gaps between text lines; at 390 px the block is 648 px wide inside a 358 px box, so it scrolls sideways (`halfblock-*.png`) |

## Input loop (`receipts/gnodev/input-loop.tsv`, `display/txlink-press.txt`)

- The keypad is 16 `txlink` links. Opening `Press` for key 5 shows gnoweb's
  call form with `key = 5` and `cycles = 100` already filled in, at both widths.
- From `gnokey` press to new frame on gnoweb, gnodev took 1,748–1,894 ms over
  5 runs. Most of that is `gnokey` signing and broadcasting: 1,228–1,346 ms.
- Onyx inputs measured on 2026-12-04 (`onyx-blocktime.txt`,
  `onyx-latency.txt`): 200-block median block gap 3.380 s (p90 3.728 s); RPC
  round trip 0.34–0.89 s; gnoweb page 0.07–1.29 s.
- gnoweb at this commit has no wallet button. The `$help` page builds `gnokey`
  commands. In-browser signing goes through the Adena extension's injected
  `DoContract` API.

## Toolchain sanity (`check6-*.log`)

`stub/p/day0sanity` is a 50-case table test plus a direct wraparound test. It
covers `uint8` add/sub with carry and borrow, shifts with the shifted-out bit,
64-bit row XOR with right-edge clipping, and 12-bit address wrap on a
`[4096]byte`.

| runner | result | wall time |
|---|---|---:|
| `gno test -v` | 2/2 tests pass (50 table cases) | 0.62 s |
| `go test -v` (same files renamed `.go`) | 2/2 pass | 2.87 s incl. compile |
| mutation (one expected carry flipped) | `gno test` fails, exit 1 | |

## Reproduce

```bash
# local: gnodev from the Onyx commit, stub loaded via -extra-root
./measure.sh gnodev 127.0.0.1:26657 dev 1
./input-loop.sh gnodev 127.0.0.1:26657 dev http://127.0.0.1:8888 5
python3 shots.py display http://127.0.0.1:8888
# Onyx (needs faucet GNOT on the deployer key)
./onyx-day0.sh
```
