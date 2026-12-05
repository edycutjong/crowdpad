# How Crowdpad differs from its closest neighbours

Crowdpad is a CHIP-8 computer written in Gno: the interpreter is a pure package (`p/chip8`), the registry, machines and `Fork` live in one realm
(`r/crowdpad`), and the realm's `Render()` page is the screen. Each entry below is read from that project's own public page or README
(Gnome Tavern gallery, checked 5 Dec 2026; Hardcore Arena: gallery listing and demo-video title only), and says what it does and where the boundary with Crowdpad sits.

| Project | What it does | Boundary with Crowdpad |
|---|---|---|
| **Tavern2048** | 2048, a signed transaction per move (or up to 64 moves per `Play` call); boards, scores and a leaderboard in one realm, drawn as SVG by gnoweb. | Same mechanism (mostly a transaction per input, state rendered by `Render()`), one fixed game. Crowdpad runs original CHIP-8 ROMs (not SUPER-CHIP or XO-CHIP) from a registry anyone can upload to (other players can run an upload once the admin has reviewed it), and a machine can be forked mid-run. |
| **Nandloom** | A digital-logic simulator and circuit verifier in pure Gno: NAND-gate netlists, a chip registry, schematics and waveforms as SVG, clickable pin toggles in gnoweb. | Also a "computation inside a package, drawn by gnoweb" entry. Nandloom evaluates combinational circuits against vectors; Crowdpad executes a stateful instruction set (registers, stack, timers, a 64×32 frame buffer) one transaction at a time. |
| **Smelt** | A Solidity-to-Gno transpiler with an in-browser compiler, a shared on-chain runtime package (`solrt`) and a migration registry. | A developer tool that translates contracts into Gno code. It states there is no emulated EVM. Crowdpad does not translate anything: it interprets a bytecode (CHIP-8 ROMs) at run time inside the realm. |
| **Palimpsest** | A registry of deployed realms: one command forks a live realm's source under a new namespace, records the lineage and forwards the author's fork fee, if they set one. | "Fork" means copying and redeploying source code. In Crowdpad `Fork` copies a running machine's state (memory, registers, screen, timers, RNG state) so another player continues from that exact position. |
| **Chalkwall / Hearthstitch** | Collaborative pixel canvases (64×64 and 32×32) rendered as SVG in `Render()`. | Same display technique. Their state is a shared picture people paint; Crowdpad's frame buffer is produced by executing a program. |
| **Hardcore Arena** | A platform game with user-generated content and tournaments (demo-video listing; no realm link in the gallery). | No realm link in the gallery, so we cannot compare on-chain behaviour. Crowdpad's games run inside the realm. |

Two things overlap with nothing else we found in the approved gallery of 209 entries: a bytecode interpreter (a CPU instruction set) built as an importable package (`p/chip8`; Cellar's `formula` and Nandloom's package are importable evaluators for narrower languages), and forking a program that is already running (the other forks here copy source code). The gallery shows approved entries only, so this is a floor, not a census.
