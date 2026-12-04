// octotrace: a per-instruction trace from c-octo's emulator core (John Earnest,
// MIT, third_party/c-octo/octo_emulator.h, unmodified) for oracle2_test.go.
// usage: octotrace ROM STEPS SEEDHEX TICKRATE QUIRKS [POKE1FF [KEYSHEX [SCRIPT]]]
//   QUIRKS  6 chars of 0/1: q_shift q_loadstore q_jump0 q_logic q_clip q_vblank
//   KEYSHEX keys held down for the whole run (bit k = key k)
//   SCRIPT  hex digits: each FX0A wait is answered by the next key's release
// Each line is the state BEFORE an instruction: PC OP V0..VF I RP DT ST; "S <state>" is the
// state after the last one. Then "WAIT", "HALT <msg>" or "END", then "FB" + 32 rows of 64-bit hex.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
static uint64_t seed;
// CXNN: c-octo's rand() is fed p/chip8's documented xorshift64 stream (top byte); all else is c-octo's.
static int next_rand(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (int)(seed >> 56); }
#define rand next_rand
#include "../third_party/c-octo/octo_emulator.h"
static char rom[65536];
static octo_emulator e;
static void state(void) { printf("%03X %02X%02X ", e.pc, e.ram[e.pc], e.ram[e.pc + 1]);
  for (int r = 0; r < 16; r++) printf("%02X", e.v[r]);
  printf(" %03X %d %d %d\n", e.i, e.rp, e.dt, e.st); }
int main(int argc, char **argv) {
  if (argc < 6) { fprintf(stderr, "usage: see the header of octotrace.c\n"); return 2; }
  FILE *f = fopen(argv[1], "rb"); if (!f) { perror(argv[1]); return 2; }
  size_t n = fread(rom, 1, 3584, f); fclose(f);
  long steps = atol(argv[2]), done = 0; int z = 0; seed = strtoull(argv[3], 0, 16);
  octo_options o; octo_default_options(&o); o.tickrate = atoi(argv[4]);
  const char *q = argv[5], *ks = argc > 8 ? argv[8] : "";
  o.q_shift = q[0] == '1'; o.q_loadstore = q[1] == '1'; o.q_jump0 = q[2] == '1';
  o.q_logic = q[3] == '1'; o.q_clip = q[4] == '1'; o.q_vblank = q[5] == '1';
  octo_emulator_init(&e, rom, n, &o, NULL);
  if (argc > 6) e.ram[0x1FF] = (uint8_t)atoi(argv[6]);
  for (int k = 0; argc > 7 && k < 16; k++) e.keys[k] = (strtol(argv[7], 0, 16) >> k) & 1;
  while (done < steps && !e.halt && (!e.wait || *ks)) { // a frame: emu_step(), c-octo src/octo_util.h:1025-1033
    for (z = 0; z < o.tickrate && !e.halt && done < steps; z++) {
      if (e.wait && !*ks) break;
      // key up while FX0A waits, as c-octo src/octo_util.h:541-546
      if (e.wait) { char c[2] = {*ks++, 0}; int k = (int)strtol(c, 0, 16); e.keys[k] = 0; e.v[(int)e.wait_reg] = k; e.wait = 0; }
      if (o.q_vblank && (e.ram[e.pc] & 0xF0) == 0xD0) z = o.tickrate;
      state(); octo_emulator_instruction(&e); done++;
    }
    if (z >= o.tickrate) { if (e.dt > 0) e.dt--; if (e.st > 0) e.st--; } // timers tick when a frame completes
  }
  printf("S "); state();
  if (e.halt) printf("HALT %s\n", e.halt_message); else if (e.wait) printf("WAIT\n"); else printf("END\n");
  printf("FB\n");
  for (int y = 0; y < 32; y++) { uint64_t row = 0; for (int x = 0; x < 64; x++) row = row << 1 | (e.px[y * 64 + x] & 1);
    printf("%016llX\n", (unsigned long long)row); }
  return 0;
}
