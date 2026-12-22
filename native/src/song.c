// A MIDI file read and understood: the notes, the bars, the key and the chords, the tune. Nothing in the file is trusted.
#include "song.h"
#include <ctype.h>
#include <stdio.h>

#define MAX_NOTES 120000
#define MAX_LANES 96
#define MAX_BARS 1200
#define MAX_SECS 900.0
#define MAX_MAP 4096

typedef struct { uint32_t on, off; double a, b; int16_t lane; uint8_t key, vel, used; } Raw;       // ticks; then steps
typedef struct { int track, ch, prog, n; char name[48]; float vol; } Lane;
typedef struct { uint32_t t; int v, w; } Mark;                  // tempo (us) / metre (num, den) / key (sf, minor) / section
typedef struct {
	Raw *n; int nn, cap; Lane lane[MAX_LANES]; int nlanes; Mark tempo[MAX_MAP], metre[256], key[256], sec[256]; int nt, nm, nk, ns;
	int ppq; double tick_us; char title[96], maker[96]; uint32_t end; int fmt, tracks;
} File;

static int by_t(const void *a, const void *b) { const Mark *x = a, *y = b; return x->t < y->t ? -1 : x->t > y->t; }
static int by_place(const void *a, const void *b) { const Raw *x = a, *y = b; return x->a != y->a ? (x->a < y->a ? -1 : 1) : x->key != y->key ? (int)y->key - x->key : x->lane - y->lane; }
static int by_a(const void *a, const void *b) { const Raw *x = a, *y = b; return x->on != y->on ? (x->on < y->on ? -1 : 1) : x->key != y->key ? (int)y->key - x->key : x->lane - y->lane; }
static int by_f(const void *a, const void *b) { float x = *(const float *)a, y = *(const float *)b; return x < y ? -1 : x > y; }
static int by_d(const void *a, const void *b) { double x = *(const double *)a, y = *(const double *)b; return x < y ? -1 : x > y; }

static void clean(char *o, int max, const uint8_t *s, int n) {    // a name as plain UTF-8, no control characters, one line
	int k = 0, sp = 1;
	for (int i = 0; i < n && k < max - 3; i++) {
		uint8_t c = s[i]; if (c < 32 || c == 127) c = ' ';
		if (c == ' ') { if (sp) continue; sp = 1; o[k++] = ' '; continue; }
		sp = 0;
		if (c < 128) o[k++] = (char)c;
		else {                                             // a good UTF-8 pair or triple as it is, all else as Latin-1
			int m = c >= 0xC2 && c <= 0xDF ? 1 : c >= 0xE1 && c <= 0xEC ? 2 : 0, ok = m && i + m < n && k + m < max - 1;
			for (int j = 1; ok && j <= m; j++) ok = (s[i + j] & 0xC0) == 0x80;
			if (ok) { for (int j = 0; j <= m; j++) o[k++] = (char)s[i + j]; i += m; }
			else if (c >= 0xA0) { o[k++] = (char)(0xC0 | c >> 6); o[k++] = (char)(0x80 | (c & 63)); }
		}
	}
	while (k && o[k - 1] == ' ') k--;
	o[k] = 0;
}
static int has(const char *s, const char *w) {                  // a word in a name, whatever its case
	int n = (int)strlen(w); for (; *s; s++) { int i = 0; while (i < n && s[i] && tolower((unsigned char)s[i]) == w[i]) i++; if (i == n) return 1; } return 0;
}

// -- reading ------------------------------------------------------------------------------------------------------------------
typedef struct { const uint8_t *p, *e; } Rd;
static uint32_t be(const uint8_t *p, int n) { uint32_t v = 0; while (n--) v = v << 8 | *p++; return v; }
static uint32_t vlq(Rd *r) { uint32_t v = 0; for (int i = 0; i < 4 && r->p < r->e; i++) { uint8_t c = *r->p++; v = v << 7 | (c & 127); if (!(c & 128)) break; } return v; }

static void track(File *f, Rd r, int tr) {
	int head[128][16]; memset(head, -1, sizeof head);        // the open note of each key: its index
	int lane[16], prog[16], bend[16], range[16], rpn[16]; float vol[16]; uint8_t pedal[16] = {0};
	for (int c = 0; c < 16; c++) { lane[c] = -1; prog[c] = 0; bend[c] = 0; range[c] = 2; rpn[c] = -1; vol[c] = 0.8f; }
	int first = f->nn; uint32_t t = 0; int st = 0; char name[48] = ""; uint32_t last = 0;
	while (r.p < r.e) {
		uint32_t d = vlq(&r); t = t + d < t || t + d > 0x7fffffff ? 0x7fffffff : t + d; if (r.p >= r.e) break;
		int c = *r.p; if (c & 128) r.p++; else c = st;
		if (c == 0xFF) {
			if (r.p >= r.e) break;
			int k = *r.p++; uint32_t n = vlq(&r); if (n > (uint32_t)(r.e - r.p)) n = (uint32_t)(r.e - r.p);
			const uint8_t *q = r.p; r.p += n; st = 0;
			if (k == 0x2F) break;
			if (k == 0x51 && n >= 3 && f->nt < MAX_MAP) { int us = (int)be(q, 3); if (us < 20000) us = 20000; f->tempo[f->nt++] = (Mark){t, us, 0}; }
			if (k == 0x58 && n >= 2 && f->nm < 256 && q[0] && q[0] < 33 && q[1] < 6) f->metre[f->nm++] = (Mark){t, q[0], 1 << q[1]};
			if (k == 0x59 && n >= 2 && f->nk < 256) { int sf = (int8_t)q[0]; if (sf >= -7 && sf <= 7) f->key[f->nk++] = (Mark){t, sf, q[1] == 1}; }
			if (k == 0x03) { clean(name, 48, q, (int)n); if (!f->title[0] && (tr == 0 || f->fmt == 0)) clean(f->title, 96, q, (int)n); }
			if (k == 0x02 && !f->maker[0]) clean(f->maker, 96, q, (int)n);
			if (k == 0x06 && f->ns < 256) { char w[24]; clean(w, 24, q, (int)n); int v = has(w, "verse") || has(w, "intro") ? 0 : has(w, "chorus") || has(w, "refrain") ? 1 : -1; if (v >= 0) f->sec[f->ns++] = (Mark){t, v, 0}; }
			continue;
		}
		if (c == 0xF0 || c == 0xF7) { uint32_t n = vlq(&r); if (n > (uint32_t)(r.e - r.p)) n = (uint32_t)(r.e - r.p); r.p += n; st = 0; continue; }
		if (c < 0x80) { r.p++; continue; }                     // a data byte with no status: on to the next
		if (c >= 0xF0) { st = 0; continue; }
		st = c; int hi = c >> 4, ch = c & 15, two = hi != 0xC && hi != 0xD; if (r.e - r.p < 1 + two) break;
		int a = r.p[0] & 127, b = two ? r.p[1] & 127 : 0; r.p += 1 + two;
		if (hi == 9 && b) {
			if (f->nn >= MAX_NOTES) continue;
			if (lane[ch] < 0 || (f->lane[lane[ch]].prog != prog[ch] && ch != 9)) {     // a lane: what one instrument plays in one track
				int L = -1; for (int i = 0; i < f->nlanes; i++) if (f->lane[i].track == tr && f->lane[i].ch == ch && (f->lane[i].prog == prog[ch] || ch == 9)) L = i;
				if (L < 0) { if (f->nlanes < MAX_LANES) { L = f->nlanes++; f->lane[L] = (Lane){.track = tr, .ch = ch, .prog = prog[ch], .vol = vol[ch]}; } else L = MAX_LANES - 1; }
				lane[ch] = L;
			}
			int o = head[a][ch]; if (o >= 0 && f->n[o].off == 0xffffffff) f->n[o].off = t;
			if (f->nn == f->cap) { f->cap = f->cap ? f->cap * 2 : 4096; f->n = realloc(f->n, sizeof(Raw) * f->cap); }
			int up = ch == 9 ? 0 : (int)lround(bend[ch] / 8192.0 * range[ch]), key = a + up; if (key < 0) key = 0; if (key > 127) key = 127;
			f->n[f->nn] = (Raw){.on = t, .off = 0xffffffff, .lane = (int16_t)lane[ch], .key = (uint8_t)key, .vel = (uint8_t)b}; head[a][ch] = f->nn++; f->lane[lane[ch]].n++; last = t;
		} else if (hi == 8 || hi == 9) {
			int o = head[a][ch]; if (o >= 0) { if (pedal[ch]) f->n[o].used = 1; else { f->n[o].off = t; head[a][ch] = -1; } }
			if (t > last) last = t;
		} else if (hi == 11) {
			if (a == 64) { int was = pedal[ch]; pedal[ch] = b >= 64; if (was && !pedal[ch]) for (int k = 0; k < 128; k++) { int o = head[k][ch]; if (o >= 0 && f->n[o].used) { f->n[o].off = t; f->n[o].used = 0; head[k][ch] = -1; } } }
			else if (a == 7) vol[ch] = b / 127.0f;
			else if (a == 101) rpn[ch] = b << 7 | (rpn[ch] < 0 ? 0 : rpn[ch] & 127);
			else if (a == 100) rpn[ch] = (rpn[ch] < 0 ? 0 : rpn[ch] & 0x3F80) | b;
			else if (a == 6 && rpn[ch] == 0) range[ch] = b > 24 ? 24 : b;
			else if (a == 123 || a == 120) for (int k = 0; k < 128; k++) { int o = head[k][ch]; if (o >= 0) { f->n[o].off = t; f->n[o].used = 0; head[k][ch] = -1; } }
		} else if (hi == 12) prog[ch] = a;
		else if (hi == 14) bend[ch] = (b << 7 | a) - 8192;
	}
	for (int i = first; i < f->nn; i++) { if (f->n[i].off == 0xffffffff) f->n[i].off = last > f->n[i].on ? last : f->n[i].on + (uint32_t)f->ppq; if (f->n[i].off <= f->n[i].on) f->n[i].off = f->n[i].on + 1; f->n[i].used = 0; }
	for (int i = 0; i < f->nlanes; i++) if (f->lane[i].track == tr) memcpy(f->lane[i].name, name, 48);
	if (last > f->end) f->end = last;
}

static int parse(File *f, const uint8_t *d, int n, char *err) {
#define NO(...) { snprintf(err, 160, __VA_ARGS__); return 0; }
	if (n > 8 && !memcmp(d, "RIFF", 4)) { int i = 12; while (i + 8 < n && memcmp(d + i, "MThd", 4)) i++; if (i + 8 >= n) NO("That is not a MIDI file."); d += i; n -= i; }
	int skip = 0; while (skip < 256 && skip + 14 < n && memcmp(d + skip, "MThd", 4)) skip++;       // (some have a few bytes before the header)
	d += skip; n -= skip;
	if (n < 14 || memcmp(d, "MThd", 4)) NO("That is not a MIDI file.");
	if (n > 8 << 20) NO("That file is too big for a song.");
	uint32_t hl = be(d + 4, 4); f->fmt = (int)be(d + 8, 2); int nt = (int)be(d + 10, 2), dv = (int)be(d + 12, 2);
	if (f->fmt == 2) NO("This file holds loose patterns (MIDI format 2), not one song.");
	if (f->fmt > 2) NO("That is not a MIDI file this game can read.");
	if (dv & 0x8000) { int fps = -(int8_t)(dv >> 8), sub = dv & 255; if (fps < 1) fps = 25; if (sub < 1) sub = 40; f->ppq = fps * sub / 2; f->tick_us = 1e6 / (fps * sub); if (f->ppq < 1) f->ppq = 1; }
	else f->ppq = dv ? dv : 480;
	const uint8_t *p = d + 8 + (hl > (uint32_t)(n - 8) ? 6 : hl), *e = d + n; int tr = 0; (void)nt;
	while (e - p >= 8 && tr < 512) {
		uint32_t len = be(p + 4, 4); int ok = !memcmp(p, "MTrk", 4); if (!ok && !(p[0] >= 32 && p[0] < 127)) { p++; continue; }
		p += 8; if (len > (uint32_t)(e - p)) len = (uint32_t)(e - p);
		if (ok) track(f, (Rd){p, p + len}, tr++);
		p += len;
	}
	f->tracks = tr; if (!f->nn) NO("There are no notes in that file.");
	if (f->tick_us > 0) { f->nt = 1; f->tempo[0] = (Mark){0, (int)(f->tick_us * f->ppq), 0}; }
	qsort(f->tempo, f->nt, sizeof(Mark), by_t); qsort(f->metre, f->nm, sizeof(Mark), by_t); qsort(f->key, f->nk, sizeof(Mark), by_t); qsort(f->sec, f->ns, sizeof(Mark), by_t);
	qsort(f->n, f->nn, sizeof(Raw), by_a);
	return 1;
}

typedef struct { double t, s; double us; } Seg;                 // the tempo map: from tick t at second s, us a quarter
typedef struct { Seg *g; int n, at; double ppq; } Clock;
static double secs(Clock *c, double t) { while (c->at > 0 && c->g[c->at].t > t) c->at--; while (c->at + 1 < c->n && c->g[c->at + 1].t <= t) c->at++; Seg *g = &c->g[c->at]; return g->s + (t - g->t) * g->us / 1e6 / c->ppq; }

// -- understanding --------------------------------------------------------------------------------------------------------------
typedef struct { double at; double steps; int num, den; } RawBar;
static int key_pcs(int k) { static const int MAJ = 0xAB5, MIN = 0x5AD; int m = k < 12 ? MAJ : MIN, r = k % 12; return ((m << r) | (m >> (12 - r))) & 0xFFF; }
static float clampf(float x, float a, float b) { return x < a ? a : x > b ? b : x; }

// The beats of a file played freely: tempo by autocorrelation, then the best path through the onsets.
static double *track_beats(const Raw *n, int nn, const double *at, int *nb, double *per) {
	double T = at[nn - 1] + 1; int F = (int)(T * 100) + 2; float *o = calloc(F, 4), *s = calloc(F, 4), *best = calloc(F, 4); int *from = malloc(sizeof(int) * F);
	for (int i = 0; i < nn; i++) { int k = (int)(at[i] * 100 + 0.5); if (k < F) o[k] += (0.4f + n[i].vel / 127.0f) * (n[i].key < 52 ? 1.6f : 1); }
	for (int i = 0; i < F; i++) { float a = o[i]; for (int j = 1; j < 4; j++) a += ((i - j >= 0 ? o[i - j] : 0) + (i + j < F ? o[i + j] : 0)) * (1 - j * 0.25f); s[i] = powf(a, 0.6f); }
	double bl = 50; float bv = -1;
	for (int L = 28; L < 120; L++) { float v = 0; for (int m = 1; m <= 4; m++) for (int i = L * m; i < F; i++) v += s[i] * s[i - L * m] / m; double x = log2(L / 52.0); v *= (float)exp(-0.9 * x * x); if (v > bv) { bv = v; bl = L; } }
	double mean = 0; for (int i = 0; i < F; i++) mean += s[i];
	mean = mean / F + 1e-6;
	for (int i = 0; i < F; i++) {
		float b = 0; int f = -1; for (int L = (int)(bl * 0.6); L <= (int)(bl * 1.6); L++) if (i - L >= 0) { double x = log2(L / bl); float v = best[i - L] - (float)(x * x * 40); if (v > b) { b = v; f = i - L; } }
		best[i] = b + s[i] / (float)mean; from[i] = f;
	}
	int e = F - 1; for (int i = F - 1; i > F - (int)(bl * 1.5) && i > 0; i--) if (best[i] > best[e]) e = i;
	int c = 0; for (int i = e; i >= 0; i = from[i]) c++;
	double *b = malloc(sizeof(double) * (c + 8)); int k = c; for (int i = e; i >= 0; i = from[i]) b[--k] = i / 100.0;
	*nb = c; *per = bl / 100; free(o); free(s); free(best); free(from); return b;
}

typedef struct { SNote *n; int c, cap; } SV;
static void sv(SV *v, SNote x) { if (v->c == v->cap) { v->cap = v->cap ? v->cap * 2 : 256; v->n = realloc(v->n, sizeof(SNote) * v->cap); } v->n[v->c++] = x; }

// The upper line of a lane's notes (sorted by onset): what one would sing of it.
static void skyline(const Raw *n, const int *ix, int c, SV *out) {
	double ref = 0; int have = 0, start = out->c;
	for (int i = 0; i < c;) {
		int j = i, top = i; while (j < c && n[ix[j]].a < n[ix[i]].a + 0.26) { if (n[ix[j]].key > n[ix[top]].key) top = j; j++; }
		const Raw *r = &n[ix[top]]; SNote *l = out->c > start ? &out->n[out->c - 1] : 0; int skip = 0;
		if (l && l->pos + l->len > r->a + 0.6 && l->m > r->key + 2) skip = 1;               // under a note that still sounds
		if (!skip && have && r->key < ref - 9) {                                              // far under the line: is it back soon?
			for (int k = j; k < c && n[ix[k]].a < r->a + 8; k++) if (n[ix[k]].key > ref - 6) { skip = 1; break; }
		}
		if (!skip) {
			if (l && l->pos + l->len > r->a) l->len = (float)(r->a - l->pos);
			sv(out, (SNote){(float)r->a, (float)(r->b - r->a), r->vel / 127.0f, (int8_t)r->key}); ref = have ? ref * 0.8 + r->key * 0.2 : r->key; have = 1;
		}
		i = j;
	}
}

static float snap(double x, double *dev) {                    // to the sixteenth, the triplet or the thirty-second it is meant to be
	static const double G[] = {0, 1, 2, 3, 4, 4 / 3.0, 8 / 3.0, 2 / 3.0, 10 / 3.0, 0.5, 1.5, 2.5, 3.5}; double b = floor(x / 4) * 4, r = x - b, best = 9, at = r;
	for (int i = 0; i < 13; i++) { double d = fabs(r - G[i]) + (i < 5 ? 0 : i < 7 ? 0.06 : 0.12); if (d < best) { best = d; at = G[i]; } }
	if (dev) *dev = fabs(r - at);
	return (float)(b + at);
}

Song *song_from_midi(const uint8_t *d, int len, const char *name, char *err) {
	File *f = calloc(1, sizeof *f); Song *s = 0; double *at = 0; Seg *seg = 0; RawBar *rb = 0; int *ix = 0; SV *sky = 0; double *org = 0; err[0] = 0;
	if (!parse(f, d, len, err)) goto out;
	// -- time
	if (!f->nt || f->tempo[0].t > 0) { if (f->nt == MAX_MAP) f->nt--; memmove(f->tempo + 1, f->tempo, sizeof(Mark) * f->nt); f->tempo[0] = (Mark){0, f->nt ? f->tempo[1].v : 500000, 0}; f->nt++; }
	seg = malloc(sizeof(Seg) * (f->nt + 1)); Clock ck = {seg, 0, 0, f->ppq};
	for (int i = 0; i < f->nt; i++) { double t = f->tempo[i].t, us = f->tempo[i].v; double at_s = ck.n ? secs(&ck, t) : 0; if (ck.n && seg[ck.n - 1].t == t) ck.n--; seg[ck.n] = (Seg){t, at_s, us}; ck.n++; ck.at = ck.n - 1; }
	ck.at = 0;
	double t0 = f->n[0].on; double s0 = secs(&ck, t0);
	int nn = 0; for (int i = 0; i < f->nn; i++) if (secs(&ck, f->n[i].on) - s0 < MAX_SECS) f->n[nn++] = f->n[i];
	f->nn = nn; Raw *n = f->n;
	at = malloc(sizeof(double) * nn); for (int i = 0; i < nn; i++) at[i] = secs(&ck, n[i].on) - s0;
	// -- does it keep to its own beat?
	double q = f->ppq, on = 0, all = 0; for (int i = 0; i < nn; i++) { double x = n[i].on / q * 4, dv; snap(x, &dv); double g = fabs(x - floor(x + 0.5)), g3 = fabs(x * 0.75 - floor(x * 0.75 + 0.5)) / 0.75; on += g < 0.13 || g3 < 0.1; all++; }
	int freely = on / all < 0.62 && nn > 24 && at[nn - 1] > 4; double *beats = 0; int nbeats = 0; double per = 0.5;
	double qs = secs(&ck, n[nn - 1].on + 1.0) - s0; qs = qs / ((n[nn - 1].on + 1.0 - t0) / q);           // seconds a quarter, overall
	if (nn < 2 || qs < 0.02 || !(qs < 20)) qs = 0.5;
	double sq = 4;                                                                                  // steps a quarter
	if (freely) {
		beats = track_beats(n, nn, at, &nbeats, &per); if (nbeats < 4) { free(beats); beats = 0; freely = 0; } else { qs = per; if (per > 0.8) sq = 8; }
	}
	if (!freely) {
		int m0 = f->nm ? f->metre[0].v : 4, dn = f->nm ? f->metre[0].w : 4; double b = m0 % 3 == 0 && m0 > 3 && dn >= 8 ? qs * 12 / dn : qs * 4 / (dn == 2 ? 2 : 4);      // seconds a beat
		if (dn >= 16 && m0 % 3 == 0) sq = 8;
		(void)b; if (60 / qs > 215) sq = 2;
		if (60 / qs < 46) sq = 8;
	}
	int bi = 0;
	for (int i = 0; i < nn; i++) {
		if (freely) for (int e = 0; e < 2; e++) {
			double x = e ? secs(&ck, n[i].off) - s0 : at[i]; while (bi > 0 && beats[bi] > x) bi--; while (bi + 2 < nbeats && beats[bi + 1] <= x) bi++;
			double y = (bi + (x - beats[bi]) / (beats[bi + 1] - beats[bi])) * sq; if (e) n[i].b = y; else n[i].a = snap(y, 0);
		} else { n[i].a = n[i].on / q * sq; double dv, z = snap(n[i].a, &dv); if (dv < 0.3) n[i].a = z; n[i].b = n[i].off / q * sq; }
		if (n[i].b < n[i].a + 0.25) n[i].b = n[i].a + 0.25;
	}
	double lo = 1e18, hi = 0; for (int i = 0; i < nn; i++) { if (n[i].a < lo) lo = n[i].a; if (n[i].b > hi) hi = n[i].b; }
	if (hi - lo > 40000) hi = lo + 40000;
	// -- bars: from the metres, or found
	rb = malloc(sizeof(RawBar) * (MAX_BARS * 2 + 8)); int nb = 0; double acc[2][64] = {{0}};
	int num = 4, den = 4, known = f->nm > 0 && !freely; if (known) { num = f->metre[0].v; den = f->metre[0].w; }
	double *w = calloc((size_t)(hi - lo) + 80, sizeof(double)); int W = (int)(hi - lo) + 8; double base = freely ? floor(lo) : lo - fmod(lo, 1);        // accents, step by step
	for (int i = 0; i < nn; i++) { int k = (int)(n[i].a - base + 0.5); if (k < 0 || k >= W) continue; double l = n[i].b - n[i].a; w[k] += f->lane[n[i].lane].ch == 9 ? (n[i].key == 35 || n[i].key == 36 ? 1.0 : 0) : (0.5 + fmin(l, 8) * 0.25) * (n[i].key < 50 ? 2.0 : 1) * (0.5 + n[i].vel / 127.0); }
	{ double m = 0; int c = 0; for (int i = 0; i < W; i++) if (w[i] > 0) { m += w[i]; c++; } m = c ? m / c : 1; for (int i = 0; i < W; i++) w[i] = sqrt(w[i] / m); }
	if (!known && W > 100) {                                 // three or four to the bar?
		double a3 = 0, a4 = 0; int c3 = 0, c4 = 0; for (int i = 0; i + 16 < W; i++) { a3 += w[i] * w[i + 12]; c3++; a4 += w[i] * w[i + 16]; c4++; }
		if (a3 / c3 > a4 / c4 * 1.12) num = 3;
	}
	int comp = num % 3 == 0 && num > 3 && den >= 8; if (num == 3 && den == 8) comp = 1;
	double bs = num * sq * 4 / den, unit = comp ? sq * 4 / den : sq * 4 / (den < 4 ? 4 : den > 4 ? den : 4); double shift = 0;
	if (bs >= 2 && bs <= 63 && W > bs * 3) {                  // where the bar lines fall: files that begin with an upbeat often do not say so
		double top = -1, zero = 0, off0 = fmod(base, bs); int U = (int)(bs / unit + 0.5);
		for (int u = 0; u < U; u++) {
			double v = 0; int c = 0; for (double x = u * unit; x < W; x += bs) { v += w[(int)(x + 0.5) < W ? (int)(x + 0.5) : W - 1]; c++; }
			v /= c ? c : 1; acc[0][u & 63] = v; double pos = fmod(off0 + u * unit, bs); int is0 = pos < 0.01 || pos > bs - 0.01; if (is0) zero = v;
			if (v > top) { top = v; shift = u * unit; }
		}
		if (known && f->nm > 0 && top < zero * 1.22) shift = -1;       // the file's own bars, unless it is plain they are wrong
	} else shift = -1;
	double start = shift < 0 ? floor(lo / bs + 1e-6) * bs : base + shift; while (start > lo + 1e-6) start -= bs;
	double x = start; int mi = 0; if (f->nm && !freely) while (mi + 1 < f->nm && f->metre[mi + 1].t / q * sq <= start + 1e-6) mi++;
	if (known) { num = f->metre[mi].v; den = f->metre[mi].w; }
	while (x < hi - 0.3 && nb < MAX_BARS * 2) {
		double L = num * sq * 4 / den, nx = known && mi + 1 < f->nm ? f->metre[mi + 1].t / q * sq + (shift > 0 && mi == 0 ? fmod(start, bs) : 0) : 1e18; if (L < 1 || L > 128 || L != floor(L)) L = 16;
		if (nx <= x + L - 0.5) { L = floor(nx - x + 0.5); if (L < 1) L = 0; mi++; if (L > 0) rb[nb++] = (RawBar){x, L, num, den}; x += L; num = f->metre[mi].v; den = f->metre[mi].w; continue; }
		rb[nb++] = (RawBar){x, L, num, den}; x += L;
	}
	free(w);
	// -- the song's bars: short ones joined, long ones split
	s = calloc(1, sizeof *s); s->bar = calloc(MAX_BARS * 2 + 2, sizeof(Bar)); int total = 0;
	for (int i = 0; i < nb && s->nbars < MAX_BARS;) {
		int L = (int)rb[i].steps, c = rb[i].num % 3 == 0 && rb[i].den >= 8 && L % 6 == 0, want = c ? 12 : 16, j = i + 1;
		while (L < want && j < nb && rb[j].num == rb[i].num && rb[j].den == rb[i].den && L + (int)rb[j].steps <= want && (want % (int)rb[i].steps) == 0) L += (int)rb[j++].steps;
		int first = 1; while (L > 0 && s->nbars < MAX_BARS) { int l = L > (c ? 18 : 24) ? want : L; s->bar[s->nbars++] = (Bar){.at = total, .steps = l, .kind = c && l % 6 == 0 ? M_COMPOUND : M_SIMPLE, .dyn = 1, .quiet = (uint8_t)!first}; total += l; L -= l; first = 0; }
		i = j;
	}
	for (int i = 0; i < s->nbars; i++) s->bar[i].quiet = 0;
	for (int i = 0; i < nn; i++) { n[i].a -= start; n[i].b -= start; }
	// an upbeat goes to the end of the last bar, where that leaves it room
	double first = lo - start, end = 0; for (int i = 0; i < nn; i++) if (f->lane[n[i].lane].ch != 9 && n[i].a < total) end = fmax(end, fmin(n[i].b, n[i].a + 16));
	Bar *B = s->bar; int cut = 0;
	if (s->nbars > 4 && first >= B[0].steps * 0.5 - 0.01 && end <= total - B[0].steps + first + 0.6) cut = B[0].steps;
	if (cut) { for (int i = 0; i < nn; i++) { n[i].a -= cut; n[i].b -= cut; if (n[i].a < -0.01) { n[i].a += total; n[i].b += total; } } for (int i = 1; i < s->nbars; i++) { B[i - 1] = B[i]; B[i - 1].at -= cut; } s->nbars--; total -= cut; for (int i = 0; i < nn; i++) if (n[i].a >= total) { n[i].a -= cut; n[i].b -= cut; } }
	org = malloc(sizeof(double) * (s->nbars + 1)); for (int i = 0; i < s->nbars; i++) org[i] = B[i].at + start + cut;       // where each bar is in the file
	{   // silence: no more than a bar of it
		int N = s->nbars, o = 0, at2 = 0, quiet = 0; uint8_t *full = calloc(N + 1, 1); int *old = malloc(sizeof(int) * (N + 1)), *mv = malloc(sizeof(int) * (N + 1)); s->nsteps = total;
		for (int i = 0; i < nn; i++) if (n[i].a >= 0 && n[i].a < total) { int a = song_bar_at(s, n[i].a), b = song_bar_at(s, fmin(n[i].b - 0.5, total - 1)); for (int k = a; k <= b && k <= a + 3; k++) full[k] = 1; }
		int lastfull = N - 1; while (lastfull > 0 && !full[lastfull]) lastfull--;
		for (int i = 0; i < N; i++) {
			quiet = full[i] ? 0 : quiet + 1; old[i] = B[i].at; int keep = !quiet || (quiet < 2 && o > 0 && i < lastfull); mv[i] = keep ? at2 - old[i] : 1 << 30;
			if (keep) { Bar b = B[i]; b.at = at2; at2 += b.steps; org[o] = org[i]; B[o++] = b; }
		}
		for (int i = 0; i < nn; i++) { int a = 0, b = N; while (b - a > 1) { int m = (a + b) / 2; if (old[m] <= n[i].a + 1e-4) a = m; else b = m; } if (n[i].a < -0.01 || mv[a] == 1 << 30) n[i].a = -1; else { n[i].a += mv[a]; n[i].b += mv[a]; } }
		s->nbars = o; total = at2; free(full); free(old); free(mv);
	}
	if (s->nbars < 1) { snprintf(err, 160, "There is no music in that file."); song_free(s); s = 0; goto out; }
	s->nsteps = total; { int k = 0; for (int i = 0; i < nn; i++) if (n[i].a >= 0 && n[i].a < total - 0.01) n[k++] = n[i]; nn = f->nn = k; } B = s->bar; qsort(n, nn, sizeof(Raw), by_place);
	if (nn < 1) { snprintf(err, 160, "There is no music in that file."); song_free(s); s = 0; goto out; }
	// -- lanes: what each is like
	int NL = f->nlanes; ix = malloc(sizeof(int) * nn); sky = calloc(NL + 1, sizeof(SV)); float score[MAX_LANES + 1], mean[MAX_LANES + 1], mono[MAX_LANES + 1], rate[MAX_LANES + 1]; int isbass[MAX_LANES + 1] = {0}, cnt[MAX_LANES + 1]; double allkey = 0; int nk = 0, pitched = 0;
	for (int i = 0; i < nn; i++) if (f->lane[n[i].lane].ch != 9) { allkey += n[i].key; nk++; }
	allkey = nk ? allkey / nk : 60; float vtop = 0.2f;
	for (int l = 0; l < NL; l++) {
		Lane *L = &f->lane[l]; int c = 0; double k = 0, lap = 0, tot = 0, v = 0, e = -1; float per_[13] = {0}; score[l] = -99; mean[l] = mono[l] = rate[l] = 0; cnt[l] = 0;
		if (L->ch == 9) continue;
		for (int i = 0; i < nn; i++) if (n[i].lane == l) { ix[c++] = i; k += n[i].key; v += n[i].vel; double b = fmin(n[i].b, n[i].a + 16); if (n[i].a < e - 0.6) lap += fmin(e, b) - n[i].a; tot += b - n[i].a; if (b > e) e = b; }
		cnt[l] = c; if (!c) continue;
		pitched++; skyline(n, ix, c, &sky[l]); mean[l] = (float)(k / c); mono[l] = 1 - clampf((float)(lap / (tot + 1e-9)) * 1.4f, 0, 1); v = v / c / 127 * (0.4 + 0.6 * L->vol); if (v > vtop) vtop = (float)v;
		uint32_t seen = 0; int kinds = 0; for (int i = 0; i < sky[l].c; i++) { int m = sky[l].n[i].m & 31; if (!(seen >> m & 1)) { seen |= 1u << m; kinds++; } if (i) { int g = (int)(sky[l].n[i].pos - sky[l].n[i - 1].pos + 0.5); per_[g > 12 ? 12 : g < 0 ? 0 : g]++; } }
		double same = 0; for (int i = 0; i < 13; i++) if (per_[i] > same) same = per_[i];
		same /= sky[l].c; double busy = 0; { int pb = -1; for (int i = 0; i < sky[l].c; i++) { int b = song_bar_at(s, sky[l].n[i].pos); if (b != pb) { busy += B[b].steps; pb = b; } } } rate[l] = (float)(sky[l].c / (busy / 4 + 1e-9));
		int g = L->prog / 8; float z = 0; const char *nm = L->name;
		if (has(nm, "melod") || has(nm, "lead") || has(nm, "vocal") || has(nm, "tune") || has(nm, "sopran") || has(nm, "solo") || has(nm, "voice 1") || has(nm, "sing")) z += 2.5f;
		if (has(nm, "right") || has(nm, "upper") || has(nm, "treble") || has(nm, "violin i") || has(nm, "violin 1") || !strcmp(nm, "up") || !strcmp(nm, "RH") || !strcmp(nm, "rh")) z += 1.2f;
		if (has(nm, "left") || has(nm, "lower") || has(nm, "accomp") || has(nm, "chord") || has(nm, "harmon") || has(nm, "rhythm") || has(nm, "pad") || has(nm, "bass") || !strcmp(nm, "LH") || !strcmp(nm, "down")) z -= 1.5f;
		isbass[l] = (g == 4 || (has(nm, "bass") && !has(nm, "basso") && !has(nm, "clef"))) && mean[l] < 53 && mono[l] > 0.6f; if (g == 4) z -= 3;
		if (g == 10) z += 0.8f;
		if (g == 9 || g == 8 || g == 7 || L->prog == 40 || (L->prog >= 52 && L->prog <= 54)) z += 0.4f;
		if (g == 11 || g == 15 || g == 14 || L->prog == 47 || L->prog == 48) z -= 0.6f;
		z += mono[l] * 1.0f + clampf((mean[l] - (float)allkey) / 10, -1.6f, 1.3f) - (mean[l] < 52 ? 1.5f : 0) - (mean[l] > 92 ? 0.8f : 0) + (float)v * 0.8f + (kinds < 5 ? -0.8f : 0) - (same > 0.85 && rate[l] > 1.8f && c > 40 ? 0.7f : 0);
		score[l] = z;
	}
	if (!pitched) { snprintf(err, 160, "That file has only drums: there is no tune to play."); song_free(s); s = 0; goto out; }
	// -- the tune: bar by bar the lane that has it, without jumping about
	{
		int NB = s->nbars; float *val = calloc((size_t)NB * NL, 4); int8_t *back = calloc((size_t)NB * NL, 1); int *pick = malloc(sizeof(int) * NB); float *cur = calloc(NL, 4), *nxt = calloc(NL, 4);
		for (int l = 0; l < NL; l++) for (int i = 0; i < sky[l].c; i++) { SNote *a = &sky[l].n[i]; int b = song_bar_at(s, a->pos); double e = a->pos + a->len; for (int k = b; k < NB && B[k].at < e && k < b + 3; k++) { double o = fmin(e, B[k].at + B[k].steps) - fmax(a->pos, B[k].at); if (o > 0) val[k * NL + l] += (float)(fmax(o, k == b ? 1.5 : 0) / B[k].steps); } }
		for (int l = 0; l < NL; l++) cur[l] = 0;
		for (int b = 0; b < NB; b++) {
			int bl = 0; for (int l = 1; l < NL; l++) if (cur[l] > cur[bl]) bl = l;
			for (int l = 0; l < NL; l++) { float v = val[b * NL + l], sc = score[l] <= -90 ? -50 : v <= 0 ? -1.5f : score[l] + clampf(v, 0, 1) * 1.5f; float stay = cur[l], go = cur[bl] - 3.5f; if (go > stay) { nxt[l] = go + sc; back[b * NL + l] = (int8_t)bl; } else { nxt[l] = stay + sc; back[b * NL + l] = (int8_t)l; } }
			memcpy(cur, nxt, sizeof(float) * NL);
		}
		int l = 0; for (int k = 1; k < NL; k++) if (cur[k] > cur[l]) l = k;
		for (int b = NB - 1; b >= 0; b--) { pick[b] = l; l = back[b * NL + l]; }
		SV mel = {0}; int use[MAX_LANES] = {0};
		int *cur_i = calloc(NL, sizeof(int));
		for (int b = 0; b < NB; b++) { int k = pick[b]; SV *v = &sky[k]; int *i = &cur_i[k]; while (*i < v->c && v->n[*i].pos < B[b].at) (*i)++; use[k]++; for (; *i < v->c && v->n[*i].pos < B[b].at + B[b].steps; (*i)++) { SNote a = v->n[*i]; if (mel.c) { SNote *p = &mel.n[mel.c - 1]; if (p->pos + p->len > a.pos) p->len = a.pos - p->pos; } sv(&mel, a); } }
		free(cur_i); free(val); free(back); free(cur); free(nxt);
		int big = 0; for (int k = 1; k < NL; k++) if (use[k] > use[big]) big = k;
		// the notes that make the tune are marked, so that the rest can be told from them
		for (int i = 0, k = 0; i < nn; i++) { while (k < mel.c && mel.n[k].pos < n[i].a - 0.3) k++; for (int j = k; j < mel.c && mel.n[j].pos < n[i].a + 0.3; j++) if (mel.n[j].m == n[i].key && pick[song_bar_at(s, n[i].a)] == n[i].lane) n[i].used = 1; }
		// a file's own drums, bass and figure
		int nh = 0, hb = 0, pb = -1; for (int i = 0; i < nn; i++) if (f->lane[n[i].lane].ch == 9 && n[i].key >= 35 && n[i].key <= 40) { nh++; int b = song_bar_at(s, n[i].a); if (b != pb) hb++, pb = b; }
		if (nh && hb >= NB / 3) { SV h = {0}; for (int i = 0; i < nn; i++) if (f->lane[n[i].lane].ch == 9 && n[i].key >= 35 && n[i].key <= 40) { SNote a = {(float)n[i].a, 0, clampf(0.35f + 0.65f * n[i].vel / 110.0f, 0.4f, 1), (int8_t)(n[i].key > 36)}; if (h.c && h.n[h.c - 1].pos == a.pos && h.n[h.c - 1].m == a.m) continue; sv(&h, a); } s->hits = h.n; s->nhits = h.c; s->own_drums = 1; }
		int bl = -1; for (int k = 0; k < NL; k++) if (isbass[k] && use[k] == 0 && (bl < 0 || cnt[k] > cnt[bl])) bl = k;
		if (bl >= 0 && sky[bl].c >= NB) { s->bass = sky[bl].n; s->nbass = sky[bl].c; sky[bl].n = 0; sky[bl].c = 0; for (int i = 0; i < s->nbass; i++) if (s->bass[i].len < 0.5f) s->bass[i].len = 0.5f; }
		// the figure: a lane beside the tune (or what is left of the tune's own) that moves evenly
		float fb = 0; int fl = -1; SV rest = {0}, best = {0};
		for (int k = 0; k < NL; k++) {
			if (f->lane[k].ch == 9 || k == bl || cnt[k] < NB) continue;
			int c = 0; for (int i = 0; i < nn; i++) if (n[i].lane == k && !n[i].used) ix[c++] = i;
			if (c < NB * 2) continue;
			rest.c = 0; for (int i = 0; i < c;) { int j = i, pk = i; while (j < c && n[ix[j]].a < n[ix[i]].a + 0.26) j++; pk = i + (rest.c % 2 && j - i > 1 ? 1 : 0); const Raw *r = &n[ix[pk]]; if (rest.c) { SNote *p = &rest.n[rest.c - 1]; if (p->pos + p->len > r->a) p->len = (float)(r->a - p->pos); } sv(&rest, (SNote){(float)r->a, (float)fmin(r->b - r->a, 8), 0.7f, (int8_t)r->key}); i = j; }
			int bars = 0, pb2 = -1; double same = 0; float iv[9] = {0}; for (int i = 0; i < rest.c; i++) { int b = song_bar_at(s, rest.n[i].pos); if (b != pb2) bars++, pb2 = b; if (i) { double g = rest.n[i].pos - rest.n[i - 1].pos; iv[g > 8 ? 8 : (int)(g + 0.4)]++; } }
			for (int i = 0; i < 9; i++) if (iv[i] > same) same = iv[i];
			float r = rest.c / (s->nsteps / 4.0f), v = (float)(same / rest.c) * bars / NB; if (r < 0.9f || r > 4.6f || bars < NB / 2 || v < 0.35f) continue;
			v *= r < 1.5f ? 0.8f : 1; if (v > fb) { fb = v; fl = k; SV t = best; best = rest; rest = t; }
		}
		if (fl >= 0) { s->fig = best.n; s->nfig = best.c; } else free(best.n);
		free(rest.n);
		// the tune's register, its velocities, its small gaps
		if (mel.c) {
			int hist[128] = {0}, tot = 0, c = 0, med = 72; for (int i = 0; i < mel.c; i++) { int v = (int)(mel.n[i].len * 4) + 1; hist[mel.n[i].m] += v; tot += v; }
			for (int m = 0; m < 128; m++) { c += hist[m]; if (c * 2 >= tot) { med = m; break; } }
			int up = 0; while (med + up < 66) up += 12; while (med + up > 80) up -= 12;
			for (int i = 0; i < mel.c; i++) { int m = mel.n[i].m + up; while (m > 90) m -= 12; while (m < 55) m += 12; mel.n[i].m = (int8_t)m; double nx = i + 1 < mel.c ? mel.n[i + 1].pos : s->nsteps; double gap = nx - mel.n[i].pos - mel.n[i].len; if (gap < 0) mel.n[i].len = (float)(nx - mel.n[i].pos); else if (gap < 0.8 && gap > 0) mel.n[i].len += (float)gap; if (mel.n[i].len < 0.25f) mel.n[i].len = 0.25f; }
		}
		s->mel = mel.n; s->nmel = mel.c;
		snprintf(s->info, sizeof s->info, "%d lanes, tune: %s (%d, %.0f%%), bass: %s, figure: %s, drums: %s, %s", pitched, f->lane[big].name[0] ? f->lane[big].name : "-", big, 100.0 * use[big] / NB, bl >= 0 && s->nbass ? "its own" : "-", fl >= 0 ? "its own" : "-", s->own_drums ? "its own" : "-", freely ? "played freely" : "on the beat");
		// how strongly each bar is played
		float *dy = calloc(NB, 4), *c2 = calloc(NB, 4); for (int i = 0; i < mel.c; i++) { int b = song_bar_at(s, mel.n[i].pos); dy[b] += mel.n[i].v; c2[b]++; }
		float pv = 0.8f, top = 0; for (int b = 0; b < NB; b++) { if (c2[b]) pv = dy[b] / c2[b]; dy[b] = pv; c2[b] = pv; } qsort(c2, NB, 4, by_f); top = c2[NB > 20 ? NB * 19 / 20 : NB - 1]; if (top < 0.05f) top = 0.05f;
		for (int b = 0; b < NB; b++) B[b].dyn = clampf(dy[b] / top, 0.65f, 1);
		free(dy); free(c2); free(pick);
	}
	// -- sections, where the file marks them
	if (f->ns && !freely) { int v0 = 0, v1 = 0; for (int b = 0; b < s->nbars; b++) { int v = f->sec[0].v; for (int i = 0; i < f->ns; i++) if (f->sec[i].t / q * sq <= org[b] + 0.5) v = f->sec[i].v; B[b].sec = (uint8_t)v; if (v) v1 = 1; else v0 = 1; } s->sections = v0 && v1; if (!s->sections) for (int b = 0; b < s->nbars; b++) B[b].sec = 0; }
	// -- the key, and every beat's chord
	{
		int NB = s->nbars, S = 0, *sb = malloc(sizeof(int) * NB * 8); double *sa = malloc(sizeof(double) * (NB * 8 + 1));
		for (int b = 0; b < NB; b++) { int k = B[b].kind == M_COMPOUND ? B[b].steps / 6 : B[b].steps / 4; if (k < 1) k = 1; if (k > 8) k = 8; B[b].nh = (uint8_t)k; for (int j = 0; j < k; j++) { sb[S] = b; sa[S++] = B[b].at + (double)j * B[b].steps / k; } }
		sa[S] = s->nsteps; float (*c)[12] = calloc(S, sizeof *c), *sum = calloc(S, 4); int *low = malloc(sizeof(int) * S); for (int i = 0; i < S; i++) low[i] = 999; int others = 0; for (int i = 0; i < nn; i++) others += !n[i].used && f->lane[n[i].lane].ch != 9;
		int alone = others < nn / 8;                              // a tune by itself: its chords are ours to find
		for (int i = 0, k = 0; i < nn; i++) {
			if (f->lane[n[i].lane].ch == 9) continue;
			while (k > 0 && sa[k] > n[i].a) k--; while (k + 1 < S && sa[k + 1] <= n[i].a + 0.01) k++;
			double e = fmin(n[i].b, n[i].a + 24); for (int j = k; j < S && sa[j] < e - 0.2; j++) { double o = fmin(e, sa[j + 1]) - fmax(n[i].a, sa[j]); if (o <= 0) continue; float v = (float)o * (n[i].used && !alone ? 0.45f : 1) * (0.6f + 0.4f * n[i].vel / 127) * (n[i].a <= sa[j] + 0.1 ? 1.25f : 1); c[j][n[i].key % 12] += v; sum[j] += v; if (n[i].key < low[j] && o > 0.7) low[j] = n[i].key; }
		}
		// key: Krumhansl's profiles over eight bars around, the file's word for it, and slow to change
		static const float KP[2][12] = {{6.35f, 2.23f, 3.48f, 2.33f, 4.38f, 4.09f, 2.52f, 5.19f, 2.39f, 3.66f, 2.29f, 2.88f}, {6.33f, 2.68f, 3.52f, 5.38f, 2.6f, 3.53f, 2.54f, 4.75f, 3.98f, 2.69f, 3.34f, 3.17f}};
		float (*bc)[12] = calloc(NB, sizeof *bc), (*ks)[24] = calloc(NB, sizeof *ks); int8_t (*kb)[24] = calloc(NB, sizeof *kb); int *key = calloc(NB, sizeof(int));
		for (int i = 0; i < S; i++) for (int p = 0; p < 12; p++) bc[sb[i]][p] += c[i][p];
		float run[24] = {0}; int KI = 0;
		for (int b = 0; b < NB; b++) {
			float h[12] = {0}, m = 0, v = 0; for (int j = b - 4; j <= b + 4; j++) if (j >= 0 && j < NB) for (int p = 0; p < 12; p++) h[p] += sqrtf(bc[j][p]);
			for (int p = 0; p < 12; p++) m += h[p] / 12;
			for (int p = 0; p < 12; p++) v += (h[p] - m) * (h[p] - m);
			while (f->nk && !freely && KI + 1 < f->nk && f->key[KI + 1].t / q * sq <= org[b] + 0.5) KI++;
			int bl = 0; for (int k = 1; k < 24; k++) if (run[k] > run[bl]) bl = k;
			float nw[24];
			for (int k = 0; k < 24; k++) {
				float d = 0, e = 0, km = k < 12 ? 3.483f : 3.709f; for (int p = 0; p < 12; p++) { float z = KP[k / 12][(p - k % 12 + 12) % 12] - km; d += (h[p] - m) * z; e += z * z; }
				float r = v > 1e-6f ? d / sqrtf(v * e) : 0;
				if (f->nk && !freely) { int sf = f->key[KI].v, mi2 = f->key[KI].w, tonic = ((sf * 7) % 12 + 12) % 12, same = k < 12 ? k == tonic : (k - 12 + 3) % 12 == tonic, plain = f->nk == 1 && !sf && !mi2; if (same) r += plain ? 0.05f : mi2 == (k >= 12) ? 0.35f : 0.18f; }
				float stay = run[k], go = run[bl] - 2.2f; kb[b][k] = (int8_t)(go > stay ? bl : k); nw[k] = (go > stay ? go : stay) + r;
			}
			memcpy(run, nw, sizeof run);
		}
		{ int k = 0; for (int j = 1; j < 24; j++) if (run[j] > run[k]) k = j; for (int b = NB - 1; b >= 0; b--) { key[b] = k; k = kb[b][k]; } }
		// chords: major, minor and diminished on every root, the likeliest way through
		float cur[36] = {0}; int8_t (*cb)[36] = calloc(S, sizeof *cb); int *ch = malloc(sizeof(int) * S);
		for (int i = 0; i < S; i++) {
			int b = sb[i], pcs = key_pcs(key[b]), ton = key[b] % 12, minor = key[b] >= 12, first_ = sa[i] == B[b].at, mid = fabs(sa[i] - B[b].at - B[b].steps / 2.0) < 0.1; float cost = first_ ? 0.16f : mid ? 0.3f : 0.42f; if (alone) cost = first_ ? 0.1f : mid ? 0.55f : 3;
			int bl = 0; for (int k = 1; k < 36; k++) if (cur[k] > cur[bl]) bl = k;
			float nw[36];
			for (int k = 0; k < 36; k++) {
				int r = k % 12, t = k / 12, th = (r + (t ? 3 : 4)) % 12, fi = (r + (t == 2 ? 6 : 7)) % 12, deg = (r - ton + 12) % 12, dia = (pcs >> r & 1) && (pcs >> th & 1) && (pcs >> fi & 1); float v = 0;
				if (sum[i] > 0.05f) { for (int p = 0; p < 12; p++) { float z = c[i][p] / sum[i]; v += p == r ? z * 1.05f : p == th ? z : p == fi ? z * 0.92f : z * (p == (r + 10) % 12 && t < 2 ? -0.25f : pcs >> p & 1 ? -0.55f : -0.8f); } if (low[i] < 60 && !alone) v += low[i] % 12 == r ? 0.22f : low[i] % 12 == th ? 0.06f : low[i] % 12 == fi ? 0.04f : -0.1f; v *= clampf(sum[i] / 3, 0.4f, 1); }
				if (dia) v += t == 2 ? 0 : 0.1f; else if (minor && t == 0 && deg == 7) v += 0.09f; if (t == 2) v -= 0.08f;
				if (alone) { if (t == 2 || (!dia && !(minor && t == 0 && deg == 7))) v -= 0.6f; if (deg == 0) v += 0.12f; else if (deg == 7 || deg == 5) v += 0.06f; else if (deg == 4 || deg == 3) v -= 0.05f; if ((b == NB - 1 || (b == 0 && first_)) && deg == 0) v += 0.4f; if (b % 8 == 7 && (deg == 0 || deg == 7)) v += 0.1f; }
				float stay = cur[k], go = cur[bl] - cost; cb[i][k] = (int8_t)(go > stay ? bl : k); nw[k] = (go > stay ? go : stay) + v;
			}
			memcpy(cur, nw, sizeof cur);
		}
		{ int k = 0; for (int j = 1; j < 36; j++) if (cur[j] > cur[k]) k = j; for (int i = S - 1; i >= 0; i--) { ch[i] = k; k = cb[i][k]; } }
		for (int i = 0; i < S;) {
			int b = sb[i], k = B[b].nh, one = 1; for (int j = 1; j < k; j++) one &= ch[i + j] == ch[i];
			for (int j = 0; j < k; j++) {
				int r = ch[i + j] % 12, t = ch[i + j] / 12, th = (r + (t ? 3 : 4)) % 12, fi = (r + (t == 2 ? 6 : 7)) % 12, sc = key_pcs(key[b]); int pc[3] = {r, th, fi};
				for (int z = 0; z < 3; z++) if (!(sc >> pc[z] & 1)) {        // a tone outside the key takes its neighbour's place
					int dn = (pc[z] + 11) % 12, up = (pc[z] + 1) % 12, own = 1 << r | 1 << th | 1 << fi, drop = (sc >> dn & 1) && !(own >> dn & 1) ? dn : up;
					if (!(own >> drop & 1)) sc &= ~(1 << drop);
					sc |= 1 << pc[z];
				}
				B[b].h[j] = (Harm){.chord = (uint16_t)(1 << r | 1 << th | 1 << fi), .scale = (uint16_t)sc, .root = (int8_t)r, .third = (int8_t)th, .fifth = (int8_t)fi};
			}
			i += k; if (one) B[b].nh = 1; else if (k == 4 && !memcmp(&B[b].h[0], &B[b].h[1], sizeof(Harm)) && !memcmp(&B[b].h[2], &B[b].h[3], sizeof(Harm))) { B[b].nh = 2; B[b].h[1] = B[b].h[2]; }
		}
		static const char *PC[] = {"C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"}; int l = (int)strlen(s->info); snprintf(s->info + l, sizeof s->info - l, ", %s %s%s", PC[key[0] % 12], key[0] < 12 ? "major" : "minor", alone ? ", a tune alone" : "");
		free(sb); free(sa); free(c); free(sum); free(low); free(bc); free(ks); free(kb); free(key); free(cb); free(ch);
	}
	// -- time: every bar at its own even tempo, within reason
	{
		int NB = s->nbars; double *bt = malloc(sizeof(double) * NB), *so = malloc(sizeof(double) * NB); s->time = malloc(sizeof(double) * (s->nsteps + 1)); int bk = 0;
		for (int b = 0; b < NB; b++) {
			double a = org[b], e = a + B[b].steps, z;
			if (freely) { double y[2]; for (int k = 0; k < 2; k++) { double p = (k ? e : a) / sq; bk = (int)p; if (bk > nbeats - 2) bk = nbeats - 2; if (bk < 0) bk = 0; y[k] = beats[bk] + (p - bk) * (beats[bk + 1] - beats[bk]); } z = y[1] - y[0]; }
			else { double p = a / sq * q, r = e / sq * q; z = secs(&ck, r) - secs(&ck, p < 0 ? 0 : p); if (p < 0) z = (r - 0) > 0 ? z * (r - p) / r : 0; }
			bt[b] = so[b] = z / B[b].steps;
		}
		qsort(so, NB, sizeof(double), by_d); double md = so[NB / 2]; if (!(md > 0.02)) md = 0.02; if (md > 0.42) md = 0.42;
		double t = 0; int st = 0; for (int b = 0; b < NB; b++) { double z = bt[b]; if (!(z > md * 0.62)) z = md * 0.62; if (z > md * 1.5) z = md * 1.5; for (int j = 0; j < B[b].steps; j++) { s->time[st++] = t * SR; t += z; } }
		s->time[st] = t * SR; free(bt); free(so);
		s->bpm = 60.0 * s->nsteps / 4 / t; if (B[0].kind == M_COMPOUND) s->bpm *= 1.0;
	}
	// -- a short one goes round twice before the loop
	if (s->nbars <= 10) {
		int N = s->nbars, T = s->nsteps; s->bar = realloc(s->bar, sizeof(Bar) * (N * 2)); s->time = realloc(s->time, sizeof(double) * (T * 2 + 1)); double end_ = s->time[T];
		for (int b = 0; b < N; b++) { s->bar[N + b] = s->bar[b]; s->bar[N + b].at += T; }
		for (int i = 0; i <= T; i++) s->time[T + i] = end_ + s->time[i];
#define TWICE(p, c) if (c) { p = realloc(p, sizeof(SNote) * (size_t)(c) * 2); for (int i = 0; i < c; i++) { p[c + i] = p[i]; p[c + i].pos += T; } c *= 2; }
		TWICE(s->mel, s->nmel) TWICE(s->bass, s->nbass) TWICE(s->fig, s->nfig) TWICE(s->hits, s->nhits)
		s->nbars *= 2; s->nsteps *= 2;
	}
	if (s->nbars <= 20 && !s->sections) for (int b = s->nbars / 2; b < s->nbars; b++) s->bar[b].sec = 1;       // the second time round is the fuller one
	else if (!s->sections) for (int b = 0; b < s->nbars; b++) s->bar[b].sec = (uint8_t)(b >= s->nbars / 4 && b / 8 % 2);
	snprintf(s->title, sizeof s->title, "%s", name && *name ? name : f->title); snprintf(s->maker, sizeof s->maker, "%s", f->maker);
	s->hash = hash_bytes(d, len, 2166136261u);
	free(beats);
out:
	if (sky) for (int i = 0; i <= f->nlanes; i++) free(sky[i].n);
	free(sky); free(org); free(ix); free(rb); free(seg); free(at); free(f->n); free(f); return s;
}

void song_free(Song *s) { if (!s) return; free(s->bar); free(s->time); free(s->mel); free(s->bass); free(s->fig); free(s->hits); free(s); }
int song_bar_at(const Song *s, double step) { int a = 0, b = s->nbars; while (b - a > 1) { int m = (a + b) / 2; if (s->bar[m].at <= step + 1e-4) a = m; else b = m; } return a; }
double song_frame(const Song *s, double p) { if (p <= 0) return 0; if (p >= s->nsteps) return s->time[s->nsteps] + (p - s->nsteps) * (s->time[s->nsteps] - s->time[s->nsteps - 1]); int i = (int)p; return s->time[i] + (p - i) * (s->time[i + 1] - s->time[i]); }
const Harm *song_harm(const Song *s, int bar, double frac) { const Bar *b = &s->bar[bar % s->nbars]; int i = (int)(frac * b->nh + 1e-6); return &b->h[i < b->nh ? (i < 0 ? 0 : i) : b->nh - 1]; }
