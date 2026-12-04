# ROM licences

| ROM | Source | Bytes | Licence | Author |
|---|---|---|---|---|
| Crowdpad Title | `title.8o` → `title.ch8` | 343 | CC0-1.0 (`LICENSE-CC0-1.0.txt`) | the Crowdpad authors |
| Maze Walker | `maze.8o` → `maze.ch8` | 491 | CC0-1.0 (`LICENSE-CC0-1.0.txt`) | the Crowdpad authors |

Both ROMs are written in Octo assembly and assembled by Octo's node CLI
([JohnEarnest/Octo](https://github.com/JohnEarnest/Octo), MIT, pinned at `76f816c` by `scripts/roms.sh`;
`scripts/roms.sh --check` proves the committed `.ch8` bytes come from the `.8o` sources).
Octo is credited as the assembler; none of its code is in the ROMs.

Third-party test ROMs used by the conformance suite are not here and are never uploaded to the Crowdpad
registry; they live in `conformance/third_party/` under their own licences.
