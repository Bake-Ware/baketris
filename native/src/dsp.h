// The music player's signal processing: no allocation but in the _new/_init functions, no libraries but libc's maths.
#ifndef BK_DSP_H
#define BK_DSP_H
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#define SR 48000
#define BLOCK 4096                 // the renderer works in blocks of this many frames
#define TAU 6.283185307179586

typedef struct { float hz, db; } CurvePt;

static inline float fsin1(float x) {              // sin(2 pi x), any x that float holds well; error under 2e-6
	x -= floorf(x + 0.5f);                        // -.5 .. .5
	float a = fabsf(x);
	a = a > 0.25f ? 0.5f - a : a;                 // 0 .. .25
	float s = a * a;
	float y = a * (6.2831853f + s * (-41.341702f + s * (81.605249f + s * (-76.70586f + s * (42.0587f - s * 15.0946f)))));
	return x < 0 ? -y : y;
}
static inline float fexp2(float x) {              // 2^x
	x = x < -120.0f ? -120.0f : x > 120.0f ? 120.0f : x;
	float f = floorf(x);
	float r = x - f;
	float p = 1.0f + r * (0.69314718f + r * (0.24022651f + r * (0.05550411f + r * (0.00961813f + r * (0.00133336f + r * 0.00015403f)))));
	union { int32_t i; float f; } u;
	u.i = ((int32_t)f + 127) << 23;
	return p * u.f;
}
static inline float fexp(float x) { return fexp2(x * 1.44269504f); }
static inline float ftanh(float x) {
	x = x < -9.0f ? -9.0f : x > 9.0f ? 9.0f : x;
	float e = fexp2(x * 2.88539008f);
	return (e - 1.0f) / (e + 1.0f);
}
static inline float mtof(float m) { return 440.0f * powf(2.0f, (m - 69.0f) / 12.0f); }
static inline float dbg(float db) { return powf(10.0f, db / 20.0f); }

// -- FFT (real, a power of two) ----------------------------------------------------------------------------
typedef struct Fft Fft;
Fft *fft_get(int n);                              // made once and kept (not for the audio thread)
void fft_fwd(Fft *f, const float *x, float *re, float *im);     // n in, n/2+1 out
void fft_inv(Fft *f, const float *re, const float *im, float *x);

void curve_mul(float *mag, int bins, int n, const CurvePt *p, int np);      // a gain curve (log frequency, dB) into mag
void butter_mul(float *mag, int bins, int n, float hz, int order, int high);

// -- a zero-phase filter as a FIR by FFT: a block in, a block out, late by FIR_LAT frames --------------------
#define FIR_LAT 2048
typedef struct { float *re, *im; } FirSpec;      // n/2+1 of FFT 2*BLOCK
void firspec_make(FirSpec *s, const float *mag_big, int big);   // from a magnitude response on `big`/2+1 bins
void firspec_free(FirSpec *s);
typedef struct { float prev[BLOCK]; } Fir;
void fir_run(Fir *f, const FirSpec *s, const float *in, float *out);

// -- small filters -------------------------------------------------------------------------------------------
typedef struct { float b0, b1, b2, a1, a2; } Biq;
typedef struct { double z1, z2; } BiqS;
int butter_design(Biq *q, float hz, int order, int high);       // answers how many sections (order 1..4)
void biq_run(const Biq *q, BiqS *s, float *x, int n);
void biq_run2(const Biq *q, BiqS *a, BiqS *b, float *restrict x, float *restrict y, int n);
void shelf_design(Biq *q, float hz, float db);                  // a low shelf

// -- drive: tanh with a bias, four times oversampled ---------------------------------------------------------
#define DRIVE_LAT 27
typedef struct { float u1[64], u2[32], d2[64], d1[64]; double dc_x, dc_y; } Drive;
void drive_run(Drive *d, const float *in, float *out, int n, float pre, float g, float bias);

// -- reverb by convolution, stereo in and out, no delay of its own ---------------------------------------------
typedef struct { int parts; float *re[2], *im[2]; } IR;
IR *ir_make(float secs, float bright, float dark, float pre, int seed, float shape);
void ir_free(IR *ir);
typedef struct { int parts, at; float *hre[2], *him[2]; float prev[2][BLOCK]; } Conv;
void conv_init(Conv *c, int parts);
void conv_free(Conv *c);
void conv_run(Conv *c, const IR *ir, const float *inl, const float *inr, float *addl, float *addr);

// -- the limiter: looks ahead, steps of 64 frames ---------------------------------------------------------------------
#define LIM_B 64
#define LIM_W 9
#define LIM_LAT (LIM_B * 2 * LIM_W)
typedef struct { float hist[2][LIM_LAT + 8]; float g[4 * LIM_W + 8]; float last; } Lim;
void lim_init(Lim *l);
void lim_run(Lim *l, float *x, float *y, int n, float ceil_);   // n a multiple of LIM_B

// -- loudness ---------------------------------------------------------------------------------------------------
typedef struct { Biq a, b; BiqS s[4]; double acc; int n; float *hop; int nhop, cap; } Lufs;
void lufs_init(Lufs *l);
void lufs_add(Lufs *l, const float *x, const float *y, int n);
float lufs_get(const Lufs *l);
void lufs_free(Lufs *l);

uint32_t rng_next(uint32_t *s);
void white(float *x, int n, uint32_t seed);      // unit variance
void denormals_off(void);
#endif
