// The instruments and drums as text (audio/voices.txt): a formula each, worked out for a whole note at a time.
#ifndef BK_VOICE_H
#define BK_VOICE_H
#include "dsp.h"
#define MAX_CURVE 20
typedef struct Node Node;
typedef struct {
	char name[20];
	int drum;
	float tail;                    // s it rings past the held length (a drum: its whole length)
	float cut;                     // held no longer than this (s; 0: as long as asked)
	float fin;                     // s: a drum's fade at its end
	int soft;                      // a drum of sines: no step at its start
	CurvePt eq[MAX_CURVE]; int neq;   // its body: a curve on the whole part, not note by note
	char lets[6][12]; Node *let[6]; int nlet;
	Node *body;
	int hard;                      // its sound (not only its level) depends on v
	uint32_t hash;
} Voice;
typedef struct { Voice *v; int n, cap; char err[160]; } Voices;
typedef struct { float *mem; int size, at, high; } Arena;

int voices_parse(Voices *vs, const char *text, int len);      // 0, or the line that is wrong (err says how)
void voices_free(Voices *vs);
int voice_find(const Voices *vs, const char *name, int drum);
// Renders a note: held n frames, at midi pitch m, strength v 0..1. Answers its frames; *out is in the arena until the next.
int voice_note(const Voices *vs, int id, float m, int n, float v, int variant, Arena *A, float **out);
int parse_curve(const char **s, CurvePt *c, int max);         // hz:db,hz:db...
uint32_t hash_bytes(const void *p, int n, uint32_t h);
#endif
