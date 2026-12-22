// The player without a game: renders, measures and looks into songs, for the tools and the tests.
#include "engine.h"
#include <stdio.h>
#include <time.h>
static uint8_t *slurp(const char *p, int *n) { FILE *f = fopen(p, "rb"); if (!f) { fprintf(stderr, "no %s\n", p); exit(1); } fseek(f, 0, SEEK_END); *n = (int)ftell(f); rewind(f); uint8_t *b = malloc(*n + 1); *n = (int)fread(b, 1, *n, f); b[*n] = 0; fclose(f); return b; }
static double now(void) { struct timespec t; clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static Voices vs; static Styles st;
static const Style *style(const char *n) { for (int i = 0; i < st.n; i++) if (!strcmp(st.s[i].name, n)) return &st.s[i]; fprintf(stderr, "no style %s\n", n); exit(1); }
static void show(const Song *s) { printf("%s | %s | %d bars, %.1f bpm, %.1f s, tune %d, bass %d, figure %d, hits %d | %s\n", s->title, s->maker, s->nbars, s->bpm, s->time[s->nsteps] / SR, s->nmel, s->nbass, s->nfig, s->nhits, s->info); }

int main(int c, char **v) {
	if (c < 5) { fprintf(stderr, "player VOICES STYLES info SONG... | stems SONG STYLE SECS OUT.f32 [FROM] [SOLO] | levels SONG STYLE [SECS]\n"); return 1; }
	denormals_off(); int n; char *t = (char *)slurp(v[1], &n); if (voices_parse(&vs, t, n)) { fprintf(stderr, "voices: %s\n", vs.err); return 1; } t = (char *)slurp(v[2], &n); if (styles_parse(&st, &vs, t, n)) { fprintf(stderr, "styles: %s\n", st.err); return 1; }
	char err[160]; const char *op = v[3];
	if (!strcmp(op, "info")) { int bad = 0; for (int i = 4; i < c; i++) { uint8_t *d = slurp(v[i], &n); Song *s = song_from_midi(d, n, "", err); if (s) show(s); else { printf("%s: %s\n", v[i], err); bad++; } song_free(s); free(d); } return bad; }
	uint8_t *d = slurp(v[4], &n); Song *s = song_from_midi(d, n, "", err); if (!s) { fprintf(stderr, "%s\n", err); return 1; }
	const Style *y = style(v[5]); Bank b; bank_init(&b, &vs, 24 << 20); Levels lv; double t0 = now(); deck_measure(&b, s, y, &lv, c > 6 && !strcmp(op, "levels") ? atof(v[6]) : 60); double t1 = now();
	if (!strcmp(op, "levels")) { printf("%.2f s; mel %.1f low %.1f bus %.1f stems %.1f %.1f %.1f %.1f all %.1f |", t1 - t0, lv.mel, lv.low, lv.bus, lv.stem[0], lv.stem[1], lv.stem[2], lv.stem[3], lv.all); for (int i = 0; i < y->nparts; i++) printf(" %.1f/%.1f", lv.pre[i], lv.post[i]); puts(""); return 0; }
	if (!strcmp(op, "stems")) {                              // eight channels of float: base L R, bass2 L R ...
		Deck *k = deck_new(&b, s, y, &lv); double secs = atof(v[6]); int64_t from = c > 8 ? (int64_t)(atof(v[8]) * SR) : 0; if (secs <= 0) secs = (double)deck_len(k) / SR; int N = (int)(secs * SR), warm = 3; if (c > 9) engine_solo = atoi(v[9]);
		deck_seek(k, from - warm * BLOCK); FILE *f = fopen(v[7], "wb"); static float o[STEMS][2][BLOCK], z[BLOCK][8]; float *p[STEMS][2]; for (int i = 0; i < STEMS; i++) for (int j = 0; j < 2; j++) p[i][j] = o[i][j];
		int m0 = b.made; double t2 = now(), worst = 0; for (int i = -warm * BLOCK; i < N; i += BLOCK) { double q = now(); deck_render(k, p); q = now() - q; if (i >= 0 && q > worst) worst = q; if (i < 0) continue; for (int j = 0; j < BLOCK; j++) for (int a = 0; a < 8; a++) z[j][a] = o[a / 2][a % 2][j]; fwrite(z, 32, N - i < BLOCK ? N - i : BLOCK, f); }
		fclose(f); double t3 = now(); fprintf(stderr, "%s/%s: measured %.2f s; rendered %.1f s in %.3f s (%.1f%%), worst block %.1f ms; %d notes made, %d found, %.1f MB\n", s->title, y->name, t1 - t0, secs, t3 - t2, 100 * (t3 - t2) / secs, worst * 1000, b.made - m0, b.hits, b.bytes / 1e6); deck_free(k);
	}
	song_free(s); return 0;
}
