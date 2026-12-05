# Landing-page replay evidence

`dev20/` is one recorded Maze Walker run on a local gnodev chain built from gnolang/gno commit `296f29ac3` (the commit
the Onyx testnet runs), realm `gno.land/r/nym-crowdpad001/dev20/crowdpad/v1` at code `d42fb7b`, played on 2026-12-05
(UTC) by the team's second key: `New` (step 00) and 30 `Press` transactions asking for 300 cycles each (the last one halted the program after 163).

- `dev20/maze/NN.tx.txt`: the `gnokey maketx call` receipt of step NN (gas used, height, tx hash).
- `dev20/maze/NN.md`: the realm's machine page right after that transaction (`gnokey query vm/qrender`), with the screen
  as a base64 SVG and the frame hash the page prints.
- `dev20/maze.tsv`: one row per step, read from those two files.
- `replay-dev20.log`: `node scripts/sitewasm/verify.cjs`. It boots `roms/maze.ch8` in `site/assets/chip8.wasm`
  (`p/chip8` compiled by `scripts/sitewasm/build.sh`), sends the same keys, and compares each frame with the chain's:
  the frame hash, and the SVG byte for byte against the one in `NN.md`.

The landing page runs the same replay in the visitor's browser. Steps 0 to 20 are also the exhibit opening
(`scripts/exhibit-path.tsv`); the final-path rehearsal reached the same step-20 frame `6279342f9adbd3b1` at height 57.
