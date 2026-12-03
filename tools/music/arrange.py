"""Turns a song and a style into four stems. A style is data (styles.py): parts, each an
instrument playing a role from the song's melody and harmony, and a drum kit with patterns."""

import numpy as np

from . import synth as S
from .songs import SR, bass_note

VEL = {"x": 0.75, "X": 1.0, "o": 0.55, "g": 0.35}


class P(dict):
    """One part: role, instrument, pattern, gain in dB (from its own level), pan -1..1, and effects."""

    def __init__(self, role, inst, pat=None, gain=-6.0, pan=0.0, **kw):
        super().__init__(role=role, inst=inst, pat=pat, gain=gain, pan=pan, **kw)


def adapt(pat, song):
    """A 16-step pattern in the song's metre."""
    if pat is None:
        return None
    if song.meter == 44:
        return pat
    hits = {i for i, c in enumerate(pat) if c not in ".-"}
    if song.meter == 34:
        return pat[:8] + pat[12:16]
    if hits and hits <= {4, 12}:                              # a backbeat: the second half of the bar
        return "......" + pat[min(hits)] + "....."
    if hits == {0, 4, 8, 12}:
        return "".join(pat[0] if i in (0, 6) else "." for i in range(12))
    return pat[:6] + pat[8:14]


class Ctx:
    def __init__(self, song, style):
        self.s, self.st = song, style
        self.step = song.e8 / 2.0
        self.steps = song.bar8 * 2
        self.kicks = []

    def warp(self, pos):
        """Swing: a position in steps from the loop's start, moved."""
        sw = self.st.get("swing", 0.0)
        if not sw or self.s.meter == 68:
            return pos
        b = np.floor(pos / 4) * 4
        x = pos - b
        return b + (x * (2 + sw) / 2 if x < 2 else (2 + sw) + (x - 2) * (2 - sw) / 2)

    def at(self, bar_i, step):
        return int(round(self.warp(bar_i * self.steps + step) * self.step))

    def bars(self):
        n = self.s.passes * self.s.nbars
        for i in range(n):
            yield i, i % self.s.nbars, self.s.sec(i)

    def wants(self, p, i, sec):
        w = p.get("when", "all")
        if w == "all":
            return True
        if w == "sec1":
            return sec == 1
        if w == "sec0":
            return sec == 0
        if w == "late":                                       # all but the first quarter
            return i >= self.s.passes * self.s.nbars // 4
        return True


def tones(pcs, lo, n):
    """n notes of the pitch classes, upward from lo."""
    out, m = [], lo
    while len(out) < n:
        if m % 12 in pcs:
            out.append(m)
        m += 1
    return out


def voicing(pcs, reg, kind):
    root = pcs[0]
    near = lambda pc, r: min((m for m in range(r - 6, r + 7) if m % 12 == pc), key=lambda m: (abs(m - r), m))
    if kind == "power":
        r = near(root, reg)
        fifth = [m for m in range(r, r + 12) if m % 12 == pcs[-1]][0]
        return sorted({r, fifth, r + 12})
    v = sorted({near(pc, reg) for pc in pcs})
    if len(v) < 3:
        v = sorted(set(v + [v[0] + 12]))
    if kind == "spread":
        v = [v[0] - 12] + v[1:]
    if kind == "oct":
        r = near(root, reg)
        v = [r, r + 12]
    if kind == "two":
        v = v[:2]
    return v


def events(c, p):
    """A part's notes: (sample, samples held, midi, velocity, bar, fraction of the bar)."""
    s, out = c.s, []
    role = p["role"]
    if role in ("mel", "harm"):
        notes = melody(c, p) if role == "mel" else harmony(c, p)
        for pos, ln, m, v, bar, frac in notes:
            a, b = int(round(c.warp(pos) * c.step)), int(round(c.warp(pos + ln) * c.step))
            out.append((a, max(int((b - a) * p.get("gate", 0.92)), 300), m, v, bar, frac))
        return out
    pats = p["pat"] if isinstance(p["pat"], (list, tuple)) else [p["pat"]]
    for i, bar, sec in c.bars():
        if not c.wants(p, i, sec):
            continue
        pat = adapt(pats[i % len(pats)], s)
        j = 0
        while j < len(pat):
            ch = pat[j]
            if ch in ".-":
                j += 1
                continue
            k = j + 1
            while k < len(pat) and pat[k] == "-":
                k += 1
            frac = j / len(pat)
            chord, scale, low = s.harmony(bar, frac)
            a, b = c.at(i, j), c.at(i, k)
            hold = max(int((b - a) * p.get("gate", 0.9)), 300)
            vel = VEL.get(ch, 0.75)
            ms = []
            if role == "bass":
                ms = [bass(c, p, ch, bar, frac, chord, scale, low)]
                vel = 0.95 if j % 8 == 0 else 0.8
            elif role == "arp":
                t = tones(low, p.get("reg", 60), 9)
                ms = [t[int(ch)]]
                vel = 0.9 if j % 4 == 0 else 0.7
            elif role == "chord":
                ms = voicing(low, p.get("reg", 60), p.get("voice", "triad"))
            elif role == "drone":
                ms = [bass_note(s.bars[0][0][2][0]) + 12 * p.get("oct", 0)]
            for q, m in enumerate(ms):
                off = int(p.get("strum", 0) * SR * q)
                out.append((a + off, hold, m, vel * p.get("vel", 1.0), bar, frac))
            j = k
    return out


def bass(c, p, ch, bar, frac, chord, scale, low):
    root = bass_note(low[0]) + 12 * p.get("oct", 0)
    lo = p.get("lo", 26)
    while root < lo:
        root += 12
    if ch == "o":
        return root + 12
    if ch == "f":
        return min((m for m in range(root, root + 12) if m % 12 == low[-1]), default=root)
    if ch == "t":                                             # the third, where there is one
        return min((m for m in range(root, root + 12) if m % 12 == (low[1] if len(low) > 2 else low[-1])), default=root)
    if ch == "d":                                             # the fifth below
        return max((m for m in range(root - 11, root + 1) if m % 12 == low[-1] and m >= lo), default=root)
    if ch == "a":                                             # a step of the scale into the next bar
        nx = c.s.harmony(bar + 1, 0)[2][0]
        nr = bass_note(nx) + 12 * p.get("oct", 0)
        while nr < lo:
            nr += 12
        opts = [q for q in range(nr - 2, nr + 3) if q != nr and q % 12 in scale and q >= lo]
        return min(opts, key=lambda q: (abs(q - root), q)) if opts and len(scale) >= 5 else root
    return root


def melody(c, p):
    s = c.s
    out = []
    for ps in range(s.passes):
        t8 = 0
        for m, ln in s.mel:
            bar = int(t8 // s.bar8)
            i = ps * s.nbars + bar
            sec = s.sec(i)
            if m and c.wants(p, i, sec):
                pos = (ps * s.nbars * s.bar8 + t8) * 2
                frac = (t8 % s.bar8) / s.bar8
                mm = m + 12 * p.get("oct", 0)
                v = 0.95 if frac == 0 else 0.82
                if p.get("rep") and ln >= 2:                  # held notes as repeated ones
                    k = int(ln * 2 / p["rep"])
                    for q in range(k):
                        out.append((pos + q * p["rep"], p["rep"], mm, v * (0.8 if q % 2 else 1.0), bar, frac))
                else:
                    if p.get("grace") and ln >= 2 and frac in (0, 0.5):
                        up = next(q for q in range(mm + 1, mm + 4) if q % 12 in s.harmony(bar, frac)[1] or q == mm + 3)
                        out.append((pos, 0.5, up, v * 0.6, bar, frac))
                        out.append((pos + 0.5, ln * 2 - 0.5, mm, v, bar, frac))
                    else:
                        out.append((pos, min(ln * 2, p.get("cap", 99)), mm, v, bar, frac))
            t8 += ln
    return out


def harmony(c, p):
    """Over the melody: a third to a sixth up, in the bar's harmony on the long notes and its
    scale on the short; and runs through the chord where the melody rests or holds."""
    s = c.s
    out = []
    for ps in range(s.passes):
        t8 = 0.0
        base = ps * s.nbars * s.bar8
        for m, ln in s.mel:
            bar, f8 = int(t8 // s.bar8), t8 % s.bar8
            chord, scale, low = s.harmony(bar, f8 / s.bar8)
            hold, run = ln, 0.0
            if p.get("runs", True) and (m == 0 or ln >= 4):
                run = ln if m == 0 else ln - 2
                hold = 0 if m == 0 else 2
            if m:
                pool = chord if ln >= 2 or len(scale) < 5 or (m % 12) not in scale else scale
                opts = [q for q in range(m + 3, m + 10) if q % 12 in pool] or [q for q in range(m + 1, m + 13) if q % 12 in pool]
                h = opts[0]
                while h > 86:
                    h -= 12
                out.append(((base + t8) * 2, hold * 2, h + 12 * p.get("oct", 0), 0.85, bar, f8 / s.bar8))
            g = p.get("grid", 1)
            for i in range(int(run * 2 / g)):
                pos8 = t8 + hold + i * g / 2
                b2, f2 = int(pos8 // s.bar8) % s.nbars, (pos8 % s.bar8) / s.bar8
                ch2 = s.harmony(b2, f2)[0]
                t = [q for q in range(71, 88) if q % 12 in ch2]
                seq = t + t[-2:0:-1]
                out.append(((base + pos8) * 2, g, seq[i % len(seq)] + 12 * p.get("oct", 0), 0.75, b2, f2))
            t8 += ln
    return out


# -- sound ----------------------------------------------------------------------------------------
def play(c, p):
    """A part, dry and mono, at about 0.1 RMS."""
    n = c.s.n
    buf = np.zeros(n)
    insts = p["inst"] if isinstance(p["inst"], tuple) else (p["inst"],)
    for a, ln, m, v, bar, *_ in events(c, p):
        v *= c.s.dyn[bar % c.s.nbars]                         # a verse quieter than its chorus
        for inst in insts:
            S.add(buf, a, S.note(inst, m, ln, int(round(np.clip(v, 0.1, 1) * 8))))
    return buf / S.rms_on(buf) * 0.1


def treat(c, p, x):
    """A part's own effects -> stereo, and what it sends to the room."""
    st = c.step
    if p.get("amp"):
        x = S.amp(x, p["amp"], p.get("cab", S.CAB))
        x = x / S.rms_on(x) * 0.1
    if p.get("drive"):
        x = S.drive(x / 0.1 * 0.35, p["drive"])
        x = x / S.rms_on(x) * 0.1
    if p.get("hp"):
        x = S.hp(x, p["hp"])
    if p.get("lp"):
        x = S.lp(x, p["lp"])
    if p.get("eq"):
        x = S.eq(x, p["eq"])
    if p.get("trem"):
        x = S.tremolo(x, *p["trem"])
    if p.get("duck"):
        x = x * S.duck(c.kicks, len(x), p["duck"], p.get("duck_s", 0.14))
    g = 10 ** (p["gain"] / 20)
    x = x * g
    if p.get("double"):                                       # a second take a few ms behind, the other side
        y = np.roll(x, int(p["double"] * SR / 1000))
        out = S.pan(x, -0.8) * 0.72 + S.pan(y, 0.8) * 0.72
    elif p.get("chorus"):
        out = S.chorus(x, rate=p["chorus"])
        out = out + S.pan(x, p["pan"]) * 0.3
    else:
        out = S.pan(x, p["pan"])
    if p.get("delay"):
        sx, fb, taps = p["delay"]
        out = out + S.delay(x, int(sx * st), fb, taps, p.get("delay_lp", 4500))
    return out, out * p.get("verb", 0.0)


def drums(c, d):
    """The kit -> stereo dry, stereo send; notes the kicks for ducking."""
    s, n = c.s, c.s.n
    l = {}
    tot = s.passes * s.nbars
    pats = d.get({34: "p34", 68: "p68"}.get(s.meter, "p44"), None) or {k: (adapt(v[0], s),) + tuple(v[1:]) for k, v in d["p44"].items()}
    fills = d.get("fill", {})
    for i in range(tot):
        thin = i < tot // 8 + 1 and s.passes * s.nbars >= 12 and not s.sections
        thin = thin or (s.sections and s.sec(i) == 0)          # a verse: the kit's lighter parts rest
        dyn = s.dyn[i % s.nbars]
        last = (i + 1) % 4 == 0
        use = dict(pats)
        if last and fills:
            for k, v in fills.items():
                use[k + "+"] = (adapt(v[0], s),) + tuple(v[1:])
        for k, v in use.items():
            pat, gain, pn = v[0], v[1], v[2] if len(v) > 2 else 0.0
            name = k.rstrip("+").split("/")[0]
            if thin and name in d.get("thin", ()):
                continue
            for j, ch in enumerate(pat):
                if ch in ".-":
                    continue
                at = c.at(i, j)
                buf = l.setdefault((name, pn, gain), np.zeros(n))
                S.add(buf, at, S.drum(name) * VEL.get(ch, 0.75) * dyn)
                if name in d.get("ducks", ("kick", "kick808", "kick909", "boomkick")):
                    c.kicks.append(at)
        into = s.sections and s.sec(i) == 1 and s.sec(i - 1) == 0      # into a chorus
        if d.get("crash") and ((i == 0 or i == tot // 2) if not s.sections else into):
            buf = l.setdefault((d["crash"], 0.3, -15), np.zeros(n))
            S.add(buf, c.at(i, 0), S.drum(d["crash"]))
    dry = np.zeros((n, 2))
    wet = np.zeros((n, 2))
    for (name, pn, gain), buf in l.items():
        x = S.pan(buf * 10 ** (gain / 20), pn)
        dry += x
        wet += x * (0.15 if "kick" in name else 1.0) * d.get("verb", 0.0)
    if d.get("drive"):
        dry = np.stack([S.drive(dry[:, k], d["drive"]) / np.tanh(d["drive"]) for k in range(2)], 1)
    return dry, wet


def mix(c, parts, kit=None):
    n = c.s.n
    dry, send = np.zeros((n, 2)), np.zeros((n, 2))
    if kit:
        a, b = drums(c, kit)
        dry += a
        send += b
    for p in parts:
        a, b = treat(c, p, play(c, p))
        dry += a
        send += b
    room = c.st.get("room", (1.0, 5000, 160, 0.015))
    if np.any(send):
        dry += S.reverb(send, *room)
    return dry


def low_cap(x, most):
    """Takes the weight under 120 Hz down until it is at most `most` dB of the whole: a small
    speaker plays none of it, and it must not push the rest down."""
    n = len(x)
    f = S.freqs(n)
    X = [S.rfft(x[:, k]) for k in range(2)]
    lowp = 1 / (1 + (f / 125) ** 6)
    g = 0.0
    for _ in range(14):
        w = 10 ** (g / 20 * lowp)
        p = sum((np.abs(q * w) ** 2) for q in X)
        share = 10 * np.log10(p[f < 120].sum() / p.sum())
        if share <= most or g <= -9:
            break
        g -= 0.75
    if g == 0.0:
        return x
    w = 10 ** (g / 20 * lowp)
    return np.stack([S.irfft(q * w, n) for q in X], 1)


def stems(song, style):
    S.clear_notes()
    c = Ctx(song, style)
    rest = mix(c, [p for p in style["parts"] if p["role"] != "mel"], style["drums"])
    mel = mix(c, [p for p in style["parts"] if p["role"] == "mel"])
    rest = low_cap(rest, style.get("low", -3.2))
    mel = mel * 10 ** ((S.lufs(rest) + style.get("mel", -0.5) - S.lufs(mel)) / 20)      # the tune: always there
    out = {"base": rest + mel}
    if style.get("bus_eq"):
        out["base"] = np.stack([S.eq(out["base"][:, k], style["bus_eq"]) for k in range(2)], 1)
    if style.get("bus_drive"):
        x = out["base"] / (np.sqrt(np.mean(out["base"] ** 2)) + 1e-9) * 0.16
        out["base"] = np.stack([S.drive(x[:, k], style["bus_drive"], 0.0) for k in range(2)], 1)
    c1 = Ctx(song.once(), style)                              # the added parts: one time through, looping within the base
    if style["drums"]:
        drums(c1, style["drums"])                             # (for its kicks: they duck under them)
    for k in ("bass2", "gtr2", "lead"):
        out[k] = mix(c1, style[k] if isinstance(style[k], list) else [style[k]])
    return finish(out)


LEVEL = {"base": -16.0, "bass2": -24.0, "gtr2": -23.5, "lead": -22.0}      # LUFS
CEIL = {"base": 0.50, "bass2": 0.20, "gtr2": 0.27, "lead": 0.22}


def finish(out):
    """Every stem to its level, held by a limiter; the whole under -1 dBFS."""
    for k, x in out.items():
        x = np.stack([S.hp(x[:, j], 28, 12) for j in range(2)], 1)
        if k in ("gtr2", "lead"):
            x = np.stack([S.hp(x[:, j], 170, 24) for j in range(2)], 1)
        for _ in range(2):
            x = x * 10 ** ((LEVEL[k] - S.lufs(x)) / 20)
            x = S.limiter(x, CEIL[k])
        out[k] = x
    n = len(out["base"])
    full = {k: np.tile(v, (n // len(v), 1)) for k, v in out.items()}
    pk = max(np.max(np.abs(sum(full[k] for k in ks))) for ks in (("base",), ("base", "bass2"), ("base", "bass2", "gtr2"), ("base", "bass2", "gtr2", "lead"), ("base", "lead"), ("base", "gtr2")))
    if pk > 0.88:
        out = {k: v * 0.88 / pk for k, v in out.items()}
    return out


def check(song, style):
    """Every note of the added parts, and of the base's own accompaniment, against its bar."""
    rep = {}
    c = Ctx(song, style)
    groups = {"base": [p for p in style["parts"] if p["role"] != "mel"]}
    for k in ("bass2", "gtr2", "lead"):
        groups[k] = style[k] if isinstance(style[k], list) else [style[k]]
    for g, ps in groups.items():
        r = {"notes": 0, "chord": 0, "scale": 0, "outside": 0, "off_grid": 0}
        for p in ps:
            for a, ln, m, v, bar, frac in events(c, p):
                chord, scale, low = song.harmony(bar, frac)
                r["notes"] += 1
                if p["role"] == "drone":
                    r["scale"] += 1
                elif m % 12 in chord or m % 12 in low:
                    r["chord"] += 1
                elif m % 12 in scale:
                    r["scale"] += 1
                else:
                    r["outside"] += 1
        rep[g] = r
    return rep
