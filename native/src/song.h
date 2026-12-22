// A song as the arranger sees it: bars with their harmony, the tune, and what else the file had. All positions in steps (sixteenths).
#ifndef BK_SONG_H
#define BK_SONG_H
#include "dsp.h"
uint32_t hash_bytes(const void *p, int n, uint32_t h);
typedef struct { uint16_t chord, scale; int8_t root, third, fifth, bass; } Harm;       // pitch classes; bass: where the file has the root (MIDI, 0: nowhere)
enum { M_SIMPLE, M_COMPOUND };
typedef struct { int at, steps; uint8_t kind, nh, sec, quiet; float dyn; Harm h[8]; } Bar;    // quiet: the file rests here
typedef struct { float pos, len, v; int8_t m; } SNote;
typedef struct {
	char title[96], maker[96];
	int nbars, nsteps, sections, verse68;
	Bar *bar;
	double *time;                      // nsteps + 1: where each step is, in frames
	double bpm;
	SNote *mel; int nmel;              // one voice, no overlaps
	SNote *bass; int nbass;            // the file's own, where it has one worth keeping (0: the theme plays its own)
	SNote *fig; int nfig;              // its own accompaniment (broken chords, a second voice)
	SNote *hits; int nhits;            // its drums: m 0 kick, 1 snare
	uint32_t hash;
	int own_drums;
	char info[512];                    // what was found, for a person
} Song;
Song *song_from_midi(const uint8_t *d, int n, const char *name, char *err);      // err: 160 chars; 0 if it is not one
void song_free(Song *s);
double song_frame(const Song *s, double step);
const Harm *song_harm(const Song *s, int bar, double frac);
int song_bar_at(const Song *s, double step);
#endif
