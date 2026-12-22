"""Puts the Steam library art together from the layers tools/art.gd renders.

    python3 tools/compose_art.py LAYERS_DIR OUT_DIR     # needs Pillow, numpy"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

L, O = Path(sys.argv[1]), Path(sys.argv[2])
O.mkdir(parents=True, exist_ok=True)


def unpremul(im):
    """The engine's see-through pictures come premultiplied against black."""
    a = np.asarray(im).astype(float)
    al = a[..., 3:4] / 255
    rgb = np.where(al > 0.02, a[..., :3] / np.maximum(al, 0.02), 0)
    return Image.fromarray(np.dstack([np.clip(rgb, 0, 255), a[..., 3]]).astype(np.uint8), "RGBA")


def grow(alpha, px):
    """alpha, px wider all round (a round pen)."""
    f = 2
    small = alpha.resize((alpha.width // f, alpha.height // f), Image.LANCZOS)
    r = px / f
    out = small
    for rr in (r, r * 0.6):
        for k in range(40):
            t = 2 * np.pi * k / 40
            out = ImageChops.lighter(out, ImageChops.offset(small, round(rr * np.cos(t)), round(rr * np.sin(t))))
    return out.filter(ImageFilter.GaussianBlur(0.8)).resize(alpha.size, Image.LANCZOS)


def logotype(name, stroke, glow):
    """The rendered letters with a dark edge, a hot rim and a glow behind."""
    im = unpremul(Image.open(L / f"{name}.png").convert("RGBA"))
    box = im.getbbox()
    pad = stroke * 2 + glow * 3
    c = Image.new("RGBA", (box[2] - box[0] + 2 * pad, box[3] - box[1] + 2 * pad))
    c.paste(im.crop(box), (pad, pad))
    a = c.getchannel("A")
    e1 = grow(a, stroke)
    e2 = grow(a, stroke + max(3, stroke // 3))
    g = grow(a, stroke + glow // 2).filter(ImageFilter.GaussianBlur(glow))
    out = Image.new("RGBA", c.size)
    out.paste((255, 92, 20, 255), (0, 0), g.point(lambda v: int(v * 0.55)))
    for mask, col in ((e2, (255, 138, 40, 255)), (e1, (22, 6, 16, 255))):
        lay = Image.new("RGBA", c.size, col)
        lay.putalpha(mask)
        out = Image.alpha_composite(out, lay)
    return Image.alpha_composite(out, c)


def fit(im, w=None, h=None):
    s = (w / im.width) if w else (h / im.height)
    return im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)


def grade(im, vig=0.55, sat=1.12, con=1.06):
    im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(sat)).enhance(con)
    w, h = im.size
    y, x = np.mgrid[0:h, 0:w]
    d = ((x / w - 0.5) * 2) ** 2 * 0.8 + ((y / h - 0.5) * 2) ** 2 * 0.8
    m = 1 - vig * np.clip((d - 0.45) / 1.2, 0, 1)
    return Image.fromarray(np.clip(np.asarray(im).astype(float) * m[..., None], 0, 255).astype(np.uint8))


def shade(im, box, dark):
    """Darkens softly under where the name goes."""
    w, h = im.size
    m = Image.new("L", (w // 4, h // 4), 0)
    x0, y0, x1, y1 = [v // 4 for v in box]
    m.paste(int(255 * dark), (x0, y0, x1, y1))
    m = m.filter(ImageFilter.GaussianBlur(min(w, h) // 4 * 0.10)).resize((w, h), Image.BILINEAR)
    return Image.composite(Image.new("RGB", (w, h), (8, 4, 18)), im, m)


line = logotype("logo_line", 16, 26)
two = logotype("logo_two", 18, 30)
b = logotype("logo_b", 26, 40)

im = grade(Image.open(L / "portrait_bg.png").convert("RGB"))
lg = fit(two, w=1110)
ar = np.asarray(im).astype(float)
ar *= np.interp(np.arange(1800), [0, 1250, 1800], [1, 1, 0.42])[:, None, None]      # the foot falls into shadow
im = Image.fromarray(ar.astype(np.uint8))
im = shade(im, (90, 90, 1110, 60 + lg.height - 90), 0.42).convert("RGBA")
im.alpha_composite(lg, ((1200 - lg.width) // 2, 0))
im.convert("RGB").resize((600, 900), Image.LANCZOS).save(O / "portrait.png")

im = grade(Image.open(L / "wide_bg.png").convert("RGB"))
lg = fit(line, w=1240)
im = shade(im, (90, 330, 1180, 560), 0.45).convert("RGBA")
im.alpha_composite(lg, (0, (860 - lg.height) // 2 + 20))
im.convert("RGB").resize((920, 430), Image.LANCZOS).save(O / "wide.png")

grade(Image.open(L / "hero_bg.png").convert("RGB"), vig=0.6).save(O / "hero.png")

lg = fit(line, w=1280)
lg.save(O / "logo.png")

# the icon: the B in the fire. The layer is half as wide again as the icon, for Android's launchers, which move and cut it
big = grade(Image.open(L / "icon_bg.png").convert("RGB"), vig=0.3)
im = grade(big.crop((256, 256, 1280, 1280)), vig=0.35).convert("RGBA")
lb = fit(b, h=1190)
over = Image.new("RGBA", im.size)
over.paste(lb, ((1024 - lb.width) // 2, (1024 - lb.height) // 2 + 8))
im = Image.alpha_composite(im, over)
ios = O.parent / "ios"                                     # iOS: a full square, no alpha (the system rounds it)
ios.mkdir(exist_ok=True)
im.convert("RGB").save(ios / "icon_1024.png")
r = 150                                                    # rounded corners
m = Image.new("L", (1024, 1024), 0)
ImageDraw.Draw(m).rounded_rectangle((0, 0, 1023, 1023), r, 255)
im.putalpha(m)
im.resize((512, 512), Image.LANCZOS).save(O / "icon.png")
im.resize((256, 256), Image.LANCZOS).save(O.parent / "icon.png")       # the project's, the desktop's, the page's
lg.save(O.parent / "logo.png")
an = O.parent / "android"
an.mkdir(exist_ok=True)
im.resize((192, 192), Image.LANCZOS).save(an / "icon_192.png")
big.resize((432, 432), Image.LANCZOS).save(an / "icon_bg_432.png")
fg = Image.new("RGBA", (432, 432))                         # (what is sure to be seen is the round of 264 in the middle)
s = fit(b, h=round(1190 * 432 / 1536 * 0.93))
fg.alpha_composite(s, ((432 - s.width) // 2, (432 - s.height) // 2))
fg.save(an / "icon_fg_432.png")
for f in sorted(O.glob("*.png")):
    print(f.name, Image.open(f).size, Image.open(f).mode, f.stat().st_size)
