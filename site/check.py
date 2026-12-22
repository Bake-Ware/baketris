#!/usr/bin/env python3
"""Checks the built page in dist/site: every file it refers to is there (the downloads excepted: they are
on the server beside it), nothing points off the site but the links to its source on GitHub, the videos are what phones' browsers play
(H.264 high or main, yuv420p, faststart; VP9 in WebM), and the sizes.

    python3 site/check.py
"""
import json
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "dist", "site")
HOST = "https://baketris.bake.systems/"
SOURCE = "https://github.com/Bake-Ware/baketris"           # the only links off the site: plain links, nothing loaded
V = re.search(r'^config/version="(.*)"', open(os.path.join(ROOT, "project.godot"), encoding="utf-8").read(), re.M).group(1)
ON_SERVER = {"baketris.apk"} | {"baketris-%s-%s" % (V, f) for f in ("android.apk", "windows-x86_64.zip", "macos.zip", "linux-x86_64.tar.gz", "deck.tar.gz")}

bad = []
html = open(os.path.join(OUT, "index.html"), encoding="utf-8").read()
css = open(os.path.join(OUT, "style.css"), encoding="utf-8").read()
js = open(os.path.join(OUT, "page.js"), encoding="utf-8").read()

refs = re.findall(r'(?:src|href|poster|srcset|data-sound-mp4|data-sound-webm|content)="([^"]+)"', html)
refs += re.findall(r'url\("?([^")]+)"?\)', css)
files = set()
for r in refs:
    if r.startswith("data:") or r.startswith("#"):
        continue
    if r.startswith(HOST):
        r = r[len(HOST):] or "index.html"
    elif r.startswith(SOURCE):
        continue
    elif re.match(r"^[a-z]+:", r) or r.startswith("//"):
        bad.append("points off the site: " + r)
        continue
    elif not re.search(r"\.[a-z0-9]+$", r):
        continue  # a meta content that is not a file
    r = r[2:] if r.startswith("./") else r
    r = r.removesuffix("?v=" + V)
    if "?" in r or "{" in r:
        bad.append("an odd name: " + r)
    files.add(r)
for f in ON_SERVER - {"baketris.apk"}:
    if not os.path.isfile(os.path.join(ROOT, "dist", V, f)):
        bad.append("not in dist/%s: %s" % (V, f))
for f in sorted(files):
    if f in ON_SERVER:
        if os.path.exists(os.path.join(OUT, f)):
            bad.append("a download was copied into dist/site: " + f)
        continue
    if not os.path.isfile(os.path.join(OUT, f)):
        bad.append("missing: " + f)
if re.search(r"https?://", js) or re.search(r"https?://", re.sub(r'url\("data:[^"]*"\)', "", css)):
    bad.append("a script or the stylesheet points off the site")

for f in sorted(os.listdir(os.path.join(OUT, "media"))):
    p = os.path.join(OUT, "media", f)
    if not f.endswith((".mp4", ".webm")):
        continue
    info = json.loads(subprocess.run(["ffprobe", "-v", "error", "-show_streams", "-show_format", "-of", "json", p],
                                     capture_output=True, text=True).stdout)
    for s in info["streams"]:
        if s["codec_type"] != "video":
            continue
        if f.endswith(".mp4"):
            ok = s["codec_name"] == "h264" and s.get("profile") in ("High", "Main") and s["pix_fmt"] == "yuv420p"
        else:
            ok = s["codec_name"] == "vp9" and s["pix_fmt"] == "yuv420p"
        print("  %-18s %-5s %-9s %-8s %dx%d %s fps %5.1f s %6.2f MB%s" % (
            f, s["codec_name"], s.get("profile", ""), s["pix_fmt"], s["width"], s["height"], s["r_frame_rate"].split("/")[0],
            float(info["format"]["duration"]), os.path.getsize(p) / 1e6, "" if ok else "   <-- BAD"))
        if not ok:
            bad.append("video: " + f)
    if f.endswith(".mp4"):
        head = open(p, "rb").read(4096)
        if head.find(b"moov") < 0 or (head.find(b"mdat") >= 0 and head.find(b"mdat") < head.find(b"moov")):
            bad.append("not faststart (moov not first): " + f)

total = 0
for dp, _, fs in os.walk(OUT):
    for f in fs:
        total += os.path.getsize(os.path.join(dp, f))
size = lambda f: os.path.getsize(os.path.join(OUT, f))
# what a phone's browser loads: the page, its images and fonts, every poster, the MP4s it plays
# (not the WebM copies, nor the sound version until it is asked for)
load = sum(size(f) for f in files if f not in ON_SERVER and not f.endswith((".webm", ".jpg", ".png", ".webp", ".ico"))
           and "sound" not in f)
load += sum(size(f) for f in ("art-tall.jpg", "logo.webp", "icon-192.png", "favicon-32.png"))
load += sum(size(os.path.join("media", f)) for f in os.listdir(os.path.join(OUT, "media")) if f.endswith(".jpg"))
print("dist/site in all: %.2f MB; a phone loads %.2f MB (+ %.2f MB if the sound is turned on); the hero %.2f MB"
      % (total / 1e6, load / 1e6, size("media/hero-sound.mp4") / 1e6, size("media/hero.mp4") / 1e6))
if size("media/hero.mp4") > 6e6:
    bad.append("the hero is over 6 MB")
if load > 25e6:
    bad.append("the page loads over 25 MB")
for b in bad:
    print("FAIL", b)
print("OK" if not bad else "%d problems" % len(bad))
sys.exit(1 if bad else 0)
