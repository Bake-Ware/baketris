// The player for the browser, three times over (web/music/): in a worker that plays, in one that measures, and on the page, which only answers.
#include "player.h"
#define E(n) __attribute__((export_name(#n)))
E(start) int w_start(int mode) { return player_start(mode); }
E(ask) double w_ask(int op, double a, double b) { return player_do(op, a, b); }
E(give) int w_give(int op, const uint8_t *d, int n) { return player_put(op, d, n); }
E(take) int w_take(int op, int a, uint8_t *o, int max) { return player_get(op, a, o, max); }
E(mix) void w_mix(float *lr, int n) { player_mix(lr, n); }
E(step) int w_step(void) { return player_step(); }
E(due) int w_due(void) { return player_due(); }
E(guessed) int w_guessed(void) { return player_guessed(); }
E(at) double w_at(void) { return player_at(); }
E(measure) int w_measure(int song, int style, uint8_t *o) { return player_measure(song, style, o); }
E(tell) void w_tell(int song, int heard, int style, int wish, double pos, int loops, int bar, int layers) { player_tell(song, heard, style, wish, pos, loops, bar, layers); }
