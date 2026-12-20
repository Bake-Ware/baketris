"""The banked OVERDRIVE's sounds, made with tools/make_sfx.py's own pieces:
assets/sfx/bank.wav (the meter's charge goes into the hold slot: a zap down into a clunk),
unbank.wav (the charged piece comes out armed: a zap up, a crack, the armed chord) and
charge_hum.wav (2 s, seamless when looped: a low electric hum, softly beating, with a few
crackles in it; the game plays it quietly while a charged hold is on the screen).

    python3 tools/make_sfx_charge.py       # needs numpy"""

import numpy as np

import make_sfx as m

m.rng = np.random.default_rng(1207)
SR = m.SR


def hum(d=2.0):
    t = np.arange(int(SR * d)) / SR                        # every part has a whole number of cycles in d: it loops
    base = sum(np.sin(2 * np.pi * 100 * k * t + k * 0.7) / k ** 1.15 for k in range(1, 22)) * 0.10
    base += np.sin(2 * np.pi * 50 * t) * 0.10
    base *= 0.82 + 0.18 * np.sin(2 * np.pi * 3.0 * t)     # a slow beat
    base += sum(np.sin(2 * np.pi * f * t) for f in (1203.0, 1207.5)) * 0.008   # a thin whine, beating
    y = base.copy()
    for _ in range(22):                                    # crackles, none across the loop's ends
        n = int(SR * (0.004 + 0.008 * m.rng.random()))
        at = int(m.rng.random() * (len(y) - n - 200)) + 100
        y[at:at + n] += m.noise(n / SR, 1800, 9000, 0.10 + 0.35 * m.rng.random() ** 2, 6)[:n]
    return y


def bank():
    zap = m.tone(0.26, 1500, 170, "saw", 0.45, 1.2)
    buzz = m.tone(0.26, 1520, 180, "sq", 0.18, 1.2)
    return m.clip(m.mix(zap, buzz, m.crackle(0.3, 40, 0.5), (m.boom(0.22, 160, 55, 0.9, 5), 0.21),
                        (m.noise(0.06, 300, 4000, 0.6, 7), 0.21), (m.bell(0.5, 1760, 0.16), 0.22), (m.bell(0.45, 2637, 0.08), 0.24)), 1.6)


def unbank():
    zap = m.tone(0.22, 160, 1700, "saw", 0.5, 0.3) * np.linspace(0.3, 1, int(SR * 0.22))
    return m.clip(m.mix(zap, m.crackle(0.25, 50, 0.6), (m.noise(0.03, 600, 12000, 1.0, 5), 0.2),
                        (m.boom(0.35, 140, 45, 0.9, 5), 0.2), (m.tone(0.4, 880, 870, "saw", 0.22, 4), 0.21),
                        (m.tone(0.4, 1318, 1310, "saw", 0.16, 4), 0.21), (m.crackle(0.35, 30, 0.4), 0.22)), 1.6)


if __name__ == "__main__":
    for name, x in (("bank", bank()), ("unbank", unbank()), ("charge_hum", hum())):
        print(name, "%.2f s peak %.2f rms %.1f" % m.save(name, x))
