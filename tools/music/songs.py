"""The songs: KOROBEINIKI (public domain), and since 1.5 two written for the game; melodies written out here by hand as (midi, length) with
the length in eighths (the unit of bar8), and the harmony of every bar.

A bar's harmony is one or two (chord, scale, low) split evenly over it: pitch classes, the
root first; low is what the basses and rhythm parts use (where the third is best left out)."""

import numpy as np

SR = 48000
C, Cs, D, Ds, E, F, Fs, G, Gs, A, As, B = range(12)
A_MIN, A_HARM = {A, B, C, D, E, F, G}, {A, B, C, D, E, F, Gs}
B_MIN, FS_MIN = {B, Cs, D, E, Fs, G, A}, {Fs, Gs, A, B, Cs, D, E}
G_MAJ, C_MAJ = {G, A, B, C, D, E, Fs}, {C, D, E, F, G, A, B}
D_DOR, E_MIN = {D, E, F, G, A, B, C}, {E, Fs, G, A, B, C, D}
A_MEL = {A, B, C, D, E, Fs, G, Gs}
AM, EM, DM, CM, GM, FM = (A, C, E), (E, Gs, B), (D, F, A), (C, E, G), (G, B, D), (F, A, C)
EMIN, BMAJ, DMJ, D7, BM, AMAJ, GMAJ, FSMAJ, G7 = (E, G, B), (B, Ds, Fs), (D, Fs, A), (D, Fs, A), (B, D, Fs), (A, Cs, E), (G, B, D), (Fs, As, Cs), (G, B, D)


def one(chord, scale, low=None):
    return [(chord, scale, low or chord)]


def two(c1, c2, scale, s2=None):
    return [(c1, scale, c1), (c2, s2 or scale, c2)]


def smooth(n):
    """The nearest number to n with no prime factor over 11."""
    def ok(k):
        for p in (2, 3, 5, 7, 11):
            while k % p == 0:
                k //= p
        return k == 1
    return next(n + d for q in range(n) for d in (q, -q) if ok(n + d))


class Song:
    def __init__(self, name, title, bpm, bar8, mel, bars, meter=44, passes=2, chug=None, kicks=None, snares=None, about=""):
        self.name, self.title, self.bpm, self.bar8, self.mel, self.bars = name, title, bpm, bar8, mel, bars
        self.meter, self.passes, self.about = meter, passes, about
        self.e8 = smooth(int(np.floor(SR * 30.0 / bpm + 0.5)))       # the tempo to within 1 %, so the FFTs are quick
        self.nbars = len(bars)
        self.n = passes * self.nbars * bar8 * self.e8
        # the garage arrangement's riff and drums
        self.chug = chug or ([1, 0, 1, 1, 0, 1, 1, 1] if bar8 == 8 else [1, 0, 1, 1, 1, 1] if meter == 34 else [1, 1, 1, 1, 1, 1])
        self.kicks = kicks or ([0, 3, 4] if bar8 == 8 else [0, 3] if meter == 34 else [0, 2, 3])
        self.snares = snares or ([2, 6] if bar8 == 8 else [2, 4] if meter == 34 else [3])
        self.roots = [bass_note(h[0][2][0]) for h in bars]
        tot = sum(l for _, l in mel)
        assert abs(tot - self.nbars * bar8) < 1e-9, (name, tot, self.nbars * bar8)

    def once(self):
        """The same song gone through once: what the added parts play (and then again)."""
        import copy
        o = copy.copy(self)
        o.passes = 1
        o.n = self.n // self.passes
        return o

    def harmony(self, bar, frac):
        h = self.bars[bar % self.nbars]
        return h[min(len(h) - 1, int(frac * len(h) + 1e-9))]

    def slots(self):
        for p in range(self.passes):
            for b in range(self.nbars):
                yield p, b, (p * self.nbars + b) * self.bar8 * self.e8


def bass_note(pc):
    """The bass's note of a pitch class: B1 to A#2 (35..46)."""
    return 36 + pc if pc < 11 else 35


SONGS = [
    Song("korobeiniki", "KOROBEINIKI", 138, 8, [
        (76, 2), (71, 1), (72, 1), (74, 2), (72, 1), (71, 1), (69, 2), (69, 1), (72, 1), (76, 2), (74, 1), (72, 1),
        (71, 3), (72, 1), (74, 2), (76, 2), (72, 2), (69, 2), (69, 4),
        (0, 1), (74, 2), (77, 1), (81, 2), (79, 1), (77, 1), (76, 3), (72, 1), (76, 2), (74, 1), (72, 1),
        (71, 2), (71, 1), (72, 1), (74, 2), (76, 2), (72, 2), (69, 2), (69, 4)],
        [one(EM, A_HARM), one(AM, A_MIN), one(EM, A_HARM), one(AM, A_MIN), one(DM, A_MIN), one(CM, A_MIN), one(EM, A_HARM), one(AM, A_MIN)],
        about="Russian folk song, 19th century; words by N. Nekrasov, 1861"),
]
# KOROBEINIKI keeps the roots its riff always had (an octave here or there)
for s, r in zip(SONGS[:1], ([40, 45, 40, 45, 38, 36, 40, 45],)):
    assert len(r) == s.nbars and all(a % 12 == h[0][2][0] for a, h in zip(r, s.bars)), s.name
    s.roots = r
BY_NAME = {s.name: s for s in SONGS}
