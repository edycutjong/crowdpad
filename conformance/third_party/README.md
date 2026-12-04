# Third-party test material

Used only by the tests in `conformance/`. None of it is part of a deployed package (`p/`, `r/`),
and none of it is ever uploaded to the Crowdpad ROM registry. Each directory keeps its upstream licence.

| Directory | What | Upstream (commit) | Licence |
|---|---|---|---|
| `timendus/` | test ROMs 1–7 (`bin/*.ch8`, unmodified) + the expected-screen images from `pictures/` | [Timendus/chip8-test-suite](https://github.com/Timendus/chip8-test-suite) @ `29996e2` (2026-11-22) | GPL-3.0 (`timendus/LICENSE`) |
| `corax89/` | `test_opcode.ch8` + its source `.8o` + the README screenshot `test_rom.png` (unmodified) | [corax89/chip8-test-rom](https://github.com/corax89/chip8-test-rom) @ `6a2cc38` (2020-05-31) | MIT (`corax89/LICENSE`) |
| `c-octo/` | `octo_emulator.h`, the emulator core of c-octo (unmodified), used as the differential oracle | [JohnEarnest/c-octo](https://github.com/JohnEarnest/c-octo) @ `102994e` (2026-09-14) | MIT (`c-octo/LICENSE.txt`) |

Timendus test 8 (scrolling) is not included: it tests SUPER-CHIP / XO-CHIP scroll opcodes, which p/chip8 does not
implement (CHIP-8 only; those opcodes trap).

SHA-256 of the vendored files (check with `shasum -a 256 -c SHA256SUMS`): see `SHA256SUMS`.
