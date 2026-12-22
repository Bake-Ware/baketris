// The music player: one thread renders ahead (or player_step does, where there are no threads), the sound card's reads.
// The game talks to it through three calls that mean the same as a Godot extension and as WebAssembly.
#ifndef BK_PLAYER_H
#define BK_PLAYER_H
#include <stdint.h>
enum {                                     // player_do(op, a, b)
	P_PLAY = 1,                        // song, style: from its start. Answers 1 if there is such a song
	P_CROSS,                           // style, at once: into it at the same place, on a bar line or as soon as it is ready
	P_STOP, P_PAUSE,                   // pause: a = 1 or 0
	P_WANT,                            // how many added parts the game's energy asks for (0..3)
	P_POS, P_LEN, P_LOOPS, P_BAR, P_TO_BAR, P_BAR_LEN, P_SINCE_BEAT, P_BEAT_LEN,      // seconds, but loops and bar
	P_PLAYING, P_SONG, P_STYLE, P_NEXT, P_LAYERS, P_WAITING,       // what plays; next: the style on its way (-1: none); layers: a bit each; waiting: a song asked for and not heard yet
	P_MISSED, P_USED, P_LOAD,          // (tests) times the thread was late; bytes of notes kept; rendering time over playing time
	P_FORGET,                          // song: let go of it
	P_BARS, P_STYLES, P_SECS,          // song: its bars; how many styles; song: its length, s
	P_GAIN,                            // stem: its level now
	P_SEEK,                            // (tests, tours) seconds into the song, for the next P_PLAY
};
enum {                                     // player_put(op, bytes): 1 or an id if it is good, else 0 or less (get P_ERROR says why)
	P_VOICES = 1, P_STYLESHEET, P_LEVELS, P_MIDI, P_FIND_STYLE,
};
enum { P_ERROR = 1, P_NEW_LEVELS, P_INFO };       // player_get(op, a)
int player_start(int threaded);                             // -1: it never plays, only answers
void player_end(void);
double player_do(int op, double a, double b);
int player_put(int op, const uint8_t *d, int n);
int player_get(int op, int a, uint8_t *out, int max);      // answers how many bytes there are
void player_mix(float *lr, int frames);                    // 48 kHz stereo; never waits
int player_measure(int song, int style, uint8_t *out);     // these five: only as WebAssembly
int player_due(void);
int player_guessed(void);
double player_at(void);
void player_tell(int song, int heard, int style, int wish, double pos, int loops, int bar, int layers);
int player_step(void);                                     // some rendering; 0 when there is none to do
#ifdef BK_ENGINE_H
#define LEV_BYTES (12 + 2 * (2 * MAX_PARTS + 4 + STEMS))
int lev_find(const uint8_t *table, int n, uint32_t song, uint32_t style, Levels *l);
void lev_pack(uint8_t *o, uint32_t song, uint32_t style, const Levels *l);
#endif
#endif
