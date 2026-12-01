"""The sounds of the themes from 20 on: each has a voice (its notes), a noise (its air) and a hit
(its weight), and the ten sounds are made of those three, every theme in its own way of playing."""

import numpy as np

import make_sfx as X
from make_sfx import SR, T, arp, bell, boom, clip, crackle, crush, echo, fade, mix, noise, seq, tone

PENT = [523, 587, 698, 784, 880, 1047, 1175, 1397]
MIN = [440, 523, 587, 659, 784, 880, 1047, 1175]
MAJ = [523, 659, 784, 1047, 1319, 1568, 2093, 2637]
LYD = [523, 587, 740, 784, 988, 1175, 1480, 1568]
PHR = [440, 466, 554, 587, 659, 740, 880, 932]
WHO = [523, 587, 659, 740, 831, 932, 1047, 1175]


def lpf(x, hz, o=4):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (f / hz) ** o), len(x))


def hpf(x, hz, o=4):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) / np.sqrt(1 + (hz / np.maximum(f, 1)) ** o), len(x))


def am(x, hz, d=1.0):
    return x * (1 - d * (0.5 + 0.5 * np.sin(2 * np.pi * hz * np.arange(len(x)) / SR)))


def wob(d, f, dep, hz, v, dec=3.0, shape="sin"):
    t = T(d)
    ph = np.cumsum(f * (1 + dep * np.sin(2 * np.pi * hz * t))) / SR
    y = np.sin(2 * np.pi * ph) if shape == "sin" else np.tanh(3 * np.sin(2 * np.pi * ph))
    return fade(y * np.exp(-dec * t / d) * v)


def fm(d, f, ratio, idx, v, dec=5.0):
    t = T(d)
    u = t / d
    return fade(np.sin(2 * np.pi * f * t + idx * np.exp(-4 * u) * np.sin(2 * np.pi * f * ratio * t)) * np.exp(-dec * u) * v)


def kit(v, z, hit, notes=MAJ, mv=3, rot=(2, 4), hold=(1, 3, 5), step=0.05, low=(110, 32), run=1, tail=None, big=None, g=1.6, gap=0.028, post=None, n=12):
    """v(f, d, vol), z(d, vol), hit(vol); notes a scale; tail(k) goes on the clears, big() on the kaboom."""
    rng = X.rng
    w = {}
    w["move"] = v(notes[mv] * 2, 0.03, 0.14)
    w["rot"] = mix(*[(v(notes[k] * 1.0, 0.07, 0.2), 0.025 * i) for i, k in enumerate(rot)])
    w["hold"] = mix(*[(v(notes[k], 0.12, 0.2), 0.045 * i) for i, k in enumerate(hold)])
    w["lock"] = mix(hit(0.5), z(0.05, 0.25), boom(0.1, 130, 55, 0.4, 6))
    w["hard"] = clip(mix(z(0.016, 0.55), (boom(0.38, low[0], low[1], 1.1, 5.5), gap), (hit(1.0), gap), (z(0.12, 0.4), gap)), g)
    for k in range(1, 5):
        ns = [notes[min(i, 7)] for i in range(k + 2)]
        if run < 0:
            ns = ns[::-1]
        parts = [(v(f, 0.22 + 0.03 * k, 0.24), step * i) for i, f in enumerate(ns)]
        if abs(run) == 2:                                  # and an echo of it an octave up
            parts += [(v(f * 2, 0.12, 0.10), step * (i + 0.5)) for i, f in enumerate(ns)]
        if k == 4:
            parts += [(v(notes[i] * 1.0, 0.5, 0.14), step * 6) for i in (0, 2, 4)]
        w[f"c{k}"] = clip(mix(boom(0.4 + 0.08 * k, 92, 29, 0.9, 4.4), z(0.2 + 0.08 * k, 0.45), hit(0.4 + 0.1 * k), *parts, *([tail(k)] if tail else [])), g - 0.15)
    w["kaboom"] = clip(mix(boom(1.8, 76, 17, 1.15, 2.1), z(1.4, 0.8), hit(1.0), *[(v(notes[0] * 0.25 + rng.random() * notes[5], 0.4, 0.2), 0.05 + 0.9 * rng.random()) for _ in range(n)], *([big()] if big else [])), g + 0.5)
    if post:
        w = {k: post(x) for k, x in w.items()}
    return w


SETS = {}


def theme(t):
    X.rng = np.random.default_rng(1000 + t)
    return SETS[t]()


def sset(t):
    def d(f):
        SETS[t] = f
        return f
    return d


@sset(20)
def bit8():
    sq = lambda f, d, a: crush(tone(d, f, f, "sq", a, 1.2), 4, 2)
    z = lambda d, a: crush(noise(d, 400, 9000, a, 5), 2, 7)
    return kit(sq, z, lambda a: crush(seq(tone(0.05, 220, 110, "sq", a, 1), tone(0.07, 98, 49, "sq", a, 3)), 4, 4), MAJ, rot=(2, 4, 6), hold=(0, 2, 4, 5), step=0.04, run=2,
               tail=lambda k: (arp([523 * 2 ** (i % 3) for i in range(3 * k)], 0.02, "sq", 0.10), 0.2), big=lambda: crush(tone(1.1, 400, 30, "sq", 0.4, 2), 3, 6), g=1.5)


@sset(21)
def bit16():
    f_ = lambda f, d, a: fm(d, f, 2.0, 2.5, a, 4) + fm(d, f * 1.003, 1.0, 1.0, a * 0.5, 4)
    z = lambda d, a: crush(noise(d, 600, 9000, a, 6), 8, 3)
    return kit(f_, z, lambda a: mix(fm(0.16, 98, 1.41, 5, a, 6), tone(0.1, 160, 60, "tri", a * 0.6, 5)), LYD, rot=(1, 4), hold=(0, 4, 7), step=0.055, run=1,
               tail=lambda k: (echo(f_(1568, 0.2, 0.12), 0.11, 0.5, 3), 0.1 + 0.05 * k), big=lambda: echo(fm(0.9, 73, 0.5, 7, 0.5, 2), 0.16, 0.4, 3))


@sset(22)
def bit32():
    v = lambda f, d, a: crush(lpf(mix(bell(d * 2, f * 0.5, a, ((1, 1), (2.01, .5), (3.9, .3))), tone(d, f, f, "saw", a * 0.25, 4)), 5000), 7, 2)
    z = lambda d, a: crush(noise(d, 200, 5000, a, 5), 6, 4)
    rv = lambda x: echo(x, 0.083, 0.42, 4)
    return kit(v, z, lambda a: mix(tone(0.2, 150, 48, "sin", a, 5), noise(0.06, 300, 3000, a * 0.8, 7), bell(0.15, 210, a * 0.3, ((1, 1), (1.6, .6), (2.4, .4)))), MIN, rot=(3, 1), hold=(0, 3, 4), step=0.07, low=(96, 26), run=-1,
               post=lambda x: rv(x) if len(x) > SR * 0.2 else x, big=lambda: crush(tone(1.2, 900, 40, "saw", 0.18, 3), 6, 3))


@sset(23)
def bit64():
    v = lambda f, d, a: lpf(bell(d * 1.6, f, a, ((1, 1), (3.0, .35), (4.2, .15), (6.1, .08))), 7000)
    z = lambda d, a: noise(d, 900, 6500, a, 5)
    bo = lambda a: mix(tone(0.16, 110, 260, "sin", a * 0.9, 4), noise(0.03, 200, 2500, a * 0.6, 6))     # a springy thump
    return kit(v, z, bo, MAJ, mv=2, rot=(0, 2, 4), hold=(4, 2, 5), step=0.06, run=2, tail=lambda k: (mix(*[(tone(0.16, 700 + 180 * i, 1500 + 200 * i, "sin", 0.14, 2), 0.06 * i) for i in range(k)]), 0.12), big=lambda: tone(0.9, 80, 420, "sin", 0.4, 2))


@sset(24)
def dotlcd():
    hp_ = lambda x: hpf(x, 260)
    v = lambda f, d, a: crush(tone(d, f, f * 1.0, "sq", a, 2.0), 4, 1) * np.repeat((np.arange(int(SR * d) // 800 + 1) % 2) * 0.35 + 0.65, 800)[:int(SR * d)]
    z = lambda d, a: crush(noise(d, 800, 12000, a, 7), 1 + 2, 5)
    w = kit(v, z, lambda a: mix(crush(tone(0.06, 330, 80, "sq", a * 0.7, 2), 3, 3), z(0.05, a * 0.5)), PENT, rot=(4, 6), hold=(2, 6), step=0.035, run=1, low=(150, 60), g=1.4,
            tail=lambda k: (seq(*[v(PENT[(i * 3) % 8] * 2, 0.03, 0.12) for i in range(4 * k)]), 0.15), big=lambda: crush(noise(1.2, 200, 4000, 0.5, 3), 2, 14))
    return {k: hp_(x) if k != "kaboom" and k != "hard" else x for k, x in w.items()}


@sset(25)
def tui():
    v = lambda f, d, a: fade(np.sign(np.sin(2 * np.pi * f * T(d))) * a * 0.45 + np.sin(2 * np.pi * f * T(d)) * a * 0.4)
    z = lambda d, a: am(noise(d, 1200, 7000, a, 4), 110, 0.8)
    key = lambda a: mix(noise(0.012, 1500, 9000, a * 0.8, 5), (tone(0.06, 260, 130, "tri", a * 0.7, 6), 0.004), (noise(0.02, 600, 4000, a * 0.4, 6), 0.03))
    w = kit(v, z, key, PENT, mv=4, rot=(5, 6), hold=(0, 4), step=0.05, run=1, low=(120, 40), tail=lambda k: (seq(*[v(1200 + 1000 * (i % 2), 0.025, 0.10) for i in range(6 * k)]), 0.1), big=lambda: am(noise(1.4, 300, 3400, 0.6, 2), 75, 1.0))
    w["move"] = key(0.22)
    return w


@sset(26)
def nixie():
    v = lambda f, d, a: mix(tone(d, f, f, "sin", a * 0.8, 3), am(tone(d, 120, 120, "saw", a * 0.2, 2), 60, 0.3), bell(d, f * 3, a * 0.15))
    z = lambda d, a: am(noise(d, 2000, 9000, a * 0.7, 5), 120, 0.9)
    relay = lambda a: mix(noise(0.008, 900, 7000, a, 4), (noise(0.010, 700, 5000, a * 0.7, 4), 0.022), tone(0.1, 170, 80, "tri", a * 0.5, 6))
    return kit(v, z, relay, MIN, rot=(2, 5), hold=(0, 3, 5), step=0.08, run=1, low=(105, 40), tail=lambda k: (am(tone(0.5, 120, 120, "saw", 0.12, 2), 100, 0.5), 0.0),
               big=lambda: mix(*[(bell(0.5, 2400 + 2000 * X.rng.random(), 0.16), 0.05 + 0.7 * X.rng.random()) for _ in range(14)], crackle(1.0, 60, 0.7)))


@sset(27)
def comic():
    v = lambda f, d, a: clip(mix(tone(d, f, f * 1.02, "saw", a * 0.5, 2), tone(d, f * 1.26, f * 1.28, "saw", a * 0.3, 2), tone(d, f * 1.5, f * 1.5, "tri", a * 0.4, 2)), 1.2)
    z = lambda d, a: noise(d, 700, 8000, a, 4)
    punch = lambda a: mix(noise(0.03, 300, 5000, a * 1.1, 4), tone(0.14, 240, 60, "sin", a, 5), (noise(0.05, 1500, 9000, a * 0.4, 5), 0.012))
    return kit(v, z, punch, MAJ, rot=(0, 1), hold=(0, 2, 4), step=0.09, run=1, low=(130, 34), tail=lambda k: (tone(0.4, 300, 900 + 200 * k, "saw", 0.10, 0.6), 0.1), big=lambda: mix(*[(punch(0.9), 0.11 * i) for i in range(5)]), g=1.8)


@sset(28)
def clay():
    v = lambda f, d, a: lpf(mix(wob(d, f * 0.5, 0.06, 11, a * 1.2, 3), tone(d, f * 0.52, f * 0.4, "sin", a * 0.5, 4)), 2600)
    z = lambda d, a: lpf(am(noise(d, 250, 3000, a, 3), 26, 0.8), 2400)                    # something soft being pulled about
    blop = lambda a: mix(tone(0.12, 130, 260, "sin", a * 0.8, 5), lpf(noise(0.10, 120, 1600, a * 0.9, 5), 1500), (tone(0.05, 420, 180, "sin", a * 0.3, 5), 0.05))
    return kit(v, z, blop, PENT, rot=(1, 3), hold=(0, 2), step=0.085, run=2, low=(120, 46), g=1.4, big=lambda: mix(*[(blop(0.8), 0.09 * i + 0.05 * X.rng.random()) for i in range(9)]))


@sset(29)
def studs():
    snap = lambda a: mix(noise(0.006, 1800, 12000, a, 3), tone(0.03, 1900, 1500, "tri", a * 0.4, 6), (noise(0.005, 2500, 12000, a * 0.6, 3), 0.011))
    v = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (2.6, .3), (4.1, .12))), tone(0.012, 2600, 2200, "tri", a * 0.5, 4))
    z = lambda d, a: mix(*[(snap(a * 0.8 * (0.4 + 0.6 * X.rng.random())), d * X.rng.random()) for _ in range(int(6 + d * 40))])        # a heap of them, poured
    w = kit(v, z, lambda a: mix(snap(a), tone(0.1, 190, 95, "tri", a * 0.8, 6)), MAJ, rot=(2, 4), hold=(1, 4), step=0.05, run=1, low=(125, 42), g=1.5, big=lambda: mix(*[(snap(0.5), 1.4 * X.rng.random() ** 1.5) for _ in range(120)]))
    w["move"] = snap(0.2)
    return w


@sset(30)
def kaiju():
    def roar(d, f, a):
        t = T(d)
        ph = np.cumsum(f * (1 + 0.25 * np.sin(2 * np.pi * 3.1 * t)) * np.exp(-0.5 * t / d)) / SR
        return lpf(fade(np.tanh(4 * (np.sin(2 * np.pi * ph) + 0.7 * np.sin(2 * np.pi * ph * 1.51) * np.sin(2 * np.pi * 33 * t))) * np.sin(np.pi * np.minimum(t / d, 1)) ** 0.6 * a, 0.02, 0.1), 1800)
    v = lambda f, d, a: mix(bell(d * 1.5, f * 0.5, a * 0.8, ((1, 1), (1.41, .7), (2.2, .5), (3.3, .3))), tone(d, f * 0.25, f * 0.24, "saw", a * 0.5, 4))
    z = lambda d, a: mix(noise(d, 60, 1800, a, 3), crackle(d, int(8 + d * 30), a * 0.6))
    return kit(v, z, lambda a: mix(tone(0.3, 70, 36, "sin", a, 5), noise(0.14, 60, 900, a, 5)), PHR, rot=(0, 1), hold=(0, 5), step=0.1, run=-1, low=(80, 22), g=1.8,
               tail=lambda k: (roar(0.5 + 0.15 * k, 70 + 8 * k, 0.4), 0.05), big=lambda: mix((roar(1.7, 62, 0.9), 0.1), (roar(1.1, 110, 0.4), 0.5)))


@sset(31)
def retro():
    v = lambda f, d, a: mix(fade(sum(np.sin(2 * np.pi * f * x * T(d) + i) for i, x in enumerate((0.994, 1, 1.006, 2.0))) * a * 0.4 * np.exp(-2.5 * T(d) / d)), tone(d, f, f, "saw", a * 0.3, 3))
    z = lambda d, a: noise(d, 1500, 6000, a, 3)
    gate = lambda a: mix(tone(0.13, 170, 62, "sin", a, 4), noise(0.14, 250, 6500, a * 0.7, 1.2))
    return kit(v, z, gate, MIN, rot=(2, 4), hold=(0, 2, 4), step=0.07, run=2, low=(120, 40), post=lambda x: echo(x, 0.14, 0.32, 3) if len(x) > SR * 0.25 else x, big=lambda: tone(1.3, 1600, 60, "saw", 0.22, 2))


@sset(32)
def desk():
    v = lambda f, d, a: crush(mix(bell(d * 1.8, f, a * 0.7, ((1, 1), (2, .5), (3, .25))), bell(d * 1.8, f * 1.26, a * 0.4, ((1, 1), (2, .4)))), 8, 4)
    z = lambda d, a: crush(noise(d, 500, 5000, a, 4), 5, 5)
    ck = lambda a: crush(mix(noise(0.008, 1200, 8000, a, 3), (noise(0.008, 900, 6000, a * 0.6, 3), 0.018), tone(0.08, 240, 120, "tri", a * 0.6, 6)), 8, 4)
    w = kit(v, z, ck, MAJ, rot=(0, 2), hold=(4, 2), step=0.11, run=1, low=(115, 45), g=1.3, tail=lambda k: (mix(*[(noise(0.01, 300, 2500, 0.2, 2), 0.028 * i) for i in range(4 * k)]), 0.15), big=lambda: crush(mix(tone(0.5, 440, 440, "sq", 0.3, 0.5), (tone(0.6, 311, 311, "sq", 0.3, 1), 0.35)), 4, 6))
    w["move"] = ck(0.2)
    return w


@sset(33)
def toon():
    v = lambda f, d, a: mix(bell(d * 2, f, a * 0.8, ((1, 1), (3, .4), (5, .15))), tone(d, f, f * 1.01, "tri", a * 0.5, 3))
    sw = lambda d, a: noise(d, 900, 7000, a, 0.5) * np.sin(np.pi * np.arange(int(SR * d)) / (SR * d)) ** 1.5         # something swung
    return kit(v, lambda d, a: sw(max(d, 0.03), a * 1.2), lambda a: mix(tone(0.14, 200, 58, "sin", a, 5), noise(0.03, 800, 7000, a * 0.7, 5), (bell(0.3, 1760, a * 0.15), 0.01)), LYD, rot=(3, 5), hold=(0, 4, 6), step=0.05, run=2, low=(120, 36), g=1.6,
               tail=lambda k: (mix(*[(bell(0.5, 2093 * 1.122 ** i, 0.07), 0.04 * i) for i in range(3 * k)]), 0.2), big=lambda: sw(0.5, 1.0))


@sset(34)
def squig():
    v = lambda f, d, a: mix(wob(d, f, 0.10, 14, a * 0.8, 3, "sq") * 0.6, tone(d, f * 0.5, f * 0.8, "tri", a * 0.6, 3))
    z = lambda d, a: np.sign(np.sin(np.arange(int(SR * d)) * 0.02)) * 0.3 * noise(d, 800, 6000, a, 4) + noise(d, 800, 6000, a * 0.7, 4)
    return kit(v, z, lambda a: mix(tone(0.1, 420, 90, "tri", a, 4), tone(0.16, 90, 210, "sin", a * 0.7, 4), noise(0.02, 1200, 8000, a * 0.5, 5)), PENT, rot=(0, 5), hold=(0, 7), step=0.055, run=1, low=(130, 48), g=1.5,
               tail=lambda k: (tone(0.25, 300, 1400 + 200 * k, "tri", 0.16, 1), 0.12), big=lambda: mix(*[(wob(0.4, 200 + 900 * X.rng.random(), 0.3, 9, 0.25), 0.09 * i) for i in range(10)]))


@sset(35)
def invent():
    qu = lambda d, a: am(noise(d, 2500, 9000, a, 2), 38, 0.9)                              # a quill
    v = lambda f, d, a: mix(bell(d * 1.8, f, a * 0.5, ((1, 1), (2.0, .5), (3.0, .3), (4.2, .15))), tone(d, f, f, "tri", a * 0.5, 5))
    wd = lambda a: mix(tone(0.12, 190, 150, "tri", a, 7), noise(0.03, 300, 3000, a * 0.6, 6), (tone(0.05, 420, 380, "tri", a * 0.3, 7), 0.02))
    w = kit(v, lambda d, a: qu(max(d, 0.02), a), wd, [392, 440, 494, 523, 587, 659, 740, 784], rot=(1, 2), hold=(0, 2, 4), step=0.07, run=1, low=(110, 45), g=1.4, tail=lambda k: (qu(0.3 + 0.1 * k, 0.18), 0.1), big=lambda: mix(*[(wd(0.7), 0.08 * i + 0.04 * X.rng.random()) for i in range(12)]))
    w["move"] = qu(0.04, 0.25)
    return w


@sset(36)
def video():
    v = lambda f, d, a: clip(fm(d, f, 3.0, 3.0, a, 4) + 0.5 * tone(d, f * 0.5, f * 0.5, "saw", a, 4), 1.3)
    z = lambda d, a: noise(d, 1200, 9000, a, 2) * (0.4 + 0.6 * (np.arange(int(SR * d)) // 1400 % 2))
    g = lambda a: mix(tone(0.16, 190, 52, "sin", a, 4), noise(0.16, 250, 8000, a * 0.8, 1.0))
    return kit(v, z, g, MIN, rot=(0, 4), hold=(0, 3), step=0.06, run=1, low=(125, 38), tail=lambda k: (mix(*[(v(MIN[2] * 1.5, 0.06, 0.16), 0.07 * i) for i in range(2 + k)]), 0.2), big=lambda: mix(*[(noise(0.06, 800, 9000, 0.7, 1), 0.11 * i) for i in range(8)]))


@sset(37)
def fuzzy():
    v = lambda f, d, a: lpf(mix(wob(d, f * 0.5, 0.05, 8, a, 3), tone(d, f * 0.5, f * 0.75, "sin", a * 0.6, 3)), 2200)
    z = lambda d, a: lpf(noise(d, 150, 1500, a, 3), 1400)
    def pip(f, d, a):                                       # somebody small says something
        t = T(d)
        return fade(np.tanh(2 * np.sin(2 * np.pi * np.cumsum(f * (1 + 0.35 * np.sin(np.pi * t / d * 2))) / SR)) * np.sin(np.pi * t / d) * a, 0.01, 0.02)
    return kit(v, z, lambda a: lpf(mix(tone(0.16, 110, 60, "sin", a, 5), noise(0.1, 100, 1200, a * 0.7, 5)), 1600), PENT, rot=(0, 3), hold=(2, 4), step=0.09, run=2, low=(105, 48), g=1.3,
               tail=lambda k: (mix(*[(pip(500 + 160 * i, 0.13, 0.16), 0.13 * i) for i in range(k)]), 0.15), big=lambda: mix(*[(pip(260 + 500 * X.rng.random(), 0.2, 0.2), 0.1 + 0.1 * i) for i in range(8)]))


@sset(38)
def marbles():
    cl = lambda f, a: mix(bell(0.12, f, a, ((1, 1), (2.32, .5), (4.2, .25))), noise(0.004, 3000, 14000, a, 2))
    v = lambda f, d, a: mix(bell(d * 2, f * 2, a * 0.8, ((1, 1), (2.32, .35), (4.25, .15))), cl(f * 4, a * 0.25))
    roll = lambda d, a: am(noise(d, 300, 2400, a, 1.5), 34, 0.6)
    w = kit(v, lambda d, a: roll(max(d, 0.03), a), lambda a: mix(cl(2400, a * 0.5), (cl(3100, a * 0.3), 0.03), tone(0.1, 240, 120, "tri", a * 0.6, 6)), MAJ, rot=(2, 4), hold=(1, 3), step=0.055, run=-1, low=(115, 48), g=1.4,
            tail=lambda k: (mix(*[(cl(2000 + 1400 * X.rng.random(), 0.14), 0.4 * X.rng.random()) for _ in range(5 * k)]), 0.1), big=lambda: mix(roll(1.5, 0.5), *[(cl(1500 + 2500 * X.rng.random(), 0.3), 1.3 * X.rng.random() ** 1.4) for _ in range(60)]))
    w["move"] = cl(3000, 0.10)
    return w


@sset(39)
def blacksun():
    rv = lambda x: x[::-1] * np.linspace(0.2, 1, len(x))
    v = lambda f, d, a: mix(wob(d * 1.6, f * 0.5, 0.012, 4.2, a, 2.5), wob(d * 1.6, f * 0.503, 0.02, 3.1, a * 0.7, 2.5), wob(d, f * 0.252, 0.01, 5, a * 0.5, 2))
    z = lambda d, a: rv(noise(d, 300, 4000, a, 4))
    return kit(v, z, lambda a: mix(tone(0.3, 95, 40, "sin", a, 4), rv(tone(0.12, 300, 80, "tri", a * 0.4, 4)), noise(0.08, 100, 1500, a * 0.6, 5)), WHO, rot=(0, 1), hold=(5, 3), step=0.11, run=-1, low=(90, 24), g=1.7,
               tail=lambda k: (rv(echo(v(WHO[k], 0.4, 0.14), 0.12, 0.5, 3)), 0.0), big=lambda: rv(mix(tone(1.6, 60, 400, "saw", 0.25, 1), noise(1.6, 100, 3000, 0.6, 2))))


@sset(40)
def oils():
    br = lambda d, a: lpf(am(noise(d, 300, 3500, a, 1.5), 22, 0.5), 3000)
    v = lambda f, d, a: mix(lpf(tone(d * 1.4, f * 0.5, f * 0.5, "saw", a * 0.8, 2), 2400), tone(d, f, f, "sin", a * 0.4, 3))
    return kit(v, lambda d, a: br(max(d, 0.04), a * 1.2), lambda a: mix(tone(0.18, 120, 66, "sin", a, 5), br(0.1, a)), LYD, rot=(0, 2), hold=(0, 4), step=0.1, run=1, low=(100, 40), g=1.4, tail=lambda k: (mix(*[(v(f * 1.0, 0.8, 0.09), 0.0) for f in (262, 330, 392)]), 0.1), big=lambda: br(1.6, 0.9))


@sset(41)
def fractal():
    def v(f, d, a):
        out = fm(d, f, 1.5, 2.0, a, 4)
        return mix(out, *[(fm(d * 0.6 ** i, f * 1.5 ** i, 1.5, 1.5, a * 0.5 ** i, 4), d * 0.3 * i) for i in (1, 2)])      # itself, smaller, in itself
    z = lambda d, a: mix(noise(d, 800, 8000, a, 5), (noise(d / 3, 2500, 12000, a * 0.6, 5), d * 0.35))
    return kit(v, z, lambda a: mix(tone(0.16, 130, 44, "sin", a, 5), (tone(0.06, 390, 130, "sin", a * 0.5, 5), 0.04), (tone(0.03, 1170, 390, "sin", a * 0.3, 5), 0.07)), WHO, rot=(2, 4), hold=(0, 4, 6), step=0.06, run=2, low=(110, 30), g=1.5, big=lambda: mix(*[(v(120 * 1.5 ** i, 0.5, 0.2), 0.12 * i) for i in range(7)]))


@sset(42)
def planck():
    v = lambda f, d, a: fade(sum(np.sin(2 * np.pi * f * k * (1 + 0.004 * np.sin(2 * np.pi * (3 + k) * T(d * 2)) ) * T(d * 2)) / k * np.exp(-k * 1.4 * T(d * 2) / d) for k in range(1, 9)) * a * 0.8)
    z = lambda d, a: lpf(noise(d, 60, 900, a, 3), 800)
    return kit(v, z, lambda a: mix(v(98, 0.25, a * 0.8), tone(0.2, 80, 40, "sin", a, 5)), [392, 440, 523, 587, 659, 784, 880, 1047], rot=(3, 5), hold=(0, 2, 4), step=0.06, run=1, low=(85, 24), g=1.5, post=lambda x: echo(x, 0.19, 0.25, 2) if len(x) > SR * 0.3 else x,
               big=lambda: mix(*[(v(49 * 2 ** (i / 2), 1.2, 0.28), 0.06 * i) for i in range(9)]))


@sset(43)
def amoeba():
    bl = lambda f, d, a: tone(d, f, f * 1.9, "sin", a, 3)
    v = lambda f, d, a: lpf(mix(bl(f * 0.5, d, a), (bl(f * 0.75, d * 0.6, a * 0.5), d * 0.3)), 3000)
    sq = lambda d, a: lpf(am(noise(d, 200, 2600, a, 2), 47, 0.9), 2200)
    return kit(v, lambda d, a: sq(max(d, 0.03), a), lambda a: mix(tone(0.14, 180, 75, "sin", a, 5), sq(0.08, a * 0.8)), PENT, rot=(1, 4), hold=(0, 3, 5), step=0.065, run=2, low=(100, 42), g=1.35, big=lambda: mix(sq(1.2, 0.7), *[(bl(120 + 400 * X.rng.random(), 0.16, 0.25), 1.1 * X.rng.random()) for _ in range(24)]))


@sset(44)
def jewels():
    v = lambda f, d, a: bell(d * 2.6, f * 2, a * 0.8, ((1, 1), (2.0, .4), (3.01, .3), (4.2, .2), (5.8, .1)))
    z = lambda d, a: mix(noise(d, 5000, 15000, a * 0.5, 5), *[(bell(0.1, 3000 + 4000 * X.rng.random(), a * 0.12), d * X.rng.random()) for _ in range(int(2 + d * 25))])
    return kit(v, z, lambda a: mix(tone(0.1, 200, 90, "tri", a * 0.7, 6), bell(0.2, 1560, a * 0.25), noise(0.02, 2500, 12000, a * 0.4, 5)), MAJ, rot=(4, 6), hold=(2, 5, 7), step=0.045, run=1, low=(110, 40), g=1.4,
               tail=lambda k: (mix(*[(v(MAJ[7 - i % 5], 0.2, 0.06), 0.03 * i) for i in range(4 * k)]), 0.2), big=lambda: mix(*[(bell(0.5, 2000 + 5000 * X.rng.random(), 0.14), 1.2 * X.rng.random()) for _ in range(40)]))


@sset(45)
def zombies():
    def moan(d, f, a):
        t = T(d)
        ph = np.cumsum(f * (1 + 0.12 * np.sin(2 * np.pi * 1.7 * t) + 0.02 * np.sin(2 * np.pi * 23 * t))) / SR
        y = sum(np.sin(2 * np.pi * ph * k) / k ** 0.5 * np.exp(-((f * k - 520) / 260) ** 2) for k in range(1, 14))
        return fade(y * np.sin(np.pi * t / d) * a, 0.02, 0.05)
    v = lambda f, d, a: mix(bell(d, f, a * 0.7, ((1, 1), (2.9, .4), (5.1, .15))), moan(d * 2, f * 0.25, a * 0.6))
    z = lambda d, a: lpf(am(noise(d, 150, 2200, a, 3), 31, 0.8), 2000)
    sq = lambda a: mix(lpf(noise(0.12, 100, 1500, a, 5), 1400), tone(0.16, 110, 48, "sin", a, 5), (tone(0.04, 380, 150, "sin", a * 0.4, 5), 0.03))
    return kit(v, z, sq, PHR, rot=(0, 3), hold=(0, 1), step=0.1, run=-1, low=(95, 30), g=1.6, tail=lambda k: (moan(0.5 + 0.12 * k, 90 + 12 * k, 0.28), 0.1), big=lambda: mix(moan(1.6, 70, 0.7), (moan(1.2, 110, 0.4), 0.4), crackle(1.2, 60, 0.5)))


@sset(46)
def dino():
    def call(d, f, a):
        t = T(d)
        ph = np.cumsum(f * (1 + 0.5 * np.sin(np.pi * t / d) ** 2 + 0.03 * np.sin(2 * np.pi * 27 * t))) / SR
        return lpf(fade(np.tanh(3 * np.sin(2 * np.pi * ph) + np.sin(2 * np.pi * ph * 0.5)) * np.sin(np.pi * t / d) ** 0.7 * a, 0.02, 0.06), 2400)
    dr = lambda f, d, a: mix(tone(d, f * 1.6, f, "sin", a, 6), noise(0.025, 200, 2500, a * 0.5, 6))
    v = lambda f, d, a: mix(dr(f * 0.5, d, a * 0.8), bell(d, f, a * 0.4, ((1, 1), (2.7, .3))))
    z = lambda d, a: mix(noise(d, 120, 2200, a, 4), crackle(d, int(4 + d * 24), a * 0.6))
    return kit(v, z, lambda a: mix(dr(66, 0.3, a * 1.1), noise(0.1, 100, 1500, a * 0.6, 5)), [392, 440, 523, 587, 659, 784, 880, 1047], rot=(0, 2), hold=(0, 1, 3), step=0.085, run=1, low=(90, 26), g=1.7,
               tail=lambda k: (call(0.35 + 0.1 * k, 260 - 25 * k, 0.22), 0.08), big=lambda: mix((call(1.6, 85, 0.9), 0.05), (call(0.9, 210, 0.3), 0.5)))


@sset(47)
def alien():
    v = lambda f, d, a: mix(wob(d * 1.4, f, 0.25 * np.exp(-1), 17, a * 0.6, 4), fm(d, f * 1.06, 1.414, 2.0, a * 0.6, 4))
    z = lambda d, a: am(noise(d, 1200, 7000, a, 3), 61, 0.9)
    return kit(v, z, lambda a: mix(tone(0.16, 80, 240, "sin", a, 5), fm(0.1, 140, 1.6, 4, a * 0.6, 5)), [523, 555, 660, 698, 785, 932, 1047, 1110], rot=(1, 4), hold=(6, 2), step=0.075, run=2, low=(100, 30), g=1.5, post=lambda x: echo(x, 0.11, 0.33, 4) if len(x) > SR * 0.25 else x, big=lambda: mix(*[(wob(0.7, 90 + 500 * X.rng.random(), 0.4, 7 + 9 * X.rng.random(), 0.22), 0.08 * i) for i in range(10)]))


@sset(48)
def deco():
    v = lambda f, d, a: mix(bell(d * 2.2, f, a * 0.8, ((1, 1), (2.0, .6), (3.0, .35), (4.2, .25), (5.4, .1))), tone(d * 0.6, f * 2, f * 2, "tri", a * 0.2, 4))
    z = lambda d, a: noise(d, 1800, 9000, a * 0.8, 5)
    dr = lambda a: mix(bell(0.3, 220, a * 0.5, ((1, 1), (1.5, .6), (2.5, .4))), tone(0.14, 150, 60, "sin", a, 5), noise(0.02, 800, 7000, a * 0.5, 5))
    return kit(v, z, dr, MAJ, rot=(0, 2, 4), hold=(0, 4), step=0.07, run=1, low=(110, 42), g=1.5, tail=lambda k: (mix(*[(bell(0.9, f, 0.09, ((1, 1), (2.76, .5), (5.4, .25))), 0.0) for f in (523, 659, 784)]), 0.15), big=lambda: mix(*[(bell(1.3, 130 + 300 * X.rng.random(), 0.22), 0.1 * i) for i in range(8)]))


@sset(49)
def cyber():
    v = lambda f, d, a: clip(mix(tone(d, f * 0.5, f * 0.5, "saw", a * 0.7, 3), fm(d, f, 2.0, 4.0, a * 0.5, 5)), 1.6)
    z = lambda d, a: np.tanh(3 * noise(d, 900, 9000, a, 4)) * 0.5
    sv = lambda a: mix(np.tanh(3 * tone(0.16, 140, 46, "saw", a, 4)) * 0.6 * a, noise(0.04, 700, 8000, a * 0.8, 5), (tone(0.05, 1200, 200, "sq", a * 0.2, 4), 0.01))
    return kit(v, z, sv, PHR, rot=(0, 5), hold=(0, 2, 7), step=0.05, run=-2, low=(120, 30), g=1.9, tail=lambda k: (am(tone(0.4, 2000, 300, "saw", 0.12, 1), 40, 1.0), 0.1), big=lambda: np.tanh(2 * mix(tone(1.2, 900, 35, "saw", 0.4, 2), am(noise(1.2, 400, 6000, 0.5, 2), 28, 1.0))))


@sset(50)
def glitch():
    def gl(d, a):
        n = int(SR * d)
        seg = max(1, n // 14)
        y = np.concatenate([np.sign(np.sin(2 * np.pi * (200 + 4000 * X.rng.random() ** 2) * np.arange(seg) / SR)) * (X.rng.random() > 0.3) for _ in range(15)])[:n]
        return fade(np.pad(y, (0, max(0, n - len(y)))) * a * 0.6)
    v = lambda f, d, a: crush(tone(d, f, f * (1 + 0.5 * (X.rng.random() > 0.7)), "sq", a * 0.8, 1), 3, 1 + int(X.rng.random() * 6))
    return kit(v, lambda d, a: mix(gl(max(d, 0.02), a * 0.7), crush(noise(d, 500, 9000, a * 0.5, 3), 3, 6)), lambda a: crush(mix(tone(0.12, 180, 50, "sq", a, 4), gl(0.06, a * 0.5)), 3, 5), PHR, rot=(0, 7), hold=(3, 3, 6), step=0.04, run=-2, low=(120, 30), g=1.8,
               tail=lambda k: (np.tile(gl(0.04, 0.3), 2 + 2 * k), 0.12), big=lambda: mix(gl(1.5, 0.6), crush(tone(1.2, 2000, 30, "saw", 0.4, 2), 3, 9)))


@sset(51)
def eink():
    pg = lambda d, a: noise(d, 900, 6500, a, 1.2) * np.sin(np.pi * np.arange(int(SR * d)) / (SR * d)) ** 0.8
    v = lambda f, d, a: lpf(mix(bell(d, f, a * 0.7, ((1, 1), (2.0, .2))), noise(0.006, 800, 5000, a * 0.6, 4)), 4500)
    w = kit(v, lambda d, a: pg(max(d, 0.02), a * 0.8), lambda a: lpf(mix(tone(0.10, 160, 90, "sin", a * 0.8, 6), noise(0.03, 300, 3000, a * 0.6, 6)), 3500), MAJ, rot=(0, 1), hold=(0, 2), step=0.08, run=1, low=(100, 48), g=1.25, tail=lambda k: (pg(0.3 + 0.06 * k, 0.35), 0.1), big=lambda: mix(*[(pg(0.4, 0.6), 0.14 * i) for i in range(8)]))
    return {k: x * (0.85 if k != "kaboom" else 1.0) for k, x in w.items()}


@sset(52)
def cards():
    fl = lambda a: mix(noise(0.012, 1500, 9000, a, 3), (tone(0.03, 420, 260, "tri", a * 0.4, 6), 0.002))
    riff = lambda d, a: mix(*[(fl(a * (0.6 + 0.4 * X.rng.random())), d * i / 12) for i in range(12)])
    chip = lambda f, a: mix(bell(0.06, f, a, ((1, 1), (1.7, .5), (2.9, .3))), noise(0.004, 2500, 10000, a * 0.5, 3))
    v = lambda f, d, a: mix(chip(f * 2, a * 0.6), bell(d * 1.8, f, a * 0.6, ((1, 1), (2.0, .4), (3.0, .2))))
    w = kit(v, lambda d, a: riff(max(d, 0.05), a * 0.5), lambda a: mix(tone(0.12, 150, 70, "sin", a, 6), fl(a * 0.8), (chip(1900, a * 0.3), 0.02)), MAJ, rot=(1, 3), hold=(0, 2), step=0.06, run=1, low=(110, 44), g=1.4, tail=lambda k: (mix(*[(chip(1500 + 900 * X.rng.random(), 0.16), 0.5 * X.rng.random()) for _ in range(6 * k)]), 0.15), big=lambda: mix(riff(1.2, 0.6), *[(chip(1300 + 1500 * X.rng.random(), 0.28), 1.3 * X.rng.random()) for _ in range(40)]))
    w["move"] = fl(0.2)
    return w


@sset(53)
def quantum():
    v = lambda f, d, a: fade((np.sin(2 * np.pi * f * T(d * 2)) + np.sin(2 * np.pi * f * 1.011 * T(d * 2)) + 0.4 * np.sin(2 * np.pi * f * 3.02 * T(d * 2))) * np.exp(-3.0 * T(d * 2) / d) * a * 0.5)
    gei = lambda d, a: mix(*[(noise(0.004, 2000, 12000, a * (0.5 + 0.5 * X.rng.random()), 3), d * X.rng.random()) for _ in range(int(3 + 40 * d))])
    return kit(v, lambda d, a: gei(max(d, 0.02), a), lambda a: mix(tone(0.16, 120, 46, "sin", a, 5), v(220, 0.12, a * 0.6), gei(0.04, a * 0.6)), WHO, rot=(0, 5), hold=(1, 4), step=0.065, run=1, low=(95, 28), g=1.5, post=lambda x: mix(x, (x[::-1] * 0.16, 0.02)) if len(x) > SR * 0.3 else x, big=lambda: mix(gei(1.6, 0.8), *[(v(110 * 2 ** (i / 3), 0.8, 0.2), 0.05 * i) for i in range(10)]))


@sset(54)
def chat():
    pop = lambda f, a, d=0.07: tone(d, f, f * 1.7, "sin", a, 3)
    v = lambda f, d, a: mix(pop(f, a, max(0.04, d * 0.7)), bell(d * 1.4, f * 2, a * 0.25, ((1, 1), (2, .3))))
    key = lambda a: mix(tone(0.015, 1500, 1200, "sin", a, 4), noise(0.006, 1500, 7000, a * 0.6, 4))
    w = kit(v, lambda d, a: lpf(noise(d, 800, 6000, a * 0.6, 4), 5000), lambda a: mix(tone(0.12, 190, 80, "sin", a, 5), pop(420, a * 0.4), key(a * 0.5)), MAJ, rot=(3, 5), hold=(2, 4), step=0.075, run=1, low=(120, 48), g=1.35, tail=lambda k: (mix(*[(pop(700 + 120 * i, 0.16), 0.1 * i) for i in range(k + 1)]), 0.2), big=lambda: mix(*[(pop(250 + 900 * X.rng.random(), 0.3, 0.1), 1.1 * X.rng.random()) for _ in range(30)]))
    w["move"] = key(0.25)
    return w


@sset(55)
def memes():
    air = lambda f, d, a: np.tanh(4 * mix(tone(d, f, f * 0.98, "saw", a, 0.6), tone(d, f * 1.26, f * 1.25, "saw", a * 0.7, 0.6), tone(d, f * 1.5, f * 1.49, "saw", a * 0.6, 0.6))) * 0.4 * a * 2
    v = lambda f, d, a: crush(mix(tone(d, f, f * 1.3, "sq", a * 0.6, 2), tone(d, f * 0.5, f * 0.7, "tri", a * 0.5, 3)), 5, 4)
    bonk = lambda a: mix(tone(0.12, 520, 260, "sin", a, 6), tone(0.05, 1400, 900, "tri", a * 0.4, 6), noise(0.02, 500, 5000, a * 0.5, 5))
    return kit(v, lambda d, a: crush(noise(d, 500, 7000, a, 4), 4, 5), bonk, MAJ, rot=(0, 4), hold=(5, 2), step=0.055, run=1, low=(130, 42), g=2.0, tail=lambda k: (mix(*[(air(466, 0.10 if i < k else 0.35, 0.22), 0.13 * i) for i in range(k)]), 0.15), big=lambda: np.tanh(5 * mix(tone(1.1, 110, 60, "saw", 0.5, 1), noise(0.9, 100, 4000, 0.6, 2))) * 0.5)


@sset(56)
def popcorn():
    pp = lambda a: mix(tone(0.035, 380 + 500 * X.rng.random(), 900 + 600 * X.rng.random(), "sin", a, 3), noise(0.008, 900, 8000, a * 0.6, 3))
    v = lambda f, d, a: mix(tone(min(d, 0.08), f, f * 1.5, "sin", a, 3), noise(0.01, 1200, 7000, a * 0.4, 4))
    crn = lambda d, a: mix(*[(noise(0.02, 1500, 9000, a * (0.4 + 0.6 * X.rng.random()), 5), d * X.rng.random()) for _ in range(int(3 + 45 * d))])
    w = kit(v, lambda d, a: crn(max(d, 0.02), a), lambda a: mix(tone(0.12, 170, 80, "sin", a, 6), crn(0.06, a * 0.8)), MAJ, rot=(2, 5), hold=(0, 3), step=0.05, run=1, low=(115, 46), g=1.4, tail=lambda k: (mix(*[(pp(0.2), 0.6 * X.rng.random()) for _ in range(6 * k)]), 0.05), big=lambda: mix(*[(pp(0.35), 1.5 * X.rng.random() ** 1.5) for _ in range(90)]))
    w["move"] = pp(0.14)
    return w


@sset(57)
def christmas():
    jing = lambda d, a: mix(*[(bell(0.14, 4200 + 2600 * X.rng.random(), a * 0.16, ((1, 1), (1.34, .7), (1.9, .4))), d * X.rng.random()) for _ in range(int(3 + 26 * d))])
    v = lambda f, d, a: bell(d * 2.6, f * 2, a * 0.8, ((1, 1), (2.0, .5), (3.0, .25), (4.0, .2), (6.0, .08)))
    sn = lambda d, a: lpf(noise(d, 400, 3500, a, 4), 3000)
    return kit(v, lambda d, a: mix(sn(d, a * 0.7), jing(max(d, 0.04), a)), lambda a: mix(tone(0.14, 130, 62, "sin", a, 5), sn(0.08, a * 0.9)), MAJ, rot=(2, 4), hold=(0, 2, 4), step=0.07, run=1, low=(110, 46), g=1.4, tail=lambda k: (jing(0.4 + 0.1 * k, 0.9), 0.05), big=lambda: mix(jing(1.6, 1.2), *[(v(131 * (1 + i % 3 * 0.25), 1.0, 0.2), 0.22 * i) for i in range(5)]))


@sset(58)
def halloween():
    def ooh(d, f, a):
        t = T(d)
        return fade(np.sin(2 * np.pi * np.cumsum(f * (1 + 0.35 * np.sin(np.pi * t / d)) * (1 + 0.02 * np.sin(2 * np.pi * 6 * t))) / SR) * np.sin(np.pi * t / d) * a, 0.03, 0.06)
    v = lambda f, d, a: mix(bell(d * 1.6, f, a * 0.6, ((1, 1), (2.4, .5), (3.8, .3), (5.2, .2))), am(tone(d * 1.3, f * 0.5, f * 0.5, "saw", a * 0.35, 3), 8, 0.6))
    cr = lambda d, a: mix(noise(d, 200, 3000, a * 0.8, 4), crackle(d + 0.02, int(5 + d * 30), a * 0.7))
    return kit(v, cr, lambda a: mix(tone(0.16, 140, 56, "sin", a, 5), lpf(noise(0.10, 200, 2200, a * 0.8, 6), 2200)), PHR, rot=(0, 1), hold=(0, 4, 3), step=0.085, run=-1, low=(100, 34), g=1.6, tail=lambda k: (ooh(0.5, 520 - 60 * k, 0.16), 0.15), big=lambda: mix((ooh(1.4, 300, 0.3), 0.1), (ooh(1.2, 450, 0.2), 0.4), cr(1.2, 0.6)))


@sset(59)
def newyear():
    whz = lambda d, a: fade(np.sin(2 * np.pi * np.cumsum(900 + 1900 * np.linspace(0, 1, int(SR * d)) ** 0.6 + 40 * np.sin(2 * np.pi * 31 * T(d))) / SR) * a * np.linspace(0.3, 1, int(SR * d)), 0.01, 0.02)
    v = lambda f, d, a: mix(bell(d * 2.2, f * 2, a * 0.7, ((1, 1), (2.76, .4), (5.4, .2))), tone(d, f, f, "tri", a * 0.35, 4))
    fz = lambda d, a: mix(noise(d, 2500, 12000, a * 0.7, 3), crackle(d + 0.02, int(6 + d * 60), a))
    pop = lambda a: mix(tone(0.06, 260, 900, "sin", a * 0.6, 4), noise(0.05, 400, 6000, a * 0.8, 6), tone(0.16, 120, 50, "sin", a, 5))
    return kit(v, fz, pop, MAJ, rot=(2, 4), hold=(0, 4, 5), step=0.05, run=2, low=(100, 28), g=1.8, tail=lambda k: (mix(whz(0.22, 0.12), (mix(tone(0.4, 90, 30, "sin", 0.7, 3), fz(0.5, 0.5)), 0.22)), 0.1), big=lambda: mix(*[(mix(tone(0.6, 80, 26, "sin", 0.6, 3), fz(0.9, 0.5)), 0.16 * i) for i in range(6)]))


@sset(60)
def lunar():
    gong = lambda f, d, a: bell(d, f, a, ((1, 1), (1.48, .7), (2.13, .6), (2.71, .5), (3.44, .3)))
    dr = lambda a: mix(tone(0.22, 150, 78, "sin", a, 6), noise(0.02, 300, 3500, a * 0.5, 6))
    v = lambda f, d, a: mix(bell(d * 1.6, f, a * 0.7, ((1, 1), (2.0, .5), (3.0, .35), (4.0, .2))), tone(d * 0.5, f * 2.01, f * 2, "saw", a * 0.12, 5))
    cr = lambda d, a: mix(*[(noise(0.018, 900, 9000, a * (0.5 + 0.5 * X.rng.random()), 4), d * X.rng.random()) for _ in range(int(3 + 40 * d))])
    return kit(v, lambda d, a: cr(max(d, 0.02), a), dr, [523, 587, 659, 784, 880, 1047, 1175, 1319], rot=(1, 3), hold=(0, 2, 4), step=0.06, run=2, low=(105, 36), g=1.6, tail=lambda k: (cr(0.4 + 0.12 * k, 0.45), 0.1), big=lambda: mix(gong(98, 1.8, 0.4), cr(1.5, 0.6), *[(dr(0.7), 0.13 * i) for i in range(7)]))


@sset(61)
def summer():
    v = lambda f, d, a: mix(bell(d * 2, f, a * 0.8, ((1, 1), (2.0, .7), (3.0, .2), (4.05, .1))), tone(d * 0.5, f, f, "tri", a * 0.2, 4))
    wav = lambda d, a: lpf(noise(d, 300, 5000, a, 1.0), 4500) * np.sin(np.pi * np.arange(int(SR * d)) / (SR * d)) ** 1.2
    boin = lambda a: mix(tone(0.16, 150, 330, "sin", a * 0.8, 4), tone(0.08, 420, 300, "tri", a * 0.4, 6), noise(0.02, 300, 3000, a * 0.4, 6))
    return kit(v, lambda d, a: wav(max(d, 0.04), a * 1.2), boin, MAJ, rot=(1, 3), hold=(0, 4), step=0.065, run=1, low=(115, 46), g=1.4, tail=lambda k: (wav(0.5 + 0.12 * k, 0.4), 0.05), big=lambda: mix(wav(1.7, 1.0), *[(boin(0.6), 0.15 * i) for i in range(6)]))


@sset(62)
def witch():
    bub = lambda f, a: tone(0.07, f, f * 2.1, "sin", a, 3)
    spk = lambda d, a: mix(*[(bell(0.2, 1800 + 4200 * X.rng.random(), a * 0.12), d * X.rng.random()) for _ in range(int(2 + 22 * d))])
    v = lambda f, d, a: mix(bell(d * 2.2, f, a * 0.6, ((1, 1), (2.4, .4), (3.7, .25), (5.1, .12))), wob(d * 1.4, f * 0.5, 0.02, 6, a * 0.5, 3))
    return kit(v, lambda d, a: mix(lpf(noise(d, 200, 2200, a * 0.7, 3), 2200), spk(max(d, 0.04), a)), lambda a: mix(tone(0.16, 120, 56, "sin", a, 5), bub(260, a * 0.5), (bub(340, a * 0.4), 0.05)), [440, 494, 523, 622, 659, 784, 880, 988], rot=(2, 5), hold=(0, 3, 6), step=0.075, run=2, low=(95, 32), g=1.5, tail=lambda k: (mix(*[(bub(220 + 260 * X.rng.random(), 0.2), 0.5 * X.rng.random()) for _ in range(4 * k)]), 0.1), big=lambda: mix(spk(1.6, 1.4), *[(bub(90 + 260 * X.rng.random(), 0.35), 1.2 * X.rng.random()) for _ in range(30)]))


@sset(63)
def holo():
    v = lambda f, d, a: fade((np.sin(2 * np.pi * f * T(d * 1.5)) + 0.5 * np.sin(2 * np.pi * f * 2.005 * T(d * 1.5)) + 0.25 * np.sin(2 * np.pi * f * 4.01 * T(d * 1.5))) * np.exp(-3 * T(d * 1.5) / d) * a * 0.6 * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * 47 * T(d * 1.5)))))
    z = lambda d, a: am(noise(d, 3000, 12000, a * 0.8, 4), 94, 1.0)
    return kit(v, z, lambda a: mix(tone(0.14, 320, 70, "sin", a * 0.9, 4), z(0.08, a * 0.5), tone(0.05, 1800, 700, "tri", a * 0.2, 4)), LYD, rot=(4, 6), hold=(0, 3, 6), step=0.05, run=1, low=(100, 34), g=1.4, tail=lambda k: (echo(tone(0.12, 2400, 2500, "sin", 0.08, 2), 0.07, 0.6, 4), 0.1), big=lambda: mix(am(tone(1.3, 1400, 60, "saw", 0.3, 2), 60, 0.8), am(noise(1.2, 800, 9000, 0.5, 2), 33, 1.0)))


@sset(64)
def scrib():
    pen = lambda d, a: am(noise(d, 1800, 8000, a, 1.2), 26 + 10 * X.rng.random(), 0.85)
    v = lambda f, d, a: mix(bell(d, f, a * 0.6, ((1, 1), (2.1, .4), (3.4, .2))), tone(d * 0.4, f * 1.5, f * 1.5, "tri", a * 0.2, 5), noise(0.006, 1200, 6000, a * 0.5, 4))
    tap = lambda a: mix(tone(0.07, 310, 230, "tri", a, 7), noise(0.015, 500, 5000, a * 0.7, 6), (noise(0.008, 900, 6000, a * 0.3, 5), 0.03))
    w = kit(v, lambda d, a: pen(max(d, 0.03), a * 0.9), tap, PENT, rot=(0, 2), hold=(1, 4), step=0.07, run=1, low=(115, 50), g=1.35, tail=lambda k: (pen(0.2 + 0.1 * k, 0.4), 0.1), big=lambda: mix(*[(pen(0.3, 0.6), 0.16 * i) for i in range(7)], *[(tap(0.6), 0.1 * i) for i in range(9)]))
    w["move"] = pen(0.035, 0.3)
    return w
