#include "voice.h"
#include <ctype.h>
#include <stdio.h>

enum { N_NUM, N_VAR, N_LET, N_LIST, N_ADD, N_SUB, N_MUL, N_DIV, N_LT, N_GT, N_NEG, N_FN };
struct Node { uint8_t op, na; int16_t fn; float num; Node *a[8]; float *list; int nl; };

#define FN(X) X(exp) X(tanh) X(abs) X(sgn) X(sqrt) X(min) X(max) X(clip) X(pow) X(mod) X(dec) X(sin) X(saw) X(pulse) X(vib) X(noise) X(white) \
	X(adsr) X(fade) X(sweep) X(crush) X(hold) X(lp) X(hp) X(eq) X(pluck) X(mallet) X(tones) X(bank) X(sum) X(mtof) X(at) X(puff) X(hits) X(seq) \
	X(stut) X(wave) X(late) X(rnd) X(grit) X(bell) X(gate)
#define E(n) F_##n,
enum { FN(E) F_N };
#undef E
#define S(n) #n,
static const char *FNS[] = {FN(S)};
#undef S
enum { V_f, V_m, V_v, V_h, V_t, V_k, V_T, V_r, V_N };
static const char *VARS[] = {"f", "m", "v", "h", "t", "k", "T", "r"};      // h: held (s), T: the whole length, r: which take

uint32_t hash_bytes(const void *p, int n, uint32_t h) { const uint8_t *b = p; for (int i = 0; i < n; i++) h = (h ^ b[i]) * 16777619u; return h; }

// -- reading ----------------------------------------------------------------------------------------------------------------
typedef struct { const char *p, *end; Voice *v; char *err; int bad, depth; } Rd;
static void skip(Rd *r) { while (r->p < r->end && (isspace((unsigned char)*r->p))) r->p++; }
static Node *fail(Rd *r, const char *w) { if (!r->bad) { snprintf(r->err, 160, "%s: %s at '%.20s'", r->v->name, w, r->p); r->bad = 1; } return 0; }
static Node *mk(int op, Node *a, Node *b) { Node *n = calloc(1, sizeof *n); n->op = op; n->a[0] = a; n->a[1] = b; n->na = b ? 2 : a ? 1 : 0; return n; }
static void nfree(Node *n) { if (!n) return; for (int i = 0; i < 8; i++) nfree(n->a[i]); free(n->list); free(n); }
static Node *expr(Rd *r, int lvl);
static Node *atom(Rd *r) {
	skip(r); if (r->p >= r->end) return fail(r, "ends early");
	if (++r->depth > 60) return fail(r, "too deep");
	Node *n = 0; char c = *r->p;
	if (c == '(') { r->p++; n = expr(r, 0); skip(r); if (r->p < r->end && *r->p == ')') r->p++; else fail(r, "no )"); }
	else if (c == '-') { r->p++; Node *a = expr(r, 2); if (a && a->op == N_NUM) { a->num = -a->num; n = a; } else n = mk(N_NEG, a, 0); }
	else if (c == '[') {
		r->p++; n = mk(N_LIST, 0, 0); n->list = malloc(sizeof(float) * 64);
		for (;;) {
			skip(r); char *e; char tmp[32]; int k = 0; while (r->p + k < r->end && k < 31 && (isdigit((unsigned char)r->p[k]) || strchr(".-", r->p[k]))) { tmp[k] = r->p[k]; k++; } tmp[k] = 0;
			float f = strtof(tmp, &e); if (e == tmp || n->nl >= 64) { fail(r, "a list of numbers"); break; }
			r->p += e - tmp; n->list[n->nl++] = f; skip(r);
			if (r->p < r->end && (*r->p == ',' || *r->p == ':')) { r->p++; continue; }
			if (r->p < r->end && *r->p == ']') { r->p++; break; }
			fail(r, "no ]"); break;
		}
	} else if (isdigit((unsigned char)c) || c == '.') {
		char tmp[32]; int k = 0; while (r->p + k < r->end && k < 31 && (isdigit((unsigned char)r->p[k]) || r->p[k] == '.')) { tmp[k] = r->p[k]; k++; } tmp[k] = 0;
		r->p += k; n = mk(N_NUM, 0, 0); n->num = strtof(tmp, 0);
	} else if (isalpha((unsigned char)c)) {
		char w[16]; int k = 0; while (r->p < r->end && isalnum((unsigned char)*r->p)) { if (k < 15) w[k++] = *r->p; r->p++; } w[k] = 0;
		skip(r);
		if (r->p < r->end && *r->p == '(') {
			int f = -1; for (int i = 0; i < F_N; i++) if (!strcmp(FNS[i], w)) f = i;
			if (f < 0) { fail(r, "no such function"); } else {
				r->p++; n = mk(N_FN, 0, 0); n->fn = f; skip(r);
				while (r->p < r->end && *r->p != ')') {
					if (n->na >= 8) { fail(r, "too many arguments"); break; }
					Node *a = expr(r, 0); if (!a) break; n->a[n->na++] = a; skip(r);
					if (r->p < r->end && *r->p == ',') r->p++;
				}
				if (r->p < r->end && *r->p == ')') r->p++; else fail(r, "no )");
			}
		} else {
			for (int i = 0; i < r->v->nlet; i++) if (!strcmp(r->v->lets[i], w)) { n = mk(N_LET, 0, 0); n->fn = i; }
			if (!n) for (int i = 0; i < V_N; i++) if (!strcmp(VARS[i], w)) { n = mk(N_VAR, 0, 0); n->fn = i; if (i == V_v) r->v->hard = 1; }
			if (!n) fail(r, "no such name");
		}
	} else fail(r, "what is this");
	r->depth--;
	return n;
}
static Node *expr(Rd *r, int lvl) {                          // 0: < >   1: + -   2: * /
	if (lvl == 3) return atom(r);
	Node *a = expr(r, lvl + 1);
	for (;;) {
		skip(r); if (!a || r->bad || r->p >= r->end) return a;
		char c = *r->p; int op = -1;
		if (lvl == 0) op = c == '<' ? N_LT : c == '>' ? N_GT : -1;
		if (lvl == 1) op = c == '+' ? N_ADD : c == '-' ? N_SUB : -1;
		if (lvl == 2) op = c == '*' ? N_MUL : c == '/' ? N_DIV : -1;
		if (op < 0) return a;
		r->p++; Node *b = expr(r, lvl + 1); if (!b) { nfree(a); return 0; }
		if (a->op == N_NUM && b->op == N_NUM && op >= N_ADD && op <= N_DIV) {
			a->num = op == N_ADD ? a->num + b->num : op == N_SUB ? a->num - b->num : op == N_MUL ? a->num * b->num : a->num / b->num; nfree(b);
		} else a = mk(op, a, b);
	}
}

int parse_curve(const char **s, CurvePt *c, int max) {
	int n = 0;
	while (n < max) {
		char *e; float hz = strtof(*s, &e); if (e == *s || *e != ':') break;
		const char *q = e + 1; float db = strtof(q, &e); if (e == q) break;
		c[n].hz = hz < 1 ? 1 : hz; c[n].db = db; if (n && c[n].hz <= c[n - 1].hz) break;
		n++; *s = e; if (**s == ',') (*s)++; else break;
	}
	return n;
}

int voices_parse(Voices *vs, const char *text, int len) {
	const char *p = text, *end = text + len; int line = 1;
	while (p < end) {
		// an entry: a line that starts at the margin, and the indented ones after it
		const char *q = p; int lines = 0;
		do { while (q < end && *q != '\n') q++; if (q < end) q++; lines++; } while (q < end && (*q == ' ' || *q == '\t'));
		if (*p == '#' || *p == '\n' || *p == '\r') { p = q; line += lines; continue; }
		char *buf = malloc(q - p + 1); int n = 0;
		for (const char *c = p; c < q; c++) { if (*c == '#') while (c < q && *c != '\n') c++; if (c < q) buf[n++] = *c == '\n' ? ' ' : *c; } buf[n] = 0;
		if (vs->n == vs->cap) { vs->cap = vs->cap ? vs->cap * 2 : 128; vs->v = realloc(vs->v, sizeof(Voice) * vs->cap); }
		Voice *v = &vs->v[vs->n]; memset(v, 0, sizeof *v); v->fin = 0.02f; v->hash = hash_bytes(buf, n, 2166136261u);
		char *colon = strstr(buf, " :"); char *s = buf, *e = colon ? colon : buf + n; int bad = !colon;
		if (!strncmp(s, "drum ", 5)) { v->drum = 1; s += 5; } else if (!strncmp(s, "voice ", 6)) s += 6; else bad = 1;
		while (s < e && *s == ' ') s++;
		int k = 0; while (s < e && *s != ' ' && k < 19) v->name[k++] = *s++;
		if (bad) { snprintf(vs->err, 160, "line %d: 'voice name ... :' or 'drum name ... :'", line); free(buf); return line; }
		while (s < e) {
			while (s < e && *s == ' ') s++;
			if (s >= e) break;
			char *val = memchr(s, '=', e - s);
			if (!strncmp(s, "soft", 4) && (!val || val > s + 4)) { v->soft = 1; s += 4; continue; }
			if (!val) { snprintf(vs->err, 160, "line %d: %s: key=value", line, v->name); free(buf); return line; }
			char *x = val + 1;
			if (!strncmp(s, "eq=", 3)) { const char *c = x; v->neq = parse_curve(&c, v->eq, MAX_CURVE); x = (char *)c; }
			else { char *x2; float f = strtof(x, &x2); if (*s == 't' || *s == 'l') v->tail = f; else if (*s == 'c') v->cut = f; else if (*s == 'f') v->fin = f / 1000; x = x2; }
			if (*x != ' ') { snprintf(vs->err, 160, "line %d: %s: '%.12s'", line, v->name, s); free(buf); return line; }
			s = x;
		}
		Rd r = {colon + 2, buf + n, v, vs->err, 0, 0};
		for (;;) {                                           // name = formula ;  ...  formula
			skip(&r); const char *save = r.p; char w[12]; int j = 0;
			while (r.p < r.end && isalnum((unsigned char)*r.p) && j < 11) w[j++] = *r.p++;
			w[j] = 0; skip(&r);
			if (j && r.p < r.end && *r.p == '=' && v->nlet < 6) {
				r.p++; Node *a = expr(&r, 0); skip(&r);
				if (r.p < r.end && *r.p == ';') r.p++; else fail(&r, "no ;");
				memcpy(v->lets[v->nlet], w, 12); v->let[v->nlet++] = a;
				if (r.bad) break;
			} else { r.p = save; break; }
		}
		if (!r.bad) v->body = expr(&r, 0);
		skip(&r); if (!r.bad && r.p < r.end) fail(&r, "left over");
		free(buf); vs->n++;
		if (r.bad) return line;
		p = q; line += lines;
	}
	return 0;
}
void voices_free(Voices *vs) { for (int i = 0; i < vs->n; i++) { nfree(vs->v[i].body); for (int j = 0; j < 6; j++) nfree(vs->v[i].let[j]); } free(vs->v); memset(vs, 0, sizeof *vs); }
int voice_find(const Voices *vs, const char *name, int drum) { for (int i = 0; i < vs->n; i++) if (vs->v[i].drum == drum && !strcmp(vs->v[i].name, name)) return i; return -1; }

// -- working it out -----------------------------------------------------------------------------------------------------------
// Every value is a number or an array of c->n; an array lies at the arena's mark where its working out began.
typedef struct { float *a; float s; int tmp; } Val;          // a: the array, or 0 and s; tmp: may be written over
typedef struct {
	const Voice *v; Arena *A; int n, held; float dt; float var[V_N]; float *t; Val let[6]; int depth, seed;
} Ctx;
static float *grab(Ctx *c, int n) {
	Arena *A = c->A; n = (n + 7) & ~7;
	if (A->at + n > A->size) return 0;
	float *p = A->mem + A->at; A->at += n; if (A->at > A->high) A->high = A->at;
	return p;
}
static Val ev(Ctx *c, const Node *n);
static float num(Ctx *c, const Node *n) { if (!n) return 0; int m = c->A->at; Val v = ev(c, n); c->A->at = m; return v.a ? v.a[0] : v.s; }
#define ARG(i) (i < n->na ? n->a[i] : 0)
#define NUMA(i, d) (i < n->na ? num(c, n->a[i]) : (d))
static Val scal(float s) { return (Val){0, s, 0}; }
// A value as an array that may be written to, at the mark m.
static float *own(Ctx *c, Val v, int m) {
	if (v.a && v.tmp) return v.a;
	c->A->at = m; float *o = grab(c, c->n); if (!o) return 0;
	if (v.a) memmove(o, v.a, sizeof(float) * c->n); else for (int i = 0; i < c->n; i++) o[i] = v.s;
	return o;
}
static Val done(Ctx *c, float *a, int m) {                   // the answer to the mark, the rest given back
	float *o = c->A->mem + m; if (a != o) memmove(o, a, sizeof(float) * c->n);
	c->A->at = m + ((c->n + 7) & ~7); return (Val){o, 0, 1};
}
#define LOOP for (int i = 0; i < N; i++)
static Val binop(Ctx *c, const Node *n) {
	int m = c->A->at, N = c->n; Val x = ev(c, n->a[0]), y = ev(c, n->a[1]);
	if (!x.a && !y.a) {
		float a = x.s, b = y.s; c->A->at = m;
		return scal(n->op == N_ADD ? a + b : n->op == N_SUB ? a - b : n->op == N_MUL ? a * b : n->op == N_DIV ? a / b : n->op == N_LT ? a < b : a > b);
	}
	float *restrict o = x.a && x.tmp ? x.a : y.a && y.tmp ? y.a : grab(c, N); if (!o) return scal(0);
	const float *a = x.a, *b = y.a; float s = x.a ? y.s : x.s;
	switch (n->op) {
	case N_ADD: if (a && b) LOOP o[i] = a[i] + b[i]; else { if (!a) a = b; LOOP o[i] = a[i] + s; } break;
	case N_SUB: if (a && b) LOOP o[i] = a[i] - b[i]; else if (a) LOOP o[i] = a[i] - s; else LOOP o[i] = s - b[i]; break;
	case N_MUL: if (a && b) LOOP o[i] = a[i] * b[i]; else { if (!a) a = b; LOOP o[i] = a[i] * s; } break;
	case N_DIV: if (a && b) LOOP o[i] = a[i] / b[i]; else if (a) LOOP o[i] = a[i] / s; else LOOP o[i] = s / b[i]; break;
	case N_LT: if (a && b) LOOP o[i] = a[i] < b[i]; else if (a) LOOP o[i] = a[i] < s; else LOOP o[i] = s < b[i]; break;
	default: if (a && b) LOOP o[i] = a[i] > b[i]; else if (a) LOOP o[i] = a[i] > s; else LOOP o[i] = s > b[i]; break;
	}
	return done(c, o, m);
}

static void gen_phase(float *restrict o, int N, double f, double dt, double ph) {      // ph + f t, wrapped
	double p = ph - floor(ph), d = f * dt;
	for (int at = 0; at < N; at += 256) {
		int M = N - at < 256 ? N - at : 256; float p0 = (float)p, df = (float)d;
		for (int i = 0; i < M; i++) { float x = p0 + df * i; o[at + i] = x - floorf(x); }
		p += d * M; p -= floor(p);
	}
}
static void sum_phase(float *restrict o, const float *f, int N, double dt, double ph) {
	double p = ph; for (int i = 0; i < N; i++) { p += f[i] * dt; p -= floor(p); o[i] = (float)p; }
}
static void phase_of(Ctx *c, Val f, float *o, double ph) { if (f.a) sum_phase(o, f.a, c->n, c->dt, ph); else gen_phase(o, c->n, f.s, c->dt, ph); }

static void saw_add(float *restrict o, const float *restrict p, const float *restrict f, float fs, float dt, int N, float g) {
	LOOP {
		float d = (f ? f[i] : fs) * dt, x = p[i], y = 2 * x - 1, u = x / d, w = (x - 1) / d;
		y -= x < d ? 2 * u - u * u - 1 : 0.0f;
		y -= x > 1 - d ? w * w + 2 * w + 1 : 0.0f;
		o[i] += y * g;
	}
}
static void expdec(float *restrict o, int N, double k, double dt) {
	for (int at = 0; at < N; at += 64) {
		float e = (float)exp(-k * dt * at), r = (float)(-k * dt * 1.4426950408889634);
		int M = N - at < 64 ? N - at : 64; for (int i = 0; i < M; i++) o[at + i] = e * fexp2(r * i);
	}
}
static void butter(Ctx *c, float *x, int N, float hz, int order, int high) {
	Biq q[3]; BiqS s[3]; memset(s, 0, sizeof s); (void)c; int k = butter_design(q, hz, order < 1 ? 1 : order > 6 ? 6 : order, high);
	for (int i = 0; i < k; i++) biq_run(q + i, s + i, x, N);
}
static void band(Ctx *c, float *o, int N, float lo, float hi, uint32_t seed) {      // noise between lo and hi, level 1
	int pre = 1024; float *t = grab(c, N + pre); if (!t) { memset(o, 0, sizeof(float) * N); return; }
	white(t, N + pre, seed); butter(c, t, N + pre, lo, 3, 1); butter(c, t, N + pre, hi, 3, 0);
	// (its level by the filter's band, as a short piece's own would jump about)
	double e = 0; for (int i = 0; i < N; i++) e += t[pre + i] * t[pre + i];
	float g = e > 0 ? (float)(1 / sqrt(e / N)) : 0; for (int i = 0; i < N; i++) o[i] = t[pre + i] * g;
	c->A->at = (int)(t - c->A->mem);
}

// One partial with a level that moves, added in. amp: a value every CR frames (nc of them), or one number.
#define CR 64
static void partial(float *restrict o, int N, double hz, double dt, double ph, const float *amp, float amp1) {
	double d = hz * dt; float w4r = (float)cos(TAU * d * 4), w4i = (float)sin(TAU * d * 4);
	for (int at = 0, b = 0; at < N; at += CR, b++) {
		float a0 = amp ? amp[b] : amp1, a1 = amp ? amp[b + 1] : amp1;
		if (fabsf(a0) < 1e-5f && fabsf(a1) < 1e-5f) continue;
		double p = ph + d * at; p -= floor(p);
		float zr[4], zi[4]; for (int j = 0; j < 4; j++) { float x = (float)(p + d * j); zr[j] = fsin1(x + 0.25f); zi[j] = fsin1(x); }
		int M = N - at < CR ? N - at : CR; float da = (a1 - a0) / CR;
		if (M == CR) {
			float a[4] = {a0, a0 + da, a0 + 2 * da, a0 + 3 * da}; float da4 = 4 * da; float *restrict q = o + at;
			for (int i = 0; i < CR; i += 4) {
				for (int j = 0; j < 4; j++) q[i + j] += a[j] * zi[j];
				for (int j = 0; j < 4; j++) { float r = zr[j] * w4r - zi[j] * w4i; zi[j] = zr[j] * w4i + zi[j] * w4r; zr[j] = r; a[j] += da4; }
			}
		} else for (int i = 0; i < M; i++) o[at + i] += (a0 + da * i) * fsin1((float)(p + d * i));
	}
}
static void fade(float *y, int N, float cut) {
	int k = (int)(cut * SR); if (k > N) k = N; for (int i = 0; i < k; i++) y[N - 1 - i] *= (float)i / (k > 1 ? k - 1 : 1);
	k = N < 48 ? N : 48; for (int i = 0; i < k; i++) y[i] *= i / 47.0f;
}
static void decays(float *o, int nc, float a, float d) { for (int i = 0; i < nc; i++) o[i] = a * fexp(-d * i * CR / SR); }

static void do_pluck(Ctx *c, float *y, int N, float m, float bright, float dec, float damp, float pos, float inh, int kmax, float buzz) {
	float f = mtof(m), fq = powf(f / 220, 0.25f); int nc = N / CR + 3; float *amp = grab(c, nc); if (!amp) return;
	for (int k = 1; k <= kmax; k++) {
		double fk = f * k * sqrt(1 + inh * k * k); if (fk > 14000) break;
		float a = sinf((float)M_PI * k * pos) / powf(k, 1.9f - bright), d = dec * (1 + damp * (k - 1) * 0.35f) * fq;
		decays(amp, nc, a, d); partial(y, N, fk, 1.0 / SR, 0.3 * k / TAU, amp, 0);
		if (buzz) {                                          // (1 + b sin(w/2 + k)) sin(wk + .3k): two more partials
			for (int i = 0; i < nc; i++) amp[i] *= 0.5f * buzz;
			partial(y, N, fk - f * 0.5, 1.0 / SR, (0.3 * k - k) / TAU + 0.25, amp, 0);
			partial(y, N, fk + f * 0.5, 1.0 / SR, (0.3 * k + k) / TAU - 0.25, amp, 0);
		}
	}
	int k0 = (int)(0.004f * SR); if (k0 > N) k0 = N; float *w = grab(c, k0); if (w) { white(w, k0, (int)(m * 100)); for (int i = 0; i < k0; i++) y[i] += w[i] * 0.10f * bright * (1 - (float)i / (k0 - 1)); }
	fade(y, N, 0.02f); int r = N - c->held; for (int i = 0; i < r; i++) y[c->held + i] *= fexp(-i / (0.35f * r + 1));
}

static Val call(Ctx *c, const Node *n) {
	int m0 = c->A->at, N = c->n; float *o; Val x, y;
	switch (n->fn) {
	case F_exp: case F_tanh: case F_abs: case F_sgn: case F_sqrt: case F_bell: {
		x = ev(c, n->a[0]); if (!x.a) { float s = x.s; c->A->at = m0; return scal(n->fn == F_exp ? expf(s) : n->fn == F_tanh ? tanhf(s) : n->fn == F_abs ? fabsf(s) : n->fn == F_sgn ? (s > 0) - (s < 0) : n->fn == F_bell ? expf(-s * s) : sqrtf(s)); }
		if (!(o = own(c, x, m0))) return scal(0);
		if (n->fn == F_exp) LOOP o[i] = fexp(o[i]);
		else if (n->fn == F_tanh) LOOP o[i] = ftanh(o[i]);
		else if (n->fn == F_abs) LOOP o[i] = fabsf(o[i]);
		else if (n->fn == F_sgn) LOOP o[i] = (float)((o[i] > 0) - (o[i] < 0));
		else if (n->fn == F_bell) LOOP o[i] = fexp(-o[i] * o[i]);
		else LOOP o[i] = sqrtf(o[i] > 0 ? o[i] : 0);
		return done(c, o, m0); }
	case F_min: case F_max: {
		float b = NUMA(1, 0); x = ev(c, n->a[0]); if (!x.a) { c->A->at = m0; return scal(n->fn == F_min ? fminf(x.s, b) : fmaxf(x.s, b)); }
		if (!(o = own(c, x, m0))) return scal(0);
		if (n->fn == F_min) LOOP o[i] = o[i] < b ? o[i] : b; else LOOP o[i] = o[i] > b ? o[i] : b;
		return done(c, o, m0); }
	case F_clip: { float a = NUMA(1, 0), b = NUMA(2, 1); x = ev(c, n->a[0]); if (!x.a) return scal(x.s < a ? a : x.s > b ? b : x.s); if (!(o = own(c, x, m0))) return scal(0); LOOP o[i] = o[i] < a ? a : o[i] > b ? b : o[i]; return done(c, o, m0); }
	case F_pow: { float b = NUMA(1, 1); x = ev(c, n->a[0]); if (!x.a) return scal(powf(x.s, b)); if (!(o = own(c, x, m0))) return scal(0); LOOP o[i] = o[i] > 0 ? powf(o[i], b) : 0; return done(c, o, m0); }
	case F_mod: { float b = NUMA(1, 1); x = ev(c, n->a[0]); if (!x.a) return scal(x.s - b * floorf(x.s / b)); if (!(o = own(c, x, m0))) return scal(0); LOOP o[i] = o[i] - b * floorf(o[i] / b); return done(c, o, m0); }
	case F_dec: { float k = NUMA(0, 1); if (!(o = grab(c, N))) return scal(0); expdec(o, N, k, c->dt); return done(c, o, m0); }
	case F_sin: {
		if (!(o = grab(c, N))) return scal(0);
		x = ev(c, n->a[0]); y = n->na > 1 ? ev(c, n->a[1]) : scal(0);
		phase_of(c, x, o, y.a ? 0 : y.s / TAU);
		if (y.a) LOOP o[i] = fsin1(o[i] + y.a[i] * 0.15915494f); else LOOP o[i] = fsin1(o[i]);
		return done(c, o, m0); }
	case F_saw: case F_pulse: {
		if (!(o = grab(c, N))) return scal(0);
		float *p = grab(c, N); if (!p) return scal(0);
		x = ev(c, n->a[0]); Val w = scal(0.5f); float ph; if (n->fn == F_pulse) { w = n->na > 1 ? ev(c, n->a[1]) : scal(0.5f); ph = NUMA(2, 0); } else ph = NUMA(1, 0);
		phase_of(c, x, p, ph); memset(o, 0, sizeof(float) * N); float g = n->fn == F_pulse ? 0.7f : 1.0f;
		saw_add(o, p, x.a, x.s, c->dt, N, g);
		if (n->fn == F_pulse) { if (w.a) LOOP { float q = p[i] + w.a[i]; p[i] = q - floorf(q); } else LOOP { float q = p[i] + w.s; p[i] = q - floorf(q); } saw_add(o, p, x.a, x.s, c->dt, N, -0.7f); }
		return done(c, o, m0); }
	case F_vib: {
		float dep = NUMA(1, 0), rate = NUMA(2, 5.4f), del = NUMA(3, 0.15f), ph = NUMA(4, 0); x = ev(c, n->a[0]); if (!(o = own(c, x, m0))) return scal(0);
		double p = ph / TAU; float dt = c->dt; LOOP { float g = (i * dt - del) * 5; g = g < 0 ? 0 : g > 1 ? 1 : g; o[i] *= 1 + dep * g * fsin1((float)(p + rate * dt * i)); }
		return done(c, o, m0); }
	case F_noise: { float a = NUMA(0, 100), b = NUMA(1, 1000); int s = (int)(NUMA(2, 0) * 100) + c->seed; if (!(o = grab(c, N))) return scal(0); band(c, o, N, a, b, s); return done(c, o, m0); }
	case F_white: { int s = (int)(NUMA(0, 0) * 100) + c->seed; if (!(o = grab(c, N))) return scal(0); white(o, N, s); return done(c, o, m0); }
	case F_adsr: {
		float a = NUMA(0, 0.004f), d = NUMA(1, 0.15f), s = NUMA(2, 0.7f); if (!(o = grab(c, N))) return scal(0);
		if (a < 1e-4f) a = 1e-4f;
		if (d < 1e-3f) d = 1e-3f;
		expdec(o, N, 1 / d, c->dt); float e = fexp(a / d) * (1 - s), dt = c->dt; int na = (int)(a / dt);
		LOOP o[i] = s + e * o[i]; for (int i = 0; i <= na && i < N; i++) o[i] = i * dt / a;
		int r = N - c->held; for (int i = 0; i < r; i++) { float g = 1 - (float)i / r; o[c->held + i] *= g * g; }
		return done(c, o, m0); }
	case F_gate: {                                           // gate(attack s, let go at this part of the length, release s)
		float a = NUMA(0, 0.003f), g = NUMA(1, 0.92f), r = NUMA(2, 0.02f); if (!(o = grab(c, N))) return scal(0);
		int na = (int)(a * SR), at = (int)(c->held * g); float R = r * SR; if (R < 1) R = 1;
		LOOP { float e = 1 - (i - at) / R; o[i] = i < at ? 1 : e <= 0 ? 0 : e * sqrtf(e); } for (int i = 0; i < na && i < N; i++) o[i] *= (float)i / na;
		return done(c, o, m0); }
	case F_fade: { float cut = NUMA(0, 0.02f); if (!(o = grab(c, N))) return scal(0); LOOP o[i] = 1; fade(o, N, cut); return done(c, o, m0); }
	case F_sweep: { float a = NUMA(0, 100), b = NUMA(1, 50), k = NUMA(2, 20); if (!(o = grab(c, N))) return scal(0); expdec(o, N, k, c->dt); LOOP o[i] = b + (a - b) * o[i]; sum_phase(o, o, N, c->dt, 0); LOOP o[i] = fsin1(o[i]); return done(c, o, m0); }
	case F_crush: { float k = NUMA(1, 15); x = ev(c, n->a[0]); if (!(o = own(c, x, m0))) return scal(0); LOOP o[i] = floorf(o[i] * k + 0.5f) / k; return done(c, o, m0); }
	case F_hold: { int k = (int)NUMA(1, 4); x = ev(c, n->a[0]); if (!(o = own(c, x, m0))) return scal(0); if (k > 1) LOOP o[i] = o[i - i % k]; return done(c, o, m0); }
	case F_lp: case F_hp: { float hz = NUMA(1, 1000); int k = (int)NUMA(2, 4); x = ev(c, n->a[0]); if (!(o = own(c, x, m0))) return scal(0); butter(c, o, N, hz, k, n->fn == F_hp); return done(c, o, m0); }
	case F_eq: {                                             // on the note itself: by a FFT as long as it
		x = ev(c, n->a[0]); if (!(o = own(c, x, m0)) || n->na < 2 || n->a[1]->op != N_LIST) return scal(0);
		int big = 256; while (big < N + 1024) big <<= 1; float *z = grab(c, big), *re = grab(c, big / 2 + 1), *im = grab(c, big / 2 + 1), *mg = grab(c, big / 2 + 1); if (!mg) return scal(0);
		memcpy(z, o, sizeof(float) * N); memset(z + N, 0, sizeof(float) * (big - N)); Fft *F = fft_get(big); fft_fwd(F, z, re, im);
		for (int i = 0; i <= big / 2; i++) mg[i] = 1;
		curve_mul(mg, big / 2 + 1, big, (const CurvePt *)n->a[1]->list, n->a[1]->nl / 2); for (int i = 0; i <= big / 2; i++) { re[i] *= mg[i]; im[i] *= mg[i]; }
		fft_inv(F, re, im, z); memcpy(o, z, sizeof(float) * N); return done(c, o, m0); }
	case F_pluck: {                                          // pluck(midi, bright, decay, damp, where, inharmonicity, harmonics, buzz)
		float a[8]; float d[8] = {60, 0.5f, 1.6f, 0.5f, 0.18f, 0.00008f, 36, 0}; for (int i = 0; i < 8; i++) a[i] = NUMA(i, d[i]);
		if (!(o = grab(c, N))) return scal(0);
		memset(o, 0, sizeof(float) * N); do_pluck(c, o, N, a[0], a[1], a[2], a[3], a[4], a[5], (int)a[6], a[7]); return done(c, o, m0); }
	case F_mallet: case F_tones: {                           // mallet([ratios],[levels],[decays],knock)   tones(hz,[ratios],[levels],[decays],[phases])
		int q = n->fn == F_tones; if (n->na < 3 + q || n->a[q]->op != N_LIST || n->a[q + 1]->op != N_LIST || n->a[q + 2]->op != N_LIST) return scal(0);
		float f = q ? num(c, n->a[0]) : c->var[V_f], sc = q ? 1 : powf(f / 440, 0.35f); if (!(o = grab(c, N))) return scal(0);
		int nc = N / CR + 3; float *amp = grab(c, nc); if (!amp) return scal(0);
		memset(o, 0, sizeof(float) * N);
		for (int k = 0; k < n->a[q]->nl && k < n->a[q + 1]->nl; k++) {
			float hz = f * n->a[q]->list[k]; if (hz > 15000) continue;
			decays(amp, nc, n->a[q + 1]->list[k], (k < n->a[q + 2]->nl ? n->a[q + 2]->list[k] : 0) * sc); partial(o, N, hz, c->dt, (q && n->na > 4 && n->a[4]->op == N_LIST && k < n->a[4]->nl ? n->a[4]->list[k] : k * 0.7f) / TAU, amp, 0);
		}
		if (!q) { float kn = NUMA(3, 0); int K = N < 288 ? N : 288; float *w = grab(c, K); if (kn && w) { band(c, w, K, 800, 6000, (int)(c->var[V_m] * 100)); for (int i = 0; i < K; i++) o[i] += w[i] * fexp(-i / 60.0f) * kn; } fade(o, N, 0.05f); }
		return done(c, o, m0); }
	case F_bank: {                                           // bank(k0, k1, hz, level(k, t), phase(k), top): hz(k), or an array that k multiplies
		int k0 = (int)NUMA(0, 1), k1 = (int)NUMA(1, 10); float top = NUMA(5, 15000), ks = c->var[V_k];
		if (!(o = grab(c, N))) return scal(0);
		int nc = N / CR + 3; float *ct = grab(c, nc); if (!ct || n->na < 4 || k1 > 128) return scal(0);
		memset(o, 0, sizeof(float) * N); for (int i = 0; i < nc; i++) ct[i] = i * CR * c->dt;
		int m1 = c->A->at; c->var[V_k] = k0; x = ev(c, n->a[2]); float *ph = 0, *cs = 0, base = 0;
		if (x.a) {                                           // the pitch moves: sin(k p + ...) from one phase
			ph = grab(c, N); cs = grab(c, N); if (!cs) return scal(0);
			base = x.a[N / 2]; sum_phase(ph, x.a, N, c->dt, 0);
		}
		int m2 = c->A->at;
		for (int k = k0; k <= k1; k++) {
			c->A->at = ph ? m2 : m1; c->var[V_k] = k; float hz = ph ? base * k : num(c, n->a[2]); if (hz > top) { if (ph) break; continue; }
			float phs = NUMA(4, 0) / (float)TAU;
			Ctx s = *c; s.n = nc; s.dt = c->dt * CR; s.t = ct; s.held = c->held / CR; Val a = ev(&s, n->a[3]);
			if (!ph) { partial(o, N, hz, c->dt, phs, a.a, a.s); continue; }
			for (int at = 0, b = 0; at < N; at += CR, b++) {
				float a0 = a.a ? a.a[b] : a.s, a1 = a.a ? a.a[b + 1] : a.s, da = (a1 - a0) / CR; if (fabsf(a0) < 1e-5f && fabsf(a1) < 1e-5f) continue;
				int M = N - at < CR ? N - at : CR; for (int i = 0; i < M; i++) o[at + i] += (a0 + da * i) * fsin1(ph[at + i] * k + phs);
			}
		}
		c->var[V_k] = ks; return done(c, o, m0); }
	case F_sum: {                                            // sum(k0, k1, formula of k)
		int k0 = (int)NUMA(0, 0), k1 = (int)NUMA(1, 0); float ks = c->var[V_k], s = 0; int arr = 0; if (n->na < 3 || k1 - k0 > 64) return scal(0);
		if (!(o = grab(c, N))) return scal(0);
		int m1 = c->A->at;
		for (int k = k0; k <= k1; k++) { c->var[V_k] = k; c->A->at = m1; x = ev(c, n->a[2]); if (!x.a) { s += x.s; continue; } if (!arr) memcpy(o, x.a, sizeof(float) * N); else LOOP o[i] += x.a[i]; arr = 1; }
		c->var[V_k] = ks; if (!arr) { c->A->at = m0; return scal(s); }
		if (s) LOOP o[i] += s;
		return done(c, o, m0); }
	case F_mtof: return scal(mtof(NUMA(0, 69)));
	case F_at: { int i = (int)NUMA(1, 0); const Node *l = ARG(0); return scal(l && l->op == N_LIST && i >= 0 && i < l->nl ? l->list[i] : 0); }
	case F_puff: {                                           // puff(lo, hi, s, frames to die, at): a breath or a knock at the start (0 frames: a straight line down)
		float lo = NUMA(0, 500), hi = NUMA(1, 5000), sec = NUMA(2, 0.01f), tau = NUMA(3, 0); int K = (int)(sec * SR); if (K > N) K = N; if (!(o = grab(c, N))) return scal(0);
		memset(o, 0, sizeof(float) * N); if (K < 2) return done(c, o, m0);
		if (hi > 0) band(c, o, K, lo, hi, (int)(c->var[V_m] * 100) + c->seed); else white(o, K, (int)lo * 100 + c->seed);
		for (int i = 0; i < K; i++) o[i] *= tau > 0 ? fexp(-i / tau) : 1 - (float)i / (K - 1);
		return done(c, o, m0); }
	case F_hits: {                                           // hits(decay, [times], [levels]): several strikes
		float d = NUMA(0, 100); const Node *t = ARG(1), *l = ARG(2); if (!t || t->op != N_LIST || !(o = grab(c, N))) return scal(0);
		memset(o, 0, sizeof(float) * N);
		for (int j = 0; j < t->nl; j++) { int a = (int)ceilf(t->list[j] * SR); float g = l && l->op == N_LIST && j < l->nl ? l->list[j] : 1; for (int i = a; i < N; i++) { float e = -d * (i - a) / SR; if (e < -14) break; o[i] += g * fexp(e); } }
		return done(c, o, m0); }
	case F_seq: {                                            // seq(times a second, [semitones]): f, stepping round
		float r = NUMA(0, 50); const Node *l = ARG(1); if (!l || l->op != N_LIST || !l->nl || !(o = grab(c, N))) return scal(0);
		int seg = (int)(SR / r); if (seg < 1) seg = 1; float hz[64]; for (int j = 0; j < l->nl; j++) hz[j] = c->var[V_f] * powf(2, l->list[j] / 12); LOOP o[i] = hz[i / seg % l->nl]; return done(c, o, m0); }
	case F_stut: {                                           // stut(x, slices a second): slices said twice, some lost
		int seg = (int)(SR / NUMA(1, 24)); x = ev(c, n->a[0]); if (!(o = own(c, x, m0))) return scal(0);
		uint32_t s = (uint32_t)c->var[V_m] * 7919 + 13; for (int i = 0; i + 2 * seg <= N; i += seg) { float r = rng_next(&s) / 4294967296.0f; if (r < 0.28f) memcpy(o + i + seg, o + i, sizeof(float) * seg); else if (r < 0.35f) for (int j = 0; j < seg; j++) o[i + j] *= 0.1f; }
		return done(c, o, m0); }
	case F_wave: {                                           // wave(): thirty-two steps of four bits
		if (!(o = grab(c, N))) return scal(0);
		float tab[33]; for (int i = 0; i < 32; i++) tab[i] = rintf((sinf(TAU * i / 32) + 0.55f * sinf(TAU * 3 * i / 32 + 0.6f) + 0.3f * sinf(TAU * 5 * i / 32)) * 4.5f) / 7.5f; tab[32] = tab[0];
		gen_phase(o, N, c->var[V_f], c->dt, 0); LOOP { float p = o[i] * 32; int k = (int)p & 31; float q = p - floorf(p); q *= q; q *= q; q *= q; o[i] = tab[k] * (1 - q) + tab[k + 1] * q; } return done(c, o, m0); }
	case F_late: { int k = (int)NUMA(1, 0); x = ev(c, n->a[0]); if (!(o = own(c, x, m0))) return scal(0); if (k > 0 && k < N) { memmove(o + k, o, sizeof(float) * (N - k)); memset(o, 0, sizeof(float) * k); } return done(c, o, m0); }
	case F_rnd: {                                            // rnd(times a second, seed): steps of chance, 0..1
		float r = NUMA(0, 100); uint32_t s = (uint32_t)NUMA(1, 1) * 2654435761u + 1; if (!(o = grab(c, N))) return scal(0); int seg = (int)(SR / r); if (seg < 1) seg = 1; float g = 0; LOOP { if (i % seg == 0) g = rng_next(&s) / 4294967296.0f; o[i] = g; } return done(c, o, m0); }
	case F_grit: {                                           // grit(how many of a thousand frames, seed): single clicks
		float r = NUMA(0, 15) / 1000; uint32_t s = (uint32_t)NUMA(1, 1) * 2654435761u + 1; if (!(o = grab(c, N))) return scal(0); LOOP { float g = rng_next(&s) / 4294967296.0f; o[i] = g > 1 - r ? g - (1 - r) : 0; } return done(c, o, m0); }
	}
	return scal(0);
}

static Val ev(Ctx *c, const Node *n) {
	if (!n) return scal(0);
	switch (n->op) {
	case N_NUM: return scal(n->num);
	case N_VAR: if (n->fn != V_t) return scal(c->var[n->fn]); return (Val){c->t, 0, 0};
	case N_LET: { Val v = c->let[n->fn]; if (v.a && c->dt > 1.5f / SR) return ev(c, c->v->let[n->fn]); return v; }
	case N_NEG: { int m = c->A->at; Val x = ev(c, n->a[0]); if (!x.a) return scal(-x.s); float *o = own(c, x, m); if (!o) return scal(0); for (int i = 0; i < c->n; i++) o[i] = -o[i]; return done(c, o, m); }
	case N_FN: return call(c, n);
	case N_LIST: return scal(0);
	default: return binop(c, n);
	}
}

int voice_note(const Voices *vs, int id, float m, int n, float v, int variant, Arena *A, float **out) {
	const Voice *w = &vs->v[id]; Ctx c; memset(&c, 0, sizeof c);
	if (w->cut && n > w->cut * SR) n = (int)(w->cut * SR);
	int N = w->drum ? (int)(w->tail * SR) : n + (int)(w->tail * SR + 0.5f); if (w->drum) n = N;
	if (N < 1) N = 1;
	int want = (N + 1100) * 24; if (A->size < want) { free(A->mem); A->mem = malloc(sizeof(float) * want); A->size = want; }
	A->at = 0; c.v = w; c.A = A; c.n = N; c.held = n; c.dt = 1.0f / SR; c.seed = variant * 7717;
	c.var[V_f] = mtof(m); c.var[V_m] = m; c.var[V_v] = v; c.var[V_h] = (float)n / SR; c.var[V_T] = (float)N / SR; c.var[V_r] = variant;
	c.t = grab(&c, N); for (int i = 0; i < N; i++) c.t[i] = i * c.dt;
	for (int i = 0; i < w->nlet; i++) { c.let[i] = ev(&c, w->let[i]); c.let[i].tmp = 0; }
	int m0 = A->at; Val x = ev(&c, w->body); float *o = own(&c, x, m0);
	if (!o) { memset(A->mem, 0, sizeof(float) * N); *out = A->mem; return N; }
	if (w->drum) { int k = (int)(w->fin * SR); if (k > N) k = N; for (int i = 0; i < k; i++) o[N - 1 - i] *= (float)i / (k > 1 ? k - 1 : 1); if (w->soft) for (int i = 0; i < 60 && i < N; i++) o[i] *= 0.5f - 0.5f * cosf((float)M_PI * i / 59); }
	if (!w->drum) for (int i = 0; i < N; i++) o[i] *= v;
	for (int i = 0; i < N; i++) if (!(fabsf(o[i]) < 1e4f)) o[i] = 0;
	*out = o; return N;
}
