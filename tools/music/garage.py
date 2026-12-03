"""GARAGE: the grunge arrangement as it has always been (guitars, bass, drums, melody, and its
three added parts). Everything is circular (notes wrap round the loop's end, filters are FFTs)."""

from __future__ import annotations

import itertools

import numpy as np

from . import synth as S_
from .songs import SR, bass_note

STEMS = ["base", "bass2", "gtr2", "lead"]


# the added parts' figures, a bar of sixteenths. Bass: r root (an octave under the bass),
# o its octave, f the chord's last tone (the fifth), a the step of the scale into the next bar's
# root. Guitar: x a stab, m a muted chug.
PATTERNS = {
    ("korobeiniki", "bass2"): ["r.rrorrfr.rrofaa", "r.rrr.orf.rrorra"],
    ("korobeiniki", "gtr2"): ["..x.m.x...xmm.x.", "..x.m.x..x.xm.xx"],
}

DEFAULT = {
    (44, "bass2"): ["r.rrorrfr.rrofaa", "r.rrr.orf.rrorra"], (34, "bass2"): ["r.rrf.o.rrfa", "r.orr.f.r.oa"], (68, "bass2"): ["r.rrorr.rfoa", "r.rorrr.rofa"],
    (44, "gtr2"): ["..x.m.x...xmm.x.", "x..xmmx.x..xmmxx"], (34, "gtr2"): ["..x.m.x.m.x.", "x..xm.x..xmx"], (68, "gtr2"): ["x.xm..x.xm..", "x.mx.xx.mx.x"],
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
    return S_.irfft(S_.rfft(x) * curve(len(x), pts), len(x))


def drive(x, g, bias=0.12, os=4):
    """tanh, oversampled (FFT, circular) so its harmonics don't fold back."""
    n = len(x)
    X = S_.rfft(x)
    Y = np.zeros(n * os // 2 + 1, complex)
    Y[:len(X)] = X
    up = S_.irfft(Y, n * os) * os
    up = np.tanh(up * g + bias) - np.tanh(bias)
    D_ = S_.rfft(up)[:n // 2 + 1] / os
    D_[0] = 0
    return S_.irfft(D_, n)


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
        out.append(S_.irfft(S_.rfft(x) * S_.rfft(hb) * curve(n, [(20, -40), (180, -8), (400, 0), (bright, 0), (bright * 2, -14), (24000, -40)]), n))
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
    for p in range(s.passes):
        for b in range(len(s.roots)):
            yield p, b, (p * len(s.roots) + b) * s.bar8 * s.e8


def harmony_at(s, bar, frac):
    """(chord, scale, low chord) at a fraction of a bar."""
    return s.harmony(bar, frac)


def root_at(s, bar, frac):
    """The riff's root there: the bar's own, or the half bar's."""
    return s.roots[bar] if len(s.bars[bar]) == 1 or s.harmony(bar, frac)[2][0] == s.roots[bar] % 12 else bass_note(s.harmony(bar, frac)[2][0])


def base_stem(s, rng):
    if s.sections:
        return base_sections(s, rng)
    n, e8 = s.n, s.e8
    nb = len(s.roots)
    intro = min(4, nb // 2) if s.passes > 1 else 0
    lead, lead2, bass, kick, snr, hat, crash = (np.zeros(n) for _ in range(7))
    gl, gr = np.zeros(n), np.zeros(n)
    for p in range(s.passes):
        t8 = 0
        for m, ln in s.mel:
            if m:
                at = int(round((p * nb * s.bar8 + t8) * e8))
                add(lead, at, ring(m, int(ln * e8), 0.0025, 0.92, 1.3, 0.007 if ln >= 3 else 0.0))
                if p or (s.passes == 1 and t8 >= nb * s.bar8 / 2):
                    add(lead2, at, ring(m - 12, int(ln * e8), 0.003, 0.92, 1.3))
            t8 += ln
    kicks = []
    k_s = kick_sound(rng)
    s_s = [snare_sound(rng) for _ in range(3)]
    h_s = [hat_sound(rng, 0.05) for _ in range(4)]
    for p, b, bs in slots(s):
        root = s.roots[b]
        in_ = p == 0 and b < intro
        if (p == 0 and b == intro) or (p == 1 and b in (0, nb // 2)) or (s.passes == 1 and b == nb // 2):
            add(crash, bs, crash_sound(rng))
        for k in range(s.bar8):
            at = bs + k * e8
            root = root_at(s, b, k / s.bar8)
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


def wobble(m, n):
    """A clean string with a slow, wide waver: the verse guitar of a song played drowsy."""
    key = ("wob", m, n)
    if key not in _notes:
        t = np.arange(n) / SR
        f = mtof(m) * (1 + 0.011 * np.sin(2 * np.pi * 1.6 * t - 1.2))
        y = saw(f, n) * 0.5 + saw(f * 1.0021, n) * 0.35 + np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.6
        _notes[key] = eq(y, [(20, -40), (90, -6), (200, 0), (1800, -2), (3500, -14), (8000, -40), (24000, -80)]) * env(n, 0.006, n * 0.9, 0.05, 1.1, 0.25)
    return _notes[key]


def base_sections(s, rng):
    """A song in verses and choruses (1.5's): the chorus is GARAGE as it always was (ringing power
    chords, chugs between, eighths on the bass, the melody on a driven lead); the verse is quieter
    and its own: keys (the melody on piano over broken chords, the guitars out), or a wobble (the
    melody on a gentler guitar, chords picked one string at a time with a slow waver, the bass
    creeping into the next bar)."""
    n, e8 = s.n, s.e8
    nb = s.nbars
    keys, wob_ = s.verse == "keys", s.verse == "wobble"
    lead, lead2, leadv, pno, arp, bass, kick, snr, hat, crash = (np.zeros(n) for _ in range(10))
    gl, gr = np.zeros(n), np.zeros(n)
    t8 = 0
    for m, ln in s.mel:
        b = int(t8 // s.bar8)
        if m:
            at = int(round(t8 * e8))
            d = s.dyn[b]
            if s.sec(b) == 1:
                add(lead, at, ring(m, int(ln * e8), 0.0025, 0.92, 1.3, 0.007 if ln >= 3 else 0.0) * d)
                add(lead2, at, ring(m - 12, int(ln * e8), 0.003, 0.92, 1.3) * d)
            elif keys:
                add(pno, at, S_.note("piano", m, int(ln * e8 * 1.15), 7) * d)
            else:
                add(leadv, at, ring(m, int(ln * e8), 0.0018, 0.95, 0.9, 0.012) * d)
        t8 += ln
    kicks = []
    k_s = kick_sound(rng)
    s_s = [snare_sound(rng) for _ in range(3)]
    h_s = [hat_sound(rng, 0.05) for _ in range(4)]
    for b in range(nb):
        bs = b * s.bar8 * e8
        chorus = s.sec(b) == 1
        d = s.dyn[b]
        if chorus and s.sec(b - 1) == 0:
            add(crash, bs, crash_sound(rng))
        chord, scale, low = s.harmony(b, 0)
        for k in range(s.bar8):
            at = bs + k * e8
            root = root_at(s, b, k / s.bar8)
            low_k = s.harmony(b, k / s.bar8)[2]
            if chorus:
                if k in s.rings or s.chug[k]:
                    nxt = next((j for j in range(k + 1, s.bar8) if j in s.rings or s.chug[j]), s.bar8)
                    for buf, det, off in ((gl, 0.0020, 0), (gr, -0.0024, int(0.009 * SR))):
                        for iv, g in ((0, 1.0), (7, 0.8), (12, 0.55)):
                            x = ring(root + iv, e8 * (nxt - k), det, 0.95, 1.0) if k in s.rings else muted(root + iv, e8) * 1.25
                            add(buf, at + off + int(rng.integers(0, 90)), x * g)
                add(bass, at, (ring(root, e8, 0.001, 0.86, 2.0) * 0.6 + np.sin(2 * np.pi * mtof(root) * np.arange(e8) / SR) * env(e8, 0.003, e8 * 0.86, 0.012, 2.0, 0.5) * 0.8))
            else:
                # the verse's chords: one note at a time, the bar's tones up and down
                tones = sorted(nearest(pc, 57) for pc in low_k)
                tones = tones + [tones[0] + 12]
                order = [0, 1, 2, 3, 2, 1, 2, 1][k % 8] if s.bar8 == 8 else [0, 1, 2, 3, 2, 1][k % 6]
                m = tones[order % len(tones)]
                if keys:
                    add(pno, at, S_.note("piano", m - (12 if k == 0 else 0), int(e8 * (3 if k == 0 else 1.6)), 5 if k else 6) * 0.55 * d)
                else:
                    add(arp, at, wobble(m + 12 if order == 3 else m, int(e8 * 1.8)) * d)
                # the bass: the root held, and (a wobble) creeping a step into the next bar
                if k == 0:
                    add(bass, at, (np.sin(2 * np.pi * mtof(root) * np.arange(e8 * 3) / SR) * env(e8 * 3, 0.006, e8 * 2.7, 0.05, 1.2, 0.4)) * 0.9 * d)
                elif wob_ and k >= s.bar8 - 2:
                    nr = s.roots[(b + 1) % nb]
                    step = [q for q in range(nr - 2, nr + 3) if q != nr and (q % 12 in scale or k == s.bar8 - 1)]
                    q = min(step, key=lambda q: abs(q - (root if k == s.bar8 - 2 else nr))) if step else root
                    add(bass, at, np.sin(2 * np.pi * mtof(q) * np.arange(e8) / SR) * env(e8, 0.006, e8 * 0.8, 0.03, 1.5, 0.5) * 0.8 * d)
            kk, ss = k in s.kicks, k in s.snares
            if not chorus and keys:
                kk, ss = k == 0 and b % 2 == 1, False           # the verse: a heartbeat, no snare
            if kk:
                add(kick, at, k_s * (0.75 + 0.25 * d))
                kicks.append(at)
            if ss:
                add(snr, at, s_s[int(rng.integers(0, 3))] * (0.92 + 0.08 * rng.random()) * (0.6 if not chorus else 1.0))
            if chorus or wob_:
                add(hat, at, h_s[int(rng.integers(0, 4))] * (0.9 if k % 2 else 0.55) * (0.6 if not chorus else 1.0))
                if chorus and s.bar8 == 8:                       # double time over a slow beat
                    add(hat, at + e8 // 2, h_s[int(rng.integers(0, 4))] * 0.35)
    dk = duck(kicks, n, 0.45, 0.11)
    g1, g2 = amp(gl, 9.0), amp(gr, 8.2)
    ld = amp(lead, 4.0) + 0.55 * amp(lead2 + lead * 0.0001, 4.0)
    ld = eq(ld, [(20, -40), (180, -10), (300, 0), (24000, 0)])
    e = int(SR * 60 / s.bpm * 0.75)
    bassx = eq(drive(bass * 0.6, 2.2), [(20, -30), (36, -6), (50, 0), (140, 1), (500, -2), (900, 0), (1800, -8), (4000, -30), (24000, -80)]) * dk
    on = lambda x: x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * np.sqrt(np.mean(np.abs(x) > np.max(np.abs(x)) * 0.02))
    mix = pan(on(g1), -0.75) * 0.125 + pan(on(g2), 0.75) * 0.125
    ldn = on(ld)
    mix += pan(ldn, 0.0) * 0.150 + pan(np.roll(ldn, e), -0.6) * 0.030 + pan(np.roll(ldn, 2 * e), 0.6) * 0.017
    mix += room(ldn, rng, 0.5, 4000) * 0.014
    if keys:
        pn = eq(pno, [(20, -40), (70, -6), (150, 0), (3000, 0), (9000, -6), (24000, -30)])
        pn = on(pn)
        mix += pan(pn, -0.1) * 0.150 + room(pn, rng, 1.2, 6000) * 0.035
    else:
        lv = on(eq(amp(leadv, 2.2), [(20, -40), (180, -10), (300, 0), (24000, 0)]))
        mix += S_.chorus(lv, 0.004, 0.7) * 0.105 + room(lv, rng, 1.0, 4500) * 0.03
        ar = on(amp(arp, 1.6))
        mix += S_.chorus(ar, 0.006, 0.9) * 0.085 + room(ar, rng, 1.4, 4000) * 0.035
    mix += pan(on(bassx), 0.0) * 0.150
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
    pats = PATTERNS.get((s.name, "bass2")) or DEFAULT[(s.meter, "bass2")]
    for p, b, bs in slots(s):
        pat = pats[0 if (b % 4) < 3 else 1]
        nxt = s.roots[(b + 1) % nb]
        for i, ch in enumerate(pat):
            if ch == ".":
                continue
            chord, scale, low = harmony_at(s, b, i / len(pat))
            root = root_at(s, b, i / len(pat)) - 12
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
            on_chord = m % 12 in low or m % 12 == root % 12
            out.append((bs + int(round(i * e16)), int(e16), m, "chord" if on_chord else "scale", b, i / len(pat)))
    return out


def gtr2_notes(s):
    out = []
    e16 = s.e8 / 2
    pats = PATTERNS.get((s.name, "gtr2")) or DEFAULT[(s.meter, "gtr2")]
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
    """The melody's harmony (arrange.harmony's rule) and its runs: (sample, length, midi, kind, bar, fraction)."""
    from . import arrange
    c = arrange.Ctx(s, {})
    p = arrange.P("harm", "guitar_ring")
    out = []
    for pos, ln, m, v, bar, frac in arrange.harmony(c, p):
        out.append((int(round(pos * c.step)), int(ln * c.step), m, "", bar, frac))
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
            ok = set(chord) if part == "lead" else set(low) | {root_at(s, bar, frac) % 12}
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


def stems(s):
    from . import arrange
    _notes.clear()
    rng = np.random.default_rng(1861)
    base, kicks = base_stem(s, rng)
    one = s.once()
    kicks = [bs + k * s.e8 for _, _, bs in slots(one) for k in s.kicks]
    out = {"base": base, "bass2": bass2_stem(one, rng, kicks), "gtr2": gtr2_stem(one, rng), "lead": lead_stem(one, rng)}
    if s.sections:                                        # the added parts too: softer in a verse
        g = np.repeat(np.array(s.dyn, float), s.bar8 * s.e8)[:one.n]
        k = int(0.08 * SR)
        g = np.convolve(np.concatenate([g[-k:], g, g[:k]]), np.ones(k) / k, "same")[k:-k]
        for kk in ("bass2", "gtr2", "lead"):
            out[kk] = out[kk] * g[:, None]
    return arrange.finish(out)
