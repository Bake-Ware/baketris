"""Baketris's music: four songs, each four loop-aligned stems (48 kHz stereo):

  base   the grunge arrangement as it always plays: guitars, bass, drums, melody
  bass2  CHARGED adds it: a driving sixteenth-note line under the base's bass
  gtr2   SURGING adds it: a second rhythm guitar, syncopated triads, wide
  lead   OVERDRIVE adds it: a harmony guitar over the melody, with runs in its gaps

Melodies are public domain (Korobeiniki, folk, 19th c.; Grieg's "In the Hall of the
Mountain King", 1875; Petzold's Minuet in G, c. 1725; Beethoven's "Ode to Joy", 1824).
The base follows the arrangement of the Rook Deck app's music.py (tempo, riffs, drums);
the sound is new: stereo, oversampled distortion, a speaker curve, a room. The three
added parts are written here (PATTERNS, harmony(), runs).

Everything is circular (notes wrap round the loop's end, the filters are FFTs), so each
stem loops with no seam and all four are exactly the same length.

    python3 tools/make_music.py             # needs numpy and ffmpeg; writes assets/music/*.ogg
    python3 tools/make_music.py --report    # and measures every stem and layer combination"""

from __future__ import annotations

import itertools
import json
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np

SR = 48000
OUT = Path(__file__).resolve().parent.parent / "assets" / "music"
STEMS = ["base", "bass2", "gtr2", "lead"]
C, Cs, D, Ds, E, F, Fs, G, Gs, A, As, B = range(12)
A_MIN, A_HARM = {A, B, C, D, E, F, G}, {A, B, C, D, E, F, Gs}
B_MIN, FS_MIN = {B, Cs, D, E, Fs, G, A}, {Fs, Gs, A, B, Cs, D, E}
G_MAJ, C_MAJ = {G, A, B, C, D, E, Fs}, {C, D, E, F, G, A, B}
AM, EM, DM, CM = (A, C, E), (E, Gs, B), (D, F, A), (C, E, G)
GM, AMN, DMJ = (G, B, D), (A, C, E), (D, Fs, A)


class Song:
    """mel: (midi, eighths). roots: the bars' bass notes. bars: the bars' harmony, as
    [(chord, scale), ...] split evenly over the bar (a chord is its pitch classes, root
    first; "low" ones, for the bass and the rhythm guitar, may leave the third out)."""

    def __init__(self, name, bpm, bar8, mel, roots, chug, kicks, snares, bars):
        self.name, self.bpm, self.bar8, self.mel, self.roots = name, bpm, bar8, mel, roots
        self.chug, self.kicks, self.snares, self.bars = chug, kicks, snares, bars
        self.e8 = int(np.floor(SR * 30.0 / bpm + 0.5))
        self.n = 2 * len(roots) * bar8 * self.e8


def one(chord, scale):
    return [(chord, scale, chord)]


SONGS = [
    Song("korobeiniki", 138, 8, [
        (76, 2), (71, 1), (72, 1), (74, 2), (72, 1), (71, 1), (69, 2), (69, 1), (72, 1), (76, 2), (74, 1), (72, 1),
        (71, 3), (72, 1), (74, 2), (76, 2), (72, 2), (69, 2), (69, 4),
        (0, 1), (74, 2), (77, 1), (81, 2), (79, 1), (77, 1), (76, 3), (72, 1), (76, 2), (74, 1), (72, 1),
        (71, 2), (71, 1), (72, 1), (74, 2), (76, 2), (72, 2), (69, 2), (69, 4)],
        [40, 45, 40, 45, 38, 36, 40, 45], [1, 0, 1, 1, 0, 1, 1, 1], [0, 3, 4], [2, 6],
        [one(EM, A_HARM), one(AM, A_MIN), one(EM, A_HARM), one(AM, A_MIN), one(DM, A_MIN), one(CM, A_MIN), one(EM, A_HARM), one(AM, A_MIN)]),
    Song("mountain_king", 132, 8, [
        (71, 1), (73, 1), (74, 1), (76, 1), (78, 1), (74, 1), (78, 2), (77, 1), (73, 1), (77, 2), (76, 1), (72, 1), (76, 2),
        (71, 1), (73, 1), (74, 1), (76, 1), (78, 1), (74, 1), (78, 1), (83, 1), (81, 1), (78, 1), (74, 1), (78, 1), (81, 4),
        (66, 1), (68, 1), (69, 1), (71, 1), (73, 1), (69, 1), (73, 2), (72, 1), (68, 1), (72, 2), (71, 1), (67, 1), (71, 2),
        (66, 1), (68, 1), (69, 1), (71, 1), (73, 1), (69, 1), (73, 1), (78, 1), (76, 1), (73, 1), (69, 1), (73, 1), (76, 4)],
        [35, 42, 35, 38, 42, 37, 42, 45], [1, 1, 1, 1, 1, 1, 1, 1], [0, 2, 4, 6], [2, 6],
        # Grieg's chromatic bars: the low parts keep to the riff's root (and fifth where the
        # melody leaves it alone), the lead to the melody's own two notes
        [one((B, D, Fs), B_MIN), [((Cs, F), {Cs, F}, (Fs, Cs)), ((C, E), {C, E}, (Fs,))], one((B, D, Fs), B_MIN), one(DMJ, B_MIN),
         one((Fs, A, Cs), FS_MIN), [((C, Gs), {C, Gs}, (Cs, Gs)), ((B, G), {B, G}, (Cs,))], one((Fs, A, Cs), FS_MIN), one((A, Cs, E), FS_MIN)]),
    Song("minuet", 138, 6, [
        (74, 2), (67, 1), (69, 1), (71, 1), (72, 1), (74, 2), (67, 2), (67, 2), (76, 2), (72, 1), (74, 1), (76, 1), (78, 1),
        (79, 2), (67, 2), (67, 2), (72, 2), (74, 1), (72, 1), (71, 1), (69, 1), (71, 2), (72, 1), (71, 1), (69, 1), (67, 1),
        (66, 2), (67, 1), (69, 1), (71, 1), (67, 1), (69, 6),
        (74, 2), (67, 1), (69, 1), (71, 1), (72, 1), (74, 2), (67, 2), (67, 2), (76, 2), (72, 1), (74, 1), (76, 1), (78, 1),
        (79, 2), (67, 2), (67, 2), (72, 2), (74, 1), (72, 1), (71, 1), (69, 1), (71, 2), (72, 1), (71, 1), (69, 1), (67, 1),
        (69, 2), (71, 1), (69, 1), (67, 1), (66, 1), (67, 6)],
        [43, 43, 48, 43, 45, 43, 38, 38, 43, 43, 48, 43, 45, 43, 38, 43], [1, 0, 1, 1, 1, 1], [0, 3], [2, 4],
        [one(c, G_MAJ) for c in (GM, GM, CM, GM, AMN, GM, DMJ, DMJ, GM, GM, CM, GM, AMN, GM, DMJ, GM)]),
    Song("ode_to_joy", 126, 8, [
        (76, 2), (76, 2), (77, 2), (79, 2), (79, 2), (77, 2), (76, 2), (74, 2), (72, 2), (72, 2), (74, 2), (76, 2), (76, 3), (74, 1), (74, 4),
        (76, 2), (76, 2), (77, 2), (79, 2), (79, 2), (77, 2), (76, 2), (74, 2), (72, 2), (72, 2), (74, 2), (76, 2), (74, 3), (72, 1), (72, 4),
        (74, 2), (74, 2), (76, 2), (72, 2), (74, 2), (76, 1), (77, 1), (76, 2), (72, 2),
        (74, 2), (76, 1), (77, 1), (76, 2), (74, 2), (72, 2), (74, 2), (67, 4),
        (76, 2), (76, 2), (77, 2), (79, 2), (79, 2), (77, 2), (76, 2), (74, 2), (72, 2), (72, 2), (74, 2), (76, 2), (74, 3), (72, 1), (72, 4)],
        [48, 43, 48, 43, 48, 43, 48, 48, 43, 48, 43, 43, 48, 43, 48, 48], [1, 0, 1, 1, 0, 1, 1, 1], [0, 3, 4], [2, 6],
        [one(c, C_MAJ) for c in (CM, GM, CM, GM, CM, GM, CM, CM, GM, CM, GM, GM, CM, GM, CM, CM)]),
]

# the added parts' figures, a bar of sixteenths. Bass: r root (an octave under the bass),
# o its octave, f the chord's last tone (the fifth), a the step of the scale into the next bar's
# root. Guitar: x a stab, m a muted chug.
PATTERNS = {
    ("korobeiniki", "bass2"): ["r.rrorrfr.rrofaa", "r.rrr.orf.rrorra"],
    ("mountain_king", "bass2"): ["rrorrrorrrorrroa", "r.rrorrrr.rrforr"],
    ("minuet", "bass2"): ["r.rrf.o.rrfa", "r.orr.f.r.oa"],
    ("ode_to_joy", "bass2"): ["rr.rr.rrof.rr.oa", "r.rrorr.r.rrofaa"],
    ("korobeiniki", "gtr2"): ["..x.m.x...xmm.x.", "..x.m.x..x.xm.xx"],
    ("mountain_king", "gtr2"): ["x..x..x.x..x..x.", "x..xmmx.x..xmmxx"],
    ("minuet", "gtr2"): ["..x.m.x.m.x.", "x..xm.x..xmx"],
    ("ode_to_joy", "gtr2"): ["..xm..xm..xm..xx", "x..x..xmx..x.mx."],
}


# -- sound ------------------------------------------------------------------------------------
def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def saw(freq, n):
    """A band-limited (polyBLEP) saw: freq a scalar or an array."""
    dt = np.broadcast_to(np.asarray(freq, float) / SR, (n,))
    ph = np.mod(np.cumsum(dt) - dt[0], 1.0)
    y = 2 * ph - 1
    lo, hi = ph < dt, ph > 1 - dt
    t = ph[lo] / dt[lo]
    y[lo] -= 2 * t - t * t - 1
    t = (ph[hi] - 1) / dt[hi]
    y[hi] -= t * t + 2 * t + 1
    return y


def add(buf, at, x):
    """x into the circular buf at sample at."""
    n = len(buf)
    at %= n
    k = min(len(x), n - at)
    buf[at:at + k] += x[:k]
    if len(x) > k:
        buf[:len(x) - k] += x[k:]


def env(n, atk, gate, rel, decay, floor_=0.0):
    t = np.arange(n) / SR
    e = np.maximum(np.exp(-decay * t), floor_)
    a = max(1, int(atk * SR))
    e[:a] *= np.linspace(0, 1, a)[:len(e[:a])]
    g = min(n, int(gate))
    r = max(1, int(rel * SR))
    tail = np.ones(n)
    tail[g:] = np.clip(1 - np.arange(n - g) / r, 0, 1) ** 1.5
    return e * tail


_notes: dict = {}


def muted(m, n):
    """A palm-muted string: harmonics that die the faster the higher they are."""
    key = ("mute", m, n)
    if key not in _notes:
        f, t = mtof(m), np.arange(n) / SR
        y = np.zeros(n)
        for k in range(1, 40):
            if f * k > 9000:
                break
            y += np.sin(2 * np.pi * f * k * t + k * 0.7) / k * np.exp(-t * (7 + 2.2 * k))
        _notes[key] = y * env(n, 0.0015, n - int(0.008 * SR), 0.008, 0)
    return _notes[key]


def ring(m, n, det, gate=0.92, decay=1.2, vib=0.0):
    key = ("ring", m, n, det, gate, decay, vib)
    if key not in _notes:
        f = mtof(m)
        fr = f
        if vib:
            t = np.arange(n) / SR
            fr = f * (1 + vib * np.sin(2 * np.pi * 5.3 * t) * np.clip((t - 0.16) * 6, 0, 1))
        y = saw(fr * (1 + det), n) * 0.55 + saw(fr * (1 - det * 0.8), n) * 0.45
        _notes[key] = y * env(n, 0.003, n * gate, 0.02, decay, 0.5)
    return _notes[key]


def curve(n, pts):
    """A smooth gain curve over frequency from (Hz, dB) points, for rfft bins of n samples."""
    f = np.fft.rfftfreq(n, 1 / SR)
    lf = np.log2(np.maximum(f, 1.0))
    return 10 ** (np.interp(lf, np.log2([p[0] for p in pts]), [p[1] for p in pts]) / 20)


def eq(x, pts):
    return np.fft.irfft(np.fft.rfft(x) * curve(len(x), pts), len(x))


def drive(x, g, bias=0.12, os=4):
    """tanh, oversampled (FFT, circular) so its harmonics don't fold back."""
    n = len(x)
    X = np.fft.rfft(x)
    Y = np.zeros(n * os // 2 + 1, complex)
    Y[:len(X)] = X
    up = np.fft.irfft(Y, n * os) * os
    up = np.tanh(up * g + bias) - np.tanh(bias)
    D_ = np.fft.rfft(up)[:n // 2 + 1] / os
    D_[0] = 0
    return np.fft.irfft(D_, n)


CAB = [(20, -60), (70, -24), (95, -6), (130, 2), (220, 0), (420, -4), (900, -1), (1700, 3), (2600, 4.5), (3800, 1), (5000, -8), (7000, -26), (12000, -60), (24000, -90)]
TIGHT = [(20, -50), (80, -16), (140, -3), (300, 0), (800, 4), (2500, 3), (6000, -2), (24000, -20)]


def amp(x, g):
    pk = np.sqrt(np.mean(x ** 2)) + 1e-9
    return eq(drive(eq(x / pk * 0.18, TIGHT), g), CAB)


def room(x, rng, secs, bright):
    """A stereo room: x through two decaying noises."""
    n = len(x)
    k = int(secs * SR * 2)
    out = []
    for ch in range(2):
        h = rng.standard_normal(k) * np.exp(-np.arange(k) / SR * (5.5 / secs))
        h[:int(0.006 * SR)] = 0
        hb = np.zeros(n)
        hb[:k] = h / np.sqrt(np.sum(h ** 2))
        out.append(np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(hb) * curve(n, [(20, -40), (180, -8), (400, 0), (bright, 0), (bright * 2, -14), (24000, -40)]), n))
    return np.stack(out, 1)


def pan(x, p):
    """p -1..1, equal power."""
    a = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1) * 1.414 * 0.8


def duck(kicks, n, depth, secs):
    """1 but dipping at each kick: room for it in the low end."""
    g = np.ones(n)
    k = int(secs * SR)
    dip = 1 - depth * np.exp(-np.arange(k) / (k * 0.35))
    for at in kicks:
        i = (at + np.arange(k)) % n
        g[i] = np.minimum(g[i], dip)
    return g


def softclip(x, ceil):
    """Transparent under 0.7 of ceil, rounding to it above."""
    t = 0.7 * ceil
    a = np.abs(x)
    y = np.where(a <= t, a, t + (ceil - t) * np.tanh((a - t) / (ceil - t)))
    return np.sign(x) * y


# -- the parts ----------------------------------------------------------------------------------
def slots(s):
    """Every bar of both passes: (pass, bar, its first sample)."""
    for p in range(2):
        for b in range(len(s.roots)):
            yield p, b, (p * len(s.roots) + b) * s.bar8 * s.e8


def harmony_at(s, bar, frac):
    """(chord, scale, low chord) at a fraction of a bar."""
    h = s.bars[bar % len(s.bars)]
    return h[min(len(h) - 1, int(frac * len(h)))]


def base_stem(s, rng):
    n, e8 = s.n, s.e8
    nb = len(s.roots)
    intro = min(4, nb // 2)
    lead, lead2, bass, kick, snr, hat, crash = (np.zeros(n) for _ in range(7))
    gl, gr = np.zeros(n), np.zeros(n)
    for p in range(2):
        t8 = 0
        for m, ln in s.mel:
            if m:
                at = (p * nb * s.bar8 + t8) * e8
                add(lead, at, ring(m, ln * e8, 0.0025, 0.92, 1.3, 0.007 if ln >= 3 else 0.0))
                if p:
                    add(lead2, at, ring(m - 12, ln * e8, 0.003, 0.92, 1.3))
            t8 += ln
    kicks = []
    k_s = kick_sound(rng)
    s_s = [snare_sound(rng) for _ in range(3)]
    h_s = [hat_sound(rng, 0.05) for _ in range(4)]
    for p, b, bs in slots(s):
        root = s.roots[b]
        in_ = p == 0 and b < intro
        if (p == 0 and b == intro) or (p == 1 and b in (0, nb // 2)):
            add(crash, bs, crash_sound(rng))
        for k in range(s.bar8):
            at = bs + k * e8
            if k == 0 or s.chug[k]:
                for buf, det, off in ((gl, 0.0020, 0), (gr, -0.0024, int(0.009 * SR))):
                    for iv, g in ((0, 1.0), (7, 0.8), (12, 0.55)):
                        if k == 0:
                            x = ring(root + iv, e8 * 2, det, 0.95, 1.0)
                        else:
                            x = muted(root + iv, e8) * 1.25
                        add(buf, at + off + int(rng.integers(0, 90)), x * g)
            if not in_:
                add(bass, at, (ring(root, e8, 0.001, 0.86, 2.0) * 0.6 + np.sin(2 * np.pi * mtof(root) * np.arange(e8) / SR) * env(e8, 0.003, e8 * 0.86, 0.012, 2.0, 0.5) * 0.8))
            kk, ss = k in s.kicks, k in s.snares
            if in_:
                kk, ss = k in (0, s.bar8 // 2), b == intro - 1 and k >= s.bar8 // 2
            if kk:
                add(kick, at, k_s)
                kicks.append(at)
            if ss:
                add(snr, at, s_s[int(rng.integers(0, 3))] * (0.92 + 0.08 * rng.random()))
            if not in_:
                add(hat, at, h_s[int(rng.integers(0, 4))] * (0.9 if k % 2 else 0.55))
    dk = duck(kicks, n, 0.45, 0.11)
    g1, g2 = amp(gl, 9.0), amp(gr, 8.2)
    ld = amp(lead, 4.0) + 0.55 * amp(lead2 + lead * 0.0001, 4.0)
    ld = eq(ld, [(20, -40), (180, -10), (300, 0), (24000, 0)])
    e = int(SR * 60 / s.bpm * 0.75)
    bassx = eq(drive(bass * 0.6, 2.2), [(20, -30), (36, -6), (50, 0), (140, 1), (500, -2), (900, 0), (1800, -8), (4000, -30), (24000, -80)]) * dk
    mix = pan(norm(g1), -0.75) * 0.125 + pan(norm(g2), 0.75) * 0.125
    ldn = norm(ld)
    mix += pan(ldn, 0.0) * 0.150 + pan(np.roll(ldn, e), -0.6) * 0.030 + pan(np.roll(ldn, 2 * e), 0.6) * 0.017
    mix += room(ldn, rng, 0.5, 4000) * 0.014
    mix += pan(norm(bassx), 0.0) * 0.150
    dr = pan(kick, 0) * 0.62 + pan(snr, 0.05) * 0.40 + pan(hat, 0.45) * 0.14
    dr += np.stack([crash, np.roll(crash, 300)], 1) * 0.12
    dr += room(snr + kick * 0.12, rng, 0.34, 5000) * 0.085
    mix += dr
    return mix, kicks


def norm(x):
    """To RMS 1 (over where it plays)."""
    a = np.abs(x)
    on = a > np.max(a) * 0.02
    return x / (np.sqrt(np.mean(x[on] ** 2)) + 1e-9)


def kick_sound(rng):
    n = int(0.26 * SR)
    t = np.arange(n) / SR
    f = 46 + 130 * np.exp(-t * 42) + 900 * np.exp(-t * 420)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 13)
    y[:int(0.004 * SR)] += rng.standard_normal(int(0.004 * SR)) * 0.3 * np.linspace(1, 0, int(0.004 * SR))
    y *= np.clip((n - np.arange(n)) / (0.03 * SR), 0, 1)
    return np.tanh(y * 1.9) / np.tanh(1.9)


def snare_sound(rng):
    n = int(0.26 * SR)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n + 4096)
    noise = eq(noise, [(20, -60), (180, -18), (900, -2), (2500, 2), (7000, 2), (11000, -4), (24000, -20)])[2048:2048 + n]
    body = np.sin(2 * np.pi * np.cumsum(188 + 90 * np.exp(-t * 60)) / SR) * np.exp(-t * 24) * 0.8
    y = noise * 0.55 * (np.exp(-t * 17) + 0.5 * np.exp(-t * 60)) + body + np.sin(2 * np.pi * 332 * t) * np.exp(-t * 34) * 0.25
    y *= np.clip((n - np.arange(n)) / (0.04 * SR), 0, 1)
    return np.tanh(y * 1.4)


def hat_sound(rng, secs):
    n = int(secs * 2 * SR)
    t = np.arange(n) / SR
    x = eq(rng.standard_normal(n + 4096), [(20, -90), (3000, -40), (6500, -3), (10000, 0), (16000, -4), (24000, -20)])[2048:2048 + n]
    return x * np.exp(-t / secs * 2.4) * np.clip((n - np.arange(n)) / (0.01 * SR), 0, 1)


def crash_sound(rng):
    n = int(1.9 * SR)
    t = np.arange(n) / SR
    x = eq(rng.standard_normal(n + 4096), [(20, -90), (700, -30), (2500, -5), (6000, 0), (12000, -3), (24000, -20)])[2048:2048 + n]
    return x * np.exp(-t * 2.4) * np.clip(t / 0.002, 0, 1) * np.clip((n - np.arange(n)) / (0.3 * SR), 0, 1)


def nearest(pc, ref):
    """The note of pitch class pc nearest to ref."""
    return min((m for m in range(ref - 7, ref + 8) if m % 12 == pc), key=lambda m: (abs(m - ref), m))


def bass2_notes(s):
    """[(sample, length, midi, kind)]: kind "chord" or "scale" (a passing note)."""
    out = []
    e16 = s.e8 / 2
    nb = len(s.roots)
    pats = PATTERNS[(s.name, "bass2")]
    for p, b, bs in slots(s):
        pat = pats[0 if (b % 4) < 3 else 1]
        nxt = s.roots[(b + 1) % nb]
        for i, ch in enumerate(pat):
            if ch == ".":
                continue
            chord, scale, low = harmony_at(s, b, i / len(pat))
            root = s.roots[b] - 12
            if root < 26:                                 # below D1 is only rumble
                root += 12
            if ch == "r":
                m = root
            elif ch == "o":
                m = root + 12
            elif ch == "f":
                m = nearest(low[-1], root + 5)
            else:
                # a step of the scale from the next root, from the side nearer to here
                nr = nxt - 12 if nxt - 12 >= 26 else nxt
                if len(scale) < 5:                        # a chromatic bar: hold the root
                    m = root
                else:
                    opts = [q for q in range(nr - 2, nr + 3) if q != nr and q % 12 in scale]
                    m = min(opts, key=lambda q: (abs(q - root), q)) if opts else root
            on_chord = m % 12 in low or m % 12 == s.roots[b] % 12
            out.append((bs + int(round(i * e16)), int(e16), m, "chord" if on_chord else "scale", b, i / len(pat)))
    return out


def gtr2_notes(s):
    out = []
    e16 = s.e8 / 2
    pats = PATTERNS[(s.name, "gtr2")]
    for p, b, bs in slots(s):
        pat = pats[0 if (b % 2) == 0 else 1]
        for i, ch in enumerate(pat):
            if ch == ".":
                continue
            chord, scale, low = harmony_at(s, b, i / len(pat))
            # a close triad around A3..E4, an octave and more over the riff
            notes = sorted(nearest(pc, 60) for pc in low) if ch == "x" else [nearest(low[0], 52)]
            if len(notes) < 3:
                notes = sorted(set(notes + [notes[0] + 12]))
            ln = 2 if ch == "x" and (i + 1 >= len(pat) or pat[(i + 1) % len(pat)] == ".") else 1
            for m in notes:
                out.append((bs + int(round(i * e16)), int(e16 * ln), m, "chord", b, i / len(pat), ch))
    return out


def lead_notes(s):
    """The melody's harmony a third to a sixth over it, in the bar's scale (chord tones on
    the long notes), and sixteenth runs through the chord where the melody rests or holds."""
    out = []
    nb = len(s.roots)
    for p in range(2):
        t8 = 0
        for m, ln in s.mel:
            bar, f8 = (t8 // s.bar8) % nb, t8 % s.bar8
            chord, scale, low = harmony_at(s, bar, f8 / s.bar8)
            at = (p * nb * s.bar8 + t8) * s.e8
            hold = ln
            run = 0
            if m == 0 or ln >= 4:
                run = ln if m == 0 else ln - 2              # eighths of run
                hold = 0 if m == 0 else 2
            if m:
                pool = chord if ln >= 2 or len(scale) < 5 else scale
                opts = [q for q in range(m + 3, m + 10) if q % 12 in pool] or [q for q in range(m + 1, m + 13) if q % 12 in pool]
                h = opts[0]
                while h > 88:
                    h -= 12
                out.append((at, hold * s.e8, h, "chord" if h % 12 in chord else "scale", bar, f8 / s.bar8))
            for i in range(run * 2):
                pos8 = t8 + hold + i / 2
                bar2, f2 = int(pos8 // s.bar8) % nb, (pos8 % s.bar8) / s.bar8
                ch2, sc2, _ = harmony_at(s, bar2, f2)
                tones = sorted(q for q in range(71, 90) if q % 12 in ch2)
                seq = tones + tones[-2:0:-1]                  # up and back down
                q = seq[(i + (2 if p else 0)) % len(seq)]
                out.append(((p * nb * s.bar8) * s.e8 + int(round(pos8 * s.e8)), int(s.e8 / 2), q, "chord", bar2, f2))
            t8 += ln
    return out


def bass2_stem(s, rng, kicks):
    x = np.zeros(s.n)
    sub = np.zeros(s.n)
    for at, ln, m, *_ in bass2_notes(s):
        add(x, at, ring(m, ln, 0.0016, 0.80, 3.0) * 0.9)
        add(x, at, muted(m + 12, ln) * 0.5)
        add(sub, at, np.sin(2 * np.pi * mtof(m) * np.arange(ln) / SR) * env(ln, 0.004, ln * 0.8, 0.012, 3.0, 0.4))
    grit = eq(drive(x * 0.5, 5.0), [(20, -60), (70, -30), (160, -12), (320, -2), (700, 2), (1300, 2), (2400, -5), (4500, -22), (24000, -80)])
    low = eq(sub, [(20, -30), (32, -3), (45, 0), (80, -1), (130, -10), (300, -40), (24000, -90)])
    dk = duck(kicks, s.n, 0.65, 0.12)
    return pan((norm(grit) * 0.175 + norm(low) * 0.070) * dk, 0.0)


def gtr2_stem(s, rng):
    """Each string through its own amp (so the triads stay chords, not mush), two takes, hard left and right."""
    out = np.zeros((s.n, 2))
    notes = gtr2_notes(s)
    voices: dict = {}
    for nt in notes:
        voices.setdefault((nt[0], nt[6]), []).append(nt)
    for take, (p, det) in enumerate(((-0.95, 0.0017), (0.95, -0.0022))):
        strings = [np.zeros(s.n) for _ in range(3)]
        for (at, ch), vs in voices.items():
            jit = int(rng.integers(0, 120)) + take * int(0.013 * SR)
            for k, v in enumerate(vs[:3]):
                y = ring(v[2], v[1], det, 0.82, 2.2) if ch == "x" else muted(v[2], v[1]) * 1.3
                add(strings[k], at + jit, y)
        take_mix = sum(amp(st, 5.0) for st in strings if np.any(st))
        take_mix = eq(take_mix, [(20, -80), (110, -48), (180, -14), (260, -1), (450, 0), (700, 1), (1200, -1), (3200, 1.5), (24000, 0)])
        out += pan(norm(take_mix), p) * 0.112
    return out


def lead_stem(s, rng):
    x = np.zeros(s.n)
    for at, ln, m, *_ in lead_notes(s):
        add(x, at, ring(m, ln, 0.002, 0.94, 0.9, 0.009 if ln > s.e8 * 1.5 else 0.0))
    y = amp(x, 6.0)
    y = eq(y, [(20, -80), (180, -40), (320, -8), (500, 0), (1000, 1), (2400, 2), (4200, 1), (24000, 0)])
    y = norm(y)
    e = int(SR * 60 / s.bpm * 0.5)
    out = pan(y, 0.22) * 0.115 + pan(np.roll(y, e), -0.8) * 0.032 + pan(np.roll(y, int(e * 1.5)), 0.9) * 0.022
    return out + room(y, rng, 0.7, 5000) * 0.016


def check_notes(s):
    """Every added note against its bar: chord, or (passing notes) scale. Answers counts."""
    rep = {}
    for part, notes in (("bass2", bass2_notes(s)), ("gtr2", gtr2_notes(s)), ("lead", lead_notes(s))):
        c = {"notes": len(notes), "chord": 0, "scale": 0, "outside": 0, "off_grid": 0}
        for nt in notes:
            at, ln, m, kind, bar, frac = nt[:6]
            chord, scale, low = harmony_at(s, bar, frac)
            ok = set(chord) if part == "lead" else set(low) | {s.roots[bar] % 12}
            if m % 12 in ok:
                c["chord"] += 1
            elif m % 12 in scale:
                c["scale"] += 1
            else:
                c["outside"] += 1
            g = at / (s.e8 / 2)
            if abs(g - round(g)) > 1e-4 * g + 0.001:
                c["off_grid"] += 1
        rep[part] = c
    return rep


def make(s):
    _notes.clear()
    rng = np.random.default_rng(1861)
    base, kicks = base_stem(s, rng)
    st = {"base": base, "bass2": bass2_stem(s, rng, kicks), "gtr2": gtr2_stem(s, rng), "lead": lead_stem(s, rng)}
    st["base"] = softclip(st["base"], 0.66)
    for k, c in (("bass2", 0.36), ("gtr2", 0.30), ("lead", 0.34)):
        st[k] = softclip(st[k], c)
    # one gain for the whole song: the full stack peaks at -1.2 dBFS at most, and no subset is over it
    pk = max(np.max(np.abs(sum(st[k] for k in ("base",) + c))) for r in range(4) for c in itertools.combinations(STEMS[1:], r))
    g = min(1.6, 0.87 / pk)
    return {k: v * g for k, v in st.items()}


def write_wav(path, x):
    import wave
    with wave.open(str(path), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype("<i2").tobytes())


def loud(path):
    r = subprocess.run(["ffmpeg", "-v", "info", "-nostats", "-i", str(path), "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
    i = [x for x in r.splitlines() if x.strip().startswith("I:")][-1]
    p = [x for x in r.splitlines() if x.strip().startswith("Peak:")][-1]
    return float(i.split()[1]), float(p.split()[1])


def band(x, lo, hi):
    X = np.abs(np.fft.rfft(x.mean(1))) ** 2
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return 10 * np.log10(X[(f >= lo) & (f < hi)].sum() / X.sum() + 1e-12)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    report = {}
    tmp = Path(tempfile.mkdtemp())
    for s in SONGS:
        st = make(s)
        rep = {"samples": s.n, "seconds": round(s.n / SR, 3), "notes": check_notes(s), "stems": {}, "mixes": {}}
        for k in STEMS:
            assert len(st[k]) == s.n
            write_wav(tmp / "x.wav", st[k])
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(tmp / "x.wav"), "-c:a", "libvorbis", "-q:a", "6", str(OUT / f"{s.name}_{k}.ogg")], check=True)
            d = subprocess.run(["ffmpeg", "-v", "error", "-i", str(OUT / f"{s.name}_{k}.ogg"), "-f", "s16le", "-"], capture_output=True).stdout
            i, p = loud(OUT / f"{s.name}_{k}.ogg")
            rep["stems"][k] = {"lufs": i, "peak": p, "ogg_samples": len(d) // 4, "under_120hz_db": round(float(band(st[k], 20, 120)), 1), "under_180hz_db": round(float(band(st[k], 20, 180)), 1)}
            print(s.name, k, rep["stems"][k], flush=True)
        dec = {}
        for k in STEMS:
            d = subprocess.run(["ffmpeg", "-v", "error", "-i", str(OUT / f"{s.name}_{k}.ogg"), "-f", "f32le", "-"], capture_output=True).stdout
            dec[k] = np.frombuffer(d, np.float32).reshape(-1, 2)
        for r in range(4):
            for c in itertools.combinations(STEMS[1:], r):
                m = sum(dec[k] for k in ("base",) + c)
                write_wav(tmp / "m.wav", m)
                i, p = loud(tmp / "m.wav")
                rep["mixes"]["+".join(("base",) + c)] = {"lufs": i, "true_peak": p, "sample_peak": round(float(np.max(np.abs(m))), 3),
                                                         "sub120_db": round(float(band(m, 20, 120)), 1), "mud_150_350_db": round(float(band(m, 150, 350)), 1),
                                                         "seam_jump": round(float(np.max(np.abs(m[0] - m[-1]))), 3)}
        for k, v in rep["mixes"].items():
            print("  ", k, v)
        print("  ", rep["notes"], flush=True)
        report[s.name] = rep
    (OUT / "report.json").write_text(json.dumps(report, indent=1))


if __name__ == "__main__":
    main()
