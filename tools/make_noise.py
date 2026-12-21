#!/usr/bin/env python3
"""assets/tex/noise.png: the numbers the shaders' value noise is made of, 256 by 256 of them, so that
vnoise() is one bilinear fetch and not four hashes. Red: hash21 of a whole-number place (x, y each
-128..127, wrapped), as common.gdshaderinc works it out in 32-bit floats. Green: ihash of it. Blue:
blue-ish noise (white noise less its blur), for dithering."""
import os
import numpy as np
from PIL import Image

f = np.float32
i = np.arange(256)
s = np.where(i < 128, i, i - 256)
x, y = np.meshgrid(s, s)


def fract(v):
    return (v - np.floor(v)).astype(f)


px = fract(x.astype(f) * f(123.34))
py = fract(y.astype(f) * f(345.45))
d = (px * (px + f(34.345)) + py * (py + f(34.345))).astype(f)
px, py = (px + d).astype(f), (py + d).astype(f)
r = fract(px * py)

n = ((x + 32768).astype(np.uint32) * np.uint32(1597334677)) ^ ((y + 32768).astype(np.uint32) * np.uint32(3812015801))
n = (n ^ (n >> np.uint32(15))) * np.uint32(2246822519)
n ^= n >> np.uint32(13)
g = (n & np.uint32(0xFFFF)) / 65536.0

rng = np.random.default_rng(7)
b = rng.random((256, 256))
for _ in range(12):                      # push the low frequencies out, spread the values out again
    k = b
    for ax in (0, 1):
        k = (np.roll(k, 1, ax) + 2 * k + np.roll(k, -1, ax)) / 4
    b = b - 0.9 * (k - 0.5)
    b = np.argsort(np.argsort(b.ravel())).reshape(256, 256) / 65535.0

out = np.stack([r, g, b], -1)
os.makedirs("assets/tex", exist_ok=True)
Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)).save("assets/tex/noise.png", optimize=True)
