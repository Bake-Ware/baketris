#!/usr/bin/env python3
"""Does the well win? Scores tests/look.gd's pictures: how far the stack stands out from what is round
the well, and whether its seven colours are apart. Worst first.

    tools/contrast.py DIR [DIR of the older version's pictures]      (needs numpy and Pillow)

A picture NAME.jpg wants its NAME.json beside it (where the blocks are on the screen: look.gd writes it;
one from the same moment of another version will do). The columns:
  stand    the score: how much more light, colour and drawing there is in the stack than beside the well
           (0 = the same; under 0.5 the scenery competes)
  light, sat, busy    the stack's over the scenery's: luminance difference, saturation and fine detail
  colours  the distance (CIE Lab) of the two of the seven that are nearest each other; TOO CLOSE under 16
The score is a guide to where to look, not a verdict.
"""
import glob, json, os, sys
import numpy as np
from PIL import Image


def lab(rgb):
    c = np.where(rgb > 0.04045, ((rgb + 0.055) / 1.055) ** 2.4, rgb / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    x = c @ m.T / np.array([0.9505, 1.0, 1.089])
    f = np.where(x > 0.008856, np.cbrt(np.maximum(x, 1e-9)), 7.787 * x + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def score(jpg, js):
    d = json.load(open(js))
    im = Image.open(jpg).convert("RGB")
    k = im.width / d["size"][0]
    s = 640.0 / im.width
    im = im.resize((640, round(im.height * s)), Image.LANCZOS)
    a = np.asarray(im, dtype=np.float32) / 255
    k *= s
    L = lab(a)
    chroma = np.hypot(L[..., 1], L[..., 2])
    gy, gx = np.gradient(L[..., 0])
    busy = np.hypot(gx, gy)
    x0, y0, x1, y1 = [v * k for v in d["well"]]
    if y0 < y1:
        y0, y1 = y1, y0
    cell = (x1 - x0) / 10
    h, w = L.shape[:2]
    stack = np.zeros((h, w), bool)
    seven = {}
    for kind, x, y in d["cells"]:
        x, y = x * k, y * k
        r = cell * 0.5
        yy, xx = slice(max(0, int(y - r)), min(h, int(y + r))), slice(max(0, int(x - r)), min(w, int(x + r)))
        stack[yy, xx] = True
        seven.setdefault(int(kind), []).append(np.median(L[yy, xx].reshape(-1, 3), 0) if L[yy, xx].size else np.zeros(3))
    # what is beside the well, as high as the well is, a little off its frame
    side = np.zeros((h, w), bool)
    side[max(0, int(y1)):min(h, int(y0)), :] = True
    side[:, max(0, int(x0 - cell * 0.9)):min(w, int(x1 + cell * 0.9))] = False
    if side.sum() < 400:
        side[max(0, int(y1)):min(h, int(y0)), :max(1, int(x0 - cell * 0.4))] = True
        side[max(0, int(y1)):min(h, int(y0)), min(w - 1, int(x1 + cell * 0.4)):] = True
    m = lambda f, z: float(f[z].mean()) if z.any() else 0.0
    dl = abs(m(L[..., 0], stack) - m(L[..., 0], side)) / 25
    sat = m(chroma, stack) / (m(chroma, side) + 6)
    det = m(busy, stack) / (m(busy, side) + 0.4)
    stand = 0.45 * min(dl, 2) + 0.35 * np.log2(max(sat, 0.25)) + 0.30 * np.log2(max(det, 0.25))
    med = {q: np.median(np.array(v), 0) for q, v in seven.items()}
    near = min((float(np.linalg.norm((med[i] - med[j]) * np.array([0.8, 1, 1]))), i, j) for i in med for j in med if i < j)
    return d, stand, dl, sat, det, near


def main():
    new = sys.argv[1]
    old = sys.argv[2] if len(sys.argv) > 2 else None
    rows = []
    for js in sorted(glob.glob(new + "/*.json")):
        jpg = js[:-5] + ".jpg"
        if not os.path.exists(jpg):
            continue
        r = score(jpg, js)
        was = None
        if old:
            oj = os.path.join(old, os.path.basename(jpg))
            if os.path.exists(oj):
                ojs = oj[:-4] + ".json"
                was = score(oj, ojs if os.path.exists(ojs) else js)
        rows.append((r, was, os.path.basename(jpg)[:-4]))
    rows.sort(key=lambda q: q[0][1])
    print("%-16s %-6s %6s %6s %6s %6s %8s %s" % ("", "way", "stand", "light", "sat", "busy", "colours", "   was: stand, colours" if old else ""))
    for (d, st, dl, sat, det, near), was, name in rows:
        print("%-16s %-6s %6.2f %6.2f %6.2f %6.2f %8.1f %s%s" % (d["name"], d["way"], st, dl, sat, det, near[0],
              "      %6.2f %8.1f" % (was[1], was[5][0]) if was else "", "   TOO CLOSE: %s and %s" % ("IOTSZJL"[near[1]], "IOTSZJL"[near[2]]) if near[0] < 16 else ""))
    st = [r[0][1] for r in rows]
    print("%d themes: stand %.2f on average, %.2f the least%s" % (len(rows), np.mean(st), min(st), ("; was %.2f, %.2f" % (np.mean([r[1][1] for r in rows if r[1]]), min(r[1][1] for r in rows if r[1]))) if old and any(r[1] for r in rows) else ""))


main()
