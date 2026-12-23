#!/usr/bin/env python3
"""The four songs that come with the game, as MIDI files: audio/songs/*.mid, from the notes in tools/music/songs.py. The game reads them like
any other MIDI file; they are ordinary ones: a tune, block chords under it, tempo, metre, key, and VERSE / CHORUS markers.

    tools/make_songs.py"""
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from music import songs  # noqa: E402

PPQ = 480
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "songs")
KEY = {"korobeiniki": (0, 1), "victory_lap": (2, 0), "undertow": (-1, 1), "take_two": (-1, 0)}


def vlq(n):
    out = [n & 127]
    while n > 127:
        n >>= 7
        out.append(n & 127 | 128)
    return bytes(reversed(out))


def meta(kind, data):
    return bytes([0xFF, kind]) + vlq(len(data)) + data


def track(events):
    """events: (tick, order, bytes)"""
    out, at = b"", 0
    for t, _, b in sorted(events, key=lambda e: e[:2]):
        out += vlq(t - at) + b
        at = t
    out += b"\0" + meta(0x2F, b"")
    return b"MTrk" + struct.pack(">I", len(out)) + out


def midi(s):
    e8 = PPQ // 2
    us = round(s.e8 * 2 / songs.SR * 1e6)
    head = [(0, 0, meta(3, s.title.encode())), (0, 1, meta(1, s.about.encode())), (0, 2, meta(0x51, struct.pack(">I", us)[1:])),
            (0, 3, meta(0x58, bytes([s.bar8 if s.meter == 68 else s.bar8 // 2, 3 if s.meter == 68 else 2, 24, 8]))),
            (0, 4, meta(0x59, struct.pack("bB", *KEY[s.name])))]
    for b in range(s.nbars):
        if s.sections and (b == 0 or s.sections[b] != s.sections[b - 1]):
            head.append((b * s.bar8 * e8, 5, meta(6, [b"VERSE", b"CHORUS"][s.sections[b]])))
    vel = lambda b: max(1, round(s.dyn[b] * 127))
    tune, t = [(0, 0, meta(3, b"Melody")), (0, 1, bytes([0xC0, 73]))], 0
    for m, n in s.mel:
        if m:
            tune += [(t * e8, 3, bytes([0x90, m, vel(t // s.bar8)])), ((t + n) * e8, 2, bytes([0x80, m, 0]))]
        t += n
    chords = [(0, 0, meta(3, b"Harmony")), (0, 1, bytes([0xC1, 48]))]
    for b, slots in enumerate(s.bars):
        for k, (chord, _, low) in enumerate(slots):
            a, z = ((b + q / len(slots)) * s.bar8 * e8 for q in (k, k + 1))
            root = songs.bass_note(low[0])
            for m in [root] + [48 + (pc - 48) % 12 for pc in chord]:
                chords += [(int(a), 3, bytes([0x91, m, vel(b)])), (int(z), 2, bytes([0x81, m, 0]))]
    return b"MThd" + struct.pack(">IHHH", 6, 1, 3, PPQ) + track(head) + track(tune) + track(chords)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for s in songs.SONGS:
        with open(os.path.join(OUT, s.name + ".mid"), "wb") as f:
            f.write(midi(s))
        print(s.name, os.path.getsize(f.name), "bytes")
