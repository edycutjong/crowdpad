<!-- Generated together with site/judge/index.html (https://crowdpad.edycu.dev/judge/); every number is read from the file it links to. -->

# Crowdpad — for judges

> **A CHIP-8 computer that runs inside a Gno realm. Every keypress is a transaction, the validators compute the next frame, and anyone can fork a game where it stands.**

Live on the Onyx testnet (`onyx-1`) since 2026-12-11: realm `gno.land/r/nym-crowdpad001/crowdpad/v1`, interpreter `gno.land/p/nym-crowdpad001/chip8/v0`, source [`v1.0.0`](https://github.com/edycutjong/crowdpad/releases/tag/v1.0.0). No wallet, no clone, no install. The same page, styled, with a live check against `onyx-1`: https://crowdpad.edycu.dev/judge/

## The 30-second path

Steps 1 and 2 are the 30 seconds; 3 to 6 are the closer look ([each step in detail](#the-six-steps-in-detail)).

1. **[See the exhibit](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1)**: machine 2 on onyx-1, frame `6279342f`
2. **[Preview key 6, free](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6)**: the node computes `d7b95c89`; no tx
3. **[Fork the position](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1$help&func=Fork&id=2&into=)**: a funded key; deposit ≤ 1.20 GNOT
4. **[Read the gas page](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1:gas)**: cost from onyx-1 receipts
5. **[Read the interpreter](https://onyx.testnets.gno.land/p/nym-crowdpad001/chip8/v0)**: five pure Gno files
6. **[Re-check 31 frames](https://crowdpad.edycu.dev/#check)**: WebAssembly, in your browser

**Receipts:** [**1,786,736**](evidence/deploy/onyx/final/addpkg-crowdpad.txt) block: realm deployed on onyx-1 · [**15 / 15**](evidence/deploy/onyx/final/readback-2026-12-13.txt) deployed files = repo bytes · [**9 / 9**](evidence/conformance/conformance.md) test ROMs, pixel-exact · [**35 / 35**](evidence/conformance/mutation-unit.log) planted bugs caught · [all 14 below](#receipts)

## The six steps in detail

Steps 1 to 5 are pages the realm renders on Onyx through gnoweb; step 6 runs in your browser. Only signing `Fork` (step 3) needs a funded testnet key; without one, the copy is the `z_fork` filetest.

1. **[Open the realm: the exhibit](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1)**: A monitor drawn from realm state: Maze Walker after 20 signed presses, the last move's afterglow, and the frame hash `6279342f` on the bezel in the machine's own font. *Validators computed this.* *Shows:* The computer lives in the realm; gnoweb is its screen.
2. **[Preview key 6, free](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6)**: Runs 300 cycles from the exhibit in the node's VM while the page renders: no wallet, no transaction. It prints `d7b95c8941a067d3`. *Shows:* Frames are deterministic chain computation.
   <details><summary>Detail</summary>

   That is the hash a real `Press` of key 6 on a fork commits in the `z_preview` filetest; that `Press` has not been sent on onyx-1 yet.

   </details>

3. **[Fork this position](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1$help&func=Fork&id=2&into=)**: The *Fork this position* button opens gnoweb's call page for `Fork(2, "")` with its `gnokey` command. Signed with a funded `onyx-1` key, it copies machine 2 whole into one the signer owns, same frame hash (`z_fork`). On onyx-1, `Fork` has so far run only in the rehearsal realm, not yet on `crowdpad/v1`. *Shows:* A position of a reviewed ROM is a save state anyone can play on.
   <details><summary>Detail</summary>

   The copy takes memory, registers, screen, timers and RNG. Deposit: at most 1.20 GNOT. As printed, gnoweb's command sets `-gas-fee 1000000ugnot`, charged in full; the measured flags are `-gas-wanted 70000000 -gas-fee 84000ugnot -max-deposit 1200000ugnot` (README). The rehearsal run is `dev0/crowdpad/v1` (`evidence/realm/onyx/dev0/p1d-summary.txt`).

   </details>

4. **[Read the gas page](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1:gas)**: Generated from Onyx receipts by `scripts/measure.py`: 12,218,348 gas per call plus at most 134,113 per cycle, per opcode class, with the flags to send. CI fails if page and receipts disagree. *Shows:* Cost is measured, not estimated.
   <details><summary>Detail</summary>

   The page calls 12,218,348 the fixed cost of every call: it is the intercept of the line fitted to the costliest ROM we measured, not a floor (a title-card `Run` of 300 cycles used 11,743,201).

   </details>

5. **[Read the interpreter](https://onyx.testnets.gno.land/p/nym-crowdpad001/chip8/v0)**: Five files (CPU, quirks, snapshot, disassembler, SVG), pure Gno with no chain imports. The same files pass `gno test` and `go test`. *Shows:* A library first; the realm is one user.
6. **[Re-check 31 frames in your browser](https://crowdpad.edycu.dev/#check)**: `p/chip8` compiled to WebAssembly replays a recorded 31-transaction run (gnodev at Onyx's commit) and checks every frame against the realm's hash: 31 / 31, SVGs byte-identical. *Shows:* Same code, same frames, off the chain too.

> **If an Onyx page is slow.** Onyx is a public testnet whose RPC sometimes stalls (gnoweb then times out or answers “Invalid path”); reload a minute later. The receipts below are files on GitHub, and a [daily read-only check](https://github.com/edycutjong/crowdpad/actions/workflows/onyx-liveness.yml) logs which of the six pages answered.

## Receipts

Read from the files they link to by the generator that writes this file; it stops if a number and its file disagree.

### On onyx-1

| Receipt | Value | Detail | File |
|---|---|---|---|
| addpkg · p/chip8/v0 | **block 1,786,733** | gas used 49,878,272 · 2026-12-11 17:11:51 UTC · tx `vYQSdtSllW72nF8OQin7jI+Rfa6y6SakEFa2z0uy8R4=` | [`addpkg-chip8.txt`](evidence/deploy/onyx/final/addpkg-chip8.txt) |
| addpkg · r/crowdpad/v1 | **block 1,786,736** | gas used 128,132,099 · live 44 s later (approval oracle) · tx `TC7ypbhFeccA7l2ALSog7MCuECXMdQQ9uMoniD3WS5A=` | [`addpkg-crowdpad.txt`](evidence/deploy/onyx/final/addpkg-crowdpad.txt), [`summary.tsv`](evidence/deploy/onyx/final/summary.tsv) |
| exhibit · 20th press | **6279342f9adbd3b1** | block 1,786,803 · gas 16,626,437 · `z_replay` replays the 20 presses to the same hashes · tx `odkNvHS+rL+Jk2KJPCLbzhadJtSp6ePXMeu0fE8qMMQ=` | [`open-exhibit-press-20.txt`](evidence/deploy/onyx/final/open-exhibit-press-20.txt), [`redeploy-20261211T171147Z.log`](evidence/deploy/onyx/final/redeploy-20261211T171147Z.log) |
| same bytes | **15 / 15** | files staged from this repo, SHA-256 recorded, read back from onyx-1 identical (`vm/qfile`): the realm's 10 by the deploy script, all 15 by the read-only check on 2026-12-13 | [`staged-sha256.txt`](evidence/deploy/onyx/final/staged-sha256.txt), [`verify-bytes.txt`](evidence/deploy/onyx/final/verify-bytes.txt), [`readback-2026-12-13.txt`](evidence/deploy/onyx/final/readback-2026-12-13.txt) |
| a keypress, timed once | **6,875 ms** | to confirm on Onyx; frame on gnoweb 9,083 ms later; a fresh key to that frame 40,956 ms | [`onboard.tsv`](evidence/realm/onyx/dev0/onboard.tsv) |

### Cost · Onyx receipts

| Receipt | Value | Detail | File |
|---|---|---|---|
| gas per call | **12,218,348** | the intercept of the line fitted to the costliest ROM, plus at most 134,113 per cycle; not a floor (a title-card `Run`: 11,743,201) | [`constants.txt`](evidence/realm/onyx/dev0/constants.txt) |
| Maze Walker press, 300 cycles | **11,943,889–17,927,014** | gas, all 58 sent on onyx-1: dev0, its full-route rehearsal, the live exhibit | [`receipts.tsv`](evidence/realm/onyx/dev0/receipts.tsv), [`p1d-summary.txt`](evidence/realm/onyx/dev0/p1d-summary.txt) |
| worst case, default batch | **53,226,764** | gas, the costliest ROM we measured, on the shared arcade; the flags ask `-gas-wanted 60000000` | [`receipts.tsv`](evidence/realm/onyx/dev0/receipts.tsv) |
| storage, a new machine | **9,744 B** | 974,400 ugnot deposit, `New` on Maze Walker (rehearsal path); 9,772 B for the live exhibit's `New` | [`receipts.tsv`](evidence/realm/onyx/dev0/receipts.tsv), [`open-exhibit-new.txt`](evidence/deploy/onyx/final/open-exhibit-new.txt) |

### Correctness

| Receipt | Value | Detail | File |
|---|---|---|---|
| unit tests, two runners | **22 × 2** | `gno test` + `go test` (98 opcode cases) + 15 realm filetests: 59 PASS lines | [`test-sh.log`](evidence/test/test-sh.log) |
| third-party test ROMs | **9 / 9** | pixel-exact vs their authors' images | [`conformance.md`](evidence/conformance/conformance.md) |
| differential vs c-octo | **32 / 32** | traces; 1,073,746 + 1,073,577 random instructions, 0 mismatches | [`conformance.md`](evidence/conformance/conformance.md) |
| mutation check | **35 / 35** | planted bugs, all caught by the unit tests | [`mutation-unit.log`](evidence/conformance/mutation-unit.log) |
| browser replay | **31 / 31** | frames re-computed in WebAssembly: hash-equal, SVG byte-identical | [`replay-dev20.log`](evidence/site/replay-dev20.log) |

## Reproduce

### On Onyx, read-only, no key

```bash
# key 6 from the exhibit, computed by the node (no tx)
gnokey query vm/qrender --data "gno.land/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6" \
  -remote https://rpc.onyx.testnets.gno.land:443 | grep -o d7b95c8941a067d3
# no gnokey? the same page through gnoweb
curl -s 'https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6' | grep -o d7b95c8941a067d3
# from a clone: 6 pages + vm/qrender + 15 files' SHA-256
python3 scripts/onyx-liveness.py
```

Both print `d7b95c8941a067d3` (checked 2026-12-13); if the RPC times out, `curl` goes through gnoweb.

### From source

```bash
git clone https://github.com/gnolang/gno ~/gno && git -C ~/gno checkout 296f29ac3
(cd ~/gno && go install ./gnovm/cmd/gno) && export GNOROOT=~/gno
git clone https://github.com/edycutjong/crowdpad && cd crowdpad
scripts/test.sh          # gno test + gno lint + realm filetests + exhibit replay check + /gas check + go test on the mirror
scripts/conformance.sh   # the third-party oracles (needs a C compiler)
scripts/mutate.sh        # 35 deliberate bugs against the tests
```

### CI / deterministic replay (a recording, not the chain)

```bash
node scripts/sitewasm/verify.cjs     # replays recorded gnodev run dev20 in WebAssembly: 31/31
python3 scripts/measure.py --check   # the realm's /gas table equals its receipts
python3 scripts/site-check.py        # this page and JUDGE.md carry the README's claim
```

On every push ([`ci.yml`](.github/workflows/ci.yml)): consistency with the recorded data, not proof that Onyx is up (the first block is).

## Honest limits

Verbatim from the [README](README.md#honest-limits), all seven; long ones fold after their first sentence.

1. **A testnet, timed once.** Wall-clock time on Onyx was timed once: a keypress took 6,875 ms to confirm, and its frame showed on gnoweb 9,083 ms after that.

   <details><summary>The rest of limit 1</summary>

   The run is [`evidence/realm/onyx/dev0/onboard.tsv`](evidence/realm/onyx/dev0/onboard.tsv) (a fresh key to that frame: 40,956 ms, funded by a transfer, not the hCaptcha faucet). The gas and storage figures above are Onyx receipts, but the landing page's replay and the stills marked gnodev were recorded on gnodev at the Onyx commit. Onyx block time and gas price were sampled on Day 0 (median block gap 3.38 s over 200 blocks; 1 ugnot per 1,000 gas, [`evidence/day0/`](evidence/day0/)), not under Crowdpad transactions. Onyx runs a new package only after an automated approval oracle has typechecked it; the final realm went live 44 s after its `addpkg` ([`summary.tsv`](evidence/deploy/onyx/final/summary.tsv)).

   </details>

2. **Wallets.** gnoweb at this commit has no wallet button, only the printed `gnokey` command. Signing from the Adena browser wallet has not been verified.
3. **CHIP-8 only.** SCHIP and XO-CHIP programs trap. Only the `vip` profile is confirmed by the test ROMs, and `octo` is checked against c-octo only.
4. **One key per transaction.** There is no input between transactions, and the game clock advances only when someone sends one.
5. **Oracle gaps.** See the conformance section: memory is not compared whole, and the oracles do not see stack depth beyond c-octo's own 12.
6. **Known defects in the deployed version.** A deployed package cannot be edited, so these stay on `crowdpad/v1` until a new version, and we are not deploying one before judging: every receipt, frame hash and capture here points at `crowdpad/v1`.

   <details><summary>The 7: Board order, Preview wording, Try-key button, Hidden ROMs, Forked finish, Admin, Stale comments</summary>

   Each says whether the paths above reach it today. **Board order:** the score board orders team and outside rows when each score is written, so changing `SetTeam` for an address that already has a score can print a row out of order, or drop the wrong one from a full board. Not reached: the admin is always team (`IsTeam`), the team's second key was marked before it played ([`seed-team.txt`](evidence/deploy/onyx/final/seed-team.txt)), and on 2026-12-13 the onyx-1 board was empty. **Preview wording:** on the exhibit, a preview of several keys says to press "the same key" on your fork; it takes the same keys, in order. **Try-key button:** the home page's *Try key … free* button writes the ROM's key label without the filter the keypad buttons use, so a reviewed ROM's key map could break that button's markup. Not reached: only reviewed ROMs reach the exhibit or the shared arcade, and the reviewed key maps are Maze Walker's `2:▲ 4:◀ 6:▶ 8:▼` and none. **Hidden ROMs:** a hidden ROM's machine page still shows a Fork button that reverts. Not reached: the two ROMs on these paths are listed in the gallery, not hidden. **Forked finish:** a fork of a finished machine records no score (`Fork` clears `Scored`; the board credits only the transaction that ran the finish), yet its page still offers *Share this finish* with a quote that says "I finished" and gives the source's score and moves. Reachable once a machine has finished. **Admin:** the admin address is fixed in the source. **Stale comments:** four comments in the deployed source no longer match the code: `Rom.Reviewed` and `Hide` say reviewed ROMs are listed "with a thumbnail" (the gallery is a table without images), `WaitingKey` says "No cycles burn while waiting" (the rest of the batch passes as idle time, see Writing a ROM), the doc comment of `group` sits on `atoiOr0` in `gas.gno`, and `MachinesOf` names `z_ids` for the cross-realm write test, which is `z_readonly`; `params.gno`'s intercept is covered under Gas.

   </details>

7. **State only grows.** Machines are never deleted, so their storage deposit stays locked (there is no Close); each address may own 4 machines and upload 10 ROMs.

   <details><summary>The rest of limit 7</summary>

   The shared arcade's cooldown table keeps every address that has pressed it: the gas of a first press, measured inside `gno test`, rose from 4,479,655 with one address in it to 5,039,672 with 4,096 ([`cooldown-gas.tsv`](evidence/realm/cooldown/cooldown-gas.tsv)), inside the printed flag's 6.8 M headroom. Rendering grows with what machines show: with checkerboard frames on the exhibit, the shared arcade and the wall, the home page costs 2,367 M gas to render ([`render-budget-stress.tsv`](evidence/render/render-budget-stress.tsv)), inside a node's default 3,000 M query budget but over the 1,000 M we design for; only the admin can put such frames there.

   </details>


## Where each criterion shows

The four criteria and weights of the Gnome Tavern listing ([What We Look For](https://dorahacks.io/hackathon/gnome-tavern/detail)), each quoted, then the places to look.

### Technical quality · 40%

> “correct, clear code that works as described in the deployment”

- Source: [`p/chip8`](https://github.com/edycutjong/crowdpad/tree/main/p/chip8) and [`r/crowdpad`](https://github.com/edycutjong/crowdpad/tree/main/r/crowdpad), the bytes on `onyx-1`.
- Checked by other people's tests: [conformance](https://github.com/edycutjong/crowdpad/blob/main/evidence/conformance/conformance.md) (9 / 9 ROMs, 32 / 32 traces), [35 planted bugs caught](https://github.com/edycutjong/crowdpad/blob/main/evidence/conformance/mutation-unit.log).
- Cost from receipts: the [`:gas` page](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1:gas), checked in [CI](https://github.com/edycutjong/crowdpad/actions/workflows/ci.yml).
- [`docs/architecture.html`](https://github.com/edycutjong/crowdpad/blob/main/docs/architecture.html): every box names code.

### User appeal · 20%

> “something people would want to use or share, with a clear and polished experience”

- The [realm's home page](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1): exhibit monitor, share line, positions wall.
- No wallet to start: [a free preview](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1:m/2?preview=6), then fork and play.
- The [landing page](https://crowdpad.edycu.dev/): its keypad plays on from the exhibit.
- The [README loop](https://github.com/edycutjong/crowdpad#-see-it-in-action): Onyx and the browser reach one frame.

### Creativity · 20%

> “an original idea, or a fresh take on what can be built on Gno.land”

- A whole computer as realm state, moved one transaction at a time.
- Every position forkable, same frame hash ([`z_fork`](https://github.com/edycutjong/crowdpad/blob/main/r/crowdpad/filetests/z_fork_filetest.gno)).
- `Render()` is the screen, with the last move's afterglow.
- A free render-time move equal to the paid one ([`z_preview`](https://github.com/edycutjong/crowdpad/blob/main/r/crowdpad/filetests/z_preview_filetest.gno)).

### Docs and demo · 20%

> “a clear README and a demo that clearly shows what the product does”

- The [README](https://github.com/edycutjong/crowdpad#readme): quickstart, conformance and gas tables, ROM guide.
- This page as [`JUDGE.md`](https://github.com/edycutjong/crowdpad/blob/main/JUDGE.md); the [pitch deck](https://crowdpad.edycu.dev/deck/).
- [Demo video](https://youtu.be/Csm7l1mp1Wk) (2:54): filmed on a local gnodev chain at the Onyx commit, before the Onyx deploy, and labelled LOCAL REHEARSAL on every scene.

## Links

- **[Live realm](https://onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1)** (onyx.testnets.gno.land/r/nym-crowdpad001/crowdpad/v1): the exhibit is machine 2
- **[Repository](https://github.com/edycutjong/crowdpad)** (github.com/edycutjong/crowdpad): MIT · every receipt in evidence/
- **[Landing page](https://crowdpad.edycu.dev/)** (crowdpad.edycu.dev): the in-browser re-check
- **[Pitch deck](https://crowdpad.edycu.dev/deck/)** (crowdpad.edycu.dev/deck): 10 slides
- **[Demo video](https://youtu.be/Csm7l1mp1Wk)** (youtu.be/Csm7l1mp1Wk): 2:54 · local rehearsal, labelled
- **[DoraHacks](https://dorahacks.io/hackathon/gnome-tavern/detail)** (dorahacks.io · Gnome Tavern): the event
- **[Release v1.0.0](https://github.com/edycutjong/crowdpad/releases/tag/v1.0.0)** (github.com/edycutjong/crowdpad/releases): the source of crowdpad/v1
- **[onyx-1 check](https://github.com/edycutjong/crowdpad/actions/workflows/onyx-liveness.yml)** (GitHub Actions · daily): six pages, the preview, 15 files' SHA-256
