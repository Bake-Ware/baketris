#!/usr/bin/env python3
"""Builds the download page into dist/site from site/ and the box art in dist/steam.

    python3 site/build.py

The footage (dist/site/media) is made by tools/record.sh and tools/encode_site.sh and is left as it
is; so are the small pictures of the themes and of the joins (tools/site_stills.sh). The APKs are not copied: on the server they sit beside index.html already
(./baketris-<version>-android.apk and ./baketris.apk).
Needs Pillow (with WebP) and fontTools.
"""
import os
import re
import shutil
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "site")
OUT = os.path.join(ROOT, "dist", "site")
ART = os.path.join(ROOT, "dist", "steam")
FONTS = os.path.join(ROOT, "assets", "fonts")
HEAVY = os.path.join(FONTS, "FiraSansCompressed-HeavyItalic.ttf")
COND = os.path.join(FONTS, "FiraSansCondensed-SemiBold.ttf")


def out(*p):
    path = os.path.join(OUT, *p)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def page_text():
    html = open(os.path.join(SRC, "index.html"), encoding="utf-8").read()
    css = open(os.path.join(SRC, "style.css"), encoding="utf-8").read()
    text = re.sub(r"<[^>]+>", " ", html) + " " + " ".join(re.findall(r'content:\s*"([^"]*)"', css))
    text = text.replace("&nbsp;", " ")
    # what page.js writes, and the whole printable ASCII range besides
    return text + "Sound on · tap to mute" + "".join(chr(c) for c in range(32, 127)) + "“”‘’–—…·↓ "


def fonts():
    chars = page_text()
    for src, name in ((HEAVY, "heavy.woff"), (COND, "cond.woff")):
        opts = subset.Options()
        opts.flavor = "woff"
        opts.layout_features = ["kern", "liga", "calt"]
        opts.name_IDs = ["*"]
        opts.notdef_outline = True
        f = TTFont(src)
        s = subset.Subsetter(opts)
        s.populate(text=chars)
        s.subset(f)
        f.flavor = "woff"
        f.save(out("fonts", name))
    shutil.copy(os.path.join(FONTS, "OFL.txt"), out("fonts", "OFL.txt"))


def logo():
    im = Image.open(os.path.join(ART, "logo.png")).convert("RGBA")
    box = im.getchannel("A").point(lambda a: 255 if a > 10 else 0).getbbox()
    im = im.crop(box)
    w = 900
    im = im.resize((w, round(im.height * w / im.width)), Image.LANCZOS)
    im.save(out("logo.webp"), "WEBP", quality=88, method=6)
    im.save(out("logo.png"), optimize=True)
    return im.size


def art():
    hero = Image.open(os.path.join(ART, "hero.png")).convert("RGB")
    # wide screens: the whole band
    hero.resize((1920, 620), Image.LANCZOS).save(out("art-wide.jpg"), quality=78, optimize=True, progressive=True)
    # phones: a square round the burst
    cx, side = 2900, hero.height
    x0 = max(0, min(hero.width - side, cx - side // 2))
    hero.crop((x0, 0, x0 + side, side)).resize((900, 900), Image.LANCZOS).save(
        out("art-tall.jpg"), quality=76, optimize=True, progressive=True)
    return hero


def og(hero):
    W, H = 1200, 630
    # cover 1200x630 from the band, the burst right of its middle
    h = hero.height
    w = round(h * W / H)
    x0 = max(0, min(hero.width - w, 2700 - w // 2))
    im = hero.crop((x0, 0, x0 + w, h)).resize((W, H), Image.LANCZOS)
    shade = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(shade)
    for y in range(H):  # darker in the middle band behind the logo, so it reads
        k = 1 - abs(y - H * 0.42) / (H * 0.6)
        d.line([(0, y), (W, y)], fill=(18, 6, 34, int(150 * max(0.0, k))))
    im = Image.alpha_composite(im.convert("RGBA"), shade)
    lg = Image.open(os.path.join(ART, "logo.png")).convert("RGBA")
    lg = lg.crop(lg.getchannel("A").point(lambda a: 255 if a > 10 else 0).getbbox())
    lw = 900
    lg = lg.resize((lw, round(lg.height * lw / lg.width)), Image.LANCZOS)
    im.alpha_composite(lg, ((W - lw) // 2, 70))
    # a line under it, in the game's lettering
    font = ImageFont.truetype(HEAVY, 54)
    text = "PHONES · PC · STEAM DECK · BROWSER"
    d = ImageDraw.Draw(im)
    tw = d.textlength(text, font=font)
    x, y = (W - tw) / 2, 70 + lg.height + 22
    glow = Image.new("RGBA", (W, H))
    ImageDraw.Draw(glow).text((x, y), text, font=font, fill=(0, 0, 0, 255), stroke_width=10, stroke_fill=(0, 0, 0, 255))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(8)))
    d.text((x, y), text, font=font, fill=(255, 243, 220, 255), stroke_width=4, stroke_fill=(20, 6, 0, 255))
    im.convert("RGB").save(out("og.jpg"), quality=84, optimize=True, progressive=True)


def icons():
    ic = Image.open(os.path.join(ART, "icon.png")).convert("RGBA")
    ic.resize((192, 192), Image.LANCZOS).save(out("icon-192.png"), optimize=True)
    ic.resize((32, 32), Image.LANCZOS).save(out("favicon-32.png"), optimize=True)
    # iOS ignores transparency: the icon on the page's night colour
    bg = Image.new("RGBA", (180, 180), (22, 10, 38, 255))
    bg.alpha_composite(ic.resize((180, 180), Image.LANCZOS))
    bg.convert("RGB").save(out("apple-touch-icon.png"), optimize=True)
    # browsers ask for /favicon.ico whatever the page says
    ic.save(out("favicon.ico"), sizes=[(16, 16), (32, 32), (48, 48)])


def names():
    """The game's own list of its themes."""
    src = open(os.path.join(ROOT, "view", "themes.gd"), encoding="utf-8").read()
    more = open(os.path.join(ROOT, "view", "more.gd"), encoding="utf-8").read()
    return re.findall(r'"([^"]+)"', re.search(r"const OLD_NAMES := \[(.*?)\]", src, re.S).group(1)) + re.findall(r'"name": "([^"]+)"', more)


# the eight of the new ones that the page shows large (tools/site_stills.py cuts them: new-<number>.webp)
EIGHT = {90: "Living muscle and cable, high over a city at night.", 91: "Clods of earth. A digger scoops the full line away.", 69: "Riveted plates and portholes, a long way down.",
         83: "Gold and coloured stone. Cleared lines go to sand.", 78: "Chrome, vinyl and a milkshake.", 86: "Seven snakes, and cobras that sway.",
         81: "Logs for the fire, and a fox who waits for a marshmallow.", 70: "Seven ghosts, and portraits that watch the piece."}


def eight(html):
    nm = names()
    return html.replace("<!-- eight -->", "\n".join('    <li><img src="new-%d.webp" width="600" height="450" loading="lazy" decoding="async" alt="The theme %s"><span><b>%s</b> %s</span></li>'
                                                    % (t, nm[t], nm[t].title(), s) for t, s in EIGHT.items()))


def wall(html):
    """The wall: a small picture of every theme (tools/site_stills.sh), each loaded as it comes near."""
    li = []
    for i, n in enumerate(names()):
        f = "themes/%02d.webp" % i
        w, h = Image.open(out(f)).size
        li.append('    <li><img src="%s" width="%d" height="%d" loading="lazy" decoding="async" alt="">%s</li>' % (f, w, h, n))
    return html.replace("<!-- themes -->", "\n".join(li))


VERSION = re.search(r'^config/version="(.*)"', open(os.path.join(ROOT, "project.godot"), encoding="utf-8").read(), re.M).group(1)


def sizes():
    """The downloads' sizes in MB, from dist/<version>, and what the browser version loads to start (as gzip: the live server sends that)."""
    d = os.path.join(ROOT, "dist", VERSION)
    mb = {}
    for f in os.listdir(d):
        m = re.match(r"baketris-[0-9.]+-(android|windows|macos|linux|deck)", f)
        if m:
            mb[m.group(1)] = round(os.path.getsize(os.path.join(d, f)) / 1e6)
    web = os.path.join(ROOT, "dist", "web")
    mb["play"] = round(sum(os.path.getsize(os.path.join(web, f)) for f in os.listdir(web) if f.endswith(".gz")) / 1e6)
    return mb


def fill(html):
    """{V} and {MB:android}: the version, and a download's size."""
    mb = sizes()
    return re.sub(r"\{MB:(\w+)\}", lambda m: str(mb[m.group(1)]), html).replace("{V}", VERSION)


def stamp(html, css):
    """?v=VERSION on the page's own files, so that a new version's are asked for at once (pictures and films keep their names)."""
    own = r"(style\.css|page\.js|fonts/[a-z]+\.woff)"
    return re.sub(r'((?:href|src)=")%s"' % own, r"\1\2?v=%s\"" % VERSION, html), re.sub(r'(url\("?)%s("?\))' % own, r"\1\2?v=%s\3" % VERSION, css)


def main():
    if not os.path.isdir(os.path.join(OUT, "media")):
        sys.exit("dist/site/media is missing: run tools/record.sh and tools/encode_site.sh first")
    for f in ("index.html", "style.css", "page.js"):
        shutil.copy(os.path.join(SRC, f), out(f))
    fonts()
    size = logo()
    html = open(out("index.html"), encoding="utf-8").read()
    html = re.sub(r'(class="logo" src="logo.png" )width="\d+" height="\d+"', r'\1width="%d" height="%d"' % size, html)
    html, css = stamp(fill(wall(eight(html))), open(os.path.join(SRC, "style.css"), encoding="utf-8").read())
    open(out("index.html"), "w", encoding="utf-8").write(html)
    open(out("style.css"), "w", encoding="utf-8").write(css)
    og(art())
    icons()
    total = 0
    for dp, _, fs in os.walk(OUT):
        for f in sorted(fs):
            total += os.path.getsize(os.path.join(dp, f))
    print("dist/site: %.2f MB" % (total / 1e6))


if __name__ == "__main__":
    main()
