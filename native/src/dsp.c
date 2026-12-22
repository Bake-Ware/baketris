#include "dsp.h"
#if defined(__SSE__)
#include <xmmintrin.h>
#endif

void denormals_off(void) {
#if defined(__SSE__)
	_mm_setcsr(_mm_getcsr() | 0x8040);
#elif defined(__aarch64__)
	uint64_t v; __asm__ volatile("mrs %0, fpcr" : "=r"(v)); v |= 1u << 24; __asm__ volatile("msr fpcr, %0" : : "r"(v));
#endif
}

uint32_t rng_next(uint32_t *s) { uint32_t x = *s; x ^= x << 13; x ^= x >> 17; x ^= x << 5; return *s = x; }
void white(float *x, int n, uint32_t seed) {
	uint32_t s = seed * 2654435761u + 0x9E3779B9u; if (!s) s = 1;
	for (int i = 0; i < 4; i++) rng_next(&s);
	for (int i = 0; i < n; i++) {                 // two uniform ones: near enough to a bell once filtered
		float a = (int32_t)rng_next(&s) * (1.0f / 2147483648.0f), b = (int32_t)rng_next(&s) * (1.0f / 2147483648.0f);
		x[i] = (a + b) * 1.2247449f;
	}
}

// -- FFT: a complex one of half the size (Stockham, radix 4 and one 2), split arrays ---------------------------
struct Fft { int n, h; float *wr, *wi, *tr, *ti, *w1; float *a, *b, *c, *d; };
static Fft *g_fft[24];
typedef float V4 __attribute__((vector_size(16), aligned(4)));
#define LD(p) (*(const V4 *)(p))
#define ST(p, v) (*(V4 *)(p) = (v))
#define SP(x) ((V4){x, x, x, x})
#define REV(v) __builtin_shufflevector(v, v, 3, 2, 1, 0)
static inline void st4x4(float *o, V4 a, V4 b, V4 c, V4 d) {      // four runs, taken in turns
	V4 e = __builtin_shufflevector(a, b, 0, 4, 1, 5), f = __builtin_shufflevector(a, b, 2, 6, 3, 7), g = __builtin_shufflevector(c, d, 0, 4, 1, 5), h = __builtin_shufflevector(c, d, 2, 6, 3, 7);
	ST(o, __builtin_shufflevector(e, g, 0, 1, 4, 5)); ST(o + 4, __builtin_shufflevector(e, g, 2, 3, 6, 7)); ST(o + 8, __builtin_shufflevector(f, h, 0, 1, 4, 5)); ST(o + 12, __builtin_shufflevector(f, h, 2, 3, 6, 7));
}

Fft *fft_get(int n) {
	int l = 0; while ((1 << l) < n) l++;
	if (g_fft[l]) return g_fft[l];
	Fft *f = calloc(1, sizeof *f); f->n = n; f->h = n / 2; int h = f->h;
	f->wr = malloc(sizeof(float) * h); f->wi = malloc(sizeof(float) * h);
	f->tr = malloc(sizeof(float) * (h + 1)); f->ti = malloc(sizeof(float) * (h + 1));
	f->a = malloc(sizeof(float) * h); f->b = malloc(sizeof(float) * h); f->c = malloc(sizeof(float) * h); f->d = malloc(sizeof(float) * h);
	for (int i = 0; i < h; i++) { f->wr[i] = (float)cos(-TAU * i / h); f->wi[i] = (float)sin(-TAU * i / h); }
	for (int i = 0; i <= h; i++) { f->tr[i] = (float)cos(-TAU * i / n); f->ti[i] = (float)sin(-TAU * i / n); }
	int m = h / 4; f->w1 = malloc(sizeof(float) * (6 * m + 1)); for (int p = 0; p < m; p++) for (int k = 0; k < 3; k++) { f->w1[2 * k * m + p] = f->wr[(k + 1) * p]; f->w1[(2 * k + 1) * m + p] = f->wi[(k + 1) * p]; }       // the first round's, in order
	return g_fft[l] = f;
}

static void cfft(Fft *f, float *restrict *pr, float *restrict *pi) {       // forward, in *pr/*pi; the answer's pointers put back there
	float *xr = *pr, *xi = *pi, *yr = f->c, *yi = f->d;
	int n = f->h, s = 1, N = f->h;
#define FLY \
	V4 t0r = ar + cr, t0i = ai + ci, t1r = ar - cr, t1i = ai - ci, t2r = br + dr, t2i = bi + di, t3r = bi - di, t3i = dr - br;      /* -i (b - d) */ \
	V4 ur = t1r + t3r, ui = t1i + t3i, vr = t0r - t2r, vi = t0i - t2i, zr = t1r - t3r, zi = t1i - t3i; \
	V4 o0r = t0r + t2r, o0i = t0i + t2i, o1r = ur * w1r - ui * w1i, o1i = ur * w1i + ui * w1r, o2r = vr * w2r - vi * w2i, o2i = vr * w2i + vi * w2r, o3r = zr * w3r - zi * w3i, o3i = zr * w3i + zi * w3r;
	while (n > 1) {
		if (n >= 16 && n % 4 == 0 && s == 1) {               // the first round, four butterflies at once
			int m = n / 4; const float *w = f->w1;
			for (int p = 0; p < m; p += 4) {
				V4 w1r = LD(w + p), w1i = LD(w + m + p), w2r = LD(w + 2 * m + p), w2i = LD(w + 3 * m + p), w3r = LD(w + 4 * m + p), w3i = LD(w + 5 * m + p);
				V4 ar = LD(xr + p), ai = LD(xi + p), br = LD(xr + m + p), bi = LD(xi + m + p), cr = LD(xr + 2 * m + p), ci = LD(xi + 2 * m + p), dr = LD(xr + 3 * m + p), di = LD(xi + 3 * m + p); FLY
				st4x4(yr + 4 * p, o0r, o1r, o2r, o3r); st4x4(yi + 4 * p, o0i, o1i, o2i, o3i);
			}
			n = m; s = 4;
		} else if (n % 4 == 0 && s >= 4) {
			int m = n / 4, sm = s * m;
			for (int p = 0; p < m; p++) {
				int w = p * s; V4 w1r = SP(f->wr[w]), w1i = SP(f->wi[w]), w2r = SP(f->wr[2 * w]), w2i = SP(f->wi[2 * w]), w3r = SP(f->wr[3 * w]), w3i = SP(f->wi[3 * w]);
				const float *a = xr + w, *b = xi + w; float *y = yr + 4 * w, *z = yi + 4 * w;
				for (int q = 0; q < s; q += 4) {
					V4 ar = LD(a + q), ai = LD(b + q), br = LD(a + sm + q), bi = LD(b + sm + q), cr = LD(a + 2 * sm + q), ci = LD(b + 2 * sm + q), dr = LD(a + 3 * sm + q), di = LD(b + 3 * sm + q); FLY
					ST(y + q, o0r); ST(y + s + q, o1r); ST(y + 2 * s + q, o2r); ST(y + 3 * s + q, o3r); ST(z + q, o0i); ST(z + s + q, o1i); ST(z + 2 * s + q, o2i); ST(z + 3 * s + q, o3i);
				}
			}
			n = m; s *= 4;
		} else if (n % 4 == 0 && n > 2) {
			int m = n / 4;
			for (int p = 0; p < m; p++) {
				int w = p * s;
				float w1r = f->wr[w], w1i = f->wi[w], w2r = f->wr[2 * w], w2i = f->wi[2 * w], w3r = f->wr[3 * w], w3i = f->wi[3 * w];
				const float *restrict ar = xr + s * p, *restrict ai = xi + s * p, *restrict br = ar + s * m, *restrict bi = ai + s * m, *restrict cr = br + s * m, *restrict ci = bi + s * m, *restrict dr = cr + s * m, *restrict di = ci + s * m;
				float *restrict o0r = yr + s * 4 * p, *restrict o0i = yi + s * 4 * p, *restrict o1r = o0r + s, *restrict o1i = o0i + s, *restrict o2r = o1r + s, *restrict o2i = o1i + s, *restrict o3r = o2r + s, *restrict o3i = o2i + s;
#pragma clang loop vectorize(enable) interleave(enable)
				for (int q = 0; q < s; q++) {
					float t0r = ar[q] + cr[q], t0i = ai[q] + ci[q], t1r = ar[q] - cr[q], t1i = ai[q] - ci[q];
					float t2r = br[q] + dr[q], t2i = bi[q] + di[q], t3r = bi[q] - di[q], t3i = dr[q] - br[q];      // -i (b - d)
					o0r[q] = t0r + t2r; o0i[q] = t0i + t2i;
					float ur = t1r + t3r, ui = t1i + t3i, vr = t0r - t2r, vi = t0i - t2i, zr = t1r - t3r, zi = t1i - t3i;
					o1r[q] = ur * w1r - ui * w1i; o1i[q] = ur * w1i + ui * w1r;
					o2r[q] = vr * w2r - vi * w2i; o2i[q] = vr * w2i + vi * w2r;
					o3r[q] = zr * w3r - zi * w3i; o3i[q] = zr * w3i + zi * w3r;
				}
			}
			n = m; s *= 4;
		} else {
			int m = n / 2;
			for (int p = 0; p < m; p++) {
				float wr = f->wr[p * s], wi = f->wi[p * s];
				for (int q = 0; q < s; q++) {
					float ar = xr[s * p + q], ai = xi[s * p + q], br = xr[s * (p + m) + q], bi = xi[s * (p + m) + q];
					yr[s * 2 * p + q] = ar + br; yi[s * 2 * p + q] = ai + bi;
					float ur = ar - br, ui = ai - bi;
					yr[s * (2 * p + 1) + q] = ur * wr - ui * wi; yi[s * (2 * p + 1) + q] = ur * wi + ui * wr;
				}
			}
			n = m; s *= 2;
		}
		float *t = xr; xr = yr; yr = t; t = xi; xi = yi; yi = t;
	}
	(void)N; *pr = xr; *pi = xi;
}

void fft_fwd(Fft *f, const float *x, float *re, float *im) {
	int h = f->h; float *zr = f->a, *zi = f->b;
	for (int i = 0; i < h; i++) { zr[i] = x[2 * i]; zi[i] = x[2 * i + 1]; }
	cfft(f, &zr, &zi);
	re[0] = zr[0] + zi[0]; im[0] = 0; re[h] = zr[0] - zi[0]; im[h] = 0;
	int k0 = 1; const V4 H = SP(0.5f);
	for (; k0 + 4 <= h; k0 += 4) {
		V4 ar = LD(zr + k0), ai = LD(zi + k0), br = REV(LD(zr + h - k0 - 3)), bi = -REV(LD(zi + h - k0 - 3)), er = H * (ar + br), ei = H * (ai + bi), u = H * (ai - bi), v = -H * (ar - br), c = LD(f->tr + k0), d = LD(f->ti + k0);
		ST(re + k0, er + u * c - v * d); ST(im + k0, ei + u * d + v * c);
	}
	for (int k = k0; k < h; k++) {
		float ar = zr[k], ai = zi[k], br = zr[h - k], bi = -zi[h - k];
		float er = 0.5f * (ar + br), ei = 0.5f * (ai + bi), or_ = 0.5f * (ai - bi), oi = -0.5f * (ar - br);
		re[k] = er + or_ * f->tr[k] - oi * f->ti[k]; im[k] = ei + or_ * f->ti[k] + oi * f->tr[k];
	}
}

void fft_inv(Fft *f, const float *re, const float *im, float *x) {
	int h = f->h; float *zr = f->a, *zi = f->b; float g = 1.0f / f->n;
	int k0 = 0; const V4 G = SP(g);
	for (; k0 + 4 <= h; k0 += 4) {                // (conjugated in and out: the forward one used backwards)
		V4 ar = LD(re + k0), ai = LD(im + k0), br = REV(LD(re + h - k0 - 3)), bi = -REV(LD(im + h - k0 - 3)), er = ar + br, ei = ai + bi, dr = ar - br, di = ai - bi, wr = LD(f->tr + k0), wi = -LD(f->ti + k0), u = dr * wr - di * wi, v = dr * wi + di * wr;
		ST(zr + k0, (er - v) * G); ST(zi + k0, -(ei + u) * G);
	}
	for (int k = k0; k < h; k++) {
		float ar = re[k], ai = im[k], br = re[h - k], bi = -im[h - k];
		float er = ar + br, ei = ai + bi, dr = ar - br, di = ai - bi;
		float wr = f->tr[k], wi = -f->ti[k];
		float or_ = dr * wr - di * wi, oi = dr * wi + di * wr;
		zr[k] = (er - oi) * g; zi[k] = -(ei + or_) * g;
	}
	cfft(f, &zr, &zi);
	for (int i = 0; i < h; i++) { x[2 * i] = zr[i]; x[2 * i + 1] = -zi[i]; }
}

void curve_mul(float *mag, int bins, int n, const CurvePt *p, int np) {
	int j = 0;
	for (int k = 0; k < bins; k++) {
		float hz = (float)k * SR / n; if (hz < 1) hz = 1;
		while (j < np - 1 && hz > p[j + 1].hz) j++;
		float db;
		if (hz <= p[0].hz) db = p[0].db;
		else if (j >= np - 1) db = p[np - 1].db;
		else db = p[j].db + (p[j + 1].db - p[j].db) * (log2f(hz / p[j].hz) / log2f(p[j + 1].hz / p[j].hz));
		mag[k] *= dbg(db);
	}
}

void butter_mul(float *mag, int bins, int n, float hz, int order, int high) {
	for (int k = 0; k < bins; k++) {
		float f = (float)k * SR / n; if (f < 1e-3f) f = 1e-3f;
		float r = high ? hz / f : f / hz;
		mag[k] /= sqrtf(1.0f + powf(r > 1e4f ? 1e4f : r, 2.0f * order));
	}
}

// -- FIR by FFT --------------------------------------------------------------------------------------------------
void firspec_make(FirSpec *s, const float *mag, int big) {
	Fft *B = fft_get(big), *F = fft_get(2 * BLOCK);
	float *im = calloc(big / 2 + 1, sizeof(float)), *x = malloc(sizeof(float) * big), *h = calloc(2 * BLOCK, sizeof(float));
	fft_inv(B, mag, im, x);
	for (int i = 0; i <= 2 * FIR_LAT; i++) {       // the middle of it, its ends let down softly
		int k = i - FIR_LAT;
		int far = (k < 0 ? -k : k) - FIR_LAT / 2;
		float w = far <= 0 ? 1.0f : 0.5f + 0.5f * cosf((float)(TAU / 2) * far / (FIR_LAT / 2 + 1));
		h[i] = x[(k + big) % big] * w;
	}
	s->re = malloc(sizeof(float) * (BLOCK + 1)); s->im = malloc(sizeof(float) * (BLOCK + 1));
	fft_fwd(F, h, s->re, s->im);
	free(im); free(x); free(h);
}
void firspec_free(FirSpec *s) { free(s->re); free(s->im); s->re = s->im = 0; }

void fir_run(Fir *f, const FirSpec *s, const float *in, float *out) {
	static _Thread_local float x[2 * BLOCK], re[BLOCK + 1], im[BLOCK + 1];
	Fft *F = fft_get(2 * BLOCK);
	memcpy(x, f->prev, sizeof f->prev); memcpy(x + BLOCK, in, sizeof(float) * BLOCK);
	memcpy(f->prev, in, sizeof f->prev);
	fft_fwd(F, x, re, im);
	for (int k = 0; k <= BLOCK; k++) { float a = re[k], b = im[k]; re[k] = a * s->re[k] - b * s->im[k]; im[k] = a * s->im[k] + b * s->re[k]; }
	fft_inv(F, re, im, x);
	memcpy(out, x + BLOCK, sizeof(float) * BLOCK);
}

// -- Butterworths --------------------------------------------------------------------------------------------------
int butter_design(Biq *q, float hz, int order, int high) {
	int ns = 0; if (hz > 23000) hz = 23000; if (hz < 1) hz = 1;
	double w = tan(TAU / 2 * hz / SR);
	for (int i = 0; i < order / 2; i++) {
		double Q = 1.0 / (2.0 * sin(TAU / 4 * (2 * i + 1) / order)), k = w, n = 1.0 / (1 + k / Q + k * k);
		Biq *b = q + ns++;
		if (high) { b->b0 = n; b->b1 = -2 * n; b->b2 = n; } else { b->b0 = k * k * n; b->b1 = 2 * k * k * n; b->b2 = k * k * n; }
		b->a1 = 2 * (k * k - 1) * n; b->a2 = (1 - k / Q + k * k) * n;
	}
	if (order & 1) {
		double n = 1.0 / (1 + w); Biq *b = q + ns++;
		if (high) { b->b0 = n; b->b1 = -n; } else { b->b0 = w * n; b->b1 = w * n; }
		b->b2 = 0; b->a1 = (w - 1) * n; b->a2 = 0;
	}
	return ns;
}
void biq_run(const Biq *q, BiqS *s, float *x, int n) {
	double z1 = s->z1, z2 = s->z2, b0 = q->b0, b1 = q->b1, b2 = q->b2, a1 = q->a1, a2 = q->a2;
	for (int i = 0; i < n; i++) {
		double in = x[i], y = b0 * in + z1;
		z1 = b1 * in - a1 * y + z2; z2 = b2 * in - a2 * y; x[i] = (float)y;
	}
	s->z1 = fabs(z1) < 1e-30 ? 0 : z1; s->z2 = fabs(z2) < 1e-30 ? 0 : z2;
}
typedef double D2 __attribute__((vector_size(16)));
void biq_run2(const Biq *q, BiqS *a, BiqS *b, float *restrict x, float *restrict y, int n) {      // the same for two at once
	D2 z1 = {a->z1, b->z1}, z2 = {a->z2, b->z2}, b0 = {q->b0, q->b0}, b1 = {q->b1, q->b1}, b2 = {q->b2, q->b2}, a1 = {q->a1, q->a1}, a2 = {q->a2, q->a2};
	for (int i = 0; i < n; i++) { D2 in = {x[i], y[i]}, o = b0 * in + z1; z1 = b1 * in - a1 * o + z2; z2 = b2 * in - a2 * o; x[i] = (float)o[0]; y[i] = (float)o[1]; }
	a->z1 = fabs(z1[0]) < 1e-30 ? 0 : z1[0]; b->z1 = fabs(z1[1]) < 1e-30 ? 0 : z1[1]; a->z2 = fabs(z2[0]) < 1e-30 ? 0 : z2[0]; b->z2 = fabs(z2[1]) < 1e-30 ? 0 : z2[1];
}
void shelf_design(Biq *q, float hz, float db) {                 // (the cookbook's, slope 1 and a bit)
	double A = pow(10, db / 40), w = TAU * hz / SR, c = cos(w), S = 1.0, al = sin(w) / 2 * sqrt((A + 1 / A) * (1 / S - 1) + 2), r = 2 * sqrt(A) * al;
	double a0 = (A + 1) + (A - 1) * c + r;
	q->b0 = A * ((A + 1) - (A - 1) * c + r) / a0; q->b1 = 2 * A * ((A - 1) - (A + 1) * c) / a0; q->b2 = A * ((A + 1) - (A - 1) * c - r) / a0;
	q->a1 = -2 * ((A - 1) + (A + 1) * c) / a0; q->a2 = ((A + 1) + (A - 1) * c - r) / a0;
}

// -- drive -----------------------------------------------------------------------------------------------------------
// Two half-band filters up and two down: 47 taps for the first doubling, 15 for the second.
static float hb1[12], hb2[4]; static int hb_ok;
static void hb_init(void) {
	if (hb_ok) return;
	double s1 = 0, s2 = 0;
	for (int i = 0; i < 12; i++) { int k = 2 * i + 1; double w = 0.42 + 0.5 * cos(TAU / 2 * k / 24.0) + 0.08 * cos(TAU * k / 24.0); hb1[i] = sin(TAU / 4 * k) / (TAU / 2 * k) * w; s1 += 2 * hb1[i]; }
	for (int i = 0; i < 4; i++) { int k = 2 * i + 1; double w = 0.42 + 0.5 * cos(TAU / 2 * k / 8.0) + 0.08 * cos(TAU * k / 8.0); hb2[i] = sin(TAU / 4 * k) / (TAU / 2 * k) * w; s2 += 2 * hb2[i]; }
	for (int i = 0; i < 12; i++) hb1[i] *= 0.5 / s1;
	for (int i = 0; i < 4; i++) hb2[i] *= 0.5 / s2;
	hb_ok = 1;
}
#define DN 256
// (every filter a tap at a time over the whole piece, on plain runs of floats: that is what the compiler makes quick)
static void split2(const float *restrict x, float *restrict e, float *restrict o, int n) { for (int i = 0; i < n; i++) { e[i] = x[2 * i]; o[i] = x[2 * i + 1]; } }
static void taps(float *restrict y, const float *restrict up, const float *restrict down, const float *restrict h, int nh, float g, int n) {      // y += g h[k] (up[i + k] + down[i - k])
	for (int k = 0; k + 4 <= nh; k += 4) {
		float h0 = h[k] * g, h1 = h[k + 1] * g, h2 = h[k + 2] * g, h3 = h[k + 3] * g; const float *restrict u = up + k, *restrict d = down - k - 3;
		for (int i = 0; i < n; i++) y[i] += h0 * (u[i] + d[i + 3]) + h1 * (u[i + 1] + d[i + 2]) + h2 * (u[i + 2] + d[i + 1]) + h3 * (u[i + 3] + d[i]);
	}
}
void drive_run(Drive *d, const float *in, float *out, int n, float pre, float g, float bias) {
	hb_init();
	float tb = tanhf(bias), z = pre * g;
	float a[24 + DN], b[8 + 2 * DN], e[14 + 4 * DN], c[46 + 2 * DN], t[2 * DN], ev[2 * DN + 32], od[2 * DN + 32];
	for (int at = 0; at < n; at += DN) {
		int m = n - at < DN ? n - at : DN, m2 = 2 * m;
		// up by two: the even ones are the input late by 12, the odd ones the filter's
		memcpy(a, d->u1, 24 * sizeof(float)); for (int i = 0; i < m; i++) a[24 + i] = in[at + i] * z;
		memset(t, 0, sizeof(float) * m); taps(t, a + 13, a + 12, hb1, 12, 2, m);
		memcpy(b, d->u2, 8 * sizeof(float)); for (int i = 0; i < m; i++) { b[8 + 2 * i] = a[12 + i]; b[9 + 2 * i] = t[i]; }
		memcpy(d->u1, a + m, 24 * sizeof(float));
		// and by two again, through the curve
		memset(t, 0, sizeof(float) * m2); taps(t, b + 5, b + 4, hb2, 4, 2, m2);
		memcpy(e, d->d2, 14 * sizeof(float));
		for (int i = 0; i < m2; i++) { e[14 + 2 * i] = b[4 + i]; e[15 + 2 * i] = t[i]; }
		for (int i = 0; i < 2 * m2; i++) e[14 + i] = ftanh(e[14 + i] + bias) - tb;
		memcpy(d->u2, b + m2, 8 * sizeof(float));
		// down
		split2(e, ev, od, m2 + 7); memcpy(c, d->d1, 46 * sizeof(float)); { float *y = c + 46; for (int i = 0; i < m2; i++) y[i] = 0.5f * od[i + 3]; taps(y, ev + 4, ev + 3, hb2, 4, 1, m2); }
		memmove(d->d2, e + 2 * m2, 14 * sizeof(float));
		split2(c, ev, od, m + 23); { float *y = out + at; for (int i = 0; i < m; i++) y[i] = 0.5f * od[i + 11]; taps(y, ev + 12, ev + 11, hb1, 12, 1, m); }
		memmove(d->d1, c + m2, 46 * sizeof(float));
	}
	double x1 = d->dc_x, y1 = d->dc_y;            // the bias's own direct current out
	for (int i = 0; i < n; i++) { double x = out[i], y = x - x1 + 0.9995 * y1; x1 = x; y1 = y; out[i] = (float)y; }
	d->dc_x = x1; d->dc_y = y1;
}

#define CB (BLOCK / 2 + 8)                 // the room is worked out up to 12 kHz: it has next to nothing above
// -- reverb -----------------------------------------------------------------------------------------------------------
// shape 0: tools/music/synth.py's room (6.9 / secs, a soft start); else GARAGE's (its own decay and curve)
IR *ir_make(float secs, float bright, float dark, float pre, int seed, float shape) {
	int k = (int)(secs * SR * (shape ? 2.0f : 1.25f)), big = 1; while (big < k + 4096) big <<= 1;
	int keep = (int)(secs * SR * 1.02f), p = (int)(pre * SR); if (keep > k) keep = k;
	IR *ir = calloc(1, sizeof *ir); ir->parts = (keep + p + BLOCK - 1) / BLOCK;
	Fft *B = fft_get(big), *F = fft_get(2 * BLOCK);
	float *x = malloc(sizeof(float) * big), *re = malloc(sizeof(float) * (big / 2 + 1)), *im = malloc(sizeof(float) * (big / 2 + 1)), *mag = malloc(sizeof(float) * (big / 2 + 1));
	for (int i = 0; i <= big / 2; i++) mag[i] = 1;
	if (shape) { CurvePt c[] = {{20, -40}, {180, -8}, {400, 0}, {bright, 0}, {bright * 2, -14}, {24000, -40}}; curve_mul(mag, big / 2 + 1, big, c, 6); }
	else { CurvePt c[] = {{20, -40}, {dark, -6}, {dark * 2.2f, 0}, {bright, 0}, {bright * 2, -12}, {24000, -40}}; curve_mul(mag, big / 2 + 1, big, c, 6); }
	float rate = shape ? 5.5f / secs : 6.9f / secs;
	for (int ch = 0; ch < 2; ch++) {
		white(x, k, seed * 100 + ch);
		int soft = shape ? (int)(0.006f * SR) : (int)(0.004f * SR);
		for (int i = 0; i < k; i++) x[i] *= fexp(-rate * i / SR) * (i < soft ? (shape ? 0 : (float)i / soft) : 1);
		memset(x + k, 0, sizeof(float) * (big - k));
		if (shape) { double e = 0; for (int i = 0; i < k; i++) e += x[i] * x[i]; float g = 1 / sqrt(e); for (int i = 0; i < k; i++) x[i] *= g; }
		fft_fwd(B, x, re, im);
		for (int i = 0; i <= big / 2; i++) { re[i] *= mag[i]; im[i] *= mag[i]; }
		fft_inv(B, re, im, x);
		if (!shape) { double e = 0; for (int i = 0; i < k; i++) e += x[i] * x[i]; float g = 1 / sqrt(e); for (int i = 0; i < k; i++) x[i] *= g; }
		for (int i = 0; i < 480 && i < keep; i++) x[keep - 1 - i] *= i / 480.0f;
		ir->re[ch] = malloc(sizeof(float) * CB * ir->parts); ir->im[ch] = malloc(sizeof(float) * CB * ir->parts);
		float y[2 * BLOCK], yr[BLOCK + 1], yi[BLOCK + 1];
		for (int q = 0; q < ir->parts; q++) {
			memset(y, 0, sizeof y);
			for (int i = 0; i < BLOCK; i++) { int j = q * BLOCK + i - p; if (j >= 0 && j < keep) y[i] = x[j]; }
			fft_fwd(F, y, yr, yi); for (int i = CB - 64; i < CB; i++) { float g = (CB - i) / 64.0f; yr[i] *= g; yi[i] *= g; } memcpy(ir->re[ch] + q * CB, yr, sizeof(float) * CB); memcpy(ir->im[ch] + q * CB, yi, sizeof(float) * CB);
		}
	}
	free(x); free(re); free(im); free(mag);
	return ir;
}
void ir_free(IR *ir) { if (!ir) return; for (int c = 0; c < 2; c++) { free(ir->re[c]); free(ir->im[c]); } free(ir); }

void conv_init(Conv *c, int parts) {
	memset(c, 0, sizeof *c); c->parts = parts;
	for (int k = 0; k < 2; k++) { c->hre[k] = calloc((size_t)parts * CB, sizeof(float)); c->him[k] = calloc((size_t)parts * CB, sizeof(float)); }
}
void conv_free(Conv *c) { for (int k = 0; k < 2; k++) { free(c->hre[k]); free(c->him[k]); c->hre[k] = c->him[k] = 0; } }

void conv_run(Conv *c, const IR *ir, const float *inl, const float *inr, float *addl, float *addr) {
	static _Thread_local float x[2 * BLOCK], sr[BLOCK + 1], si[BLOCK + 1];
	Fft *F = fft_get(2 * BLOCK);
	for (int ch = 0; ch < 2; ch++) {
		const float *in = ch ? inr : inl; float *add = ch ? addr : addl;
		memcpy(x, c->prev[ch], sizeof c->prev[ch]); memcpy(x + BLOCK, in, sizeof(float) * BLOCK); memcpy(c->prev[ch], in, sizeof c->prev[ch]);
		fft_fwd(F, x, sr, si); memcpy(c->hre[ch] + (size_t)c->at * CB, sr, sizeof(float) * CB); memcpy(c->him[ch] + (size_t)c->at * CB, si, sizeof(float) * CB);
		memset(sr, 0, sizeof sr); memset(si, 0, sizeof si);
		for (int q = 0; q < c->parts; q++) {
			int s = c->at - q; if (s < 0) s += c->parts;
			const float *restrict ar = c->hre[ch] + (size_t)s * CB, *restrict ai = c->him[ch] + (size_t)s * CB;
			const float *restrict br = ir->re[ch] + (size_t)q * CB, *restrict bi = ir->im[ch] + (size_t)q * CB;
			float *restrict or_ = sr, *restrict oi = si;
			for (int k = 0; k < CB; k++) { or_[k] += ar[k] * br[k] - ai[k] * bi[k]; oi[k] += ar[k] * bi[k] + ai[k] * br[k]; }
		}
		fft_inv(F, sr, si, x);
		for (int i = 0; i < BLOCK; i++) add[i] += x[BLOCK + i];
	}
	c->at = (c->at + 1) % c->parts;
}

// -- limiter -------------------------------------------------------------------------------------------------------------
// As synth.py's: the peak of every millisecond, the least gain of 12 ms either side, smoothed by a bell as long.
static float hann[2 * LIM_W + 1]; static int hann_ok;
void lim_init(Lim *l) {
	memset(l, 0, sizeof *l); for (int i = 0; i < 4 * LIM_W + 8; i++) l->g[i] = 1; l->last = 1;
	if (!hann_ok) { float s = 0; for (int i = 0; i <= 2 * LIM_W; i++) s += hann[i] = 0.5f - 0.5f * cosf((float)TAU * (i + 1) / (2 * LIM_W + 2)); for (int i = 0; i <= 2 * LIM_W; i++) hann[i] /= s; hann_ok = 1; }
}
void lim_run(Lim *l, float *x, float *y, int n, float ceil_) {
	const int G = 4 * LIM_W + 1;                  // gains kept: the newest last
	float *ch[2] = {x, y};
	for (int at = 0; at < n; at += LIM_B) {
		float pk = 0;
		for (int i = 0; i < LIM_B; i++) { float a = fabsf(x[at + i]), b = fabsf(y[at + i]); a = a > b ? a : b; pk = a > pk ? a : pk; }
		memmove(l->g, l->g + 1, sizeof(float) * (G - 1)); l->g[G - 1] = pk > ceil_ ? ceil_ / pk : 1.0f;
		float s = 0;
		for (int i = 0; i <= 2 * LIM_W; i++) { float m = 1; for (int j = 0; j <= 2 * LIM_W; j++) m = l->g[i + j] < m ? l->g[i + j] : m; s += m * hann[i]; }
		// the gain now worked out is of the millisecond 2*LIM_W back: from the one before to it over that one
		for (int c = 0; c < 2; c++) {
			float *h = l->hist[c], *z = ch[c] + at, t[LIM_B];
			for (int i = 0; i < LIM_B; i++) {
				float g = l->last + (s - l->last) * (i + 0.5f) / LIM_B, v = h[i] * g, lim = ceil_ * 1.02f;
				t[i] = v > lim ? lim : v < -lim ? -lim : v;
			}
			memmove(h, h + LIM_B, sizeof(float) * (LIM_LAT - LIM_B)); memcpy(h + LIM_LAT - LIM_B, z, sizeof t); memcpy(z, t, sizeof t);
		}
		l->last = s;
	}
}

// -- loudness (BS.1770) ------------------------------------------------------------------------------------------------------
void lufs_init(Lufs *l) {
	memset(l, 0, sizeof *l);
	l->a = (Biq){1.53512485958697f, -2.69169618940638f, 1.19839281085285f, -1.69065929318241f, 0.73248077421585f};
	l->b = (Biq){1.0f, -2.0f, 1.0f, -1.99004745483398f, 0.99007225036621f};
}
void lufs_add(Lufs *l, const float *x, const float *y, int n) {
	float t[2][BLOCK];
	for (int at = 0; at < n; at += BLOCK) {
		int m = n - at < BLOCK ? n - at : BLOCK;
		memcpy(t[0], x + at, sizeof(float) * m); memcpy(t[1], y + at, sizeof(float) * m);
		for (int c = 0; c < 2; c++) { biq_run(&l->a, &l->s[2 * c], t[c], m); biq_run(&l->b, &l->s[2 * c + 1], t[c], m); }
		for (int i = 0; i < m; i++) {
			l->acc += t[0][i] * t[0][i] + t[1][i] * t[1][i];
			if (++l->n == SR / 10) {
				if (l->nhop == l->cap) { l->cap = l->cap ? l->cap * 2 : 1024; l->hop = realloc(l->hop, sizeof(float) * l->cap); }
				l->hop[l->nhop++] = (float)(l->acc / l->n); l->acc = 0; l->n = 0;
			}
		}
	}
}
float lufs_get(const Lufs *l) {
	double s = 0; int k = 0;
	for (int pass = 0; pass < 2; pass++) {
		double th = pass ? s / k * 0.1 : pow(10, (-70 + 0.691) / 10), t = 0; int c = 0;
		if (pass && !k) break;
		for (int i = 0; i + 4 <= l->nhop; i++) { double e = (l->hop[i] + l->hop[i + 1] + l->hop[i + 2] + l->hop[i + 3]) / 4.0; if (e > th) { t += e; c++; } }
		s = t; k = c;
	}
	return k ? (float)(-0.691 + 10 * log10(s / k)) : -99;
}
void lufs_free(Lufs *l) { free(l->hop); l->hop = 0; }
