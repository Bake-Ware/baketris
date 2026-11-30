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
    else:                                                  # TOYBOX: wood and pops
        knock = lambda f, d, v: mix(tone(d, f * 1.15, f, "sin", v, 9), tone(d * 0.6, f * 2.7, f * 2.6, "sin", v * 0.4, 12), noise(0.008, 800, 6000, v * 0.5, 6))
        w["move"] = knock(900, 0.04, 0.22)
        w["rot"] = mix(tone(0.09, 300, 740, "sin", 0.28, 3), knock(1200, 0.03, 0.1))
        w["hold"] = tone(0.14, 500, 1500, "sin", 0.26, 1.5)
        w["lock"] = knock(330, 0.09, 0.6)
        w["hard"] = clip(mix(knock(1500, 0.02, 0.4), (knock(180, 0.25, 1.0), 0.028), (boom(0.24, 130, 45, 0.9, 6), 0.028), (tone(0.06, 500, 1400, "sin", 0.18, 3), 0.08)), 1.5)
        for k in range(1, 5):
            w[f"c{k}"] = clip(mix(boom(0.4, 100, 40, 0.8, 5), *[(tone(0.06, 400 + 150 * i, 1200 + 300 * i, "sin", 0.3, 3), 0.045 * i) for i in range(k + 3)], *[(knock(520 * 1.19 ** i, 0.09, 0.25), 0.05 * i) for i in range(k + 2)]), 1.4)
        w["kaboom"] = clip(mix(tone(0.7, 90, 300, "sin", 0.4, 2), boom(1.5, 74, 20, 1.1, 2.2), noise(0.9, 80, 1500, 0.7, 4), *[(knock(250 + rng.random() * 900, 0.1, 0.4), rng.random() * 0.8) for _ in range(22)]), 2.0)
    return w


def shared():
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
    for t in range(6):
        for k, v in theme(t).items():
            r = save(f"t{t}_{k}", v)
            if k in ("move", "hard", "kaboom"):
                print(t, k, "%.2f s peak %.2f rms %.1f" % r)
    for k, v in shared().items():
        print(k, "%.2f s peak %.2f rms %.1f" % save(k, v))
