# Demo video receipts: rehearsal cut (2026-12-05)

The terminal output and receipts filmed for the demo video's rehearsal cut, saved as captured. Every tx, gas figure, height,
tx hash, key and frame hash the video shows is in these files.

**Chain:** a local gnodev node built at the Onyx commit `296f29ac` (chain id `onyx-1`, one node). Not the Onyx testnet: the top
bar of every scene says LOCAL REHEARSAL, and the end card says it too. The Onyx cut writes its own folder next to this one.

| File | Scene |
|---|---|
| `term-02.txt` | free preview over RPC (`vm/qrender …:m/2?preview=6`). This terminal runs with an empty `GNOHOME`: the `gnokey list` typed just before it on camera prints no keys |
| `term-04.txt` | `Fork` of the exhibit (machine 2) by the presenter key |
| `term-05.txt` | `Press` key 6 on the fork, 300 cycles: committed frame = the free preview's frame |
| `term-06-fork.txt`, `term-06-pressA.txt`, `term-06-pressB.txt` | player 2 forks the presenter's fork; then both press a different key |
| `term-07a.txt` | player 2's eight presses to the exit |
| `term-08a.txt`, `term-08b.txt`, `term-08c.txt` | the shared arcade: one press each, then player 2's too-early press, refused by the cooldown |
| `receipts.json` | per-scene receipts parsed from the same output, plus the keys pressed and the frame hashes read off the realm's pages; `seg11_wasm`: the landing's "Re-run the check" re-computed 31/31 frames on camera |

Both keys (`crowdpad-deployer`, `crowdpad-player2`) are team keys. `$PWFILE` in the commands is a shell variable pointing at a
password file outside the repo; no secret is in these files.
