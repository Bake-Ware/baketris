"""Baketris's sound effects: assets/sfx/*.wav (48 kHz mono), all synthesised here. Each
theme has its own ten (t<N>_move ... t<N>_kaboom); the rest are shared. The idea of each
set follows the Rook Deck app's sfx.py (square zaps, bells, rock and hiss, 8-bit, pops);
the hard drop is a "ka-chunk" everywhere: a click, 28 ms, then the weight.

    python3 tools/make_sfx.py       # needs numpy"""

import wave
from pathlib import Path

import numpy as np

SR = 48000
OUT = Path(__file__).resolve().parent.parent / "assets" / "sfx"
rng = np.random.default_rng(7)


def T(d):
    return np.arange(int(SR * d)) / SR


def fade(x, a=0.0015, r=0.008):
    n = len(x)
    e = np.ones(n)
    k = min(n, max(1, int(a * SR)))
    e[:k] = np.linspace(0, 1, k)
    k = min(n, max(1, int(r * SR)))
    e[-k:] *= np.linspace(1, 0, k)
    return x * e


def tone(d, f0, f1, shape="sin", vol=1.0, dec=5.0):
    t = T(d)
    u = t / d
    f = f1 + (f0 - f1) * np.exp(-u * 5) if f1 < f0 else f0 + (f1 - f0) * u
    ph = np.cumsum(f) / SR
    if shape == "sin":
        y = np.sin(2 * np.pi * ph)
    elif shape == "sq":                                    # a soft square: odd harmonics under 12 kHz
        y = sum(np.sin(2 * np.pi * ph * k) / k * (f * k < 12000) for k in range(1, 16, 2))
    elif shape == "tri":
        y = sum(np.sin(2 * np.pi * ph * k) / k ** 2 * (-1) ** ((k - 1) // 2) for k in range(1, 12, 2))
    else:
        y = sum(np.sin(2 * np.pi * ph * k) / k * (f * k < 12000) for k in range(1, 24)) * 0.7
    return fade(y * np.exp(-dec * u) * vol)


def noise(d, lo, hi, vol=1.0, dec=5.0):
    n = int(SR * d)
    X = np.fft.rfft(rng.standard_normal(n + 2048))
    f = np.fft.rfftfreq(n + 2048, 1 / SR)
    X *= 1 / np.sqrt(1 + (np.maximum(lo, 1) / np.maximum(f, 1)) ** 6) / np.sqrt(1 + (f / hi) ** 6)
    y = np.fft.irfft(X)[1024:1024 + n]
    y /= np.sqrt(np.mean(y ** 2)) * 2.5
    return fade(y * np.exp(-dec * np.arange(n) / n) * vol)


def bell(d, f, vol, ratios=((1, 1), (2.76, 0.5), (5.40, 0.25), (8.93, 0.12))):
    t = T(d)
    return fade(sum(np.sin(2 * np.pi * f * r * t) * a * np.exp(-t / d * (4 + 2 * r)) for r, a in ratios if f * r < 20000) * vol)


def mix(*parts):
    """(x) or (x, at seconds)."""
    ps = [(p, 0.0) if isinstance(p, np.ndarray) else p for p in parts]
    n = max(len(x) + int(a * SR) for x, a in ps)
    y = np.zeros(n)
    for x, a in ps:
        k = int(a * SR)
        y[k:k + len(x)] += x
    return y


def seq(*xs):
    return np.concatenate(xs)


def arp(fs, each, shape, vol):
    return seq(*[tone(each, f, f, shape, vol, 1.5) for f in fs])


def crush(x, bits, hold):
    y = np.round(x * 2 ** (bits - 1)) / 2 ** (bits - 1)
    return np.repeat(y[::hold], hold)[:len(x)]


def echo(x, d, fb, taps):
    return mix(x, *[(x * fb ** k, d * k) for k in range(1, taps + 1)])


def crackle(d, n, vol):
    y = np.zeros(int(SR * d))
    for _ in range(n):
        at = int(rng.random() ** 1.6 * (len(y) - 700))
        y[at:at + 600] += noise(0.0125, 1500, 9000, vol * rng.random(), 8)[:600]
    return y


def clip(x, g):
    return np.tanh(x * g) / np.tanh(g)


UP = [523, 659, 784, 1047, 1319, 1568, 2093]


def boom(d, f0, f1, v, dec=4):
    return tone(d, f0, f1, "sin", v, dec)


def theme(t):
    w = {}
    if t == 0:                                             # GARAGE: steel, chains, oil drums
        clank = lambda f, d, v: bell(d, f, v, ((1, 1), (1.51, .8), (2.31, .6), (3.17, .5), (4.83, .3)))
        w["move"] = mix(noise(0.02, 1500, 6000, 0.25, 7), clank(1900, 0.03, 0.06))
        w["rot"] = mix(noise(0.03, 900, 5000, 0.3, 6), (clank(1250, 0.07, 0.14), 0.012))
        w["hold"] = mix(clank(700, 0.12, 0.2), (clank(930, 0.14, 0.2), 0.06))
        w["lock"] = mix(boom(0.12, 140, 55, 0.6, 6), clank(420, 0.1, 0.2), noise(0.05, 200, 2500, 0.5, 8))
        w["hard"] = clip(mix(noise(0.015, 1500, 8000, 0.6, 4), (boom(0.36, 120, 32, 1.1, 6), 0.028), (noise(0.14, 100, 1800, 0.9, 7), 0.028), (clank(210, 0.35, 0.5), 0.028), (clank(620, 0.22, 0.2), 0.03)), 1.7)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.4 + 0.1 * k, 90, 28, 1.0), noise(0.2 + 0.06 * k, 150, 3500, 0.7, 6), *[(clank(380 * 1.18 ** i, 0.35, 0.28), 0.045 * i) for i in range(k + 2)]), 1.6)
        w["kaboom"] = clip(mix(boom(1.8, 80, 18, 1.1, 2.2), noise(1.7, 60, 2200, 1.0, 3.2), noise(0.5, 2000, 9000, 0.4, 4), *[(clank(160 + 90 * rng.random() * 8, 0.6, 0.25), 0.05 + rng.random() * 0.7) for _ in range(12)]), 2.2)
    elif t == 1:                                           # NEON: zaps and synth
        w["move"] = tone(0.02, 900, 800, "sq", 0.1, 5)
        w["rot"] = mix(tone(0.04, 1400, 1800, "tri", 0.25, 4), tone(0.05, 220, 160, "sin", 0.25, 6))
        w["hold"] = seq(tone(0.04, 440, 660, "tri", 0.3, 2), tone(0.08, 880, 990, "tri", 0.26, 3))
        w["lock"] = clip(mix(noise(0.01, 2000, 9000, 0.3, 3), (boom(0.13, 150, 50, 0.7, 7), 0.012), (noise(0.05, 100, 2500, 0.5, 9), 0.012)), 1.3)
        w["hard"] = clip(mix(noise(0.012, 2000, 10000, 0.6, 3), tone(0.012, 2600, 1800, "sq", 0.15, 2), (boom(0.32, 130, 34, 1.1, 6), 0.028), (noise(0.10, 100, 2400, 0.9, 9), 0.028), (tone(0.12, 82, 44, "saw", 0.3, 6), 0.028)), 1.7)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.45 + 0.12 * k, 85, 28, 1.0, 4.2), noise(0.22 + 0.06 * k, 100, 2600, 0.7, 6), arp(UP[:k + 1], 0.045, "tri", 0.32), (echo(tone(0.1, UP[k], UP[k] * 2, "saw", 0.12, 3), 0.09, 0.5, 3), 0.045 * (k + 1))), 1.6)
        w["kaboom"] = clip(mix(noise(0.04, 500, 12000, 1.0, 4), boom(1.7, 78, 16, 1.1, 2), noise(1.8, 60, 2400, 0.9, 3.2), tone(0.5, 58, 28, "saw", 0.5, 4), (tone(0.9, 1800, 90, "saw", 0.16, 3), 0.03)), 2.3)
    elif t == 2:                                           # FORGE: rock, hiss, hammer
        w["move"] = noise(0.035, 100, 1200, 0.35, 6)
        w["rot"] = mix(noise(0.08, 100, 1500, 0.4, 4), noise(0.05, 3000, 9000, 0.1, 8))
        w["hold"] = mix(noise(0.2, 200, 1800, 0.4, 2), noise(0.2, 3000, 9000, 0.12, 3))
        w["lock"] = mix(noise(0.28, 3500, 10000, 0.22, 5), boom(0.1, 130, 50, 0.6, 7), noise(0.06, 80, 900, 0.5, 6))
        w["hard"] = clip(mix(noise(0.02, 600, 5000, 0.6, 4), (boom(0.45, 92, 24, 1.2, 4), 0.028), (noise(0.2, 60, 900, 1.0, 6), 0.028), (bell(0.3, 330, 0.22), 0.028), (noise(0.5, 3500, 10000, 0.22, 4), 0.06)), 1.8)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.6 + 0.15 * k, 72, 20, 1.1, 3.5), noise(0.4 + 0.1 * k, 60, 1200, 0.8, 4), noise(0.6 + 0.2 * k, 3500, 10000, 0.24, 3), crackle(0.6 + 0.2 * k, 40 + 20 * k, 0.8), *[(bell(0.3, 290 * 1.26 ** i, 0.16), 0.05 * i) for i in range(k)]), 1.7)
        w["kaboom"] = clip(mix(boom(2.2, 62, 15, 1.1, 1.7), noise(2.3, 40, 900, 1.1, 2.4), crackle(2.0, 220, 0.9), noise(1.5, 2500, 9000, 0.28, 2.4)), 2.4)
    elif t == 3:                                           # GLACIER: glass and ice
        w["move"] = bell(0.06, 2637, 0.12)
        w["rot"] = mix(bell(0.12, 1760, 0.18), bell(0.1, 2637, 0.1))
        w["hold"] = seq(bell(0.08, 1319, 0.18), bell(0.16, 1976, 0.18))
        w["lock"] = mix(bell(0.12, 3136, 0.14), boom(0.07, 140, 60, 0.45, 8), noise(0.03, 3000, 10000, 0.2, 6))
        w["hard"] = clip(mix(noise(0.014, 3000, 12000, 0.5, 2), (boom(0.3, 115, 34, 1.1, 6), 0.028), (bell(0.4, 2349, 0.2), 0.03), (noise(0.12, 2500, 9000, 0.4, 6), 0.028), (noise(0.06, 100, 1200, 0.6, 8), 0.028)), 1.6)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(noise(0.35 + 0.1 * k, 3500, 12000, 0.4, 5), crackle(0.3 + 0.1 * k, 25 + 15 * k, 0.9), boom(0.4 + 0.1 * k, 88, 28, 1.0, 4.5), *[(bell(0.45, 1568 * 2 ** (i * 4 / 12), 0.14), 0.035 * i) for i in range(k + 2)]), 1.5)
        w["kaboom"] = clip(mix(noise(1.2, 3000, 12000, 0.6, 3), crackle(1.1, 150, 1.1), boom(1.7, 72, 16, 1.1, 2), noise(1.2, 60, 900, 0.7, 4), *[(bell(0.7, 1400 + rng.random() * 3000, 0.12), 0.06 * i) for i in range(9)]), 2.2)
    elif t == 4:                                           # VOXEL TUBE: 8 bits
        cr = lambda x, b=4, h=3: crush(x, b, h)
        w["move"] = cr(tone(0.018, 1046, 1046, "sq", 0.2, 0.1))
        w["rot"] = cr(seq(tone(0.022, 784, 784, "sq", 0.22, 0.1), tone(0.022, 1175, 1175, "sq", 0.22, 0.1)))
        w["hold"] = cr(arp([523, 784, 1046], 0.03, "sq", 0.22))
        w["lock"] = cr(mix(noise(0.05, 300, 9000, 0.4, 6), tone(0.06, 110, 90, "sq", 0.35, 4)), 3, 4)
        w["hard"] = clip(mix(cr(noise(0.012, 1000, 9000, 0.5, 2), 3, 4), (cr(mix(noise(0.1, 100, 6000, 0.7, 5), tone(0.17, 98, 35, "sq", 0.8, 4)), 3, 5), 0.028), (boom(0.25, 100, 34, 0.7, 6), 0.028)), 1.5)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(cr(mix(arp(UP[:k + 2], 0.04, "sq", 0.28), noise(0.14 + 0.05 * k, 200, 9000, 0.5, 6))), boom(0.3 + 0.08 * k, 90, 30, 0.8)), 1.3)
        w["kaboom"] = clip(mix(cr(noise(1.4, 60, 7000, 1.0, 3.4), 3, 7), cr(tone(0.7, 72, 25, "sq", 0.6, 3), 4, 4), boom(1.2, 58, 20, 1.0, 2.4)), 1.8)
    elif t == 5:                                           # TOYBOX: wood and pops
        knock = lambda f, d, v: mix(tone(d, f * 1.15, f, "sin", v, 9), tone(d * 0.6, f * 2.7, f * 2.6, "sin", v * 0.4, 12), noise(0.008, 800, 6000, v * 0.5, 6))
        w["move"] = knock(900, 0.04, 0.22)
        w["rot"] = mix(tone(0.09, 300, 740, "sin", 0.28, 3), knock(1200, 0.03, 0.1))
        w["hold"] = tone(0.14, 500, 1500, "sin", 0.26, 1.5)
        w["lock"] = knock(330, 0.09, 0.6)
        w["hard"] = clip(mix(knock(1500, 0.02, 0.4), (knock(180, 0.25, 1.0), 0.028), (boom(0.24, 130, 45, 0.9, 6), 0.028), (tone(0.06, 500, 1400, "sin", 0.18, 3), 0.08)), 1.5)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.4, 100, 40, 0.8, 5), *[(tone(0.06, 400 + 150 * i, 1200 + 300 * i, "sin", 0.3, 3), 0.045 * i) for i in range(k + 3)], *[(knock(520 * 1.19 ** i, 0.09, 0.25), 0.05 * i) for i in range(k + 2)]), 1.4)
        w["kaboom"] = clip(mix(tone(0.7, 90, 300, "sin", 0.4, 2), boom(1.5, 74, 20, 1.1, 2.2), noise(0.9, 80, 1500, 0.7, 4), *[(knock(250 + rng.random() * 900, 0.1, 0.4), rng.random() * 0.8) for _ in range(22)]), 2.0)
    elif t == 6:                                           # ABYSS: bubbles, sonar, deep thuds
        blub = lambda f, d, v: tone(d, f, f * 2.2, "sin", v, 3)
        deep = lambda x: np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (np.fft.rfftfreq(len(x), 1 / SR) / 2600) ** 4), len(x))
        w["move"] = blub(700, 0.03, 0.22)
        w["rot"] = mix(blub(500, 0.06, 0.28), (blub(820, 0.05, 0.16), 0.03))
        w["hold"] = echo(tone(0.12, 1250, 1240, "sin", 0.22, 3), 0.12, 0.45, 3)
        w["lock"] = mix(deep(noise(0.12, 60, 900, 0.6, 5)), boom(0.16, 120, 50, 0.6, 5), (blub(600, 0.05, 0.14), 0.07))
        w["hard"] = clip(mix(deep(noise(0.02, 400, 4000, 0.7, 4)), (boom(0.5, 105, 28, 1.2, 4), 0.028), (deep(noise(0.25, 50, 900, 0.9, 5)), 0.028), *[(blub(350 + 120 * i, 0.07, 0.16), 0.12 + 0.05 * i) for i in range(4)]), 1.7)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.6 + 0.1 * k, 85, 24, 1.0, 3.5), deep(noise(0.5 + 0.1 * k, 60, 1500, 0.6, 4)), *[(blub(420 * 1.2 ** i, 0.09, 0.26), 0.055 * i) for i in range(k + 4)], (echo(tone(0.16, UP[k], UP[k], "sin", 0.2, 3), 0.14, 0.45, 3), 0.1)), 1.5)
        w["kaboom"] = clip(mix(boom(2.2, 66, 16, 1.2, 1.8), deep(noise(2.0, 40, 1100, 1.1, 2.8)), *[(blub(200 + 700 * rng.random(), 0.10, 0.3), 0.2 + 1.4 * rng.random()) for _ in range(26)]), 2.1)
    elif t == 7:                                           # PAPER: flicks, tears, a wood block
        flick = lambda v, d=0.03: noise(d, 1800, 11000, v, 6)
        tear = lambda d, v: mix(*[(noise(0.02, 1500, 9000, v * (0.5 + rng.random() * 0.5), 4), d * i / 14) for i in range(14)])
        wood = lambda f, d, v: mix(tone(d, f * 1.1, f, "sin", v, 9), tone(d * 0.5, f * 2.4, f * 2.4, "sin", v * 0.3, 12))
        w["move"] = flick(0.22, 0.02)
        w["rot"] = mix(flick(0.26), (flick(0.2), 0.03))
        w["hold"] = tear(0.12, 0.28)
        w["lock"] = mix(wood(420, 0.08, 0.5), flick(0.25))
        w["hard"] = clip(mix(flick(0.5, 0.025), (wood(190, 0.22, 1.0), 0.028), (boom(0.26, 125, 44, 0.9, 6), 0.028), (noise(0.16, 500, 6000, 0.45, 6), 0.03)), 1.5)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.4, 100, 38, 0.8, 5), tear(0.16 + 0.07 * k, 0.5), *[(bell(0.5, 587 * 1.122 ** (i * 2), 0.16, ((1, 1), (2.0, .3), (3.0, .1))), 0.06 * i) for i in range(k + 1)]), 1.4)
        w["kaboom"] = clip(mix(boom(1.5, 78, 22, 1.1, 2.4), noise(1.1, 300, 5000, 0.7, 4), tear(0.7, 0.7), *[(wood(160 + 60 * i, 0.25, 0.4), 0.09 * i) for i in range(6)]), 1.9)
    elif t == 8:                                           # CLOCKWORK: ticks, ratchets, struck brass
        tick = lambda f, v: mix(bell(0.03, f, v, ((1, 1), (1.6, .6), (2.9, .3))), noise(0.005, 2500, 12000, v, 4))
        brass = lambda f, d, v: bell(d, f, v, ((1, 1), (2.0, .5), (2.7, .45), (4.1, .25), (5.4, .15)))
        w["move"] = tick(2600, 0.2)
        w["rot"] = mix(tick(1900, 0.22), (tick(2300, 0.2), 0.025), (tick(2700, 0.18), 0.05))
        w["hold"] = mix(*[(tick(1500 + 130 * i, 0.18), 0.018 * i) for i in range(7)])
        w["lock"] = mix(tick(1200, 0.35), brass(330, 0.15, 0.25), boom(0.1, 130, 55, 0.5, 6))
        w["hard"] = clip(mix(tick(2100, 0.6), (boom(0.36, 115, 32, 1.1, 5), 0.028), (brass(196, 0.5, 0.45), 0.028), (noise(0.1, 150, 2200, 0.8, 7), 0.028), *[(tick(1700, 0.16), 0.1 + 0.03 * i) for i in range(3)]), 1.6)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.5, 85, 28, 0.9, 4), *[(tick(1500 + 200 * i, 0.25), 0.02 * i) for i in range(k * 3)], *[(brass(392 * 1.26 ** i, 0.6, 0.22), 0.07 * i) for i in range(k + 1)]), 1.5)
        w["kaboom"] = clip(mix(boom(1.9, 74, 18, 1.1, 2.1), noise(1.4, 70, 2600, 0.9, 3.4), noise(1.2, 3000, 10000, 0.35, 2.5), *[(brass(140 + 500 * rng.random(), 0.8, 0.25), 0.9 * rng.random()) for _ in range(12)], *[(tick(1200 + 2000 * rng.random(), 0.3), 1.2 * rng.random()) for _ in range(20)]), 2.1)
    elif t == 9:                                           # CIRCUIT: relays, data chirps, a transformer's hum
        rel = lambda v: mix(noise(0.006, 1500, 9000, v, 3), (tone(0.02, 1800, 1500, "tri", v * 0.4, 6), 0.004))
        chirp = lambda f0, f1, d, v: tone(d, f0, f1, "sq", v, 2)
        w["move"] = mix(rel(0.16), chirp(2400, 2500, 0.012, 0.06))
        w["rot"] = mix(rel(0.2), (chirp(1600, 2600, 0.03, 0.1), 0.008))
        w["hold"] = seq(chirp(900, 900, 0.03, 0.14), chirp(1350, 1350, 0.03, 0.14), chirp(1800, 1800, 0.04, 0.14))
        w["lock"] = mix(rel(0.45), boom(0.1, 140, 60, 0.5, 6))
        w["hard"] = clip(mix(rel(0.7), (boom(0.34, 120, 34, 1.1, 5), 0.028), (tone(0.22, 100, 100, "saw", 0.3, 5), 0.028), (noise(0.08, 300, 5000, 0.8, 7), 0.028), (chirp(3000, 300, 0.07, 0.12), 0.03)), 1.6)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.5, 90, 28, 0.9, 4), crackle(0.3 + 0.1 * k, 20 + 18 * k, 0.7), *[(chirp(UP[i], UP[i] * 1.5, 0.06, 0.18), 0.045 * i) for i in range(k + 2)]), 1.5)
        w["kaboom"] = clip(mix(tone(0.9, 100, 60, "saw", 0.45, 2), boom(1.7, 78, 16, 1.1, 2), noise(1.4, 80, 4000, 0.9, 3.5), crackle(1.5, 180, 1.0), (tone(0.8, 2400, 80, "saw", 0.18, 3), 0.02)), 2.2)
    elif t == 10:                                          # TEMPLE: stone on stone, drums, a shell horn
        drum = lambda f, d, v: mix(tone(d, f * 1.7, f, "sin", v, 6), noise(0.03, 200, 2500, v * 0.4, 7))
        grind = lambda d, v: noise(d, 120, 1400, v, 2) * (0.6 + 0.4 * np.sin(np.arange(int(SR * d)) * 0.011))
        w["move"] = mix(drum(520, 0.04, 0.2), noise(0.02, 600, 4000, 0.14, 6))
        w["rot"] = grind(0.07, 0.4)
        w["hold"] = mix(drum(180, 0.16, 0.45), (drum(240, 0.14, 0.4), 0.08))
        w["lock"] = mix(drum(150, 0.14, 0.6), noise(0.08, 150, 1800, 0.5, 6))
        w["hard"] = clip(mix(noise(0.02, 500, 5000, 0.6, 4), (drum(72, 0.5, 1.2), 0.028), (grind(0.18, 0.8), 0.03), (noise(0.2, 60, 1000, 0.9, 6), 0.028), (crackle(0.3, 14, 0.5), 0.06)), 1.7)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(*[(drum(95 + 18 * i, 0.4, 0.8), 0.09 * i) for i in range(k + 1)], noise(0.5, 80, 1600, 0.6, 4), (tone(0.35 + 0.1 * k, 294, 294, "tri", 0.3, 1.5), 0.05), (tone(0.35 + 0.1 * k, 441, 441, "tri", 0.2, 1.5), 0.05)), 1.5)
        w["kaboom"] = clip(mix(drum(52, 2.0, 1.3), noise(2.0, 40, 1300, 1.1, 2.6), crackle(1.8, 120, 0.8), *[(drum(80 + 20 * (i % 3), 0.5, 0.7), 0.16 * i) for i in range(6)]), 2.2)
    elif t == 11:                                          # BAKERY: pots, dough, an oven bell
        pot = lambda f, d, v: bell(d, f, v, ((1, 1), (1.47, .5), (2.09, .4), (2.9, .2)))
        dough = lambda v: mix(tone(0.09, 210, 85, "sin", v, 5), noise(0.05, 100, 900, v * 0.6, 6))
        w["move"] = pot(1500, 0.04, 0.14)
        w["rot"] = mix(tone(0.08, 320, 620, "sin", 0.26, 3), pot(2100, 0.05, 0.08))
        w["hold"] = mix(pot(1175, 0.2, 0.2), (pot(1568, 0.22, 0.2), 0.07))
        w["lock"] = dough(0.7)
        w["hard"] = clip(mix(pot(900, 0.03, 0.5), (dough(1.0), 0.028), (boom(0.3, 125, 42, 1.0, 6), 0.028), (pot(330, 0.3, 0.3), 0.03)), 1.5)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.4, 100, 38, 0.8, 5), noise(0.25, 1500, 7000, 0.22, 4), *[(pot(660 * 1.189 ** (i * 2), 0.5, 0.22), 0.06 * i) for i in range(k + 2)]), 1.4)
        w["kaboom"] = clip(mix(boom(1.6, 78, 20, 1.1, 2.2), noise(1.2, 80, 2500, 0.8, 3.6), (bell(1.4, 1568, 0.3, ((1, 1), (2.0, .4), (3.0, .2))), 0.1), *[(pot(300 + 1200 * rng.random(), 0.4, 0.28), 0.9 * rng.random()) for _ in range(14)]), 1.9)
    elif t == 12:                                          # COSMOS: warps and crystal
        cry = lambda f, d, v: bell(d, f, v, ((1, 1), (2.0, .5), (3.01, .3), (4.02, .15)))
        w["move"] = echo(tone(0.02, 1500, 1400, "sin", 0.16, 4), 0.07, 0.4, 2)
        w["rot"] = mix(tone(0.07, 2200, 500, "tri", 0.22, 3), cry(2637, 0.1, 0.08))
        w["hold"] = echo(tone(0.16, 240, 1900, "sin", 0.22, 1), 0.09, 0.35, 3)
        w["lock"] = echo(boom(0.12, 170, 60, 0.6, 6), 0.11, 0.35, 2)
        w["hard"] = clip(echo(mix(tone(0.03, 2400, 900, "tri", 0.4, 3), (boom(0.36, 118, 28, 1.1, 5), 0.028), (noise(0.1, 100, 1800, 0.7, 8), 0.028), (cry(1568, 0.3, 0.16), 0.03)), 0.14, 0.3, 2), 1.6)
        for k in range(1, 5):
            w[f"c{k}"] = clip(echo(mix(tone(0.3 + 0.1 * k, 260, 1800 + 300 * k, "tri", 0.22, 2), boom(0.5, 80, 24, 0.9, 4), *[(cry(1047 * 1.335 ** i, 0.5, 0.14), 0.06 * i) for i in range(k + 1)]), 0.15, 0.35, 3), 1.5)
        swell = noise(0.45, 200, 5000, 0.6, 4)[::-1]
        w["kaboom"] = clip(echo(mix(swell * 0.8, (mix(boom(1.8, 72, 15, 1.2, 2), noise(1.4, 60, 2400, 0.9, 3.2), tone(1.0, 900, 60, "saw", 0.2, 3)), 0.1)), 0.21, 0.3, 3), 2.0)
    elif t == 13:                                          # STORM: thunder, rods, wet copper
        zap = lambda v, d=0.05: noise(d, 1500, 11000, v, 6) * (0.5 + 0.5 * np.sign(np.sin(np.arange(int(SR * d)) * 0.05)))
        rod = lambda f, d, v: bell(d, f, v, ((1, 1), (2.4, .5), (3.9, .4), (5.9, .2)))
        w["move"] = mix(zap(0.16, 0.018), rod(2300, 0.03, 0.05))
        w["rot"] = mix(zap(0.2, 0.035), (rod(1500, 0.06, 0.14), 0.008))
        w["hold"] = mix(rod(820, 0.16, 0.2), (zap(0.22, 0.06), 0.06))
        w["lock"] = mix(boom(0.14, 130, 55, 0.6, 6), rod(520, 0.12, 0.18), noise(0.06, 300, 3000, 0.4, 7))
        w["hard"] = clip(mix(zap(0.6, 0.03), (boom(0.5, 110, 28, 1.2, 4), 0.028), (rod(260, 0.4, 0.4), 0.028), (noise(0.3, 40, 700, 0.9, 4), 0.03)), 1.7)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(zap(0.7, 0.10 + 0.05 * k), boom(0.7 + 0.15 * k, 90, 22, 1.0, 3), noise(0.8 + 0.2 * k, 30, 500, 0.9, 3), *[(rod(440 * 1.26 ** i, 0.4, 0.18), 0.05 * i) for i in range(k + 1)]), 1.6)
        w["kaboom"] = clip(mix(zap(1.0, 0.25), (noise(2.6, 25, 420, 1.2, 2.0), 0.05), boom(2.2, 70, 14, 1.2, 1.8), crackle(1.2, 120, 1.0)), 2.3)
    elif t == 14:                                          # PINBALL: solenoids, bumpers, chimes
        sol = lambda v: mix(noise(0.008, 1200, 8000, v, 3), tone(0.03, 190, 120, "sin", v, 5))
        chime = lambda f, d, v: bell(d, f, v, ((1, 1), (2.01, .35), (3.0, .2), (5.2, .1)))
        w["move"] = sol(0.16)
        w["rot"] = mix(sol(0.2), (chime(1760, 0.08, 0.12), 0.01))
        w["hold"] = mix(chime(988, 0.14, 0.2), (chime(1319, 0.16, 0.2), 0.06))
        w["lock"] = mix(sol(0.6), boom(0.1, 150, 65, 0.5, 6))
        w["hard"] = clip(mix(sol(0.9), (boom(0.3, 140, 40, 1.1, 5), 0.028), (noise(0.07, 400, 5000, 0.8, 7), 0.028), (chime(740, 0.3, 0.25), 0.03), (sol(0.4), 0.09)), 1.6)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.4, 100, 36, 0.9, 4), *[(mix(sol(0.4), chime(523 * 1.189 ** (i * 2), 0.4, 0.3)), 0.07 * i) for i in range(k + 3)]), 1.5)
        w["kaboom"] = clip(mix(boom(1.6, 84, 18, 1.1, 2.2), noise(1.0, 100, 3500, 0.8, 4), *[(chime(523 * 1.0595 ** rng.integers(0, 24), 0.5, 0.3), 1.2 * rng.random()) for _ in range(20)], *[(sol(0.5), 0.08 * i) for i in range(10)]), 2.0)
    elif t == 15:                                          # HIVE: buzzes, drops, wax
        buzz = lambda f, d, v: tone(d, f, f * 1.06, "saw", v, 1) * (0.7 + 0.3 * np.sin(np.arange(int(SR * d)) * 0.012))
        glop = lambda f, d, v: tone(d, f * 0.6, f * 1.5, "sin", v, 3)
        w["move"] = glop(520, 0.03, 0.2)
        w["rot"] = mix(buzz(230, 0.06, 0.14), glop(700, 0.05, 0.2))
        w["hold"] = mix(buzz(196, 0.16, 0.16), (buzz(262, 0.14, 0.14), 0.08))
        w["lock"] = mix(glop(300, 0.09, 0.5), noise(0.05, 100, 1500, 0.4, 6))
        w["hard"] = clip(mix(glop(700, 0.03, 0.4), (boom(0.34, 120, 38, 1.1, 5), 0.028), (glop(240, 0.2, 0.6), 0.03), (noise(0.12, 80, 1200, 0.7, 6), 0.028), (buzz(130, 0.2, 0.16), 0.06)), 1.6)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.45, 95, 34, 0.9, 4), *[(glop(380 * 1.19 ** i, 0.10, 0.34), 0.05 * i) for i in range(k + 4)], buzz(196, 0.3 + 0.08 * k, 0.12), (bell(0.5, 1175, 0.14), 0.05)), 1.4)
        w["kaboom"] = clip(mix(boom(1.7, 78, 20, 1.1, 2.1), noise(1.3, 60, 1500, 0.9, 3.2), *[(buzz(120 + 300 * rng.random(), 0.5, 0.2), 0.8 * rng.random()) for _ in range(10)], *[(glop(200 + 500 * rng.random(), 0.12, 0.4), 1.1 * rng.random()) for _ in range(16)]), 2.0)
    elif t == 16:                                          # GARDEN: bamboo, a small bell, water
        bam = lambda f, d, v: mix(tone(d, f * 1.1, f, "sin", v, 8), tone(d * 0.5, f * 2.76, f * 2.7, "sin", v * 0.45, 11), noise(0.006, 900, 6000, v * 0.5, 5))
        suzu = lambda f, d, v: bell(d, f, v, ((1, 1), (2.02, .4), (3.6, .25), (5.1, .12)))
        w["move"] = bam(1150, 0.04, 0.2)
        w["rot"] = mix(bam(820, 0.06, 0.24), (suzu(2350, 0.12, 0.06), 0.02))
        w["hold"] = mix(suzu(1175, 0.3, 0.2), (suzu(1568, 0.3, 0.16), 0.07))
        w["lock"] = bam(310, 0.14, 0.7)
        w["hard"] = clip(mix(bam(1400, 0.03, 0.5), (bam(150, 0.4, 1.1), 0.028), (boom(0.4, 110, 45, 0.9, 5), 0.028), (noise(0.06, 200, 2500, 0.6, 7), 0.028), (suzu(880, 0.5, 0.12), 0.04)), 1.5)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.6, 92, 40, 0.9, 4), bam(220, 0.3, 0.6), *[(suzu(587 * [1, 1.122, 1.335, 1.498, 1.782, 2][i], 0.8, 0.2), 0.08 * i) for i in range(k + 1)], (tone(0.12, 600, 1300, "sin", 0.2, 3), 0.1)), 1.4)
        w["kaboom"] = clip(mix(boom(2.0, 80, 24, 1.2, 2.0), noise(1.0, 60, 1400, 0.7, 4), (suzu(196, 2.0, 0.5), 0.04), *[(bam(150 + 500 * rng.random(), 0.2, 0.5), 0.9 * rng.random()) for _ in range(12)]), 1.9)
    elif t == 17:                                          # DISCO: claps, stabs, a sweep
        clap = lambda v: mix(*[(noise(0.05, 900, 5200, v, 6), 0.011 * i) for i in range(3)])
        stab = lambda f, d, v: mix(tone(d, f, f, "saw", v, 4), tone(d, f * 1.26, f * 1.26, "saw", v * 0.8, 4), tone(d, f * 1.5, f * 1.5, "saw", v * 0.7, 4))
        w["move"] = noise(0.025, 6000, 14000, 0.22, 6)
        w["rot"] = mix(clap(0.18), tone(0.04, 1000, 1400, "tri", 0.2, 4))
        w["hold"] = stab(440, 0.12, 0.16)
        w["lock"] = mix(boom(0.12, 140, 55, 0.7, 6), clap(0.25))
        w["hard"] = clip(mix(clap(0.5), (boom(0.34, 135, 44, 1.2, 5), 0.028), (noise(0.06, 2000, 9000, 0.5, 7), 0.028), (stab(220, 0.14, 0.16), 0.03)), 1.6)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.45, 100, 40, 1.0, 4), clap(0.6), *[(stab(392 * 1.189 ** (i * 2), 0.16, 0.2), 0.09 * i) for i in range(k)], (tone(0.4 + 0.1 * k, 400, 3000, "saw", 0.10, 1.5), 0.02)), 1.5)
        w["kaboom"] = clip(mix(boom(1.6, 88, 20, 1.2, 2.2), clap(0.9), noise(1.6, 1500, 11000, 0.5, 3), (tone(1.0, 2600, 90, "saw", 0.22, 2.5), 0.02), (stab(262, 0.7, 0.3), 0.05)), 2.1)
    elif t == 18:                                          # CATHEDRAL: stone, bells, a low pipe
        pipe = lambda f, d, v: mix(*[(tone(d, f * h, f * h, "sin", v / h, 1.5), 0.0) for h in (1, 2, 3, 4, 6)])
        big = lambda f, d, v: bell(d, f, v, ((0.5, .4), (1, 1), (1.19, .5), (1.5, .35), (2.0, .6), (2.6, .3)))
        w["move"] = mix(noise(0.02, 500, 3000, 0.2, 6), big(1568, 0.04, 0.06))
        w["rot"] = mix(pipe(392, 0.07, 0.14), noise(0.02, 600, 4000, 0.15, 6))
        w["hold"] = mix(pipe(294, 0.18, 0.16), (pipe(440, 0.18, 0.14), 0.07))
        w["lock"] = mix(noise(0.10, 100, 1500, 0.6, 6), boom(0.16, 110, 50, 0.6, 5))
        w["hard"] = clip(mix(noise(0.02, 500, 4000, 0.6, 4), (boom(0.5, 95, 30, 1.2, 4), 0.028), (noise(0.25, 50, 900, 0.9, 5), 0.028), (big(196, 0.8, 0.35), 0.03)), 1.7)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.7, 80, 26, 0.9, 3.5), noise(0.4, 60, 1200, 0.6, 4), *[(big(392 * 1.26 ** i, 1.2, 0.26), 0.10 * i) for i in range(k)], pipe(196, 0.5 + 0.1 * k, 0.2)), 1.5)
        w["kaboom"] = clip(mix(boom(2.4, 62, 16, 1.2, 1.7), noise(1.8, 40, 900, 1.0, 2.8), pipe(65.4, 2.0, 0.5), (big(98, 2.4, 0.5), 0.03), crackle(1.2, 70, 0.7)), 2.1)
    elif t == 19:                                          # DESERT: hand drums, clay, sand
        dum = lambda v: mix(tone(0.3, 150, 82, "sin", v, 5), noise(0.02, 200, 2000, v * 0.4, 6))
        tek = lambda v: mix(noise(0.03, 1800, 9000, v, 6), tone(0.05, 760, 700, "sin", v * 0.6, 8))
        clay = lambda f, d, v: bell(d, f, v, ((1, 1), (1.6, .4), (2.7, .2)))
        sand = lambda d, v: noise(d, 2500, 9000, v, 2.5)
        w["move"] = tek(0.16)
        w["rot"] = mix(tek(0.18), (clay(900, 0.08, 0.16), 0.01))
        w["hold"] = mix(clay(523, 0.16, 0.22), (clay(698, 0.16, 0.2), 0.07))
        w["lock"] = mix(dum(0.6), sand(0.08, 0.2))
        w["hard"] = clip(mix(tek(0.6), (dum(1.2), 0.028), (boom(0.36, 110, 36, 0.9, 5), 0.028), (sand(0.3, 0.35), 0.04), (clay(260, 0.2, 0.25), 0.03)), 1.6)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(dum(0.9), boom(0.5, 92, 34, 0.8, 4), sand(0.4 + 0.1 * k, 0.4), *[(clay(440 * [1, 1.06, 1.26, 1.335, 1.5][i], 0.35, 0.24), 0.07 * i) for i in range(k + 1)], *[(tek(0.3), 0.09 * i) for i in range(k + 1)]), 1.5)
        w["kaboom"] = clip(mix(boom(1.9, 74, 20, 1.2, 2.0), noise(1.2, 50, 1400, 0.9, 3.4), sand(1.8, 0.6), *[(dum(0.6), 0.12 * i) for i in range(5)], *[(clay(150 + 500 * rng.random(), 0.3, 0.35), 0.7 * rng.random()) for _ in range(12)]), 2.1)
    return w


def shared():
    global rng
    rng = np.random.default_rng(77)
    o = {}
    o["spin"] = clip(mix(tone(0.16, 200, 900, "sq", 0.14, 1), (boom(0.3, 95, 35, 0.9, 5), 0.12)), 1.4)
    o["pc"] = clip(mix(seq(*[tone(0.05, f, f, "tri", 0.4, 1.5) for f in UP], mix(tone(0.5, 1047, 1047, "sin", 0.3, 3), tone(0.5, 1568, 1568, "sin", 0.22, 3))), boom(1.0, 60, 25, 0.9, 2.5)), 1.4)
    o["over"] = clip(mix(tone(0.8, 440, 90, "tri", 0.4, 2.5), boom(1.1, 70, 22, 1.0, 2.2)), 1.4)
    o["win"] = clip(mix(seq(*[tone(0.09, f / 2, f / 2, "tri", 0.4, 1.5) for f in UP[:4]], mix(tone(0.6, 523, 523, "sin", 0.3, 2.5), tone(0.6, 784, 784, "sin", 0.24, 2.5), tone(0.6, 1047, 1047, "tri", 0.15, 2.5))), boom(0.9, 65, 30, 0.7, 2.5)), 1.2)
    o["tick"] = tone(0.08, 660, 660, "sin", 0.4, 5)
    o["go"] = mix(tone(0.2, 990, 990, "sin", 0.4, 3), boom(0.3, 90, 40, 0.7))
    o["level"] = seq(tone(0.06, 784, 784, "sq", 0.16, 2), tone(0.12, 1175, 1175, "sq", 0.16, 2))
    rise = T(0.5)
    o["armed"] = clip(mix(tone(0.5, 70, 420, "saw", 0.4, 0.2) * np.linspace(0.2, 1, int(SR * 0.5)), noise(0.5, 400, 5000, 0.35, -2.0) * 0.14, (boom(0.5, 130, 40, 1.0, 4), 0.46), (tone(0.35, 880, 860, "saw", 0.22, 4), 0.46), (tone(0.35, 1318, 1310, "saw", 0.16, 4), 0.46)), 1.5)
    dive = noise(0.13, 300, 7000, 0.8, 0.5) * np.linspace(0.3, 1, int(SR * 0.13))
    crack = [(noise(0.03, 800, 8000, 0.5, 6), 0.012 * i) for i in range(9)]
    o["smash"] = clip(mix(dive, *crack, (noise(0.03, 500, 12000, 1.0, 4), 0.12), (boom(1.9, 105, 17, 1.3, 2.6), 0.12), (noise(1.3, 50, 1800, 1.0, 3.8), 0.12), (tone(0.5, 64, 26, "saw", 0.5, 4), 0.12), (crackle(1.2, 120, 0.8), 0.16)), 2.3)
    o["blast"] = clip(mix(noise(0.05, 400, 9000, 0.6, 4), boom(0.8, 120, 26, 1.1, 4), noise(0.7, 80, 2000, 0.8, 4), (noise(0.5, 500, 3000, 0.3, 2), 0.06)), 1.9)
    o["land"] = clip(mix(*[(mix(boom(0.14, 140 + 50 * rng.random(), 50, 0.5, 6), noise(0.04, 200, 2500, 0.35, 7)), 0.010 * i + 0.01 * rng.random()) for i in range(8)]), 1.5)
    q = tone(2.0, 62, 24, "sin", 1.2, 2.2) + tone(2.0, 124, 48, "sin", 0.5, 3.0)          # the weight under a blast: its harmonics for small speakers
    o["quake"] = clip(mix(np.tanh(q * 2.2), noise(1.8, 35, 320, 0.9, 2.6), (tone(0.5, 180, 70, "saw", 0.35, 4), 0.0), (noise(0.06, 400, 6000, 0.6, 4), 0.0)), 2.0)
    o["thud"] = clip(mix(tone(0.22, 190, 70, "sin", 1.1, 5), noise(0.05, 300, 3000, 0.8, 6), (bell(0.5, 2100, 0.22, ((1, 1), (1.7, .6), (2.9, .5), (4.3, .3))), 0.004), *[(noise(0.02, 3500, 12000, 0.45, 5), 0.02 + 0.03 * i + 0.02 * rng.random()) for i in range(6)]), 1.7)
    o["zen"] = mix(*[(bell(1.6, f, 0.16, ((1, 1), (2.0, 0.35), (3.01, 0.12))), 0.07 * i) for i, f in enumerate((392, 494, 587, 784, 988))], boom(1.2, 80, 40, 0.5, 3))
    return o


def save(name, x):
    pk = np.max(np.abs(x))
    if pk > 0.95:
        x = x * 0.95 / pk
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    return len(x) / SR, pk, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    import sys
    sys.modules["make_sfx"] = sys.modules["__main__"]
    import sfx_more
    only = [int(a) for a in sys.argv[1:]]                  # some of the later themes alone
    for t in only or list(range(20)) + sorted(sfx_more.SETS):
        for k, v in (theme(t) if t < 20 else sfx_more.theme(t)).items():
            r = save(f"t{t}_{k}", v)
            if k in ("move", "hard", "kaboom"):
                print(t, k, "%.2f s peak %.2f rms %.1f" % r)
    for k, v in shared().items() if not only else ():
        print(k, "%.2f s peak %.2f rms %.1f" % save(k, v))
