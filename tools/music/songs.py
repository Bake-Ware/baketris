"""The songs: KOROBEINIKI (public domain), and since 1.5 those written for the game; melodies written out here by hand as (midi, length) with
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
D_MAJ, D_MIN, D_HARM = {D, E, Fs, G, A, B, Cs}, {D, E, F, G, A, As, C}, {D, E, F, G, A, As, Cs}
AM, EM, DM, CM, GM, FM = (A, C, E), (E, Gs, B), (D, F, A), (C, E, G), (G, B, D), (F, A, C)
EMIN, BMAJ, DMJ, D7, BM, AMAJ, GMAJ, FSMAJ, G7 = (E, G, B), (B, Ds, Fs), (D, Fs, A), (D, Fs, A), (B, D, Fs), (A, Cs, E), (G, B, D), (Fs, As, Cs), (G, B, D)
BB, GMIN, EMAJ = (As, D, F), (G, As, D), (E, Gs, B)
F_MAJ, G_HARM, F_HARM, BBMIN = {F, G, A, As, C, D, E}, {G, A, As, C, D, Ds, Fs}, {F, G, A, As, C, Cs, E}, (As, Cs, F)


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
    def __init__(self, name, title, bpm, bar8, mel, bars, meter=44, passes=2, chug=None, kicks=None, snares=None, about="",
                 sections=None, dyn=None, verse=None, rings=None):
        self.name, self.title, self.bpm, self.bar8, self.mel, self.bars = name, title, bpm, bar8, mel, bars
        self.meter, self.passes, self.about = meter, passes, about
        # a song with verses and choruses (1.5's): each bar's section (0 verse, 1 chorus), its loudness
        # (a factor on every note's strength), how GARAGE plays its verses, and where its chords ring
        self.sections, self.verse = sections, verse
        self.dyn = dyn or [1.0] * len(bars)
        self.rings = rings or [0]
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

    def sec(self, i):
        """The section of bar i of the loop: the song's own, or (as it always was) which half."""
        if self.sections:
            return self.sections[i % self.nbars]
        return 0 if i < self.passes * self.nbars / 2 else 1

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
    # Written for the game (1.5). A stadium anthem in the 1970s way: six-eight, stately; a verse that
    # climbs, led by keys; a big, plain chorus in long notes, and again higher; the harmony over it
    # (the lead layer) is the chorus's stacked guitars.
    Song("victory_lap", "VICTORY LAP", 96, 6, [
        # verse: four two-bar steps, each starting higher
        (62, 3), (64, 1), (66, 2), (69, 3), (66, 1), (64, 2),
        (67, 2), (69, 1), (71, 3), (73, 3), (71, 1), (69, 2),
        (71, 2), (73, 1), (74, 3), (76, 3), (74, 1), (71, 2),
        (79, 2), (78, 1), (76, 3), (76, 1), (78, 1), (79, 1), (81, 3),
        # chorus
        (74, 2), (76, 1), (79, 3), (78, 6), (76, 3), (73, 2), (76, 1), (74, 6),
        (74, 2), (76, 1), (79, 3), (81, 6), (79, 3), (78, 2), (76, 1), (74, 6),
        # the chorus again, higher, and down into the verse
        (79, 3), (81, 3), (78, 3), (74, 3), (76, 3), (79, 3), (81, 6),
        (78, 3), (79, 2), (81, 1), (83, 3), (81, 3), (79, 2), (78, 2), (76, 2), (74, 3), (73, 1), (71, 1), (69, 1)],
        [one(c, D_MAJ) for c in (DMJ, DMJ, GMAJ, AMAJ, BM, GMAJ, EMIN, AMAJ)]
        + [one(GMAJ, D_MAJ), one(DMJ, D_MAJ), one(AMAJ, D_MAJ), one(BM, D_MAJ), one(GMAJ, D_MAJ), one(DMJ, D_MAJ), two(EMIN, AMAJ, D_MAJ), one(DMJ, D_MAJ)]
        + [one(GMAJ, D_MAJ), one(DMJ, D_MAJ), one(EMIN, D_MAJ), one(AMAJ, D_MAJ), one(BM, D_MAJ), one(GMAJ, D_MAJ), one(AMAJ, D_MAJ), two(DMJ, AMAJ, D_MAJ)],
        meter=68, passes=1, kicks=[0], snares=[3], rings=[0, 3], chug=[0, 0, 0, 0, 0, 1],
        sections=[0] * 8 + [1] * 16, dyn=[0.72] * 8 + [0.95] * 8 + [1.0] * 8, verse="keys",
        about="written for the game, 2026"),
    # Written for the game (1.5). Slow and heavy: drowsy verses on a wobbling clean guitar and a
    # creeping bass, chords that sit a little wrong (a major E and A in D minor), then a thick,
    # loud, distorted chorus.
    Song("undertow", "UNDERTOW", 72, 8, [
        # verse
        (69, 4), (72, 2), (70, 2), (65, 6), (62, 2), (69, 2), (65, 2), (67, 2), (69, 2), (68, 6), (71, 2),
        (69, 4), (74, 2), (72, 2), (70, 4), (69, 2), (65, 2), (67, 3), (70, 1), (74, 4), (73, 6), (0, 2),
        # chorus
        (74, 2), (77, 6), (76, 2), (74, 2), (72, 4), (72, 2), (74, 2), (76, 4), (77, 8),
        (74, 2), (77, 4), (79, 2), (81, 6), (79, 2), (80, 4), (76, 4), (76, 2), (73, 2), (69, 4)],
        [one((D, F, A), D_MIN), one(BB, D_MIN), one((D, F, A), D_MIN), one(EMAJ, A_HARM), one((D, F, A), D_MIN), one(BB, D_MIN), one(GMIN, D_MIN), one(AMAJ, D_HARM)]
        + [one(BB, D_MIN), one(FM, D_MIN), one(CM, D_MIN), one((D, F, A), D_MIN), one(BB, D_MIN), one(FM, D_MIN), one(EMAJ, A_HARM), one(AMAJ, D_HARM)],
        passes=1, kicks=[0, 3], snares=[4], rings=[0, 4], chug=[1] * 8,
        sections=[0] * 8 + [1] * 8, dyn=[0.7] * 8 + [1.0] * 8, verse="wobble",
        about="written for the game, 2026"),
    # Written for the game (2.1), for PILLS. Quick and jaunty: a verse built on two taps of one note (take two) and a hop up the
    # chord that answers them, with a sour chord where the medicine is; a chorus that swings out wide over the changes and ends on the two taps.
    Song("take_two", "TAKE TWO", 132, 8, [
        # verse
        (72, 2), (72, 2), (0, 1), (69, 1), (72, 1), (74, 1), (77, 2), (74, 1), (69, 1), (74, 2), (0, 2),
        (70, 2), (70, 2), (0, 1), (67, 1), (70, 1), (74, 1), (76, 2), (72, 1), (67, 1), (70, 2), (0, 2),
        (69, 2), (69, 2), (0, 1), (72, 1), (77, 1), (79, 1), (81, 3), (78, 1), (74, 2), (72, 2),
        (70, 1), (74, 1), (79, 2), (76, 1), (77, 1), (76, 1), (72, 1), (77, 3), (0, 1), (69, 1), (70, 1), (71, 2),
        # again, and higher
        (72, 2), (72, 2), (0, 1), (69, 1), (72, 1), (77, 1), (81, 2), (77, 1), (74, 1), (69, 2), (0, 2),
        (70, 2), (70, 2), (0, 1), (74, 1), (79, 1), (81, 1), (82, 3), (77, 1), (73, 2), (70, 2),
        (81, 2), (72, 1), (77, 1), (81, 2), (79, 2), (78, 2), (69, 1), (74, 1), (78, 2), (81, 2),
        (79, 1), (77, 1), (74, 1), (71, 1), (72, 1), (74, 1), (76, 2), (77, 2), (0, 2), (72, 1), (69, 1), (70, 1), (72, 1),
        # chorus
        (74, 3), (77, 1), (82, 2), (81, 2), (79, 1), (77, 1), (72, 4), (0, 2),
        (72, 3), (76, 1), (81, 2), (79, 2), (77, 1), (76, 1), (69, 4), (0, 2),
        (74, 3), (77, 1), (82, 2), (84, 2), (81, 2), (77, 1), (72, 1), (77, 2), (0, 2),
        (79, 3), (77, 1), (74, 2), (71, 2), (72, 2), (76, 2), (79, 2), (76, 1), (77, 1),
        (74, 3), (77, 1), (82, 2), (81, 2), (79, 1), (77, 1), (72, 4), (0, 2),
        (73, 3), (76, 1), (81, 2), (79, 2), (77, 1), (76, 1), (74, 4), (0, 2),
        (82, 2), (79, 1), (74, 1), (82, 2), (81, 1), (79, 1), (81, 2), (77, 1), (72, 1), (78, 2), (81, 2),
        (79, 1), (77, 1), (74, 1), (70, 1), (67, 1), (72, 1), (76, 2), (77, 2), (77, 2), (0, 1), (69, 1), (70, 1), (71, 1)],
        [one(FM, F_MAJ), one(DM, F_MAJ), one(GMIN, F_MAJ), one(CM, F_MAJ), one(FM, F_MAJ), one(DMJ, G_HARM), two(GMIN, CM, F_MAJ), one(FM, F_MAJ),
         one(FM, F_MAJ), one(DM, F_MAJ), one(GMIN, F_MAJ), one(BBMIN, F_HARM), one(FM, F_MAJ), one(DMJ, G_HARM), two(GMAJ, CM, C_MAJ, F_MAJ), two(FM, CM, F_MAJ)]
        + [one(BB, F_MAJ), one(FM, F_MAJ), one(CM, F_MAJ), one(FM, F_MAJ), one(BB, F_MAJ), one(FM, F_MAJ), one(GMAJ, C_MAJ), one(CM, F_MAJ),
           one(BB, F_MAJ), one(FM, F_MAJ), one(AMAJ, D_HARM), one(DM, F_MAJ), one(GMIN, F_MAJ), two(FM, DMJ, F_MAJ, G_HARM), two(GMIN, CM, F_MAJ), two(FM, CM, F_MAJ)],
        passes=1, sections=[0] * 16 + [1] * 16, dyn=[0.85] * 16 + [1.0] * 16, verse="keys",
        about="written for the game, 2026"),
]
# KOROBEINIKI keeps the roots its riff always had (an octave here or there)
for s, r in zip(SONGS[:1], ([40, 45, 40, 45, 38, 36, 40, 45],)):
    assert len(r) == s.nbars and all(a % 12 == h[0][2][0] for a, h in zip(r, s.bars)), s.name
    s.roots = r
BY_NAME = {s.name: s for s in SONGS}
