height: 0
data: # Crowdpad · ROM 2 · “Maze Walker”

| | |
|---|---|
| Author | the Crowdpad authors |
| Licence | CC0\-1\.0 |
| Quirk profile | vip |
| Key map | 2:▲ 4:◀ 6:▶ 8:▼ |
| Size | 491 bytes |
| SHA-256 | `19513ba67e6e8cf91943322606ff2019098f219b8c5cbe351f59d7653122c5dd` |
| Uploaded | by `g187uq7s…j0eg` at height 11 |
| Started | 1 machines with New (forks and the arcade not counted) |
| Status | reviewed |

<gno-button href="/r/nym-crowdpad001/crowdpad/v1$help&func=New&romID=2" label="New machine from this ROM" /> Storage deposit (paid on top of the fee): at most 1.03 GNOT for New, 1.20 GNOT for Fork (the largest measured deposit plus 5 %).

**Signing with gnokey?** The Fork, key, Run, New and Reset buttons open gnoweb's call page, and the command it prints overpays: a 1 GNOT fee (`-gas-fee 1000000ugnot`, charged in full). Use the measured flags. Keys and Run: `-gas-wanted 60000000 -gas-fee 72000ugnot -max-deposit 400000ugnot`. New, Fork and Reset: `-gas-wanted 70000000 -gas-fee 84000ugnot -max-deposit 1200000ugnot` ([gas](/r/nym-crowdpad001/crowdpad/v1:gas)).

### Score board: “Maze Walker”

No finisher yet: fork this position and be the first. A run finishes when the ROM jumps to itself with V0 = 1; its score is V1.

## Disassembly

Page 1 of 4. Data bytes disassemble too: CHIP-8 has no code/data split.

```
0x200  00E0  CLS
0x202  A35E  LD I, 0x35E
0x204  603C  LD V0, 0x3C
0x206  611C  LD V1, 0x1C
0x208  D014  DRW V0, V1, 4
0x20A  6600  LD V6, 0x00
0x20C  6700  LD V7, 0x00
0x20E  6A63  LD VA, 0x63
0x210  22B4  CALL 0x2B4
0x212  2324  CALL 0x324
0x214  FE0A  LD VE, K
0x216  8860  LD V8, V6
0x218  8970  LD V9, V7
0x21A  4E02  SNE VE, 0x02
0x21C  79FF  ADD V9, 0xFF
0x21E  4E08  SNE VE, 0x08
0x220  7901  ADD V9, 0x01
0x222  4E04  SNE VE, 0x04
0x224  78FF  ADD V8, 0xFF
0x226  4E06  SNE VE, 0x06
0x228  7801  ADD V8, 0x01
0x22A  222E  CALL 0x22E
0x22C  1214  JP 0x214
0x22E  6F0F  LD VF, 0x0F
0x230  8F85  SUB VF, V8
0x232  4F00  SNE VF, 0x00
0x234  00EE  RET
0x236  6F07  LD VF, 0x07
0x238  8F95  SUB VF, V9
0x23A  4F00  SNE VF, 0x00
0x23C  00EE  RET
0x23E  8080  LD V0, V8
0x240  8063  XOR V0, V6
0x242  8190  LD V1, V9
0x244  8173  XOR V1, V7
0x246  8011  OR V0, V1
0x248  4000  SNE V0, 0x00
0x24A  00EE  RET
0x24C  8C80  LD VC, V8
0x24E  8D90  LD VD, V9
0x250  2312  CALL 0x312
0x252  F065  LD V0, [I]
0x254  617F  LD V1, 0x7F
0x256  8012  AND V0, V1
0x258  4001  SNE V0, 0x01
0x25A  00EE  RET
0x25C  8B00  LD VB, V0
0x25E  2324  CALL 0x324
0x260  8680  LD V6, V8
0x262  8790  LD V7, V9
0x264  2324  CALL 0x324
0x266  3A00  SE VA, 0x00
0x268  7AFF  ADD VA, 0xFF
0x26A  4B02  SNE VB, 0x02
0x26C  133A  JP 0x33A
0x26E  2272  CALL 0x272
0x270  00EE  RET
0x272  6303  LD V3, 0x03
0x274  4E02  SNE VE, 0x02
0x276  1298  JP 0x298
0x278  4E08  SNE VE, 0x08
0x27A  1298  JP 0x298
0x27C  8C60  LD VC, V6
0x27E  4E04  SNE VE, 0x04
```

[next page](/r/nym-crowdpad001/crowdpad/v1:rom/2?page=2)

## Hexdump

```
0x200 00 E0 A3 5E 60 3C 61 1C D0 14 66 00 67 00 6A 63
0x210 22 B4 23 24 FE 0A 88 60 89 70 4E 02 79 FF 4E 08
0x220 79 01 4E 04 78 FF 4E 06 78 01 22 2E 12 14 6F 0F
0x230 8F 85 4F 00 00 EE 6F 07 8F 95 4F 00 00 EE 80 80
0x240 80 63 81 90 81 73 80 11 40 00 00 EE 8C 80 8D 90
0x250 23 12 F0 65 61 7F 80 12 40 01 00 EE 8B 00 23 24
0x260 86 80 87 90 23 24 3A 00 7A FF 4B 02 13 3A 22 72
0x270 00 EE 63 03 4E 02 12 98 4E 08 12 98 8C 60 4E 04
0x280 7C FF 4E 06 7C 01 8D 70 7D FF 22 D8 7D 01 73 FF
0x290 43 00 12 96 12 8A 00 EE 8D 70 4E 02 7D FF 4E 08
0x2A0 7D 01 8C 60 7C FF 22 D8 7C 01 73 FF 43 00 12 B2
0x2B0 12 A6 00 EE 8D 70 7D FF 62 03 8C 60 7C FF 63 03
0x2C0 22 D8 7C 01 73 FF 43 00 12 CC 12 C0 7D 01 72 FF
0x2D0 42 00 12 D6 12 BA 00 EE 6F 0F 8F C5 4F 00 00 EE
0x2E0 6F 07 8F D5 4F 00 00 EE 23 12 F0 65 61 80 81 02
0x2F0 31 00 00 EE 61 80 80 11 23 12 F0 55 30 81 00 EE
0x300 80 C0 80 0E 80 0E 81 D0 81 1E 81 1E A3 64 D0 14
0x310 00 EE A3 6B 81 D0 81 1E 81 1E 81 1E 81 1E 81 C4
0x320 F1 1E 00 EE 80 60 80 0E 80 0E 70 01 81 70 81 1E
0x330 81 1E 71 01 A3 62 D0 12 00 EE 00 E0 A3 5E 60 1E
0x340 61 07 D0 14 A3 68 FA 33 F2 65 63 1B 64 0E F1 29
0x350 D3 45 73 05 F2 29 D3 45 81 A0 60 01 13 5C 60 90
0x360 90 60 C0 C0 F0 F0 F0 F0 00 00 00 00 00 00 01 00
0x370 00 00 00 00 01 00 00 00 00 00 00 01 01 00 01 00
0x380 01 01 01 00 01 00 01 01 01 01 00 00 00 00 00 00
0x390 01 00 00 00 01 00 00 00 00 01 00 00 01 01 01 01
0x3A0 01 00 01 01 01 01 01 01 00 01 00 00 00 00 00 00
0x3B0 00 00 01 00 00 00 00 00 00 00 00 01 01 01 01 01
0x3C0 01 00 01 00 01 01 00 01 01 01 00 00 00 00 00 00
0x3D0 01 00 00 00 01 00 00 00 00 01 00 00 01 01 01 00
0x3E0 00 00 01 00 00 00 01 01 00 01 02
```

---

Crowdpad · CHIP-8 in a Gno realm · [gas](/r/nym-crowdpad001/crowdpad/v1:gas) · [source](/r/nym-crowdpad001/crowdpad/v1$source) · interpreter `p/chip8` (pure, importable)

