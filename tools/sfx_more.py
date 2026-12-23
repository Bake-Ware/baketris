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


# == the twenty-nine of 2.1 (65 to 93) ==============================================================================================
# Each makes its ten in full; level() then holds each kind to the loudness it has in the themes before (the middle of theirs).
LOUD = dict(move=-30.0, rot=-20.6, hold=-19.6, lock=-13.2, hard=-4.3, c1=-5.0, c2=-4.8, c3=-4.6, c4=-4.4, kaboom=-2.2)      # K-weighted, the loudest 50 ms
FULL = dict(hard=-13.5, c1=-12.2, c2=-11.4, c3=-10.6, c4=-9.6, kaboom=-3.4)                                                  # and all of it together at most


def loudest(x):
    y = np.pad(x, (0, 2400))
    f = np.fft.rfftfreq(len(y), 1 / SR)
    k = 1 / np.sqrt(1 + (38 / np.maximum(f, 1)) ** 4) * np.sqrt((1 + (f / 1335) ** 4) / (1 + (f / 1681) ** 4))
    c = np.concatenate([[0], np.cumsum(np.fft.irfft(np.fft.rfft(y) * k, len(y)) ** 2)])
    return 10 * np.log10((c[2400:] - c[:-2400]).max() / 2400 + 1e-12), 10 * np.log10(c[-1] / SR + 1e-12)


def level(w):
    out = {}
    for k, x in w.items():
        x = hpf(np.pad(x, (0, 480)), 26, 6)[:len(x)]
        g = 1.0
        for _ in range(14):                                # louder till it is; a peak that will not go under the ceiling is rounded
            y = x * g
            pk = np.max(np.abs(y))
            y = y if pk <= 0.93 else 0.95 * np.tanh(y / 0.95 * min(1.0, 0.6 + 0.4 * 0.93 / pk)) / np.tanh(max(1.0, pk / 0.95 * min(1.0, 0.6 + 0.4 * 0.93 / pk)))
            a, b = loudest(y)
            d = min(LOUD[k] - a, FULL.get(k, 0) - b)
            if abs(d) < 0.2 or g > 40:
                break
            g *= 10 ** (np.clip(d, -12, 6) / 20 * 0.8)
        n = np.nonzero(np.abs(y) > 0.0012)[0]
        out[k] = fade(y[:n[-1] + 1] if len(n) else y, 0.0008, 0.2 if k == "kaboom" else min(0.03, len(y) / SR * 0.25))
    return out


def rnd(a=0.0, b=1.0):
    return a + (b - a) * X.rng.random()


def pour(d, n, f, p=1.0):                                  # n grains of f() strewn over d seconds, thicker at the start with p > 1
    return mix(np.zeros(int(SR * d)), *[(f(), d * rnd() ** p) for _ in range(int(n))])


def hump(d, p=1.0):
    return np.sin(np.pi * (np.arange(int(SR * d)) + 0.5) / int(SR * d)) ** p


def vox(d, f, form, a, atk=0.02, rel=0.08, vib=0.008, n=3, glide=0.0):      # n throats: partials under formants [(hz, wide, level)...]
    t = T(d)
    y = np.zeros(len(t))
    for j in range(n):
        fr = f * (1 + (j - (n - 1) / 2) * 0.007) * (1 + glide * np.exp(-t * 14)) * (1 + vib * np.sin(2 * np.pi * (4.7 + 0.4 * j) * t + 2 * j))
        ph = np.cumsum(fr) / SR + 0.31 * j
        for k in range(1, int(min(40, 5200 / f)) + 1):
            g = sum(q * np.exp(-((f * k - c) / b) ** 2) for c, b, q in form) + 0.03
            y += np.sin(2 * np.pi * ph * k + k) * g / k ** 0.35
    return fade(y / n * a * 0.6, atk, rel)


AH = ((680, 150, 1.0), (1080, 170, 0.7), (2600, 300, 0.16))
OH = ((430, 120, 1.0), (760, 140, 0.6), (2500, 300, 0.08))
OO = ((330, 90, 1.0), (700, 120, 0.25))


def bub(f, d, a, up=2.0):                                  # a bubble
    return tone(d, f, f * up, "sin", a, 3)


@sset(65)
def pills():
    glass = lambda f, d, a: bell(d, f, a, ((1, 1), (2.03, .4), (5.2, .2), (8.7, .06)))
    tab = lambda a: mix(bell(0.022, rnd(2100, 3400), a, ((1, 1), (1.62, .5))), noise(0.004, 1800, 9000, a * 0.8, 3))      # one tablet against the bottle
    blist = lambda a: mix(noise(0.005, 1500, 9000, a, 2), tone(0.05, 380, 820, "sin", a * 0.9, 4), (noise(0.005, 1200, 8000, a * 0.7, 2), 0.014))
    fizz = lambda d, a, n: mix(noise(d, 4000, 11000, a * 0.75, 2) * (0.35 + 0.65 * hump(d, 0.4)), pour(d, n, lambda: bub(rnd(900, 3200), rnd(0.012, 0.03), a * rnd(0.6, 1.8)), 1.3))
    w = {}
    w["move"] = tab(0.2)
    w["rot"] = mix(tab(0.3), (tab(0.26), 0.028), (glass(1175, 0.09, 0.18), 0.02))
    w["hold"] = mix(*[(tab(0.2 + 0.03 * i), 0.022 * i) for i in range(5)], (tone(0.07, 300, 1050, "sin", 0.4, 3), 0.125))       # the cap turned, and off
    w["lock"] = mix(blist(0.8), boom(0.09, 170, 78, 0.6, 6))
    w["hard"] = clip(mix(tab(0.5), (boom(0.3, 135, 46, 1.1, 6), 0.028), (blist(0.8), 0.028), (glass(523, 0.3, 0.4), 0.028), (pour(0.26, 14, lambda: tab(rnd(0.1, 0.35)), 1.6), 0.04)), 1.5)
    for k in range(1, 5):                                  # dropped into the glass: plop, and it fizzes, the longer the more
        d = 0.34 + 0.15 * k
        w[f"c{k}"] = clip(mix(tone(0.08, 420, 1300, "sin", 0.5, 3), (boom(0.34 + 0.05 * k, 105, 40, 0.9, 5), 0.02), (fizz(d, 0.34 + 0.05 * k, 14 + 16 * k), 0.05),
                              *[(glass(MAJ[i + 1], 0.34, 0.3), 0.05 + 0.055 * i) for i in range(k + 2)], *([(glass(f, 0.6, 0.16), 0.42) for f in (1047, 1319, 1568)] if k == 4 else [])), 1.5)
    w["kaboom"] = clip(mix(boom(1.5, 84, 22, 1.2, 2.4), noise(0.5, 200, 4000, 0.8, 5), fizz(1.6, 0.5, 110), pour(1.5, 90, lambda: tab(rnd(0.15, 0.5)), 1.8), *[(glass(400 + 1800 * rnd(), 0.4, 0.25), 0.03 * i) for i in range(9)]), 1.9)
    return level(w)


@sset(86)
def snakes():
    REED = ((900, 240, 0.7), (1500, 330, 1.0), (2700, 420, 0.35))
    SCALE = [440, 466, 554, 587, 659, 698, 880, 932]
    hiss = lambda d, a: noise(d, 3200, 9000, a * 0.75, 0.6) * hump(d, 1.2)
    rat = lambda d, a: noise(d, 3000, 11000, a, 0.8) * np.abs(np.sin(np.pi * 27 * T(d))) ** 3        # the tail's end shaken
    reed = lambda f, d, a, g=-0.06: vox(d, f, REED, a, 0.012, 0.04, 0.012, 2, g)
    ge = lambda a, d=0.22: mix(tone(d, 74, 128, "sin", a, 4), noise(0.02, 200, 1800, a * 0.5, 6))
    na = lambda a: mix(bell(0.14, 349, a, ((1, 1), (2.01, .5), (3.02, .25))), noise(0.008, 900, 7000, a * 0.6, 4))
    w = {}
    w["move"] = noise(0.045, 2200, 8000, 0.2, 1.5) * hump(0.045, 1.4)                          # scales over stone
    w["rot"] = mix(hiss(0.05, 0.5), (hiss(0.06, 0.6), 0.055), (tone(0.05, 620, 830, "tri", 0.14, 3), 0.055))      # the tongue, twice
    w["hold"] = mix(am(noise(0.15, 500, 3500, 0.4, 1.5), 46, 0.9), (mix(tone(0.07, 330, 250, "tri", 0.4, 6), noise(0.02, 600, 5000, 0.3, 5)), 0.13))     # the basket's lid
    w["lock"] = mix(ge(0.8, 0.16), noise(0.1, 1500, 6500, 0.28, 3))
    w["hard"] = clip(mix(hiss(0.05, 0.9), (boom(0.34, 120, 38, 1.1, 5), 0.028), (ge(0.7), 0.028), (na(0.5), 0.028), (rat(0.3, 0.4), 0.06)), 1.6)
    for k in range(1, 5):                                  # he plays it up out of the basket, a little higher each time
        ns = [[1, 2], [2, 1, 3], [2, 3, 1, 4], [4, 3, 4, 5, 6]][k - 1]
        at = 0.075
        w[f"c{k}"] = clip(mix(boom(0.36 + 0.05 * k, 95, 34, 0.9, 4.5), ge(0.6), *[(na(0.34), 0.075 * (i + 0.5)) for i in range(k)], (hiss(0.3 + 0.12 * k, 0.4), 0.02),
                              *[(reed(SCALE[n], at * (1.25 if i < len(ns) - 1 else 3 + 0.7 * k), 0.8, -0.08 if i else -0.15), at * i) for i, n in enumerate(ns)], *([(rat(0.6, 0.4), 0.3)] if k == 4 else [])), 1.5)
    fall = vox(1.1, 330, REED, 0.6, 0.02, 0.4, 0.03, 3, 0.9)
    w["kaboom"] = clip(mix(boom(1.7, 80, 19, 1.2, 2.2), noise(0.9, 80, 1800, 0.9, 4), hiss(1.7, 0.9), (rat(1.3, 0.8), 0.35), (fall, 0.03), *[(ge(0.7), 0.13 * i) for i in range(5)]), 2.0)
    return level(w)


@sset(87)
def pipes():
    pipe = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (2.76, .55), (5.4, .4), (8.9, .2))), tone(d * 0.6, f * 0.51, f * 0.5, "tri", a * 0.5, 5))
    knock = lambda f, d, a: mix(pipe(f, d, a), noise(0.008, 700, 6000, a * 0.8, 4))
    glug = lambda a, f=None: lpf(tone(rnd(0.05, 0.09), f or rnd(130, 330), 2.3 * (f or rnd(130, 330)), "sin", a, 2.5), 1400)
    squeak = lambda d, f, a: tone(d, f, f * 1.35, "tri", a, 1) * np.abs(np.sin(np.pi * 41 * T(d))) ** 2
    def gush(d, a):                                        # the goo goes by: wide first, then in gulps
        t = T(d)
        return mix(lpf(noise(d, 180, 1700, a, 1.8), 1500) * (0.65 + 0.35 * np.sin(2 * np.pi * (15 - 6 * t / d) * t)), noise(d, 1500, 5000, a * 0.25, 3), *[(glug(a * 0.8), d * (0.12 + 0.8 * i / (d * 14)) + 0.02 * rnd()) for i in range(int(d * 14))])
    steam = lambda d, a: noise(d, 3000, 13000, a, 3)
    w = {}
    w["move"] = knock(1480, 0.035, 0.12)
    w["rot"] = mix(squeak(0.08, 760, 0.5), (knock(990, 0.06, 0.18), 0.05))                     # a quarter turn of the valve
    w["hold"] = mix(tone(0.05, 900, 2300, "sin", 0.35, 3), (tone(0.06, 700, 1900, "sin", 0.35, 3), 0.11), (knock(660, 0.08, 0.12), 0.0))
    w["lock"] = mix(knock(311, 0.15, 0.6), boom(0.11, 140, 58, 0.6, 6), knock(440, 0.08, 0.2))
    w["hard"] = clip(mix(knock(1175, 0.02, 0.5), (boom(0.4, 115, 33, 1.1, 5), 0.028), (knock(147, 0.5, 0.8), 0.028), (knock(392, 0.34, 0.4), 0.032), (steam(0.3, 0.32), 0.07)), 1.6)
    for k in range(1, 5):
        d = 0.42 + 0.17 * k
        w[f"c{k}"] = clip(mix(squeak(0.07, 620, 0.35), (boom(0.4 + 0.08 * k, 92, 30, 0.9, 4.4), 0.03), (gush(d, 0.6 + 0.06 * k), 0.05), *[(knock([294, 370, 440, 587, 740, 880][i], 0.3, 0.38), 0.05 + 0.06 * i) for i in range(k + 2)],
                              *([(glug(0.5, 300 - 38 * i), d + 0.07 * i) for i in range(5)] if k == 4 else [])), 1.5)
    w["kaboom"] = clip(mix(boom(1.8, 76, 18, 1.2, 2.1), steam(1.5, 0.7), gush(1.9, 1.0), *[(knock(130 + 700 * rnd() ** 2, 0.6, 0.5), 0.02 + 0.9 * rnd() ** 1.5) for _ in range(12)], *[(glug(0.6, 260 - 25 * i), 1.45 + 0.08 * i) for i in range(6)]), 2.0)
    return level(w)


@sset(90)
def mutation():
    wood = lambda f, d, a: mix(tone(d, f * 1.5, f, "sin", a, 7), tone(d * 0.45, f * 2.6, f * 2.5, "sin", a * 0.5, 9), noise(0.012, 350, 6000, a * 0.7, 5))
    slat = lambda f, a: mix(tone(0.035, f, f * 0.98, "sin", a, 7), tone(0.02, f * 1.72, f * 1.7, "sin", a * 0.5, 8), noise(0.003, 1500, 9000, a * 0.7, 3))
    metal = lambda f, d, a: mix(bell(d, f, a * 0.6, ((1, 1), (2.76, .5), (5.2, .4), (8.6, .15))), bell(d, f * 1.009, a * 0.5, ((1, 1), (2.73, .4), (5.1, .3))))       # two that are not quite one
    flesh = lambda d, a, f=70: lpf(np.tanh(2.5 * (tone(d, f, f * 1.7, "saw", 1, 0.5) + tone(d, f * 1.51, f * 2.4, "saw", 0.5, 0.5))) * hump(d, 1.3) * a, 900)
    wet = lambda d, a: lpf(am(noise(d, 220, 2600, a, 2), 43, 0.85), 2200)
    men = lambda f, d, a, v=AH: mix(vox(d, f, v, a, 0.015, 0.1, 0.007, 5, 0.05), noise(0.03, 1200, 5500, a * 0.18, 5))
    GAM = [294, 311, 392, 440, 466, 587, 622, 784]
    w = {}
    w["move"] = slat(1240, 0.2)
    w["rot"] = mix(flesh(0.09, 0.8, 120), (slat(930, 0.3), 0.03), (slat(1180, 0.24), 0.065))       # a joint
    w["hold"] = mix(metal(587, 0.24, 0.3), (metal(784, 0.26, 0.3), 0.06), wet(0.07, 0.2))
    w["lock"] = mix(wood(178, 0.18, 0.9), wet(0.09, 0.45), slat(720, 0.2))
    w["hard"] = clip(mix(slat(1500, 0.7), (wood(66, 0.5, 1.2), 0.028), (wood(155, 0.3, 0.7), 0.04), (metal(147, 0.5, 0.35), 0.03), (men(131, 0.2, 0.55), 0.03), (wet(0.16, 0.5), 0.05)), 1.7)
    for k in range(1, 5):                                  # beaten faster and faster, the metal over it, and they shout
        at = [0.12 * (1 - 0.86 ** i) / 0.14 for i in range(k + 3)]
        w[f"c{k}"] = clip(mix(boom(0.45 + 0.08 * k, 86, 27, 0.8, 4), *[(wood([82, 98, 82, 110, 98, 123, 82][i], 0.34, 0.75), a) for i, a in enumerate(at)], *[(metal(GAM[[0, 3, 2, 5, 4, 7][i]] * 2, 0.55, 0.26), 0.04 + 0.07 * i) for i in range(k + 2)],
                              (men(147, 0.28 + 0.09 * k, 0.5), at[-1]), (men(220, 0.28 + 0.09 * k, 0.32 + 0.05 * k), at[-1]), *([(men(294, 0.65, 0.34), at[-1]), (flesh(0.8, 0.5, 58), 0.1)] if k >= 3 else [])), 1.6)
    rend = fm(1.3, 210, 1.37, 9, 0.35, 2.4)
    w["kaboom"] = clip(mix(boom(2.0, 70, 16, 1.2, 1.9), noise(1.6, 50, 1600, 1.0, 3), rend, flesh(1.6, 0.8, 44), (metal(98, 2.0, 0.5), 0.02), (metal(147, 1.8, 0.3), 0.05), *[(wood(60 + 14 * (i % 4), 0.5, 0.8), 0.13 * i - 0.004 * i * i) for i in range(9)],
                           (men(110, 1.3, 0.55, OH), 0.25), (men(165, 1.2, 0.4), 0.3), (men(233, 1.1, 0.3), 0.34), (wet(1.2, 0.5), 0.3)), 2.1)
    return level(w)


@sset(91)
def digger():
    clang = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (1.58, .8), (2.24, .6), (3.31, .4), (4.7, .2))), noise(0.012, 500, 6500, a * 0.8, 4))
    stone = lambda: mix(noise(rnd(0.01, 0.03), 500, 5000, rnd(0.15, 0.5), 5), tone(0.02, rnd(300, 900), rnd(200, 600), "sin", 0.12, 5))
    dirt = lambda d, a, n=60: mix(lpf(noise(d, 90, 1500, a, 3.2), 1300), pour(d, n * d, stone, 1.5) * a)
    beep = lambda d, a: mix(tone(d, 1245, 1245, "sin", a, 0.2), tone(d, 2490, 2490, "sin", a * 0.2, 0.2))
    air = lambda d, a: noise(d, 2000, 11000, a, 4)
    def engine(d, f0, f1, a):                              # it takes the load
        t = T(d)
        ph = np.cumsum(f0 + (f1 - f0) * hump(d, 0.8)) / SR
        fire = 0.55 + 0.45 * np.sin(2 * np.pi * ph * 0.5) ** 2
        return lpf(fade(np.tanh(2.6 * (sum(np.sin(2 * np.pi * ph * k + k * k) / k for k in range(1, 14)) * fire)) * a, 0.03, 0.08), 1500) + lpf(noise(d, 100, 900, a * 0.25, 0.5), 900) * fire
    w = {}
    w["move"] = mix(noise(0.03, 1500, 7000, 0.16, 4), tone(0.03, 260, 330, "tri", 0.10, 3))       # a lever
    w["rot"] = mix(lpf(tone(0.10, 170, 300, "saw", 0.4, 1.5), 1600), (air(0.06, 0.2), 0.06))
    w["hold"] = mix(beep(0.075, 0.3), (beep(0.075, 0.3), 0.15))
    w["lock"] = mix(boom(0.15, 125, 48, 0.8, 5), dirt(0.16, 0.6, 90), clang(420, 0.05, 0.08))
    w["hard"] = clip(mix(clang(700, 0.02, 0.5), (boom(0.42, 100, 29, 1.2, 4.6), 0.028), (clang(196, 0.3, 0.45), 0.028), (dirt(0.4, 1.0, 100), 0.03), (air(0.14, 0.2), 0.12)), 1.7)
    for k in range(1, 5):                                  # the engine takes the bucket up, and it is tipped out
        d = 0.36 + 0.12 * k
        w[f"c{k}"] = clip(mix(boom(0.45 + 0.08 * k, 90, 28, 0.9, 4), engine(d, 52, 82 + 9 * k, 0.62), (dirt(0.3 + 0.14 * k, 0.9, 110), 0.06), *[(clang([233, 294, 349, 440, 587][i], 0.22, 0.24), 0.07 * i) for i in range(k + 1)],
                              *([(clip(mix(tone(0.42, 311, 309, "saw", 0.4, 0.6), tone(0.42, 392, 390, "saw", 0.4, 0.6)), 1.6) * 0.45, 0.3)] if k == 4 else [])), 1.5)
    w["kaboom"] = clip(mix(boom(2.0, 72, 17, 1.2, 1.9), dirt(2.0, 1.2, 130), engine(1.2, 48, 96, 0.5), *[(clang(120 + 420 * rnd(), 0.5, 0.35), 0.7 * rnd()) for _ in range(9)], *[(beep(0.12, 0.2), 1.35 + 0.24 * i) for i in range(3)]), 2.0)
    return level(w)


@sset(66)
def terra():
    drop = lambda f, a, d=0.07: mix(tone(d, f, f * 1.7, "sin", a, 5), tone(d * 0.4, f * 2.4, f * 3, "sin", a * 0.25, 6))        # water on a leaf
    fern = lambda f, d, a: mix(tone(d, f, f, "sin", a, 6), tone(d * 0.5, f * 2.01, f * 2, "sin", a * 0.3, 7), noise(0.006, 400, 3000, a * 0.3, 4))
    moss = lambda d, a: lpf(noise(d, 150, 1800, a, 3), 1500) * (0.8 + 0.2 * np.sin(2 * np.pi * 31 * T(d)))
    leaves = lambda d, a: noise(d, 1500, 7000, a, 0.5) * hump(d, 1.5) * (0.6 + 0.4 * np.sin(2 * np.pi * 17 * T(d)))
    N = [392, 440, 494, 587, 659, 784, 880, 1175]
    w = {}
    w["move"] = drop(1150, 0.16, 0.035)
    w["rot"] = mix(leaves(0.07, 0.35), (drop(820, 0.16, 0.05), 0.03))
    w["hold"] = mix(drop(620, 0.3), (drop(830, 0.3), 0.075), (drop(1100, 0.24), 0.15))
    w["lock"] = mix(tone(0.12, 165, 82, "sin", 0.8, 5), moss(0.13, 0.7), (drop(700, 0.12), 0.05))
    w["hard"] = clip(mix(leaves(0.04, 0.8), (boom(0.34, 118, 42, 1.1, 5.5), 0.028), (moss(0.22, 1.0), 0.028), *[(drop(rnd(500, 1400), 0.22), 0.07 + 0.045 * i + 0.02 * rnd()) for i in range(5)]), 1.5)       # and what hung on the leaves comes down
    for k in range(1, 5):
        d = 0.36 + 0.13 * k
        w[f"c{k}"] = clip(mix(boom(0.38 + 0.05 * k, 98, 40, 0.85, 5), leaves(d, 0.5 + 0.08 * k), moss(0.2 + 0.04 * k, 0.6), *[(fern(N[i + (k > 2)], 0.45, 0.32), 0.02 + 0.065 * i) for i in range(k + 2)],
                              (pour(d, 5 * k, lambda: drop(rnd(700, 2200), rnd(0.1, 0.24), 0.05)), 0.12)), 1.45)
    w["kaboom"] = clip(mix(boom(1.6, 78, 21, 1.2, 2.2), moss(1.2, 1.1), leaves(1.5, 0.9), pour(1.9, 80, lambda: drop(rnd(350, 2400), rnd(0.15, 0.5), rnd(0.04, 0.09)), 0.8), *[(fern(N[i] / 2, 1.0, 0.3), 0.05 * i) for i in range(6)]), 1.9)
    return level(w)


@sset(67)
def arcade():
    spk = lambda x: hpf(lpf(x, 4200), 330)                 # a cabinet's loudspeaker
    sq = lambda f, d, a, g=1.0: spk(tone(d, f, f * g, "sq", a * 1.3, 1.0))
    stick = lambda a: mix(noise(0.008, 800, 6000, a, 4), tone(0.03, 340, 260, "tri", a * 0.7, 6), (noise(0.006, 1100, 7000, a * 0.6, 4), 0.026))
    coin = lambda a, f=2900: mix(bell(0.13, f, a * 0.7, ((1, 1), (1.39, .8), (2.21, .5))), noise(0.004, 2500, 11000, a * 0.6, 3))
    room = lambda x: mix(x, (lpf(x, 1600) * 0.22, 0.07), (lpf(x, 1100) * 0.14, 0.13))
    NN = [330, 415, 494, 622, 740, 831, 988, 1245]
    w = {}
    w["move"] = stick(0.2)
    w["rot"] = mix(stick(0.2), (sq(494, 0.05, 0.2, 1.4), 0.012))
    w["hold"] = room(mix(coin(0.3), (coin(0.26, 2500), 0.07), (mix(noise(0.03, 250, 2400, 0.35, 5), tone(0.05, 240, 150, "tri", 0.3, 6)), 0.15)))       # a coin goes in and drops
    w["lock"] = mix(stick(0.5), boom(0.11, 150, 56, 0.8, 6), sq(165, 0.05, 0.3, 0.7))
    w["hard"] = clip(mix(stick(0.8), (boom(0.34, 128, 36, 1.1, 5.5), 0.028), (noise(0.09, 200, 4000, 0.7, 6), 0.028), (sq(620, 0.18, 0.5, 0.16), 0.03), (coin(0.16), 0.14)), 1.7)
    for k in range(1, 5):                                  # the cabinet is pleased: it counts it up, and past two there is a payout
        run = [NN[j] for j in ([0, 2, 4], [0, 2, 4, 5], [1, 3, 5, 6, 5], [0, 2, 4, 6, 5, 6, 7])[k - 1]]
        w[f"c{k}"] = clip(room(mix(boom(0.36 + 0.07 * k, 96, 32, 0.9, 4.6), noise(0.12 + 0.03 * k, 200, 3500, 0.5, 6), *[(sq(f, 0.055, 0.55, 1.03), 0.052 * i) for i, f in enumerate(run)], (sq(run[-1], 0.2 + 0.07 * k, 0.5, 0.995) * (0.65 + 0.35 * np.sign(np.sin(2 * np.pi * 14 * T(0.2 + 0.07 * k)))), 0.052 * len(run)),
                                   (pour(0.25 + 0.1 * k, 5 * (k - 1), lambda: coin(rnd(0.1, 0.24), rnd(2300, 3600))), 0.2))), 1.55)
    w["kaboom"] = clip(room(mix(boom(1.7, 80, 18, 1.2, 2.2), noise(1.2, 70, 3500, 0.9, 3.6), sq(1500, 1.1, 0.5, 0.04), sq(940, 1.2, 0.4, 0.06), pour(1.6, 46, lambda: coin(rnd(0.15, 0.4), rnd(2000, 3800)), 0.7), *[(noise(0.03, 1500, 10000, 0.7, 3), 0.1 * rnd() + 0.11 * i) for i in range(6)])), 2.0)
    return level(w)


@sset(68)
def laundry():
    def tum(n, a, sp=0.135, f=118):                        # round and round, and something in it falls each time
        return mix(*[(mix(tone(0.10, f * 1.3, f * 0.75, "sin", a, 5), lpf(noise(0.08, 200, 1600, a * 0.7, 4), 1300)), sp * i) for i in range(n)])
    cloth = lambda d, a: lpf(noise(d, 250, 3200, a, 0.8), 2600) * hump(d, 1.3)
    zip_ = lambda a: mix(*[(bell(0.02, rnd(3000, 4200), a * rnd(0.6, 1), ((1, 1), (1.43, .6))), 0.011 * i) for i in range(4)])
    suds = lambda f, d, a: mix(tone(d, f, f * 1.02, "sin", a, 4), tone(d * 0.5, f * 2, f * 2, "sin", a * 0.25, 5), bub(f * 2.2, 0.025, a * 0.5))
    slosh = lambda d, a: noise(d, 300, 2800, a, 1) * (0.5 + 0.5 * np.sin(2 * np.pi * 6.5 * T(d) - 1)) * hump(d, 0.7)
    N = [349, 440, 523, 587, 698, 880, 1047, 1175]
    w = {}
    w["move"] = cloth(0.05, 0.3)
    w["rot"] = mix(cloth(0.09, 0.5), (zip_(0.14), 0.02))
    w["hold"] = mix(*[(bell(0.025, 2300 + 300 * i, 0.2, ((1, 1), (1.6, .5))), 0.02 * i) for i in range(4)], (tone(0.08, 420, 190, "tri", 0.4, 5), 0.10), (noise(0.03, 600, 4000, 0.3, 5), 0.10))      # the dial, and it clunks in
    w["lock"] = mix(cloth(0.10, 0.9), tone(0.13, 150, 74, "sin", 0.8, 5))
    w["hard"] = clip(mix(cloth(0.05, 1.0), (boom(0.34, 122, 42, 1.1, 5.5), 0.028), (lpf(noise(0.18, 150, 2600, 1.0, 5), 2200), 0.028), (zip_(0.4), 0.05), (tum(2, 0.35), 0.13)), 1.5)
    for k in range(1, 5):                                  # the drum turns: longer and faster with every line
        n = 2 + 2 * k
        sp = [0.11, 0.095, 0.084, 0.076][k - 1]
        w[f"c{k}"] = clip(mix(boom(0.36 + 0.05 * k, 95, 38, 0.8, 5), tum(n, 0.65, sp, 118 + 9 * k), slosh(n * sp + 0.15, 0.55), (am(lpf(noise(n * sp + 0.1, 120, 900, 0.5, 1), 800), 1 / sp, 0.7), 0.0),
                              *[(suds(N[i + (k > 2)], 0.3, 0.36), 0.03 + 0.07 * i) for i in range(k + 2)], *([(bell(0.6, 1568, 0.3, ((1, 1), (2, .3))), n * sp + 0.03)] if k == 4 else [])), 1.5)      # done: ding
    w["kaboom"] = clip(mix(boom(1.7, 80, 21, 1.2, 2.2), slosh(1.4, 1.0), noise(0.9, 80, 2200, 0.8, 4), tum(13, 0.8, 0.12, 100), pour(1.3, 34, lambda: bub(rnd(400, 1800), rnd(0.03, 0.07), rnd(0.15, 0.35)), 0.8), (mix(*[zip_(0.5)] * 1), 0.4), (zip_(0.5), 0.8), (cloth(0.7, 0.8), 0.5)), 1.9)
    return level(w)


@sset(69)
def sub():
    deep = lambda x, hz=1900: lpf(x, hz)
    ping = lambda f, d, a: tone(d, f, f * 0.998, "sin", a, 4)
    hull = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (1.71, .7), (2.63, .5), (4.1, .25))), deep(noise(0.03, 150, 2200, a * 0.7, 5)))
    air = lambda d, n, a: pour(d, n, lambda: bub(rnd(220, 900), rnd(0.03, 0.08), a * rnd(0.4, 1)), 0.8)
    whale = lambda d, f0, f1, a: lpf(fade(np.sin(2 * np.pi * np.cumsum((f0 + (f1 - f0) * hump(d, 1.4)) * (1 + 0.02 * np.sin(2 * np.pi * 5 * T(d)))) / SR + 0.0) * hump(d, 0.7) * a, 0.03, 0.08) + 0.35 * tone(d, f0 * 2, f1 * 2, "sin", a, 1) * hump(d, 0.8), 1500)
    w = {}
    w["move"] = deep(mix(hull(980, 0.035, 0.1), noise(0.02, 300, 2400, 0.12, 5)), 2600)              # a switch on the panel
    w["rot"] = mix(deep(mix(hull(520, 0.07, 0.22), noise(0.05, 200, 1800, 0.25, 3))), (bub(430, 0.05, 0.16), 0.04))
    w["hold"] = echo(ping(1175, 0.15, 0.3), 0.14, 0.42, 2)
    w["lock"] = mix(hull(196, 0.2, 0.5), boom(0.15, 125, 50, 0.8, 5), deep(noise(0.08, 80, 900, 0.5, 5)))
    w["hard"] = clip(mix(deep(noise(0.03, 300, 3000, 0.8, 4), 2600), (boom(0.5, 102, 28, 1.2, 4.2), 0.028), (hull(98, 0.6, 0.6), 0.028), (hull(233, 0.4, 0.3), 0.04), (air(0.35, 9, 0.3), 0.1)), 1.7)
    for k in range(1, 5):                                  # tanks blown: the bubbles go up past the hull, and the scope answers k times
        d = 0.42 + 0.14 * k
        w[f"c{k}"] = clip(mix(boom(0.5 + 0.08 * k, 86, 26, 1.0, 3.8), deep(noise(d, 90, 1700, 0.8, 2.5), 1600), air(d, 9 + 8 * k, 0.4), *[(ping([740, 880, 1109, 1319][i], 0.34, 0.42), 0.09 + 0.105 * i) for i in range(k)],
                              *([(whale(0.8, 150, 290, 0.5), 0.25)] if k == 4 else [])), 1.55)
    w["kaboom"] = clip(mix(boom(2.1, 66, 16, 1.25, 1.8), deep(noise(1.9, 40, 1300, 1.1, 2.6)), (hull(73, 1.8, 0.6), 0.05), (hull(131, 1.3, 0.4), 0.3), (whale(1.5, 95, 230, 0.6), 0.35), air(1.9, 46, 0.45), *[(ping(880, 0.3, 0.25), 0.25 * i) for i in range(4)]), 2.0)
    return level(w)


@sset(70)
def haunt():
    BOARD = ((420, 160, 1.0), (980, 260, 0.7), (2100, 380, 0.3))
    def creak(d, f0, f1, a):                               # a board, or a hinge: stick and slip
        t = T(d)
        ph = np.cumsum(f0 + (f1 - f0) * hump(d, 0.7)) / SR
        saw = np.exp(-9 * (ph % 1)) - 0.12
        y = np.fft.rfft(saw)
        f = np.fft.rfftfreq(len(saw), 1 / SR)
        return fade(np.fft.irfft(y * sum(q * np.exp(-((f - c) / b) ** 2) for c, b, q in BOARD), len(saw)) * a * 3 * hump(d, 0.5), 0.004, 0.02)
    clock = lambda f, a: mix(tone(0.07, f, f, "sin", a, 7), noise(0.005, 900, 6000, a * 0.6, 4))
    slam = lambda a, d=0.4: mix(boom(d, 130, 44, a, 5), noise(0.12, 120, 1800, a * 0.8, 5), (noise(0.06, 300, 3500, a * 0.35, 5), 0.06), (noise(0.05, 300, 3500, a * 0.2, 5), 0.13))
    ooh = lambda d, f, a, up=0.25: fade(np.sin(2 * np.pi * np.cumsum(f * (1 + up * hump(d)) * (1 + 0.018 * np.sin(2 * np.pi * 5.4 * T(d)))) / SR) * hump(d, 0.8) * a, 0.03, 0.05)
    org = lambda f, d, a: lpf(am(tone(d, f, f, "saw", a * 0.6, 1.2) + tone(d, f * 1.008, f * 1.008, "saw", a * 0.5, 1.2), 5, 0.35), 2200)
    MN = [220, 262, 311, 330, 440, 523, 622, 659]
    w = {}
    w["move"] = clock(505, 0.2)
    w["rot"] = creak(0.12, 38, 62, 0.5)
    w["hold"] = mix(clock(505, 0.35), (clock(430, 0.35), 0.13))
    w["lock"] = mix(slam(0.6, 0.16), creak(0.10, 50, 40, 0.25))
    w["hard"] = clip(mix(creak(0.03, 90, 90, 0.6), (slam(1.1, 0.42), 0.028), (org(110, 0.3, 0.3), 0.03), (creak(0.2, 45, 30, 0.3), 0.16)), 1.6)
    for k in range(1, 5):                                  # a door, a run on the organ upstairs, and the wail goes with the lines
        w[f"c{k}"] = clip(mix(slam(0.75, 0.4 + 0.06 * k), *[(org(MN[i], 0.24 if i < k + 1 else 0.4 + 0.08 * k, 0.4), 0.075 * i) for i in range(k + 2)], (org(MN[(k + 1) % 8] * 1.189, 0.35 + 0.08 * k, 0.24), 0.075 * (k + 1)),
                              (ooh(0.42 + 0.14 * k, 392 + 60 * k, 0.24), 0.1), *([(creak(0.5, 36, 70, 0.3), 0.4)] if k == 4 else [])), 1.5)
    w["kaboom"] = clip(mix(slam(1.2, 1.7), noise(1.6, 60, 1500, 0.9, 3), *[(org(f, 1.3, 0.32), 0.04) for f in (110, 156, 220, 311, 370)], (ooh(1.5, 330, 0.4, 0.8), 0.15), (ooh(1.3, 494, 0.25, 0.5), 0.35), (creak(0.9, 30, 75, 0.4), 0.7), *[(slam(0.6, 0.3), 0.33 * i) for i in range(1, 5)]), 2.0)
    return level(w)


@sset(71)
def sushi():
    chop = lambda a, f=415: mix(noise(0.022, 700, 8000, a, 5), tone(0.05, f, f * 0.95, "sin", a * 0.8, 6), tone(0.03, f * 2.02, f * 2, "sin", a * 0.4, 7))
    hashi = lambda f, a: mix(tone(0.03, f, f, "sin", a, 7), tone(0.022, f * 1.5, f * 1.5, "sin", a * 0.6, 8), noise(0.003, 2500, 10000, a * 0.5, 3))
    bowl = lambda f, d, a: bell(d, f, a, ((1, 1), (2.93, .4), (5.2, .15)))
    koto = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (2.0, .7), (3.0, .5), (4.01, .35), (5.02, .2), (6.03, .15))), noise(0.012, 500, 4000, a * 0.6, 5))        # a string and the skin under it
    rice = lambda d, a: lpf(noise(d, 250, 2600, a, 4), 2400)
    shime = lambda a: mix(tone(0.12, 540, 460, "sin", a, 6), noise(0.03, 900, 7000, a * 0.6, 5))
    N = [440, 494, 523, 659, 698, 880, 988, 1047]
    w = {}
    w["move"] = hashi(1870, 0.17)
    w["rot"] = mix(hashi(1650, 0.24), (hashi(2100, 0.24), 0.045))
    w["hold"] = mix(bowl(1319, 0.2, 0.3), (hashi(1870, 0.12), 0.06), (bowl(988, 0.2, 0.26), 0.09))
    w["lock"] = mix(rice(0.09, 0.9), tone(0.12, 170, 84, "sin", 0.8, 5), chop(0.16))
    w["hard"] = clip(mix(chop(0.5, 700), (chop(1.0, 330), 0.028), (boom(0.32, 132, 44, 1.1, 5.8), 0.028), (rice(0.14, 0.8), 0.03), (bowl(1319, 0.25, 0.14), 0.05)), 1.6)
    for k in range(1, 5):                                  # sliced: a chop a line, the strings run up, the little drum rolls at four
        w[f"c{k}"] = clip(mix(boom(0.38 + 0.05 * k, 100, 38, 0.85, 5), *[(chop(0.8, 380 + 40 * i), 0.07 * i) for i in range(k)], *[(koto(N[i + (k > 1)], 0.42, 0.34), 0.035 + 0.055 * i) for i in range(k + 3)], (bowl(1760, 0.5, 0.16), 0.055 * (k + 3)), (noise(0.2 + 0.05 * k, 1800, 7000, 0.16, 3), 0.05),
                              *([(shime(0.4 + 0.05 * i), 0.36 + 0.05 * i - 0.0012 * i * i) for i in range(9)] if k == 4 else [])), 1.5)
    w["kaboom"] = clip(mix(boom(1.6, 84, 22, 1.2, 2.3), noise(1.1, 90, 2600, 0.8, 4), *[(chop(0.9, 260 + 260 * rnd()), 0.5 * rnd() ** 1.3) for _ in range(9)], *[(bowl(500 + 1500 * rnd(), 0.6, 0.35), 0.08 + 1.1 * rnd()) for _ in range(14)], pour(1.5, 24, lambda: hashi(rnd(1500, 2600), rnd(0.15, 0.4)), 0.8), *[(koto(N[7 - i] / 2, 0.8, 0.3), 0.06 * i) for i in range(8)]), 1.9)
    return level(w)


@sset(72)
def volcano():
    log = lambda f, d, a: mix(tone(d, f * 1.12, f, "sin", a, 7), tone(d * 0.5, f * 2.2, f * 2.15, "sin", a * 0.45, 8), noise(0.012, 500, 4500, a * 0.5, 5))
    def steel(f, d, a, g=-0.12):                           # the bar slides up to the note
        t = T(d)
        fr = f * (1 + g * np.exp(-t * 16)) * (1 + 0.007 * np.sin(2 * np.pi * 5.6 * t))
        ph = 2 * np.pi * np.cumsum(fr) / SR
        return fade(sum(np.sin(ph * k) / k ** 1.4 * np.exp(-t * (1.4 + 0.9 * k)) for k in range(1, 7)) * a, 0.012, 0.03)
    lava = lambda d, a: mix(noise(d, 40, 420, a, 2.2), pour(d, 10 * d, lambda: lpf(tone(rnd(0.07, 0.14), rnd(70, 130), rnd(180, 320), "sin", a * 0.8, 3), 700), 1.2))
    sea = lambda d, a: lpf(noise(d, 350, 5200, a, 0.8), 4600) * hump(d, 1.4)
    N = [330, 392, 440, 494, 587, 659, 784, 880]
    w = {}
    w["move"] = log(655, 0.035, 0.2)
    w["rot"] = mix(log(490, 0.06, 0.26), (log(655, 0.06, 0.24), 0.045))
    w["hold"] = steel(587, 0.26, 0.34, -0.2)
    w["lock"] = mix(log(185, 0.15, 0.8), noise(0.07, 100, 1300, 0.5, 5))
    w["hard"] = clip(mix(log(700, 0.03, 0.6), (log(78, 0.4, 1.1), 0.028), (boom(0.4, 112, 34, 0.9, 5), 0.028), (noise(0.16, 80, 1700, 0.8, 5), 0.028), (lava(0.35, 0.35), 0.08)), 1.6)
    for k in range(1, 5):                                  # logs, a steel chord sliding home, and the mountain grumbles more each time
        d = 0.45 + 0.13 * k
        w[f"c{k}"] = clip(mix(boom(0.45 + 0.09 * k, 88, 28, 0.95, 4), lava(d, 0.5 + 0.12 * k), *[(log([165, 220, 196, 247, 294, 330][i], 0.2, 0.55), 0.065 * i) for i in range(k + 2)], *[(steel(N[j], d, 0.3, -0.16), 0.06) for j in ([1, 3], [1, 3, 5], [2, 4, 6], [1, 3, 5, 7])[k - 1]],
                              *([(sea(0.7, 0.4), 0.3)] if k == 4 else [])), 1.5)
    w["kaboom"] = clip(mix(boom(2.1, 66, 16, 1.3, 1.8), lava(2.0, 1.2), noise(1.8, 50, 1800, 0.9, 2.8), crackle(1.6, 60, 0.5), *[(log(90 + 25 * (i % 4), 0.35, 0.7), 0.11 * i) for i in range(10)], (sea(1.4, 0.6), 0.5)), 2.1)
    return level(w)


@sset(73)
def train():
    chuff = lambda a, f=1.0, d=0.15: mix(lpf(noise(d, 160 * f, 3000 * f, a, 4), 3200), tone(d * 0.8, 112 * f, 60, "sin", a * 0.5, 5))
    joint = lambda a: mix(*[(mix(tone(0.04, 870, 850, "sin", a * 0.6, 7), noise(0.012, 700, 5500, a, 5)), x) for x in (0.0, 0.05)])
    def whis(d, a, up=1.0, f=(392, 494, 587)):             # three pipes and too much steam
        t = T(d)
        g = (1 - 0.07 * np.exp(-t * 18)) * (1 - 0.05 * np.clip((t - d + 0.08) / 0.08, 0, 1)) * up
        y = sum(np.sin(2 * np.pi * np.cumsum(x * g) / SR) + 0.3 * np.sin(4 * np.pi * np.cumsum(x * g) / SR) for x in f) / 3
        return fade((y + noise(d, 700, 3800, 0.45, 0.3)) * a * (0.75 + 0.25 * np.minimum(t / 0.08, 1)), 0.015, 0.05)
    coup = lambda a: mix(bell(0.2, 520, a, ((1, 1), (1.62, .7), (2.7, .5), (4.4, .25))), noise(0.012, 700, 6500, a, 4), boom(0.1, 170, 80, a, 6))      # the buffers meet
    w = {}
    w["move"] = joint(0.15)
    w["rot"] = mix(tone(0.06, 1250, 1150, "tri", 0.2, 5), noise(0.012, 900, 6000, 0.3, 5), (tone(0.05, 700, 640, "tri", 0.24, 6), 0.045))         # the points are set
    w["hold"] = whis(0.2, 0.4, 1.5)
    w["lock"] = mix(coup(0.4), boom(0.12, 145, 62, 0.7, 6))
    w["hard"] = clip(mix(noise(0.02, 1200, 8000, 0.6, 4), (coup(0.9), 0.028), (boom(0.36, 120, 36, 1.1, 5.2), 0.028), (chuff(0.7, 0.9, 0.24), 0.05)), 1.6)
    for k in range(1, 5):                                  # she pulls away: chuffs closing up, the whistle, and all the way at four
        n = 2 + k
        at = [0.16 * (1 - 0.86 ** i) / 0.14 for i in range(n)]
        w[f"c{k}"] = clip(mix(boom(0.4 + 0.06 * k, 96, 34, 0.8, 4.6), *[(chuff(0.9, 1 + 0.07 * i, 0.16), a) for i, a in enumerate(at)], *[(joint(0.2), a + 0.05) for a in at], (whis(0.22 + 0.09 * k, 0.55 + 0.05 * k), 0.06), *([(whis(0.42, 0.6, 1.0), 0.52)] if k == 4 else [])), 1.5)
    w["kaboom"] = clip(mix(boom(1.8, 78, 19, 1.2, 2.1), noise(1.5, 60, 2400, 1.0, 3), (noise(1.5, 2200, 9000, 0.6, 2.2), 0.05), whis(1.3, 0.7, 0.9), *[(coup(0.6), 0.02 + 1.2 * rnd() ** 1.4) for _ in range(9)], *[(chuff(0.7, 1.0), 0.17 * i) for i in range(8)]), 2.0)
    return level(w)


@sset(74)
def candy():
    def jel(f, d, a, dep=0.16, hz=15):                     # it wobbles, and settles
        t = T(d)
        return fade(np.sin(2 * np.pi * np.cumsum(f * (1 + dep * np.exp(-4 * t / d) * np.sin(2 * np.pi * hz * t))) / SR) * np.exp(-3.2 * t / d) * a, 0.002, 0.012)
    sugar = lambda f, d, a: bell(d, f, a, ((1, 1), (2, .4), (4.02, .2), (6.1, .08)))
    rock = lambda a, f=2150: mix(bell(0.035, f, a * 0.6, ((1, 1), (1.62, .6))), noise(0.005, 1500, 9000, a, 3))
    crinkle = lambda d, a: pour(d, 90 * d, lambda: noise(rnd(0.003, 0.008), 2500, 10000, a * rnd(0.3, 1), 2), 0.9)
    pop = lambda f, a: tone(0.05, f, f * 2.3, "sin", a, 3)
    w = {}
    w["move"] = jel(620, 0.05, 0.2, 0.2, 40)
    w["rot"] = mix(jel(440, 0.09, 0.32, 0.25, 24), (rock(0.08), 0.0))
    w["hold"] = mix(crinkle(0.13, 0.4), (pop(520, 0.35), 0.12))                               # out of its wrapper
    w["lock"] = mix(jel(150, 0.24, 0.95, 0.3, 17), noise(0.02, 300, 3000, 0.3, 5), (jel(300, 0.16, 0.2, 0.3, 17), 0.01))
    w["hard"] = clip(mix(rock(0.6), (boom(0.28, 135, 48, 1.0, 6), 0.028), (jel(92, 0.5, 1.0, 0.35, 14), 0.028), (jel(276, 0.36, 0.3, 0.35, 14), 0.028), (rock(0.35, 1700), 0.028)), 1.5)
    for k in range(1, 5):                                  # sweets go pop one after another up the scale, and roll out of the jar
        w[f"c{k}"] = clip(mix(boom(0.36 + 0.05 * k, 104, 42, 0.85, 5), jel(130, 0.34 + 0.08 * k, 0.6, 0.25, 13), *[(pop(MAJ[i] * 0.75, 0.42), 0.055 * i) for i in range(k + 2)], *[(sugar(MAJ[i + 1], 0.34, 0.34), 0.02 + 0.055 * i) for i in range(k + 2)],
                              (pour(0.3 + 0.1 * k, 6 * k, lambda: rock(rnd(0.12, 0.3), rnd(1700, 3200)), 0.9), 0.14), *([(sugar(f, 0.6, 0.2), 0.36) for f in (1047, 1319, 1568, 2093)] if k == 4 else [])), 1.5)
    w["kaboom"] = clip(mix(boom(1.5, 84, 24, 1.2, 2.4), jel(66, 1.4, 1.0, 0.4, 9), noise(0.4, 200, 5000, 0.7, 5), pour(1.7, 110, lambda: rock(rnd(0.15, 0.5), rnd(1400, 3400)), 1.2), *[(pop(rnd(250, 900), 0.45), 0.07 * i + 0.03 * rnd()) for i in range(14)], (crinkle(1.0, 0.5), 0.2)), 1.9)
    return level(w)


@sset(75)
def station():
    latch = lambda a, f=690: mix(*[(mix(bell(0.09, f, a * 0.6, ((1, 1), (1.53, .8), (2.61, .5))), noise(0.008, 900, 6000, a, 4)), x) for x in (0.0, 0.042)])
    psst = lambda d, a: noise(d, 1600, 9500, a, 4)
    def servo(d, f0, f1, a):                               # a motor starts, turns, stops
        t = T(d)
        f = f0 + (f1 - f0) * hump(d, 0.6)
        ph = 2 * np.pi * np.cumsum(f) / SR
        return fade((np.sin(ph) + 0.4 * np.sin(2.01 * ph) + 0.25 * np.sin(5 * ph)) * a * 0.6 * hump(d, 0.4), 0.004, 0.01)
    crate = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (1.42, .8), (2.17, .5), (3.3, .3))), tone(d * 0.6, f * 0.5, f * 0.46, "sin", a * 0.7, 5))
    tone_ = lambda f, d, a: mix(tone(d, f, f, "sin", a, 3), tone(d, f * 1.003, f * 1.003, "sin", a * 0.6, 3), tone(d * 0.6, f * 3, f * 3, "sin", a * 0.1, 5))
    N = [370, 415, 494, 554, 622, 740, 831, 988]
    w = {}
    w["move"] = mix(psst(0.03, 0.2), tone(0.02, 1480, 1480, "sin", 0.05, 4))                   # a thruster, just touched
    w["rot"] = servo(0.11, 260, 520, 0.34)
    w["hold"] = mix(servo(0.13, 300, 440, 0.24), (latch(0.3), 0.12))
    w["lock"] = mix(latch(0.5, 520), boom(0.13, 135, 58, 0.7, 6), crate(233, 0.14, 0.3))
    w["hard"] = clip(mix(psst(0.03, 0.7), (boom(0.42, 108, 32, 1.1, 5), 0.028), (crate(147, 0.45, 0.6), 0.028), (latch(0.6, 560), 0.028), (psst(0.22, 0.3), 0.09)), 1.6)
    for k in range(1, 5):                                  # clamps let go one by one, the hatch breathes out, and they drift
        d = 0.4 + 0.14 * k
        w[f"c{k}"] = clip(echo(mix(boom(0.45 + 0.08 * k, 88, 28, 0.9, 4.2), *[(latch(0.5, 520 + 60 * i), 0.075 * i) for i in range(k)], (psst(d, 0.42), 0.06), *[(tone_(N[(2 * i) % 7 + (i // 4)], d, 0.26), 0.05 + 0.07 * i) for i in range(k + 2)], (servo(d * 0.7, 180, 330 + 60 * k, 0.16), 0.08)), 0.16, 0.24, 2), 1.5)
    w["kaboom"] = clip(echo(mix(boom(1.8, 74, 17, 1.25, 2), noise(1.4, 60, 1900, 0.9, 3.2), psst(1.4, 0.6), *[(crate(90 + 400 * rnd(), 0.7, 0.4), 0.9 * rnd() ** 1.3) for _ in range(12)], *[(mix(tone(0.13, 740, 740, "tri", 0.2, 0.5), (tone(0.13, 554, 554, "tri", 0.2, 0.5), 0.15)), 0.3 * i) for i in range(4)]), 0.19, 0.22, 2), 2.0)
    return level(w)


@sset(76)
def origami():
    fold = lambda a, d=0.05: noise(d, 1500, 8500, a, 3) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * (70 + 60 * rnd()) * T(d))))
    slide = lambda d, a: noise(d, 1100, 5800, a, 0.8) * hump(d, 1.6)
    flap = lambda d, a, hz=11: noise(d, 700, 4500, a, 1) * np.abs(np.sin(np.pi * hz * T(d))) ** 2.5 * hump(d, 0.6)
    koto = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (2.0, .6), (3.0, .35), (4.0, .22), (5.01, .1))), noise(0.005, 900, 5000, a * 0.3, 4))
    block = lambda f, d, a: mix(tone(d, f * 1.06, f, "sin", a, 7), tone(d * 0.4, f * 2.5, f * 2.5, "sin", a * 0.25, 8))
    bowl = lambda f, d, a: bell(d, f, a, ((1, 1), (1.004, .7), (2.71, .3), (5.1, .1)))
    N = [294, 311, 392, 440, 466, 587, 622, 784]
    w = {}
    w["move"] = slide(0.045, 0.2)
    w["rot"] = mix(fold(0.35), (fold(0.3, 0.035), 0.055))
    w["hold"] = mix(slide(0.12, 0.4), (koto(587, 0.22, 0.22), 0.06))
    w["lock"] = mix(block(196, 0.16, 0.9), fold(0.35, 0.04))
    w["hard"] = clip(mix(slide(0.03, 0.8), (block(98, 0.34, 1.1), 0.028), (boom(0.3, 116, 46, 0.7, 6), 0.028), (fold(0.6, 0.07), 0.028), (koto(147, 0.5, 0.3), 0.03)), 1.4)
    for k in range(1, 5):                                  # it opens out flat, crease by crease, and floats off; the koto says how much
        d = 0.42 + 0.16 * k
        w[f"c{k}"] = clip(mix(boom(0.42 + 0.06 * k, 92, 40, 0.7, 5), block(147, 0.3, 0.45), *[(fold(0.5, 0.045), 0.05 * i) for i in range(k + 1)], (flap(d, 0.45, 9 + k), 0.1), *[(koto(N[[0, 2, 3, 5, 6, 7][i]], 0.75, 0.36), 0.03 + 0.085 * i) for i in range(k + 1)], *([(bowl(294, 1.0, 0.22), 0.3)] if k == 4 else [])), 1.35)
    w["kaboom"] = clip(mix(boom(1.8, 74, 22, 1.2, 2.2), block(82, 0.9, 0.7), (bowl(147, 1.9, 0.5), 0.02), (bowl(220, 1.7, 0.25), 0.1), flap(1.7, 1.0, 8), pour(1.2, 26, lambda: fold(rnd(0.3, 0.7)), 1.2), *[(koto(N[7 - i], 0.9, 0.3), 0.07 * i) for i in range(7)]), 1.8)
    return level(w)


@sset(77)
def worms():
    def squish(d, a, f0=26, f1=60):
        t = T(d)
        return lpf(noise(d, 180, 2600, a, 1.5) * (0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * t / d) / SR)), 2000)
    def squirm(d, f0, f1, a):                              # a small body pushes through
        t = T(d)
        f = f0 + (f1 - f0) * hump(d, 1) + 30 * np.sin(2 * np.pi * 13 * t)
        ph = 2 * np.pi * np.cumsum(f) / SR
        return fade(np.tanh(1.6 * (np.sin(ph) + 0.4 * np.sin(2 * ph))) * a * hump(d, 0.6), 0.004, 0.015)
    mud = lambda d, a: lpf(mix(tone(d, 135, 58, "sin", a, 5), noise(d * 0.7, 120, 1400, a * 0.7, 5)), 1500)
    pebble = lambda a: mix(tone(0.03, rnd(1000, 1900), rnd(900, 1700), "sin", a, 7), noise(0.004, 1200, 6000, a * 0.6, 3))
    plop = lambda f, a: tone(0.06, f, f * 2.2, "sin", a, 3)
    def wah(f, d, a):                                      # the plunger opens
        t = T(d)
        fr = f * (1 - 0.05 * np.exp(-t * 20)) * (1 + 0.012 * np.sin(2 * np.pi * 5.5 * t))
        ph = np.cumsum(fr) / SR
        c = 420 + 1000 * hump(d, 1.0)
        return fade(sum(np.sin(2 * np.pi * ph * k) * (0.15 + np.exp(-((f * k - c) / 380) ** 2)) / k ** 0.4 for k in range(1, 13)) * a * 0.5, 0.012, 0.04)
    N = [233, 294, 349, 392, 466, 587, 698, 784]
    w = {}
    w["move"] = mix(squish(0.04, 0.22, 40, 50), plop(420, 0.05)[:int(0.04 * SR)])
    w["rot"] = squirm(0.11, 190, 380, 0.36)
    w["hold"] = mix(squirm(0.14, 170, 300, 0.3), (plop(360, 0.4), 0.13))
    w["lock"] = mix(mud(0.16, 0.9), squish(0.10, 0.6))
    w["hard"] = clip(mix(squish(0.03, 0.8), (mud(0.34, 1.2), 0.028), (boom(0.34, 112, 38, 0.8, 5.5), 0.028), (squish(0.2, 0.9, 40, 22), 0.03), (pour(0.24, 9, lambda: pebble(rnd(0.1, 0.25))), 0.06)), 1.5)
    for k in range(1, 5):                                  # out they come, plop plop, with a rude little fanfare
        w[f"c{k}"] = clip(mix(boom(0.38 + 0.05 * k, 96, 38, 0.8, 5), squish(0.22 + 0.07 * k, 0.8, 18, 46), *[(plop(260 * 1.19 ** i, 0.55), 0.06 * i) for i in range(k + 2)], *[(wah(N[[0, 2, 4, 5, 6][i]], 0.10 if i < k else 0.24 + 0.09 * k, 0.6), 0.03 + 0.095 * i) for i in range(k + 1)],
                              (pour(0.3 + 0.08 * k, 4 * k, lambda: pebble(rnd(0.08, 0.2))), 0.1)), 1.5)
    w["kaboom"] = clip(mix(boom(1.7, 78, 20, 1.2, 2.2), mud(1.0, 1.0), squish(1.4, 1.1, 12, 34), pour(1.7, 46, lambda: pebble(rnd(0.12, 0.35))), *[(plop(rnd(130, 420), 0.5), 0.09 * i + 0.04 * rnd()) for i in range(14)], (wah(233, 0.9, 0.5) * np.linspace(1, 0.5, int(0.9 * SR)), 0.4), (wah(220, 0.8, 0.4), 0.42)), 1.9)
    return level(w)


@sset(78)
def juke():
    REEDS = ((560, 170, 0.8), (1080, 260, 1.0), (2100, 420, 0.4))
    honk = lambda f, d, a: np.tanh(1.8 * (vox(d, f, REEDS, 1.0, 0.012, 0.04, 0.012, 1, -0.05))) * a
    keyb = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (2.0, .55), (3.01, .4), (4.03, .22), (5.05, .16), (6.1, .1))), noise(0.006, 400, 3500, a * 0.4, 4))
    slap = lambda f, a: mix(tone(0.13, f, f * 0.98, "tri", a, 4), (noise(0.014, 1100, 6500, a * 0.7, 5), 0.045))
    snare = lambda a: mix(noise(0.13, 700, 8500, a, 5), tone(0.09, 270, 190, "sin", a * 0.7, 6), (noise(0.08, 900, 6000, a * 0.3, 5), 0.105))
    click = lambda a: mix(noise(0.01, 900, 6500, a, 4), tone(0.03, 420, 330, "tri", a * 0.7, 6))
    N = [294, 349, 370, 440, 523, 587, 698, 880]
    w = {}
    w["move"] = click(0.2)
    w["rot"] = mix(slap(220, 0.4), (click(0.12), 0.0))
    w["hold"] = mix(click(0.4), (mix(noise(0.09, 500, 3500, 0.2, 1), am(tone(0.09, 180, 180, "tri", 0.15, 1), 32, 0.8)), 0.02), (click(0.45), 0.12))         # the arm takes another record
    w["lock"] = mix(slap(110, 0.8), boom(0.12, 140, 60, 0.7, 6), snare(0.2)[:int(0.12 * SR)])
    w["hard"] = clip(mix(click(0.7), (boom(0.32, 128, 42, 1.1, 5.6), 0.028), (snare(0.8), 0.028), (slap(82, 0.7), 0.028), *[(keyb(f, 0.3, 0.16), 0.032) for f in (147, 175, 208)]), 1.6)
    for k in range(1, 5):                                  # a lick on the piano, and the horns land on it with a snare a line
        n = k + 2
        ch = [(294, 370, 440), (294, 370, 523), (392, 494, 587), (440, 554, 659, 784)][k - 1]
        w[f"c{k}"] = clip(mix(boom(0.38 + 0.05 * k, 100, 38, 0.9, 5), *[(snare(0.6), 0.085 * i) for i in range(k)], *[(keyb(N[i + (k > 2)] * 2, 0.26, 0.36), 0.05 * i) for i in range(n)], *[(honk(f, 0.2 + 0.09 * k, 0.32), 0.05 * n) for f in ch], *([(honk(f * 1.06, 0.1, 0.25), 0.05 * n - 0.09) for f in ch] if k >= 3 else [])), 1.55)
    w["kaboom"] = clip(mix(boom(1.7, 82, 20, 1.2, 2.2), noise(1.4, 1800, 9000, 0.6, 2.6), *[(snare(0.8), 0.09 * i) for i in range(8)], *[(honk(f, 1.1, 0.24), 0.05) for f in (147, 220, 294, 370, 523)], *[(keyb(2093 * 0.89 ** i, 0.3, 0.26), 0.3 + 0.045 * i) for i in range(18)]), 2.0)
    return level(w)


@sset(79)
def street():
    spray = lambda d, a: noise(d, 2400, 9500, a, 0.7) * np.minimum(T(d) / 0.012, 1) * (0.92 + 0.08 * np.sin(2 * np.pi * 19 * T(d)))
    ball = lambda a, f=2380: mix(bell(0.03, f * rnd(0.96, 1.04), a, ((1, 1), (1.52, .8), (2.7, .5))), noise(0.003, 2000, 9000, a * 0.6, 3))
    shake = lambda n, a, sp=0.062: mix(*[(ball(a * (1 if i % 2 else 0.7)), sp * i + 0.006 * rnd()) for i in range(n)])
    bk = lambda a, d=0.2: mix(tone(d, 180, 52, "sin", a, 5), noise(0.05, 90, 900, a * 0.5, 5))
    ka = lambda a: mix(noise(0.11, 900, 5000, a, 5), tone(0.05, 280, 190, "sin", a * 0.5, 6))
    def scr(d, f, a, n=2.0):                               # the record under a hand
        t = T(d)
        sp = np.sin(2 * np.pi * n / d * t / 2 + 0.3)
        ph = 2 * np.pi * np.cumsum(f * np.abs(sp)) / SR
        return fade((np.tanh(2 * (np.sin(ph) + 0.7 * np.sin(1.5 * ph) + 0.5 * np.sin(3 * ph))) * 0.6 + noise(d, 1200, 6000, 0.5, 0.5)) * np.abs(sp) ** 0.7 * a, 0.004, 0.012)
    w = {}
    w["move"] = ball(0.15)
    w["rot"] = scr(0.10, 620, 0.34, 2)
    w["hold"] = shake(4, 0.32)
    w["lock"] = mix(bk(0.9, 0.14), spray(0.05, 0.22), ball(0.12))
    w["hard"] = clip(mix(ball(0.6), (bk(1.2, 0.34), 0.028), (boom(0.34, 110, 38, 0.7, 5.5), 0.028), (ka(0.7), 0.028), (spray(0.16, 0.4), 0.05)), 1.6)
    for k in range(1, 5):                                  # sprayed: shhh, longer with each line; boots and cats under it, the record cut in
        d = 0.24 + 0.15 * k
        w[f"c{k}"] = clip(mix(boom(0.4 + 0.06 * k, 96, 34, 0.9, 4.8), (spray(d, 0.42 + 0.04 * k), 0.03), *[((bk(0.8, 0.13) if i % 2 == 0 else ka(0.65)), 0.095 * i) for i in range(k + 1)], (scr(0.14 + 0.07 * k, 440 + 60 * k, 0.45, 1 + k), 0.06), *([(shake(6, 0.3), 0.55)] if k == 4 else [])), 1.55)
    w["kaboom"] = clip(mix(boom(1.8, 82, 18, 1.25, 2.1), noise(1.2, 80, 2600, 0.8, 3.6), spray(1.4, 0.7) * np.linspace(1, 0.2, int(1.4 * SR)), (scr(0.6, 380, 0.7, 6), 0.02), *[((bk(0.8, 0.16) if i % 3 else ka(0.8)), 0.11 * i) for i in range(9)], (shake(14, 0.4, 0.085), 0.4)), 2.0)
    return level(w)


@sset(80)
def library():
    page = lambda d, a: noise(d, 900, 6200, a, 1) * hump(d, 1.0) * (0.7 + 0.3 * np.sin(2 * np.pi * 21 * T(d)))
    book = lambda a, f=112, d=0.16: mix(tone(d, f * 1.3, f * 0.62, "sin", a, 6), lpf(noise(d * 0.6, 130, 1900, a * 0.7, 5), 1800), (noise(0.02, 600, 4000, a * 0.2, 4), 0.01))
    tick = lambda f, a: mix(tone(0.03, f, f, "sin", a, 7), tone(0.02, f * 1.83, f * 1.83, "sin", a * 0.5, 8), noise(0.003, 1200, 7000, a * 0.6, 3))
    def shh(d, a):                                         # and a finger on the lips
        x = noise(d, 1700, 6800, a, 0.4)
        return x * np.minimum(T(d) / 0.05, 1) * hump(d, 0.6)
    pizz = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (2.0, .5), (3.0, .22), (4.0, .1))), noise(0.006, 300, 2500, a * 0.4, 4))
    def bow(f, d, a):
        t = T(d)
        ph = np.cumsum(f * (1 + 0.006 * np.sin(2 * np.pi * 5.5 * t))) / SR
        return fade(sum(np.sin(2 * np.pi * ph * k + k) / k * (1.3 if k in (2, 3, 5) else 1) for k in range(1, 12)) * a * 0.5, 0.05, 0.08)
    N = [294, 349, 392, 440, 523, 587, 698, 784]
    w = {}
    w["move"] = page(0.045, 0.22)
    w["rot"] = page(0.10, 0.42)
    w["hold"] = mix(tick(1320, 0.3), (tick(960, 0.3), 0.14))
    w["lock"] = mix(book(0.9), page(0.05, 0.15))
    w["hard"] = clip(mix(page(0.03, 0.8), (book(1.2, 88, 0.34), 0.028), (boom(0.32, 118, 42, 0.8, 5.8), 0.028), (book(0.5, 140, 0.14), 0.09), (page(0.14, 0.3), 0.07)), 1.5)
    for k in range(1, 5):                                  # books shut one on another, plucked strings; from three lines on it is too loud in here
        w[f"c{k}"] = clip(mix(boom(0.4 + 0.05 * k, 96, 40, 0.7, 5), *[(book(0.75, 130 - 9 * i, 0.15), 0.075 * i) for i in range(k + 1)], (page(0.2 + 0.05 * k, 0.4), 0.02), *[(pizz(N[[0, 2, 3, 5, 6, 7][i]], 0.45, 0.42), 0.03 + 0.065 * i) for i in range(k + 2)],
                              *([(bow(f, 0.36 + 0.06 * k, 0.16), 0.2) for f in (294, 440, 587)] if k >= 2 else []), *([(shh(0.18 + 0.12 * k, 0.34 + 0.05 * (k - 3)), 0.34)] if k >= 3 else [])), 1.45)
    w["kaboom"] = clip(mix(boom(1.7, 78, 21, 1.2, 2.2), noise(0.8, 90, 1800, 0.8, 4), *[(book(0.8, rnd(75, 150), 0.22), 1.1 * rnd() ** 1.4) for _ in range(16)], pour(1.6, 14, lambda: page(rnd(0.08, 0.2), rnd(0.2, 0.5)), 0.8), (shh(0.8, 0.5), 1.0)), 1.9)
    w["kaboom"] = w["kaboom"] - lpf(w["kaboom"], 16)                                         # (nothing under what can be heard)
    return level(w)


@sset(81)
def camp():
    log = lambda f, d, a: mix(tone(d, f * 1.12, f, "sin", a, 7), tone(d * 0.5, f * 2.62, f * 2.6, "sin", a * 0.35, 8), noise(0.014, 300, 3200, a * 0.5, 5))
    spark = lambda a: noise(rnd(0.003, 0.012), 1100, 7500, a, 3)
    fire = lambda d, a, n=60: mix(lpf(noise(d, 120, 1500, a * 0.45, 1.2), 1300) * (0.7 + 0.3 * np.sin(2 * np.pi * 7 * T(d))), pour(d, n * d, lambda: spark(a * rnd(0.3, 1.2)), 0.9))
    string = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (2.0, .7), (3.0, .45), (4.01, .25), (5.02, .15), (6.03, .1))), noise(0.005, 800, 5000, a * 0.3, 3))
    def reed(f, d, a):
        t = T(d)
        fr = f * (1 - 0.04 * np.exp(-t * 18))
        y = sum(np.sin(2 * np.pi * np.cumsum(fr * g) / SR * k) / k ** 0.8 * np.exp(-((f * k - 1500) / 1300) ** 2) for k in range(1, 12) for g in (0.998, 1.003))
        return fade(y * a * 0.45 * (1 - 0.25 * (0.5 + 0.5 * np.sin(2 * np.pi * 5 * t))), 0.025, 0.05)
    N = [330, 392, 440, 494, 587, 659, 784, 880]
    w = {}
    w["move"] = mix(tone(0.03, 520, 470, "sin", 0.15, 6), noise(0.012, 700, 4500, 0.16, 5))        # a twig
    w["rot"] = mix(log(330, 0.07, 0.35), (spark(0.2), 0.03), (spark(0.15), 0.055))
    w["hold"] = mix(string(494, 0.2, 0.28), (string(659, 0.22, 0.28), 0.075))
    w["lock"] = mix(log(170, 0.15, 0.9), fire(0.10, 0.3, 40))
    w["hard"] = clip(mix(log(620, 0.03, 0.6), (log(92, 0.32, 1.1), 0.028), (boom(0.36, 112, 38, 0.8, 5.4), 0.028), (log(205, 0.14, 0.5), 0.07), (fire(0.4, 0.8, 70), 0.04)), 1.5)
    for k in range(1, 5):                                  # sparks go up, the guitar is strummed, the mouth organ joins from two lines on
        d = 0.36 + 0.13 * k
        w[f"c{k}"] = clip(mix(boom(0.42 + 0.06 * k, 94, 35, 0.8, 4.8), log(150, 0.2, 0.5), fire(d, 0.9, 40 + 24 * k), *[(string(N[i] * (1 if i < 4 else 1), 0.6, 0.34), 0.03 + (0.06 - 0.008 * k) * i) for i in range(k + 3)], *([(reed(f, 0.2 + 0.1 * k, 0.32), 0.16) for f in ((494, 587) if k == 2 else (587, 740) if k == 3 else (659, 784, 988))] if k >= 2 else [])), 1.5)
    w["kaboom"] = clip(mix(boom(1.8, 78, 19, 1.2, 2.1), noise(1.3, 70, 1700, 0.9, 3.4), fire(1.9, 1.2, 90), *[(log(110 + 200 * rnd(), 0.25, 0.7), 1.2 * rnd() ** 1.4) for _ in range(12)], (string(82, 1.2, 0.5), 0.03)), 1.95)
    return level(w)


@sset(82)
def globe():
    def comb(f, d, a):                                     # one tooth of the comb, the spring a little tired
        t = T(d)
        fr = f * (1 + 0.003 * np.sin(2 * np.pi * 3.1 * t + f))
        ph = 2 * np.pi * np.cumsum(fr) / SR
        return fade((np.sin(ph) + 0.3 * np.sin(2.005 * ph) * np.exp(-4 * t) + 0.22 * np.sin(6.27 * ph) * np.exp(-14 * t)) * np.exp(-4.2 * t / d) * a, 0.001, 0.02)
    glass = lambda f, d, a: bell(d, f, a, ((1, 1), (2.32, .5), (4.25, .3), (6.63, .14)))
    gear = lambda a: mix(noise(0.006, 1800, 7000, a, 4), tone(0.025, 1730, 1700, "sin", a * 0.4, 8))
    glit = lambda d, a: pour(d, 70 * d, lambda: tone(rnd(0.03, 0.08), rnd(3200, 6800), rnd(3000, 6500), "sin", a * rnd(0.15, 0.6), 5), 0.8)
    snow = lambda d, a: lpf(noise(d, 160, 1700, a, 4), 1600)
    def whirl(d, a):                                       # the water goes round
        t = T(d)
        return lpf(noise(d, 250, 2200, a, 0.8), 2100) * (0.55 + 0.45 * np.sin(2 * np.pi * np.cumsum(9 - 6 * t / d) / SR)) * hump(d, 0.7)
    N = [587, 698, 784, 880, 1047, 1175, 1397, 1568]
    w = {}
    w["move"] = glass(1760, 0.045, 0.14)
    w["rot"] = mix(gear(0.34), (gear(0.28), 0.05))                                              # a notch of the key
    w["hold"] = mix(whirl(0.14, 0.4), (comb(1175, 0.2, 0.18), 0.04))
    w["lock"] = mix(snow(0.13, 0.7), tone(0.13, 165, 88, "sin", 0.8, 6), glass(932, 0.12, 0.14))
    w["hard"] = clip(mix(glass(1245, 0.03, 0.4), (snow(0.28, 0.9), 0.028), (boom(0.34, 118, 44, 1.0, 5.6), 0.028), (glass(466, 0.4, 0.3), 0.028), (glit(0.3, 0.4), 0.05)), 1.45)
    for k in range(1, 5):                                  # shaken: the water swirls, the box plays a turn, everything glitters
        d = 0.42 + 0.16 * k
        w[f"c{k}"] = clip(mix(boom(0.4 + 0.06 * k, 94, 40, 0.8, 5), snow(0.18, 0.6), (whirl(d, 0.42 + 0.06 * k), 0.0), *[(comb(N[[0, 2, 4, 5, 7, 6, 7][i]], 0.7, 0.36), 0.03 + 0.07 * i) for i in range(k + 2)], (glit(d + 0.2, 0.35 + 0.08 * k), 0.08), *([(comb(N[7] * 1.5, 0.8, 0.2), 0.46)] if k == 4 else [])), 1.4)
    w["kaboom"] = clip(mix(boom(1.6, 80, 23, 1.2, 2.3), noise(0.5, 900, 9000, 0.8, 5), *[(glass(rnd(700, 3200), rnd(0.15, 0.5), 0.4), 0.8 * rnd() ** 1.5) for _ in range(22)], (whirl(1.6, 0.9), 0.05), (glit(1.6, 0.7), 0.1), *[(comb(N[7 - i], 0.6, 0.2), 0.45 + (0.09 + 0.012 * i) * i) for i in range(8)]), 1.85)
    return level(w)


@sset(83)
def egypt():
    def stone(d, a, f=150):                                # a slab is pushed
        t = T(d)
        return lpf(noise(d, 60, 900, a, 0.8) * (0.55 + 0.45 * np.sin(2 * np.pi * 34 * t + 3 * np.sin(2 * np.pi * 7 * t))) + np.sin(2 * np.pi * f * t) * 0.06 * a, 1100) * hump(d, 0.5)
    thud = lambda f, d, a: mix(tone(d, f * 1.5, f, "sin", a, 5), lpf(noise(d * 0.5, 90, 1500, a * 0.6, 5), 1400))
    gold = lambda f, d, a: bell(d, f, a, ((1, 1), (2.41, .5), (3.98, .32), (5.63, .2), (7.2, .1)))
    sist = lambda a: mix(*[(mix(noise(0.03, 3200, 9000, a * 0.6, 4), bell(0.05, 3470, a * 0.3, ((1, 1), (1.29, .8), (1.77, .6)))), 0.035 * i) for i in range(3)])
    sand = lambda d, a: noise(d, 1400, 6500, a, 2.4) * (0.8 + 0.2 * np.sin(2 * np.pi * 31 * T(d)))
    pri = lambda f, d, a: vox(d, f, OH, a, 0.05, 0.12, 0.004, 3)
    N = [294, 311, 370, 392, 440, 466, 587, 740]
    w = {}
    w["move"] = sand(0.04, 0.2)
    w["rot"] = mix(stone(0.09, 0.7, 180), (tone(0.02, 640, 520, "sin", 0.12, 7), 0.0))
    w["hold"] = mix(sist(0.4), (gold(784, 0.16, 0.12), 0.05))
    w["lock"] = mix(thud(84, 0.18, 0.95), sand(0.08, 0.3), gold(587, 0.1, 0.08))
    w["hard"] = clip(mix(sand(0.03, 0.7), (thud(56, 0.42, 1.2), 0.028), (boom(0.36, 104, 34, 0.8, 5.2), 0.028), (stone(0.2, 0.7), 0.06), (sand(0.3, 0.25), 0.1)), 1.5)
    for k in range(1, 5):                                  # the seal gives, gold rings behind it, and from two lines the priests answer
        d = 0.42 + 0.15 * k
        w[f"c{k}"] = clip(echo(mix(boom(0.44 + 0.07 * k, 90, 31, 0.9, 4.6), thud(78, 0.22, 0.6), stone(0.22 + 0.08 * k, 0.8), *[(gold(N[[0, 2, 4, 6, 7, 5, 7][i]] * 2, 0.6, 0.26), 0.04 + 0.07 * i) for i in range(k + 2)], *([(pri(f, d, 0.4), 0.1) for f in ((147, 220), (147, 220, 294), (147, 185, 220, 294))[k - 2]] if k >= 2 else []), *[(sist(0.24), 0.14 * i) for i in range(k)]), 0.15, 0.2, 2), 1.45)
    w["kaboom"] = clip(echo(mix(boom(1.8, 72, 18, 1.25, 2), stone(1.6, 1.3, 90), *[(thud(rnd(48, 110), rnd(0.2, 0.4), 0.7), 1.1 * rnd() ** 1.4) for _ in range(11)], (sand(1.7, 0.6), 0.1), *[(pri(f, 1.3, 0.4), 0.05) for f in (73, 110, 156)], *[(gold(rnd(900, 2600), 0.4, 0.16), 0.2 + 1.0 * rnd()) for _ in range(9)]), 0.21, 0.2, 2), 1.95)
    return level(w)


@sset(84)
def dig():
    sweep_ = lambda d, a: noise(d, 1300, 7000, a, 1) * hump(d, 1.2) * (0.72 + 0.28 * np.sin(2 * np.pi * 58 * T(d)))
    rib = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (2.71, .32), (5.15, .16))) * np.exp(-3 * T(d) / d), noise(0.006, 700, 4500, a * 0.4, 4))
    clack = lambda a, f=760: mix(tone(0.05, f, f * 0.98, "sin", a, 7), tone(0.035, f * 1.83, f * 1.8, "sin", a * 0.5, 8), noise(0.008, 600, 4500, a * 0.6, 4))
    tink = lambda a: mix(bell(0.07, 2280, a * 0.6, ((1, 1), (1.51, .7), (2.43, .4))), noise(0.004, 1800, 8000, a, 3))
    dirt = lambda d, a: lpf(noise(d, 130, 2200, a, 4.5), 2000)
    clods = lambda d, n, a: pour(d, n, lambda: dirt(rnd(0.02, 0.06), a * rnd(0.3, 1)), 1.0)
    def roar(d, f, a):                                     # a small one, pleased with itself
        t = T(d)
        fr = f * (0.75 + 0.5 * hump(d, 0.8)) * (1 + 0.03 * np.sin(2 * np.pi * 27 * t))
        ph = np.cumsum(fr) / SR
        y = sum(np.sin(2 * np.pi * ph * k) / k ** 0.6 * np.exp(-((fr * k - 700) / 520) ** 2) for k in range(1, 12))
        return fade(np.tanh(1.5 * (y + noise(d, 200, 2200, 0.35, 0.5))) * a * hump(d, 0.5), 0.02, 0.05)
    N = [294, 330, 392, 440, 494, 587, 659, 784]
    w = {}
    w["move"] = sweep_(0.045, 0.24)
    w["rot"] = mix(clack(0.35, 690), (sweep_(0.06, 0.12), 0.02))
    w["hold"] = mix(tink(0.32), (tink(0.36), 0.085))
    w["lock"] = mix(dirt(0.12, 0.7), tone(0.15, 155, 78, "sin", 0.85, 6), clack(0.18, 520))
    w["hard"] = clip(mix(tink(0.6), (dirt(0.26, 1.0), 0.028), (boom(0.34, 124, 42, 1.0, 5.6), 0.028), (clack(0.4, 430), 0.03), (clods(0.3, 8, 0.4), 0.07)), 1.5)
    for k in range(1, 5):                                  # brushed clean, and the ribs ring one after another, up the back; at four it says thank you
        w[f"c{k}"] = clip(mix(boom(0.36 + 0.05 * k, 102, 42, 0.8, 5), sweep_(0.18 + 0.05 * k, 0.55), *[(rib(N[i % 8] * (2 if i < 4 else 2), 0.32, 0.5), 0.05 + 0.052 * i) for i in range(k + 3)], (clods(0.3 + 0.08 * k, 5 * k, 0.4), 0.03), *[(clack(0.4, 600 + 110 * i), 0.09 * i) for i in range(k)], *([(roar(0.42, 210, 0.55), 0.42)] if k == 4 else [])), 1.5)
    w["kaboom"] = clip(mix(boom(1.7, 82, 21, 1.25, 2.2), dirt(0.9, 1.1), clods(1.7, 46, 0.6), *[(clack(rnd(0.3, 0.7), rnd(380, 1100)), 1.2 * rnd() ** 1.3) for _ in range(24)], (roar(1.0, 120, 0.9), 0.12)), 1.95)
    return level(w)


@sset(85)
def traffic():
    HORN = ((520, 260, 0.9), (1150, 420, 1.0), (2300, 600, 0.5))
    def honk(f, d, a, two=1.26):                           # two notes, as they come from the works
        t = T(d)
        y = sum(np.sign(np.sin(2 * np.pi * f * m * t)) * 0.4 + np.sin(2 * np.pi * f * m * t) * 0.6 for m in (1, two))
        y = lpf(np.tanh(1.4 * y), 2600)
        return fade((y - lpf(y, 200)) * a * 0.75, 0.007, 0.03)
    tick = lambda a, f=1240: mix(noise(0.005, 1100, 6000, a, 4), tone(0.022, f, f, "sin", a * 0.6, 7))
    door = lambda a, f=62: mix(tone(0.17, f * 2, f, "sin", a, 5.5), lpf(noise(0.08, 160, 2200, a * 0.7, 5), 2100), (noise(0.02, 600, 4000, a * 0.3, 4), 0.02))
    skid = lambda d, f, a: np.tanh(2 * mix(tone(d, f * 1.2, f, "sin", 1, 0.2), tone(d, f * 1.6, f * 1.33, "sin", 0.6, 0.2))) * am(np.ones(int(d * SR)), 47, 0.4) * hump(d, 0.7) * a * 0.5
    def motor(d, f0, f1, a):                               # and off
        t = T(d)
        f = f0 + (f1 - f0) * (t / d) ** 1.3
        ph = 2 * np.pi * np.cumsum(f) / SR
        return fade(lpf(np.tanh(2 * (np.sin(ph) + 0.6 * np.sin(2 * ph + 1) + 0.35 * np.sin(0.5 * ph) + 0.3 * np.sin(3 * ph))), 1500) * a * 0.6 * hump(d, 0.5), 0.01, 0.04)
    F = [349, 392, 440, 523]
    w = {}
    w["move"] = tick(0.18)
    w["rot"] = mix(tick(0.34), (tick(0.34, 890), 0.055))
    w["hold"] = mix(tick(0.3, 700), (honk(587, 0.06, 0.3), 0.03), (honk(587, 0.07, 0.3), 0.115))        # excuse me
    w["lock"] = mix(door(0.95), tick(0.15, 1500))
    w["hard"] = clip(mix(skid(0.03, 1500, 0.6), (door(1.2, 48), 0.028), (boom(0.34, 116, 38, 0.9, 5.4), 0.028), (noise(0.14, 400, 3800, 0.6, 5), 0.028), (bell(0.16, 940, 0.16, ((1, 1), (1.47, .7), (2.6, .4))), 0.04)), 1.6)
    for k in range(1, 5):                                  # one honks, two honk, they all honk; and drive off
        d = 0.36 + 0.13 * k
        w[f"c{k}"] = clip(mix(boom(0.38 + 0.05 * k, 98, 38, 0.8, 5), door(0.4, 70), *[(honk(F[i % 4], 0.10 if i < k - 1 else 0.17 + 0.05 * k, 0.72 - 0.05 * k), 0.02 + 0.125 * i) for i in range(k)], *([(honk(F[0], 0.2, 0.25), 0.395), (honk(F[1], 0.2, 0.2), 0.395)] if k == 4 else []), (motor(d, 70, 150 + 40 * k, 0.34), 0.06)), 1.5)
    w["kaboom"] = clip(mix(boom(1.8, 80, 18, 1.25, 2.1), noise(1.0, 90, 3500, 0.9, 4), *[(door(0.7, rnd(44, 90)), 1.0 * rnd() ** 1.3) for _ in range(10)], (skid(0.5, 1100, 0.5), 0.0), *[(bell(rnd(0.2, 0.5), rnd(400, 1500), 0.3, ((1, 1), (1.47, .7), (2.6, .4))), 0.9 * rnd() ** 1.2) for _ in range(12)], (honk(330, 1.1, 0.4, 1.19) * np.linspace(1, 0.4, int(1.1 * SR)), 0.35), (motor(0.7, 90, 40, 0.5), 0.5)), 2.0)
    return level(w)


@sset(88)
def mayan():
    jade = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (2.57, .42), (4.9, .26), (7.7, .1))), noise(0.004, 1500, 8000, a * 0.4, 3))
    wood = lambda f, d, a: mix(tone(d, f * 1.12, f, "sin", a, 6), tone(d * 0.5, f * 2.55, f * 2.52, "sin", a * 0.4, 8), noise(0.008, 400, 3000, a * 0.4, 4))
    turtle = lambda a: mix(tone(0.035, 1020, 1000, "sin", a, 6), tone(0.02, 2210, 2200, "sin", a * 0.5, 7), noise(0.004, 1200, 6000, a * 0.6, 3))
    stone = lambda d, a: lpf(noise(d, 90, 1800, a, 4.5), 1700)
    rain = lambda d, a: pour(d, 130 * d, lambda: noise(rnd(0.002, 0.006), 2200, 8500, a * rnd(0.2, 0.8), 3), 0.8)
    def clay(f, d, a):                                     # two holes, one breath
        t = T(d)
        fr = f * (1 - 0.06 * np.exp(-t * 24))
        y = np.sin(2 * np.pi * np.cumsum(fr) / SR) + 0.4 * np.sin(2 * np.pi * np.cumsum(fr * 1.006) / SR) + 0.12 * np.sin(4 * np.pi * np.cumsum(fr) / SR)
        return fade((y + noise(d, f, f * 3, 0.16, 0.5)) * a * 0.7, 0.02, 0.05)
    def shell(f, d, a):                                    # the conch
        t = T(d)
        ph = 2 * np.pi * np.cumsum(f * (1 - 0.1 * np.exp(-t * 9))) / SR
        return fade((np.sin(ph) + 0.55 * np.sin(2 * ph) + 0.3 * np.sin(3 * ph) + 0.12 * np.sin(4 * ph)) * a * 0.6 * hump(d, 0.4), 0.04, 0.08)
    N = [587, 698, 784, 880, 1047, 1175, 1397, 1568]
    w = {}
    w["move"] = turtle(0.16)
    w["rot"] = mix(jade(1175, 0.11, 0.3), turtle(0.12))
    w["hold"] = mix(rain(0.16, 0.6), (clay(1175, 0.12, 0.16), 0.03))
    w["lock"] = mix(wood(124, 0.18, 0.95), stone(0.08, 0.45), jade(784, 0.12, 0.1))
    w["hard"] = clip(mix(turtle(0.6), (wood(74, 0.4, 1.2), 0.028), (boom(0.34, 118, 44, 0.8, 5.4), 0.028), (stone(0.2, 0.8), 0.028), (jade(587, 0.3, 0.2), 0.03)), 1.5)
    for k in range(1, 5):                                  # up the steps: jade a step a line, the trunk under it, the flutes; the shell at four
        w[f"c{k}"] = clip(mix(boom(0.4 + 0.06 * k, 94, 40, 0.8, 4.8), *[(wood(196 * 1.12 ** i, 0.2, 0.55), 0.075 * i) for i in range(k + 1)], *[(jade(N[i], 0.55, 0.36), 0.03 + 0.06 * i) for i in range(k + 2)], (stone(0.25, 0.4), 0.0), *([(clay(f, 0.16 + 0.08 * k, 0.28), 0.18) for f in (587, 880)] if k >= 2 else []), (rain(0.4 + 0.1 * k, 0.35), 0.12), *([(shell(196, 0.75, 0.5), 0.3), (shell(294, 0.7, 0.3), 0.33)] if k == 4 else [])), 1.45)
    w["kaboom"] = clip(mix(boom(1.8, 74, 19, 1.25, 2.1), stone(1.3, 1.1), *[(wood(rnd(58, 170), 0.3, 0.8), 0.085 * i + 0.02 * rnd()) for i in range(12)], *[(jade(rnd(600, 1900), 0.4, 0.2), 0.9 * rnd()) for _ in range(9)], (rain(1.7, 0.6), 0.1), (shell(98, 1.3, 0.7), 0.1)), 1.95)
    return level(w)


@sset(89)
def beer():
    clink = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (1.46, .9), (2.31, .7), (3.27, .4), (4.4, .25))), noise(0.006, 900, 7000, a * 0.6, 4))
    thump = lambda a, f=96: mix(tone(0.17, f * 1.7, f, "sin", a, 6), tone(0.06, 385, 370, "sin", a * 0.35, 7), lpf(noise(0.04, 200, 2600, a * 0.6, 5), 2400))
    foam = lambda d, a: noise(d, 2300, 8500, a, 1.2) * hump(d, 0.6) * (0.85 + 0.15 * np.sin(2 * np.pi * 27 * T(d)))
    glug = lambda f, a: tone(0.055, f, f * 1.7, "sin", a, 3)
    def brass(f, d, a, br=2.2):
        t = T(d)
        ph = np.cumsum(f * (1 - 0.05 * np.exp(-t * 30))) / SR
        b = br * (0.6 + 0.9 * np.exp(-t * 9))
        return fade(sum(np.sin(2 * np.pi * ph * k) * np.exp(-((k - 1) / b) ** 2) for k in range(1, 9)) * a * 0.6, 0.014, 0.05)
    def box(f, d, a):                                      # squeezed
        t = T(d)
        return fade(sum(np.sin(2 * np.pi * f * m * k * t + k) / k for k in range(1, 9) for m in (1, 1.0075)) * a * 0.3, 0.02, 0.05)
    N = [349, 440, 523, 698, 880, 1047]
    w = {}
    w["move"] = mix(glug(520, 0.16)[:int(0.04 * SR)], noise(0.01, 700, 4000, 0.1, 5))
    w["rot"] = clink(1280, 0.09, 0.22)
    w["hold"] = mix(*[(glug(300 + 45 * i, 0.4), 0.05 * i) for i in range(3)])
    w["lock"] = mix(thump(0.95), clink(1420, 0.12, 0.12))
    w["hard"] = clip(mix(noise(0.02, 700, 5000, 0.6, 4), (thump(1.25, 60), 0.028), (boom(0.32, 118, 42, 0.8, 5.6), 0.028), (clink(1050, 0.28, 0.3), 0.03), (clink(1390, 0.22, 0.2), 0.05), (foam(0.24, 0.3), 0.08)), 1.5)
    for k in range(1, 5):                                  # prost: a round of steins, oom and pah, foam over the edge
        d = 0.4 + 0.13 * k
        pah = [(349, 440), (349, 440, 523), (349, 440, 587), (349, 440, 523, 698)][k - 1]
        w[f"c{k}"] = clip(mix(boom(0.38 + 0.05 * k, 98, 40, 0.8, 5), *[(clink(1180 * 1.13 ** i, 0.4, 0.4), 0.055 * i) for i in range(k + 1)], (brass(87, 0.16 + 0.02 * k, 0.7), 0.02), *[(brass(f, 0.14 + 0.09 * k, 0.24, 2.6), 0.17) for f in pah], *[(box(f, 0.14 + 0.09 * k, 0.24), 0.17) for f in pah], (foam(d, 0.4), 0.1)), 1.5)
    w["kaboom"] = clip(mix(boom(1.7, 82, 21, 1.25, 2.2), noise(0.5, 200, 5000, 0.8, 5), *[(clink(rnd(700, 2600), rnd(0.15, 0.45), 0.4), 1.0 * rnd() ** 1.4) for _ in range(24)], *[(thump(0.7, rnd(60, 120)), 0.12 * i) for i in range(7)], (foam(1.6, 0.8), 0.15), (brass(87, 0.8, 0.6) * np.linspace(1, 0.5, int(0.8 * SR)), 0.1), (brass(82, 0.7, 0.4), 0.12)), 1.95)
    return level(w)


@sset(92)
def xray():
    gc = lambda a: mix(noise(0.0035, 1500, 8000, a, 3), tone(0.008, 2350, 2300, "sin", a * 0.5, 6))
    rollg = lambda d, n, a: pour(d, n, lambda: gc(a * rnd(0.4, 1)), 0.8)
    bone = lambda f, d, a: mix(bell(d, f, a, ((1, 1), (2.02, .12), (3.41, .42), (6.8, .16))) * np.exp(-1.5 * T(d) / d), noise(0.005, 700, 5000, a * 0.35, 4))
    def hum(d, a, f=98):                                   # the tube, under load
        t = T(d)
        return fade(np.tanh(1.6 * (np.sin(2 * np.pi * f * t) + 0.45 * np.sin(4 * np.pi * f * t) + 0.35 * np.sin(6 * np.pi * f * t) + 0.12 * np.sin(14 * np.pi * f * t))) * a * hump(d, 0.4), 0.01, 0.03)
    relay = lambda a: mix(noise(0.012, 700, 5500, a, 4), tone(0.05, 310, 240, "sin", a * 0.7, 6), (noise(0.01, 900, 6500, a * 0.7, 4), 0.045))
    glow = lambda f, d, a: mix(tone(d, f, f, "sin", a, 2.6), tone(d, f * 1.004, f * 1.004, "sin", a * 0.5, 2.6), tone(d * 0.5, f * 3, f * 3, "sin", a * 0.12, 5))
    plate = lambda d, a: bell(d, 196, a, ((1, 1), (1.71, .8), (2.6, .6), (3.9, .4))) * am(np.ones(int(d * SR)), 23, 0.5)
    N = [466, 587, 698, 784, 932, 1175, 1397, 1568]
    w = {}
    w["move"] = mix(gc(0.2), tone(0.028, 1175, 1150, "sin", 0.07, 5))
    w["rot"] = mix(gc(0.3), (gc(0.4), 0.03), (hum(0.07, 0.16, 196), 0.0))
    w["hold"] = mix(relay(0.42), (glow(880, 0.12, 0.12), 0.05))
    w["lock"] = mix(relay(0.4), tone(0.16, 132, 58, "sin", 0.95, 6), bone(466, 0.1, 0.12))
    w["hard"] = clip(mix(gc(0.7), (boom(0.4, 104, 34, 1.15, 5.2), 0.028), (relay(0.8), 0.028), (plate(0.32, 0.45), 0.03), (hum(0.2, 0.3), 0.04)), 1.55)
    for k in range(1, 5):                                  # exposed: the hum comes up, the shutter falls, bones light up along the back, the counter goes wild
        d = 0.4 + 0.15 * k
        w[f"c{k}"] = clip(mix(boom(0.42 + 0.07 * k, 88, 32, 0.9, 4.6), relay(0.55), (hum(d, 0.2), 0.02), *[(bone(N[[0, 2, 4, 5, 6, 7][i]], 0.45, 0.6), 0.04 + 0.066 * i) for i in range(k + 2)], (rollg(d, 9 * k, 0.4), 0.05), *[(glow(f, d, 0.14 + 0.02 * k), 0.1) for f in (466, 698, 1175)[:max(1, k - 1)]]), 1.5)
    w["kaboom"] = clip(mix(boom(1.8, 74, 18, 1.25, 2.1), noise(0.7, 120, 5000, 0.8, 5), (hum(1.3, 0.9, 49), 0.0), rollg(1.8, 120, 0.7), *[(bone(rnd(300, 1500), 0.3, 0.4), 1.0 * rnd() ** 1.4) for _ in range(18)], (plate(0.9, 0.5), 0.05), (tone(1.0, 1400, 90, "sin", 0.22, 2), 0.1)), 1.95)
    return level(w)


@sset(93)
def wire():
    sq = lambda f, d, a, k=3: lpf(tone(d, f, f, "sq", a, k), 5200)
    pen = lambda a, up=False: mix(noise(0.012, 900, 6000, a, 4), tone(0.035, 520 if not up else 420, 240 if not up else 900, "sin", a * 0.8, 5))
    def step(f0, f1, d, a, n=9):                           # the motor goes there in steps, each with its own note
        k = np.minimum((T(d) / d * n).astype(int), n - 1)
        f = f0 * (f1 / f0) ** (k / max(1, n - 1))
        ph = np.cumsum(f) / SR
        x = np.where(ph % 1 < 0.28, 1.0, -0.39) * (0.65 + 0.35 * np.exp(-((T(d) * n / d) % 1) * 4))
        return fade(lpf(x, 4200) * a * 0.6, 0.002, 0.008)
    def beam(f0, f1, d, a):                                # and the beam goes there at once
        t = T(d)
        f = f0 * (f1 / f0) ** (t / d)
        ph = 2 * np.pi * np.cumsum(f) / SR
        return fade(np.sin(ph + 1.6 * np.exp(-5 * t / d) * np.sin(2 * ph)) * a * np.exp(-2 * t / d), 0.002, 0.02)
    crt = lambda a: mix(noise(0.03, 700, 6500, a, 5), (noise(0.02, 700, 6500, a * 0.5, 5), 0.018), tone(0.09, 160, 60, "sin", a, 5))
    N = [440, 523, 587, 659, 784, 880, 1047, 1175]
    w = {}
    w["move"] = sq(880, 0.022, 0.12, 2)
    w["rot"] = step(330, 660, 0.08, 0.32, 3)
    w["hold"] = mix(pen(0.4, True), (step(440, 294, 0.07, 0.16, 3), 0.04), (pen(0.45), 0.13))
    w["lock"] = mix(pen(0.6), boom(0.14, 150, 60, 0.85, 6), sq(147, 0.07, 0.3))
    w["hard"] = clip(mix(beam(2400, 900, 0.03, 0.5), (tone(0.36, 240, 40, "sin", 1.2, 5), 0.028), (sq(73, 0.24, 0.5, 4), 0.028), (pen(0.7), 0.028), (noise(0.09, 800, 6000, 0.45, 5), 0.028)), 1.55)
    for k in range(1, 5):                                  # plotted: a run of steps a line, corner to corner, a beep at every corner
        n = k + 2
        w[f"c{k}"] = clip(mix(tone(0.4 + 0.06 * k, 130, 38, "sin", 1.0, 5), pen(0.45), (step(196, 392 * (1 + 0.5 * k), 0.12 + 0.085 * k, 0.42, 5 + 4 * k), 0.02), *[(sq(N[(2 * i) % 7 + i // 4], 0.09, 0.3, 2), 0.03 + 0.07 * i) for i in range(n)], *[(beam(N[i], N[i], 0.4, 0.2), 0.03 + 0.07 * i) for i in range(n)], (pen(0.4, True), 0.05 + 0.07 * n), *([(beam(f, f, 0.5, 0.24), 0.05 + 0.07 * n) for f in (587, 880, 1175)] if k == 4 else [])), 1.5)
    w["kaboom"] = clip(mix(tone(1.7, 150, 20, "sin", 1.3, 2.1), crt(1.0), noise(1.1, 150, 5000, 0.8, 4), step(1760, 55, 1.1, 0.6, 30), *[(sq(rnd(200, 1700), 0.05, 0.3), 1.2 * rnd() ** 1.2) for _ in range(20)], *[(pen(0.5, i % 2 > 0), 0.1 * i) for i in range(10)], (beam(2900, 60, 1.0, 0.35), 0.4)), 2.0)
    return level(w)
