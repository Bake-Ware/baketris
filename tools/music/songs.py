"""The songs: melodies in the public domain, written out here by hand as (midi, length) with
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
    Song("mountain_king", "MOUNTAIN KING", 132, 8, [
        (71, 1), (73, 1), (74, 1), (76, 1), (78, 1), (74, 1), (78, 2), (77, 1), (73, 1), (77, 2), (76, 1), (72, 1), (76, 2),
        (71, 1), (73, 1), (74, 1), (76, 1), (78, 1), (74, 1), (78, 1), (83, 1), (81, 1), (78, 1), (74, 1), (78, 1), (81, 4),
        (66, 1), (68, 1), (69, 1), (71, 1), (73, 1), (69, 1), (73, 2), (72, 1), (68, 1), (72, 2), (71, 1), (67, 1), (71, 2),
        (66, 1), (68, 1), (69, 1), (71, 1), (73, 1), (69, 1), (73, 1), (78, 1), (76, 1), (73, 1), (69, 1), (73, 1), (76, 4)],
        # Grieg's chromatic bars: the low parts keep to the riff's root (and fifth where the
        # melody leaves it alone), the lead to the melody's own two notes
        [one(BM, B_MIN), [((Cs, F), {Cs, F}, (Fs, Cs)), ((C, E), {C, E}, (Fs,))], one(BM, B_MIN), one(DMJ, B_MIN),
         one((Fs, A, Cs), FS_MIN), [((C, Gs), {C, Gs}, (Cs, Gs)), ((B, G), {B, G}, (Cs,))], one((Fs, A, Cs), FS_MIN), one(AMAJ, FS_MIN)],
        chug=[1] * 8, kicks=[0, 2, 4, 6], about="Edvard Grieg (d. 1907), Peer Gynt, 1875"),
    Song("minuet", "MINUET IN G", 138, 6, [
        (74, 2), (67, 1), (69, 1), (71, 1), (72, 1), (74, 2), (67, 2), (67, 2), (76, 2), (72, 1), (74, 1), (76, 1), (78, 1),
        (79, 2), (67, 2), (67, 2), (72, 2), (74, 1), (72, 1), (71, 1), (69, 1), (71, 2), (72, 1), (71, 1), (69, 1), (67, 1),
        (66, 2), (67, 1), (69, 1), (71, 1), (67, 1), (69, 6),
        (74, 2), (67, 1), (69, 1), (71, 1), (72, 1), (74, 2), (67, 2), (67, 2), (76, 2), (72, 1), (74, 1), (76, 1), (78, 1),
        (79, 2), (67, 2), (67, 2), (72, 2), (74, 1), (72, 1), (71, 1), (69, 1), (71, 2), (72, 1), (71, 1), (69, 1), (67, 1),
        (69, 2), (71, 1), (69, 1), (67, 1), (66, 1), (67, 6)],
        [one(c, G_MAJ) for c in (GM, GM, CM, GM, AM, GM, DMJ, DMJ, GM, GM, CM, GM, AM, GM, DMJ, GM)], meter=34,
        about="Christian Petzold (d. 1733), c. 1725"),
    Song("ode_to_joy", "ODE TO JOY", 126, 8, [
        (76, 2), (76, 2), (77, 2), (79, 2), (79, 2), (77, 2), (76, 2), (74, 2), (72, 2), (72, 2), (74, 2), (76, 2), (76, 3), (74, 1), (74, 4),
        (76, 2), (76, 2), (77, 2), (79, 2), (79, 2), (77, 2), (76, 2), (74, 2), (72, 2), (72, 2), (74, 2), (76, 2), (74, 3), (72, 1), (72, 4),
        (74, 2), (74, 2), (76, 2), (72, 2), (74, 2), (76, 1), (77, 1), (76, 2), (72, 2),
        (74, 2), (76, 1), (77, 1), (76, 2), (74, 2), (72, 2), (74, 2), (67, 4),
        (76, 2), (76, 2), (77, 2), (79, 2), (79, 2), (77, 2), (76, 2), (74, 2), (72, 2), (72, 2), (74, 2), (76, 2), (74, 3), (72, 1), (72, 4)],
        [one(c, C_MAJ) for c in (CM, GM, CM, GM, CM, GM, CM, CM, GM, CM, GM, GM, CM, GM, CM, CM)],
        about="Ludwig van Beethoven (d. 1827), Symphony No. 9, 1824"),
    Song("drunken_sailor", "DRUNKEN SAILOR", 152, 8, [
        (69, 2), (69, 1), (69, 1), (69, 2), (69, 1), (69, 1), (69, 2), (62, 2), (65, 2), (69, 2),
        (67, 2), (67, 1), (67, 1), (67, 2), (67, 1), (67, 1), (67, 2), (60, 2), (64, 2), (67, 2),
        (69, 2), (69, 1), (69, 1), (69, 2), (69, 1), (69, 1), (69, 2), (71, 2), (72, 2), (74, 2),
        (72, 2), (69, 2), (67, 2), (64, 2), (62, 4), (62, 4),
        (69, 4), (69, 4), (69, 2), (62, 2), (65, 2), (69, 2), (67, 4), (67, 4), (67, 2), (60, 2), (64, 2), (67, 2),
        (69, 4), (69, 4), (69, 2), (71, 2), (72, 2), (74, 2), (72, 2), (69, 2), (67, 2), (64, 2), (62, 4), (62, 4)],
        [one(c, D_DOR) for c in (DM, DM, CM, CM, DM, DM, CM, DM) * 2], passes=1, about="sea shanty, traditional, known by the 1830s"),
    Song("can_can", "CAN-CAN", 160, 8, [
        (72, 4), (74, 1), (77, 1), (76, 1), (74, 1), (79, 2), (79, 2), (79, 1), (81, 1), (76, 1), (77, 1),
        (74, 2), (74, 2), (74, 1), (77, 1), (76, 1), (74, 1), (72, 1), (84, 1), (83, 1), (81, 1), (79, 1), (77, 1), (76, 1), (74, 1),
        (72, 4), (74, 1), (77, 1), (76, 1), (74, 1), (79, 2), (79, 2), (79, 1), (81, 1), (76, 1), (77, 1),
        (74, 2), (74, 2), (74, 1), (77, 1), (76, 1), (74, 1), (72, 1), (79, 1), (74, 1), (76, 1), (72, 4)],
        [two(CM, G7, C_MAJ), one(CM, C_MAJ), one(G7, C_MAJ), two(CM, G7, C_MAJ)] + [two(CM, G7, C_MAJ), one(CM, C_MAJ), one(G7, C_MAJ), two(G7, CM, C_MAJ)],
        about="Jacques Offenbach (d. 1880), Infernal Galop from Orpheus in the Underworld, 1858"),
    Song("rondo", "RONDO ALLA TURCA", 132, 8, [
        (72, 4), (74, 1), (72, 1), (71, 1), (72, 1), (76, 4), (77, 1), (76, 1), (75, 1), (76, 1),
        (83, 1), (81, 1), (80, 1), (81, 1), (83, 1), (81, 1), (80, 1), (81, 1), (84, 4), (81, 2), (84, 2),
        (83, 2), (81, 2), (79, 2), (81, 2), (83, 2), (81, 2), (79, 2), (81, 2), (83, 2), (81, 2), (79, 2), (78, 2), (76, 4), (76, 2), (77, 2),
        (79, 2), (79, 2), (81, 1), (79, 1), (77, 1), (76, 1), (74, 4), (76, 2), (77, 2), (79, 2), (79, 2), (81, 1), (79, 1), (77, 1), (76, 1), (74, 4), (72, 2), (74, 2),
        (76, 2), (76, 2), (77, 1), (76, 1), (74, 1), (72, 1), (71, 4), (72, 2), (74, 2), (76, 2), (76, 2), (77, 1), (76, 1), (74, 1), (72, 1), (71, 4), (71, 1), (69, 1), (68, 1), (69, 1)],
        [one(AM, A_HARM), one(AM, A_HARM), one(AM, A_HARM), one(AM, A_HARM), one(EMIN, E_MIN), one(EMIN, E_MIN), two(EMIN, (B, Fs), E_MIN), one(EMIN, E_MIN),
         one(CM, A_MIN), one(GM, A_MIN), one(CM, A_MIN), one(GM, A_MIN), one(AM, A_HARM), one(EM, A_HARM), one(AM, A_HARM), one(EM, A_HARM)], passes=1,
        about="W. A. Mozart (d. 1791), Piano Sonata K. 331, published 1784"),
    Song("fur_elise", "FÜR ELISE", 132, 6, [
        (76, 1), (75, 1), (76, 1), (71, 1), (74, 1), (72, 1), (69, 3), (60, 1), (64, 1), (69, 1), (71, 3), (64, 1), (68, 1), (71, 1), (72, 3), (64, 1), (76, 1), (75, 1),
        (76, 1), (75, 1), (76, 1), (71, 1), (74, 1), (72, 1), (69, 3), (60, 1), (64, 1), (69, 1), (71, 3), (64, 1), (72, 1), (71, 1), (69, 3), (71, 1), (72, 1), (74, 1),
        (76, 3), (67, 1), (77, 1), (76, 1), (74, 3), (65, 1), (76, 1), (74, 1), (72, 3), (64, 1), (74, 1), (72, 1), (71, 3), (64, 1), (76, 1), (75, 1),
        (76, 1), (75, 1), (76, 1), (71, 1), (74, 1), (72, 1), (69, 3), (60, 1), (64, 1), (69, 1), (71, 3), (64, 1), (72, 1), (71, 1), (69, 4), (76, 1), (75, 1)],
        [one(c, A_HARM) for c in (AM, AM, EM, AM, AM, AM, EM, AM)] + [one(CM, A_MIN), one(GM, A_MIN), one(AM, A_MIN), one(EM, A_HARM)] + [one(c, A_HARM) for c in (AM, AM, EM, AM)],
        meter=34, passes=1, about="Ludwig van Beethoven (d. 1827), 1810, published 1867"),
    Song("swan_lake", "SWAN LAKE", 126, 8, [
        (78, 4), (71, 1), (73, 1), (74, 1), (76, 1), (78, 3), (74, 1), (78, 3), (74, 1), (78, 3), (71, 1), (74, 1), (71, 1), (67, 1), (74, 1), (71, 5), (76, 1), (74, 1), (73, 1),
        (78, 4), (71, 1), (73, 1), (74, 1), (76, 1), (78, 3), (74, 1), (78, 3), (74, 1), (78, 3), (71, 1), (74, 1), (71, 1), (67, 1), (74, 1), (71, 8)],
        [one(BM, B_MIN), two(BM, GMAJ, B_MIN), two(BM, GMAJ, B_MIN), one(BM, B_MIN)] * 2,
        about="P. I. Tchaikovsky (d. 1893), Swan Lake, 1876"),
    Song("entertainer", "THE ENTERTAINER", 152, 8, [
        (64, 1), (72, 2), (64, 1), (72, 2), (64, 1), (72, 1), (72, 5), (72, 1), (74, 1), (75, 1), (76, 1), (72, 1), (74, 1), (76, 2), (71, 1), (74, 2), (72, 6), (62, 1), (63, 1),
        (64, 1), (72, 2), (64, 1), (72, 2), (64, 1), (72, 1), (72, 5), (69, 1), (67, 1), (66, 1), (69, 1), (72, 1), (76, 2), (74, 1), (72, 1), (69, 1), (74, 1), (74, 6), (62, 1), (63, 1),
        (64, 1), (72, 2), (64, 1), (72, 2), (64, 1), (72, 1), (72, 5), (72, 1), (74, 1), (75, 1), (76, 1), (72, 1), (74, 1), (76, 2), (71, 1), (74, 2), (72, 6), (72, 1), (74, 1),
        (76, 1), (72, 1), (74, 1), (76, 2), (72, 1), (74, 1), (72, 1), (76, 1), (72, 1), (74, 1), (76, 2), (72, 1), (74, 1), (72, 1), (76, 1), (72, 1), (74, 1), (76, 2), (71, 1), (74, 2), (72, 6), (62, 1), (63, 1)],
        [one(CM, C_MAJ), one(CM, C_MAJ), two(CM, G7, C_MAJ), one(CM, C_MAJ), one(CM, C_MAJ), one(CM, C_MAJ), one(D7, G_MAJ), one(GM, C_MAJ),
         one(CM, C_MAJ), one(CM, C_MAJ), two(CM, G7, C_MAJ), one(CM, C_MAJ), one(CM, C_MAJ), one(CM, C_MAJ), two(CM, G7, C_MAJ), one(CM, C_MAJ)], passes=1,
        about="Scott Joplin (d. 1917), 1902"),
    Song("greensleeves", "GREENSLEEVES", 150, 6, [
        (72, 2), (74, 1), (76, 1.5), (77, 0.5), (76, 1), (74, 2), (71, 1), (67, 1.5), (69, 0.5), (71, 1), (72, 2), (69, 1), (69, 1.5), (68, 0.5), (69, 1), (71, 2), (68, 1), (64, 2), (69, 1),
        (72, 2), (74, 1), (76, 1.5), (77, 0.5), (76, 1), (74, 2), (71, 1), (67, 1.5), (69, 0.5), (71, 1), (72, 1.5), (71, 0.5), (69, 1), (68, 1.5), (66, 0.5), (68, 1), (69, 3), (69, 3),
        (79, 3), (79, 1.5), (78, 0.5), (76, 1), (74, 2), (71, 1), (67, 1.5), (69, 0.5), (71, 1), (72, 2), (69, 1), (69, 1.5), (68, 0.5), (69, 1), (71, 2), (68, 1), (64, 3),
        (79, 3), (79, 1.5), (78, 0.5), (76, 1), (74, 2), (71, 1), (67, 1.5), (69, 0.5), (71, 1), (72, 1.5), (71, 0.5), (69, 1), (68, 1.5), (66, 0.5), (68, 1), (69, 5), (69, 1)],
        [one(AM, A_MIN), one(GM, A_MIN), one(AM, A_MIN), one(EM, A_HARM), one(AM, A_MIN), one(GM, A_MIN), two(AM, EM, A_MIN, A_HARM), one(AM, A_MIN),
         one(CM, C_MAJ), one(GM, C_MAJ), one(AM, A_MIN), one(EM, A_HARM), one(CM, C_MAJ), one(GM, C_MAJ), two(AM, EM, A_MIN, A_HARM), one(AM, A_MIN)],
        meter=68, passes=1, about="English ballad, traditional, registered 1580"),
    Song("washerwoman", "IRISH WASHERWOMAN", 156, 6, [
        (71, 1), (67, 1), (67, 1), (62, 1), (67, 1), (67, 1), (71, 1), (67, 1), (71, 1), (74, 1), (72, 1), (71, 1),
        (72, 1), (69, 1), (69, 1), (64, 1), (69, 1), (69, 1), (72, 1), (69, 1), (72, 1), (76, 1), (74, 1), (72, 1),
        (71, 1), (67, 1), (67, 1), (62, 1), (67, 1), (67, 1), (71, 1), (67, 1), (71, 1), (74, 1), (72, 1), (71, 1),
        (72, 1), (71, 1), (72, 1), (69, 1), (74, 1), (72, 1), (71, 1), (67, 1), (67, 1), (67, 1), (74, 1), (72, 1)],
        [one(GM, G_MAJ), one(GM, G_MAJ), one(AM, G_MAJ), one(DMJ, G_MAJ), one(GM, G_MAJ), one(GM, G_MAJ), two(AM, DMJ, G_MAJ), one(GM, G_MAJ)],
        meter=68, about="Irish jig, traditional, in print by the 1790s"),
]
# the first four keep the roots their riffs always had (an octave here or there)
for s, r in zip(SONGS[:4], ([40, 45, 40, 45, 38, 36, 40, 45], [35, 42, 35, 38, 42, 37, 42, 45],
                            [43, 43, 48, 43, 45, 43, 38, 38, 43, 43, 48, 43, 45, 43, 38, 43],
                            [48, 43, 48, 43, 48, 43, 48, 48, 43, 48, 43, 43, 48, 43, 48, 48])):
    assert len(r) == s.nbars and all(a % 12 == h[0][2][0] for a, h in zip(r, s.bars)), s.name
    s.roots = r
BY_NAME = {s.name: s for s in SONGS}
