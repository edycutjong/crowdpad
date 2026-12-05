height: 0
data: # Crowdpad · machine 2 · “Maze Walker”

![machine 2 screen](data:image/svg+xml;base64,(SVG elided))

`WAITING KEY · cycle 6300 · last tx @ height 57 · 300 cycles · key 2 read`

Frame `6279342f9adbd3b1` · bright = drawn by the last tx, amber = unchanged, hollow = erased by it. Bezel: that tx's height and the frame hash, in this machine's own font (0x050).

<gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=Fork&id=2&into=" label="Fork this position" /> Anyone can fork: you get your own copy of this exact state and play on. Storage deposit (paid on top of the fee): at most 1.03 GNOT for New, 1.20 GNOT for Fork (the largest measured deposit plus 5 %).

**Signing with gnokey?** The Fork, key, Run, New and Reset buttons open gnoweb's call page, and the command it prints overpays: a 1 GNOT fee (`-gas-fee 1000000ugnot`, charged in full). Use the measured flags. Keys and Run: `-gas-wanted 60000000 -gas-fee 72000ugnot -max-deposit 400000ugnot`. New, Fork and Reset: `-gas-wanted 70000000 -gas-fee 84000ugnot -max-deposit 1200000ugnot` ([gas](/r/nym-crowdpad001/crowdpad/v1:gas)).

Share this position (triple-click the quote to select it):

> Crowdpad: Maze Walker, machine 2 at 20 moves (frame 6279342f9adb). Every frame was computed on-chain. Fork this position and keep playing: https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1:m/2

<gno-frame>

#### Fork over one of your machines

Own 4 machines already (the cap)? Put this position on one of them instead: no new deposit, that machine's old state is replaced.

<gno-form exec="Fork">
  <gno-input name="id" value="2" readonly="true" />
  <gno-input name="into" placeholder="id of a machine you own" description="Your machine to overwrite" />
</gno-form>

</gno-frame>

### Try keys first, free

Pick a key: this page shows the frame it would produce, then pick the next one (up to 4 keys in a row). It is computed by this node's VM when the page renders, not a transaction. [Start over](/r/nym-crowdpad001/crowdpad/v1:m/2)

| [1](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,1) | [2](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,2) | [3](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,3) | [C](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,12) |
|:-:|:-:|:-:|:-:|
| [4](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,4) | [5](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,5) | [6](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,6) | [D](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,13) |
| [7](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,7) | [8](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,8) | [9](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,9) | [E](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,14) |
| [A](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,10) | [0](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,0) | [B](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,11) | [F](/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6,15) |

**Preview of 6: computed by this node's VM, not a transaction.**

| Committed frame | If you press 6 |
|:-:|:-:|
| ![committed frame](data:image/svg+xml;base64,(SVG elided)) | ![preview after 6](data:image/svg+xml;base64,(SVG elided)) |

Frame `d7b95c8941a067d3` after the press, `6279342f9adbd3b1` now. Fork this position and press the same key on your fork: the committed frame will have this hash.

### Fork-only

This is the exhibit: it stays at this position so everyone forks the same one, and only the admin can advance it. Fork it above and press on your fork, or try keys for free with the preview above.

<gno-frame>

### Registers

```
V0 24  V1 0C  V2 00  V3 00
V4 00  V5 00  V6 08  V7 04
V8 08  V9 04  VA 4F  VB 00
VC 0A  VD 03  VE 02  VF 00
I  0x364   PC 0x216   SP 0
DT 00     ST 00     cycle 6300
stack empty
```

</gno-frame>

<gno-frame>

### Next instructions

```
0x216  8860  LD V8, V6      <- PC
0x218  8970  LD V9, V7
0x21A  4E02  SNE VE, 0x02
0x21C  79FF  ADD V9, 0xFF
```

</gno-frame>

Owner `g187uq7s…j0eg` (the admin) · 20 moves · 0 forks · ROM [Maze Walker](/r/nym-crowdpad001/crowdpad/v1:rom/2), CC0\-1\.0

---

Crowdpad · CHIP-8 in a Gno realm · [gas](/r/nym-crowdpad001/crowdpad/v1:gas) · [source](/r/nym-crowdpad001/crowdpad/v1$source) · interpreter `p/chip8` (pure, importable)

