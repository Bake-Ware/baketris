// The song reader against broken files (libFuzzer): clang -g -O1 -fsanitize=fuzzer,address,undefined native/test/fuzz.c native/src/song.c native/src/{dsp,voice,style}.c -lm
#include "../src/song.h"
#include <stdlib.h>
int LLVMFuzzerTestOneInput(const uint8_t *d, size_t n) {
	char err[160]; uint8_t *c = malloc(n ? n : 1); memcpy(c, d, n);
	Song *s = song_from_midi(c, (int)n, "fuzz", err); free(c); if (!s) return 0;
	if (s->nbars < 1 || s->nsteps < 1 || !(s->time[s->nsteps] > 0) || !(s->time[s->nsteps] < 48000.0 * 3600)) abort();
	for (int i = 0; i < s->nsteps; i++) if (!(s->time[i + 1] > s->time[i])) abort();
	int at = 0; for (int b = 0; b < s->nbars; b++) { if (s->bar[b].at != at || s->bar[b].steps < 1) abort(); at += s->bar[b].steps; song_harm(s, b, 0); song_harm(s, b, 0.999); }
	if (at != s->nsteps) abort();
	for (int i = 0; i < s->nmel; i++) if (!(s->mel[i].pos >= 0 && s->mel[i].pos < s->nsteps && s->mel[i].len > 0 && s->mel[i].m >= 0)) abort();
	song_free(s); return 0;
}
