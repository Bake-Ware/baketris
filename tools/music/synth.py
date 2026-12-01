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
