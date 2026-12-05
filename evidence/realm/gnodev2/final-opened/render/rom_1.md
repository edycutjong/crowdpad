height: 0
data: # Crowdpad · ROM 1 · “Crowdpad Title”

| | |
|---|---|
| Author | the Crowdpad authors |
| Licence | CC0\-1\.0 |
| Quirk profile | vip |
| Size | 343 bytes |
| SHA-256 | `02d90a316b54deb7d17a232f5dc8a1a3bcccea02eee6739405d939bcbfd8ae4a` |
| Uploaded | by `g187uq7s…j0eg` at height 9 |
| Started | 0 machines with New (forks and the arcade not counted) |
| Status | reviewed |

<gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=New&romID=1" label="New machine from this ROM" /> Storage deposit (paid on top of the fee): at most 1.03 GNOT for New, 1.20 GNOT for Fork (the largest measured deposit plus 5 %).

**Signing with gnokey?** The Fork, key, Run, New and Reset buttons open gnoweb's call page, and the command it prints overpays: a 1 GNOT fee (`-gas-fee 1000000ugnot`, charged in full). Use the measured flags. Keys and Run: `-gas-wanted 60000000 -gas-fee 72000ugnot -max-deposit 400000ugnot`. New, Fork and Reset: `-gas-wanted 70000000 -gas-fee 84000ugnot -max-deposit 1200000ugnot` ([gas](/r/nym-crowdpad001/crowdpad/v1:gas)).

### Score board: “Crowdpad Title”

No finisher yet: fork this position and be the first. A run finishes when the ROM jumps to itself with V0 = 1; its score is V1.

## Disassembly

Page 1 of 3. Data bytes disassemble too: CHIP-8 has no code/data split.

```
0x200  00E0  CLS
0x202  6904  LD V9, 0x04
0x204  6A01  LD VA, 0x01
0x206  A2DE  LD I, 0x2DE
0x208  D9A7  DRW V9, VA, 7
0x20A  7907  ADD V9, 0x07
0x20C  A2E5  LD I, 0x2E5
0x20E  D9A7  DRW V9, VA, 7
0x210  7907  ADD V9, 0x07
0x212  A2EC  LD I, 0x2EC
0x214  D9A7  DRW V9, VA, 7
0x216  7907  ADD V9, 0x07
0x218  A2F3  LD I, 0x2F3
0x21A  D9A7  DRW V9, VA, 7
0x21C  7907  ADD V9, 0x07
0x21E  A2FA  LD I, 0x2FA
0x220  D9A7  DRW V9, VA, 7
0x222  7907  ADD V9, 0x07
0x224  A301  LD I, 0x301
0x226  D9A7  DRW V9, VA, 7
0x228  7907  ADD V9, 0x07
0x22A  A308  LD I, 0x308
0x22C  D9A7  DRW V9, VA, 7
0x22E  7907  ADD V9, 0x07
0x230  A2FA  LD I, 0x2FA
0x232  D9A7  DRW V9, VA, 7
0x234  A30F  LD I, 0x30F
0x236  6904  LD V9, 0x04
0x238  6A09  LD VA, 0x09
0x23A  D9A1  DRW V9, VA, 1
0x23C  7908  ADD V9, 0x08
0x23E  493C  SNE V9, 0x3C
0x240  1244  JP 0x244
0x242  123A  JP 0x23A
0x244  A310  LD I, 0x310
0x246  692E  LD V9, 0x2E
0x248  6A0D  LD VA, 0x0D
0x24A  D9AD  DRW V9, VA, D
0x24C  6936  LD V9, 0x36
0x24E  D9AD  DRW V9, VA, D
0x250  6500  LD V5, 0x00
0x252  6600  LD V6, 0x00
0x254  67FF  LD V7, 0xFF
0x256  22C2  CALL 0x2C2
0x258  F80A  LD V8, K
0x25A  225E  CALL 0x25E
0x25C  1258  JP 0x258
0x25E  47FF  SNE V7, 0xFF
0x260  1266  JP 0x266
0x262  8270  LD V2, V7
0x264  22B4  CALL 0x2B4
0x266  8280  LD V2, V8
0x268  22B4  CALL 0x2B4
0x26A  8780  LD V7, V8
0x26C  22C2  CALL 0x2C2
0x26E  7501  ADD V5, 0x01
0x270  22C2  CALL 0x2C2
0x272  A34D  LD I, 0x34D
0x274  F61E  ADD I, V6
0x276  F065  LD V0, [I]
0x278  40FF  SNE V0, 0xFF
0x27A  1284  JP 0x284
0x27C  8400  LD V4, V0
0x27E  22A8  CALL 0x2A8
```

[next page](/r/nym-crowdpad001/crowdpad/v1:rom/1?page=2)

## Hexdump

```
0x200 00 E0 69 04 6A 01 A2 DE D9 A7 79 07 A2 E5 D9 A7
0x210 79 07 A2 EC D9 A7 79 07 A2 F3 D9 A7 79 07 A2 FA
0x220 D9 A7 79 07 A3 01 D9 A7 79 07 A3 08 D9 A7 79 07
0x230 A2 FA D9 A7 A3 0F 69 04 6A 09 D9 A1 79 08 49 3C
0x240 12 44 12 3A A3 10 69 2E 6A 0D D9 AD 69 36 D9 AD
0x250 65 00 66 00 67 FF 22 C2 F8 0A 22 5E 12 58 47 FF
0x260 12 66 82 70 22 B4 82 80 22 B4 87 80 22 C2 75 01
0x270 22 C2 A3 4D F6 1E F0 65 40 FF 12 84 84 00 22 A8
0x280 22 9C D9 A5 84 80 22 A8 22 9C D9 A5 A3 4D F6 1E
0x290 80 80 F0 55 76 01 46 0A 66 00 00 EE 89 60 89 9E
0x2A0 89 9E 79 04 6A 1A 00 EE 61 01 81 42 A3 20 41 01
0x2B0 A3 25 00 EE A3 2A F2 1E F2 1E F1 65 A3 1D D0 13
0x2C0 00 EE A3 4A F5 33 F2 65 69 04 6A 0D F0 29 D9 A5
0x2D0 79 05 F1 29 D9 A5 79 05 F2 29 D9 A5 00 EE 70 88
0x2E0 80 80 80 88 70 F0 88 88 F0 A0 90 88 70 88 88 88
0x2F0 88 88 70 88 88 88 A8 A8 A8 50 F0 88 88 88 88 88
0x300 F0 F0 88 88 F0 80 80 80 70 88 88 F8 88 88 88 FF
0x310 44 00 00 00 44 00 00 00 44 00 00 00 44 E0 A0 E0
0x320 40 E0 40 E0 A0 40 E0 40 A0 A0 32 18 2E 0C 32 0C
0x330 36 0C 2E 10 32 10 36 10 2E 14 32 14 36 14 2E 18
0x340 36 18 3A 0C 3A 10 3A 14 3A 18 00 00 00 FF FF FF
0x350 FF FF FF FF FF FF FF
```

---

Crowdpad · CHIP-8 in a Gno realm · [gas](/r/nym-crowdpad001/crowdpad/v1:gas) · [source](/r/nym-crowdpad001/crowdpad/v1$source) · interpreter `p/chip8` (pure, importable)

