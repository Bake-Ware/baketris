#include "engine.h"
#include <stdio.h>

int engine_solo;
static const float CEIL[] = {0.50f, 0.20f, 0.27f, 0.22f}, LEVEL[] = {-16, -24, -23.5f, -22};       // each stem: its limiter, its LUFS
static const CurvePt CAB[] = {{20, -60}, {70, -24}, {95, -6}, {130, 2}, {220, 0}, {420, -4}, {900, -1}, {1700, 3}, {2600, 4.5f}, {3800, 1}, {5000, -8}, {7000, -26}, {12000, -60}, {24000, -90}};
static const CurvePt TIGHT[] = {{20, -50}, {80, -16}, {140, -3}, {300, 0}, {800, 4}, {2500, 3}, {6000, -2}, {24000, -20}};
static const CurvePt TWANG[] = {{20, -60}, {90, -20}, {160, -3}, {300, 0}, {700, -2}, {1800, 3}, {3200, 4}, {5200, 0}, {8000, -16}, {24000, -70}};

// -- the bank -------------------------------------------------------------------------------------------------------------------
void bank_init(Bank *b, const Voices *vs, size_t cap) { memset(b, 0, sizeof *b); b->vs = vs; b->cap = cap; b->lru.lru_a = b->lru.lru_b = &b->lru; }
static void unlink_(Note *n) { n->lru_a->lru_b = n->lru_b; n->lru_b->lru_a = n->lru_a; }
static void front(Bank *b, Note *n) { n->lru_a = &b->lru; n->lru_b = b->lru.lru_b; n->lru_b->lru_a = n; b->lru.lru_b = n; }
static uint32_t hash4(const uint32_t *k) { return hash_bytes(k, 16, 2166136261u) & 4095; }
static void evict(Bank *b, size_t want) {
	for (Note *n = b->lru.lru_a; n != &b->lru && b->bytes + want > b->cap;) {
		Note *up = n->lru_a; if (!n->refs) { Note **p = &b->tab[hash4(n->key)]; while (*p != n) p = &(*p)->next; *p = n->next; unlink_(n); b->bytes -= sizeof(Note) + (size_t)n->n * 2; free(n); } n = up;
	}
}
void bank_free(Bank *b) { for (int i = 0; i < 4096; i++) for (Note *n = b->tab[i]; n;) { Note *x = n->next; free(n); n = x; } free(b->ar.mem); free(b->w); memset(b, 0, sizeof *b); }
void bank_drop(Bank *b, Note *n) { (void)b; n->refs--; }

static const float *spec_mag(Spec *s, const Voice *w, int lg) {
	if (s->mag[lg]) return s->mag[lg];
	int big = 1 << lg, h = big / 2 + 1; float *m = malloc(sizeof(float) * h); for (int i = 0; i < h; i++) m[i] = 1;
	if (w->neq) curve_mul(m, h, big, w->eq, w->neq);
	if (s->tight) curve_mul(m, h, big, TIGHT, 8);
	if (s->hp > 0) butter_mul(m, h, big, s->hp, 4, 1);
	if (s->lp > 0) butter_mul(m, h, big, s->lp, 4, 0);
	if (s->neq) curve_mul(m, h, big, s->eq, s->neq);
	return s->mag[lg] = m;
}
#define PRE 1024
Note *bank_note(Bank *b, Spec *s, float m, int len, float v, int variant) {
	const Voice *w = &b->vs->v[s->voice]; int vq = w->hard && !w->drum ? (int)(v * 8 + 0.5f) : 8; if (w->drum) len = 0; else len = (len + 32) / 64 * 64;
	if (w->cut && len > w->cut * SR) len = (int)(w->cut * SR);
	uint32_t k[4] = {s->id, (uint32_t)lroundf(m * 100), (uint32_t)len, (uint32_t)(vq | variant << 8)}, h = hash4(k);
	for (Note *n = b->tab[h]; n; n = n->next) if (!memcmp(n->key, k, 16)) { unlink_(n); front(b, n); n->refs++; b->hits++; return n; }
	float *x; int N = voice_note(b->vs, s->voice, m, len, w->drum ? 1 : vq / 8.0f, variant, &b->ar, &x), pre = 0; if (vq && !w->drum) { float g = 8.0f / vq; for (int i = 0; i < N; i++) x[i] *= g; }
	int curved = w->neq || s->neq || s->tight || s->hp > 0 || s->lp > 0;
	if (curved) {
		int lg = 12; while ((1 << lg) < N + 2 * PRE) lg++; if (lg > 19) lg = 19;
		int big = 1 << lg; if (b->wn < 3 * big + 8) { b->wn = 3 * big + 8; free(b->w); b->w = malloc(sizeof(float) * b->wn); }
		float *t = b->w, *re = t + big, *im = re + big / 2 + 1; if (N > big - 2 * PRE) N = big - 2 * PRE;
		memset(t, 0, sizeof(float) * big); memcpy(t + PRE, x, sizeof(float) * N); Fft *F = fft_get(big); const float *mg = spec_mag(s, w, lg);
		fft_fwd(F, t, re, im); for (int i = 0; i <= big / 2; i++) { re[i] *= mg[i]; im[i] *= mg[i]; } fft_inv(F, re, im, t);
		N += 2 * PRE; pre = PRE; x = t;
		for (int i = 0; i < 96; i++) { float g = i / 96.0f; x[i] *= g; x[N - 1 - i] *= g; }
	}
	float pk = 1e-9f; for (int i = 0; i < N; i++) { float a = fabsf(x[i]); pk = a > pk ? a : pk; }
	int a = 0, z = N; while (a < z - 1 && fabsf(x[a]) < pk * 2e-4f) a++; while (z > a + 1 && fabsf(x[z - 1]) < pk * 2e-4f) z--;
	N = z - a; x += a; pre -= a; evict(b, sizeof(Note) + (size_t)N * 2);
	Note *n = malloc(sizeof(Note) + sizeof(int16_t) * N); memcpy(n->key, k, 16); n->n = N; n->pre = pre; n->refs = 1; n->scale = pk / 32767; float q = 32767 / pk; uint32_t r = 1;
	for (int i = 0; i < N; i++) { r = r * 1664525 + 1013904223; float d = (r >> 16) / 65536.0f; n->d[i] = (int16_t)floorf(x[i] * q * 0.9999f + d); }       // (dithered)
	n->next = b->tab[h]; b->tab[h] = n; front(b, n); b->bytes += sizeof(Note) + (size_t)N * 2; b->made++; return n;
}

// -- a deck -----------------------------------------------------------------------------------------------------------------------
typedef struct { float *b; int n, at; } Line;                    // a delay line
typedef struct {
	const Part *p; int k, on, nl, lat; float gain;               // lat: frames from its notes' sum to the stem's
	Spec spec[4]; int nspec, idle;
	Drive drv[4]; Fir fir; FirSpec fs; int hasfir;
	Line dl; Line tap[5]; Biq lp[2]; int nlp; BiqS ls[5][2]; int echo;
	int at_ev; int64_t loop;                                     // the next note
	Play *pl; int np, cap;
} PartRun;
typedef struct { IR *ir; Conv c; int quiet, tail; } Room;
struct Deck {
	Bank *bank; const Song *s; const Style *st; Levels lv, goal; int glide; Arr *a; int len; int64_t u;
	PartRun part[MAX_PARTS + 1]; int nparts;
	Room room[STEMS], hall; Biq shelf; BiqS shs[8]; int hasshelf;
	Fir bfir[2]; FirSpec bfs; int hasbfir; Drive bdrv[2]; Biq hp1, hp4[2]; BiqS hs[STEMS][2][3]; Lim lim[STEMS]; float drumg; Drive ddrv[2];
	int stemlat[STEMS], measuring;
};
static double mrms_on(const float *x, int n) { double pk = 0, s = 0; int c = 0; for (int i = 0; i < n; i++) if (fabsf(x[i]) > pk) pk = fabsf(x[i]); if (pk < 1e-9) return 1; for (int i = 0; i < n; i++) if (fabsf(x[i]) > pk * 0.03) { s += (double)x[i] * x[i]; c++; } return sqrt(s / c) + 1e-9; }

static void line_new(Line *l, int n) { l->n = n < 1 ? 1 : n; l->b = calloc(l->n, sizeof(float)); l->at = 0; }
static void room_new(Room *r, const float *v, int shape, int seed) { r->ir = ir_make(v[0], v[1], v[2], v[3], seed, (float)shape); conv_init(&r->c, r->ir->parts); r->tail = r->ir->parts + 1; r->quiet = 1000; }

static Spec *spec_for(PartRun *r, int voice) { for (int i = 0; i < r->nspec; i++) if (r->spec[i].voice == voice) return &r->spec[i]; return &r->spec[0]; }
static void spec_id(Spec *s, const Voices *vs) { uint32_t h = vs->v[s->voice].hash; h = hash_bytes(&s->voice, 4, h); h = hash_bytes(s->eq, (int)sizeof(CurvePt) * s->neq, h); h = hash_bytes(&s->hp, 4, h); h = hash_bytes(&s->lp, 4, h); h = hash_bytes(&s->tight, 4, h); s->id = h; }

static Deck *build(Bank *b, const Song *s, const Style *st, const Levels *lv, int measuring) {
	Deck *d = calloc(1, sizeof *d); d->bank = b; d->s = s; d->st = st; d->lv = *lv; d->a = arrange(s, st, b->vs); d->len = d->a->len; d->measuring = measuring; d->nparts = st->nparts;
	double step = 60.0 / s->bpm / 4 * SR; int verbs[STEMS] = {0};
	d->hasbfir = st->nbus_eq > 0;
	for (int k = 0; k <= MAX_PARTS; k++) {
		PartRun *r = &d->part[k]; int kit = k == MAX_PARTS; if (!kit && k >= st->nparts) continue;
		const Part *p = kit ? 0 : &st->part[k]; r->p = p; r->k = k; r->on = d->a->part[k].n > 0; r->idle = 1000; if (!r->on) continue;
		if (kit) { for (int i = 0; i < d->a->part[k].n; i++) { } r->lat = st->ddrive > 0 ? DRIVE_LAT : 0; if (st->dverb > 0) verbs[0] = 1; continue; }
		int nonlin = p->amp > 0 || p->drive > 0; r->nl = nonlin; r->nspec = p->ninst + (p->mute >= 0);
		for (int i = 0; i < r->nspec; i++) { Spec *q = &r->spec[i]; q->voice = i < p->ninst ? p->inst[i] : p->mute; if (p->amp > 0) q->tight = 1; else if (!nonlin) { q->hp = p->hp; q->lp = p->lp; q->neq = p->neq; memcpy(q->eq, p->eq, sizeof q->eq); } spec_id(q, b->vs); }
		if (nonlin) {
			int h = 4 * BLOCK + 1; float *m = malloc(sizeof(float) * h); for (int i = 0; i < h; i++) m[i] = 1;
			if (p->amp > 0) { if (p->cab) curve_mul(m, h, 8 * BLOCK, TWANG, 10); else curve_mul(m, h, 8 * BLOCK, CAB, 14); }
			if (p->hp > 0) butter_mul(m, h, 8 * BLOCK, p->hp, 4, 1);
			if (p->lp > 0) butter_mul(m, h, 8 * BLOCK, p->lp, 4, 0);
			if (p->neq) curve_mul(m, h, 8 * BLOCK, p->eq, p->neq);
			r->hasfir = p->amp > 0 || p->hp > 0 || p->lp > 0 || p->neq; if (r->hasfir) firspec_make(&r->fs, m, 8 * BLOCK); free(m); r->lat = DRIVE_LAT + (r->hasfir ? FIR_LAT : 0);
		}
		r->gain = dbg(p->gain);
		if (p->dbl > 0) line_new(&r->dl, (int)(p->dbl * SR / 1000)); else if (p->chorus > 0) line_new(&r->dl, BLOCK + 2048);
		if (p->taps > 0 && p->del > 0) { r->echo = p->taps; int D = (int)(p->del * step); if (D > 4 * SR) D = 4 * SR; for (int i = 0; i < p->taps; i++) line_new(&r->tap[i], D < BLOCK ? BLOCK : D); r->nlp = butter_design(r->lp, p->del_lp, 2, 0); }
		if (p->verb > 0) verbs[p->stem] = 1;
	}
	for (int i = 0; i < STEMS; i++) { d->stemlat[i] = LIM_LAT + (i == 0 && d->hasbfir ? FIR_LAT : 0) + (i == 0 && st->bus_drive > 0 ? DRIVE_LAT : 0); if (verbs[i]) { if (i == 0) room_new(&d->room[0], st->room, st->gshape, 5); } lim_init(&d->lim[i]); }
	for (int i = 1; i < STEMS; i++) if (verbs[i]) { d->room[i].ir = d->room[0].ir; if (!d->room[i].ir) { room_new(&d->room[i], st->room, st->gshape, 5); d->room[0].ir = d->room[i].ir; d->room[0].tail = d->room[i].tail; if (!d->room[0].c.parts) conv_init(&d->room[0].c, d->room[0].ir->parts); d->room[0].quiet = 1000; } else { conv_init(&d->room[i].c, d->room[i].ir->parts); d->room[i].tail = d->room[i].ir->parts + 1; d->room[i].quiet = 1000; } }
	if (st->has_hall) room_new(&d->hall, st->hall, st->gshape, 11);
	if (d->hasbfir) { int h = 4 * BLOCK + 1; float *m = malloc(sizeof(float) * h); for (int i = 0; i < h; i++) m[i] = 1; curve_mul(m, h, 8 * BLOCK, st->bus_eq, st->nbus_eq); firspec_make(&d->bfs, m, 8 * BLOCK); free(m); }
	if (lv->low < -0.05f) { shelf_design(&d->shelf, 125, lv->low); d->hasshelf = 1; }
	butter_design(&d->hp1, 28, 2, 1); butter_design(d->hp4, 170, 4, 1); d->drumg = 1;
	return d;
}
Deck *deck_new(Bank *b, const Song *s, const Style *st, const Levels *lv) { return build(b, s, st, lv, 0); }
int deck_len(const Deck *d) { return d->len; }

void deck_free(Deck *d) {
	if (!d) return;
	for (int k = 0; k <= MAX_PARTS; k++) { PartRun *r = &d->part[k]; for (int i = 0; i < r->np; i++) bank_drop(d->bank, r->pl[i].n); free(r->pl); free(r->dl.b); for (int i = 0; i < 5; i++) free(r->tap[i].b); if (r->hasfir) firspec_free(&r->fs); for (int i = 0; i < 4; i++) for (int j = 0; j < 20; j++) free(r->spec[i].mag[j]); }
	for (int i = 0; i < STEMS; i++) if (d->room[i].c.parts) conv_free(&d->room[i].c);
	ir_free(d->room[0].ir); if (d->hall.ir) { conv_free(&d->hall.c); ir_free(d->hall.ir); }
	if (d->hasbfir) firspec_free(&d->bfs);
	arr_free(d->a, 0); free(d);
}

static void drum_spec(Deck *d, PartRun *r, Spec *s, int v) { (void)d; (void)r; memset(s, 0, sizeof *s); s->voice = v; }
#define MAX_PLAY 96
static void start_note(Deck *d, PartRun *r, const Ev *e, int64_t loop, int lead) {
	int64_t at = (int64_t)e->at + loop * d->len - lead; Note *n; Bank *b = d->bank;
	if (r->k == MAX_PARTS) { static _Thread_local Spec tmp; drum_spec(d, r, &tmp, e->inst); spec_id(&tmp, b->vs); n = bank_note(b, &tmp, 60, 0, 1, e->var); for (int i = 0; i < 20; i++) { free(tmp.mag[i]); tmp.mag[i] = 0; } }
	else n = bank_note(b, spec_for(r, e->inst), e->m, e->len, e->v, 0);
	if (at - n->pre + n->n <= d->u) { bank_drop(b, n); return; }
	if (r->np == r->cap) { r->cap = r->cap ? r->cap * 2 : 32; r->pl = realloc(r->pl, sizeof(Play) * r->cap); }
	const Voice *w = &b->vs->v[e->inst]; float g = n->scale * (r->k == MAX_PARTS ? e->g : e->g * (w->hard ? (int)(e->v * 8 + 0.5f) / 8.0f : e->v));
	Play p = {n, at - n->pre, g, e->lane, (uint8_t)(r->k == MAX_PARTS ? (int)((e->m + 1) * 100 + 0.5f) : 100)}; if (r->k != MAX_PARTS && w->hard) p.g = n->scale * e->g * e->v;
	if (r->np >= MAX_PLAY) { int o = 0; for (int i = 1; i < r->np; i++) if (r->pl[i].at + r->pl[i].n->n < r->pl[o].at + r->pl[o].n->n) o = i; bank_drop(b, r->pl[o].n); r->pl[o] = p; return; }     // the one nearest its end makes room
	r->pl[r->np++] = p;
}
static int lead_of(const Deck *d, const PartRun *r) { return r->lat + d->stemlat[r->p ? r->p->stem : 0]; }

void deck_seek(Deck *d, int64_t u) {
	d->u = u;
	for (int k = 0; k <= MAX_PARTS; k++) {
		PartRun *r = &d->part[k]; if (!r->on) continue;
		for (int i = 0; i < r->np; i++) bank_drop(d->bank, r->pl[i].n);
		r->np = 0; const Evs *v = &d->a->part[k]; int lead = lead_of(d, r); int64_t t = u + lead; r->loop = t >= 0 ? t / d->len : -((-t + d->len - 1) / d->len); int64_t x = t - r->loop * d->len; int i = 0; while (i < v->n && v->e[i].at < x) i++; r->at_ev = i;
		for (int j = i - 1; j >= 0 && x - v->e[j].at < 9 * SR; j--) { const Ev *e = &v->e[j]; if (r->loop >= 0 && (k == MAX_PARTS ? x - e->at < 2 * SR : e->at + e->len > x)) start_note(d, r, e, r->loop, lead); }
	}
}

static void fetch(Deck *d, PartRun *r) {                         // the notes that begin in this block, rendered now if they are not kept
	const Evs *v = &d->a->part[r->k]; int lead = lead_of(d, r);
	for (;;) {
		if (r->at_ev >= v->n) { r->at_ev = 0; r->loop++; }
		const Ev *e = &v->e[r->at_ev]; int64_t at = (int64_t)e->at + r->loop * d->len - lead; if (at - PRE >= d->u + BLOCK) break;
		if (r->loop >= 0) start_note(d, r, e, r->loop, lead); r->at_ev++;
	}
}
// The notes that sound, into lanes (or the kit's two sides and its send).
static int mix_notes(Deck *d, PartRun *r, float *lane[], int nl) {
	int any = 0;
	for (int i = 0; i < r->np;) {
		Play *p = &r->pl[i]; int64_t o = p->at - d->u; int a = o > 0 ? (int)(o < BLOCK ? o : BLOCK) : 0, from = o < 0 ? (int)-o : 0, c = p->n->n - from; if (c > BLOCK - a) c = BLOCK - a;
		if (c > 0) {
			const int16_t *restrict x = p->n->d + from; any = 1;
			if (r->k == MAX_PARTS) {
				float an = (p->pan / 100.0f) * (float)(TAU / 8), g = p->g * 1.131f, l = g * cosf(an), q = g * sinf(an), s = p->lane ? 0.15f : 1; float *restrict L = lane[0] + a, *restrict R = lane[1] + a, *restrict SL = lane[2] + a, *restrict SR_ = lane[3] + a;
				for (int j = 0; j < c; j++) { float y = x[j]; L[j] += y * l; R[j] += y * q; SL[j] += y * l * s; SR_[j] += y * q * s; }
			} else { float *restrict y = lane[p->lane % nl] + a; float g = p->g; for (int j = 0; j < c; j++) y[j] += x[j] * g; }
		}
		if (o + p->n->n <= BLOCK) { bank_drop(d->bank, p->n); r->pl[i] = r->pl[--r->np]; } else i++;
	}
	return any;
}

static float quiet_of(const float *x, int n) { float m = 0; for (int i = 0; i < n; i++) { float a = fabsf(x[i]); m = a > m ? a : m; } return m; }
static void add_pan(float *restrict l, float *restrict r, const float *restrict x, float p, float g) { float a = (p + 1) * (float)(TAU / 8), gl = cosf(a) * 1.131f * g, gr = sinf(a) * 1.131f * g; for (int i = 0; i < BLOCK; i++) { l[i] += x[i] * gl; r[i] += x[i] * gr; } }

typedef struct { float dry[2][2][BLOCK], send[2][2][BLOCK], hall[2][BLOCK]; int sent, halls; } Bus;     // [rest, tune][left, right]

static void run_part(Deck *d, PartRun *r, Bus *bus, float *mono_out) {
	static _Thread_local float lane[4][BLOCK], x[BLOCK], y[BLOCK], wl[BLOCK], wr[BLOCK];
	const Part *p = r->p; int tune = p->tune, nl = p->own ? 3 : 1; fetch(d, r); float *lp[4] = {lane[0], lane[1], lane[2], lane[3]};
	int tail = 3 + (r->echo ? (int)(r->tap[0].n * (double)r->echo / BLOCK) + 2 : 0);
	if (!r->np && r->idle > tail) return;
	for (int i = 0; i < nl; i++) memset(lane[i], 0, sizeof lane[i]);
	int any = mix_notes(d, r, lp, nl); r->idle = any ? 0 : r->idle + 1; float pre = dbg(d->lv.pre[r->k]), post = dbg(d->lv.post[r->k]);
	if (d->measuring == 1) { float *o = mono_out; memcpy(o, lane[0], sizeof x); for (int j = 1; j < nl; j++) for (int i = 0; i < BLOCK; i++) o[i] += lane[j][i]; return; }
	if (r->nl) {
		memset(x, 0, sizeof x); float g = p->amp > 0 ? p->amp : p->drive, in = pre * (p->amp > 0 ? 1.8f : 3.5f);
		for (int j = 0; j < nl; j++) { drive_run(&r->drv[j], lane[j], y, BLOCK, in, g, 0.1f); for (int i = 0; i < BLOCK; i++) x[i] += y[i]; }
		if (r->hasfir) { fir_run(&r->fir, &r->fs, x, y); memcpy(x, y, sizeof x); }
		if (d->measuring == 2) { memcpy(mono_out, x, sizeof x); return; }
		for (int i = 0; i < BLOCK; i++) x[i] *= post;
	} else for (int i = 0; i < BLOCK; i++) x[i] = lane[0][i] * pre;
	int down = d->stemlat[p->stem]; double t0 = (double)(d->u + down);          // when this block will be heard
	if (p->trem_d > 0) { double ph = t0 * p->trem_r / SR; ph -= floor(ph); for (int i = 0; i < BLOCK; i++) x[i] *= 1 - p->trem_d * (0.5f + 0.5f * fsin1((float)ph + i * p->trem_r / SR)); }
	if (p->duck > 0 && d->a->nkick) {
		int64_t u = d->u + down, w = u % d->len; if (w < 0) w += d->len; const int *K = d->a->kick; int n = d->a->nkick, a = 0, b = n; while (a < b) { int m = (a + b) / 2; if (K[m] <= w) a = m + 1; else b = m; } int k = a - 1;       // the last kick before
		int64_t base = 0; if (k < 0) { k = n - 1; base = -d->len; if (u < d->len) base = -(1LL << 40); } float dec = 1 / (p->duck_s * SR * 0.35f); int lim = (int)(p->duck_s * SR);
		for (int i = 0; i < BLOCK;) {
			int64_t nx = k + 1 < n ? K[k + 1] + base : K[0] + base + d->len, since = w + i - (K[k] + base); int to = nx - w < BLOCK ? (int)(nx - w) : BLOCK; if (to <= i) { to = i; }
			if (since < lim) { float e = fexp(-(float)since * dec), f = fexp(-dec); for (int j = i; j < to; j++) { x[j] *= 1 - p->duck * e; e *= f; } }
			i = to; if (++k >= n) { k = 0; base += d->len; }
		}
	}
	for (int i = 0; i < BLOCK; i++) x[i] *= r->gain;
	memset(wl, 0, sizeof wl); memset(wr, 0, sizeof wr);
	if (p->dbl > 0) { Line *l = &r->dl; for (int i = 0; i < BLOCK; i++) { y[i] = l->b[l->at]; l->b[l->at] = x[i]; if (++l->at == l->n) l->at = 0; } add_pan(wl, wr, x, -0.8f, 0.72f); add_pan(wl, wr, y, 0.8f, 0.72f); }
	else if (p->chorus > 0) {
		Line *l = &r->dl; memmove(l->b, l->b + BLOCK, sizeof(float) * (l->n - BLOCK)); memcpy(l->b + l->n - BLOCK, x, sizeof x); const float *h = l->b + l->n - BLOCK;
		double ph = t0 * p->chorus / SR; ph -= floor(ph); for (int c = 0; c < 2; c++) { float *o = c ? wr : wl; for (int i = 0; i < BLOCK; i++) { float off = (0.008f + p->chorus_d * fsin1((float)ph + i * p->chorus / SR + c * 0.25f)) * SR, q = i - off, f = floorf(q); int k = (int)f; f = q - f; o[i] = x[i] * 0.6f + 0.6f * (h[k] * (1 - f) + h[k + 1] * f); } }
		add_pan(wl, wr, x, p->pan, 0.3f);
	} else add_pan(wl, wr, x, p->pan, 1);
	if (r->echo) {
		static _Thread_local float in[BLOCK]; memcpy(in, x, sizeof in);
		for (int k = 0; k < r->echo; k++) {
			Line *l = &r->tap[k]; for (int i = 0; i < BLOCK;) { int c = l->n - l->at; if (c > BLOCK - i) c = BLOCK - i; memcpy(y + i, l->b + l->at, sizeof(float) * c); memcpy(l->b + l->at, in + i, sizeof(float) * c); l->at += c; if (l->at == l->n) l->at = 0; i += c; }
			for (int j = 0; j < r->nlp; j++) biq_run(&r->lp[j], &r->ls[k][j], y, BLOCK);
			float g = k ? p->del_b : p->del_a; for (int i = 0; i < BLOCK; i++) y[i] *= g;
			add_pan(wl, wr, y, k % 2 ? 0.7f : -0.7f, 1); memcpy(in, y, sizeof in);
		}
	}
	float *o[2] = {wl, wr}; int tn = tune && p->stem == 0;
	for (int c = 0; c < 2; c++) {
		float *restrict q = bus->dry[tn][c]; for (int i = 0; i < BLOCK; i++) q[i] += o[c][i];
		if (p->verb > 0) { float *restrict s = bus->send[tn][c], v = p->verb; for (int i = 0; i < BLOCK; i++) s[i] += o[c][i] * v; bus->sent = 1; }
		if (p->hall > 0) { float *restrict s = bus->hall[c], v = p->hall; for (int i = 0; i < BLOCK; i++) s[i] += o[c][i] * v; bus->halls = 1; }
	}
}

static void run_kit(Deck *d, PartRun *r, Bus *bus) {
	static _Thread_local float b[4][BLOCK]; fetch(d, r); if (!r->np && r->idle > 2) return; float *lp[4] = {b[0], b[1], b[2], b[3]}; memset(b, 0, sizeof b); r->idle = mix_notes(d, r, lp, 4) ? 0 : r->idle + 1;
	float dv = d->st->ddrive; if (dv > 0) for (int c = 0; c < 2; c++) drive_run(&d->ddrv[c], b[c], b[c], BLOCK, 1, dv, 0.1f);
	float g = dv > 0 ? 1 / tanhf(dv) : 1, v = d->st->dverb;
	for (int c = 0; c < 2; c++) for (int i = 0; i < BLOCK; i++) { bus->dry[0][c][i] += b[c][i] * g; bus->send[0][c][i] += b[2 + c][i] * v; }
	if (v > 0) bus->sent = 1;
}
static void run_room(Room *r, float s[2][BLOCK], float *l, float *q) {
	if (!r->ir) return; float m = quiet_of(s[0], BLOCK), n = quiet_of(s[1], BLOCK); r->quiet = m > 1e-6f || n > 1e-6f ? 0 : r->quiet + 1; if (r->quiet > r->tail) return; conv_run(&r->c, r->ir, s[0], s[1], l, q);
}

void deck_level(Deck *d, const Levels *lv) { d->goal = *lv; d->glide = 24; }
static void glide(Deck *d) {
	float *a = (float *)&d->lv; const float *b = (const float *)&d->goal; for (int i = 0; i < (int)(sizeof(Levels) / sizeof(float)); i++) a[i] += (b[i] - a[i]) / d->glide; d->glide--;
	if (d->lv.low < -0.05f) { shelf_design(&d->shelf, 125, d->lv.low); d->hasshelf = 1; } else d->hasshelf = 0;
}
void deck_render(Deck *d, float *out[STEMS][2]) {
	if (d->glide) glide(d);
	static _Thread_local Bus bus; int n = d->nparts;
	for (int s = 0; s < STEMS; s++) {
		memset(&bus, 0, sizeof bus);
		for (int k = 0; k < n; k++) if (d->part[k].on && d->part[k].p->stem == s && (!engine_solo || engine_solo == k + 1) && (d->measuring < 3 || s || (d->measuring == 4) == (d->part[k].p->role == R_MEL))) run_part(d, &d->part[k], &bus, 0);
		float *L = out[s][0], *R = out[s][1];
		if (s == 0) {
			if (d->part[MAX_PARTS].on && d->measuring != 4 && (!engine_solo || engine_solo == MAX_PARTS + 1)) run_kit(d, &d->part[MAX_PARTS], &bus);
			if (d->hasshelf) { biq_run2(&d->shelf, &d->shs[0], &d->shs[1], bus.dry[0][0], bus.dry[0][1], BLOCK); if (bus.sent) biq_run2(&d->shelf, &d->shs[2], &d->shs[3], bus.send[0][0], bus.send[0][1], BLOCK); }
			float g = d->measuring >= 3 ? 1 : dbg(d->lv.mel); for (int c = 0; c < 2; c++) for (int i = 0; i < BLOCK; i++) { out[0][c][i] = bus.dry[0][c][i] + bus.dry[1][c][i] * g; bus.send[0][c][i] += bus.send[1][c][i] * g; }
			run_room(&d->room[0], bus.send[0], L, R); if (d->hall.ir) run_room(&d->hall, bus.hall, L, R);
			if (d->measuring >= 3) continue;                          // (measured: the rest of the way is gone by hand)
			if (d->hasbfir) for (int c = 0; c < 2; c++) { static _Thread_local float t[BLOCK]; fir_run(&d->bfir[c], &d->bfs, out[0][c], t); memcpy(out[0][c], t, sizeof t); }
			if (d->st->bus_drive > 0) { float in = dbg(d->lv.bus); for (int c = 0; c < 2; c++) drive_run(&d->bdrv[c], out[0][c], out[0][c], BLOCK, in, d->st->bus_drive, 0); }
		} else {
			memcpy(L, bus.dry[0][0], sizeof(float) * BLOCK); memcpy(R, bus.dry[0][1], sizeof(float) * BLOCK);
			if (bus.sent || d->room[s].quiet <= d->room[s].tail) run_room(&d->room[s], bus.send[0], L, R);
		}
		float g = d->measuring >= 3 ? 1 : dbg(d->lv.stem[s]);
		biq_run2(&d->hp1, &d->hs[s][0][0], &d->hs[s][1][0], L, R, BLOCK); if (s >= 2) for (int j = 0; j < 2; j++) biq_run2(&d->hp4[j], &d->hs[s][0][1 + j], &d->hs[s][1][1 + j], L, R, BLOCK);
		for (int c = 0; c < 2; c++) for (int i = 0; i < BLOCK; i++) out[s][c][i] *= g;
		if (d->measuring < 3) { lim_run(&d->lim[s], L, R, BLOCK, CEIL[s]); float a = dbg(d->lv.all); if (a < 1) for (int c = 0; c < 2; c++) for (int i = 0; i < BLOCK; i++) out[s][c][i] *= a; }
	}
	d->u += BLOCK;
}

// -- measuring ----------------------------------------------------------------------------------------------------------------------
// As the old renderer levelled its loops: every part to 0.1 RMS dry and again after its amplifier, the low end held to its share, the tune
// against the rest, every stem to its loudness through its limiter, and the whole under its ceiling.
static float db_of(double x) { return x > 1e-9 ? (float)(20 * log10(x)) : -180; }
static double level_stem(float *x[2], float *t[2], int n, int s, float *gain, float peak_g) {      // answers the gain; leaves the limited stem in t
	double g = 1; (void)peak_g;
	for (int it = 0; it < 3; it++) {
		Lim L; lim_init(&L); Lufs U; lufs_init(&U); for (int c = 0; c < 2; c++) for (int i = 0; i < n; i++) t[c][i] = x[c][i] * (float)g;
		if (it) lim_run(&L, t[0], t[1], n, CEIL[s]);
		lufs_add(&U, t[0], t[1], n); float l = lufs_get(&U); lufs_free(&U); if (l < -90) break; if (it == 2 && fabs(LEVEL[s] - l) < 0.1) break; g *= pow(10, (LEVEL[s] - l) / 20);
	}
	Lim L; lim_init(&L); for (int c = 0; c < 2; c++) for (int i = 0; i < n; i++) t[c][i] = x[c][i] * (float)g;
	lim_run(&L, t[0], t[1], n, CEIL[s]); *gain = db_of(g); return g;
}
int deck_measure(Bank *b, const Song *s, const Style *st, Levels *lv, double secs, int (*tick)(void *), void *arg) {
	int off = 0;
#define TICK if (!off && tick && tick(arg)) off = 1;
	memset(lv, 0, sizeof *lv); Deck *d = build(b, s, st, lv, 1); int len = d->len, n = len; int64_t from = 0;
	if (n > secs * SR) {                                     // a long one: a stretch of it; from the last verse bar before a chorus, or a third of the way in
		n = (int)(secs * SR); int bar = s->nbars / 3; if (s->sections) for (int i = 1; i < s->nbars; i++) if (s->bar[i].sec && !s->bar[i - 1].sec) { bar = i; break; }
		from = (int64_t)s->time[s->bar[bar].at] - (s->sections ? n / 2 : 0); if (from < 0) from = 0;
	}
	n = (n + BLOCK - 1) / BLOCK * BLOCK; float *x = malloc(sizeof(float) * n), junk[1]; (void)junk; static _Thread_local Bus bus;
	for (int k = 0; k < st->nparts && !off; k++) {            // the parts, dry
		PartRun *r = &d->part[k]; if (!r->on) continue;
		const Evs *v = &d->a->part[k]; int64_t f = from, w = from % len; int in = 0; for (int i = 0; i < v->n; i++) in += v->e[i].at >= w && v->e[i].at < w + n; if (in < 2 && v->n) f = v->e[0].at;
		f += len;
		for (int pass = 1; pass <= (r->nl ? 2 : 1); pass++) {
			d->measuring = pass; deck_seek(d, f - lead_of(d, r) + (pass == 1 ? r->lat : 0)); memset(r->drv, 0, sizeof r->drv); memset(&r->fir, 0, sizeof r->fir); r->idle = 1000;
			for (int i = 0; i < n && !off; i += BLOCK) { memset(x + i, 0, sizeof(float) * BLOCK); run_part(d, r, &bus, x + i); d->u += BLOCK; TICK }
			double q = mrms_on(x, n); if (pass == 1) lv->pre[k] = d->lv.pre[k] = db_of(0.1 / q) - (r->p->own ? 4.77f : 0); else lv->post[k] = d->lv.post[k] = db_of(0.1 / q);
		}
	}
	free(x); deck_free(d); if (off) return 0;
	float g; float *buf[6], *o[STEMS][2]; for (int i = 0; i < 6; i++) buf[i] = malloc(sizeof(float) * n); float *keep[STEMS][2]; for (int i = 0; i < STEMS; i++) for (int c = 0; c < 2; c++) keep[i][c] = calloc(n, sizeof(float));
	for (int pass = 3; pass <= 4; pass++) {                   // the stems as they leave the room: all but the tune, then the tune
		d = build(b, s, st, lv, pass); int warm = 2 * SR / BLOCK * BLOCK; deck_seek(d, from + len - warm - d->stemlat[0]); static _Thread_local float scrap[STEMS][2][BLOCK];
		for (int i = -warm; i < n && !off; i += BLOCK) { TICK for (int q = 0; q < STEMS; q++) for (int c = 0; c < 2; c++) o[q][c] = i < 0 || (pass == 4 && q) ? scrap[q][c] : q ? keep[q][c] + i : buf[(pass - 3) * 2 + c] + i; deck_render(d, o); }
		deck_free(d);
	}
	if (off) goto end;
	int balance = st->balance; Lufs U;
	if (balance) {
		int W = 8192; Fft *F = fft_get(W); float *re = malloc(sizeof(float) * (W + 2) * 3), *im = re + W + 2, *w = im + W + 2; double lo = 0, *P = calloc(W / 2 + 1, sizeof(double));
		for (int c = 0; c < 2; c++) for (int i = 0; i + W <= n; i += W / 2) { for (int j = 0; j < W; j++) w[j] = buf[c][i + j] * (0.5f - 0.5f * fsin1((float)j / W + 0.25f)); fft_fwd(F, w, re, im); for (int k = 0; k <= W / 2; k++) P[k] += re[k] * re[k] + im[k] * im[k]; }
		for (float g = 0; g >= -9; g -= 0.75f) {
			Biq q; shelf_design(&q, 125, g < -0.01f ? g : -0.01f); double a = 0, t = 0; for (int k = 1; k <= W / 2; k++) { double wv = TAU * k / W, c1 = cos(wv), s1 = sin(wv), c2 = cos(2 * wv), s2 = sin(2 * wv), nr = q.b0 + q.b1 * c1 + q.b2 * c2, ni = -q.b1 * s1 - q.b2 * s2, dr = 1 + q.a1 * c1 + q.a2 * c2, di = -q.a1 * s1 - q.a2 * s2, h = (nr * nr + ni * ni) / (dr * dr + di * di) * P[k]; t += h; if ((double)k * SR / W < 120) a += h; }
			lo = g; if (t <= 0 || 10 * log10(a / t) <= st->low) break;
		}
		lv->low = (float)lo; free(P); free(re);
		if (lv->low < -0.05f) { Biq q; shelf_design(&q, 125, lv->low); for (int c = 0; c < 2; c++) { BiqS z = {0}; biq_run(&q, &z, buf[c], n); } }
		lufs_init(&U); lufs_add(&U, buf[0], buf[1], n); float r = lufs_get(&U); lufs_free(&U); lufs_init(&U); lufs_add(&U, buf[2], buf[3], n); float m = lufs_get(&U); lufs_free(&U); if (r > -90 && m > -90) lv->mel = r + st->mel - m;
	}
	TICK g = dbg(lv->mel); for (int c = 0; c < 2; c++) for (int i = 0; i < n; i++) keep[0][c][i] = buf[c][i] + buf[2 + c][i] * g;
	if (st->nbus_eq) { int h = 4 * BLOCK + 1; float *m = malloc(sizeof(float) * h); for (int i = 0; i < h; i++) m[i] = 1; curve_mul(m, h, 8 * BLOCK, st->bus_eq, st->nbus_eq); FirSpec fs; firspec_make(&fs, m, 8 * BLOCK); free(m); for (int c = 0; c < 2; c++) { Fir *f = calloc(1, sizeof *f); for (int i = 0; i < n; i += BLOCK) fir_run(f, &fs, keep[0][c] + i, keep[0][c] + i); free(f); } firspec_free(&fs); }
	if (st->bus_drive > 0) { double e = 0; for (int c = 0; c < 2; c++) for (int i = 0; i < n; i++) e += (double)keep[0][c][i] * keep[0][c][i]; double q = 0.16 / (sqrt(e / (2.0 * n)) + 1e-9); lv->bus = db_of(q); for (int c = 0; c < 2; c++) { Drive v = {0}; for (int i = 0; i < n; i += BLOCK) drive_run(&v, keep[0][c] + i, keep[0][c] + i, BLOCK, (float)q, st->bus_drive, 0); } }
	{ Biq q; butter_design(&q, 28, 2, 1); for (int c = 0; c < 2; c++) { BiqS z = {0}; biq_run(&q, &z, keep[0][c], n); } }
	for (int i = 0; i < STEMS && !off; i++) { TICK level_stem(keep[i], buf, n, i, &lv->stem[i], 1); for (int c = 0; c < 2; c++) memcpy(keep[i][c], buf[c], sizeof(float) * n); }
	double pk = 0; static const int SETS[] = {1, 3, 7, 15, 9, 5}; for (int q = 0; q < 6; q++) for (int c = 0; c < 2; c++) for (int i = 0; i < n; i++) { float v = 0; for (int j = 0; j < STEMS; j++) if (SETS[q] >> j & 1) v += keep[j][c][i]; if (fabsf(v) > pk) pk = fabsf(v); }
	lv->all = pk > 0.88 ? db_of(0.88 / pk) : 0;
end:
	for (int i = 0; i < 6; i++) free(buf[i]);
	for (int i = 0; i < STEMS; i++) for (int c = 0; c < 2; c++) free(keep[i][c]);
	return !off;
}
