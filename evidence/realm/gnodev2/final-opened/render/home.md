height: 0
data: # Crowdpad

A CHIP-8 computer inside a Gno realm. Fork anyone's game and keep playing from where they stopped.

![the exhibit, machine 2: Maze Walker, frame 6279342f9adb](data:image/svg+xml;base64,(SVG elided))

**Validators computed this. No server of ours, no off-chain emulator.** `Render()` only draws the frame from state; this page is gnoweb showing it, with no backend of ours. This is the exhibit, machine [2](/r/nym-crowdpad001/crowdpad/v1:m/2) running “Maze Walker”, 20 moves in, last tx at height 57, frame `6279342f9adb`.

<gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Fork&id=2&into=" label="Fork this position" /> <gno-button href="/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6" label="Try key 6▶ free, no wallet" variant="outline" /> <gno-button href="/r/nym-crowdpad001/crowdpad/v1:m/2" label="Open machine 2" variant="outline" />

**Signing with gnokey?** The Fork, key, Run, New and Reset buttons open gnoweb's call page, and the command it prints overpays: a 1 GNOT fee (`-gas-fee 1000000ugnot`, charged in full). Use the measured flags. Keys and Run: `-gas-wanted 60000000 -gas-fee 72000ugnot -max-deposit 400000ugnot`. New, Fork and Reset: `-gas-wanted 70000000 -gas-fee 84000ugnot -max-deposit 1200000ugnot` ([gas](/r/nym-crowdpad001/crowdpad/v1:gas)).

*White-hot: drawn by the last tx · amber: kept · hollow: erased · bezel: its height and frame hash, in the machine's own font (0x050).*

<gno-columns>

**1 · Press.** A key is a link to a transaction: `Press(id, key, cycles)`.

<gno-columns-sep>

**2 · The chain runs it.** The GnoVM runs 300 CHIP-8 cycles of `p/chip8` (all 35 opcodes decoded, 4 KB RAM) per keypress by default (a custom press on your own machine: up to 11,090; the shared arcade: at most 300) and stores the new machine.

<gno-columns-sep>

**3 · `Render()` draws it.** This page is the realm's `Render()`: each screen is an SVG built from the framebuffer in state. No backend of ours, no indexer.

</gno-columns>

## The exhibit: “Maze Walker” mid-game

Machine [2](/r/nym-crowdpad001/crowdpad/v1:m/2) · 20 moves · 0 forks · WAITING KEY

This position is fork-only: only the admin can press it. Fork it, press on your fork, and finish to get on the board, where outside players rank above the team (own 4 machines already? the exhibit's page can fork it over one of yours). The keypad below is the shared arcade. Storage deposit (paid on top of the fee): at most 1.03 GNOT for New, 1.20 GNOT for Fork (the largest measured deposit plus 5 %).

Share this position (triple-click the quote to select it):

> Crowdpad: Maze Walker, machine 2 at 20 moves (frame 6279342f9adb). Every frame was computed on-chain. Fork this position and keep playing: https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1:m/2

### Score board: “Maze Walker”

No finisher yet: fork this position and be the first. A run finishes when the ROM jumps to itself with V0 = 1; its score is V1.

## The shared arcade: press it yourself

![shared arcade screen](data:image/svg+xml;base64,(SVG elided))

`WAITING KEY · cycle 300 · last tx @ height 15 · 300 cycles`

Anyone can press this machine; nobody owns it. Each address waits 2 blocks between presses, a press runs at most 300 cycles, and there is no Run. When it is HALTED or TRAPPED, anyone can reset it to the ROM it runs. [Open it](/r/nym-crowdpad001/crowdpad/v1:m/1).

| <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=1" label="1" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=2" label="2▲" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=3" label="3" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=12" label="C" /> |
|:-:|:-:|:-:|:-:|
| <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=4" label="4◀" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=5" label="5" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=6" label="6▶" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=13" label="D" /> |
| <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=7" label="7" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=8" label="8▼" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=9" label="9" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=14" label="E" /> |
| <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=10" label="A" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=0" label="0" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=11" label="B" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Press&cycles=300&id=1&key=15" label="F" /> |

## Positions wall: the last moves

| ![machine 2](data:image/svg+xml;base64,(SVG elided)) | ![machine 1](data:image/svg+xml;base64,(SVG elided)) |
|:-:|:-:|
| [2](/r/nym-crowdpad001/crowdpad/v1:m/2) “Maze Walker” · 20 moves · 0 forks | [1](/r/nym-crowdpad001/crowdpad/v1:m/1) “Maze Walker” · 0 moves · 0 forks |
| <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Fork&id=2&into=" label="Fork" /> | <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Fork&id=1&into=" label="Fork" /> |

## Start your own machine

Pick a ROM. `New` creates a machine you own and boots it to its first frame. Storage deposit (paid on top of the fee): at most 1.03 GNOT for New, 1.20 GNOT for Fork (the largest measured deposit plus 5 %). No funds? Get testnet GNOT at the [faucet](https://faucet.gno.land).

<gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=New&romID=1" label="New · Crowdpad Title" /> <gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=New&romID=2" label="New · Maze Walker" /> 

### Find my machines

<gno-form path="owner">
  <gno-input name="addr" placeholder="g1... (your address)" />
</gno-form>

## ROM gallery

| ROM | Author | Licence | Profile | Size | Started |
|---|---|---|---|--:|--:|
| [Crowdpad Title](/r/nym-crowdpad001/crowdpad/v1:rom/1) | the Crowdpad authors | CC0\-1\.0 | vip | 343 B | 0 |
| [Maze Walker](/r/nym-crowdpad001/crowdpad/v1:rom/2) | the Crowdpad authors | CC0\-1\.0 | vip | 491 B | 1 |

---

Crowdpad · CHIP-8 in a Gno realm · [gas](/r/nym-crowdpad001/crowdpad/v1:gas) · [source](/r/nym-crowdpad001/crowdpad/v1$source) · interpreter `p/chip8` (pure, importable)

