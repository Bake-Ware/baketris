#!/usr/bin/env python3
"""The download page's small pictures, out of the game's own frames, into dist/site.

    godot --path . --fixed-fps 60 --resolution 1600x1000 -s tests/look.gd -- --fresh --nofocus DIR all bare
    python3 tools/site_stills.py DIR

themes/NN.webp: every theme, the well and what is round it. join-*.webp: the same stack joined the three ways."""
import os
import sys

from PIL import Image

SRC = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "dist", "site")
os.makedirs(os.path.join(OUT, "themes"), exist_ok=True)
total = 0


def save(im, name, q):
    global total
    p = os.path.join(OUT, name)
    im.save(p, "WEBP", quality=q, method=6)
    total += os.path.getsize(p)


N = len([f for f in os.listdir(SRC) if f.endswith("_bare.jpg")])
for t in range(N):
    im = Image.open("%s/%02d_bare.jpg" % (SRC, t)).convert("RGB")
    w, h = im.size
    x0 = round((w - h) / 2)
    save(im.crop((x0, 0, x0 + h, h)).resize((260, 260), Image.LANCZOS), "themes/%02d.webp" % t, 68)
for name, t in (("melt", 2), ("piece", 11), ("four", 44)):
    im = Image.open("%s/%02d_bare.jpg" % (SRC, t)).convert("RGB")
    w, h = im.size
    cw = round(h * 0.62)                                   # the lower part of the well, 4:3
    ch = round(cw * 0.75)
    x0 = round((w - cw) / 2)
    save(im.crop((x0, h - ch - round(h * 0.01), x0 + cw, h - round(h * 0.01))).resize((600, 450), Image.LANCZOS), "join-%s.webp" % name, 80)
sys.path.insert(0, os.path.join(os.path.dirname(OUT), "..", "site"))
import build  # noqa: E402  (which of the new ones the page shows)
for t in build.EIGHT:
    im = Image.open("%s/%02d_half.jpg" % (SRC, t)).convert("RGB")
    w, h = im.size
    cw = round(h * 4 / 3)
    save(im.crop(((w - cw) // 2, 0, (w - cw) // 2 + cw, h)).resize((600, 450), Image.LANCZOS), "new-%d.webp" % t, 78)
print("stills: %.2f MB" % (total / 1e6))
