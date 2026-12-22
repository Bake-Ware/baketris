// The styles as text (audio/styles.txt), and a song played in one: every part's notes.
#ifndef BK_STYLE_H
#define BK_STYLE_H
#include "song.h"
#include "voice.h"
enum { R_BASS, R_ARP, R_CHORD, R_DRONE, R_MEL, R_HARM, R_DRUM };
enum { W_VERSE = 1, W_CHORUS = 2, W_LATE = 4, W_68 = 8, W_44 = 16 };       // when a part plays
enum { K_TRIAD, K_POWER, K_SPREAD, K_OCT, K_TWO, K_RIFF };
#define MAX_PARTS 24
typedef struct {
	int stem, role, inst[2], ninst, mute, tune;     // tune: levelled as the tune
	char pat[4][28]; int npat; char p68[2][28]; int np68; char slow[2][28]; int nslow;
	float gain, pan, gate, strum, vel, late, jit; int oct, reg, kind, when, rep, grace, grid, runs, lo, own;
	float amp, drive, hp, lp, trem_d, trem_r, duck, duck_s, dbl, chorus, chorus_d, del, del_a, del_b, del_lp, verb, hall; int taps, cab;
	CurvePt eq[MAX_CURVE]; int neq;
} Part;
typedef struct { int v, slot, fill, intro, thin, ducks, firm; char pat[28], p68[28], slow[28]; float gain, pan; int kind; } Drum;     // kind: 0 other 1 kick 2 snare
typedef struct {
	char name[20]; uint32_t hash;
	float room[5], hall[5]; int gshape, has_hall; float swing, bus_drive, low, mel, dverb, ddrive; int balance;
	CurvePt bus_eq[MAX_CURVE]; int nbus_eq; int crash, crash2;
	Part part[MAX_PARTS]; int nparts; Drum drum[24]; int ndrums;
} Style;
typedef struct { Style *s; int n, cap; char err[160]; } Styles;
int styles_parse(Styles *st, const Voices *vs, const char *text, int len);
void styles_free(Styles *st);

typedef struct { int at, len; float m, v; int16_t inst; uint8_t lane, var; float g; } Ev;       // frames in the loop; g: a level, v a strength
typedef struct { Ev *e; int n, cap; } Evs;
typedef struct { int len; Evs part[MAX_PARTS + 1]; int *kick; int nkick; } Arr;                // the last part: the kit
Arr *arrange(const Song *s, const Style *st, const Voices *vs);
void arr_free(Arr *a, int nparts);
#endif
