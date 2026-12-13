<div align="center">
  <img src="docs/assets/icon-animated.svg" alt="Crowdpad icon" width="144">
  <h1>Crowdpad 🕹️</h1>
  <p>Many "on-chain games" keep a few numbers on the chain and leave the computing to a browser or a server: you can't tell whether the chain ran the game, or pick up someone's exact position and play on from it.</p>
  <p><em>A CHIP-8 computer that runs inside a Gno realm. Every keypress is a transaction, the validators compute the next frame, and anyone can fork a game where it stands.</em></p>
  <img src="docs/assets/readme-hero-animated.svg" alt="Crowdpad — A signed keypress lands on the frame: erased pixels drop to hollow afterglow, drawn pixels burn white-hot." width="100%">

  <p><strong>No server of ours, no database, no off-chain emulator.</strong> The interpreter is a pure Gno package (<code>p/chip8</code>), the screen is a realm <code>Render()</code> page, and the keypad is a row of transaction links. (The landing page runs a WebAssembly copy of <code>p/chip8</code> in your tab, to re-check recorded frames and to try moves on a local fork. It cannot sign or send anything.)</p>

  <br/>

  [![Live realm](https://img.shields.io/badge/▶_Live_realm-Onyx_testnet-FFB000?style=for-the-badge)](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1)
  [![For Judges](https://img.shields.io/badge/⚖️_For_Judges-30--second_path-B08D57?style=for-the-badge)](https://crowdpad.edycu.dev/judge/)
  [![Landing](https://img.shields.io/badge/Landing-re--check_31_frames-2A2219?style=for-the-badge)](https://crowdpad.edycu.dev/)
  [![Pitch deck](https://img.shields.io/badge/Pitch_deck-10_slides-2A2219?style=for-the-badge)](https://crowdpad.edycu.dev/deck/)
  [![Demo video](https://img.shields.io/badge/🎬_Demo-Video-ef4444?style=for-the-badge)](https://youtu.be/Csm7l1mp1Wk)

  <br/>

  [![Gnome Tavern Hackathon](https://img.shields.io/badge/🍺_Gnome_Tavern-Hackathon-8b5cf6?style=for-the-badge)](https://dorahacks.io/hackathon/gnome-tavern/detail)
  [![DoraHacks BUIDL](https://img.shields.io/badge/🏗️_DoraHacks-BUIDL-ff7a00?style=for-the-badge)](https://dorahacks.io/build/54355)
  [![dev.to write-up](https://img.shields.io/badge/dev.to-Write--up-0a0a0a?style=for-the-badge&logo=devdotto&logoColor=white)](https://dev.to/edycutjong/the-validators-compute-every-frame-fitting-a-chip-8-computer-inside-a-gno-realm-l29)
  [![Post on X](https://img.shields.io/badge/X-Launch_post-000000?style=for-the-badge&logo=x&logoColor=white)](https://x.com/edycutjong/status/2132230616733413447)

  <br/>

  ![Gno](https://img.shields.io/badge/Gno-v1.8.1--rc.1_·_Onyx_commit_296f29ac3-14110D?style=flat)
  ![Go](https://img.shields.io/badge/Go-1.25-00ADD8?style=flat&logo=go&logoColor=white)
  ![WebAssembly](https://img.shields.io/badge/WebAssembly-p%2Fchip8_in_the_browser-654FF0?style=flat&logo=webassembly&logoColor=white)
  ![Interpreter](https://img.shields.io/badge/CHIP--8-35_opcodes_decoded_·_0NNN_refused_as_in_Octo-4c1?style=flat)
  ![Conformance](https://img.shields.io/badge/conformance-9%2F9_%C2%B7_32%2F32-4c1?style=flat)
  [![License](https://img.shields.io/badge/License-MIT-yellow)](LICENSE)
  [![CI](https://github.com/edycutjong/crowdpad/actions/workflows/ci.yml/badge.svg)](https://github.com/edycutjong/crowdpad/actions/workflows/ci.yml)
  [![Release](https://img.shields.io/github/v/release/edycutjong/crowdpad?sort=semver)](https://github.com/edycutjong/crowdpad/releases/latest)

</div>

---

> **Status.** Live on the Onyx testnet (`onyx-1`) since 2026-12-11: [`gno.land/r/nym-crowdpad001/crowdpad/v1`](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1), interpreter `gno.land/p/nym-crowdpad001/chip8/v0`. The gas table below is read from Onyx receipts ([`evidence/realm/onyx/dev0/`](evidence/realm/onyx/dev0/)). Older figures and stills from before the deploy come from **gnodev built from gnolang/gno commit `296f29ac3`, the commit the Onyx testnet runs**, and each one says where it was measured. The deploy scripts are under [Live Deployment](#️-live-deployment).

## 📸 See it in Action

**Live on Onyx: https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1** (the shared arcade is machine 1, the exhibit machine 2; reading needs no wallet). **Try it free:** [preview key 6 on the exhibit](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6): the node's VM runs 300 cycles while the page renders, no wallet, no transaction.

<p align="center">
  <img src="docs/broll.gif" alt="Left: the live Crowdpad realm on the Gno.land Onyx testnet, Maze Walker after 20 signed key presses, frame hash 6279342f9adbd3b1. Right: the landing page re-running the same 20 presses in WebAssembly, its hash changing each press. At press 20 the screens and hashes are identical: same presses, same frame." width="100%">
</p>

<sub>Real screens, not redrawn: the realm's page on Onyx (gnoweb, dark theme) and one capture of the [landing page](https://crowdpad.edycu.dev) per replay state, played at the page's own pace (230 ms a press). The labels, hash rows, receipt ticker, the = sign and the glow at the match are added on top. The left ticker walks the 21 Onyx receipts in [`evidence/deploy/onyx/final/`](evidence/deploy/onyx/final/) at the replay's pace; the transactions themselves went out between 17:13:41 and 17:16:00 UTC on 2026-12-11, so the ticker is sped up. The right side replays run dev20, recorded on gnodev at the commit Onyx runs (its block numbers are gnodev's); the hash the tab computes at press 20 equals the Onyx exhibit's.</sub>

**Landing page and pitch deck: https://crowdpad.edycu.dev** ([`site/`](site/)). **Judging? https://crowdpad.edycu.dev/judge/** ([`JUDGE.md`](JUDGE.md)) is the 30-second path: what to open on Onyx, every receipt linked to its file, the reproduce commands and the limits. The page loads `p/chip8` compiled to WebAssembly ([`scripts/sitewasm/`](scripts/sitewasm/)), replays run dev20 in your browser and checks every frame against the hash the realm printed: 31 of 31 match, and each SVG is byte-identical to the realm's ([`evidence/site/replay-dev20.log`](evidence/site/replay-dev20.log); CI repeats the check on every push). Then the keypad plays on from the exhibit position as a local fork in the tab, not a transaction.

Maze Walker, four steps in a row, drawn from the realm's own `Render()` SVG on gnodev, with the gas of each step printed on the image. These are steps 27 to 30 of gnodev run dev20, whose 31 receipts and the realm's page after each step are in [`evidence/site/dev20/`](evidence/site/dev20/).

<p align="center">
  <img src="docs/assets/readme-hero.png" alt="Maze Walker on a Crowdpad machine: four consecutive signed keypresses, each moving the player one cell" width="100%">
</p>

The chain of events behind one frame, with every box naming code in this repo ([`docs/architecture.html`](docs/architecture.html) has the step-by-step version):

<p align="center">
  <img src="docs/architecture.png" alt="Crowdpad architecture: a gnoweb page with the machine's screen and a 16-key keypad, a signed transaction, the r/crowdpad realm, and the p/chip8 interpreter" width="100%">
</p>

## 💡 The Problem & Solution

### The Problem

Many "on-chain games" keep a few numbers on the chain and leave the actual computing to a browser or a server. You can't tell whether the chain ran the game or only recorded what a client said had happened, and you can't pick up someone's exact position and play on from it.

### The Solution

Crowdpad runs a whole CHIP-8 computer (4 KB of RAM, 16 registers, a 64×32 screen) on the chain.

- **One keypress is one transaction.** `Press(id, key, cycles)` holds a key, releases it, and runs a batch of CHIP-8 cycles. The validators compute the frames, and the realm stores the machine.
- **Anyone can fork a game.** `Fork(id, into)` copies a machine exactly as it stands (memory, registers, screen, timers, RNG state), so you can take over someone's mid-run position and try the other route. The fork's frame hash equals the source's.
- **The screen is `Render()`.** gnoweb draws the 64×32 frame as an SVG, with a short afterglow on pixels that just changed, and the keypad is sixteen transaction links.
- **Try keys free, no wallet.** Every running machine page previews up to 4 keys ahead, computed by the node's VM while the page renders (not a transaction); while the exhibit is running, the home page has a "Try key … free" button. The preview's frame hash equals the hash of the real `Press` from the same position ([`z_preview`](r/crowdpad/filetests/z_preview_filetest.gno)).
- **The interpreter is a library.** `p/chip8` is pure Gno with no realm state, so any other realm can `import` it ([`z_import`](r/crowdpad/filetests/z_import_filetest.gno) runs the example below from a realm that is not Crowdpad).

Gno already has VM packages (moul's `x/vm`). Crowdpad is about the machine as shared state: you watch it in gnoweb, press it by transaction, and fork any position of a reviewed ROM.

## 🏗️ Architecture & Tech Stack

| Layer | What | Where |
|---|---|---|
| Interpreter | CHIP-8 core: fetch, decode, 34 executing opcodes, quirk profiles, `Press`/`Run`, `Fork`, `Snapshot`/`Restore`, disassembler, SVG | [`p/chip8/`](p/chip8/) (`gno.land/p/nym-crowdpad001/chip8/v0`) |
| Realm | ROM registry (AVL tree, licence field), private machines (4 per address), shared arcade with cooldown, exhibit and score board, `/gas` page | [`r/crowdpad/`](r/crowdpad/) (`gno.land/r/nym-crowdpad001/crowdpad/v1`) |
| UI | gnoweb itself: `Render()` markdown, an SVG screen, `txlink` buttons | no web server in this repo |
| ROMs | Two original ROMs in Octo assembly, CC0-1.0 | [`roms/`](roms/) |
| Tests | `gno test` and `go test` on the same files, realm filetests, third-party conformance oracles, mutation checks | [`p/chip8/*_test.gno`](p/chip8/), [`r/crowdpad/filetests/`](r/crowdpad/filetests/), [`conformance/`](conformance/) |

Gno, `gnodev` and `gnokey` are built from gnolang/gno at the Onyx commit `296f29ac3` (`v1.8.1-rc.1`). The target is Onyx testnet (chain id `onyx-1`, RPC `https://rpc.onyx.testnets.gno.land:443`).

### Pages the realm serves

| Path | Page |
|---|---|
| `…/crowdpad/v1` | home: the exhibit as a monitor drawn from state (its committed frame with the last move's afterglow; the tx height and frame hash on the bezel, drawn with the machine's own font sprites), Fork and a free key-preview button, how a keypress becomes a frame, the exhibit's score board and share line, the shared arcade, the positions wall, start a machine, the ROM gallery |
| `…/crowdpad/v1:m/<id>` | a machine: the same monitor, status, a share line (the position, or the finish and its score), fork, free key preview, keypad (the exhibit is fork-only: no keypad), registers |
| `…/crowdpad/v1:rom/<id>` | a ROM: metadata, disassembly, hexdump |
| `…/crowdpad/v1:owner?addr=g1…` | an address's machines |
| `…/crowdpad/v1:gas` | measured gas, generated from receipts |

## ⛓️ Live Deployment

Live on Onyx: [https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1) (deploy log: [`evidence/deploy/onyx/final/`](evidence/deploy/onyx/final/)). The deploy is scripted and idempotent; it was rehearsed on gnodev at the Onyx commit (`evidence/deploy/gnodev/`) and on the Onyx rehearsal path `dev0` (`evidence/deploy/onyx/dev0/`) first:

```bash
scripts/onyx-first-deploy.sh dev0                 # funds check, deploy to a rehearsal path, receipts
scripts/redeploy.sh onyx final                    # deploy + seed + open the arcade and the exhibit, one idempotent command
```

`scripts/redeploy.sh` is also the testnet-reset plan: a second run sends no transaction, and after a reset it rebuilds the same realm. The exhibit is Maze Walker after the 20 key presses in [`scripts/exhibit-path.tsv`](scripts/exhibit-path.tsv); before each press the script reads the machine's frame hash from the chain to find its step, and the filetest [`z_replay`](r/crowdpad/filetests/z_replay_filetest.gno) replays the same keys in a fresh realm and gets the same 21 hashes.

Final paths: `gno.land/p/nym-crowdpad001/chip8/v0` and `gno.land/r/nym-crowdpad001/crowdpad/v1`. Deployed Gno packages can't be changed, so a defect means a new versioned path. Reading any page needs no wallet. Playing needs a funded testnet key.

**What the admin key can and cannot do.** The admin is the constant `deployer` in [`crowdpad.gno`](r/crowdpad/crowdpad.gno), with no setter. It can review or hide ROMs (`Hide`), change a ROM's name, author, licence, profile and key map but not its bytes (`Relabel`), point the shared arcade at a reviewed ROM and reboot it (`SetShared`), set the arcade's cooldown (0 to 1,000 blocks), pick the exhibit from machines it owns (`SetExhibit`) and mark team keys (`SetTeam`). It cannot press, run, reset or fork over anyone else's machine (`mustOwn`), and no function changes a ROM's bytes or deletes a machine or a score.

| Transaction on `onyx-1` | Block | Tx hash | Receipt |
|---|--:|---|---|
| `addpkg` `p/nym-crowdpad001/chip8/v0` | 1,786,733 | `vYQSdtSllW72nF8OQin7jI+Rfa6y6SakEFa2z0uy8R4=` | [`addpkg-chip8.txt`](evidence/deploy/onyx/final/addpkg-chip8.txt) |
| `addpkg` `r/nym-crowdpad001/crowdpad/v1` (live 44 s later, after Onyx's approval oracle) | 1,786,736 | `TC7ypbhFeccA7l2ALSog7MCuECXMdQQ9uMoniD3WS5A=` | [`addpkg-crowdpad.txt`](evidence/deploy/onyx/final/addpkg-crowdpad.txt), [`summary.tsv`](evidence/deploy/onyx/final/summary.tsv) |
| 20th exhibit `Press` (machine 2 reaches frame `6279342f9adbd3b1`) | 1,786,803 | `odkNvHS+rL+Jk2KJPCLbzhadJtSp6ePXMeu0fE8qMMQ=` | [`open-exhibit-press-20.txt`](evidence/deploy/onyx/final/open-exhibit-press-20.txt) |

The deploy script read the realm's 10 files back from the chain (`vm/qfile`) and found them identical to the staged copy ([`verify-bytes.txt`](evidence/deploy/onyx/final/verify-bytes.txt)); the staged files' SHA-256 equal this repo's `p/chip8` and `r/crowdpad` sources ([`staged-sha256.txt`](evidence/deploy/onyx/final/staged-sha256.txt)). On 2026-12-13 the read-only liveness check read all 15 deployed files back from the chain and matched each SHA-256 to that record ([`readback-2026-12-13.txt`](evidence/deploy/onyx/final/readback-2026-12-13.txt)).

GitHub's **Deployments** panel tracks two environments: `production` is the landing page, deployed to Vercel by [`deploy.yml`](.github/workflows/deploy.yml) whenever `site/` changes, which then checks that the live bytes equal `site/`; `onyx-1` is recorded only when [`onyx-liveness.yml`](.github/workflows/onyx-liveness.yml) (daily, every 3 hours from 17 to 22 December, read-only, [`scripts/onyx-liveness.py`](scripts/onyx-liveness.py)) finds the six judge pages on gnoweb answering with the expected frames and nothing failing. The same run asks the public RPC for the key-6 preview (`vm/qrender`) and reads the 15 deployed files back (`vm/qfile`) to compare their SHA-256 with the deploy record. Onyx's public RPC is sometimes slow: a check it does not answer is marked inconclusive and the run ends with a warning; only a 404, a wrong frame, different bytes, or every Crowdpad page failing while another realm on the same gnoweb answers fail it. On every push, CI also checks that this repo's 15 `p/chip8` and `r/crowdpad` source files hash to the deploy record (`onyx-liveness.py --repo-only`).

## 🚀 Getting Started

### Quickstart

0. **No wallet?** On the home page, press *Try key … free*: the exhibit's next frame is computed while the page renders. Chain up to 4 keys on the machine page; to make a chain real, fork and press the same keys in order, one transaction each.
1. **Get testnet GNOT** at the [faucet](https://faucet.gno.land). A first machine's storage deposit measured 0.97 to 0.98 GNOT on Onyx for `New` (Maze Walker: 9,744 B on the rehearsal path, 9,772 B for the live exhibit, [`open-exhibit-new.txt`](evidence/deploy/onyx/final/open-exhibit-new.txt)); the realm's pages print a cap of 1.03 GNOT for `New` and 1.20 GNOT for `Fork`, and each press needs gas fees (see [the gas table](#-engineering-rigor)).
2. **Open the realm in gnoweb** at `onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1` and pick a ROM under *Start your own machine*. `New` creates a machine you own and boots it to its first frame.
3. **Press a key.** Each key on the machine page is a link to gnoweb's call page. It prints the `gnokey` command, or you can send it yourself:

```bash
gnokey maketx call \
  -pkgpath gno.land/r/nym-crowdpad001/crowdpad/v1 \
  -func Press -args <machine-id> -args 6 -args 300 \
  -gas-wanted 60000000 -gas-fee 72000ugnot \
  -max-deposit 400000ugnot \
  -broadcast -chainid onyx-1 \
  -remote https://rpc.onyx.testnets.gno.land:443 \
  YOURKEY
```

The next frame is on the machine page when the transaction confirms. On onyx-1, timed once, a fresh key got from nothing to its first keypress's frame on gnoweb in 40,956 ms: 6,875 ms for the keypress to confirm and 9,083 ms more for gnoweb to show the frame; the rest was making the key, funding it and `New` ([`evidence/realm/onyx/dev0/onboard.tsv`](evidence/realm/onyx/dev0/onboard.tsv)). On gnodev the same path took 2.29 to 3.15 seconds in three runs ([`evidence/realm/gnodev/dev5/onboard.tsv`](evidence/realm/gnodev/dev5/onboard.tsv)); that is gnodev's block time, not Onyx's.

> The `gnokey` command printed by gnoweb's call page asks for `-gas-wanted 1_000_000_000 -gas-fee 1000000ugnot`, and the chain charges the whole `-gas-fee` you set. As printed, every press costs 1 GNOT. The flags above are the measured ones, and the machine page prints them too. A call that reverts still pays its fee: a shared-arcade key pressed before your cooldown is over (the page cannot know who is reading it), a key on a machine you do not own, or `Fork` of a machine whose ROM is unreviewed or hidden.

### Check the free preview against the chain (two transactions)

The free preview [`:m/2?preview=6`](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6) computes key 6 on the exhibit without a transaction and shows frame `d7b95c8941a067d3`. Fork the exhibit, press 6 on your fork, and your machine should commit that frame. The filetest [`z_preview`](r/crowdpad/filetests/z_preview_filetest.gno) does exactly this in a fresh realm (another address forks the exhibit at step 20, presses 6, and gets `d7b95c8941a067d3`, equal to the preview); we have not sent these two transactions on `onyx-1` ourselves. They need up to 1.36 GNOT: the 1.20 GNOT deposit cap of `Fork` plus both fees.

```bash
R=gno.land/r/nym-crowdpad001/crowdpad/v1; RPC=https://rpc.onyx.testnets.gno.land:443
gnokey maketx call -pkgpath $R -func Fork -args 2 -args "" \
  -gas-wanted 70000000 -gas-fee 84000ugnot -max-deposit 1200000ugnot \
  -broadcast -chainid onyx-1 -remote $RPC YOURKEY        # prints ("<id>" string): your fork
gnokey maketx call -pkgpath $R -func Press -args <id> -args 6 -args 300 \
  -gas-wanted 60000000 -gas-fee 72000ugnot -max-deposit 400000ugnot \
  -broadcast -chainid onyx-1 -remote $RPC YOURKEY
gnokey query vm/qeval -data "$R.FrameHash(\"<id>\")" -remote $RPC   # ("d7b95c8941a067d3…" string)
```

### Run it all locally

Needs Go 1.25+ and `gno` built from gnolang/gno at `296f29ac3` (`GNOROOT` pointing at that checkout), the way CI installs it:

```bash
git clone https://github.com/gnolang/gno ~/gno && git -C ~/gno checkout 296f29ac3
(cd ~/gno && go install ./gnovm/cmd/gno) && export GNOROOT=~/gno
git clone https://github.com/edycutjong/crowdpad && cd crowdpad
scripts/test.sh          # gno test + gno lint + realm filetests + exhibit replay check + /gas check + go test on the mirror
scripts/conformance.sh   # the third-party oracles (needs a C compiler)
scripts/mutate.sh        # 35 deliberate bugs against the tests
scripts/mutate.sh realm  # 14 loosened realm guards against the filetests
```

### Use the interpreter from your own realm

The example below runs in the GnoVM from a realm that is not Crowdpad: [`r/crowdpad/filetests/z_import_filetest.gno`](r/crowdpad/filetests/z_import_filetest.gno) holds it verbatim, boots Maze Walker and prints `WAITING FOR KEY 7aef28ca…`, the same frame as step 1 of the exhibit path. The import path is `gno.land/p/nym-crowdpad001/chip8/v0`.

```go
import chip8 "gno.land/p/nym-crowdpad001/chip8/v0"

func demo(rom []byte) string {
	q, _ := chip8.Profile("vip")                 // "vip" or "octo": the quirk presets
	m, err := chip8.New(rom, q, chip8.RomSeed(rom)) // a *Machine; the seed feeds CXNN
	if err != nil { panic(err) }
	m.Run(300)                                   // 300 cycles, no key held
	used, st := m.Press(6, 300)                  // hold key 6, release, run the rest of 300 cycles
	_ = used                                     // st is Running, WaitingKey, Halted, Trapped or OutOfFuel
	return st.String() + " " + m.FrameHash()     // m.Pixel(x, y) reads the 64x32 screen
}
```

`m.Fork()` copies the machine, `m.Snapshot()` and `m.Restore(b)` serialise it, and `chip8.SVG(m.FB, prev)` draws the frame.

## 📊 Engineering Rigor

### Tests

| Suite | Count | How to run |
|---|---|---|
| `p/chip8` unit tests | 22 tests, run under **both** `gno test` and `go test` (same files); the opcode table has 98 cases over 35 opcodes, at least 2 per opcode | `scripts/test.sh` |
| `r/crowdpad` realm filetests | 15 files, all pass ([`test-sh.log`](evidence/test/test-sh.log)) | `scripts/test.sh` |
| Conformance | 9 of 9 test-ROM cases, 32 of 32 differential traces, 3,000 random programs with 0 mismatches (below) | `scripts/conformance.sh` |
| Mutation check | 35 deliberate bugs, 35 caught by the unit tests ([`mutation-unit.log`](evidence/conformance/mutation-unit.log)); 14 loosened realm guards (owner, admin, review, cooldown, caps, canonical ids, the finish rule, the same bytes once), 14 caught by the realm filetests ([`mutation-realm.log`](evidence/conformance/mutation-realm.log)) | `scripts/mutate.sh`, `scripts/mutate.sh realm` |

### Conformance

No reference emulator was written by us. Oracle 1 is seven third-party **test ROMs** (five self-checking ones, whose verdict is drawn on their own screen, and two that draw a known logo), each screen compared pixel for pixel with the screenshot its author published. Oracle 2 is a third-party emulator ([c-octo](https://github.com/JohnEarnest/c-octo), MIT), traced instruction by instruction. The full tables are in [`evidence/conformance/conformance.md`](evidence/conformance/conformance.md), generated from a real run.

| Oracle | What it runs | Result |
|---|---|---|
| 1: test ROMs, `vip` profile | Timendus chip8-test-suite v4.3 (logo, IBM logo, corax+, flags, quirks, keypad ×3) and corax89's `test_opcode` | **9 / 9** match their upstream image, 0 of 2,048 pixels differ in every case |
| 2: random programs vs c-octo | 1,500 random CHIP-8 programs per profile (16 to 255 words, 0 to 3 keys held, seed 20261207) | **0 mismatches** in 1,073,746 instructions (`vip`) and 1,073,577 (`octo`), compared before every instruction |
| 2: differential traces vs c-octo | the same ROMs plus our two ROMs, under both profiles, plus hand-written divergence cases (D rows: known differences from c-octo, D1 to D5 stopped on purpose, D6 an in-contract edge case) | **32 / 32** pass: 20 ROM traces identical in PC, opcode, registers, `I`, stack depth and timers before every instruction and in the final screen, plus 12 hand-written cases (D1–D6 on both profiles): 10 stop where `p/chip8` deliberately differs, and 2 are an in-contract edge case compared to the end |

Not covered: the oracles don't compare the whole of memory, or `Run`/`Press` batching (oracle 1 and the unit tests cover those), and the CXNN stream is checked only for consistency, not as independent evidence of randomness. [`evidence/conformance/README.md`](evidence/conformance/README.md) lists what the oracles miss.

### Opcodes and quirks

`p/chip8` decodes all 35 CHIP-8 opcode patterns: 34 execute and `0NNN` (a native machine-code call) traps, the way Octo refuses it.

| Group | Opcodes |
|---|---|
| Flow | `1NNN` `2NNN` `00EE` `BNNN` `3XNN` `4XNN` `5XY0` `9XY0` `EX9E` `EXA1` |
| Registers and ALU | `6XNN` `7XNN` `8XY0`–`8XY7` `8XYE` `CXNN` |
| Memory and screen | `00E0` `ANNN` `DXYN` `FX1E` `FX29` `FX33` `FX55` `FX65` |
| Timers and input | `FX07` `FX0A` `FX15` `FX18` |

SCHIP and XO-CHIP opcodes trap (`FaultUnknownOpcode`, or `FaultMachineCode` for their `00xx` ones). Other faults: stack overflow (16 levels) and return with an empty stack.

`CXNN` draws from a xorshift64 whose state is part of the machine. The realm seeds it from the ROM (`Load(rom, q, 0)` takes `RomSeed`, the first 8 bytes of the ROM's SHA-256), so every machine of a ROM draws the same numbers, and a preview or a fork reproduces them exactly. It is predictable on purpose, since every validator must compute the same frame: do not build a game on its secrecy ([`chip8.gno`](p/chip8/chip8.gno), [`machines.gno`](r/crowdpad/machines.gno)).

CHIP-8 interpreters disagree on six behaviours, so each is a flag in `Quirks`. Two profiles are built in (values from Octo's presets, [`p/chip8/quirks.gno`](p/chip8/quirks.gno)). Only `vip` is confirmed by the test ROMs.

| Quirk | `vip` | `octo` | When true |
|---|---|---|---|
| `VFReset` | true | false | `8XY1`/`8XY2`/`8XY3` set `VF = 0` |
| `MemIncI` | true | true | `FX55`/`FX65` leave `I = I + X + 1` |
| `DisplayWait` | true | false | `DXYN` waits for the next frame (one sprite per frame) |
| `Clipping` | true | false | sprite pixels past an edge are dropped (false: they wrap) |
| `ShiftVY` | true | true | `8XY6`/`8XYE` shift `VY` into `VX` |
| `JumpVX` | false | false | `BXNN` jumps to `XNN + VX` (false: `NNN + V0`) |
| `CyclesPerFrame` | 10 | 10 | 600 cycles = 1 virtual second (timers tick at 60 Hz) |

### Gas

Measured by sending real transactions to Onyx (`onyx-1`), on the rehearsal channel `gno.land/r/nym-crowdpad001/dev0/crowdpad/v1`. Every row is read from a receipt file by `scripts/measure.py`, and `scripts/measure.py --check` (run by CI) fails if the realm's `/gas` page and the receipts disagree. Source run: [`evidence/realm/onyx/dev0/`](evidence/realm/onyx/dev0/). The earlier local runs are kept for comparison: [`evidence/realm/gnodev/dev23/`](evidence/realm/gnodev/dev23/) (gnodev at the Onyx commit) and [gnodev2](evidence/realm/gnodev2/README.md) (a local chain with chain id `onyx-1`). The live path has receipts of its own from opening the arcade ([`evidence/deploy/onyx/final/`](evidence/deploy/onyx/final/)), and they run a little higher than the rehearsal rows below: the same first move (key 6 on a fresh Maze Walker machine, 300 cycles) cost 15,982,841 there against 15,789,060 on dev0, `New` cost 17,070,466 gas and 9,772 B against 16,748,318 and 9,744 B, and the exhibit's 20 presses took 14,197,127 to 17,265,759. A local rehearsal (gnodev2) had predicted the opposite, 37,243 to 44,933 less, so the table stays on the measured dev0 run and the live receipts sit beside it. Both are far inside the printed flags (`-gas-wanted 60000000` for a key or Run, 70,000,000 for `New`/`Fork`/`Reset`); the 53,226,764 worst case below is a dev0 measurement.

| Transaction | Gas | Storage written |
|---|--:|--:|
| `Press` / `Run`, title card, 300 cycles | 11,743,201 to 14,162,097 | |
| `Press`, Maze Walker, 300 cycles | 11,943,889 to 16,099,665 (it varies from move to move) | |
| `Press` on the shared arcade, Maze Walker (second run) | 17,601,454 | 2,049 B |
| The finishing `Press` (writes the score) | 15,536,319 | 2,490 B |
| `New` (Maze Walker) | 16,748,318 | 9,744 B |
| `New` (title card) | 14,060,742 | 8,403 B |
| `Fork`, a new address's first machine | 12,768,107 | 11,359 B |
| `Press` of the **costliest ROM we measured** at the default batch, shared arcade | 53,226,764 | |

Across all 58 Maze Walker presses of 300 cycles sent on onyx-1 (the table's rows, the full-route rehearsal in [`p1d/`](evidence/realm/onyx/dev0/p1d/receipts.tsv) and the live exhibit's 20), gas ran from 11,943,889 to 17,927,014. Costs grow about linearly with cycles (run onyx dev0 on onyx-1, like the table). The line fitted through two `Run`s of the costliest ROM we measured (back-to-back 15-row wrapping sprites, the costliest instruction measured) is 12,218,348 gas per call (the transaction base plus loading, restoring and storing the machine) plus at most **134,113 gas per cycle** on a private machine. That 12,218,348 is the line's intercept, not a floor every call pays: a title-card `Run` of 300 cycles used 11,743,201. Nor is the line a ceiling: it is a planning estimate through two points (340 and 700 cycles), and the same ROM's three other `Run`s (10, 100 and 300 cycles) fall within 1% of it, the 10-cycle one above it. The `:gas` page labels it the fixed cost of every call, a wording in deployed code. A press on the shared arcade also writes the cooldown and its state, so its worst case measured 53,226,764 at 300 cycles (the row above). Defaults: `DefaultCycles` 300 per tx, `MaxCycles` 11,090 (where the fitted line reaches 1.5 B gas, half the 3 B block limit that also caps one transaction; extrapolated, as the largest batch measured is 700 cycles). The `-gas-wanted 60000000` the realm's pages print covers the default batch (at most 52,452,248 at 300 cycles on a private machine by this fit, 53,226,764 measured on the shared arcade); a custom batch needs at least 12,218,348 + 134,113 × cycles by this estimate, plus headroom: no custom-batch bound has been measured. The comment at the top of [`params.gno`](r/crowdpad/params.gno) still quotes the earlier gnodev fit (dev18, 12,087,791 gas per call); the `:gas` page prints the Onyx dev0 fit, 12,218,348. Both give `MaxCycles` 11,090, which `measure.py --check` checks, and the comment is in a deployed file, so it stays until a new version.

| Opcode class (per cycle, GnoVM) | Gas |
|---|--:|
| `DXYN` 15 rows, wrapping (`octo`) | 131,563 |
| `DXYN` 15 rows, `vip` (display wait: each draw is followed by idle cycles to the next frame, averaged in) | 10,167 |
| `FX65` / `FX55`, X = 15 | 69,953 / 69,680 |
| `FX33`, `8XYE`, `8XY7`, `8XY6` | 29,840, 28,191, 27,996, 27,637 |
| ALU `8XY0`–`8XY5` | 23,384 to 27,498 |
| Flow, `6XNN`, `7XNN`, `ANNN`, `1NNN`, `2NNN`+`00EE`, `3XNN`, `4XNN` | 17,457 to 19,071 |
| `00E0` | 17,112 |

Per-class numbers are from [`evidence/p1a/gas-vm.tsv`](evidence/p1a/gas-vm.tsv). The whole table, with the flags the gnoweb page prints, is on the realm's `:gas` page.

### Honest limits

1. **A testnet, timed once.** Wall-clock time on Onyx was timed once: a keypress took 6,875 ms to confirm, and its frame showed on gnoweb 9,083 ms after that. The run is [`evidence/realm/onyx/dev0/onboard.tsv`](evidence/realm/onyx/dev0/onboard.tsv) (a fresh key to that frame: 40,956 ms, funded by a transfer, not the hCaptcha faucet). The gas and storage figures above are Onyx receipts, but the landing page's replay and the stills marked gnodev were recorded on gnodev at the Onyx commit. Onyx block time and gas price were sampled on Day 0 (median block gap 3.38 s over 200 blocks; 1 ugnot per 1,000 gas, [`evidence/day0/`](evidence/day0/)), not under Crowdpad transactions. Onyx runs a new package only after an automated approval oracle has typechecked it; the final realm went live 44 s after its `addpkg` ([`summary.tsv`](evidence/deploy/onyx/final/summary.tsv)).
2. **Wallets.** gnoweb at this commit has no wallet button, only the printed `gnokey` command. Signing from the Adena browser wallet has not been verified.
3. **CHIP-8 only.** SCHIP and XO-CHIP programs trap. Only the `vip` profile is confirmed by the test ROMs, and `octo` is checked against c-octo only.
4. **One key per transaction.** There is no input between transactions, and the game clock advances only when someone sends one.
5. **Oracle gaps.** See the conformance section: memory is not compared whole, and the oracles do not see stack depth beyond c-octo's own 12.
6. **Known defects in the deployed version.** A deployed package cannot be edited, so these stay on `crowdpad/v1` until a new version, and we are not deploying one before judging: every receipt, frame hash and capture here points at `crowdpad/v1`. Each says whether the paths above reach it today. **Board order:** the score board orders team and outside rows when each score is written, so changing `SetTeam` for an address that already has a score can print a row out of order, or drop the wrong one from a full board. Not reached: the admin is always team (`IsTeam`), the team's second key was marked before it played ([`seed-team.txt`](evidence/deploy/onyx/final/seed-team.txt)), and on 2026-12-13 the onyx-1 board was empty. **Preview wording:** on the exhibit, a preview of several keys says to press "the same key" on your fork; it takes the same keys, in order. **Try-key button:** the home page's *Try key … free* button writes the ROM's key label without the filter the keypad buttons use, so a reviewed ROM's key map could break that button's markup. Not reached: only reviewed ROMs reach the exhibit or the shared arcade, and the reviewed key maps are Maze Walker's `2:▲ 4:◀ 6:▶ 8:▼` and none. **Hidden ROMs:** a hidden ROM's machine page still shows a Fork button that reverts. Not reached: the two ROMs on these paths are listed in the gallery, not hidden. **Forked finish:** a fork of a finished machine records no score (`Fork` clears `Scored`; the board credits only the transaction that ran the finish), yet its page still offers *Share this finish* with a quote that says "I finished" and gives the source's score and moves. Reachable once a machine has finished. **Admin:** the admin address is fixed in the source. **Stale comments:** four comments in the deployed source no longer match the code: `Rom.Reviewed` and `Hide` say reviewed ROMs are listed "with a thumbnail" (the gallery is a table without images), `WaitingKey` says "No cycles burn while waiting" (the rest of the batch passes as idle time, see Writing a ROM), the doc comment of `group` sits on `atoiOr0` in `gas.gno`, and `MachinesOf` names `z_ids` for the cross-realm write test, which is `z_readonly`; `params.gno`'s intercept is covered under Gas.
7. **State only grows.** Machines are never deleted, so their storage deposit stays locked (there is no Close); each address may own 4 machines and upload 10 ROMs. The shared arcade's cooldown table keeps every address that has pressed it: the gas of a first press, measured inside `gno test`, rose from 4,479,655 with one address in it to 5,039,672 with 4,096 ([`cooldown-gas.tsv`](evidence/realm/cooldown/cooldown-gas.tsv)), inside the printed flag's 6.8 M headroom. Rendering grows with what machines show: with checkerboard frames on the exhibit, the shared arcade and the wall, the home page costs 2,367 M gas to render ([`render-budget-stress.tsv`](evidence/render/render-budget-stress.tsv)), inside a node's default 3,000 M query budget but over the 1,000 M we design for; only the admin can put such frames there.


## 🧪 Testing & CI

```bash
scripts/test.sh                     # everything in one command
gno test -v ./p/chip8               # interpreter, in the GnoVM
gno test -v ./r/crowdpad            # realm filetests
python3 scripts/measure.py --check  # the /gas page matches its receipts
scripts/render-budget.sh            # every page stays under its size and gas budget
```

CI ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) installs gno at the Onyx commit and runs the same scripts. Four more workflows: [`release.yml`](.github/workflows/release.yml) (release-please: Conventional Commits → a release PR → a tagged GitHub Release with the deployable `.gno` files and their SHA-256 attached), [`pr-title.yml`](.github/workflows/pr-title.yml) (PR titles must be Conventional Commits), [`deploy.yml`](.github/workflows/deploy.yml) (the landing page to production) and [`onyx-liveness.yml`](.github/workflows/onyx-liveness.yml) (the read-only `onyx-1` check). `python3 scripts/site-check.py` checks that the judge page and [`JUDGE.md`](JUDGE.md) carry the README's one-sentence claim, and, given a URL, that the live site serves the bytes in `site/`.

CI also runs the conformance script, the 35-mutant check, the 14 realm-guard mutants and a checksum-pinned full-history gitleaks scan. [`SECURITY.md`](SECURITY.md), [`CONTRIBUTING.md`](CONTRIBUTING.md) and [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) say how to report a problem or send a change. The latest `scripts/test.sh` run (59 PASS lines: 22 `p/chip8` tests and 15 realm filetests under `gno test`, then the same 22 tests under `go test`) is in [`evidence/test/test-sh.log`](evidence/test/test-sh.log) (2026-12-13, on the commit whose `r/` and `p/` files are the deployed ones; the 2026-12-05 run is [`evidence/p5b/test-sh.log`](evidence/p5b/test-sh.log)); an earlier local run of the whole CI (55 PASS lines when the realm had 11 filetests, 35/35 mutants caught, gitleaks clean over the full history) is in [`evidence/p3/`](evidence/p3/).

## 📖 Writing a ROM

A ROM is a CHIP-8 program of 2 to 3,584 bytes (4,096 minus the 512-byte start address). Write it in [Octo](https://github.com/JohnEarnest/Octo) and assemble with `node octo/octo game.8o game.ch8` (see [`scripts/roms.sh`](scripts/roms.sh)). The two ROMs in [`roms/`](roms/) are worked examples with comments.

**The input contract.** A keypress is one transaction, so the contract is a little different from a keyboard:

- `Press(id, key, cycles)` holds the key down for `min(cycles, 6 frames)` (60 cycles at the default clock), releases it, then runs the rest of the batch. Keys are `0` to `F`.
- While the key is down, `EX9E`/`EXA1` see it. A program waiting in `FX0A` latches the key, and the **release completes the wait**, so one transaction is one key event.
- Wait for input with `FX0A` between steps. While it waits no instruction runs: the rest of the batch passes as idle time in one step (the timers keep ticking). Only a key ends the wait; `Run` continues a machine that ran out of fuel.
- Display: 64×32. Between transactions the machine does not run, so animations advance only inside a batch (`DefaultCycles` = 300, half a virtual second).

**The finish convention** (the score board): on reaching its goal, set `v0 = 1` and `v1 = score` (0 to 255), then jump to yourself (`1NNN` to its own address). The realm reads this as a finished game, records the score for the score board. Maze Walker scores `99 − steps`; its shortest route is 30 steps (breadth-first search over the player's positions, [`maze-solution.txt`](evidence/p1d/maze-solution.txt)), so 69 is the top score, and the team's own keys are listed after outside players, unranked. Boards are per ROM, so a ROM that just writes `v1 = 255` tops only its own board, and an uploaded ROM stays unreviewed (listed as text only; only its uploader and the admin can run it) until the admin reviews it.

**Upload it:**

```bash
gnokey maketx call -pkgpath gno.land/r/nym-crowdpad001/crowdpad/v1 -func Upload \
  -args "My Game" -args "Your Name" -args "CC0-1.0" -args "vip" -args "2:▲ 4:◀ 6:▶ 8:▼" \
  -args "$(xxd -p -c 99999 game.ch8)" \
  -gas-wanted 100000000 -gas-fee 120000ugnot -max-deposit 3000000ugnot \
  -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 YOURKEY
```

An upload stores the ROM and its record: on Onyx a 1,404-byte ROM wrote 11,039 B (1.10 GNOT of deposit) for 33,375,112 gas ([`receipts.tsv`](evidence/realm/onyx/dev0/receipts.tsv), `upload-drawwall`), and on the same rehearsal path the 343-byte title card wrote 6,982 B for 13,791,227 gas ([`seed-title.txt`](evidence/deploy/onyx/dev0/seed-title.txt)). A full 3,584-byte ROM has not been uploaded on chain; a straight line through those two points gives about 19,400 B and 74 M gas. Neither point has a key map: Maze Walker, with one, cost 18,875,792 gas at 491 bytes ([`seed-maze.txt`](evidence/deploy/onyx/dev0/seed-maze.txt)), about 2.4 M above the line. The flags above leave room for both (gas × 1.3; the deposit is charged only for the bytes written).

`Upload` returns the ROM's id. Until the admin reviews it, its page shows no *New* button, so start your machine from the command line:

```bash
gnokey maketx call -pkgpath gno.land/r/nym-crowdpad001/crowdpad/v1 -func New -args <rom-id> \
  -gas-wanted 70000000 -gas-fee 84000ugnot -max-deposit 1200000ugnot \
  -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 YOURKEY
```

The arguments are: name, author, **licence (required)**, profile (`vip` or `octo`), an optional key map (up to 16 entries of `<hex key>:<label of 1 to 4 characters>`, 96 bytes in all), and the ROM as hex. Key buttons drop the characters `"`, `<`, `>`, `&`, `'`, `|` and the backtick from labels, so use symbols such as Maze Walker's `▲ ◀ ▶ ▼` rather than `^ < > v`. Each address may upload 10 ROMs. The same bytes register once. Uploads by anyone but the admin start **unreviewed**: listed as text only, and only the uploader and the admin can start a machine from them until the admin reviews them.

Only ROMs you wrote, or ones with an explicit permissive licence, belong in the registry. Do not upload commercial ROM packs.

## 📁 Project Structure

```
p/chip8/        the interpreter (pure Gno): chip8.gno, quirks.gno, snapshot.gno, disasm.gno, svg.gno + tests
r/crowdpad/     the realm: registry, machines, shared arcade, render pages, generated gas table, filetests
roms/           title + Maze Walker (Octo sources and assembled bytes, CC0-1.0)
conformance/    third-party oracles and their runner (go test); third_party/ keeps each upstream licence
bench/          gas ladder and SVG benchmarks
scripts/        test, conformance, mutation, deploy, seed, measure, render-budget; sitewasm/ builds p/chip8 for the landing page
site/           landing page, pitch deck and judge page (static; chip8.wasm replays a recorded run in the browser)
JUDGE.md        the judge page as Markdown: 30-second path, receipts, reproduce commands, limits
evidence/       every receipt and log the numbers above come from
docs/           architecture diagram (html + png) and assets
```

## 🗺️ Roadmap

- [x] `p/chip8`: 34 opcodes + trap for `0NNN`, two quirk profiles, 98-case opcode table
- [x] Third-party conformance: 9/9 and 32/32
- [x] Realm: registry, private machines, `Fork`, shared arcade, exhibit and score board, `/gas`
- [x] Rehearsed deploy on gnodev at the Onyx commit
- [x] First deploy to Onyx (`onyx-1`, 2026-12-11), with Onyx receipts in place of the gnodev figures
- [ ] Signing from the Adena browser wallet, verified on Onyx
- [ ] A third original ROM

## 📽️ Demo Materials

- **For judges:** [crowdpad.edycu.dev/judge](https://crowdpad.edycu.dev/judge/), mirrored in [`JUDGE.md`](JUDGE.md): the 30-second path on Onyx (no wallet, no clone), the receipts with their files, the reproduce commands, the limits and a map from each judging criterion to where it shows.
- **Live realm:** https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1 (the exhibit is machine 2; `:m/2?preview=6` previews key 6 free).
- **Landing page:** https://crowdpad.edycu.dev (re-checks 31 recorded frames in your browser) · **pitch deck:** https://crowdpad.edycu.dev/deck/
- **Demo video:** https://youtu.be/Csm7l1mp1Wk (2:54): filmed on a local gnodev chain built from the Onyx commit, before the Onyx deploy, and labelled LOCAL REHEARSAL on every scene; an onyx-1 cut replaces it if the testnet allows a clean take. In this repo, the loop under [See it in Action](#-see-it-in-action) shows the Onyx exhibit and the browser replay reaching the same frame hash.
- **Hackathon & launch:** built for the [Gnome Tavern hackathon on DoraHacks](https://dorahacks.io/hackathon/gnome-tavern/detail) · BUIDL page: https://dorahacks.io/build/54355 · launch post on X: https://x.com/edycutjong/status/2132230616733413447 · write-up on dev.to: https://dev.to/edycutjong/the-validators-compute-every-frame-fitting-a-chip-8-computer-inside-a-gno-realm-l29
- **Releases:** [GitHub Releases](https://github.com/edycutjong/crowdpad/releases); versions follow Conventional Commits ([`release-please`](.github/workflows/release.yml)), and `v1.0.0` is the source deployed as `crowdpad/v1`.

## 📄 License

Code: MIT, see [`LICENSE`](LICENSE). The original ROMs in [`roms/`](roms/) are CC0-1.0. Third-party test material in `conformance/third_party/` keeps its own licence and is used only by the tests, never deployed or uploaded: Timendus chip8-test-suite (GPL-3.0), corax89 chip8-test-rom (MIT), c-octo (MIT).

## 🙏 Acknowledgments

[Octo](https://github.com/JohnEarnest/Octo) and c-octo by John Earnest (MIT) for the assembler, the quirk presets and the differential oracle. [Timendus](https://github.com/Timendus/chip8-test-suite) and [corax89](https://github.com/corax89/chip8-test-rom) for the test ROMs. Adjacent work: moul's `x/vm` packages (`vmkit`, `bf`, `riscv`) are live on Onyx and mainnet; Crowdpad shares no code with them. The prior-art searches are in [`evidence/day0/prior-art-sweep.md`](evidence/day0/prior-art-sweep.md). The Gno.land team for gnoweb, `txlink` and `gnodev`. Departure Mono and IBM Plex Sans, used in the assets and the architecture page.
