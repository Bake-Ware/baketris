// The player without a game: renders, measures and looks into songs, for the tools and the tests.
#include "engine.h"
#include "player.h"
#include <stdio.h>
#include <time.h>
static uint8_t *slurp(const char *p, int *n) { FILE *f = fopen(p, "rb"); if (!f) { fprintf(stderr, "no %s\n", p); exit(1); } fseek(f, 0, SEEK_END); *n = (int)ftell(f); rewind(f); uint8_t *b = malloc(*n + 1); *n = (int)fread(b, 1, *n, f); b[*n] = 0; fclose(f); return b; }
#ifdef __linux__
#include <linux/perf_event.h>
#include <sys/syscall.h>
#include <unistd.h>
static double instructions(void) {                       // this thread's, in user space: hardly depends on what else the machine does
	static int fd = -2; if (fd == -2) { struct perf_event_attr a; memset(&a, 0, sizeof a); a.size = sizeof a; a.type = PERF_TYPE_HARDWARE; a.config = PERF_COUNT_HW_INSTRUCTIONS; a.exclude_kernel = 1; a.exclude_hv = 1; a.read_format = 3; fd = (int)syscall(SYS_perf_event_open, &a, 0, -1, -1, 0); }
	uint64_t v[3] = {0}; if (fd < 0 || read(fd, v, 24) < 24 || !v[2]) return 0; return (double)v[0] * v[1] / v[2];
}
#else
static double instructions(void) { return 0; }
#endif
static double now(void) { struct timespec t; clock_gettime(CLOCK_THREAD_CPUTIME_ID, &t); return t.tv_sec + t.tv_nsec / 1e9; }
static Voices vs; static Styles st;
static const Style *style(const char *n) { for (int i = 0; i < st.n; i++) if (!strcmp(st.s[i].name, n)) return &st.s[i]; fprintf(stderr, "no style %s\n", n); exit(1); }
static void show(const Song *s) { printf("%s | %s | %d bars, %.1f bpm, %.1f s, tune %d, bass %d, figure %d, hits %d | %s\n", s->title, s->maker, s->nbars, s->bpm, s->time[s->nsteps] / SR, s->nmel, s->nbass, s->nfig, s->nhits, s->info); }

static void match(Bank *b, const Song *s, const Style *y, Levels *lv, const char *file, const char *song) {      // as loud as it is said to be there, all four stems together
	char nm[96], a[64], q[64], l[256]; const char *z = strrchr(song, '/'); snprintf(nm, sizeof nm, "%s", z ? z + 1 : song); if (strrchr(nm, '.')) *strrchr(nm, '.') = 0;
	FILE *f = fopen(file, "r"); float want = 0, w; if (!f) exit(1); while (fgets(l, sizeof l, f)) if (*l != '#' && sscanf(l, "%63s %63s %f", a, q, &w) == 3 && !strcmp(a, nm) && !strcmp(q, y->name)) want = w; fclose(f); if (want == 0) return;
	Deck *k = deck_new(b, s, y, lv); static float o[STEMS][2][BLOCK]; float *p[STEMS][2]; for (int i = 0; i < STEMS; i++) for (int j = 0; j < 2; j++) p[i][j] = o[i][j];
	Lufs u; lufs_init(&u); deck_seek(k, deck_len(k) - 24 * BLOCK); for (int i = -24; i < deck_len(k) / BLOCK; i++) { deck_render(k, p); for (int j = 0; j < 2; j++) for (int m = 1; m < STEMS; m++) for (int x = 0; x < BLOCK; x++) o[0][j][x] += o[m][j][x]; if (i >= 0) lufs_add(&u, o[0][0], o[0][1], BLOCK); }
	float got = lufs_get(&u); lufs_free(&u); deck_free(k); if (fabsf(want - got) < 3) lv->all += want - got;
}

int main(int c, char **v) {
	if (c < 5) { fprintf(stderr, "player VOICES STYLES info SONG... | stems SONG STYLE SECS OUT.f32 [FROM] [SOLO] | levels SONG STYLE [SECS]\n"); return 1; }
	denormals_off(); int n; char *t = (char *)slurp(v[1], &n); if (voices_parse(&vs, t, n)) { fprintf(stderr, "voices: %s\n", vs.err); return 1; } t = (char *)slurp(v[2], &n); if (styles_parse(&st, &vs, t, n)) { fprintf(stderr, "styles: %s\n", st.err); return 1; }
	char err[160]; const char *op = v[3];
	if (!strcmp(op, "info")) { int bad = 0; for (int i = 4; i < c; i++) { uint8_t *d = slurp(v[i], &n); Song *s = song_from_midi(d, n, "", err); if (s) show(s); else { printf("%s: %s\n", v[i], err); bad++; } song_free(s); free(d); } return bad; }
	if (!strcmp(op, "table")) {                              // table OUT SONG [FIRST [LAST [LOUDNESS]]]: what the styles need for a song, measured over all of it (audio/levels.bin)
		uint8_t *d = slurp(v[5], &n), e[LEV_BYTES]; Song *s = song_from_midi(d, n, "", err); FILE *f = fopen(v[4], "wb"); if (!s || !f) return 1;
		for (int i = c > 6 ? atoi(v[6]) : 0; i < st.n && i <= (c > 7 ? atoi(v[7]) : 999); i++) { Bank b; Levels lv; bank_init(&b, &vs, 24 << 20); deck_measure(&b, s, &st.s[i], &lv, 60, 0, 0); if (c > 8) match(&b, s, &st.s[i], &lv, v[8], v[5]); lev_pack(e, s->hash, st.s[i].hash, &lv); fwrite(e, 1, LEV_BYTES, f); bank_free(&b); }
		fclose(f); return 0;
	}
	if (!strcmp(op, "live")) {                               // live SONG OUT.f32 SECS LEVELS|- t:op:a:b ...: the player as a game drives it, its thread and all, in real time
		int m; char *q = (char *)slurp(v[1], &m); player_start(1); player_put(P_VOICES, (uint8_t *)q, m); q = (char *)slurp(v[2], &m); player_put(P_STYLESHEET, (uint8_t *)q, m); if (strcmp(v[7], "-")) { uint8_t *l = slurp(v[7], &m); player_put(P_LEVELS, l, m); }
		uint8_t *d = slurp(v[4], &m); int id = player_put(P_MIDI, d, m); FILE *f = fopen(v[5], "wb"); double secs = atof(v[6]); int next = 8, style = -2, wait = -1; static float o[1024]; struct timespec z0; clock_gettime(CLOCK_MONOTONIC, &z0);
		for (int64_t at = 0; at < secs * SR; at += 512) {
			double T = (double)at / SR; while (next < c && atof(v[next]) <= T) { double t; int p; double a = 0, b2 = 0; sscanf(v[next++], "%lf:%d:%lf:%lf", &t, &p, &a, &b2); player_do(p, p == P_PLAY ? id : a, p == P_PLAY ? a : b2); }
			for (;;) { struct timespec z; clock_gettime(CLOCK_MONOTONIC, &z); double left = T - (z.tv_sec - z0.tv_sec) - (z.tv_nsec - z0.tv_nsec) / 1e9; if (left <= 0) break; struct timespec y = {0, left > 0.01 ? 10000000 : (long)(left * 1e9)}; nanosleep(&y, 0); }
			player_mix(o, 512); fwrite(o, 8, 512, f);
			int y = (int)player_do(P_STYLE, 0, 0), w = (int)player_do(P_WAITING, 0, 0); if (y != style || w != wait) { fprintf(stderr, "%.3f s: style %d%s at %.3f, to the bar %.3f\n", T, y, w ? " (waiting)" : "", player_do(P_POS, 0, 0), player_do(P_TO_BAR, 0, 0)); style = y; wait = w; }
		}
		fprintf(stderr, "missed %g, notes %.1f MB, load %.1f%%\n", player_do(P_MISSED, 0, 0), player_do(P_USED, 0, 0) / 1e6, 100 * player_do(P_LOAD, 0, 0)); fclose(f); player_end(); return 0;
	}
	uint8_t *d = slurp(v[4], &n); Song *s = song_from_midi(d, n, "", err); if (!s) { fprintf(stderr, "%s\n", err); return 1; }
	const Style *y = style(v[5]); Bank b; bank_init(&b, &vs, 24 << 20); Levels lv; double t0 = now(); deck_measure(&b, s, y, &lv, c > 6 && !strcmp(op, "levels") ? atof(v[6]) : 60, 0, 0); double t1 = now();
	if (!strcmp(op, "levels")) { printf("%.2f s; mel %.1f low %.1f bus %.1f stems %.1f %.1f %.1f %.1f all %.1f |", t1 - t0, lv.mel, lv.low, lv.bus, lv.stem[0], lv.stem[1], lv.stem[2], lv.stem[3], lv.all); for (int i = 0; i < y->nparts; i++) printf(" %.1f/%.1f", lv.pre[i], lv.post[i]); puts(""); return 0; }
	if (!strcmp(op, "stems")) {                              // eight channels of float: base L R, bass2 L R ...
		Deck *k = deck_new(&b, s, y, &lv); double secs = atof(v[6]); int64_t from = c > 8 ? (int64_t)(atof(v[8]) * SR) : 0; if (secs <= 0) secs = (double)deck_len(k) / SR; int N = (int)(secs * SR), warm = 3; if (c > 9) engine_solo = atoi(v[9]);
		deck_seek(k, from - warm * BLOCK); FILE *f = strcmp(v[7], "-") ? fopen(v[7], "wb") : 0; static float o[STEMS][2][BLOCK], z[BLOCK][8]; float *p[STEMS][2]; for (int i = 0; i < STEMS; i++) for (int j = 0; j < 2; j++) p[i][j] = o[i][j];
		int m0 = b.made; double t2 = now(), worst = 0, i0 = instructions(), iw = 0; for (int i = -warm * BLOCK; i < N; i += BLOCK) { double q = now(), j0 = instructions(); deck_render(k, p); q = now() - q; j0 = instructions() - j0; if (i >= 0 && j0 > iw) iw = j0; if (i >= 0 && q > worst) worst = q; if (i < 0) continue; for (int j = 0; j < BLOCK; j++) for (int a = 0; a < 8; a++) z[j][a] = o[a / 2][a % 2][j]; if (f) fwrite(z, 32, N - i < BLOCK ? N - i : BLOCK, f); }
		if (f) fclose(f);
		double t3 = now(); fprintf(stderr, "%s/%s: measured %.2f s; rendered %.1f s in %.3f s (%.1f%%), worst block %.1f ms; %.0f M instructions/s, worst block %.0f M/s; %d notes made, %d found, %.1f MB\n", s->title, y->name, t1 - t0, secs, t3 - t2, 100 * (t3 - t2) / secs, worst * 1000, (instructions() - i0) / 1e6 / (secs + warm * (double)BLOCK / SR), iw / 1e6 * SR / BLOCK, b.made - m0, b.hits, b.bytes / 1e6); deck_free(k);
	}
	song_free(s); return 0;
}
