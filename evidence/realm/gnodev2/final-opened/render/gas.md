height: 0
data: # Crowdpad · gas

What a keypress costs, measured. Two kinds of number, never mixed up: **chain receipts** (gas per transaction, from gnodev built at the commit Onyx runs, same gas parameters) and the **GnoVM meter** (gas per CHIP-8 cycle, read inside `gno test`). This page is generated from the receipt files listed at the bottom: `scripts/measure.py` writes `gas_table.gno`, so a number here that is not in a receipt is a bug.

## What a transaction costs

| | Value |
|---|--:|
| Default cycles per press (`DefaultCycles`) | 300 |
| Largest batch one tx accepts (`MaxCycles`) | 11,090 |
| `maxGasPerFuel`: the costliest cycle (a 15-row wrapping `DXYN`) | 134,113 gas |
| Fixed cost of every Press or Run (`intercept`) | 12,174,335 gas |
| Worst case at `DefaultCycles`, a private `Run` of the costliest ROM, measured directly | 52,280,510 gas |
| The same ROM as a first press on the shared arcade (adds the cooldown write) | 53,182,756 gas |
| Design budget that `DefaultCycles` must fit: the private `Run` above | 53,000,000 gas |
| Recommended `-gas-wanted` for any press (covers both rows above) | 60,000,000 gas |
| Seed ROMs at `DefaultCycles` | 11.7-17.9M gas |

`DefaultCycles` is 300: half a virtual second, and the floor Maze Walker needs (up to 299 cycles for one step). The costliest ROM at that batch measured 52,280,510 gas as a private `Run`, under the 53,000,000 gas design budget (Onyx's floor gas price is 1 ugnot per 1,000 gas wanted, so a `-gas-wanted` of N needs a `-gas-fee` of at least N ÷ 1,000 ugnot; the chain raises the price when blocks run above 70 % of their gas target, so the fees printed below carry a 20 % margin, and a tx refused for insufficient fees needs a higher `-gas-fee`). The first press on the shared arcade also writes a cooldown entry, so the 53.2M is for a table holding one other address. That write costs more as the table grows: 0.56M gas more with 4,096 addresses in it (GnoVM gas measured in `gno test`), inside the 6.8M of headroom the printed `-gas-wanted` leaves over the worst press. The straight-line fit `intercept + 300 × maxGasPerFuel` is 52,408,235 gas; the direct measurement is 127,725 gas below it, so the gate is the direct number. `MaxCycles` uses the same fit against half of the 3 B block gas limit. The fixed cost grows with the realm's size, because every call loads the package: 9.4 M before the shared arcade, score board and wall were added, 12,174,335 now.

The fee is the `-gas-fee` you set, paid whole whatever the tx uses (the storage deposit is separate, paid on top and refunded for freed bytes). For the seed ROMs `-gas-wanted 25000000 -gas-fee 30000ugnot` is enough; for an unknown ROM use the safe pair below.

Recommended gnokey flags for any ROM at `DefaultCycles`: Press or Run `-gas-wanted 60000000 -gas-fee 72000ugnot -max-deposit 400000ugnot`; New, Reset or Fork `-gas-wanted 70000000 -gas-fee 84000ugnot -max-deposit 1200000ugnot`. A private Run or custom press of more cycles needs more gas, up to `intercept + cycles × maxGasPerFuel`: 1,499,487,505 gas at `MaxCycles` (11,090), which the press pair does not cover. A gnoweb call link prints `-gas-wanted 1_000_000_000 -gas-fee 1000000ugnot`: 1 GNOT per tx, charged in full; replace both flags with the pair for your batch.

## The fixed cost, itemized

| Part | Gas | Receipt |
|---|--:|---|
| A realm call with no machine in it (tx base, call, one field write) | 8,562,093 | `hide-drawwall` |
| Plus loading the machine, running one cycle, storing it | 3,195,679 | `press-cycles-1` minus `hide-drawwall` |
| A one-cycle Press | 11,757,772 | `press-cycles-1` |

The split is a difference of two different calls, so read it as a bound, not an accounting: a receipt gives one gas number per transaction.

## Gas per cycle, by opcode class

GnoVM meter inside `gno test` (not a chain receipt): `(gas of 5,500 cycles − gas of 500 cycles) / 5,000`, so setup cancels. Costliest first. `DXYN` with the `vip` profile idles to the next frame (display wait), which costs fuel but almost no gas.

| Opcode class | Gas per cycle |
|---|--:|
| `DXYN_15_octo_wrap` | 131,563 |
| `FX65_X15` | 69,953 |
| `FX55_X15` | 69,680 |
| `FX33` | 29,840 |
| `8XYE` | 28,191 |
| `8XY7` | 27,996 |
| `8XY6` | 27,637 |
| `8XY4` | 27,498 |
| `8XY5` | 27,451 |
| `8XY3` | 25,908 |
| `FX29` | 25,766 |
| `8XY2` | 25,636 |
| `8XY1` | 25,363 |
| `EXA1` | 25,057 |
| `FX1E` | 24,716 |
| `FX18` | 24,141 |
| `FX15` | 23,868 |
| `BNNN` | 23,677 |
| `EX9E` | 23,596 |
| `8XY0` | 23,384 |
| `FX07` | 23,318 |
| `CXNN` | 22,760 |
| `9XY0` | 20,374 |
| `5XY0` | 19,294 |
| `1NNN` | 19,071 |
| `ANNN` | 18,702 |
| `2NNN_00EE` | 18,602 |
| `7XNN` | 18,076 |
| `6XNN` | 17,880 |
| `4XNN` | 17,720 |
| `3XNN` | 17,457 |
| `00E0` | 17,112 |
| `DXYN_15_vip` | 10,167 |

The two meters differ on the same instruction: `DXYN_15_octo_wrap` is 131,563 here and 134,113 as `maxGasPerFuel`, 2,550 gas more. That one is the slope between two chain receipts of one ROM (340 and 700 cycles); this table times 5,000 cycles inside `gno test`. The difference is not itemized; the fee flags use the larger, chain figure.

## Ladders (chain receipts)

**Draw-heavy, the worst case**: a ROM that does nothing but 15-row wrapping draws, `Run` n cycles.

| Batch | Gas |
|---|--:|
| Run 10 cycles | 13,623,986 |
| Run 100 cycles | 25,509,099 |
| Run 300 cycles | 52,280,510 |
| Run 340 cycles | 57,772,755 |
| Run 700 cycles | 106,053,270 |

**Typical**: the seed ROMs, one default batch per tx. Idle cycles cost fuel, not gas, so a ROM waiting for a key sits near the fixed cost.

| Transaction | Gas |
|---|--:|
| Press, title card, key 5, 300 cycles | 14,106,524 |
| Press, title card, key C, 300 cycles | 14,113,466 |
| Run, title card, 300 cycles | 11,699,188 |
| Press, Maze Walker, key 8, 300 cycles | 12,451,436 |
| Press, Maze Walker, key 2, 300 cycles | 11,899,876 |
| Press, Maze Walker, key 4, 300 cycles | 14,840,648 |
| Press, Maze Walker, key 6, 300 cycles | 15,745,019 |

**The shared arcade and the press that writes a score** (P1d rehearsal, same run):

| Transaction | Gas | Storage |
|---|--:|---|
| Press on the shared arcade, worst-case ROM, 300 cycles | 53,182,756 |  |
| Press on the shared arcade, Maze Walker (first run) | 17,148,370 | 574 bytes stored |
| Press on the shared arcade, Maze Walker (second run) | 17,751,982 | 2,049 bytes stored |
| The finishing Press (writes the score) | 15,482,685 | 2,493 bytes stored |

**Creating, copying and resetting machines** (boots `DefaultCycles`, stores the machine):

| Transaction | Gas | Storage |
|---|--:|---|
| New (Maze Walker) | 16,703,994 | 9,747 bytes stored |
| New (Crowdpad Title) | 14,016,438 | 8,406 bytes stored |
| New (pure-draw ROM, the worst boot) | 53,032,485 | 8,412 bytes stored |
| Fork (a new address's first machine) | 12,724,944 | 11,362 bytes stored |
| Reset (pure-draw ROM, reboots it) | 51,165,038 | -554 bytes stored |

Storage deposit is 100 ugnot per byte: 1.03 GNOT for New, 1.20 GNOT for Fork.

## When a transaction runs out

- **Out of gas** (`-gas-wanted` too low): the whole tx reverts, no state changes, and the fee is still charged. Raise `-gas-wanted`.
- **OUT OF FUEL** (the batch of cycles ended while the ROM was still running): not an error. Progress is kept and the status line says so; `Run` resumes it.

## No allocations in the hot loop

`go test` (`conformance/allocs_test.go`, log `evidence/p1d/allocs.log`) runs three ROMs under both profiles (a pure-draw loop, an ALU loop, a key-wait loop) and requires 0 allocations per 1,000 cycles. Measured under Go: GnoVM has no allocation counter, so this is a property of the source, not a GnoVM gas figure.

## Receipts

Sources: evidence/p1a/gas-vm.tsv, evidence/realm/gnodev/dev23/{constants.txt,receipts.tsv,p1d/receipts.tsv} (raw tx output beside them), evidence/realm/cooldown/cooldown-gas.tsv.

- [`evidence/p1a/gas-vm.tsv`](https://github.com/edycutjong/crowdpad/tree/main/evidence/p1a/gas-vm.tsv): the per-class table
- [`evidence/realm/gnodev/dev23/constants.txt`](https://github.com/edycutjong/crowdpad/tree/main/evidence/realm/gnodev/dev23/constants.txt): `maxGasPerFuel`, intercept, `DefaultCycles`, `MaxCycles`, derived from the receipts of the same run
- [`evidence/realm/gnodev/dev23/receipts.tsv`](https://github.com/edycutjong/crowdpad/tree/main/evidence/realm/gnodev/dev23/receipts.tsv) and [`evidence/realm/gnodev/dev23/p1d/receipts.tsv`](https://github.com/edycutjong/crowdpad/tree/main/evidence/realm/gnodev/dev23/p1d/receipts.tsv): every transaction above, with the raw `gnokey` output beside them

[Home](/r/nym-crowdpad001/crowdpad/v1)

---

Crowdpad · CHIP-8 in a Gno realm · [gas](/r/nym-crowdpad001/crowdpad/v1:gas) · [source](/r/nym-crowdpad001/crowdpad/v1$source) · interpreter `p/chip8` (pure, importable)

