"""How far apart the styles are: each style's character (averaged over its songs) as a vector
of z-scores, and every pair's distance."""
import glob
import itertools
import json
import sys
from collections import defaultdict

import numpy as np

reps = [json.load(open(p)) for p in sorted(glob.glob(sys.argv[1] + "/*.json"))]
by = defaultdict(list)
for r in reps:
    c = r["character"]
    by[r["style"]].append([np.log2(c["centroid_hz"]), c["onsets_s"], np.log10(c["flatness"]), c["swing_db"]] + c["bands_db"])
names = list(by)
M = np.array([np.mean(by[n], 0) for n in names])
Z = (M - M.mean(0)) / M.std(0)
print("style        centroid onsets/s flatness swing   bands 20-120-350-1k-2.5k-6k-16k (dB)")
for n, m in sorted(zip(names, M), key=lambda x: x[0]):
    print(f"{n:12s} {2 ** m[0]:7.0f} {m[1]:8.2f} {10 ** m[2]:8.4f} {m[3]:6.1f}   " + " ".join(f"{b:6.1f}" for b in m[4:]))
d = sorted((float(np.sqrt(np.mean((Z[i] - Z[j]) ** 2))), names[i], names[j]) for i, j in itertools.combinations(range(len(names)), 2))
print("closest pairs:", [(round(a, 2), b, c) for a, b, c in d[:8]])
print("median distance %.2f" % np.median([x[0] for x in d]))

# each song in each style, against the other songs: is it nearest its own style's sound?
X = np.array([r["mfcc"] for r in reps])
st = np.array([r["style"] for r in reps])
so = np.array([r["song"] for r in reps])
X = (X - X.mean(0)) / (X.std(0) + 1e-9)
right = 0
wrong = []
for i in range(len(X)):
    cents = {n: X[(st == n) & (so != so[i])].mean(0) for n in names}
    best = min(cents, key=lambda n: np.sum((X[i] - cents[n]) ** 2))
    right += best == st[i]
    if best != st[i]:
        wrong.append((so[i], st[i], "taken for", best))
print(f"told apart by timbre alone (20 mel cepstra, left-one-song-out): {right} of {len(X)}", wrong[:12])
C = {n: X[st == n].mean(0) for n in names}
within = np.mean([np.sqrt(np.mean((X[i] - C[st[i]]) ** 2)) for i in range(len(X))])
dd = sorted((float(np.sqrt(np.mean((C[a] - C[b]) ** 2))), a, b) for a, b in itertools.combinations(names, 2))
print("spread inside a style %.2f; between styles: nearest" % within, [(round(x, 2), a, b) for x, a, b in dd[:6]], "median %.2f" % np.median([x[0] for x in dd]))
