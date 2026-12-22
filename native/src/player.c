#include "engine.h"
#include "player.h"
#include <stdatomic.h>
#include <stdio.h>
#include <time.h>

// -- threads, where there are any --------------------------------------------------------------------------------------------------
#if defined(__wasm__)
typedef int Lock; static void lock(Lock *l) { (void)l; } static void unlock(Lock *l) { (void)l; }
static int wt_start(void) { return 0; } static void wt_stop(void) {} static void wt_wake(void) {}
#elif defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
typedef SRWLOCK Lock; static void lock(Lock *l) { AcquireSRWLockExclusive(l); } static void unlock(Lock *l) { ReleaseSRWLockExclusive(l); }
static HANDLE th, evn; static atomic_int quit;
static DWORD WINAPI run(void *a) { (void)a; denormals_off(); while (!atomic_load(&quit)) if (!player_step()) WaitForSingleObject(evn, 15); return 0; }
static int wt_start(void) { atomic_store(&quit, 0); evn = CreateEventA(0, 0, 0, 0); th = CreateThread(0, 8 << 20, run, 0, 0, 0); if (th) SetThreadPriority(th, THREAD_PRIORITY_ABOVE_NORMAL); return th != 0; }
static void wt_stop(void) { if (!th) return; atomic_store(&quit, 1); SetEvent(evn); WaitForSingleObject(th, INFINITE); CloseHandle(th); CloseHandle(evn); th = 0; }
static void wt_wake(void) { if (evn) SetEvent(evn); }
#else
#include <pthread.h>
#include <sys/time.h>
typedef pthread_mutex_t Lock; static void lock(Lock *l) { pthread_mutex_lock(l); } static void unlock(Lock *l) { pthread_mutex_unlock(l); }
static pthread_t th; static int has_th; static atomic_int quit; static pthread_mutex_t wm = PTHREAD_MUTEX_INITIALIZER; static pthread_cond_t wc = PTHREAD_COND_INITIALIZER; static int woken;
static void *run(void *a) {
	(void)a; denormals_off();
	while (!atomic_load(&quit)) if (!player_step()) { struct timeval t; gettimeofday(&t, 0); struct timespec u = {t.tv_sec, t.tv_usec * 1000 + 15000000}; if (u.tv_nsec >= 1000000000) { u.tv_nsec -= 1000000000; u.tv_sec++; } pthread_mutex_lock(&wm); if (!woken) pthread_cond_timedwait(&wc, &wm, &u); woken = 0; pthread_mutex_unlock(&wm); }
	return 0;
}
static int wt_start(void) { atomic_store(&quit, 0); pthread_attr_t a; pthread_attr_init(&a); pthread_attr_setstacksize(&a, 8 << 20); has_th = !pthread_create(&th, &a, run, 0); pthread_attr_destroy(&a); return has_th; }
static void wt_wake(void) { pthread_mutex_lock(&wm); woken = 1; pthread_cond_signal(&wc); pthread_mutex_unlock(&wm); }
static void wt_stop(void) { if (!has_th) return; atomic_store(&quit, 1); wt_wake(); pthread_join(th, 0); has_th = 0; }
#endif

// -- state ----------------------------------------------------------------------------------------------------------------------------
#define RING 65536                         // frames kept ready a stem: 1.37 s
#define AHEAD (RING - BLOCK)
#define SLOTS 3
#define MAX_SONGS 64
enum { S_FREE, S_PREP, S_READY, S_PLAY, S_FADE, S_DONE, S_LATE };
#define XF_THEME 0.30f                     // s: one style into another
#define XF_START 0.012f
#define LAYER_FADE 0.12f
#define KEEP_BARS 2

typedef struct { Song *s; int refs, gone; } SongRef;
typedef struct {
	atomic_int state; Deck *d; int song, style, start, cur; int64_t from, len; int32_t *bars; int nbars, guessed;     // start: a song's first deck, not a crossing
	float *r[STEMS][2]; atomic_llong wr, rd;       // how many frames were rendered, and read, since `from`
} Slot;
typedef struct { int play, song, style, stop, next, now; double seek; } Wish;     // play, stop, next: counters, each a new wish

static struct {
	int up, threaded; Voices vs; Styles st; Bank bank; Lock lk; SongRef song[MAX_SONGS]; Slot sl[SLOTS];
	Wish wish, did; char err[160]; uint8_t *lev, *fresh; int nlev, nfresh; atomic_int waiting;
	// between the threads
	atomic_int want, peak, paused, stop, layers, bar, loops, playing, style, songid, missed; atomic_llong pos; _Atomic float gains[STEMS]; double busy, made, margin;
	// the audio thread's own
	int play_i, fade_i; float xf, xstep, gate, lay[STEMS]; int on[STEMS], on_bar[STEMS], bars_done, last_bar; int prev;
} P;

void lev_pack(uint8_t *o, uint32_t a, uint32_t b, const Levels *l) {
	memcpy(o, &a, 4); memcpy(o + 4, &b, 4); uint32_t z = 1; memcpy(o + 8, &z, 4); float f[2 * MAX_PARTS + 4 + STEMS]; memcpy(f, l->pre, sizeof l->pre); memcpy(f + MAX_PARTS, l->post, sizeof l->post); float *t = f + 2 * MAX_PARTS; t[0] = l->mel; t[1] = l->low; t[2] = l->bus; t[3] = l->all; memcpy(t + 4, l->stem, sizeof l->stem);
	for (int i = 0; i < 2 * MAX_PARTS + 4 + STEMS; i++) { float v = f[i] * 100; int16_t q = (int16_t)lroundf(v < -32000 ? -32000 : v > 32000 ? 32000 : v); memcpy(o + 12 + 2 * i, &q, 2); }
}
int lev_find(const uint8_t *t, int n, uint32_t a, uint32_t b, Levels *l) {
	for (int i = 0; i + LEV_BYTES <= n; i += LEV_BYTES) { uint32_t x, y; memcpy(&x, t + i, 4); memcpy(&y, t + i + 4, 4); if (x != a || y != b) continue;
		float f[2 * MAX_PARTS + 4 + STEMS]; for (int j = 0; j < 2 * MAX_PARTS + 4 + STEMS; j++) { int16_t q; memcpy(&q, t + i + 12 + 2 * j, 2); f[j] = q / 100.0f; } memcpy(l->pre, f, sizeof l->pre); memcpy(l->post, f + MAX_PARTS, sizeof l->post); const float *q = f + 2 * MAX_PARTS; l->mel = q[0]; l->low = q[1]; l->bus = q[2]; l->all = q[3]; memcpy(l->stem, q + 4, sizeof l->stem); return 1; }
	return 0;
}
// What the same style needed for other songs: a good first guess (it is measured while it plays).
static int lev_guess(uint32_t b, Levels *l) {
	int c = 0; memset(l, 0, sizeof *l); float *o = (float *)l; const int F = (int)(sizeof(Levels) / sizeof(float));
	for (int i = 0; i + LEV_BYTES <= P.nlev && c < 8; i += LEV_BYTES) { uint32_t a, y; memcpy(&a, P.lev + i, 4); memcpy(&y, P.lev + i + 4, 4); Levels q; if (y != b || !lev_find(P.lev + i, LEV_BYTES, a, b, &q)) continue; for (int k = 0; k < F; k++) o[k] += ((float *)&q)[k]; c++; }
	for (int k = 0; k < F && c; k++) o[k] /= c;
	return c;
}
#ifdef __wasm__
// from the page's worker: the time (s), and a chance to mix what is due now while a long piece of rendering runs
__attribute__((import_module("env"), import_name("now"))) double js_now(void);
__attribute__((import_module("env"), import_name("breathe"))) void js_breathe(void);
static double clock_s(void) { return js_now(); }
#define breathe js_breathe
#else
#ifdef _WIN32
static double clock_s(void) { struct timespec t; timespec_get(&t, TIME_UTC); return t.tv_sec + t.tv_nsec / 1e9; }
#else
static double clock_s(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec + t.tv_nsec / 1e9; }
#endif
static void breathe(void) {}
#endif

// -- the rendering side ------------------------------------------------------------------------------------------------------------------
static void slot_free(Slot *s) {
	deck_free(s->d); s->d = 0; free(s->bars); s->bars = 0; if (s->song > 0) { lock(&P.lk); SongRef *q = &P.song[s->song]; if (!--q->refs && q->gone) { song_free(q->s); memset(q, 0, sizeof *q); } unlock(&P.lk); } s->song = 0; atomic_store(&s->state, S_FREE);
}
static void render_into(Slot *s) {
	int64_t w = atomic_load_explicit(&s->wr, memory_order_relaxed); float *o[STEMS][2]; int at = (int)(w & (RING - 1)); for (int i = 0; i < STEMS; i++) for (int c = 0; c < 2; c++) o[i][c] = s->r[i][c] + at;
	double t = clock_s(); deck_render(s->d, o); P.busy += clock_s() - t; P.made += (double)BLOCK / SR; atomic_store_explicit(&s->wr, w + BLOCK, memory_order_release);
}
static int top_up(int enough) {                                   // the emptiest ring first; enough: those that have this much are left
	breathe();
	Slot *b = 0; int64_t least = enough < RING - BLOCK + 1 ? enough : RING - BLOCK + 1;
	for (int i = 0; i < SLOTS; i++) { Slot *s = &P.sl[i]; int st = atomic_load(&s->state); if (st != S_READY && st != S_PLAY && st != S_FADE) continue; int64_t have = atomic_load_explicit(&s->wr, memory_order_relaxed) - atomic_load_explicit(&s->rd, memory_order_acquire); if (have < least) { least = have; b = s; } }
	if (!b) return 0;
	render_into(b); return 1;
}
static int other_wish(void) { lock(&P.lk); int r = P.wish.play != P.did.play || P.wish.stop != P.did.stop || P.wish.next != P.did.next; unlock(&P.lk); return r; }
static int while_measuring(void *a) { (void)a; for (int i = 0; i < 4 && top_up(RING * 3 / 4); i++) { } return other_wish(); }
static int64_t next_bar(const Slot *s, int64_t pos) { int64_t l = pos / s->len, x = pos - l * s->len; for (int b = 0; b < s->nbars; b++) if (s->bars[b] >= x) return l * s->len + s->bars[b]; return (l + 1) * s->len; }

static void lev_keep(uint32_t a, uint32_t b, const Levels *l) { uint8_t e[LEV_BYTES]; lev_pack(e, a, b, l); lock(&P.lk); P.lev = realloc(P.lev, P.nlev + LEV_BYTES); memcpy(P.lev + P.nlev, e, LEV_BYTES); P.nlev += LEV_BYTES; P.fresh = realloc(P.fresh, P.nfresh + LEV_BYTES); memcpy(P.fresh + P.nfresh, e, LEV_BYTES); P.nfresh += LEV_BYTES; unlock(&P.lk); }

static int prepare(int song, int style, int start, int now_, double seek) {      // a deck made ready; 0: something else was wished for meanwhile
	Slot *s = 0; for (int i = 0; i < SLOTS; i++) if (atomic_load(&P.sl[i].state) == S_FREE) { s = &P.sl[i]; break; }
	if (!s) return 0;
	lock(&P.lk); Song *so = P.song[song].s; if (so) P.song[song].refs++; unlock(&P.lk); if (!so) return 1;
	atomic_store(&s->state, S_PREP); s->song = song; s->style = style; s->start = start; s->cur = -1; double t0 = clock_s();
	const Style *st = &P.st.s[style]; Levels lv; lock(&P.lk); int have = lev_find(P.lev, P.nlev, so->hash, st->hash, &lv); unlock(&P.lk);
	s->guessed = 0; if (!have) { lock(&P.lk); have = s->guessed = lev_guess(st->hash, &lv) > 0; unlock(&P.lk); }
	if (!have) {
		if (!deck_measure(&P.bank, so, st, &lv, 10, while_measuring, 0)) { slot_free(s); return 0; }
		lev_keep(so->hash, st->hash, &lv);
	}
	top_up(RING / 2); s->d = deck_new(&P.bank, so, st, &lv); s->len = deck_len(s->d); s->nbars = so->nbars; s->bars = malloc(sizeof(int32_t) * (so->nbars + 1)); for (int b = 0; b < so->nbars; b++) s->bars[b] = (int32_t)(so->time[so->bar[b].at] + 0.5); s->bars[so->nbars] = (int32_t)s->len;
	static float scrap[STEMS][2][BLOCK]; float *o[STEMS][2]; for (int i = 0; i < STEMS; i++) for (int c = 0; c < 2; c++) o[i][c] = scrap[i][c];
	int64_t E, pos = atomic_load(&P.pos); int roll = start ? 1 : SR / BLOCK;
	if (start) E = (int64_t)(seek * SR); else if (atomic_load(&P.paused)) E = pos; else { E = pos + (int64_t)((P.margin + (clock_s() - t0) * 0.5) * SR); if (!now_) E = next_bar(s, E); }
	deck_seek(s->d, E - (int64_t)roll * BLOCK);              // (a second before it, unheard: its echoes and its room)
	for (int i = 0; i < roll; i++) { top_up(RING / 2); deck_render(s->d, o); if (other_wish()) { slot_free(s); return 0; } }
	s->from = E; atomic_store(&s->rd, 0); atomic_store(&s->wr, 0);
	for (int i = 0; i < 3; i++) { top_up(RING / 2); render_into(s); }
	if (other_wish()) { slot_free(s); return 0; }
	P.prev = style; atomic_store_explicit(&s->state, S_READY, memory_order_release); return 1;
}

int player_step(void) {
	if (!P.up) return 0;
	for (int i = 0; i < SLOTS; i++) {
		int st = atomic_load_explicit(&P.sl[i].state, memory_order_acquire); if (st == S_DONE) { slot_free(&P.sl[i]); return 1; }
		if (st == S_LATE) { P.margin = fmin(P.margin * 2, 3); slot_free(&P.sl[i]); lock(&P.lk); P.did.next = P.wish.next - 1; unlock(&P.lk); return 1; }
	}
	if (top_up(RING / 2)) return 1;
	lock(&P.lk); Wish w = P.wish, d = P.did; unlock(&P.lk);
	if (w.play != d.play || w.stop != d.stop || w.next != d.next) {
		int nfree = 0, busy = -1; for (int i = 0; i < SLOTS; i++) { int want = S_READY; atomic_compare_exchange_strong(&P.sl[i].state, &want, S_DONE); int st = atomic_load(&P.sl[i].state); if (st == S_DONE) slot_free(&P.sl[i]); st = atomic_load(&P.sl[i].state); if (st == S_FREE) nfree++; if (st == S_PLAY) busy = P.sl[i].style; }
		if (!nfree) return top_up(RING);                         // (two are fading yet)
		P.did = w; int ok = 1;
		if (w.play != d.play && w.song > 0) { ok = prepare(w.song, w.style, 1, 1, w.seek); }
		else if (w.next != d.next && w.song > 0 && busy >= 0 && busy != w.style) ok = prepare(w.song, w.style, 0, w.now, 0);
		if (!ok) { lock(&P.lk); P.did = d; P.did.stop = w.stop; unlock(&P.lk); }
		return 1;
	}
	if (top_up(RING)) return 1;
#ifndef __wasm__                                                   // (a browser measures in a second worker: player_measure)
	for (int i = 0; i < SLOTS; i++) {                          // nothing pressing: measure what plays on a guess
		Slot *s = &P.sl[i]; if (atomic_load(&s->state) != S_PLAY || !s->guessed) continue;
		const Style *st = &P.st.s[s->style]; Song *so = P.song[s->song].s; Levels lv; s->guessed = 0;
		if (deck_measure(&P.bank, so, st, &lv, 10, while_measuring, 0)) { lev_keep(so->hash, st->hash, &lv); deck_level(s->d, &lv); } else s->guessed = 1;
		return 1;
	}
#endif
	return 0;
}

// -- the sound card's side: no waiting, no memory, no files ----------------------------------------------------------------------------------
static void on_bar(void) {
	int want = atomic_load(&P.want), peak = atomic_exchange(&P.peak, want), m = 0; P.bars_done++; if (want > peak) peak = want;
	for (int k = 1; k < STEMS; k++) { if (peak >= k && !P.on[k]) { P.on[k] = 1; P.on_bar[k] = P.bars_done; } else if (want < k && P.on[k] && P.bars_done - P.on_bar[k] >= KEEP_BARS) P.on[k] = 0; m |= P.on[k] << (k - 1); }
	atomic_store(&P.layers, m);
}
static int read_slot(Slot *s, float *lr, int n, const float *a, const float *b) {      // n frames with every stem's level going from a to b
	int64_t rd = atomic_load_explicit(&s->rd, memory_order_relaxed), have = atomic_load_explicit(&s->wr, memory_order_acquire) - rd; int c = have < n ? (int)have : n, at = (int)(rd & (RING - 1));
	for (int k = 0; k < STEMS; k++) {
		if (a[k] <= 0 && b[k] <= 0) continue;
		const float *restrict L = s->r[k][0], *restrict R = s->r[k][1]; float g = a[k], st = (b[k] - a[k]) / n; for (int i = 0; i < c; i++) { int j = (at + i) & (RING - 1); lr[2 * i] += L[j] * g; lr[2 * i + 1] += R[j] * g; g += st; }
	}
	atomic_store_explicit(&s->rd, rd + c, memory_order_release); return c;
}
static void finish_fade(void) { if (P.fade_i >= 0) { atomic_store_explicit(&P.sl[P.fade_i].state, S_DONE, memory_order_release); P.fade_i = -1; } P.xf = 1; }
void player_mix(float *lr, int frames) {
	memset(lr, 0, sizeof(float) * 2 * frames); if (!P.up) return;
	while (frames > 0) {
		int n = frames < 256 ? frames : 256, stop = atomic_load(&P.stop), pau = atomic_load(&P.paused); Slot *cur = P.play_i >= 0 ? &P.sl[P.play_i] : 0;
		if (P.gate <= 0 && cur && stop) { finish_fade(); atomic_store_explicit(&cur->state, S_DONE, memory_order_release); P.play_i = -1; cur = 0; atomic_store(&P.playing, 0); atomic_store(&P.pos, 0); }
		if (P.gate <= 0 && pau) finish_fade();
		int64_t u = cur ? cur->from + atomic_load_explicit(&cur->rd, memory_order_relaxed) : 0;
		for (int i = 0; i < SLOTS; i++) {
			Slot *s = &P.sl[i]; if (atomic_load_explicit(&s->state, memory_order_acquire) != S_READY) continue;
			int go = s->start ? 1 : !cur || cur->song != s->song || stop ? -1 : s->from < u || (P.fade_i >= 0 && s->from <= u + n) ? -1 : s->from == u ? 1 : 0;
			if (!go) { if (s->from - u < n) n = (int)(s->from - u); continue; }
			int want = S_READY; if (!atomic_compare_exchange_strong(&s->state, &want, go > 0 ? S_PLAY : S_LATE)) continue;
			if (go < 0) continue;
			finish_fade(); if (cur) { P.fade_i = P.play_i; atomic_store(&cur->state, S_FADE); P.xf = 0; }
			P.play_i = i; cur = s; u = s->from; P.xstep = 1 / ((s->start ? XF_START : XF_THEME) * SR); atomic_store(&P.style, s->style); atomic_store(&P.songid, s->song); atomic_store(&P.playing, 1);
			if (s->start) { P.last_bar = -1; P.bars_done = 0; for (int k = 0; k < STEMS; k++) { P.on[k] = k == 0; P.on_bar[k] = 0; P.lay[k] = k == 0; } atomic_store(&P.layers, 0); atomic_store(&P.loops, 0); atomic_store(&P.waiting, 0); P.gate = 1; atomic_store(&P.stop, 0); stop = 0; }
		}
		if (!cur) { memset(lr, 0, sizeof(float) * 2 * frames); return; }
		float to = pau || stop ? 0 : 1; if (P.gate <= 0 && to <= 0) { atomic_store(&P.pos, u); return; }
		int64_t in = u % cur->len; int b = cur->cur; if (b < 0 || in < cur->bars[b] || in >= cur->bars[b + 1]) { int a = 0, z = cur->nbars; while (z - a > 1) { int m = (a + z) / 2; if (cur->bars[m] <= in) a = m; else z = m; } b = cur->cur = a; }
		if (b != P.last_bar) { P.last_bar = b; on_bar(); atomic_store(&P.bar, b); atomic_store(&P.loops, (int)(u / cur->len)); }
		if (cur->bars[b + 1] - in < n) n = (int)(cur->bars[b + 1] - in);
		if (n < 1) n = 1;
		float a[STEMS], z[STEMS], x0 = P.xf, x1 = x0 + n * P.xstep, g0 = P.gate, gs = n / (0.010f * SR), g1; if (x1 > 1) x1 = 1; g1 = to > g0 ? (g0 + gs > to ? to : g0 + gs) : (g0 - gs < to ? to : g0 - gs);
		float in0 = fsin1(x0 * 0.25f), in1 = fsin1(x1 * 0.25f), out0 = fsin1(0.25f + x0 * 0.25f), out1 = fsin1(0.25f + x1 * 0.25f), old[STEMS];
		for (int k = 0; k < STEMS; k++) { old[k] = P.lay[k]; float t = P.on[k] ? 1 : 0, d = n / (LAYER_FADE * SR); P.lay[k] = P.lay[k] < t ? (P.lay[k] + d > t ? t : P.lay[k] + d) : (P.lay[k] - d < t ? t : P.lay[k] - d); a[k] = old[k] * in0 * g0; z[k] = P.lay[k] * in1 * g1; atomic_store_explicit(&P.gains[k], P.lay[k], memory_order_relaxed); }
		int c = read_slot(cur, lr, n, a, z);
		if (P.fade_i >= 0) { float fa[STEMS], fz[STEMS]; for (int k = 0; k < STEMS; k++) { fa[k] = old[k] * out0 * g0; fz[k] = P.lay[k] * out1 * g1; } read_slot(&P.sl[P.fade_i], lr, c, fa, fz); if (x1 >= 1) finish_fade(); }
		P.xf = x1; P.gate = g1; if (c < n) { atomic_fetch_add(&P.missed, 1); atomic_store(&P.pos, u + c); return; }      // not rendered in time: silence, and on from the same place
		u += n; atomic_store_explicit(&P.pos, u, memory_order_release); lr += 2 * n; frames -= n;
	}
}

#ifdef __wasm__
// -- for a browser: a second one of these measures, and a third, on the page itself, answers questions about what is heard -------------
int player_measure(int song, int style, uint8_t *out) {
	Song *so = song > 0 && song < MAX_SONGS ? P.song[song].s : 0; Levels lv; if (!so || style < 0 || style >= P.st.n || !deck_measure(&P.bank, so, &P.st.s[style], &lv, 10, 0, 0)) return 0;
	lev_pack(out, so->hash, P.st.s[style].hash, &lv); return LEV_BYTES;
}
int player_due(void) {                             // is there something to mix?
	if (P.play_i >= 0) return 1;
	for (int i = 0; i < SLOTS; i++) if (atomic_load(&P.sl[i].state) == S_READY) return 1;
	return 0;
}
int player_guessed(void) { return P.play_i >= 0 && P.sl[P.play_i].guessed ? P.sl[P.play_i].style : -1; }
double player_at(void) { return (double)atomic_load(&P.pos); }
void player_tell(int song, int heard, int style, int wish, double pos, int loops, int bar, int layers) {
	P.wish.song = song; P.wish.style = wish; atomic_store(&P.playing, heard); atomic_store(&P.waiting, song > 0 && !heard); atomic_store(&P.style, style); atomic_store(&P.pos, (int64_t)pos); atomic_store(&P.loops, loops); atomic_store(&P.bar, bar); atomic_store(&P.layers, layers);
}
#endif

// -- the game's side ---------------------------------------------------------------------------------------------------------------------------
int player_start(int threaded) {
	if (P.up) return 1;
	memset(&P, 0, sizeof P); P.up = 1; P.play_i = P.fade_i = -1; P.xf = 1; P.margin = 0.10; P.prev = -1; atomic_store(&P.style, -1); P.threaded = threaded;
#if !defined(__wasm__) && !defined(_WIN32)
	pthread_mutex_init(&P.lk, 0);
#elif defined(_WIN32)
	InitializeSRWLock(&P.lk);
#endif
	for (int i = 0; i < SLOTS && threaded >= 0; i++) { P.sl[i].cur = -1; for (int k = 0; k < STEMS; k++) for (int c = 0; c < 2; c++) if (!(P.sl[i].r[k][c] = calloc(RING, sizeof(float)))) return 0; }
	return 1;
}
static int ready(void) { return P.vs.n > 0 && P.st.n > 0; }
void player_end(void) {
	if (!P.up) return;
	wt_stop(); P.up = 0; for (int i = 0; i < SLOTS; i++) { if (atomic_load(&P.sl[i].state) != S_FREE) slot_free(&P.sl[i]); for (int k = 0; k < STEMS; k++) for (int c = 0; c < 2; c++) free(P.sl[i].r[k][c]); }
	for (int i = 0; i < MAX_SONGS; i++) song_free(P.song[i].s);
	bank_free(&P.bank); styles_free(&P.st); voices_free(&P.vs); free(P.lev); free(P.fresh); P.lev = P.fresh = 0;
}
static Song *song_of(double a) { int i = (int)a; return i > 0 && i < MAX_SONGS ? P.song[i].s : 0; }
static double beat_len(const Song *s, double *since, double pos) {
	int64_t len = (int64_t)(s->time[s->nsteps] + 0.5), p = (int64_t)pos % len; int a = 0, b = s->nbars; while (b - a > 1) { int m = (a + b) / 2; if (s->time[s->bar[m].at] <= p + 0.5) a = m; else b = m; }
	const Bar *q = &s->bar[a]; int st = q->kind == M_COMPOUND ? 6 : 4, k = q->at; while (k + st < q->at + q->steps && s->time[k + st] <= p + 0.5) k += st; int e = k + st > q->at + q->steps ? q->at + q->steps : k + st; if (since) *since = (p - s->time[k]) / SR; return (s->time[e] - s->time[k]) / SR;
}
double player_do(int op, double a, double b) {
	if (!P.up) return 0;
	double r = 0; int wake = 0; lock(&P.lk); Song *s = song_of(P.wish.song); int64_t pos = atomic_load(&P.pos); int heard = atomic_load(&P.playing) && !atomic_load(&P.waiting) && P.wish.song > 0;
	switch (op) {
	case P_PLAY: if (!song_of(a) || b < 0 || b >= P.st.n) break; P.wish.play++; P.wish.next++; P.wish.song = (int)a; P.wish.style = (int)b; atomic_store(&P.waiting, 1); atomic_store(&P.stop, 1); atomic_store(&P.want, 0); atomic_store(&P.peak, 0); atomic_store(&P.pos, 0); atomic_store(&P.loops, 0); atomic_store(&P.layers, 0); atomic_store(&P.paused, 0); r = wake = 1; break;
	case P_CROSS: if (a < 0 || a >= P.st.n || !P.wish.song) break; P.wish.style = (int)a; P.wish.now = b != 0; P.wish.next++; r = wake = 1; break;
	case P_STOP: P.wish.song = 0; P.wish.stop++; atomic_store(&P.stop, 1); atomic_store(&P.waiting, 0); atomic_store(&P.paused, 0); atomic_store(&P.layers, 0); wake = 1; break;
	case P_PAUSE: atomic_store(&P.paused, a != 0); break;
	case P_WANT: { int v = a < 0 ? 0 : a > 3 ? 3 : (int)a, k = atomic_load(&P.peak); atomic_store(&P.want, v); while (v > k && !atomic_compare_exchange_weak(&P.peak, &k, v)) { } break; }
	case P_POS: r = heard && s ? (double)(pos % (int64_t)(s->time[s->nsteps] + 0.5)) / SR : 0; break;
	case P_LEN: r = s ? s->time[s->nsteps] / SR : 0; break;
	case P_LOOPS: r = heard ? atomic_load(&P.loops) : 0; break;
	case P_BAR: r = heard ? atomic_load(&P.bar) : 0; break;
	case P_TO_BAR: case P_BAR_LEN: if (s) { int64_t len = (int64_t)(s->time[s->nsteps] + 0.5), p = heard ? pos % len : 0; int k = song_bar_at(s, 0); int x = 0, z = s->nbars; (void)k; while (z - x > 1) { int m = (x + z) / 2; if (s->time[s->bar[m].at] <= p + 0.5) x = m; else z = m; } double e = s->time[s->bar[x].at + s->bar[x].steps]; r = op == P_BAR_LEN ? (e - s->time[s->bar[x].at]) / SR : heard ? (e - p) / SR : 0; } break;
	case P_SINCE_BEAT: if (s && heard) beat_len(s, &r, (double)pos); break;
	case P_BEAT_LEN: r = s ? beat_len(s, 0, heard ? (double)pos : 0) : 0; break;
	case P_PLAYING: r = P.wish.song > 0; break;
	case P_SONG: r = P.wish.song; break;
	case P_STYLE: r = heard ? atomic_load(&P.style) : P.wish.style; break;
	case P_NEXT: r = P.wish.song && heard && atomic_load(&P.style) != P.wish.style ? P.wish.style : -1; break;
	case P_LAYERS: r = heard ? atomic_load(&P.layers) : 0; break;
	case P_WAITING: r = P.wish.song > 0 && atomic_load(&P.waiting); break;
	case P_MISSED: r = atomic_load(&P.missed); break;
	case P_USED: r = (double)P.bank.bytes; break;
	case P_LOAD: r = P.made > 0 ? P.busy / P.made : 0; break;
	case P_FORGET: { Song *q = song_of(a); int i = (int)a; if (!q || i == P.wish.song) break; if (P.song[i].refs) P.song[i].gone = 1; else { song_free(q); memset(&P.song[i], 0, sizeof(SongRef)); } r = 1; break; }
	case P_BARS: { Song *q = song_of(a); r = q ? q->nbars : 0; break; }
	case P_SECS: { Song *q = song_of(a); r = q ? q->time[q->nsteps] / SR : 0; break; }
	case P_STYLES: r = P.st.n; break;
	case P_GAIN: { int k = (int)a & 3; r = heard ? atomic_load(&P.gains[k]) : 0; break; }
	case P_SEEK: P.wish.seek = a < 0 ? 0 : a; break;
	}
	unlock(&P.lk); if (wake) wt_wake(); return r;
}
int player_put(int op, const uint8_t *d, int n) {
	if (!P.up) return 0;
	int r = 0;
	switch (op) {
	case P_VOICES: if (P.vs.n) return 1; r = voices_parse(&P.vs, (const char *)d, n) == 0; if (!r) snprintf(P.err, 160, "voices: %s", P.vs.err); else bank_init(&P.bank, &P.vs, (sizeof(void *) == 4 ? 16u : 24u) << 20); return r;
	case P_STYLESHEET: if (P.st.n || !P.vs.n) return P.st.n > 0; r = styles_parse(&P.st, &P.vs, (const char *)d, n) == 0; if (!r) snprintf(P.err, 160, "styles: %s", P.st.err); if (ready() && P.threaded > 0) return wt_start(); return r;
	case P_LEVELS: n = n / LEV_BYTES * LEV_BYTES; if (n <= 0) return 0; lock(&P.lk); P.lev = realloc(P.lev, P.nlev + n); memcpy(P.lev + P.nlev, d, n); P.nlev += n; unlock(&P.lk);
#ifdef __wasm__
		if (n == LEV_BYTES && P.play_i >= 0 && P.sl[P.play_i].guessed) { Slot *q = &P.sl[P.play_i]; Levels l; if (lev_find(d, n, P.song[q->song].s->hash, P.st.s[q->style].hash, &l)) { q->guessed = 0; deck_level(q->d, &l); } }
#endif
		return n / LEV_BYTES;
	case P_MIDI: { Song *s = song_from_midi(d, n, "", P.err); if (!s) return 0; lock(&P.lk); for (int i = 1; i < MAX_SONGS; i++) if (!P.song[i].s) { P.song[i] = (SongRef){s, 0, 0}; r = i; break; } unlock(&P.lk); if (!r) { song_free(s); snprintf(P.err, 160, "Too many songs at once."); } return r; }
	case P_FIND_STYLE: for (int i = 0; i < P.st.n; i++) if ((int)strlen(P.st.s[i].name) == n && !memcmp(P.st.s[i].name, d, n)) return i; return -1;
	}
	return 0;
}
int player_get(int op, int a, uint8_t *o, int max) {
	int n = 0; if (!P.up) return 0;
	lock(&P.lk);
	if (op == P_ERROR) { n = (int)strlen(P.err); if (n > max) n = max; memcpy(o, P.err, n); }
	else if (op == P_NEW_LEVELS) { n = P.nfresh; if (o && n <= max && n) { memcpy(o, P.fresh, n); P.nfresh = 0; } }
	else if (op == P_INFO) { Song *s = song_of(a); if (s) { char t[1024]; n = snprintf(t, sizeof t, "%s\n%s\n%.1f\n%d\n%.1f\n%s", s->title, s->maker, s->time[s->nsteps] / SR, s->nbars, s->bpm, s->info); if (n > max) n = max; memcpy(o, t, n); } }
	unlock(&P.lk); return n;
}
