// The player for the browser: runs in a Web Worker (web/music/worker.js), which steps it and sends what it mixes to an audio worklet.
#include "player.h"
#define E(n) __attribute__((export_name(#n)))
E(start) int w_start(void) { return player_start(0); }
E(ask) double w_ask(int op, double a, double b) { return player_do(op, a, b); }
E(give) int w_give(int op, const uint8_t *d, int n) { return player_put(op, d, n); }
E(take) int w_take(int op, int a, uint8_t *o, int max) { return player_get(op, a, o, max); }
E(mix) void w_mix(float *lr, int n) { player_mix(lr, n); }
E(step) int w_step(void) { return player_step(); }
