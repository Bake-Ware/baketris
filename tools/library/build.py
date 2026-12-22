#!/usr/bin/env python3
"""The library of songs behind FIND SONGS, from what tools/library/collect.py gathered:
    python3 -I tools/library/build.py RAW_DIR
RAW_DIR has raw.json and the files. Every piece goes through the game's own reader and arranger (build/player judge); what fails, is
dull or is there twice is left out. Writes dist/midi/ (index.json and the pieces, each named by the beginning of its SHA-256: a name
never changes what is in it), the list and the first shelf's pieces for the game itself (audio/library/), and dist/midi/SOURCES.txt."""
import collections, gzip, hashlib, json, os, pathlib, re, shutil, subprocess, sys, unicodedata
from datetime import date

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/library"))
import own as OWN
import shelves as SH

RAW = pathlib.Path(sys.argv[1]).resolve()
OUT = ROOT / "dist/midi"
GAME = ROOT / "audio/library"
LIC = {"Public domain tune, set for Baketris": ("OWN", "Public domain tune, set for Baketris", "https://creativecommons.org/publicdomain/mark/1.0/"),
    "Public Domain": ("PD", "Public domain", "https://creativecommons.org/publicdomain/mark/1.0/")}


def licence(x):
    n = x["licence"]
    if n not in LIC:
        LIC[n] = (re.sub(r"[^A-Z0-9.]", "", n.replace("CC ", "").upper()), n, x["licence_url"])
    return LIC[n][0]


def plain(s):
    s = "".join(c for c in unicodedata.normalize("NFD", s) if not unicodedata.combining(c)).lower()
    return " ".join(re.findall(r"[a-z0-9]+", s))


def judge(files):
    out = {}
    for k in range(0, len(files), 200):
        r = subprocess.run([str(ROOT / "build/player"), str(ROOT / "audio/voices.txt"), str(ROOT / "audio/styles.txt"), "judge", *files[k:k + 200]], capture_output=True, text=True, errors="replace", timeout=600)
        for l in r.stdout.splitlines():
            f = l.split("\t")
            if f[0] in out:
                continue
            out[f[0]] = None if len(f) < 17 else dict(bars=int(f[1]), bpm=float(f[2]), secs=float(f[3]), tune=int(f[4]), chords=int(f[8]), change=float(f[9]), sung=float(f[10]), reach=int(f[11]), tones=int(f[12]), held=float(f[13]), busy=float(f[14]), same=float(f[15]), free=f[16] == "1", key=f[17].split(",")[-1].strip() if len(f) > 17 else "")
    return out


def dull(j):
    """Why a piece is not for this game, or nothing."""
    if j is None: return "does not read"
    if j["free"]: return "no beat found"
    if j["bars"] < 8 or j["secs"] < 18: return "too short"
    if j["secs"] > 420: return "too long"
    if j["chords"] < 3 or j["tones"] < 4: return "too few chords or tones"
    if j["sung"] < 0.75: return "no tune for much of it"
    if j["busy"] < 0.4 or j["busy"] > 4.4: return "too slow or too busy a tune"
    if j["reach"] < 5: return "a tune of hardly any reach"
    if j["held"] > 40: return "long held notes"
    if j["same"] > 0.62: return "one note over and over"
    return ""


def tidy(x):
    t = re.sub(r"\s*\((?=[^)]*[-_0-9])[A-Za-z0-9 _.\-]+\)\s*$", "", x["title"]).strip(" .,")
    t = re.sub(r"\s+", " ", t)
    if t.isupper() and len(t) > 5: t = t.title()
    return SH.TITLES.get(x["title"], SH.TITLES.get(t, SH.TITLES.get(re.sub(r", no\. \d+$", "", t), t)))[:80]


def maker(c):
    c = re.sub(r"\s+", " ", c).strip(" .")
    p = plain(c)
    for k, v in SH.MAKERS:
        if re.search(k, p): return v
    return c.title() if c.isupper() else c


def main():
    raw = json.load(open(RAW / "raw.json"))
    for x in raw:
        x["path"] = str(next(p for p in (RAW / x["file"], RAW / "raw" / x["file"]) if p.exists()))
    raw = OWN.write(str(RAW / "own")) + raw                    # (the ones set for the game)
    j = judge([x["path"] for x in raw])
    left, keep = collections.Counter(), []
    seen = {}
    for x in raw:
        own = "path" in x and x["path"].startswith(str(RAW / "own"))
        why = "" if own and j[x["path"]] else dull(j[x["path"]])
        if not why and "1931" in json.dumps(x): why = "a hymn book of 1931, its copyright not certain"
        died = x.get("composer_died")
        if not why and died and died > date.today().year - 71: why = "composer not long enough gone"
        if not why and any(re.search(p, x["title"], re.I) for p in SH.NOT): why = "left out by hand"
        if why:
            left[why] += 1
            continue
        b = open(x["path"], "rb").read()
        h = hashlib.sha256(b).hexdigest()
        e = dict(t=tidy(x), c=maker(x["composer"]), y=str(x.get("year") or ""), i=x.get("instruments") or "", s=x["style"], n=round(j[x["path"]]["secs"]), l=licence(x), u=x["source_url"], f=h[:16] + ".mid", b=len(b))
        if not re.match(r"^(c\. ?)?\d{4}(-\d{2,4})?$", e["y"]): e["y"] = (re.findall(r"\d{4}", e["y"]) or [""])[0]
        if e["l"] not in ("PD", "OWN"): e["a"] = x["attribution"]
        e["_"] = dict(j[x["path"]], x=x, path=x["path"])
        if h in seen: left["the same file twice"] += 1; continue
        seen[h] = 1
        keep.append(e)
    # the same title by the same hand: the parts of one work get numbers; plain doubles go
    by = collections.defaultdict(list)
    for e in keep: by[(plain(e["t"]), e["c"])].append(e)
    out = []
    for (t, c), es in by.items():
        if len(es) > 1:
            u = []
            for e in es:
                if any(abs(e["n"] - q["n"]) <= 2 and abs(e["_"]["tune"] - q["_"]["tune"]) <= max(4, q["_"]["tune"] // 20) for q in u): left["there already"] += 1
                else: u.append(e)
            es = u
            if len(es) > 1:
                for k, e in enumerate([e for e in es if e["l"] != "OWN"]): e["t"] = "%s, no. %d" % (e["t"][:70], k + 1)
        out += es
    out.sort(key=lambda e: (plain(e["t"]), e["c"]))
    shelves, first = SH.fill(out, plain)
    for i in first: out[i]["t"] = re.sub(r", no\. \d+$", "", out[i]["t"])
    if OUT.exists(): shutil.rmtree(OUT)
    OUT.mkdir(parents=True)
    if GAME.exists(): shutil.rmtree(GAME)
    GAME.mkdir(parents=True)
    for e in out: shutil.copyfile(e["_"]["path"], OUT / e["f"])
    for i in first: shutil.copyfile(out[i]["_"]["path"], GAME / out[i]["f"])
    idx = dict(v=1, made=date.today().isoformat(), licences={c: [n, u] for c, n, u in LIC.values()}, shelves=shelves, songs=[{k: v for k, v in e.items() if k != "_" and v != ""} for e in out])
    s = json.dumps(idx, ensure_ascii=False, separators=(",", ":"))
    (OUT / "index.json").write_text(s)
    (OUT / "index.json.gz").write_bytes(gzip.compress(s.encode(), 9, mtime=0))       # (what the server sends as it is)
    (GAME / "index.json").write_text(s)
    names = {c: n for c, n, u in LIC.values()}
    with open(OUT / "SOURCES.txt", "w") as f:
        f.write("The pieces in Baketris's song library: each free to share, under the licence named. The files are as their makers published them.\n\n")
        for c, n, u in LIC.values(): f.write("%s: %s\n" % (n, u))
        f.write("\n")
        for e in out: f.write("%s  %s. %s%s. %s%s. %s\n" % (e["f"], e["t"], e["c"], ", " + e["y"] if e["y"] else "", names[e["l"]], ", " + e["a"] if e.get("a") else "", e["u"]))
    print("%d pieces, %.1f MB, index %d KB; first shelf %d (%d KB) in the game" % (len(out), sum(e["b"] for e in out) / 1e6, len(s) // 1024, len(first), sum(out[i]["b"] for i in first) // 1024))
    print("left out:", dict(left.most_common()))
    for n, ids in shelves: print("  %-12s %4d  %s" % (n, len(ids), ", ".join(out[i]["t"][:24] for i in ids[:7])))


main()
