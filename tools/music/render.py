"""Renders songs x styles to assets/music/<style>/<song>_<stem>.ogg and measures them."""

import itertools
import json
import os
import subprocess
import sys
import tempfile
from multiprocessing import Pool
from pathlib import Path

os.environ.setdefault("OMP_NUM_THREADS", "1")
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
import numpy as np

from . import arrange, garage, styles, synth as S
from .songs import BY_NAME, SONGS, SR

OUT = Path(__file__).resolve().parents[2] / "assets" / "music"
REP = Path(__file__).resolve().parents[2] / "scratch" / "music_rep"
STEMS = ["base", "bass2", "gtr2", "lead"]
# Vorbis quality, and sample rate: the added parts have nothing up there to keep (their energy over
# 10 kHz is under -35 dB or masked), so they are at a lower rate at a better quality. All the rates
# divide a loop's length exactly, and are in the ratio 1, 3/4 or 1/2 to 48 kHz, which the engine's
# resampler steps in exactly (at 2/3 a stem would drift from the others, 0.5 ms a loop).
Q = {"base": 2.0, "bass2": 2, "gtr2": 0, "lead": 0}
RATES = {"base": 48000, "bass2": 24000, "gtr2": 36000, "lead": 36000}


def write(x, path, q, mono, rate=SR):
    if mono:
        x = x.mean(1, keepdims=True)
    p = subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", str(x.shape[1]), "-i", "-", "-ar", str(rate), "-fflags", "+bitexact", "-flags:a", "+bitexact",
                        "-c:a", "libvorbis", "-q:a", str(q), str(path)], input=x.astype("<f4").tobytes())
    assert p.returncode == 0, path


def read(path, n=0):
    """Decoded, stereo, at 48 kHz (and gone round to n frames); a mono file is the same on both
    sides, as the game plays it. Answers also the file's own frames and rate."""
    i = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=channels,sample_rate", "-of", "csv=p=0", str(path)], capture_output=True, text=True).stdout.strip().split(",")
    rate, ch = int(i[0]), int(i[1])
    d = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-"], capture_output=True).stdout
    x = np.frombuffer(d, np.float32).reshape(-1, ch).astype(float)
    own = len(x)
    if rate != SR:                                         # round the loop: a resampling with no edges
        m = own * SR // rate
        X = np.fft.rfft(x, axis=0)
        Y = np.zeros((m // 2 + 1, ch), complex)
        Y[:len(X)] = X
        x = np.fft.irfft(Y, m, axis=0) * (m / own)
    if ch == 1:
        x = np.repeat(x, 2, 1)
    if n > len(x):
        x = np.tile(x, (n // len(x), 1))
    return x, own, rate


def band(x, lo, hi):
    X = np.abs(S.rfft(x.mean(1))) ** 2
    f = S.freqs(len(x))
    return float(10 * np.log10(X[(f >= lo) & (f < hi)].sum() / X.sum() + 1e-12))


def character(x):
    """What tells one style from another: centroid (Hz), onsets a second, flatness, the share
    of energy in six bands, and how far the level swings."""
    m = x.mean(1)
    w = 2048
    k = len(m) // 512 - 4
    fr = np.lib.stride_tricks.sliding_window_view(m, w)[::512][:k] * np.hanning(w)
    X = np.abs(np.fft.rfft(fr, axis=1)) + 1e-9
    f = np.fft.rfftfreq(w, 1 / SR)
    P = (X ** 2).mean(0)
    flux = np.maximum(np.log(X[1:] + 1e-3) - np.log(X[:-1] + 1e-3), 0).mean(1)
    th = flux.mean() + 1.0 * flux.std()
    on = (flux[1:-1] > th) & (flux[1:-1] >= flux[:-2]) & (flux[1:-1] > flux[2:])
    e = 10 * np.log10((fr ** 2).mean(1) + 1e-9)
    bands = [float(10 * np.log10(P[(f >= a) & (f < b)].sum() / P.sum() + 1e-9)) for a, b in ((20, 120), (120, 350), (350, 1000), (1000, 2500), (2500, 6000), (6000, 16000))]
    return {"centroid_hz": round(float((f * X.mean(0)).sum() / X.mean(0).sum())), "onsets_s": round(float(on.sum() / (len(m) / SR)), 2),
            "flatness": round(float(np.exp(np.log(P[4:700]).mean()) / P[4:700].mean()), 4), "bands_db": [round(b, 1) for b in bands], "swing_db": round(float(np.percentile(e, 95) - np.percentile(e, 20)), 1)}


def mfcc(x):
    """Twenty mel cepstra a frame: their means and spreads (the sound), and their steps' (how it moves)."""
    m = x.mean(1)
    w, hop = 2048, 1024
    fr = np.lib.stride_tricks.sliding_window_view(m, w)[::hop] * np.hanning(w)
    P = np.abs(np.fft.rfft(fr, axis=1)) ** 2
    f = np.fft.rfftfreq(w, 1 / SR)
    mel = lambda h: 2595 * np.log10(1 + h / 700)
    e = np.interp(np.linspace(mel(60), mel(16000), 42), mel(np.linspace(0, 24000, 4000)), np.linspace(0, 24000, 4000))
    fb = np.array([np.clip(np.minimum((f - e[k]) / (e[k + 1] - e[k]), (e[k + 2] - f) / (e[k + 2] - e[k + 1])), 0, None) for k in range(40)])
    L = np.log(P @ fb.T + 1e-7)
    d = np.cos(np.pi * np.arange(20)[:, None] * (np.arange(40) + 0.5) / 40)
    c = L @ d.T / 40
    dc = np.abs(np.diff(c, axis=0))
    return [round(float(v), 4) for v in np.concatenate([c.mean(0)[1:], c.std(0), dc.mean(0)])]


def measure(style, name):
    song = BY_NAME[name]
    d = OUT / style
    rep = {"style": style, "song": name, "samples": song.n, "stems": {}, "mixes": {},
           "notes": garage.check_notes(song) if style == "garage" else arrange.check(song, styles.STYLES[style])}
    got = {k: read(d / f"{name}_{k}.ogg", song.n) for k in STEMS}
    dec = {k: v[0] for k, v in got.items()}
    kw = {k: S.kweight(dec[k]) for k in STEMS}
    for k in STEMS:
        rep["stems"][k] = {"lufs": round(S.lufs_k(kw[k]), 1), "peak_db": round(float(20 * np.log10(np.abs(dec[k]).max())), 1), "exact": got[k][1] * SR == got[k][2] * (song.n if k == "base" else song.n // song.passes), "kb": (d / f"{name}_{k}.ogg").stat().st_size // 1024}
    for k in ("gtr2", "lead"):
        rep["stems"][k]["under_120hz_db"] = round(band(dec[k], 20, 120), 1)
    for r in range(4):
        for cc in itertools.combinations(STEMS[1:], r):
            ks = ("base",) + cc
            m = sum(dec[k] for k in ks)
            jump = np.abs(np.diff(np.concatenate([m[-1:], m[:1]]), axis=0)).max()
            rep["mixes"]["+".join(ks)] = {"lufs": round(S.lufs_k(sum(kw[k] for k in ks)), 1), "peak_db": round(float(20 * np.log10(np.abs(m).max())), 1),
                                          "seam": round(float(jump), 3), "biggest_step": round(float(np.abs(np.diff(m, axis=0)).max()), 3)}
    for nm, ks in (("base", ("base",)), ("full", tuple(STEMS))):
        rep["mud_150_350_db_" + nm] = round(band(sum(dec[k] for k in ks), 150, 350), 1)
    rep["character"] = character(dec["base"])
    rep["mfcc"] = mfcc(dec["base"])
    REP.mkdir(parents=True, exist_ok=True)
    (REP / f"{style}__{name}.json").write_text(json.dumps(rep))
    return rep


def one(job):
    style, name, encode = job
    if encode:
        song = BY_NAME[name]
        st = garage.stems(song) if style == "garage" else arrange.stems(song, styles.STYLES[style])
        d = OUT / style
        d.mkdir(parents=True, exist_ok=True)
        for k in STEMS:
            assert len(st[k]) == (song.n if k == "base" else song.n // song.passes) and np.isfinite(st[k]).all(), (style, name, k)
            write(st[k], d / f"{name}_{k}.ogg", Q[k], k == "bass2", RATES[k])
    return measure(style, name)


def main(argv, only_measure=False):
    want_st = argv[0].split(",") if argv and argv[0] != "all" and "/" not in argv[0] else styles.NAMES
    want_so = argv[1].split(",") if len(argv) > 1 and argv[1] != "all" else [s.name for s in SONGS]
    pairs = [a.split("/") for a in argv[0].split(",")] if argv and "/" in argv[0] else [(st, so) for st in want_st for so in want_so]
    jobs = sorted(((st, so, not only_measure) for st, so in pairs), key=lambda j: -BY_NAME[j[1]].n)
    n = int(os.environ.get("JOBS", "8"))
    with Pool(n, maxtasksperchild=4) as pool:
        for i, r in enumerate(pool.imap_unordered(one, jobs)):
            b = r["character"]
            full = r["mixes"]["base+bass2+gtr2+lead"]
            out = sum(g["outside"] for g in r["notes"].values())
            print(f"{i + 1}/{len(jobs)} {r['style']:10s} {r['song']:14s} base {r['stems']['base']['lufs']} full {full['lufs']} pk {full['peak_db']} cen {b['centroid_hz']} on {b['onsets_s']} out {out} kb {sum(x['kb'] for x in r['stems'].values())}", flush=True)
    summary()


def summary():
    """assets/music/report.json: everything measured, and how far apart the styles are."""
    reps = [json.loads(p.read_text()) for p in sorted(REP.glob("*.json"))]
    (OUT / "report.json").write_text(json.dumps({f"{r['style']}/{r['song']}": {k: v for k, v in r.items() if k not in ("style", "song", "mfcc")} for r in reps}, separators=(",", ":")))
    print(len(reps), "reports,", sum(x["kb"] for r in reps for x in r["stems"].values()) // 1024, "MB")
