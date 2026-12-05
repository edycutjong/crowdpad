# Demo video receipts: rehearsal cut (2026-12-05)

The terminal output and receipts filmed for the demo video's rehearsal cut, saved as captured, so every height, gas figure,
tx hash and frame hash on screen can be looked up here.

**Chain:** a local gnodev node built at the Onyx commit `296f29ac` (chain id `onyx-1`, one node). Not the Onyx testnet: the
video says so on every frame. The Onyx cut writes its own folder next to this one.

| File | Scene |
|---|---|
| `term-02.txt` | free preview over RPC with no key loaded (`vm/qrender …:m/2?preview=6`) |
| `term-04.txt` | `Fork` of the exhibit (machine 2) by the presenter key |
| `term-05.txt` | `Press` key 6 on the fork, 300 cycles: committed frame = the free preview's frame |
| `term-06-fork.txt` | player 2 forks the presenter's fork |
| `term-07a.txt` | player 2's eight presses to the exit |
| `term-08c.txt` | player 2's too-early press on the shared arcade, refused by the cooldown |
| `receipts.json` | per-scene receipts parsed from the same output (gas, height, storage delta, tx hash, frame hashes); `seg11_wasm`: the landing's "Re-run the check" re-computed 31/31 frames on camera |

Both keys (`crowdpad-deployer`, `crowdpad-player2`) are team keys. `$PWFILE` in the commands is a shell variable pointing at a
password file outside the repo; no secret is in these files.
