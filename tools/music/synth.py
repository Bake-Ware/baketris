"""Instruments, drums and effects, all synthesised: every note a numpy array at 48 kHz.

An instrument is fn(midi, n, vel) -> mono samples (n is how long it is held; it may ring on
past that). Notes are cached. Effects work on whole loops and are circular (FFT or roll), so
a loop has no seam."""

from functools import lru_cache

import numpy as np

np.seterr(over="ignore")                              # a high-pass at 0 Hz: infinitely much

SR = 48000
TAU = 2 * np.pi


def rfft(x):                                               # single precision: twice as quick, and plenty
    return np.fft.rfft(np.asarray(x, np.float32))


def irfft(X, n):
    return np.fft.irfft(np.asarray(X, np.complex64), n)


@lru_cache(64)
def freqs(n):
    return np.fft.rfftfreq(n, 1 / SR).astype(np.float32)


def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def tt(n):
    return np.arange(n) / SR


def adsr(n, rel, a=0.004, d=0.15, s=0.7):
    """Held n, then rel samples of release."""
    tot = n + rel
    t = tt(tot)
    e = np.minimum(t / max(a, 1e-4), 1.0)
    e = np.where(t > a, s + (1 - s) * np.exp(-(t - a) / max(d, 1e-3)), e)
    if rel:
        e[n:] *= (1 - np.arange(rel) / rel) ** 2
    return e


def decayed(n, cut=0.02):
    """A short fade at the end of a ringing note."""
    e = np.ones(n)
    k = min(n, int(cut * SR))
    e[-k:] = np.linspace(1, 0, k)
    k = min(n, 48)
    e[:k] *= np.linspace(0, 1, k)
    return e


def saw(f, n, ph=0.0):
    """Band-limited (polyBLEP); f a number or an array."""
    dt = np.broadcast_to(np.asarray(f, float) / SR, (n,))
    p = np.mod(np.cumsum(dt) - dt[0] + ph, 1.0)
    y = 2 * p - 1
    lo, hi = p < dt, p > 1 - dt
    u = p[lo] / dt[lo]
    y[lo] -= 2 * u - u * u - 1
    u = (p[hi] - 1) / dt[hi]
    y[hi] -= u * u + 2 * u + 1
    return y


def pulse(f, n, w=0.5, ph=0.0):
    return (saw(f, n, ph) - saw(f, n, ph + w)) * 0.7


def vib(f, n, depth, rate=5.4, delay=0.15, ph=0.0):
    t = tt(n)
    return f * (1 + depth * np.sin(TAU * rate * t + ph) * np.clip((t - delay) * 5, 0, 1))


def partials(f, n, amps, decs=None, ratios=None, phase=0.7, top=15000.0):
    """A sum of sines: amps, decays a second, ratios to f."""
    t = tt(n)
    y = np.zeros(n)
    for k, a in enumerate(amps):
        r = ratios[k] if ratios is not None else k + 1
        if f * r > top or abs(a) < 1e-5:
            continue
        s = np.sin(TAU * f * r * t + k * phase)
        y += (a * np.exp(-decs[k] * t) * s) if decs is not None else a * s
    return y


def curve(n, pts):
    f = freqs(n)
    return 10 ** (np.interp(np.log2(np.maximum(f, 1.0)), np.log2([p[0] for p in pts]), [p[1] for p in pts]) / 20)


def eq(x, pts):
    return irfft(rfft(x) * curve(len(x), pts), len(x))


def lp(x, hz, db=24):
    f = freqs(len(x))
    return irfft(rfft(x) / np.sqrt(1 + (f / hz) ** (db / 3)), len(x))


def hp(x, hz, db=24):
    f = np.maximum(freqs(len(x)), 1e-3)
    return irfft(rfft(x) / np.sqrt(1 + (hz / f) ** (db / 3)), len(x))


def white(n, seed):
    return np.random.default_rng(int(seed * 100)).standard_normal(n)


def band_noise(n, lo, hi, seed, db=18):
    """Filtered noise (padded, so short bursts keep their edges)."""
    x = white(n + 2048, seed)
    f = np.maximum(freqs(n + 2048), 1e-3)
    y = irfft(rfft(x) / np.sqrt(1 + (lo / f) ** (db / 3)) / np.sqrt(1 + (f / hi) ** (db / 3)), n + 2048)[1024:1024 + n]
    return y / (np.sqrt(np.mean(y ** 2)) + 1e-9)


# -- instruments --------------------------------------------------------------------------------
def pluck(m, n, vel, bright=0.5, dec=1.6, damp=0.5, pos=0.18, ring=0.25, inh=0.00008, kmax=36, buzz=0.0):
    """A plucked string: harmonics by where it is plucked, the high ones dying first."""
    f = mtof(m)
    tot = n + int(ring * SR)
    t = tt(tot)
    y = np.zeros(tot)
    for k in range(1, kmax + 1):
        fk = f * k * np.sqrt(1 + inh * k * k)
        if fk > 14000:
            break
        a = np.sin(np.pi * k * pos) / k ** (1.9 - bright)
        d = dec * (1 + damp * (k - 1) * 0.35) * (f / 220) ** 0.25
        s = np.sin(TAU * fk * t + 0.3 * k)
        if buzz:
            s = s * (1 + buzz * np.sin(TAU * f * t * 0.5 + k))
        y += a * np.exp(-d * t) * s
    y[:int(0.004 * SR)] += white(int(0.004 * SR), m) * 0.10 * bright * np.linspace(1, 0, int(0.004 * SR))
    e = decayed(tot)
    r = tot - n
    e[n:] *= np.exp(-np.arange(r) / (0.35 * r + 1))
    return y * e * vel


def nylon(m, n, v): return pluck(m, n, v, 0.25, 2.2, 0.8, 0.22, 0.2)
def steel(m, n, v): return pluck(m, n, v, 0.75, 1.4, 0.35, 0.14, 0.3)
def harp(m, n, v): return pluck(m, n, v, 0.35, 1.5, 0.6, 0.3, 0.9)
def koto(m, n, v):
    y = pluck(m, n, v, 0.85, 2.0, 0.35, 0.09, 0.5, 0.0002)
    return y
def shamisen(m, n, v): return pluck(m, n, v, 0.95, 4.5, 0.25, 0.07, 0.1, 0.0002, buzz=0.35)
def banjo(m, n, v): return pluck(m, n, v, 0.95, 5.0, 0.2, 0.1, 0.1)
def pizz(m, n, v): return pluck(m, n, v, 0.15, 9.0, 0.7, 0.2, 0.15)
def harpsi(m, n, v): return pluck(m, n, v, 1.0, 1.6, 0.12, 0.11, 0.12, kmax=44) * 0.8 + pluck(m + 12, n, v, 1.0, 2.0, 0.12, 0.11, 0.12) * 0.35
def upright(m, n, v):
    y = pluck(m, n, v, 0.12, 2.6, 0.9, 0.25, 0.08)
    return y + np.sin(TAU * mtof(m) * tt(len(y))) * np.exp(-3.0 * tt(len(y))) * 0.35 * v
def sitar(m, n, v): return pluck(m, n, v, 1.05, 1.3, 0.12, 0.06, 0.5, 0.00002, buzz=0.5)
def oud(m, n, v): return pluck(m, n, v, 0.5, 3.4, 0.5, 0.12, 0.15) + 0.5 * pluck(m + 0.06, n, v, 0.5, 3.4, 0.5, 0.13, 0.15)
def ukulele(m, n, v): return pluck(m, n, v, 0.4, 4.2, 0.7, 0.3, 0.1)
def bouzouki(m, n, v): return pluck(m, n, v, 0.85, 2.2, 0.3, 0.12, 0.2) + 0.7 * pluck(m + 12.05, n, v, 0.8, 2.4, 0.3, 0.12, 0.2)
def slap(m, n, v):
    y = pluck(m, n, v, 0.8, 2.6, 0.5, 0.1, 0.05)
    y[:900] += band_noise(900, 1500, 7000, m) * np.exp(-np.arange(900) / 160) * 0.12 * v
    return y
def fingerbass(m, n, v):
    f = mtof(m)
    y = pluck(m, n, v, 0.35, 1.7, 0.8, 0.22, 0.05)
    return y + np.sin(TAU * f * tt(len(y))) * adsr(n, len(y) - n, 0.004, 0.3, 0.5) * 0.45 * v
def surf(m, n, v):
    y = pluck(m, n, v, 0.8, 1.6, 0.3, 0.08, 0.25)
    return y * (1 - 0.45 * (0.5 + 0.5 * np.sin(TAU * 7.2 * tt(len(y)))))


def mallet(m, n, vel, ratios, amps, decs, ring=0.6, knock=0.05):
    f = mtof(m)
    tot = n + int(ring * SR)
    scale = (f / 440) ** 0.35
    y = partials(f, tot, amps, [d * scale for d in decs], ratios)
    k = int(0.006 * SR)
    y[:k] += band_noise(k, 800, 6000, m) * np.exp(-np.arange(k) / 60) * knock
    return y * decayed(tot, 0.05) * vel


def marimba(m, n, v): return mallet(m, n, v, [1, 3.93, 9.2], [1, 0.28, 0.08], [5, 14, 30], 0.3, 0.06)
def xylo(m, n, v): return mallet(m, n, v, [1, 3.0, 6.1, 9.8], [1, 0.45, 0.2, 0.1], [9, 18, 30, 40], 0.15, 0.10)
def vibes(m, n, v):
    y = mallet(m, n, v, [1, 4.0, 10.0], [1, 0.22, 0.05], [1.6, 5, 12], 1.0, 0.02)
    return y * (0.8 + 0.2 * np.sin(TAU * 5.5 * tt(len(y))))
def glock(m, n, v): return mallet(m, n, v, [1, 2.76, 5.4, 8.9], [1, 0.4, 0.2, 0.08], [3.5, 6, 10, 16], 0.9, 0.04)
def musicbox(m, n, v): return mallet(m, n, v, [1, 2.0, 3.01, 5.9, 8.2], [1, 0.35, 0.12, 0.16, 0.06], [2.6, 4, 6, 12, 18], 0.9, 0.05)
def celesta(m, n, v): return mallet(m, n, v, [1, 2.0, 4.0, 6.8], [1, 0.3, 0.22, 0.06], [2.8, 4, 8, 14], 0.8, 0.03)
def kalimba(m, n, v): return mallet(m, n, v, [1, 2.9, 5.8, 9.1], [1, 0.12, 0.10, 0.05], [3.6, 14, 24, 40], 0.5, 0.10)
def toypiano(m, n, v): return mallet(m, n, v, [1, 2.4, 3.9, 6.2, 8.7], [1, 0.5, 0.28, 0.16, 0.1], [4.5, 7, 9, 14, 20], 0.35, 0.09)
def steelpan(m, n, v): return mallet(m, n, v, [1, 2.0, 3.0, 4.05, 5.1], [1, 0.75, 0.22, 0.12, 0.06], [3.2, 4.2, 7, 11, 16], 0.3, 0.05)
def tubular(m, n, v): return mallet(m, n, v, [0.5, 1, 1.5, 2.0, 2.66, 3.4, 4.2], [0.35, 0.9, 0.25, 0.7, 0.4, 0.3, 0.2], [0.8, 1.1, 1.6, 1.8, 2.6, 3.5, 5], 2.0, 0.04)
def glassbell(m, n, v): return mallet(m, n, v, [1, 2.32, 4.25, 6.63, 9.38], [1, 0.35, 0.25, 0.14, 0.08], [2.2, 3.0, 4.5, 7, 10], 1.2, 0.02)
def logs(m, n, v): return mallet(m, n, v, [1, 2.7, 5.3], [1, 0.3, 0.12], [13, 22, 40], 0.1, 0.16)


def epiano(m, n, v):
    f = mtof(m)
    tot = n + int(0.15 * SR)
    t = tt(tot)
    y = np.sin(TAU * f * t + (1.3 * v) * np.exp(-4 * t) * np.sin(TAU * f * t)) * np.exp(-1.2 * t)
    y += 0.22 * np.sin(TAU * f * 14 * t) * np.exp(-18 * t) * (f < 900)
    e = adsr(n, tot - n, 0.003, 0.6, 0.6)
    return y * e * v


def piano(m, n, v):
    f = mtof(m)
    tot = n + int(0.18 * SR)
    ks = range(1, 22)
    y = partials(f, tot, [1 / k ** (1.25 + 0.25 * (1 - v)) * (1 if k % 7 else 0.3) for k in ks], [0.9 + 0.32 * k for k in ks],
                 [k * np.sqrt(1 + 0.0004 * k * k) for k in ks])
    y += 0.6 * partials(f * 1.0009, tot, [1 / k ** 1.4 for k in ks], [1.1 + 0.4 * k for k in ks])
    k = int(0.01 * SR)
    y[:k] += band_noise(k, 300, 4000, m) * np.exp(-np.arange(k) / 120) * 0.08
    return y * adsr(n, tot - n, 0.002, 1.5, 0.75) * v * 0.6


def fmbell(m, n, v):
    f = mtof(m)
    tot = n + int(0.8 * SR)
    t = tt(tot)
    return np.sin(TAU * f * t + 2.2 * np.exp(-3 * t) * np.sin(TAU * f * 3.5 * t)) * np.exp(-2.4 * t) * decayed(tot, 0.06) * v


def fmbass(m, n, v):
    f = mtof(m)
    tot = n + int(0.03 * SR)
    t = tt(tot)
    return np.sin(TAU * f * t + (1.0 + 2.6 * np.exp(-9 * t)) * np.sin(TAU * f * t + 0.7 * np.sin(TAU * 2 * f * t))) * adsr(n, tot - n, 0.003, 0.2, 0.7) * v


def subbass(m, n, v):
    f = mtof(m)
    tot = n + int(0.05 * SR)
    t = tt(tot)
    return np.tanh(1.6 * (np.sin(TAU * f * t) + 0.10 * np.sin(TAU * 2 * f * t))) * adsr(n, tot - n, 0.006, 0.4, 0.8) * v


def synthbass(m, n, v):
    """Two saws, the filter closing."""
    f = mtof(m)
    tot = n + int(0.03 * SR)
    t = tt(tot)
    y = np.zeros(tot)
    for k in range(1, 30):
        if f * k > 9000:
            break
        y += np.sin(TAU * f * k * t + 0.2 * k) / k * np.exp(-t * (0.8 + 0.55 * k)) + 0.5 * np.sin(TAU * f * 1.004 * k * t + k) / k * np.exp(-t * (0.8 + 0.55 * k))
    y += 0.5 * np.sin(TAU * f * t)
    return y * adsr(n, tot - n, 0.003, 0.2, 0.75) * v * 0.7


def acid(m, n, v):
    f = mtof(m)
    tot = n + int(0.02 * SR)
    t = tt(tot)
    fc = 250 + 2400 * np.exp(-t * 9) * v
    y = np.zeros(tot)
    for k in range(1, 46):
        if f * k > 9000:
            break
        r = f * k / fc
        g = 1 / np.sqrt(1 + r ** 8) + 1.6 * np.exp(-((r - 1) / 0.16) ** 2)
        y += np.sin(TAU * f * k * t + k * 0.1) / k * g
    return np.tanh(y * 1.2) * adsr(n, tot - n, 0.002, 0.3, 0.7) * v


def organ(m, n, v, bars=(0.8, 0.3, 1.0, 0.5, 0.3, 0.2, 0.1, 0.15), les=6.4):
    f = mtof(m)
    tot = n + int(0.03 * SR)
    t = tt(tot)
    y = partials(f, tot, bars, None, [0.5, 1.5, 1, 2, 3, 4, 5, 6][:len(bars)])
    k = int(0.006 * SR)
    y[:k] += band_noise(k, 1500, 6000, m) * 0.1 * np.linspace(1, 0, k)
    return y * (1 + 0.12 * np.sin(TAU * les * t)) * adsr(n, tot - n, 0.004, 0.1, 1.0) * v * 0.45


def pipes(m, n, v):
    """A pipe organ: principals at 16, 8, 4, 2 and a mixture."""
    f = mtof(m)
    tot = n + int(0.10 * SR)
    t = tt(tot)
    y = np.zeros(tot)
    for r, a in ((0.5, 0.45), (1, 1.0), (2, 0.65), (3, 0.16), (4, 0.4), (6, 0.12), (8, 0.14)):
        for h, g in ((1, 1.0), (2, 0.32), (3, 0.16), (4, 0.07)):
            fk = f * r * h * (1 + 0.0006 * (r - 1))
            if fk < 12000:
                y += a * g * np.sin(TAU * fk * t + r + h)
    k = int(0.05 * SR)
    y[:k] += band_noise(k, f, f * 6, m) * 0.12 * np.linspace(1, 0, k)
    return y * adsr(n, tot - n, 0.022, 0.1, 1.0) * v * 0.28


def reed(m, n, v, det=0.006, form=1800):
    """Accordion reeds: two, beating."""
    f = mtof(m)
    tot = n + int(0.05 * SR)
    y = saw(f * (1 - det), tot) + saw(f * (1 + det), tot, 0.3) + 0.4 * saw(f * 2, tot, 0.1)
    y = eq(y, [(20, -20), (200, 0), (900, 0), (form, 5), (3200, -2), (6000, -16), (24000, -50)])
    return y * adsr(n, tot - n, 0.025, 0.2, 0.9) * v * 0.3


def melodica(m, n, v): return reed(m, n, v, 0.0005, 1300)


def strings(m, n, v, a=0.07, r=0.16, cut=3800, spread=0.006, voices=5):
    f = mtof(m)
    tot = n + int(r * SR)
    y = np.zeros(tot)
    for k in range(voices):
        d = (k - (voices - 1) / 2) / voices * 2 * spread
        y += saw(vib(f * (1 + d), tot, 0.0035, 5.1 + 0.3 * k, 0.1, k * 1.7), tot, k * 0.23)
    y = eq(y, [(20, -24), (160, -2), (400, 1), (1200, 0), (2600, 1), (cut, -4), (cut * 2, -20), (24000, -60)])
    return y * adsr(n, tot - n, a, 0.3, 0.9) * v / voices


def spicc(m, n, v):
    k = min(n, int(0.11 * SR))
    return strings(m, k, v, 0.008, 0.09, 4600) * 1.3
def tremstr(m, n, v):
    y = strings(m, n, v, 0.05, 0.1)
    return y * (0.62 + 0.38 * np.sign(np.sin(TAU * 11 * tt(len(y)))) * 0.9)
def slowstr(m, n, v): return strings(m, n, v, 0.22, 0.45, 2600, 0.008, 5)
def mellotron(m, n, v):
    y = strings(m, n, v, 0.06, 0.2, 2200, 0.004, 3)
    t = tt(len(y))
    return y * (1 + 0.1 * np.sin(TAU * 4.3 * t))


def brass(m, n, v, a=0.035, bright=1.0):
    f = mtof(m)
    tot = n + int(0.07 * SR)
    t = tt(tot)
    env = adsr(n, tot - n, a, 0.18, 0.75)
    fr = vib(f, tot, 0.003, 5.0, 0.2)
    ph = TAU * np.cumsum(fr) / SR
    y = np.zeros(tot)
    for k in range(1, 18):
        if f * k > 11000:
            break
        y += np.sin(k * ph) / k ** 0.85 * env ** (1 + 0.28 * k / bright)
    return y * v * 0.4


def horn(m, n, v): return brass(m, n, v, 0.06, 0.45)
def stab(m, n, v): return brass(m, min(n, int(0.14 * SR)), v, 0.012, 1.6)
def tuba(m, n, v): return brass(m, n, v, 0.03, 0.35)


def flute(m, n, v, breath=0.10, a=0.04, vb=0.005, h2=0.25, h3=0.10):
    f = mtof(m)
    tot = n + int(0.07 * SR)
    t = tt(tot)
    ph = TAU * np.cumsum(vib(f, tot, vb, 5.2, 0.18)) / SR
    y = np.sin(ph) + h2 * np.sin(2 * ph) + h3 * np.sin(3 * ph)
    y += band_noise(tot, f * 0.8, f * 4, m) * breath * (1 + 2 * np.exp(-t * 30))
    return y * adsr(n, tot - n, a, 0.2, 0.85) * v


def panflute(m, n, v): return flute(m, n, v, 0.28, 0.02, 0.004, 0.08, 0.18)
def whistle(m, n, v): return flute(m, n, v, 0.03, 0.015, 0.006, 0.06, 0.02)
def ocarina(m, n, v): return flute(m, n, v, 0.06, 0.02, 0.004, 0.10, 0.01)
def ney(m, n, v): return flute(m, n, v, 0.45, 0.06, 0.010, 0.35, 0.2)
def recorder(m, n, v): return flute(m, n, v, 0.04, 0.015, 0.002, 0.05, 0.2)


def shaku(m, n, v):
    """A bamboo flute: scooped into, breathy, a slow wide vibrato."""
    f = mtof(m)
    tot = n + int(0.09 * SR)
    t = tt(tot)
    fr = f * (1 - 0.045 * np.exp(-t * 22)) * (1 + 0.010 * np.sin(TAU * 4.4 * t) * np.clip((t - 0.2) * 3, 0, 1))
    ph = TAU * np.cumsum(fr) / SR
    y = np.sin(ph) + 0.3 * np.sin(2 * ph) + 0.06 * np.sin(3 * ph) + band_noise(tot, f, f * 5, m) * 0.3 * (0.6 + 1.5 * np.exp(-t * 18))
    return y * adsr(n, tot - n, 0.04, 0.25, 0.8) * v


def clarinet(m, n, v):
    f = mtof(m)
    tot = n + int(0.05 * SR)
    ph = TAU * np.cumsum(vib(f, tot, 0.002, 5, 0.25)) / SR
    y = sum(np.sin(k * ph) * a for k, a in ((1, 1), (2, 0.05), (3, 0.5), (4, 0.06), (5, 0.28), (7, 0.15), (9, 0.08)) if f * k < 12000)
    return y * adsr(n, tot - n, 0.02, 0.2, 0.9) * v * 0.6


def oboe(m, n, v):
    f = mtof(m)
    tot = n + int(0.05 * SR)
    y = pulse(vib(f, tot, 0.004, 5.3, 0.15), tot, 0.16)
    y = eq(y, [(20, -30), (300, -4), (1000, 4), (1500, 3), (3000, 2), (5000, -12), (24000, -60)])
    return y * adsr(n, tot - n, 0.02, 0.2, 0.9) * v * 0.6


def bassoon(m, n, v):
    f = mtof(m)
    tot = n + int(0.04 * SR)
    y = eq(pulse(f, tot, 0.22), [(20, -20), (90, 0), (450, 4), (1200, -3), (3000, -18), (24000, -60)])
    return y * adsr(n, tot - n, 0.015, 0.15, 0.75) * v * 0.7


def choir(m, n, v, vowel="a"):
    f = mtof(m)
    tot = n + int(0.22 * SR)
    y = np.zeros(tot)
    for k in range(4):
        y += saw(vib(f * (1 + (k - 1.5) * 0.0045), tot, 0.006, 4.8 + 0.35 * k, 0.1, k * 2.1), tot, k * 0.29)
    fm = {"a": [(600, 9), (1040, 7), (2250, 2), (2450, 0)], "o": [(400, 9), (750, 6), (2400, -6)], "u": [(350, 8), (600, 2), (2400, -14)]}[vowel]
    pts = [(20, -30), (150, -8)]
    for hz, g in fm:
        pts += [(hz * 0.82, g - 9), (hz, g), (hz * 1.18, g - 9)]
    pts = sorted(pts) + [(3600, -22), (8000, -40), (24000, -70)]
    return eq(y, pts) * adsr(n, tot - n, 0.09, 0.4, 0.9) * v * 0.16


def choir_o(m, n, v): return choir(m, n, v, "o")


def supersaw(m, n, v, cut=6000, a=0.006, det=0.010, voices=7):
    f = mtof(m)
    tot = n + int(0.08 * SR)
    y = sum(saw(f * (1 + (k - (voices - 1) / 2) / voices * 2 * det), tot, k * 0.37) for k in range(voices))
    y = eq(y, [(20, -30), (120, -4), (300, 0), (cut, -2), (cut * 2, -18), (24000, -50)])
    return y * adsr(n, tot - n, a, 0.25, 0.75) * v / voices * 1.6


def synthpad(m, n, v): return supersaw(m, n, v, 1700, 0.12, 0.007, 5)
def pluckpad(m, n, v): return synthbass(m, n, v)


def moog(m, n, v):
    f = mtof(m)
    tot = n + int(0.06 * SR)
    t = tt(tot)
    fr = vib(f, tot, 0.006, 5.5, 0.2) * (1 - 0.03 * np.exp(-t * 35))
    y = saw(fr, tot) + 0.7 * saw(fr * 1.006, tot, 0.4) + 0.4 * pulse(fr * 0.5, tot, 0.5)
    y = eq(y, [(20, -20), (100, -2), (900, 2), (2200, 0), (4200, -12), (9000, -36), (24000, -70)])
    return y * adsr(n, tot - n, 0.012, 0.25, 0.8) * v * 0.4


def theremin(m, n, v):
    f = mtof(m)
    tot = n + int(0.12 * SR)
    t = tt(tot)
    fr = f * (1 - 0.08 * np.exp(-t * 16)) * (1 + 0.012 * np.sin(TAU * 6.0 * t) * np.clip(t * 5, 0, 1))
    ph = TAU * np.cumsum(fr) / SR
    return (np.sin(ph) + 0.22 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)) * adsr(n, tot - n, 0.06, 0.3, 0.9) * v


def chip(m, n, v, w=0.25):
    f = mtof(m)
    e = adsr(n, 60, 0.001, 0.10, 0.6)
    return np.round(pulse(vib(f, n + 60, 0.006, 6, 0.2), n + 60, w) * e * 15) / 15 * v * 0.8
def chip12(m, n, v): return chip(m, n, v, 0.125)
def chip50(m, n, v): return chip(m, n, v, 0.5)
def chiptri(m, n, v):
    f = mtof(m)
    t = tt(n + 40)
    y = np.round((4 * np.abs(np.mod(f * t, 1) - 0.5) - 1) * 7.5) / 7.5
    e = np.ones(n + 40)
    e[n:] = np.linspace(1, 0, 40)
    e[:30] = np.linspace(0, 1, 30)
    return y * e * v
def chiparp(m, n, v):
    """The old trick: a chord on one voice, its tones in turn fifty times a second (here the octave)."""
    seg = SR // 50
    y = np.zeros(n + 40)
    for i in range(0, n, seg):
        k = min(seg, n - i)
        y[i:i + k] = pulse(mtof(m + (12 if (i // seg) % 2 else 0)), k, 0.5)
    e = adsr(n, 40, 0.001, 0.12, 0.4)
    return np.round(y * e * 15) / 15 * v * 0.7


def digeridoo(m, n, v):
    f = mtof(m)
    tot = n + int(0.06 * SR)
    t = tt(tot)
    y = np.zeros(tot)
    wob = 500 + 350 * np.sin(TAU * 2.3 * t) + 120 * np.sin(TAU * 7.1 * t)
    for k in range(1, 26):
        fk = f * k
        y += np.sin(TAU * fk * t + k * k * 0.2) / k ** 0.6 * (0.25 + np.exp(-((fk - wob) / 170) ** 2) + 0.5 * np.exp(-((fk - wob * 2.4) / 260) ** 2))
    return y * adsr(n, tot - n, 0.03, 0.2, 0.9) * v * 0.35


def wah(m, n, v):
    """A clavinet through a wah."""
    f = mtof(m)
    tot = n + int(0.03 * SR)
    t = tt(tot)
    fc = 500 + 1900 * np.abs(np.sin(np.pi * np.minimum(t / 0.16, 1)))
    y = np.zeros(tot)
    for k in range(1, 30):
        if f * k > 9000:
            break
        y += np.sin(TAU * f * k * t + k) * np.sin(np.pi * k * 0.13) / k ** 0.5 * np.exp(-t * (3 + 0.2 * k)) * (0.15 + 1.5 * np.exp(-((f * k - fc) / 420) ** 2))
    return y * adsr(n, tot - n, 0.002, 0.2, 0.7) * v


def guitar_ring(m, n, v, det=0.002):
    f = mtof(m)
    y = saw(f * (1 + det), n) * 0.55 + saw(f * (1 - det * 0.8), n) * 0.45
    t = tt(n)
    e = np.maximum(np.exp(-1.1 * t), 0.5)
    e[:144] *= np.linspace(0, 1, 144)
    g = int(n * 0.93)
    e[g:] *= np.linspace(1, 0, n - g) ** 1.5
    return y * e * v


def guitar_mute(m, n, v):
    f, t = mtof(m), tt(n)
    y = np.zeros(n)
    for k in range(1, 40):
        if f * k > 9000:
            break
        y += np.sin(TAU * f * k * t + k * 0.7) / k * np.exp(-t * (7 + 2.2 * k))
    e = np.ones(n)
    e[-400:] = np.linspace(1, 0, 400)
    return y * e * v


def fuzzbass(m, n, v):
    f = mtof(m)
    tot = n + int(0.02 * SR)
    y = np.tanh(3.5 * (saw(f, tot) + 0.6 * np.sin(TAU * f * tt(tot))))
    return eq(y, [(20, -20), (40, 0), (300, 0), (900, 2), (2400, -4), (5000, -20), (24000, -70)]) * adsr(n, tot - n, 0.003, 0.2, 0.85) * v * 0.6


# -- drums: fn(vel) -> samples, the same every time -------------------------------------------------
def sweep(n, f0, f1, k):
    return np.sin(TAU * np.cumsum(f1 + (f0 - f1) * np.exp(-tt(n) * k)) / SR)


def fin(y, ms=20):
    k = min(len(y), int(ms * SR / 1000))
    y = y.copy()
    y[-k:] *= np.linspace(1, 0, k)
    return y


def d_kick():
    n = int(0.26 * SR); t = tt(n)
    y = sweep(n, 175, 46, 42) * np.exp(-t * 13)
    y[:200] += white(200, 1) * 0.3 * np.linspace(1, 0, 200)
    return fin(np.tanh(y * 1.9))
def d_kick808():
    n = int(0.55 * SR); t = tt(n)
    return fin(np.tanh(1.3 * sweep(n, 130, 44, 30) * np.exp(-t * 5.5)))
def d_kick909():
    n = int(0.32 * SR); t = tt(n)
    y = sweep(n, 320, 50, 55) * np.exp(-t * 10)
    y[:90] += white(90, 2) * 0.5
    return fin(np.tanh(y * 2.4))
def d_kicksoft():
    n = int(0.22 * SR); t = tt(n)
    return fin(sweep(n, 95, 52, 25) * np.exp(-t * 16))
def d_boomkick():
    n = int(0.7 * SR); t = tt(n)
    return fin(np.tanh(1.5 * sweep(n, 110, 38, 18) * np.exp(-t * 4.2)) + band_noise(n, 60, 700, 3) * np.exp(-t * 22) * 0.18)
def d_taiko():
    n = int(0.8 * SR); t = tt(n)
    y = sweep(n, 120, 68, 14) * np.exp(-t * 5) + 0.4 * sweep(n, 240, 150, 20) * np.exp(-t * 9)
    return fin(np.tanh(1.3 * (y + band_noise(n, 150, 2500, 4) * np.exp(-t * 45) * 0.35)))
def d_taikohi():
    n = int(0.4 * SR); t = tt(n)
    return fin(sweep(n, 230, 165, 18) * np.exp(-t * 11) + band_noise(n, 500, 5000, 5) * np.exp(-t * 60) * 0.35)
def d_timp(): 
    n = int(1.2 * SR); t = tt(n)
    return fin(partials(73.4, n, [1, 0.5, 0.35, 0.2], [2.4, 3.5, 5, 7], [1, 1.5, 1.98, 2.44]) + band_noise(n, 80, 900, 6) * np.exp(-t * 40) * 0.2)
def d_snare():
    n = int(0.26 * SR); t = tt(n)
    b = sweep(n, 278, 188, 60) * np.exp(-t * 24) * 0.8 + np.sin(TAU * 332 * t) * np.exp(-t * 34) * 0.25
    return fin(np.tanh(1.4 * (band_noise(n, 700, 11000, 7) * 0.4 * (np.exp(-t * 17) + 0.5 * np.exp(-t * 60)) + b)))
def d_gated():
    n = int(0.30 * SR); t = tt(n)
    e = np.where(t < 0.2, 0.55 + 0.45 * np.exp(-t * 25), np.maximum(0, 0.55 * (1 - (t - 0.2) / 0.05)))
    return fin(np.tanh(1.6 * (band_noise(n, 400, 9000, 8) * 0.45 * e + sweep(n, 260, 180, 50) * np.exp(-t * 20) * 0.8)))
def d_clap():
    n = int(0.28 * SR); t = tt(n)
    e = sum(np.where(t >= d, np.exp(-(t - d) * (110 if d < 0.03 else 18)), 0) for d in (0, 0.011, 0.022, 0.034))
    return fin(band_noise(n, 900, 5200, 9) * e * 0.5)
def d_brush():
    n = int(0.22 * SR); t = tt(n)
    return fin(band_noise(n, 1800, 9000, 10) * np.exp(-t * 14) * np.minimum(t / 0.012, 1) * 0.5)
def d_swish():
    n = int(0.3 * SR); t = tt(n)
    return fin(band_noise(n, 2500, 8000, 11) * np.sin(np.pi * t / 0.3) ** 1.5 * 0.35)
def d_rim():
    n = int(0.06 * SR); t = tt(n)
    return fin((np.sin(TAU * 1700 * t) + 0.7 * np.sin(TAU * 480 * t)) * np.exp(-t * 90))
def d_tightsnare():
    n = int(0.14 * SR); t = tt(n)
    return fin(np.tanh(1.8 * (band_noise(n, 1200, 10000, 12) * np.exp(-t * 30) * 0.5 + sweep(n, 330, 210, 70) * np.exp(-t * 35))))
def d_roll():
    n = int(0.22 * SR); t = tt(n)
    e = sum(np.where(t >= d, np.exp(-(t - d) * 60), 0) for d in np.arange(0, 0.2, 0.033))
    return fin(band_noise(n, 600, 9000, 13) * e * 0.3)
def d_chipkick():
    n = int(0.14 * SR); t = tt(n)
    return fin(np.round(np.sign(sweep(n, 220, 45, 32)) * np.exp(-t * 14) * 7) / 7 * 0.8, 4)
def d_chipsnare():
    n = int(0.13 * SR); t = tt(n)
    return fin(np.round(np.repeat(white(n // 5 + 1, 14), 5)[:n] * 0.5 * np.exp(-t * 18) * 7) / 7, 4)
def d_chiphat():
    n = int(0.04 * SR); t = tt(n)
    return fin(np.round(np.repeat(white(n // 2 + 1, 15), 2)[:n] * 0.5 * np.exp(-t * 70) * 7) / 7, 4)
def d_hat():
    n = int(0.09 * SR); t = tt(n)
    return fin(band_noise(n, 6500, 16000, 16) * np.exp(-t * 48) * 0.6)
def d_openhat():
    n = int(0.35 * SR); t = tt(n)
    return fin(band_noise(n, 6000, 15000, 17) * np.exp(-t * 10) * 0.5)
def d_ride():
    n = int(0.6 * SR); t = tt(n)
    return fin(band_noise(n, 5000, 13000, 18) * np.exp(-t * 7) * 0.25 + partials(3100, n, [0.3, 0.25, 0.2], [9, 10, 12], [1, 1.47, 2.09]))
def d_shaker():
    n = int(0.09 * SR); t = tt(n)
    return fin(band_noise(n, 4500, 11000, 19) * np.sin(np.pi * np.minimum(t / 0.085, 1)) ** 2 * 0.5)
def d_tamb():
    n = int(0.2 * SR); t = tt(n)
    return fin(band_noise(n, 7000, 15000, 20) * np.exp(-t * 20) * 0.5 + partials(6200, n, [0.25, 0.2, 0.2], [22, 25, 28], [1, 1.23, 1.61]))
def d_triangle():
    n = int(0.9 * SR)
    return fin(partials(3900, n, [0.4, 0.3, 0.25, 0.15], [4, 5, 6, 8], [1, 1.41, 1.93, 2.7]))
def d_wood():
    n = int(0.1 * SR); t = tt(n)
    return fin(np.sin(TAU * 1050 * t) * np.exp(-t * 55) + 0.5 * np.sin(TAU * 2350 * t) * np.exp(-t * 75))
def d_woodlo():
    n = int(0.12 * SR); t = tt(n)
    return fin(np.sin(TAU * 620 * t) * np.exp(-t * 45) + 0.4 * np.sin(TAU * 1480 * t) * np.exp(-t * 60))
def d_clave():
    n = int(0.1 * SR); t = tt(n)
    return fin(np.sin(TAU * 2500 * t) * np.exp(-t * 60))
def d_cowbell():
    n = int(0.25 * SR); t = tt(n)
    return fin(np.tanh(2 * (np.sin(TAU * 562 * t) + np.sin(TAU * 845 * t))) * np.exp(-t * 16) * 0.5)
def d_conga():
    n = int(0.3 * SR); t = tt(n)
    return fin(sweep(n, 230, 205, 30) * np.exp(-t * 14) + band_noise(n, 800, 4000, 21) * np.exp(-t * 120) * 0.2)
def d_congahi():
    n = int(0.2 * SR); t = tt(n)
    return fin(sweep(n, 350, 320, 30) * np.exp(-t * 20) + band_noise(n, 1200, 6000, 22) * np.exp(-t * 90) * 0.4)
def d_dum():
    n = int(0.45 * SR); t = tt(n)
    return fin(sweep(n, 130, 88, 20) * np.exp(-t * 9) + band_noise(n, 300, 2000, 23) * np.exp(-t * 80) * 0.2)
def d_tek():
    n = int(0.12 * SR); t = tt(n)
    return fin(band_noise(n, 1500, 8000, 24) * np.exp(-t * 45) * 0.5 + np.sin(TAU * 720 * t) * np.exp(-t * 60) * 0.5)
def d_anvil():
    n = int(0.6 * SR); t = tt(n)
    return fin(partials(1180, n, [0.5, 0.45, 0.4, 0.35, 0.25], [7, 8, 9, 12, 16], [1, 1.34, 1.83, 2.61, 3.7]) + band_noise(n, 3000, 12000, 25) * np.exp(-t * 60) * 0.4)
def d_metal():
    n = int(0.4 * SR); t = tt(n)
    return fin(partials(310, n, [0.5, 0.4, 0.5, 0.3, 0.3], [9, 10, 11, 13, 18], [1, 1.51, 2.31, 3.17, 4.83]) + band_noise(n, 800, 9000, 26) * np.exp(-t * 35) * 0.5)
def d_tick():
    n = int(0.03 * SR); t = tt(n)
    return fin(np.sin(TAU * 3400 * t) * np.exp(-t * 200) + white(n, 27) * np.exp(-t * 500) * 0.5, 4)
def d_tock():
    n = int(0.04 * SR); t = tt(n)
    return fin(np.sin(TAU * 1900 * t) * np.exp(-t * 160) + white(n, 28) * np.exp(-t * 500) * 0.4, 4)
def d_ratchet():
    n = int(0.16 * SR); t = tt(n)
    return fin(sum(np.where(t >= d, np.exp(-(t - d) * 400) * np.sin(TAU * 2600 * (t - d)), 0) for d in np.arange(0, 0.15, 0.022)) * 0.7)
def d_chime():
    n = int(0.8 * SR); t = tt(n)
    return fin(partials(5200, n, [0.3, 0.3, 0.2], [5, 6, 8], [1, 1.21, 1.53]) + band_noise(n, 8000, 15000, 29) * np.exp(-t * 30) * 0.1)
def d_icecrack():
    n = int(0.2 * SR); t = tt(n)
    e = sum(np.where(t >= d, np.exp(-(t - d) * 220), 0) * a for d, a in ((0, 1), (0.013, 0.6), (0.031, 0.8), (0.06, 0.4)))
    return fin(band_noise(n, 2500, 12000, 30) * e * 0.5)
def d_blip():
    n = int(0.07 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(500 + 1500 * t / 0.07) / SR) * np.exp(-t * 35))
def d_drop():
    n = int(0.12 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(700 + 900 * (t / 0.12) ** 2) / SR) * np.sin(np.pi * t / 0.12) * np.exp(-t * 14))
def d_zap():
    n = int(0.15 * SR); t = tt(n)
    return fin(np.sign(sweep(n, 2600, 120, 30)) * np.exp(-t * 22) * 0.4)
def d_glitch():
    n = int(0.06 * SR)
    return fin(np.sign(np.sin(TAU * np.repeat(np.random.default_rng(31).uniform(300, 5000, 12), n // 12 + 1)[:n] * tt(n))) * 0.4, 4)
def d_pot():
    n = int(0.3 * SR)
    return fin(partials(740, n, [0.6, 0.4, 0.3, 0.2], [14, 16, 20, 26], [1, 1.47, 2.09, 2.9]))
def d_spoon():
    n = int(0.08 * SR); t = tt(n)
    return fin(partials(2900, n, [0.5, 0.4, 0.3], [60, 70, 80], [1, 1.31, 1.87]))
def d_cajon():
    n = int(0.2 * SR); t = tt(n)
    return fin(sweep(n, 120, 78, 30) * np.exp(-t * 18) + band_noise(n, 300, 1800, 32) * np.exp(-t * 60) * 0.25)
def d_cajonslap():
    n = int(0.14 * SR); t = tt(n)
    return fin(band_noise(n, 1200, 8000, 33) * np.exp(-t * 38) * 0.5 + np.sin(TAU * 260 * t) * np.exp(-t * 45) * 0.5)
def d_tomlo():
    n = int(0.45 * SR); t = tt(n)
    return fin(sweep(n, 130, 84, 12) * np.exp(-t * 8) + band_noise(n, 400, 3000, 34) * np.exp(-t * 60) * 0.12)
def d_tomhi():
    n = int(0.35 * SR); t = tt(n)
    return fin(sweep(n, 210, 142, 14) * np.exp(-t * 10) + band_noise(n, 600, 4000, 35) * np.exp(-t * 60) * 0.12)
def d_crash():
    n = int(1.9 * SR); t = tt(n)
    return fin(band_noise(n, 2500, 12000, 36) * np.exp(-t * 2.4) * 0.5, 250)
def d_gong():
    n = int(2.4 * SR); t = tt(n)
    return fin(partials(98, n, [0.6, 0.5, 0.5, 0.4, 0.35, 0.3, 0.25], [1.2, 1.4, 1.6, 1.9, 2.3, 2.8, 3.5], [1, 1.48, 2.13, 2.71, 3.44, 4.6, 6.1]) * np.minimum(t / 0.03, 1), 300)
def d_swell():
    n = int(0.9 * SR); t = tt(n)
    return fin(band_noise(n, 2500, 12000, 37) * (t / 0.9) ** 2.5 * 0.4, 30)
def d_thunder():
    n = int(1.6 * SR); t = tt(n)
    return fin(band_noise(n, 30, 260, 38) * np.exp(-t * 2.2) * np.minimum(t / 0.05, 1) * (0.7 + 0.3 * np.sin(TAU * 5 * t)) * 0.8, 200)
def d_snap():
    n = int(0.1 * SR); t = tt(n)
    return fin(band_noise(n, 1300, 4200, 39) * (np.exp(-t * 60) + 0.6 * np.where(t > 0.008, np.exp(-(t - 0.008) * 90), 0)) * 0.5)


@lru_cache(None)
def drum(name):
    y = globals()["d_" + name]().copy()
    if name in ("timp", "gong", "chime", "triangle", "ride", "pot", "spoon", "tamb"):      # sums of sines: no step at the start
        y[:60] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, 60))
    return y


@lru_cache(6000)
def note(inst, m, n, vq):
    return globals()[inst](m, n, vq / 8.0)


def clear_notes():
    note.cache_clear()


# -- whole loops ----------------------------------------------------------------------------------
def add(buf, at, x):
    n = len(buf)
    at %= n
    while len(x) > 0:
        k = min(len(x), n - at)
        buf[at:at + k] += x[:k]
        x = x[k:]
        at = 0


def rms_on(x):
    """RMS over where it plays."""
    a = np.abs(x)
    pk = a.max()
    if pk < 1e-9:
        return 1.0
    on = a > pk * 0.03
    return np.sqrt(np.mean(x[on] ** 2)) + 1e-9


def drive(x, g, bias=0.1, os=4):
    n = len(x)
    X = rfft(x)
    Y = np.zeros(n * os // 2 + 1, complex)
    Y[:len(X)] = X
    up = irfft(Y, n * os) * os
    up = np.tanh(up * g + bias) - np.tanh(bias)
    D = rfft(up)[:n // 2 + 1] / os
    D[0] = 0
    return irfft(D, n)


CAB = [(20, -60), (70, -24), (95, -6), (130, 2), (220, 0), (420, -4), (900, -1), (1700, 3), (2600, 4.5), (3800, 1), (5000, -8), (7000, -26), (12000, -60), (24000, -90)]
TIGHT = [(20, -50), (80, -16), (140, -3), (300, 0), (800, 4), (2500, 3), (6000, -2), (24000, -20)]
TWANG = [(20, -60), (90, -20), (160, -3), (300, 0), (700, -2), (1800, 3), (3200, 4), (5200, 0), (8000, -16), (24000, -70)]


def amp(x, g, cab=CAB):
    pk = np.sqrt(np.mean(x ** 2)) + 1e-9
    return eq(drive(eq(x / pk * 0.18, TIGHT), g), cab)


def pan(x, p):
    a = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1) * 1.131


def chorus(x, depth=0.0025, rate=0.6, cycles=None):
    """Stereo: the loop read back a little early and late, round a whole number of cycles."""
    n = len(x)
    c = max(1, round(rate * n / SR)) if cycles is None else cycles
    i = np.arange(n)
    out = []
    for ph in (0, np.pi / 2):
        off = (0.008 + depth * np.sin(TAU * c * i / n + ph)) * SR
        p = (i - off) % n
        k = p.astype(int)
        fr = p - k
        out.append(x * 0.6 + 0.6 * (x[k] * (1 - fr) + x[(k + 1) % n] * fr))
    return np.stack(out, 1)


def tremolo(x, depth, rate, n_cycles=None):
    n = len(x)
    c = max(1, round(rate * n / SR))
    return x * (1 - depth * (0.5 + 0.5 * np.sin(TAU * c * np.arange(n) / n)))


@lru_cache(8)
def _ir(secs, bright, dark, seed):
    k = int(secs * SR * 1.25)
    t = tt(k)
    out = []
    for ch in range(2):
        h = white(k, seed + ch) * np.exp(-t * 6.9 / secs)
        h[:int(0.004 * SR)] *= np.linspace(0, 1, int(0.004 * SR))
        h = eq(h, [(20, -40), (dark, -6), (dark * 2.2, 0), (bright, 0), (bright * 2, -12), (24000, -40)])
        out.append(h / np.sqrt(np.sum(h ** 2)))
    return out


def reverb(x, secs, bright=5000, dark=160, pre=0.012, seed=5):
    """x mono or stereo -> stereo, wet only. Circular."""
    n = len(x)
    l, r = (x, x) if x.ndim == 1 else (x[:, 0], x[:, 1])
    out = []
    for ch, (src, h) in enumerate(zip((l, r), _ir(secs, bright, dark, seed))):
        hb = np.zeros(n)
        p = int(pre * SR)
        m = min(len(h), n - p)
        hb[p:p + m] = h[:m]
        out.append(irfft(rfft(src) * rfft(hb), n))
    return np.stack(out, 1)


def delay(x, samples, fb, taps, bright=5000):
    """A ping-pong echo of a mono part -> stereo, wet only."""
    out = np.zeros((len(x), 2))
    y = x
    for k in range(1, taps + 1):
        y = lp(np.roll(y, samples), bright, 12) * fb
        out += pan(y, -0.7 if k % 2 else 0.7)
    return out


def duck(kicks, n, depth, secs):
    g = np.ones(n)
    k = int(secs * SR)
    dip = 1 - depth * np.exp(-np.arange(k) / (k * 0.35))
    for at in kicks:
        i = (at + np.arange(k)) % n
        g[i] = np.minimum(g[i], dip)
    return g


def limiter(x, ceil):
    """A look-ahead limiter on a circular stereo loop."""
    n = len(x)
    b = 48
    k = int(np.ceil(n / b))
    pk = np.zeros(k * b)
    pk[:n] = np.max(np.abs(x), axis=1)
    g = np.minimum(1.0, ceil / np.maximum(pk.reshape(k, b).max(1), 1e-9))
    w = 12                                                  # 12 ms either side
    m = g.copy()
    for s in range(-w, w + 1):
        m = np.minimum(m, np.roll(g, s))
    h = np.hanning(2 * w + 3)[1:-1]
    h /= h.sum()
    sm = sum(np.roll(m, s) * h[s + w] for s in range(-w, w + 1))
    i = np.arange(n) / b - 0.5
    lo = np.floor(i).astype(int)
    fr = i - lo
    gg = sm[lo % k] * (1 - fr) + sm[(lo + 1) % k] * fr
    return np.clip(x * gg[:, None], -ceil * 1.02, ceil * 1.02)


@lru_cache(16)
def _kcurve(n):
    f = np.maximum(freqs(n), 1e-3)
    return (10 ** (4.0 / 20 / (1 + (1500 / f) ** 2.4)) / np.sqrt(1 + (45 / f) ** 4)).astype(np.float32)


def kweight(x):
    """Stereo in, stereo out."""
    n = len(x)
    return np.stack([irfft(rfft(x[:, c]) * _kcurve(n), n) for c in range(2)], 1)


def lufs_k(k):
    """Of something already K-weighted (which adds up: a sum's is the sum of them)."""
    p = k[:, 0].astype(float) ** 2 + k[:, 1].astype(float) ** 2
    b = int(0.4 * SR)
    h = b // 4
    c = np.cumsum(np.concatenate([[0], p]))
    i = np.arange(0, max(1, len(p) - b), h)
    e = (c[np.minimum(i + b, len(p))] - c[i]) / b
    l = -0.691 + 10 * np.log10(np.maximum(e, 1e-12))
    e = e[l > -70]
    if not len(e):
        return -99.0
    g = -0.691 + 10 * np.log10(e.mean()) - 10
    e = e[-0.691 + 10 * np.log10(e) > g]
    return -0.691 + 10 * np.log10(e.mean())


def lufs(x):
    """BS.1770 near enough (checked against ffmpeg's): gated 400 ms blocks."""
    return lufs_k(kweight(x))


# -- the instruments of the themes from 20 on ---------------------------------------------------------
def chipduty(m, n, v):
    """A pulse whose width walks from thin to square while it is held, vibrato late."""
    f = mtof(m)
    N = n + 60
    t = tt(N)
    fr = vib(f, N, 0.008, 6.5, 0.14)
    w = np.clip(0.125 + np.floor(t * 18) * 0.0625, 0.125, 0.5)
    ph = np.cumsum(fr * np.ones(N)) / SR
    y = np.zeros(N)
    for k in range(1, 34):
        if f * k > 14000:
            break
        y += np.sin(np.pi * k * w) / k * np.cos(TAU * k * ph)
    return np.round(y * adsr(n, 60, 0.001, 0.12, 0.65) * 15) / 15 * v * 0.8


def arp3(m, n, v):
    """One voice going round a fifth and an octave sixty times a second."""
    seg = SR // 60
    y = np.zeros(n + 40)
    for i in range(0, n, seg):
        k = min(seg, n - i)
        y[i:i + k] = pulse(mtof(m + (0, 7, 12)[(i // seg) % 3]), k, 0.25)
    return np.round(y * adsr(n, 40, 0.001, 0.2, 0.5) * 15) / 15 * v * 0.6


def wave4(m, n, v):
    """Thirty-two steps of four bits, as a wave table."""
    f = mtof(m)
    t = tt(n + 60)
    tab = np.round((np.sin(TAU * np.arange(32) / 32) + 0.55 * np.sin(TAU * 3 * np.arange(32) / 32 + 0.6) + 0.3 * np.sin(TAU * 5 * np.arange(32) / 32)) * 4.5) / 7.5
    ph = np.mod(f * t, 1) * 32
    i = ph.astype(int) % 32
    fr = ph - np.floor(ph)
    y = tab[i] * (1 - fr ** 8) + tab[(i + 1) % 32] * fr ** 8
    return y * adsr(n, 60, 0.002, 0.3, 0.7) * v * 0.7


def fmbrass(m, n, v):
    f = mtof(m)
    tot = n + int(0.07 * SR)
    t = tt(tot)
    ix = (0.6 + 2.6 * (1 - np.exp(-t * 28)) * (0.55 + 0.45 * np.exp(-t * 3))) * v
    fr = vib(f, tot, 0.005, 5.6, 0.25)
    ph = TAU * np.cumsum(fr * np.ones(tot)) / SR
    return (np.sin(ph + ix * np.sin(ph)) + 0.5 * np.sin(ph * 1.003 + ix * 0.8 * np.sin(ph * 1.003))) * adsr(n, tot - n, 0.022, 0.25, 0.8) * v * 0.6


def fmslap(m, n, v):
    f = mtof(m)
    tot = n + int(0.04 * SR)
    t = tt(tot)
    y = np.sin(TAU * f * t + 3.6 * np.exp(-t * 16) * np.sin(TAU * f * 3 * t) + 1.2 * np.exp(-t * 5) * np.sin(TAU * f * t))
    y[:400] += band_noise(400, 1500, 7000, 3) * np.linspace(1, 0, 400) * 0.25
    return y * adsr(n, tot - n, 0.002, 0.25, 0.55) * v


def fmep(m, n, v):
    f = mtof(m)
    tot = n + int(0.2 * SR)
    t = tt(tot)
    return (np.sin(TAU * f * t + 1.1 * v * np.exp(-t * 3) * np.sin(TAU * f * t)) + 0.35 * np.sin(TAU * f * t + 2 * np.exp(-t * 14) * np.sin(TAU * f * 14 * t))) * adsr(n, tot - n, 0.002, 0.8, 0.5) * v * 0.7


def fmclav(m, n, v):
    f = mtof(m)
    tot = n + int(0.03 * SR)
    t = tt(tot)
    return np.sin(TAU * f * t + 4.2 * np.exp(-t * 9) * np.sin(TAU * f * 4 * t + 0.6 * np.sin(TAU * f * t))) * adsr(n, tot - n, 0.001, 0.15, 0.5) * v


def reese(m, n, v):
    f = mtof(m)
    tot = n + int(0.06 * SR)
    t = tt(tot)
    y = sum(saw(f * d, tot, k * 0.31) for k, d in enumerate((0.991, 1.0, 1.0095, 0.502)))
    return eq(y, [(20, -6), (60, 2), (220, 0), (600, -8), (1400, -20), (6000, -50), (24000, -80)]) * adsr(n, tot - n, 0.01, 0.4, 0.85) * v * 0.4


def warmpad(m, n, v):
    f = mtof(m)
    tot = n + int(0.4 * SR)
    y = sum(saw(vib(f * d, tot, 0.003, 0.7 + 0.3 * k, 0.0, k), tot, k * 0.21) for k, d in enumerate((0.995, 1.0, 1.006, 2.003)))
    return eq(y, [(20, -20), (150, -2), (500, 0), (1300, -6), (3500, -20), (9000, -50), (24000, -80)]) * adsr(n, tot - n, 0.18, 0.5, 0.85) * v * 0.3


def harmonica(m, n, v):
    y = reed(m, n, v, 0.003, 1500)
    return y * (1 - 0.25 * (0.5 + 0.5 * np.sin(TAU * 5.2 * tt(len(y)))))


def d_dpcmkick():
    n = int(0.16 * SR); t = tt(n)
    y = np.sin(TAU * np.cumsum(50 + 190 * np.exp(-t * 34)) / SR) * np.exp(-t * 16)
    return fin(np.round(np.repeat(y[::4], 4)[:n] * 12) / 12, 4)
def d_dpcmsnare():
    n = int(0.18 * SR); t = tt(n)
    y = white(n, 41) * np.exp(-t * 20) * 0.5 + np.sin(TAU * 190 * t) * np.exp(-t * 26) * 0.6
    return fin(np.round(np.repeat(y[::4], 4)[:n] * 10) / 10, 4)
def d_pcmsnare():
    n = int(0.3 * SR); t = tt(n)
    return fin(np.tanh(1.5 * (band_noise(n, 300, 7500, 42) * (np.exp(-t * 13) * 0.55 + (t < 0.14) * 0.14) + sweep(n, 260, 175, 40) * np.exp(-t * 22))), 8)
def d_orchhit():
    n = int(0.5 * SR); t = tt(n)
    y = sum(saw(130.8 * r, n, i * 0.2) for i, r in enumerate((0.5, 1, 1.5, 2, 2.4, 3))) * 0.16
    return fin(eq(y, [(20, -6), (200, 0), (3000, 0), (7000, -18), (24000, -60)]) * np.exp(-t * 8) * np.minimum(t / 0.004, 1), 30)
def d_break():
    n = int(0.16 * SR); t = tt(n)
    return fin(np.tanh(1.8 * (band_noise(n, 500, 8500, 43) * np.exp(-t * 24) * 0.6 + sweep(n, 300, 190, 60) * np.exp(-t * 28) * 0.7)), 6)
def d_ghost():
    n = int(0.07 * SR); t = tt(n)
    return fin(band_noise(n, 900, 7000, 44) * np.exp(-t * 55) * 0.5, 4)
def d_breakkick():
    n = int(0.2 * SR); t = tt(n)
    return fin(np.tanh(1.6 * sweep(n, 210, 52, 34)) * np.exp(-t * 15) + band_noise(n, 1000, 5000, 45) * np.exp(-t * 120) * 0.2)
def d_bonk():
    n = int(0.12 * SR); t = tt(n)
    return fin(sweep(n, 520, 300, 30) * np.exp(-t * 26) + 0.4 * np.sin(TAU * 1250 * t) * np.exp(-t * 50))
def d_boing():
    n = int(0.22 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(190 + 320 * (t / 0.22) + 40 * np.sin(TAU * 26 * t)) / SR) * np.exp(-t * 13))
def d_beepkick():
    n = int(0.09 * SR); t = tt(n)
    return fin(np.sign(sweep(n, 300, 90, 40)) * np.exp(-t * 26) * 0.6, 4)
def d_wavenoise():
    n = int(0.1 * SR); t = tt(n)
    return fin(np.round(np.repeat(white(n // 9 + 1, 46), 9)[:n] * np.exp(-t * 28) * 5) / 5 * 0.6, 4)
def d_wavehat():
    n = int(0.03 * SR); t = tt(n)
    return fin(np.round(np.repeat(white(n // 3 + 1, 47), 3)[:n] * np.exp(-t * 90) * 5) / 5 * 0.5, 4)


def beep(m, n, v):
    f = mtof(m)
    e = adsr(n, 200, 0.002, 1.0, 0.95)
    t = tt(len(e))
    return (np.sin(TAU * f * t) + 0.12 * np.sin(TAU * 3 * f * t)) * e * v * 0.8


def dial(m, n, v):
    """Two tones at once, as a line sends them."""
    f = mtof(m)
    e = adsr(n, 200, 0.003, 1.0, 0.95)
    t = tt(len(e))
    return (np.sin(TAU * f * t) + 0.7 * np.sin(TAU * f * 1.498 * t)) * np.sign(0.2 + np.sin(TAU * 18 * t)) * e * v * 0.5


def kazoo(m, n, v):
    f = mtof(m)
    tot = n + int(0.05 * SR)
    t = tt(tot)
    fr = vib(f, tot, 0.012, 5.5, 0.1) * (1 - 0.05 * np.exp(-t * 22))
    y = np.tanh(2.2 * saw(fr, tot)) * (0.75 + 0.25 * np.sin(TAU * 31 * t))
    y = eq(y, [(20, -30), (250, -8), (700, 2), (1400, 5), (2600, 3), (4500, -6), (8000, -26), (24000, -60)])
    return y * adsr(n, tot - n, 0.03, 0.2, 0.9) * v * 0.5


def jawharp(m, n, v):
    f = mtof(m)
    tot = n + int(0.25 * SR)
    t = tt(tot)
    wob = 500 + 1500 * (0.5 + 0.5 * np.sin(TAU * 3.2 * t - 1.5))
    y = sum(np.sin(TAU * f * k * t + k) / k ** 0.5 * (0.15 + 1.6 * np.exp(-((f * k - wob) / 260) ** 2)) for k in range(1, 26) if f * k < 6000)
    return y * np.exp(-t * 2.4) * decayed(tot, 0.05) * v * 0.4


def calliope(m, n, v):
    return flute(m, n, v, 0.14, 0.012, 0.010, 0.18, 0.12) + 0.4 * flute(m + 12, n, v, 0.1, 0.012, 0.012, 0.1, 0.05)


def plasticm(m, n, v):
    return mallet(m, n, v, [1, 2.6, 4.1, 7.3], [1, 0.35, 0.15, 0.08], [12, 20, 30, 50], 0.12, 0.16)


def trombone(m, n, v):
    y = brass(m, n, v, 0.05, 0.75)
    t = tt(len(y))
    return y * (1 + 0.1 * np.sin(TAU * 5.0 * t) * np.clip(t * 3 - 0.6, 0, 1))


def sax(m, n, v):
    f = mtof(m)
    tot = n + int(0.06 * SR)
    t = tt(tot)
    fr = vib(f, tot, 0.010, 5.2, 0.22) * (1 - 0.025 * np.exp(-t * 28))
    y = 0.6 * saw(fr, tot) + 0.4 * pulse(fr, tot, 0.32)
    y = np.tanh(1.6 * y) + band_noise(tot, 1500, 6000, m) * 0.03
    y = eq(y, [(20, -20), (200, -2), (600, 3), (1100, 4), (2200, 0), (4000, -8), (8000, -24), (24000, -60)])
    return y * adsr(n, tot - n, 0.025, 0.2, 0.85) * v * 0.5


def tubeorgan(m, n, v):
    f = mtof(m)
    tot = n + int(0.05 * SR)
    t = tt(tot)
    y = np.tanh(1.8 * (np.sin(TAU * f * t) + 0.6 * np.sin(TAU * 2 * f * t) + 0.35 * np.sin(TAU * 3 * f * t))) * (1 - 0.22 * (0.5 + 0.5 * np.sin(TAU * 6.1 * t)))
    return y * adsr(n, tot - n, 0.008, 0.3, 0.9) * v * 0.5


def d_click():
    n = int(0.025 * SR); t = tt(n)
    return fin(band_noise(n, 2000, 12000, 51) * np.exp(-t * 420) + np.sin(TAU * 2300 * t) * np.exp(-t * 260) * 0.5, 3)
def d_snapin():
    n = int(0.05 * SR); t = tt(n)
    return fin(band_noise(n, 1500, 9000, 52) * (np.exp(-t * 350) + 0.8 * np.where(t > 0.012, np.exp(-(t - 0.012) * 380), 0)), 4)
def d_relay():
    n = int(0.06 * SR); t = tt(n)
    return fin(band_noise(n, 800, 6000, 53) * (np.exp(-t * 280) + 0.7 * np.where(t > 0.02, np.exp(-(t - 0.02) * 300), 0)) + np.sin(TAU * 240 * t) * np.exp(-t * 90) * 0.4, 4)
def d_type():
    n = int(0.04 * SR); t = tt(n)
    return fin(band_noise(n, 1000, 8000, 54) * np.exp(-t * 200) * 0.8 + np.sin(TAU * 900 * t) * np.exp(-t * 150) * 0.3, 4)
def d_modem():
    n = int(0.22 * SR); t = tt(n)
    f = np.where((t * 40).astype(int) % 2 == 0, 1200.0, 2100.0)
    return fin(np.sin(TAU * np.cumsum(f) / SR) * np.minimum(t / 0.01, 1) * 0.5 + band_noise(n, 1000, 3000, 55) * 0.15, 8)
def d_cup():
    n = int(0.12 * SR); t = tt(n)
    return fin(sweep(n, 520, 440, 20) * np.exp(-t * 34) + band_noise(n, 500, 3000, 56) * np.exp(-t * 70) * 0.4)
def d_stomp():
    n = int(0.25 * SR); t = tt(n)
    return fin(sweep(n, 110, 58, 22) * np.exp(-t * 15) + band_noise(n, 150, 1200, 57) * np.exp(-t * 45) * 0.5)
def d_handclap():
    n = int(0.16 * SR); t = tt(n)
    e = sum(np.where(t >= d, np.exp(-(t - d) * 90), 0) * a for d, a in ((0, .6), (0.007, .7), (0.017, 1)))
    return fin(band_noise(n, 900, 5500, 58) * e * 0.5)
def d_swingride():
    n = int(0.7 * SR); t = tt(n)
    return fin(band_noise(n, 4000, 12000, 59) * np.exp(-t * 6) * 0.2 + partials(2700, n, [0.3, 0.25, 0.2, 0.15], [6, 7, 9, 11], [1, 1.53, 2.17, 2.9]))


def tremlow(m, n, v):
    """Low strings bowed hard and short, over and over."""
    f = mtof(m)
    tot = n + int(0.08 * SR)
    t = tt(tot)
    y = sum(saw(f * d, tot, k * 0.3) for k, d in enumerate((0.996, 1.0, 1.005)))
    return eq(y, [(20, -12), (90, 0), (900, 0), (2200, -8), (6000, -30), (24000, -70)]) * (0.6 + 0.4 * np.abs(np.sin(np.pi * 9 * t))) * adsr(n, tot - n, 0.02, 0.3, 0.85) * v * 0.4


def lowbrass(m, n, v): return brass(m, n, v, 0.05, 1.1)


def ondes(m, n, v):
    """A wavering electric voice."""
    f = mtof(m)
    tot = n + int(0.2 * SR)
    t = tt(tot)
    fr = f * (1 + 0.009 * np.sin(TAU * 5.4 * t)) * (1 - 0.04 * np.exp(-t * 12))
    ph = np.cumsum(fr) / SR
    y = np.sin(TAU * ph) + 0.45 * np.sin(TAU * 2 * ph) + 0.3 * np.sin(TAU * 3 * ph) + 0.12 * np.sin(TAU * 5 * ph)
    return y * adsr(n, tot - n, 0.07, 0.3, 0.9) * v * 0.5


def analead(m, n, v):
    f = mtof(m)
    tot = n + int(0.08 * SR)
    t = tt(tot)
    fr = vib(f, tot, 0.007, 5.2, 0.25)
    y = saw(fr, tot) + saw(fr * 1.008, tot, 0.3) + 0.6 * pulse(fr * 0.5, tot, 0.5)
    return eq(y, [(20, -20), (150, -3), (800, 0), (3000, 2), (5500, -6), (11000, -30), (24000, -70)]) * adsr(n, tot - n, 0.01, 0.4, 0.8) * v * 0.35


def polypad(m, n, v):
    f = mtof(m)
    tot = n + int(0.5 * SR)
    t = tt(tot)
    y = sum(pulse(vib(f * d, tot, 0.003, 0.5 + 0.2 * k, 0, k), tot, 0.35 + 0.1 * k, k * 0.27) for k, d in enumerate((0.994, 1.0, 1.007)))
    cut = 900 + 1400 * np.exp(-t * 1.2)
    y = eq(y, [(20, -20), (200, -3), (900, 0), (2000, -4), (4500, -16), (10000, -40), (24000, -80)])
    return y * adsr(n, tot - n, 0.06, 0.8, 0.7) * v * 0.3


def gmpiano(m, n, v):
    """A small sampled piano: four partials too clean, cut short."""
    f = mtof(m)
    tot = n + int(0.12 * SR)
    y = partials(f, tot, [1, 0.5, 0.35, 0.18, 0.12, 0.08], [2.0, 2.6, 3.4, 4.5, 6, 8])
    y = np.round(y * 60) / 60
    return y * adsr(n, tot - n, 0.002, 0.8, 0.7) * v * 0.5


def gmflute(m, n, v):
    f = mtof(m)
    tot = n + int(0.06 * SR)
    t = tt(tot)
    y = np.sin(TAU * f * t) + 0.3 * np.sin(TAU * 2 * f * t) + 0.08 * np.sin(TAU * 3 * f * t)
    y = np.round(y * 30) / 30
    return y * (1 + 0.15 * np.sin(TAU * 5 * t)) * adsr(n, tot - n, 0.03, 0.3, 0.9) * v * 0.5


def gmstr(m, n, v):
    f = mtof(m)
    tot = n + int(0.15 * SR)
    y = eq(saw(f, tot) + saw(f * 1.004, tot, 0.4), [(20, -12), (400, 0), (2500, -6), (6000, -24), (24000, -60)])
    return y * adsr(n, tot - n, 0.08, 0.3, 0.85) * v * 0.35


def accordion(m, n, v): return reed(m, n, v, 0.010, 2300)


def fiddle(m, n, v):
    f = mtof(m)
    tot = n + int(0.06 * SR)
    t = tt(tot)
    y = saw(vib(f, tot, 0.009, 5.8, 0.16), tot) + band_noise(tot, 2000, 7000, m) * 0.04
    return eq(y, [(20, -30), (280, -2), (500, 3), (900, -2), (1700, 2), (3000, 2), (5500, -8), (10000, -30), (24000, -70)]) * adsr(n, tot - n, 0.018, 0.2, 0.88) * v * 0.5


def talkbass(m, n, v):
    f = mtof(m)
    tot = n + int(0.04 * SR)
    t = tt(tot)
    fc = 300 + 1300 * np.exp(-t * 9)
    y = np.zeros(tot)
    for k in range(1, 28):
        if f * k > 5000:
            break
        y += np.sin(TAU * f * k * t + k * 0.5) / k ** 0.6 * (0.2 + 1.6 * np.exp(-((f * k - fc) / 300) ** 2))
    return y * adsr(n, tot - n, 0.003, 0.25, 0.75) * v * 0.45


def scratchy(m, n, v):
    """A short stab off a record."""
    k = min(n, int(0.16 * SR))
    y = brass(m, k, v, 0.01, 1.6)
    return np.round(y * 24) / 24


def d_bigdrum():
    n = int(0.9 * SR); t = tt(n)
    return fin(np.tanh(1.5 * sweep(n, 92, 41, 10)) * np.exp(-t * 4.6) + band_noise(n, 60, 700, 61) * np.exp(-t * 22) * 0.5, 60)
def d_tread():
    n = int(0.5 * SR); t = tt(n)
    return fin(np.tanh(2.2 * sweep(n, 70, 32, 16)) * np.exp(-t * 8) + band_noise(n, 200, 2400, 62) * np.exp(-t * 30) * 0.35, 40)
def d_siren():
    n = int(0.7 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(430 + 190 * np.sin(np.pi * t / 0.7)) / SR) * np.sin(np.pi * t / 0.7) * 0.5, 20)
def d_gatedtom():
    n = int(0.3 * SR); t = tt(n)
    return fin(np.tanh(1.8 * sweep(n, 190, 78, 12)) * np.where(t < 0.2, 1 - t * 1.6, 0.68 * np.exp(-(t - 0.2) * 60)) + band_noise(n, 200, 5000, 63) * np.where(t < 0.18, 0.18, 0), 6)
def d_linnsnare():
    n = int(0.28 * SR); t = tt(n)
    return fin(np.tanh(1.4 * (band_noise(n, 700, 9000, 64) * np.where(t < 0.16, 0.5 * np.exp(-t * 4), 0.5 * np.exp(-0.64) * np.exp(-(t - 0.16) * 60)) + sweep(n, 240, 180, 30) * np.exp(-t * 20) * 0.8)), 6)
def d_gmsnare():
    n = int(0.15 * SR); t = tt(n)
    return fin(np.round(np.repeat((band_noise(n, 700, 6000, 65) * np.exp(-t * 24) * 0.6 + np.sin(TAU * 200 * t) * np.exp(-t * 34) * 0.5)[::3], 3)[:n] * 24) / 24, 4)
def d_gmkick():
    n = int(0.16 * SR); t = tt(n)
    return fin(np.round(sweep(n, 150, 58, 30) * np.exp(-t * 18) * 24) / 24, 4)
def d_ding():
    n = int(0.6 * SR)
    return fin(partials(1046, n, [0.6, 0.3, 0.15], [5, 7, 10], [1, 2.0, 3.01]))
def d_vinyl():
    n = int(0.13 * SR); t = tt(n)
    f = 900 + 1500 * np.sin(np.pi * t / 0.13)
    return fin(band_noise(n, 600, 5000, 66) * 0.25 * np.sin(np.pi * t / 0.13) + np.sign(np.sin(TAU * np.cumsum(f) / SR)) * 0.12 * np.sin(np.pi * t / 0.13), 5)
def d_bodhran():
    n = int(0.3 * SR); t = tt(n)
    return fin(sweep(n, 150, 96, 24) * np.exp(-t * 13) + band_noise(n, 300, 2500, 67) * np.exp(-t * 60) * 0.35)
def d_bodhranhi():
    n = int(0.16 * SR); t = tt(n)
    return fin(sweep(n, 260, 190, 24) * np.exp(-t * 22) + band_noise(n, 600, 4000, 68) * np.exp(-t * 70) * 0.4)
def d_hoop():
    n = int(0.12 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(260 + 900 * np.exp(-t * 18)) / SR) * np.exp(-t * 20))


def lute(m, n, v):
    a, b = pluck(m, n, v, 0.45, 2.6, 0.5, 0.16, 0.15), 0.4 * pluck(m + 12.04, n, v, 0.4, 3.0, 0.5, 0.17, 0.12)
    k = min(len(a), len(b))
    a = a.copy()
    a[:k] += b[:k] * decayed(k, 0.01)
    return a
def viol(m, n, v): return strings(m, n, v, 0.05, 0.14, 2600, 0.002, 2)
def crumhorn(m, n, v):
    f = mtof(m)
    tot = n + int(0.04 * SR)
    y = pulse(f, tot, 0.12)
    return eq(y, [(20, -30), (200, -6), (800, 3), (1800, 4), (3500, -2), (6500, -20), (24000, -60)]) * adsr(n, tot - n, 0.02, 0.2, 0.95) * v * 0.5


def gatedsynth(m, n, v):
    f = mtof(m)
    tot = n + int(0.03 * SR)
    t = tt(tot)
    y = supersaw(m, n, v, 5000, 0.004, 0.008, 5)[:tot]
    y = np.pad(y, (0, max(0, tot - len(y))))
    return y * (np.sin(TAU * 7.6 * t) > -0.2) * 0.9


def whistlesyn(m, n, v): return flute(m, n, v, 0.0, 0.02, 0.008, 0.0, 0.0) * 1.0


def pickbass(m, n, v):
    y = pluck(m, n, v, 0.6, 1.0, 0.3, 0.13, 0.1)
    k = min(n, len(y))
    y = y.copy()
    y[:k] += 0.4 * saw(mtof(m), k) * adsr(k, 0, 0.002, 0.2, 0.3) * decayed(k, 0.02) * v
    return y


def mutedtpt(m, n, v):
    f = mtof(m)
    tot = n + int(0.05 * SR)
    t = tt(tot)
    y = pulse(vib(f, tot, 0.006, 5.6, 0.2), tot, 0.15)
    wahw = 1200 + 700 * np.sin(TAU * 2.2 * t - 1)
    y = eq(y, [(20, -30), (300, -8), (900, 2), (1700, 5), (2600, 0), (4500, -10), (9000, -34), (24000, -60)])
    return y * adsr(n, tot - n, 0.03, 0.25, 0.85) * v * 0.5


def feltpiano(m, n, v):
    f = mtof(m)
    tot = n + int(0.3 * SR)
    y = partials(f, tot, [1, 0.4, 0.16, 0.07, 0.03], [1.6, 2.2, 3.4, 5, 7], [1, 2.001, 3.004, 4.01, 5.02])
    k = int(0.02 * SR)
    y[:k] += band_noise(k, 100, 900, m) * np.exp(-np.arange(k) / 250) * 0.10
    return y * adsr(n, tot - n, 0.006, 1.2, 0.7) * v * 0.6


def glassmar(m, n, v): return mallet(m, n, v, [1, 2.32, 4.25, 6.6], [1, 0.4, 0.2, 0.1], [4.5, 6, 9, 13], 0.5, 0.05)


def warpmel(m, n, v):
    """A mellow keyboard on a warped tape."""
    f = mtof(m)
    tot = n + int(0.3 * SR)
    t = tt(tot)
    fr = f * (1 + 0.011 * np.sin(TAU * 1.1 * t + m) + 0.004 * np.sin(TAU * 6.3 * t))
    ph = np.cumsum(fr) / SR
    y = np.sin(TAU * ph) + 0.4 * np.sin(TAU * 2 * ph) + 0.25 * np.sin(TAU * 3 * ph) * np.exp(-t * 3)
    return np.tanh(1.3 * y) * adsr(n, tot - n, 0.03, 0.6, 0.8) * v * 0.5


def fuzzlead(m, n, v):
    f = mtof(m)
    tot = n + int(0.1 * SR)
    t = tt(tot)
    y = np.tanh(6 * (saw(vib(f, tot, 0.010, 5.0, 0.2), tot) + 0.3 * saw(f * 1.004, tot)))
    return eq(y, [(20, -24), (200, -4), (700, 2), (1500, 3), (3200, 0), (5000, -12), (9000, -36), (24000, -70)]) * adsr(n, tot - n, 0.01, 0.4, 0.85) * v * 0.45


def cleanarp(m, n, v): return chorus_tail(pluck(m, n, v, 0.7, 1.2, 0.3, 0.2, 0.5))
def chorus_tail(y): return y


def d_quill():
    n = int(0.12 * SR); t = tt(n)
    return fin(band_noise(n, 2500, 9000, 71) * np.abs(np.sin(TAU * 19 * t)) * np.sin(np.pi * t / 0.12) * 0.4)
def d_tabor():
    n = int(0.22 * SR); t = tt(n)
    return fin(sweep(n, 190, 140, 24) * np.exp(-t * 18) + band_noise(n, 500, 5000, 72) * np.exp(-t * 34) * 0.4)
def d_frame():
    n = int(0.4 * SR); t = tt(n)
    return fin(sweep(n, 104, 72, 16) * np.exp(-t * 9) + band_noise(n, 200, 1500, 73) * np.exp(-t * 50) * 0.25)
def d_gatesnare():
    n = int(0.3 * SR); t = tt(n)
    e = np.where(t < 0.19, 0.6, 0.6 * np.exp(-(t - 0.19) * 90))
    return fin(np.tanh(1.7 * (band_noise(n, 300, 9000, 74) * e + sweep(n, 220, 150, 30) * np.exp(-t * 14))), 6)
def d_sample():
    n = int(0.2 * SR); t = tt(n)
    y = saw(220, n) + saw(277, n) + saw(330, n)
    return fin(np.round(eq(y, [(20, -20), (400, 0), (2500, 2), (5000, -14), (24000, -60)]) * np.where(t < 0.13, 1, np.exp(-(t - 0.13) * 80)) * 0.25 * 16) / 16, 5)
def d_paw():
    n = int(0.2 * SR); t = tt(n)
    return fin(sweep(n, 90, 55, 20) * np.exp(-t * 16) + band_noise(n, 80, 600, 75) * np.exp(-t * 24) * 0.4)
def d_mitten():
    n = int(0.14 * SR); t = tt(n)
    return fin(band_noise(n, 250, 2200, 76) * np.exp(-t * 26) * 0.6)
def d_glassclick():
    n = int(0.15 * SR)
    return fin(partials(3100, n, [0.5, 0.3, 0.2], [28, 36, 48], [1, 2.32, 4.2]))
def d_roller():
    n = int(0.3 * SR); t = tt(n)
    return fin(band_noise(n, 300, 2000, 77) * (0.5 + 0.5 * np.sin(TAU * 32 * t)) * np.sin(np.pi * t / 0.3) * 0.4)
def d_slowkick():
    n = int(0.35 * SR); t = tt(n)
    return fin(np.tanh(1.8 * sweep(n, 150, 46, 26)) * np.exp(-t * 9))
def d_fatsnare():
    n = int(0.35 * SR); t = tt(n)
    return fin(np.tanh(1.6 * (band_noise(n, 300, 7000, 78) * np.exp(-t * 11) * 0.5 + sweep(n, 230, 165, 24) * np.exp(-t * 16) * 0.9)), 10)
def d_revcym():
    n = int(0.8 * SR); t = tt(n)
    return fin(band_noise(n, 2000, 10000, 79) * (t / 0.8) ** 3 * 0.4, 6)


def cello(m, n, v): return strings(m, n, v, 0.06, 0.16, 2400, 0.003, 2)
def solovln(m, n, v): return fiddle(m, n, v)
def oudhar(m, n, v): return harp(m, n, v)


def shepard(m, n, v):
    """Octaves over octaves, the middle ones loudest."""
    f = mtof(m)
    while f > 110:
        f /= 2
    tot = n + int(0.1 * SR)
    t = tt(tot)
    y = np.zeros(tot)
    for k in range(7):
        fk = f * 2 ** k
        if fk < 9000:
            y += np.sin(TAU * fk * t) * np.exp(-((np.log2(fk / mtof(m)) / 1.7) ** 2))
    return y * adsr(n, tot - n, 0.004, 0.4, 0.6) * v * 0.5


def fold(m, n, v):
    f = mtof(m)
    tot = n + int(0.05 * SR)
    t = tt(tot)
    d = 1.2 + 3.2 * np.exp(-t * 5)
    return np.sin(d * np.sin(TAU * f * t) + 0.6 * np.sin(TAU * f * 1.5 * t)) * adsr(n, tot - n, 0.003, 0.3, 0.6) * v * 0.6


def plucks(m, n, v):
    """A string under great tension."""
    return pluck(m, n, v, 1.1, 0.9, 0.06, 0.04, 0.8, 0.0009, kmax=30)


def bowedsaw(m, n, v):
    f = mtof(m)
    tot = n + int(0.25 * SR)
    t = tt(tot)
    fr = f * (1 + 0.010 * np.sin(TAU * 5.1 * t)) * (1 - 0.05 * np.exp(-t * 9))
    ph = np.cumsum(fr) / SR
    return (np.sin(TAU * ph) + 0.12 * np.sin(TAU * 2.76 * ph)) * adsr(n, tot - n, 0.09, 0.4, 0.9) * v * 0.7


def wet(m, n, v):
    f = mtof(m)
    tot = n + int(0.06 * SR)
    t = tt(tot)
    fr = f * (1 + 0.35 * np.exp(-t * 30))
    return np.sin(TAU * np.cumsum(fr) / SR) * adsr(n, tot - n, 0.004, 0.16, 0.35) * v * 0.8 + 0.2 * np.sin(TAU * np.cumsum(fr * 2) / SR) * np.exp(-t * 18) * v


def gurgle(m, n, v):
    f = mtof(m)
    tot = n + int(0.05 * SR)
    t = tt(tot)
    return np.tanh(2 * np.sin(TAU * f * t)) * (0.55 + 0.45 * np.sin(TAU * 13 * t + 2 * np.sin(TAU * 3 * t))) * adsr(n, tot - n, 0.01, 0.3, 0.8) * v * 0.6


def musicglass(m, n, v):
    f = mtof(m)
    tot = n + int(0.4 * SR)
    t = tt(tot)
    return (np.sin(TAU * f * t) + 0.3 * np.sin(TAU * 2.01 * f * t) + 0.1 * np.sin(TAU * 3.98 * f * t)) * (1 + 0.12 * np.sin(TAU * 4.6 * t)) * adsr(n, tot - n, 0.07, 0.5, 0.9) * v * 0.5


def d_brushstroke():
    n = int(0.22 * SR); t = tt(n)
    return fin(band_noise(n, 400, 4000, 81) * np.sin(np.pi * t / 0.22) ** 1.4 * (0.7 + 0.3 * np.sin(TAU * 26 * t)) * 0.5)
def d_fracclick():
    n = int(0.12 * SR); t = tt(n)
    y = sum(np.where(t >= d, np.exp(-(t - d) * 600 * g) * np.sin(TAU * 1500 * g * (t - d)), 0) / g for d, g in ((0, 1), (0.04, 1.5), (0.065, 2.25), (0.08, 3.4)))
    return fin(y * 0.6, 4)
def d_subtom():
    n = int(0.5 * SR); t = tt(n)
    return fin(sweep(n, 100, 48, 14) * np.exp(-t * 8))
def d_twang():
    n = int(0.3 * SR); t = tt(n)
    return fin(partials(247, n, [0.5, 0.4, 0.35, 0.3, 0.25, 0.2], [10, 11, 12, 13, 15, 17], [1, 2.03, 3.1, 4.3, 5.6, 7.1]))
def d_pop():
    n = int(0.06 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(320 + 1300 * t / 0.06) / SR) * np.sin(np.pi * t / 0.06) ** 0.7 * 0.8, 4)
def d_squish():
    n = int(0.13 * SR); t = tt(n)
    return fin(band_noise(n, 300, 2400, 82) * (0.5 + 0.5 * np.sin(TAU * 55 * t)) * np.exp(-t * 22) * 0.6)
def d_thump():
    n = int(0.25 * SR); t = tt(n)
    return fin(sweep(n, 120, 60, 24) * np.exp(-t * 16) + band_noise(n, 100, 800, 83) * np.exp(-t * 40) * 0.3)
def d_tinkle():
    n = int(0.5 * SR)
    return fin(partials(4300, n, [0.4, 0.35, 0.25], [8, 10, 12], [1, 1.34, 1.78]))


def bones(m, n, v): return mallet(m, n, v, [1, 2.9, 5.6, 8.4], [1, 0.45, 0.28, 0.15], [16, 24, 34, 46], 0.1, 0.22)


def wheeze(m, n, v):
    """An old pump organ with a hole in it."""
    f = mtof(m)
    tot = n + int(0.12 * SR)
    t = tt(tot)
    y = sum(np.sin(TAU * f * d * k * t + k) / k ** 1.1 for k in range(1, 9) for d in (0.993, 1.007) if f * k < 6000)
    y = y * (0.8 + 0.2 * np.sin(TAU * 4.2 * t)) + band_noise(tot, 600, 3000, m) * 0.08
    return y * adsr(n, tot - n, 0.06, 0.3, 0.9) * v * 0.25


def groan(m, n, v):
    f = mtof(m)
    tot = n + int(0.15 * SR)
    t = tt(tot)
    fr = f * (1 + 0.03 * np.sin(TAU * 1.3 * t) + 0.012 * np.sin(TAU * 23 * t))
    ph = np.cumsum(fr) / SR
    y = sum(np.sin(TAU * ph * k) / k ** 0.4 * (np.exp(-((f * k - 420) / 170) ** 2) + 0.5 * np.exp(-((f * k - 900) / 220) ** 2)) for k in range(1, 18))
    return y * adsr(n, tot - n, 0.08, 0.4, 0.85) * v * 0.4


def conch(m, n, v):
    f = mtof(m)
    tot = n + int(0.12 * SR)
    t = tt(tot)
    fr = f * (1 - 0.06 * np.exp(-t * 9)) * (1 + 0.004 * np.sin(TAU * 5 * t))
    ph = np.cumsum(fr) / SR
    y = np.sin(TAU * ph) + 0.6 * np.sin(TAU * 2 * ph) + 0.3 * np.sin(TAU * 3 * ph) + 0.12 * np.sin(TAU * 4 * ph)
    y = np.tanh(1.4 * y) + band_noise(tot, 300, 1800, m) * 0.06
    return y * adsr(n, tot - n, 0.07, 0.3, 0.9) * v * 0.45


def boneflute(m, n, v): return flute(m, n, v, 0.35, 0.03, 0.012, 0.15, 0.25)


def ringbell(m, n, v):
    f = mtof(m)
    tot = n + int(0.5 * SR)
    t = tt(tot)
    return np.sin(TAU * f * t) * (0.5 + 0.5 * np.cos(TAU * f * 0.381 * t)) * np.exp(-t * 3.2) * decayed(tot, 0.05) * v


def glide(m, n, v):
    f = mtof(m)
    tot = n + int(0.12 * SR)
    t = tt(tot)
    fr = f * (1 + 0.10 * np.exp(-t * 11) * np.cos(TAU * 6 * t)) * (1 + 0.012 * np.sin(TAU * 4.4 * t))
    ph = np.cumsum(fr) / SR
    return (np.sin(TAU * ph + 0.8 * np.sin(TAU * ph * 2.0)) + 0.3 * np.sin(TAU * ph * 1.5)) * adsr(n, tot - n, 0.03, 0.3, 0.85) * v * 0.55


def bubblebass(m, n, v):
    f = mtof(m)
    tot = n + int(0.05 * SR)
    t = tt(tot)
    fr = f * (1 + 0.9 * np.exp(-t * 26))
    return np.tanh(1.5 * (np.sin(TAU * np.cumsum(fr) / SR) + 0.35 * np.sin(TAU * np.cumsum(fr * 2.01) / SR))) * adsr(n, tot - n, 0.004, 0.25, 0.65) * v * 0.8


def growl(m, n, v):
    f = mtof(m)
    tot = n + int(0.03 * SR)
    t = tt(tot)
    y = np.tanh(4 * (saw(f, tot) + 0.8 * saw(f * 1.006, tot, 0.3) + 0.7 * np.sin(TAU * f * t)))
    fc = 350 + 1500 * np.abs(np.sin(np.pi * np.minimum(t * 3.1, 1)))
    Y = y - lp(y, 180, 12) * 0.2
    return eq(Y, [(20, -12), (60, 2), (400, 2), (1300, 3), (2600, -6), (5500, -26), (24000, -70)]) * adsr(n, tot - n, 0.003, 0.2, 0.8) * (0.7 + 0.3 * np.sin(TAU * np.cumsum(fc * 0.01) / SR)) * v * 0.45


def crushsaw(m, n, v):
    y = supersaw(m, n, v, 7000, 0.004, 0.012, 5)
    k = 5
    z = np.repeat(y[::k], k)[:len(y)]
    return eq(z, [(20, -24), (150, -2), (5000, 0), (9000, -12), (24000, -50)])


def stridepno(m, n, v):
    y = piano(m, n, v)
    return y + 0.35 * np.roll(y, 37) * 0.6


def d_heart():
    n = int(0.42 * SR); t = tt(n)
    return fin(sweep(n, 84, 50, 20) * np.exp(-t * 16) + 0.75 * np.where(t > 0.17, np.sin(TAU * 52 * (t - 0.17)) * np.exp(-(t - 0.17) * 16) * np.minimum((t - 0.17) / 0.006, 1), 0))
def d_bone():
    n = int(0.09 * SR); t = tt(n)
    return fin(np.sin(TAU * 1430 * t) * np.exp(-t * 70) + 0.6 * np.sin(TAU * 2890 * t) * np.exp(-t * 95) + band_noise(n, 1500, 6000, 91) * np.exp(-t * 200) * 0.4, 5)
def d_chain():
    n = int(0.3 * SR); t = tt(n)
    e = sum(np.where(t >= d, np.exp(-(t - d) * 90), 0) for d in (0, 0.04, 0.07, 0.13, 0.2))
    return fin(band_noise(n, 3000, 10000, 92) * e * 0.35 + partials(2600, n, [0.15, 0.12], [12, 14], [1, 1.47]))
def d_logdrum():
    n = int(0.25 * SR); t = tt(n)
    return fin(sweep(n, 205, 180, 30) * np.exp(-t * 15) + 0.4 * np.sin(TAU * 520 * t) * np.exp(-t * 34) + band_noise(n, 300, 2500, 93) * np.exp(-t * 90) * 0.25)
def d_logdrumlo():
    n = int(0.3 * SR); t = tt(n)
    return fin(sweep(n, 140, 122, 30) * np.exp(-t * 13) + 0.4 * np.sin(TAU * 350 * t) * np.exp(-t * 30) + band_noise(n, 300, 2500, 94) * np.exp(-t * 90) * 0.25)
def d_stones():
    n = int(0.06 * SR); t = tt(n)
    return fin(band_noise(n, 1800, 5200, 95) * np.exp(-t * 130) * 0.8, 4)
def d_rattle():
    n = int(0.16 * SR); t = tt(n)
    return fin(band_noise(n, 3500, 9000, 96) * (0.4 + 0.6 * np.abs(np.sin(TAU * 24 * t))) * np.sin(np.pi * np.minimum(t / 0.16, 1)) * 0.45)
def d_spore():
    n = int(0.16 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(1600 * np.exp(-t * 9) + 250) / SR) * np.exp(-t * 17) * (0.6 + 0.4 * np.sin(TAU * 41 * t)))
def d_clickbug():
    n = int(0.1 * SR); t = tt(n)
    e = sum(np.where(t >= d, np.exp(-(t - d) * 380), 0) for d in (0, 0.016, 0.03, 0.042, 0.052))
    return fin(band_noise(n, 2200, 7000, 97) * e * 0.4, 4)
def d_templeblock():
    n = int(0.13 * SR); t = tt(n)
    return fin(np.sin(TAU * 780 * t) * np.exp(-t * 38) + 0.35 * np.sin(TAU * 1610 * t) * np.exp(-t * 55))
def d_chokecym():
    n = int(0.16 * SR); t = tt(n)
    return fin(band_noise(n, 3500, 12000, 98) * np.where(t < 0.09, np.exp(-t * 8), np.exp(-0.72) * np.exp(-(t - 0.09) * 120)) * 0.5, 5)
def d_washboard():
    n = int(0.1 * SR); t = tt(n)
    return fin(band_noise(n, 2500, 8000, 99) * (np.sin(TAU * 70 * t) > 0) * np.sin(np.pi * t / 0.1) * 0.4, 4)
def d_hardkick():
    n = int(0.26 * SR); t = tt(n)
    return fin(np.tanh(4 * sweep(n, 220, 48, 30)) * np.exp(-t * 11) * 0.9)
def d_noisesnare():
    n = int(0.2 * SR); t = tt(n)
    return fin(np.tanh(3 * band_noise(n, 500, 9000, 100) * np.exp(-t * 17)) * 0.6 + np.sin(TAU * 190 * t) * np.exp(-t * 30) * 0.5)
def d_metalhat():
    n = int(0.07 * SR); t = tt(n)
    return fin((np.sign(np.sin(TAU * 5210 * t)) * np.sign(np.sin(TAU * 7130 * t)) * 0.3 + band_noise(n, 6000, 15000, 101) * 0.4) * np.exp(-t * 60), 4)


def stutter(m, n, v):
    """A note that sticks: cut in slices, some of them twice."""
    f = mtof(m)
    tot = n + int(0.03 * SR)
    y = np.round((pulse(f, tot, 0.3) + 0.5 * saw(f * 2.003, tot)) * 6) / 6 * adsr(n, tot - n, 0.002, 0.3, 0.7)
    seg = SR // 24
    rng = np.random.default_rng(int(m) * 7 + n % 97)
    for i in range(0, tot - 2 * seg, seg):
        if rng.random() < 0.28:
            y[i + seg:i + 2 * seg] = y[i:i + seg]
        elif rng.random() < 0.10:
            y[i:i + seg] *= 0.1
    return y * v * 0.45


def brokenpad(m, n, v):
    y = warmpad(m, n, v)
    t = tt(len(y))
    return np.round(y * 14) / 14 * (np.sign(np.sin(TAU * 5.3 * t) + 0.75) * 0.5 + 0.5)


def typepno(m, n, v):
    """A soft upright with the lid shut."""
    return eq(feltpiano(m, n, v), [(20, -10), (200, 0), (1500, -1), (4000, -12), (24000, -50)])


def nylonwalk(m, n, v): return nylon(m, n, v)


def rhodes(m, n, v):
    f = mtof(m)
    tot = n + int(0.25 * SR)
    t = tt(tot)
    y = np.sin(TAU * f * t + 0.9 * v * np.exp(-t * 2.5) * np.sin(TAU * f * t)) + 0.18 * np.sin(TAU * f * 7.05 * t) * np.exp(-t * 20) + 0.25 * np.sin(TAU * 2 * f * t) * np.exp(-t * 3)
    return y * (1 - 0.18 * (0.5 + 0.5 * np.sin(TAU * 4.8 * t))) * adsr(n, tot - n, 0.003, 1.0, 0.55) * v * 0.6


def twotone(m, n, v):
    """Two voices a hair apart, beating."""
    f = mtof(m)
    tot = n + int(0.4 * SR)
    t = tt(tot)
    return (np.sin(TAU * (f - 1.6) * t) + np.sin(TAU * (f + 1.6) * t) + 0.25 * np.sin(TAU * (3 * f - 2.5) * t)) * np.exp(-t * 0.6) * adsr(n, tot - n, 0.02, 0.8, 0.8) * v * 0.35


def particle(m, n, v):
    f = mtof(m)
    tot = n + int(0.25 * SR)
    t = tt(tot)
    return np.sin(TAU * f * t + 5 * np.exp(-t * 40) * np.sin(TAU * f * 2.414 * t)) * np.exp(-t * 7) * decayed(tot, 0.03) * v


def popsyn(m, n, v):
    f = mtof(m)
    tot = n + int(0.06 * SR)
    t = tt(tot)
    fr = f * (1 - 0.3 * np.exp(-t * 60))
    ph = np.cumsum(fr) / SR
    return (np.sin(TAU * ph) + 0.25 * np.sin(TAU * 2 * ph) * np.exp(-t * 14)) * adsr(n, tot - n, 0.003, 0.18, 0.45) * v * 0.8


def ukeclean(m, n, v): return ukulele(m, n, v)


def d_bitkick():
    n = int(0.2 * SR); t = tt(n)
    return fin(np.round(np.repeat(np.tanh(2.5 * sweep(n, 200, 46, 30))[::6], 6)[:n] * 5) / 5 * np.exp(-t * 14), 4)
def d_datasnare():
    n = int(0.16 * SR); t = tt(n)
    return fin(np.repeat(white(n // 11 + 1, 111), 11)[:n] * np.exp(-t * 22) * 0.6 + np.sign(np.sin(TAU * 410 * t)) * np.exp(-t * 50) * 0.3, 4)
def d_skip():
    n = int(0.12 * SR)
    b = band_noise(n // 6, 1500, 9000, 112) * 0.5
    return fin(np.tile(b, 6)[:n] * (np.arange(n) // (n // 6) % 2 == 0), 4)
def d_page():
    n = int(0.26 * SR); t = tt(n)
    return fin(band_noise(n, 800, 6000, 113) * np.sin(np.pi * t / 0.26) ** 0.8 * (0.6 + 0.4 * np.sin(TAU * 9 * t)) * 0.4)
def d_pencil():
    n = int(0.05 * SR); t = tt(n)
    return fin(band_noise(n, 1200, 6000, 114) * np.exp(-t * 90) * 0.5 + np.sin(TAU * 1900 * t) * np.exp(-t * 160) * 0.25, 4)
def d_flick():
    n = int(0.05 * SR); t = tt(n)
    return fin(band_noise(n, 1500, 9000, 115) * np.exp(-t * 110) * 0.7 + np.sin(TAU * 380 * t) * np.exp(-t * 90) * 0.3, 4)
def d_shuffle():
    n = int(0.3 * SR); t = tt(n)
    return fin(band_noise(n, 1500, 8000, 116) * (np.sin(TAU * 46 * t) > 0.3) * np.sin(np.pi * t / 0.3) * 0.45)
def d_chips():
    n = int(0.14 * SR); t = tt(n)
    e = sum(np.where(t >= d, np.exp(-(t - d) * 300), 0) for d in (0, 0.022, 0.05))
    return fin(partials(2350, n, [0.4, 0.3], [40, 50], [1, 1.72]) * 0.5 + band_noise(n, 2500, 9000, 117) * e * 0.35, 4)
def d_geiger():
    n = int(0.02 * SR); t = tt(n)
    return fin(band_noise(n, 1800, 12000, 118) * np.exp(-t * 500), 3)
def d_qpulse():
    n = int(0.3 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(62 + 110 * np.exp(-t * 26)) / SR) * np.exp(-t * 10) * (0.8 + 0.2 * np.cos(TAU * 31 * t)))
def d_ping():
    n = int(0.35 * SR)
    return fin(partials(1568, n, [0.5, 0.25, 0.1], [9, 12, 16], [1, 2, 3]))
def d_bubpop():
    n = int(0.08 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(420 + 700 * (t / 0.08)) / SR) * np.exp(-t * 34))
def d_thumbtap():
    n = int(0.04 * SR); t = tt(n)
    return fin(np.sin(TAU * 1250 * t) * np.exp(-t * 150) * 0.6 + band_noise(n, 1500, 6000, 119) * np.exp(-t * 200) * 0.4, 4)


def airhorn(m, n, v):
    f = mtof(m)
    tot = n + int(0.03 * SR)
    t = tt(tot)
    fr = f * (1 - 0.05 * np.exp(-t * 20))
    y = np.tanh(3 * (saw(fr, tot) + saw(fr * 1.012, tot, 0.3) + 0.6 * saw(fr * 1.26, tot, 0.5)))
    return eq(y, [(20, -30), (250, -4), (900, 3), (2400, 4), (5000, -4), (10000, -30), (24000, -60)]) * adsr(n, tot - n, 0.006, 0.3, 0.9) * v * 0.35


def lofikeys(m, n, v):
    y = rhodes(m, n, v)
    k = 4
    return np.round(np.repeat(y[::k], k)[:len(y)] * 18) / 18


def vox(m, n, v):
    """Somebody's 'ah', pitched about."""
    y = choir(m, n, v, "a")
    t = tt(len(y))
    return y * np.minimum(t / 0.01, 1) * 1.4


def popkern(m, n, v):
    f = mtof(m)
    tot = n + int(0.03 * SR)
    t = tt(tot)
    fr = f * (1 + 0.6 * np.exp(-t * 70))
    k = min(tot, 500)
    y = np.sin(TAU * np.cumsum(fr) / SR) * np.exp(-t * 11) + 0.3 * np.sin(TAU * np.cumsum(fr * 2) / SR) * np.exp(-t * 18)
    y[:k] += band_noise(k, 1500, 8000, m) * np.exp(-np.arange(k) / 90) * 0.4
    return y * decayed(tot, 0.02) * v


def theatre(m, n, v):
    """A theatre organ, all its shakes on."""
    y = organ(m, n, v, (0.6, 0.8, 1.0, 0.7, 0.4, 0.3, 0.2, 0.4), 6.4)
    t = tt(len(y))
    return y * (1 - 0.35 * (0.5 + 0.5 * np.sin(TAU * 6.4 * t)))


def sleigh(m, n, v): return mallet(m, n, v, [1, 2.0, 3.0, 4.1, 5.3], [1, 0.45, 0.3, 0.2, 0.12], [2.4, 3.4, 5, 7, 10], 1.4, 0.03)


def handbell(m, n, v): return mallet(m, n, v, [0.5, 1, 2.0, 3.0, 4.2], [0.12, 1, 0.35, 0.22, 0.08], [1.4, 1.8, 3.0, 5, 8], 1.6, 0.02)


def carol(m, n, v): return choir(m, n, v, "u") * 1.3 + 0.5 * choir(m, n, v, "a")


def spookorg(m, n, v):
    y = pipes(m, n, v)
    t = tt(len(y))
    return y * (1 + 0.16 * np.sin(TAU * 5.2 * t)) + 0.25 * np.sin(TAU * mtof(m) * 1.004 * t) * np.abs(y).max() * adsr(min(n, len(y)), len(y) - min(n, len(y)), 0.05, 0.3, 0.9)


def harpsisp(m, n, v): return harpsi(m, n, v)


def ghostv(m, n, v):
    f = mtof(m)
    tot = n + int(0.3 * SR)
    t = tt(tot)
    fr = f * (1 - 0.10 * np.exp(-t * 6)) * (1 + 0.016 * np.sin(TAU * 5.6 * t))
    ph = np.cumsum(fr) / SR
    return (np.sin(TAU * ph) + 0.15 * np.sin(TAU * 2 * ph) + band_noise(tot, 500, 2500, m) * 0.05) * adsr(n, tot - n, 0.10, 0.4, 0.85) * v * 0.6


def champ(m, n, v): return mallet(m, n, v, [1, 2.76, 5.4, 8.1], [1, 0.4, 0.22, 0.1], [4, 6, 9, 13], 0.7, 0.04)


def partysaw(m, n, v): return supersaw(m, n, v, 8500, 0.003, 0.014, 7)


def d_vine():
    n = int(0.3 * SR); t = tt(n)
    return fin(np.tanh(3 * sweep(n, 260, 62, 22)) * np.exp(-t * 11))
def d_sadhorn():
    n = int(0.3 * SR); t = tt(n)
    f = 310 * (1 - 0.10 * t / 0.3)
    return fin(np.tanh(2.5 * np.sin(TAU * np.cumsum(f) / SR) + np.sin(TAU * np.cumsum(f * 2) / SR)) * np.sin(np.pi * t / 0.3) * 0.5, 10)
def d_clapback():
    n = int(0.22 * SR); t = tt(n)
    e = sum(np.where(t >= d, np.exp(-(t - d) * 60), 0) * a for d, a in ((0, .6), (0.008, .7), (0.018, 1), (0.07, .35)))
    return fin(np.round(band_noise(n, 800, 7000, 121) * e * 10) / 10 * 0.5)
def d_kernel():
    n = int(0.05 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(500 + 1500 * t / 0.05) / SR) * np.exp(-t * 60) * 0.7 + band_noise(n, 1500, 9000, 122) * np.exp(-t * 260) * 0.6, 3)
def d_crunch():
    n = int(0.12 * SR); t = tt(n)
    e = sum(np.where(t >= d, np.exp(-(t - d) * 220), 0) for d in (0, 0.02, 0.034, 0.055, 0.07))
    return fin(band_noise(n, 1200, 7000, 123) * e * 0.45)
def d_reel():
    n = int(0.14 * SR); t = tt(n)
    return fin(band_noise(n, 1500, 6000, 124) * (np.sin(TAU * 48 * t) > 0.4) * np.sin(np.pi * t / 0.14) * 0.5)
def d_sleighb():
    n = int(0.22 * SR); t = tt(n)
    return fin((partials(5100, n, [0.2, 0.2, 0.18, 0.15], [14, 16, 18, 20], [1, 1.13, 1.31, 1.52]) + band_noise(n, 6000, 14000, 125) * 0.3) * (np.exp(-t * 20) + 0.5 * np.where(t > 0.05, np.exp(-(t - 0.05) * 24), 0)))
def d_snowstep():
    n = int(0.16 * SR); t = tt(n)
    return fin(band_noise(n, 900, 5000, 126) * (0.5 + 0.5 * np.sin(TAU * 90 * t)) * np.exp(-t * 24) * 0.6)
def d_creak():
    n = int(0.4 * SR); t = tt(n)
    f = 300 + 180 * np.sin(np.pi * t / 0.4)
    return fin(np.sign(np.sin(TAU * np.cumsum(f * 0.14) / SR)) * np.sin(TAU * np.cumsum(f * 3) / SR) * np.sin(np.pi * t / 0.4) * 0.35, 20)
def d_batwing():
    n = int(0.14 * SR); t = tt(n)
    return fin(band_noise(n, 500, 3500, 127) * np.abs(np.sin(TAU * 22 * t)) * np.exp(-t * 14) * 0.6)
def d_cork():
    n = int(0.12 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(280 + 900 * np.minimum(t / 0.02, 1)) / SR) * np.exp(-t * 34) + band_noise(n, 800, 6000, 128) * np.exp(-t * 110) * 0.4)
def d_fizz():
    n = int(0.25 * SR); t = tt(n)
    r = np.random.default_rng(129).random(n)
    return fin(hp(np.where(r > 0.985, r - 0.985, 0) * 60 * np.exp(-t * 7), 2500))
def d_rocket():
    n = int(0.7 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(700 + 1500 * (t / 0.7) ** 0.6) / SR) * np.sin(np.pi * t / 0.7) * 0.25 + band_noise(n, 2000, 9000, 130) * np.sin(np.pi * t / 0.7) * 0.15)
def d_burst():
    n = int(1.0 * SR); t = tt(n)
    return fin(sweep(n, 110, 38, 12) * np.exp(-t * 7) + band_noise(n, 1500, 10000, 131) * np.exp(-t * 5) * 0.3 * (0.4 + 0.6 * (np.random.default_rng(132).random(n // 600 + 1).repeat(600)[:n] > 0.5)), 80)


def erhuish(m, n, v):
    """Two strings and a bow: nasal, sliding into its notes."""
    f = mtof(m)
    tot = n + int(0.06 * SR)
    t = tt(tot)
    fr = f * (1 - 0.05 * np.exp(-t * 18)) * (1 + 0.010 * np.sin(TAU * 6.2 * t) * np.clip(t * 5 - 0.4, 0, 1))
    y = saw(fr, tot) + band_noise(tot, 2500, 7000, m) * 0.05
    return eq(y, [(20, -30), (300, -6), (750, 5), (1300, 0), (2300, 5), (3800, -4), (7000, -22), (24000, -60)]) * adsr(n, tot - n, 0.03, 0.2, 0.9) * v * 0.5


def pipaish(m, n, v): return pluck(m, n, v, 1.0, 4.2, 0.3, 0.09, 0.14)
def zither(m, n, v): return koto(m, n, v)
def dizi(m, n, v): return flute(m, n, v, 0.10, 0.018, 0.008, 0.30, 0.22) + 0.10 * np.tanh(3 * flute(m, n, v, 0.0, 0.018, 0.008, 0.2, 0.2))


def lapsteel(m, n, v):
    f = mtof(m)
    tot = n + int(0.25 * SR)
    t = tt(tot)
    fr = f * (1 - 0.055 * np.exp(-t * 9)) * (1 + 0.006 * np.sin(TAU * 5.0 * t) * np.clip(t * 4 - 0.5, 0, 1))
    ph = np.cumsum(fr) / SR
    y = sum(np.sin(TAU * ph * k) / k ** 1.3 * np.exp(-t * (0.7 + 0.35 * k)) for k in range(1, 12) if f * k < 8000)
    return y * adsr(n, tot - n, 0.008, 0.8, 0.8) * v * 0.6


def toypan(m, n, v): return steelpan(m, n, v)


def hurdy(m, n, v):
    f = mtof(m)
    tot = n + int(0.06 * SR)
    t = tt(tot)
    y = saw(f, tot) + 0.8 * saw(f * 1.004, tot, 0.3) + 0.4 * saw(f * 0.5, tot)
    y = y * (0.8 + 0.2 * np.abs(np.sin(TAU * 5.5 * t)))
    return eq(y, [(20, -20), (200, -2), (700, 3), (1600, 4), (3200, 0), (6000, -14), (24000, -60)]) * adsr(n, tot - n, 0.03, 0.2, 0.92) * v * 0.3


def crystal(m, n, v): return mallet(m, n, v, [1, 2.4, 3.7, 5.1, 7.2], [1, 0.4, 0.28, 0.16, 0.08], [2.0, 2.8, 4, 6, 9], 1.4, 0.015)


def lasertone(m, n, v):
    f = mtof(m)
    tot = n + int(0.12 * SR)
    t = tt(tot)
    y = np.sin(TAU * f * t) + 0.5 * np.sin(TAU * 2.005 * f * t) + 0.25 * np.sin(TAU * 4.01 * f * t)
    return y * (0.72 + 0.28 * np.sign(np.sin(TAU * 41 * t))) * adsr(n, tot - n, 0.008, 0.5, 0.75) * v * 0.45


def scanpad(m, n, v):
    y = polypad(m, n, v)
    t = tt(len(y))
    return y * (0.55 + 0.45 * np.sin(TAU * 6.0 * t) ** 2)


def melodicato(m, n, v): return melodica(m, n, v)
def rulertwang(m, n, v):
    f = mtof(m)
    tot = n + int(0.08 * SR)
    t = tt(tot)
    fr = f * (1 + 0.5 * np.exp(-t * 14))
    return np.sin(TAU * np.cumsum(fr) / SR) * np.exp(-t * 6) * (0.6 + 0.4 * np.sin(TAU * 33 * np.exp(-t) * t)) * decayed(tot, 0.02) * v


def d_lion():
    n = int(0.4 * SR); t = tt(n)
    return fin(sweep(n, 128, 74, 18) * np.exp(-t * 9) + band_noise(n, 300, 3000, 141) * np.exp(-t * 60) * 0.35)
def d_lionrim():
    n = int(0.08 * SR); t = tt(n)
    return fin(np.sin(TAU * 900 * t) * np.exp(-t * 70) + band_noise(n, 1500, 7000, 142) * np.exp(-t * 110) * 0.5, 4)
def d_smallcym():
    n = int(0.35 * SR); t = tt(n)
    return fin(partials(2200, n, [0.3, 0.3, 0.25, 0.2], [9, 10, 12, 14], [1, 1.37, 1.83, 2.41]) + band_noise(n, 3500, 11000, 143) * np.exp(-t * 14) * 0.35)
def d_cracker():
    n = int(0.3 * SR)
    r = np.random.default_rng(144)
    y = np.zeros(n)
    for k in range(9):
        a = int(r.random() * (n - 1500))
        y[a:a + 1200] += band_noise(1200, 800, 9000, 145 + k) * np.exp(-np.arange(1200) / 160) * (0.4 + 0.6 * r.random())
    return fin(y * 0.6)
def d_sandshake():
    n = int(0.2 * SR); t = tt(n)
    return fin(band_noise(n, 3000, 9000, 151) * np.sin(np.pi * t / 0.2) ** 1.5 * 0.4)
def d_surfwash():
    n = int(1.0 * SR); t = tt(n)
    return fin(band_noise(n, 400, 5000, 152) * np.sin(np.pi * t / 1.0) ** 1.6 * 0.4, 60)
def d_bongo():
    n = int(0.16 * SR); t = tt(n)
    return fin(sweep(n, 420, 370, 30) * np.exp(-t * 22) + band_noise(n, 1000, 5000, 153) * np.exp(-t * 110) * 0.3)
def d_bongolo():
    n = int(0.2 * SR); t = tt(n)
    return fin(sweep(n, 300, 262, 30) * np.exp(-t * 18) + band_noise(n, 800, 4000, 154) * np.exp(-t * 100) * 0.3)
def d_cauldron():
    n = int(0.35 * SR); t = tt(n)
    y = sum(np.where(t >= d, np.sin(TAU * (f * (t - d) + 900 * (t - d) ** 2)) * np.exp(-(t - d) * 26), 0) for d, f in ((0, 180), (0.09, 240), (0.15, 150), (0.22, 300)))
    return fin(y * 0.5)
def d_mortar():
    n = int(0.16 * SR); t = tt(n)
    return fin(band_noise(n, 700, 4000, 161) * np.sin(np.pi * t / 0.16) * 0.4 + np.sin(TAU * 640 * t) * np.exp(-t * 60) * 0.5)
def d_owl():
    n = int(0.5 * SR); t = tt(n)
    f = 390 * (1 + 0.04 * np.sin(np.pi * t / 0.5))
    return fin(np.sin(TAU * np.cumsum(f) / SR) * np.sin(np.pi * t / 0.5) ** 1.5 * 0.6, 20)
def d_projector():
    n = int(0.2 * SR); t = tt(n)
    return fin(np.sin(TAU * np.cumsum(140 + 600 * np.exp(-t * 22)) / SR) * np.exp(-t * 13) + band_noise(n, 5000, 14000, 162) * np.exp(-t * 60) * 0.2)
def d_scanclick():
    n = int(0.05 * SR); t = tt(n)
    return fin(np.sign(np.sin(TAU * 3100 * t)) * np.exp(-t * 120) * 0.3 + np.sin(TAU * 1550 * t) * np.exp(-t * 90) * 0.4, 4)
def d_holosnare():
    n = int(0.2 * SR); t = tt(n)
    return fin(band_noise(n, 1500, 11000, 163) * (np.sin(TAU * 120 * t) > 0) * np.exp(-t * 18) * 0.5 + np.sin(TAU * 260 * t) * np.exp(-t * 34) * 0.5)
def d_biro():
    n = int(0.03 * SR); t = tt(n)
    return fin(np.sin(TAU * 2700 * t) * np.exp(-t * 260) * 0.6 + band_noise(n, 2500, 9000, 171) * np.exp(-t * 320) * 0.5, 3)
def d_desk():
    n = int(0.16 * SR); t = tt(n)
    return fin(sweep(n, 170, 110, 30) * np.exp(-t * 24) + band_noise(n, 300, 2500, 172) * np.exp(-t * 70) * 0.4)
def d_deskhi():
    n = int(0.09 * SR); t = tt(n)
    return fin(np.sin(TAU * 380 * t) * np.exp(-t * 50) * 0.7 + band_noise(n, 800, 5000, 173) * np.exp(-t * 110) * 0.5, 5)
def d_scratch():
    n = int(0.14 * SR); t = tt(n)
    return fin(band_noise(n, 1800, 8000, 174) * np.abs(np.sin(TAU * 21 * t)) * np.sin(np.pi * t / 0.14) * 0.5)
