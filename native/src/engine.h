// A song in a style, as sound: a deck renders its four stems ahead of time, block by block. No threads here (player.c has them).
#ifndef BK_ENGINE_H
#define BK_ENGINE_H
#include "style.h"

#define STEMS 4
#define POST_LAT (FIR_LAT + DRIVE_LAT + LIM_LAT)      // every stem's way out: the body's curve and drive, the limiter

// -- notes, each rendered whole once and kept --------------------------------------------------------------------------------
typedef struct Note { uint32_t key[4]; struct Note *next, *lru_a, *lru_b; int n, pre, refs; float scale; int16_t d[1]; } Note;
typedef struct { int voice; uint32_t id; CurvePt eq[MAX_CURVE]; int neq; float hp, lp; int tight; float *mag[20]; } Spec;       // a voice through a part's curves
typedef struct {
	const Voices *vs; Note *tab[4096]; Note lru; size_t bytes, cap; Arena ar; int made, hits; float *w; int wn;
} Bank;
void bank_init(Bank *b, const Voices *vs, size_t cap);
void bank_free(Bank *b);
Note *bank_note(Bank *b, Spec *s, float m, int len, float v, int variant);      // referenced: bank_drop when done
void bank_drop(Bank *b, Note *n);

// -- levels: what every part needs to sit where it should, measured once for a song in a style ----------------------------------
typedef struct { float pre[MAX_PARTS], post[MAX_PARTS], mel, low, bus, stem[STEMS], all; } Levels;      // dB

typedef struct { Note *n; int64_t at; float g; uint8_t lane, pan; } Play;
typedef struct Lane Lane;
typedef struct Deck Deck;
Deck *deck_new(Bank *b, const Song *s, const Style *st, const Levels *lv);
void deck_free(Deck *d);
void deck_seek(Deck *d, int64_t at);                       // the next block's first frame (of the song's endless time)
void deck_render(Deck *d, float *out[STEMS][2]);           // BLOCK frames of each
int deck_len(const Deck *d);
void deck_level(Deck *d, const Levels *lv);                // better ones: it goes over to them in a second or two
int deck_measure(Bank *b, const Song *s, const Style *st, Levels *lv, double secs, int (*tick)(void *), void *arg);     // tick: called often; not 0: give up (answers 0)
extern int engine_solo;                                    // (tests) only this part, 0: all
#endif
