#!/usr/bin/env python3
"""Collects free-to-share MIDI files, with their licences, for the song library.

    python3 -I tools/library/collect.py              everything: fetch, then write raw.json
    python3 -I tools/library/collect.py mutopia      only one source (mutopia, openhymnal, commons)
    python3 -I tools/library/collect.py index        no network: write raw.json from what is there

Everything fetched is kept under scratch/midi/library/raw/ and never asked for again, so a run
that was stopped simply goes on. Downloaded files are untrusted: they are only read as bytes,
archives are read in memory, and every name on the disk is made here, not taken from outside.

The sources, their terms and what is left out are described in scratch/midi/library/SOURCES.md.
"""
import collections
import hashlib
import html
import io
import json
import os
import re
import sys
import tarfile
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LIB = os.path.join(ROOT, "scratch", "midi", "library")
RAW = os.path.join(LIB, "raw")
AGENT = "midi-library-collector/1.0"

MAX_MIDI = 400_000          # bytes; bigger files are left out
LAST_DEATH = 1955           # life + 70 years: a composer who died later is left out
LAST_PRINT = 1930           # 95 years after publication (USA): later works are left out

# Seconds between two requests to one host. ibiblio's robots.txt asks for 2. Wikimedia's file
# server lets clients that name no contact have about ten files in ten minutes, whatever the pace
# (then 429 and a wait of ten more), so its files come very slowly. Whoever runs this for themself
# may put their own contact into AGENT, as Wikimedia asks, and set 1 or 2 seconds here.
DELAY = {"www.ibiblio.org": 2.0, "upload.wikimedia.org": 65.0, "commons.wikimedia.org": 2.0}
HOSTS = {"www.mutopiaproject.org", "www.ibiblio.org", "codeload.github.com", "openhymnal.org",
         "commons.wikimedia.org", "upload.wikimedia.org"}

CC = "https://creativecommons.org/"
PD_MARK = CC + "publicdomain/mark/1.0/"
last_request = {}
refused = collections.Counter()
left_out = collections.defaultdict(list)      # reason -> titles, for the report


# ---------------------------------------------------------------- fetching

def fetch(url, path, limit=20_000_000):
    """The bytes of url, from raw/<path> if it is there. None if the server says it has no such file."""
    full = os.path.join(RAW, path)
    if os.path.exists(full):
        with open(full, "rb") as f:
            return f.read()
    if os.path.exists(full + ".missing") or OFFLINE:
        return None
    host = urllib.parse.urlsplit(url).hostname
    if not url.startswith("https://") or host not in HOSTS:
        raise ValueError("not one of our hosts: " + url)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    for attempt in range(5):
        wait = last_request.get(host, 0) + DELAY.get(host, 0.6) - time.monotonic()
        if wait > 0:
            time.sleep(wait)
        last_request[host] = time.monotonic()
        try:
            request = urllib.request.Request(url, headers={"User-Agent": AGENT})
            with urllib.request.urlopen(request, timeout=60) as answer:
                if urllib.parse.urlsplit(answer.url).hostname not in HOSTS:
                    raise ValueError("sent to another host: " + answer.url)
                data = answer.read(limit + 1)
            if len(data) > limit:
                print("too big:", url)
                return None
            with open(full + ".part", "wb") as f:
                f.write(data)
            os.replace(full + ".part", full)
            return data
        except urllib.error.HTTPError as e:
            if e.code in (404, 410):
                open(full + ".missing", "w").close()
                return None
            if e.code not in (429, 500, 502, 503, 504):
                print(e.code, url)
                return None
            pause = e.headers.get("Retry-After", "")
            if e.code == 429:                   # too fast for them: wait as told, then go slower
                DELAY[host] = DELAY.get(host, 0.6) * 1.5
                refused[host] += 1
                print("429 from %s, waiting %s s, then one request in %.0f s" % (host, pause or "60", DELAY[host]), flush=True)
                if refused[host] > 4:
                    raise SystemExit("%s keeps refusing; run this again another day" % host)
            time.sleep(int(pause) + 5 if pause.isdigit() else 60 * (attempt + 1))
        except (urllib.error.URLError, TimeoutError, ConnectionError) as e:
            print("again:", e, url)
            time.sleep(15 * (attempt + 1))
    print("given up:", url)
    return None


# ---------------------------------------------------------------- small helpers

def text(fragment):
    """HTML to plain text."""
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", fragment))).strip()


def slug(s, length=48):
    s = s.replace("ß", "ss").replace("ø", "o").replace("Ø", "O").replace("ł", "l").replace("æ", "ae")
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode().lower().replace("'", "")
    return re.sub(r"[^a-z0-9]+", "-", s)[:length].strip("-")


def midi_facts(data):
    """(notes, seconds) of a Standard MIDI File, or None if it is not one."""
    if data[:4] != b"MThd" or len(data) < 22:
        return None
    ticks = int.from_bytes(data[12:14], "big")
    if ticks == 0 or ticks & 0x8000:
        return None
    pos, notes, end, tempos = 8 + int.from_bytes(data[4:8], "big"), 0, 0, [(0, 500000)]
    try:
        while pos + 8 <= len(data):
            size = int.from_bytes(data[pos + 4:pos + 8], "big")
            track, kind = data[pos + 8:pos + 8 + size], data[pos:pos + 4]
            pos += 8 + size
            if kind != b"MTrk":
                continue
            i = now = status = 0

            def number():
                nonlocal i
                value = 0
                while True:
                    byte = track[i]
                    i += 1
                    value = value << 7 | byte & 0x7F
                    if byte < 0x80:
                        return value
            while i < len(track):
                now += number()
                if track[i] >= 0x80:
                    status = track[i]
                    i += 1
                if status == 0xFF:
                    meta = track[i]
                    i += 1
                    n = number()
                    if meta == 0x51 and n == 3:
                        tempos.append((now, int.from_bytes(track[i:i + 3], "big")))
                    i += n
                    if meta == 0x2F:
                        break
                elif status in (0xF0, 0xF7):
                    i += number()
                elif status >> 4 in (0xC, 0xD):
                    i += 1
                elif status >= 0x80:
                    if status >> 4 == 9 and track[i + 1]:
                        notes += 1
                        end = max(end, now)
                    i += 2
                else:
                    return None
    except IndexError:
        return None
    tempos.sort()
    seconds = 0.0
    for (start, tempo), (stop, _) in zip(tempos, tempos[1:] + [(end, 0)]):
        seconds += max(0, min(stop, end) - start) * tempo / ticks / 1e6
    return notes, round(seconds, 1)


def keep(entries, data, path, **facts):
    """Adds one file to the list if it is a MIDI file of a sensible size with some music in it."""
    label = facts["source"] + ": " + facts["title"]
    if len(data) > MAX_MIDI:
        left_out["over 400 kB"].append(label)
        return
    midi = midi_facts(data)
    if midi is None or midi[0] < 16 or midi[1] < 8:
        left_out["not a MIDI file, or under 16 notes or 8 seconds"].append(label)
        return
    digest = hashlib.sha256(data).hexdigest()
    if any(e["sha256"] == digest for e in entries):
        left_out["the same file twice"].append(label)
        return
    entry = dict(facts, file=path, sha256=digest, bytes=len(data), notes=midi[0], seconds=midi[1])
    entries.append(entry)


# ---------------------------------------------------------------- Mutopia

MUTOPIA = "https://www.mutopiaproject.org/"
MIRROR = "https://www.ibiblio.org/pub/multimedia/mutopia/"
MIRROR_UNTIL = "2010/12/21"       # the mirror stopped there; what is older is identical on it
LICENCES = {
    "Public Domain": ("Public Domain", CC + "licenses/publicdomain/"),
    "Creative Commons Attribution 2.5": ("CC BY 2.5", CC + "licenses/by/2.5/"),
    "Creative Commons Attribution 3.0": ("CC BY 3.0", CC + "licenses/by/3.0/"),
    "Creative Commons Attribution 4.0": ("CC BY 4.0", CC + "licenses/by/4.0/"),
    "Creative Commons Attribution-ShareAlike 1.0": ("CC BY-SA 1.0", CC + "licenses/by-sa/1.0/"),
    "Creative Commons Attribution-ShareAlike 2.0": ("CC BY-SA 2.0", CC + "licenses/by-sa/2.0/"),
    "Creative Commons Attribution-ShareAlike 2.5": ("CC BY-SA 2.5", CC + "licenses/by-sa/2.5/"),
    "Creative Commons Attribution-ShareAlike 3.0": ("CC BY-SA 3.0", CC + "licenses/by-sa/3.0/"),
    "Creative Commons Attribution-ShareAlike 4.0": ("CC BY-SA 4.0", CC + "licenses/by-sa/4.0/"),
}
# A file in an archive that holds one instrument's part and not the whole score.
PART = re.compile(
    r"(?i)viol[aei]|vln|vla|vlc|cell[oi]|contrabbass|bass[oi]?(?![a-z])|double.?bass|flaut|flute|obo[ei]|clarin|fagott|bassoon|"
    r"corn[io]|horn(?!pipe)|tromb|trumpet|timpani|continuo|recorder|soprano|(?<![a-z])(alto|tenor[ei]?|cembalo|guitar\d|arpa|mand\d?(?!ol))|part(?![a-z])")


def mutopia_pieces():
    """The site's own listing, ten pieces a page: title, composer, licence, links, and the piece's number."""
    pieces, start = {}, 0
    while True:
        page = fetch(MUTOPIA + "cgibin/make-table.cgi?startat=%d" % start, "mutopia/list/%04d.html" % start)
        blocks = (page or b"").decode("utf-8", "replace").split('<table class="table-bordered result-table">')[1:]
        for block in blocks:
            cells = re.findall(r"<td>(.*?)</td>", block, re.S)
            number = re.search(r"piece-info\.cgi\?id=(\d+)", block)
            link = re.search(r'href="https://www\.mutopiaproject\.org/ftp/([A-Za-z0-9_.,+/-]+(?:\.midi?|-mids\.zip))"', block)
            if len(cells) < 14 or not number:
                continue
            c = [text(x) for x in cells]
            pieces[int(number[1])] = dict(
                title=c[0], composer=re.sub(r"^by ", "", c[1]), opus=c[2], poet=c[3],
                instruments=re.sub(r"^for ", "", c[4]), date=c[5], style=c[6], arranger=c[7],
                edition=c[8], licence=c[9], updated=c[11], midi=link[1] if link else "")
        if len(blocks) < 10:
            return pieces
        start += 10


def mutopia_headers():
    """Typesetter, arranger and the composer's full name from the LilyPond headers, all from one archive."""
    data = fetch("https://codeload.github.com/MutopiaProject/MutopiaProject/tar.gz/refs/heads/master",
                 "mutopia/repo.tar.gz", 60_000_000)
    found = {}
    if not data:
        return found
    field = re.compile(r'^\s*(\w+)\s*=\s*"((?:[^"\\]|\\.)*)"', re.M)
    with tarfile.open(fileobj=io.BytesIO(data)) as archive:      # read in memory, nothing is unpacked
        for member in archive:
            if member.isfile() and "/ftp/" in member.name and member.name.endswith((".ly", ".ily")):
                source = archive.extractfile(member).read().decode("utf-8", "replace")
                number = re.search(r"Mutopia-\d{4}/\d\d/\d\d-(\d+)", source)
                if number:
                    header = {}
                    for key, value in field.findall(source):
                        header.setdefault(key, value.replace('\\"', '"').strip())
                    if len(header) > len(found.get(int(number[1]), {})):
                        found[int(number[1])] = header
    return found


def same_person(name, typesetter):
    """True if a typesetter has the composer's surname and first initial: they typeset their own piece."""
    words = [w for w in re.split(r"[^a-z]+", slug(re.sub(r"\(.*?\)", "", name), 200)) if w]
    others = [w for w in re.split(r"[^a-z]+", slug(typesetter, 200)) if w]
    return len(words) > 1 and words[-1] in others and any(
        w[0] == words[0][0] for w in others if w != words[-1])


def death_year(name):
    """The year of death in "J. S. Bach (1685-1750)"; None if there is none."""
    years = re.findall(r"(?<!\d)1\d{3}|20\d\d", " ".join(re.findall(r"\(([^)]*)\)", name)))
    return int(years[-1]) if len(years) > 1 or years and re.search(r"[d†]\.?\s*\d|–\s*\d|-\s*\d", name) else None


ANONYMOUS = re.compile(r"(?i)\b(anonymous|traditional|unknown|various)\b")


# The site and the project's repository name two different kinds of licence for these.
CONFLICTS = {741, 1645}


def too_recent(piece, header):
    """Why a composition may still be protected, or None."""
    composer, typesetter = piece["composer"], header.get("maintainer", "")
    if composer and same_person(composer, typesetter):
        return None                                      # the composer released it themself
    died = death_year(composer)
    old = re.search(r"\([^)]*\b1[4-7][\d?]{2}", composer) or composer.startswith("P. Nicolai")    # "(c.1750)"
    if died is None and not old and not ANONYMOUS.search(composer):
        return "composer's dates not known"
    if died and died > LAST_DEATH:
        return "composer died after 1955"
    for other in (piece["poet"], piece["arranger"], header.get("arranger", ""), header.get("poet", "")):
        if (death_year(other) or 0) > LAST_DEATH:
            return "arranger or poet died after 1955"
    years = [int(y) for y in re.findall(r"(?<!\d)(?:1[0-9]|20)\d\d(?!\d)", piece["date"])]
    if years and min(years) > LAST_PRINT and not ANONYMOUS.search(composer):
        return "published after 1930"
    return None


# Well-known people whose headers have only initials, or an odd spelling.
SPELLED = {
    "F. Liszt": "Franz Liszt", "G. Verdi": "Giuseppe Verdi", "G. Gershwin": "George Gershwin", "G. Rossini": "Gioachino Rossini",
    "J. Strauss Jr.": "Johann Strauss II", "M. Mussorgsky": "Modest Mussorgsky", "N. Rimsky-Korsakov": "Nikolai Rimsky-Korsakov",
    "F. Couperin": "François Couperin", "J. Stainer": "John Stainer", "C. Czerny": "Carl Czerny", "M. Bruch": "Max Bruch",
    "C. L. Hanon": "Charles-Louis Hanon", "E. Humperdinck": "Engelbert Humperdinck", "J.-B. Lully": "Jean-Baptiste Lully",
    "T. Arne": "Thomas Arne", "T. Morley": "Thomas Morley", "M.-A. Charpentier": "Marc-Antoine Charpentier",
    "J. A. Hasse": "Johann Adolph Hasse", "G. B. Pergolesi": "Giovanni Battista Pergolesi", "D. Bortniansky": "Dmitry Bortniansky",
    "L. M. Gottschalk": "Louis Moreau Gottschalk", "G. B. Martini": "Giovanni Battista Martini", "C. Janequin": "Clément Janequin",
    "J. L. Dussek": "Jan Ladislav Dussek", "F.-J. Gossec": "François-Joseph Gossec", "E. N. Méhul": "Étienne Méhul",
    "M. Ippolitov-Ivanov": "Mikhail Ippolitov-Ivanov", "G. Giordano": "Giuseppe Giordano", "D. D. Emmett": "Daniel Decatur Emmett",
    "Jeremiah Inalls": "Jeremiah Ingalls", "Johann Cruger": "Johann Crüger", "August KUHNEL": "August Kühnel",
    "Ludwig MINKUS": "Ludwig Minkus", "Saverio MERCADANTE": "Saverio Mercadante", "Bela Bartok": "Béla Bartók",
    "Cesar Franck": "César Franck", "Frederic Chopin": "Frédéric Chopin", "Georg Friedrich Händel": "George Frideric Handel",
    "John Hatton ?--": "John Hatton", "Stephen C. Foster": "Stephen Foster", "Felix Mendelssohn Bartholdy": "Felix Mendelssohn",
    "Franz Xavier Gruber": "Franz Xaver Gruber", "Sir Arthur Sullivan": "Arthur Sullivan", "Mateo Carcassi": "Matteo Carcassi"}


def full_names(pieces, headers):
    """The listing says "S. Joplin (1868-1917)", the headers anything from "by SCOTT JOPLIN." on.
    For each composer of the listing: the full name that the headers use most."""
    found = collections.defaultdict(collections.Counter)
    for number, piece in pieces.items():
        surname = slug(re.sub(r"\s*\(.*?\)", "", piece["composer"])).split("-")[-1]
        name = re.sub(r"\s*[(,\d].*", "", headers.get(number, {}).get("composer", "")).strip()
        name = re.sub(r"(?i)^(by|composed by|music by|von|di|de)\s+", "", name).strip(" .:")
        words = name.split()
        if "\\" in name or not 2 <= len(words) <= 5 or slug(name).split("-")[-1] != surname:
            continue
        if name.isupper():
            name = name.title()
        if len(words[0].strip(".")) > 2:
            found[piece["composer"]][name] += 1
    return {listed: names.most_common(1)[0][0] for listed, names in found.items()}


def mutopia(entries):
    pieces, headers = mutopia_pieces(), mutopia_headers()
    names = full_names(pieces, headers)
    print("Mutopia:", len(pieces), "pieces listed,", len(headers), "headers")
    for done, number in enumerate(sorted(pieces)):
        piece, header = pieces[number], headers.get(number, {})
        label = "Mutopia %d: %s, %s" % (number, piece["title"], piece["composer"])
        if piece["licence"] not in LICENCES:
            left_out["licence missing or not known: " + piece["licence"]].append(label)
            continue
        reason = "two different licences stated" if number in CONFLICTS else too_recent(piece, header)
        if reason:
            left_out[reason].append(label)
            continue
        if not piece["midi"] or ".." in piece["midi"]:
            left_out["no MIDI file offered"].append(label)
            continue
        kind = ".zip" if piece["midi"].endswith(".zip") else ".mid"
        path, data = "mutopia/files/%d%s" % (number, kind), None
        if piece["updated"] <= MIRROR_UNTIL:
            data = fetch(MIRROR + piece["midi"], path)
        if data is None:
            try:      # not on the mirror: from the site itself
                os.remove(os.path.join(RAW, path + ".missing"))
            except FileNotFoundError:
                pass
            data = fetch(MUTOPIA + "ftp/" + piece["midi"], path)
        if done % 100 == 0:
            print("  ", done, "of", len(pieces), flush=True)
        if data is None:
            left_out["file not on the server"].append(label)
            continue
        licence, licence_url = LICENCES[piece["licence"]]
        if not header.get("maintainer"):         # a few headers lack it; the piece's RDF file has it
            rdf = fetch(MUTOPIA + "ftp/" + re.sub(r"(-mids\.zip|\.midi?)$", ".rdf", piece["midi"]),
                        "mutopia/rdf/%d.rdf" % number)
            named = re.search(r"<mp:maintainer>(.*?)</mp:maintainer>", (rdf or b"").decode("utf-8", "replace"), re.S)
            header["maintainer"] = text(named[1]) if named else ""
        typesetter = re.sub(r"\s*[<(]?\S+@\S+[>)]?", "", header.get("maintainer", "")).strip()
        if not typesetter and licence != "Public Domain":
            left_out["nobody named to credit"].append(label)
            continue
        composer = names.get(piece["composer"]) or re.sub(r"\s*\(.*?\)", "", piece["composer"]).strip()
        composer = SPELLED.get(composer, composer)
        facts = dict(
            composer=composer, composer_dates="".join(re.findall(r"\(([^)]*)\)", piece["composer"])[:1]),
            composer_died=death_year(piece["composer"]), opus=piece["opus"], poet=piece["poet"],
            arranger=piece["arranger"] or header.get("arranger", ""), year=piece["date"],
            instruments=piece["instruments"], style=piece["style"], licence=licence, licence_url=licence_url,
            attribution="%s / The Mutopia Project" % typesetter if typesetter else "The Mutopia Project",
            source="Mutopia", source_url=MUTOPIA + "cgibin/piece-info.cgi?id=%d" % number,
            midi_url=MUTOPIA + "ftp/" + piece["midi"])
        base = slug(composer.split(" ")[-1] + " " + piece["title"], 40) + "-m%d" % number
        if kind == ".mid":
            keep(entries, data, "raw/" + path, id=base, title=piece["title"], **facts)
            continue
        inside = list(unzip(data, label))
        ensemble = re.search(r"(?i),|\d |orchestra|quartet|quintet|sextet|trio|ensemble|strings|satb|voices|choir|chorus",
                             piece["instruments"])
        has_score = any("score" in name.lower() for name, _ in inside)
        for index, (name, part) in enumerate(inside, 1):
            if "score" not in name.lower() and len(inside) > 1 and (
                    has_score or ensemble and PART.search(name) and not re.search(r"(?i)all|full|tutti|chor", name)):
                left_out["one player's part of a bigger piece"].append(label + ", " + name)
                continue
            inner = "mutopia/files/%d/%02d.mid" % (number, index)
            os.makedirs(os.path.dirname(os.path.join(RAW, inner)), exist_ok=True)
            with open(os.path.join(RAW, inner), "wb") as f:
                f.write(part)
            keep(entries, part, "raw/" + inner, id="%s-%02d" % (base, index),
                 title="%s (%s)" % (piece["title"], name), **facts)


def unzip(data, label):
    """The MIDI files in an archive, read in memory: (name without its folder, bytes)."""
    try:
        with zipfile.ZipFile(io.BytesIO(data)) as archive:
            for info in sorted(archive.infolist(), key=lambda i: i.filename)[:500]:
                name = info.filename.replace("\\", "/").split("/")[-1]
                if name.lower().endswith((".mid", ".midi")) and info.file_size <= 2_000_000:
                    yield re.sub(r"[^\w .,()-]", "_", name.rsplit(".", 1)[0]), archive.read(info)
    except (zipfile.BadZipFile, RuntimeError, NotImplementedError, zipfile.zlib.error) as e:
        left_out["broken archive"].append("%s: %s" % (label, e))


# ---------------------------------------------------------------- The Open Hymnal Project

HYMNAL = "https://openhymnal.org/"
HYMNAL_EDITION = "2026.11"
# Names in the music or setting credits that rule a hymn out: died after 1955, or a modern
# arranger for whom the page says "public domain" but gives no release by the arranger.
HYMNAL_NOT = re.compile(
    r"Vaughan Williams|Sibelius|Bennard|Barnes|Willan|Whittle Moody|Paxton|Wingard|Murphy|Strong|"
    r"Dewey|Runyan|Gregory L|Ilori|Medcalf|Jeater|James W\. Wood")


def openhymnal(entries):
    base = HYMNAL + "OpenHymnal" + HYMNAL_EDITION
    midis = fetch(base + "-midi.zip", "openhymnal/midi.zip")
    sources = fetch(base + "-abc.zip", "openhymnal/abc.zip")
    if not midis or not sources:
        return
    midis, sources = zipfile.ZipFile(io.BytesIO(midis)), zipfile.ZipFile(io.BytesIO(sources))
    names = {re.sub(r".*/", "", n)[:-4]: n for n in midis.namelist() if n.endswith(".mid")}
    for member in sorted(sources.namelist()):
        name = re.sub(r".*/", "", member)[:-4]
        if name not in names:
            continue
        lines = sources.read(member).decode("latin-1").splitlines()
        credit = " ".join(line[2:].strip() for line in lines if line.startswith("C:"))
        title = next((line[2:].strip() for line in lines if line.startswith("T:")), name)
        label = "Open Hymnal %s: %s" % (name[:3], title)
        music = re.search(r"Music(?: and Setting)?:?(.*?)(?=copyright:|$)", credit, re.I)
        rights = re.sub(r"This\s+score is.*", "", " ".join(re.findall(r"copyright:(.*)", credit, re.I))).strip()
        music = music[1].strip() if music else ""
        # Words are not in the MIDI files, so only the tune and its setting count.
        free = (re.match(r"public domain", rights, re.I) or re.match(r"music and setting public domain", rights, re.I)
                or re.search(r"Music and Setting: public domain", rights))
        if not free:
            left_out["Open Hymnal: tune or setting not public domain"].append(label)
            continue
        released = re.search(r"released (in)?to the public domain by|placed into the public domain by", rights)
        years = [int(y) for y in re.findall(r"(?<!\d)(?:1[4-9]|20)\d\d(?!\d)", music)]
        # 1931: the Evangelical Lutheran Hymn-Book, which the project states to be public domain.
        if HYMNAL_NOT.search(music) or "The English Hymnal" in music and "Woodward" not in music:
            left_out["Open Hymnal: composer or arranger died after 1955, or not released by them"].append(label)
            continue
        if years and max(years) > 1931 and not released and "Dumont" not in music:
            left_out["Open Hymnal: setting published after 1931"].append(label)
            continue
        data = midis.read(names[name])
        path = "openhymnal/files/%s.mid" % slug(name, 80)
        os.makedirs(os.path.join(RAW, "openhymnal", "files"), exist_ok=True)
        with open(os.path.join(RAW, path), "wb") as f:
            f.write(data)
        tune, setting = (re.split(r"\s*Setting:\s*", music, maxsplit=1) + [""])[:2]
        # "'Antioch' George F. Handel, 1741." -> the part after the tune's name
        who = re.sub(r"^(?:\s*(?:or\s+)?'[^']*'\s*,?)+", "", tune).strip(" .")
        who = re.sub(r"^(\(first half\)|by|attr\.|(?:pieced|adapted)( together)? from) ", "", who)
        composer = re.split(r",?\s*(?:circa |before |c\. ?)?\d{4}|;|\.? found in | from | \($", who, flags=re.I)[0]
        composer = re.split(r", (?:unknown|first|attr)", composer)[0].strip(" .,(")
        if not composer or re.match(r"(?i)from |found |trad|ancient|german|silesian|latin|1\dth|proper|medieval|welsh|american|"
                                    r"pieced|english|french|day's|klug|strassburg|unknown|william daman's", composer):
            composer = "Felix Mendelssohn" if "Mendelssohn" in who else "Traditional"
        if "Handel" in who:
            composer = "George Frideric Handel"
        carol = name[:3] == "040" or "053" <= name[:3] <= "084"          # the hymnal's Christmas pages
        keep(entries, data, "raw/" + path, id="hymn-%s-%s" % (slug(title, 36), name[:3]), title=title,
             composer=composer, composer_dates="",
             composer_died=None, opus="", poet="", arranger=setting.strip(" ."),
             year=str(years[0]) if years else "", instruments="Four-part choir or organ", style="Christmas" if carol else "Hymn",
             licence="Public Domain", licence_url=PD_MARK, attribution="The Open Hymnal Project (Brian J. Dumont)",
             source="Open Hymnal", source_url=HYMNAL, midi_url=base + "-midi.zip", credits=credit)


# ---------------------------------------------------------------- Wikimedia Commons

COMMONS = "https://commons.wikimedia.org/"
# Commons mixes real pieces with interval examples, copies from other sites and quotes from pop
# songs. So only files by people who say they made the file themself AND released it themself are
# taken, and apart from Peter Gerloff's (whose credits are complete) only pieces picked by hand:
#   uploader: {file name without .mid: (title, composer, dates, year, style)}
PICKED = {
    "Berndkru": {
        "Beethoven Waldstein 1st movement": ("Waldstein Sonata, 1st movement", "Ludwig van Beethoven", "1770-1827", "1804", "Classical"),
        "Beethoven Waldstein 2nd movement": ("Waldstein Sonata, 2nd movement", "Ludwig van Beethoven", "1770-1827", "1804", "Classical"),
        "Beethoven Waldstein 3rd movement": ("Waldstein Sonata, 3rd movement", "Ludwig van Beethoven", "1770-1827", "1804", "Classical"),
        "Grieg Lyric Pieces Kobold": ("Puck (Kobold), Lyric Pieces op. 71", "Edvard Grieg", "1843-1907", "1901", "Romantic"),
        "Grieg Lyric Pieces Voeglein": ("Little Bird (Vöglein), Lyric Pieces op. 43", "Edvard Grieg", "1843-1907", "1886", "Romantic"),
        "Grieg Lyric Pieces Wedding": ("Wedding Day at Troldhaugen", "Edvard Grieg", "1843-1907", "1896", "Romantic"),
        "Schubert Impromptus D899 No 2": ("Impromptu in E flat, D 899 no. 2", "Franz Schubert", "1797-1828", "1827", "Romantic"),
        "Schubert Impromptus D899 No 4": ("Impromptu in A flat, D 899 no. 4", "Franz Schubert", "1797-1828", "1827", "Romantic"),
        "Schubert Wanderer D760 No 1": ("Wanderer Fantasy, 1st movement", "Franz Schubert", "1797-1828", "1822", "Romantic"),
        "Schubert Wanderer D760 No 2": ("Wanderer Fantasy, 2nd movement", "Franz Schubert", "1797-1828", "1822", "Romantic"),
        "Schubert Wanderer D760 No 3": ("Wanderer Fantasy, 3rd movement", "Franz Schubert", "1797-1828", "1822", "Romantic"),
        "Schubert Wanderer D760 No 4": ("Wanderer Fantasy, 4th movement", "Franz Schubert", "1797-1828", "1822", "Romantic"),
    },
    "Accantus": {n: (n, "Traditional (Poland)", "", "", "Christmas") for n in (
        "Dzisiaj w Betlejem", "Gdy się Chrystus rodzi", "Gdy śliczna Panna", "Jezus malusieńki", "Lulajże, Jezuniu",
        "Oj, maluśki, maluśki", "Przybieżeli do Betlejem", "Pójdźmy wszyscy do stajenki", "W żłobie leży",
        "Wśród nocnej ciszy")} | {"Mizerna, cicha": ("Mizerna, cicha", "Jan Gall", "1856-1912", "", "Christmas")},
    "Adam Cuerden": {
        "Frog Legs Rag 4": ("Frog Legs Rag", "James Scott", "1885-1938", "1906", "Ragtime"),
        "Little Maid of Arcadee": ("Little Maid of Arcadee", "Arthur Sullivan", "1842-1900", "1872", "Song")},
    "Alfi51": {
        "Bethena": ("Bethena", "Scott Joplin", "1868-1917", "1905", "Ragtime"),
        "Elite+Syncopations": ("Elite Syncopations", "Scott Joplin", "1868-1917", "1902", "Ragtime")},
    "AugPi": {"Buxtehude -- Variations on an Aria by Lully (Rofilis)":
        ("Variations on an Aria by Lully (Rofilis)", "Dietrich Buxtehude", "1637-1707", "", "Baroque")},
    "Baruto Hernandez~commonswiki": {"Moonlite":
        ("Moonlight Sonata, 3rd movement", "Ludwig van Beethoven", "1770-1827", "1801", "Classical")},
    "Beeswaxcandle": {"Cox and Box Overture": ("Cox and Box, Overture", "Arthur Sullivan", "1842-1900", "1866", "Song")},
    "D. Benjamin Miller": {
        "Jephte - Plorate filii Israel": ("Plorate filii Israel (Jephte)", "Giacomo Carissimi", "1605-1674", "1648", "Baroque")},
    "Daniel Newman": {
        "Byrd - 1. The marche before the battell": ("The Marche before the Battell", "William Byrd", "1540-1623", "1591", "Renaissance"),
        "Byrd - 2. The battell": ("The Battell", "William Byrd", "1540-1623", "1591", "Renaissance"),
        "Byrd - 3. The galliarde for the victorie": ("The Galliarde for the Victorie", "William Byrd", "1540-1623", "1591", "Renaissance")},
    "Denelson83": {"O Canada": ("O Canada", "Calixa Lavallée", "1842-1891", "1880", "Anthem")},
    "FastilyClone": {"Organ-BWV%d" % n: ("Chorale Prelude BWV %d" % n, "Johann Sebastian Bach", "1685-1750", "1739", "Baroque")
                     for n in (685, 686, 688, 689)},
    "Ixnay": {"Alouette (french song)": ("Alouette", "Traditional (France)", "", "", "Folk")},
    "Kildwyke": {"College Hornpipe": ("The College Hornpipe (Sailor's Hornpipe)", "Traditional (England)", "", "1797", "Folk")},
    "Michael Bednarek": {
        "A Maiden's Prayer": ("A Maiden's Prayer", "Tekla Bądarzewska", "1834-1861", "1856", "Romantic"),
        "Beethoven Op. 33 no. 1": ("Bagatelle op. 33 no. 1", "Ludwig van Beethoven", "1770-1827", "1802", "Classical"),
        "Beethoven Op. 33 no. 4": ("Bagatelle op. 33 no. 4", "Ludwig van Beethoven", "1770-1827", "1802", "Classical"),
        "Chopsticks": ("Chopsticks", "Euphemia Allen", "1861-1949", "1877", "Popular / Dance"),
        "Danket, danket dem Herrn": ("Danket, danket dem Herrn (canon)", "Traditional (Germany)", "", "", "Folk"),
        "Es tönen die Lieder": ("Es tönen die Lieder (round)", "Traditional (Germany)", "", "", "Folk"),
        "Für Elise": ("Für Elise", "Ludwig van Beethoven", "1770-1827", "1810", "Classical"),
        "K265 (Ah vous dirai-je, Maman)": ("Variations on Ah vous dirai-je, Maman (Twinkle, Twinkle)", "Wolfgang Amadeus Mozart", "1756-1791", "1781", "Classical"),
        "K520": ("Als Luise die Briefe, K. 520", "Wolfgang Amadeus Mozart", "1756-1791", "1787", "Classical"),
        "Schumann - Landmann": ("The Happy Farmer", "Robert Schumann", "1810-1856", "1848", "Romantic"),
        **{"Pathétique-%d" % n: ("Pathétique Sonata, movement %d" % n, "Ludwig van Beethoven", "1770-1827", "1798", "Classical") for n in (1, 2, 3)},
        **{"Invention %d (BWV %d)" % (n, 771 + n): ("Invention no. %d, BWV %d" % (n, 771 + n), "Johann Sebastian Bach", "1685-1750", "1723", "Baroque") for n in range(6, 16)},
        **{"Schumann, Fantasiestücke, Op. 12, Nr. %d" % n: ("Fantasiestücke op. 12 no. %d, %s" % (n, t), "Robert Schumann", "1810-1856", "1837", "Romantic")
           for n, t in enumerate(("Des Abends", "Aufschwung", "Warum?", "Grillen", "In der Nacht", "Fabel", "Traumes Wirren", "Ende vom Lied"), 1)}},
    "Mjchael": {
        "Xmas Kommet Ihr Hirten guitar": ("Kommet, ihr Hirten (guitar)", "Traditional (Bohemia)", "", "", "Christmas"),
        "Xmast Gloria In Exelsis Deo": ("Gloria in Excelsis Deo (guitar)", "Traditional (France)", "", "", "Christmas"),
        "Picking Oh du froehliche": ("O du fröhliche (guitar)", "Traditional (Sicily)", "", "", "Christmas"),
        "Picking Herbei Oh Ihr Glaeubigen": ("Adeste Fideles (guitar)", "Traditional", "", "", "Christmas"),
        "Botany Bay 4 guitar": ("Botany Bay (guitar)", "Traditional", "", "", "Folk"),
        "Picking Aura Lee": ("Aura Lee (guitar)", "George R. Poulton", "1828-1867", "1861", "Folk"),
        "Picking Michael Row Your Board Ashore": ("Michael, Row the Boat Ashore (guitar)", "Traditional (USA)", "", "", "Folk"),
        "Picking Should Auld Acquaintance in A": ("Auld Lang Syne (guitar)", "Traditional (Scotland)", "", "", "Folk"),
        "Picking Whiskey in the Jar": ("Whiskey in the Jar (guitar)", "Traditional (Ireland)", "", "", "Folk"),
        "Picking Oh Susanna": ("Oh! Susanna (guitar)", "Stephen Foster", "1826-1864", "1848", "Folk"),
        "Picking Oh when the saint": ("When the Saints Go Marching In (guitar)", "Traditional (USA)", "", "", "Folk"),
        "Picking Joshua fit the battle of Jericho": ("Joshua Fit the Battle of Jericho (guitar)", "Traditional (USA)", "", "", "Folk"),
        "Tourdion - Guitar-Duo": ("Tourdion (two guitars)", "Traditional (France)", "", "1530", "Renaissance"),
        "Frere Jacques - simple canon in D major": ("Frère Jacques (canon)", "Traditional (France)", "", "", "Folk")},
    "Mockingbird0": {"Nottingham castle ow h2": ("Nottingham Castle", "Traditional (England)", "", "", "Folk")},
    "Nachtbold": {
        "Cadet Rousselle": ("Cadet Rousselle", "Traditional (France)", "", "1792", "Folk"),
        "She'll Be Coming 'Round the Mountain": ("She'll Be Coming 'Round the Mountain", "Traditional (USA)", "", "", "Folk"),
        "S'isch mer alles eis Ding": ("S'isch mer alles eis Ding", "Traditional (Switzerland)", "", "", "Folk")},
    "Nieb~commonswiki": {"C P E Bach Solfeggio": ("Solfeggietto", "Carl Philipp Emanuel Bach", "1714-1788", "1766", "Classical")},
    "Poniol60": {
        "Johannes Brahms Op 118 n 2 Intermezzo": ("Intermezzo op. 118 no. 2", "Johannes Brahms", "1833-1897", "1893", "Romantic"),
        "Schumann Album pour la jeunesse-1 Mélodie": ("Melody, Album for the Young no. 1", "Robert Schumann", "1810-1856", "1848", "Romantic"),
        "Bach Sinfonia N15 BWV801": ("Sinfonia no. 15, BWV 801", "Johann Sebastian Bach", "1685-1750", "1723", "Baroque"),
        "Bach-Lute Suite BWV997-2 Fuga": ("Lute Suite BWV 997, Fugue", "Johann Sebastian Bach", "1685-1750", "", "Baroque"),
        "Bach-Lute Suite BWV997-3 Sarabande": ("Lute Suite BWV 997, Sarabande", "Johann Sebastian Bach", "1685-1750", "", "Baroque"),
        "Bach-Lute Suite BWV997-4 Gigue": ("Lute Suite BWV 997, Gigue", "Johann Sebastian Bach", "1685-1750", "", "Baroque"),
        "Bach-Lute Suite BWV997-5 Double": ("Lute Suite BWV 997, Double", "Johann Sebastian Bach", "1685-1750", "", "Baroque"),
        "Anton Diabelli Op 149 18": ("Melodious Pieces op. 149 no. 18", "Anton Diabelli", "1781-1858", "", "Classical"),
        "Aguado - 12 valses Op. 1 nº 12": ("Waltz op. 1 no. 12", "Dionisio Aguado", "1784-1849", "", "Classical"),
        "Aguado, Dionisio - 12 valses Op.1 nº 1": ("Waltz op. 1 no. 1", "Dionisio Aguado", "1784-1849", "", "Classical"),
        **{"Dionisio Aguado - 12 valses Op. 1 nº %d" % n: ("Waltz op. 1 no. %d" % n, "Dionisio Aguado", "1784-1849", "", "Classical")
           for n in (2, 3, 4, 6, 7, 8, 9, 10, 11)}},
    "Rainer Lewalter": {"Sommerkanon kpl": ("Sumer is icumen in (round)", "Anonymous", "", "1260", "Medieval")},
    "Rudolf-1960": {"Scarborough-fair": ("Scarborough Fair (two flutes and harp)", "Traditional (England)", "", "", "Folk")},
    "Servando.A6": {
        "DreiDuosFürClarinetteUndFagott No1": ("Duo WoO 27 no. 1", "Ludwig van Beethoven", "1770-1827", "1792", "Classical"),
        "DreiDuosFürClarinetteUndFagott No2": ("Duo WoO 27 no. 2", "Ludwig van Beethoven", "1770-1827", "1792", "Classical"),
        "Drei-duos-für-Clarinette-und-Fagott No3": ("Duo WoO 27 no. 3", "Ludwig van Beethoven", "1770-1827", "1792", "Classical")},
    "Summ": {"Petersburger": ("Petersburg Sleigh Ride", "Richard Eilenberg", "1848-1927", "1886", "Romantic")},
    "Tetraktys": {
        "ARCADELT Io dico che fra noi": ("Io dico che fra noi", "Jacques Arcadelt", "1507-1568", "", "Renaissance"),
        "CACCINI Amor che attendi": ("Amor ch'attendi", "Giulio Caccini", "1551-1618", "1614", "Baroque"),
        "CARLOS SEIXAS Sonata": ("Sonata", "Carlos Seixas", "1704-1742", "", "Baroque"),
        "DURANTE Vergine tutto amore": ("Vergine, tutto amor", "Francesco Durante", "1684-1755", "", "Baroque"),
        "GAULTIER Appolon orateur": ("Apollon orateur", "Denis Gaultier", "1603-1672", "", "Baroque"),
        "ISAAC Innsbruck ich muss dich lassen": ("Innsbruck, ich muss dich lassen", "Heinrich Isaac", "1450-1517", "", "Renaissance"),
        "LANTINS Jo sum tuo servo": ("Io sum tuo servo", "Hugo de Lantins", "fl. 1430", "", "Medieval"),
        "OCKEGHEM Ma bouche rit": ("Ma bouche rit", "Johannes Ockeghem", "1410-1497", "", "Renaissance"),
        "SENLECHES Fuions de ci": ("Fuions de ci", "Jacob Senleches", "fl. 1390", "1382", "Medieval"),
        "SOLAGE Fumeux fume par fumee": ("Fumeux fume par fumée", "Solage", "fl. 1390", "", "Medieval"),
        "TREBOR Se Alixandre et Hector fussent en vie": ("Se Alixandre et Hector fussent en vie", "Trebor", "fl. 1400", "", "Medieval"),
        "Thomas Roseingrave - Gigue": ("Gigue", "Thomas Roseingrave", "1690-1766", "", "Baroque"),
        "WILLAERT Le dur travail": ("Le dur travail", "Adrian Willaert", "1490-1562", "", "Renaissance")},
    "ياسين": {"Camptown Races (1850), composed by Stephen Foster": ("Camptown Races", "Stephen Foster", "1826-1864", "1850", "Folk")},
    "庚寅五月": {"Niwa no chigusa (The Last Rose of Summer)": ("The Last Rose of Summer", "Traditional (Ireland)", "", "", "Folk")},
    "曹孟德": {
        "Gavotte in G Minor": ("Gavotte in G minor", "Johann Sebastian Bach", "1685-1750", "", "Baroque"),
        "Gavotte-Martini": ("Gavotte", "Giovanni Battista Martini", "1706-1784", "", "Baroque")},
}
GERLOFF = "Rabanus Flavus"          # Peter Gerloff: over a thousand settings of old tunes, his own
# His pieces that stay out whatever their credits say: tunes of the later 20th century or of
# unsure age, songs tied to the Nazi time, and titles nobody should meet in a game.
GERLOFF_NOT = re.compile(
    r"(?i)nigger|green sally|zigeuner|baby shark|brown girl|happy birthday|winter wonderland|overcome|little light of mine|"
    r"virgin mary had|laudato si|talents and tongues|bella ciao|hohe tannen|schwarzbraun|sturmmarsch|madagaskar|"
    r"alle untreu|deutschland hoch|ne[êe]rlands bloed|drei chinesen|meine oma|blauen bergen|die affen rasen|"
    r"halleluja$|now is the hour|bosom of abraham|vergiss nicht zu danken|bublitschki|finlandia|whole world in his hands|"
    r"church in the wildwood|apples and bananas|meine biber|tomatensalat|john jacob|just over in|hevenu|vater unser \(|"
    r"laudate pueri|^rockabye|niederaltaich")
# Well-known composers he names without dates (all died before 1955).
KNOWN = re.compile(
    r"Haydn|Mozart|Beethoven|Schubert|Bach\b|Händel|Handel|Brahms|Silcher|Mendelssohn|Crüger|Luther|Gounod|Verdi|Wagner|"
    r"Dykes|Lowell Mason|Chopin|Balakirev|Auber|Béranger|Bortniansky|Tschaikowski|Liguori|Gastoldi|Charpentier|Nägeli|"
    r"Kreutzer|Verspoell|Aiblinger|Joseph Hermann Mohr|Verbytsky|Pierson|Du Mont|Elgar|Arne\b|Caspar Ett|Ganss|Hintze|"
    r"Regnart|Löhner|Morley|Johann André|Telemann|Schütz|Stadler|Senfl|Fleischmann|Bihler|Naumann|Vulpius|Ahle|Zelter|"
    r"Menu de Ménil|Napoli|Kirkpatrick|Hughie Cannon|Minna Koch|Emmy Köhler|Winand Nick|Samuel Cohen|Kuhlo|Slave Songs|"
    r"Galic tune|Rheinland|Königsberg|Münster 1897|Köln 1880")
OLD = re.compile(
    r"(?i)\btrad|volkst|volkslied|volksweise|überliefert|mittelalter|medieval|gregorian|altkirchlich|spiritual|folk|afroamerican|"
    r"anon|unbekannt|volksgut|erzgebirg|alpenl|1[0-9]\. ?(jh|jahrh)|1[0-9]th c|\b(from|aus) (?!israel|jamaica|china|neuseeland|new zealand|tanzania|usa)")


def commons_files():
    """What Commons says about each of its MIDI files, 50 at a time."""
    more, page = {}, 0
    while True:
        query = dict(format="json", action="query", generator="search", gsrnamespace=6, gsrlimit=50,
                     gsrsearch="filemime:audio/midi", gsrsort="create_timestamp_asc", prop="imageinfo",
                     iiprop="url|size|sha1|user|extmetadata", maxlag=5, iiextmetadatafilter="LicenseShortName|LicenseUrl|"
                     "License|Artist|Credit|ImageDescription|DateTimeOriginal|Categories|UsageTerms|Restrictions|"
                     "AttributionRequired|Attribution", **more)
        data = fetch(COMMONS + "w/api.php?" + urllib.parse.urlencode(query), "commons/meta/%04d.json" % page)
        answer = json.loads(data or b"{}")
        for found in answer.get("query", {}).get("pages", {}).values():
            info = found["imageinfo"][0]
            said = {k: text(str(v["value"])) for k, v in info.get("extmetadata", {}).items()}
            yield dict(name=re.sub(r"\.midi?$", "", found["title"][5:], flags=re.I), page=found["title"], user=info.get("user", ""),
                       url=info["url"].split("?")[0], sha1=info["sha1"], size=info["size"], said=said)
        if "continue" not in answer:
            return
        more, page = answer["continue"], page + 1


def gerloff(f):
    """(title, composer, dates, year, style) from Peter Gerloff's credits, or the reason to leave the piece out."""
    said, artist = f["said"], f["said"].get("Artist", "")
    if GERLOFF_NOT.search(f["name"]):
        return "tune too recent, unsure or unfit for a game"
    tune = re.sub(r"(?i)[;,(/.]?\s*\b(satz|setting|arr|tondatei|audio|midi|sound|bearb|harmoni[sz]|file|aussetzung)\b.*", "", artist)
    tune = re.sub(r"(?i)^\s*(melod(y|ie)|meo?l?odie|musi[ck]|tune|text)[^:;]{0,20}[:;]\s*", "", tune).strip(" .;,(")
    if not tune or re.match(r"(?i)melod(ie|y) (und|&)", tune) or "Gerloff" in tune or "Rabanus" in tune:
        return "the tune's origin is not named"
    years = [int(y) for y in re.findall(r"(?<!\d)(?:1\d|20)\d\d(?!\d)", artist)]
    lives = re.findall(r"\(\s*\*?\s*(1\d{3})\s*[-–]\s*†?\s*(1\d{3}|20\d\d)\s*\)", artist) + \
        [("", y) for y in re.findall(r"[†+]\s*(?:\d+\. ?\d+\. ?)?(1\d{3}|20\d\d)", artist)]
    deaths = {int(d) for _, d in lives}
    births = {int(b) for b, _ in lives if b}
    if any(d > LAST_DEATH for d in deaths) or any(y > LAST_PRINT and y not in deaths for y in years):
        return "tune or setting too recent"
    if re.search(r"(?i)20(th c|\. ?jh|\. ?jahrh)", artist):
        return "tune or setting too recent"
    if not (years or OLD.search(tune) or KNOWN.search(tune)):
        return "the tune's age is not certain"
    if re.search(r"(?i)neuseeland|new zealand|tanzania", tune):
        return "the tune's age is not certain"
    named = sorted(y for y in years if y not in deaths and y not in births)
    # someone who wrote a tune in 1880 or later and whose death is not given may have died after 1955
    if named and named[-1] >= 1880 and not deaths and not OLD.search(tune) and not KNOWN.search(tune):
        return "a composer after 1880 without dates"
    where = said.get("Categories", "") + " " + said.get("ImageDescription", "") + " " + f["name"]
    if re.search(r"(?i)christmas|weihnacht|advent|noël|noel\b|\bjul\b|\bcarol|krippe|hirten|christkind|"
                 r"bethlehem|three kings|manger|shepherds|jingle bells|tannenbaum|glöckchen|glocken nie|schneeflöckchen|"
                 r"leise rieselt|anges dans|herald angels|nowell|wenceslas|holly and|merry,? gentlemen|stille nacht", where):
        style = "Christmas"
    else:
        style = "Hymn" if re.search(r"(?i)\(sacred\)|hymn|gotteslob|kirchenlied|gesangbuch", where) else "Folk"
    dates = "%s-%s" % lives[0] if lives and lives[0][0] else ""
    composer = re.sub(r"\s*\([^)]*\)?|,? *(?:um |vor |circa |before )?1[0-9]{3}\b", "", tune)
    composer = re.sub(r"(?i)^(nach|bei|melodie:) ", "", composer)
    composer = re.split(r";| zu | nach |, (?:gedruckt|bearbeitet|rhythm|version|adapted|harmon|basso|ed\b)| Es ist ein",
                        composer, flags=re.I)[0].strip(" .,;/")
    country = re.match(r"(?:trad\w*\.? )?from (?:the )?([A-Z][a-z]+(?: [A-Z][a-z]+)?)", tune)
    if country:
        composer = "Traditional (%s)" % country[1]
    elif OLD.search(tune) and not re.search(r"[A-ZÄÖÜ]\w+ [A-ZÄÖÜ]\w+", tune) or not composer:
        composer = "Traditional"
    elif " " not in composer and named and not KNOWN.search(composer):      # "Paderborn 1765": a hymn book
        composer = "Traditional (%s, %d)" % (composer, named[0])
    return f["name"], composer, dates, str(named[0]) if named else "", style


def commons(entries):
    chosen = []
    for f in commons_files():
        said, label = f["said"], "Commons: " + f["name"]
        if f["user"] == GERLOFF:
            facts = gerloff(f)
        else:
            facts = PICKED.get(f["user"], {}).get(f["name"])
            if not facts:
                continue
        if isinstance(facts, str):
            left_out["Commons, Gerloff: " + facts].append(label)
            continue
        if f["user"] == GERLOFF and facts[4] == "Hymn":
            left_out["Commons, Gerloff: hymns, to spare the server (the Open Hymnal has plenty)"].append(label)
            continue
        # Released by the maker: the "Self-published work" mark, or CC0; "public domain" only
        # because the composer is long dead says nothing about the MIDI file.
        marks, licence = said.get("Categories", ""), said.get("LicenseShortName", "")
        own = "Self-published work" in marks or "CC-Zero" in marks or f["user"] == "Accantus"
        if licence == "Public domain" and ("PD-self" in marks or "PD-user" in marks):
            licence, address = "Public Domain", CC + "publicdomain/zero/1.0/" if "CC-Zero" in marks else PD_MARK
        elif licence == "CC0":
            address = CC + "publicdomain/zero/1.0/"
        elif re.fullmatch(r"CC BY(-SA)? \d\.\d( de)?", licence):
            address = said.get("LicenseUrl", "").replace("http://", "https://")
        else:
            own = False
        if not own:
            left_out["Commons: no release by the maker of the file"].append(label)
            continue
        chosen.append((f, facts, licence, address))
    # The most wanted first: what the other sources lack, then the rest of the hand-picked, then Gerloff's.
    rare = ("Ragtime", "Folk", "Christmas", "Popular / Dance", "Anthem")
    chosen.sort(key=lambda c: (c[0]["user"] == GERLOFF, c[0]["user"] == "Mjchael", c[1][4] not in rare,
                               c[0]["user"] != "Berndkru", c[1][4] != "Christmas"))
    print("Commons:", len(chosen), "files chosen", flush=True)
    for done, (f, (title, composer, dates, year, style), licence, address) in enumerate(chosen):
        path = "commons/files/%s.mid" % f["sha1"]
        data = fetch(f["url"], path, MAX_MIDI * 2) if f["size"] <= MAX_MIDI else b"x" * (MAX_MIDI + 1)
        if done % 100 == 0:
            print("  ", done, "of", len(chosen), flush=True)
        if data is None or f["size"] <= MAX_MIDI and hashlib.sha1(data).hexdigest() != f["sha1"]:
            left_out["file not on the server, or changed"].append("Commons: " + title)
            continue
        maker = {"Rabanus Flavus": "Peter Gerloff (Rabanus Flavus)", "Berndkru": "Bernd Krüger, piano-midi.de",
                 "Accantus": "Marcin Kuczewski (arrangement), Stowarzyszenie Wikimedia Polska",
                 "Tetraktys": "Ricardo André Frantz (Tetraktys)", "Nieb~commonswiki": "Shane Nieb",
                 "Nachtbold": "Simon Horn (Nachtbold)"}.get(f["user"], f["user"].split("~")[0])
        died = int(dates[-4:]) if re.fullmatch(r"\d{4}-\d{4}", dates) else None
        keep(entries, data, "raw/" + path, id="%s-c%s" % (slug(title, 40) or "tune", f["sha1"][:6]), title=title,
             composer=composer, composer_dates=dates, composer_died=died, opus="", poet="", arranger="",
             year=year, instruments="", style=style, licence=licence, licence_url=address,
             attribution=maker + " / Wikimedia Commons", source="Wikimedia Commons",
             source_url=COMMONS + "wiki/" + urllib.parse.quote(f["page"].replace(" ", "_")), midi_url=f["url"],
             credits=f["said"].get("Artist", "")[:400])


# ---------------------------------------------------------------- the list

SOURCES = {"mutopia": mutopia, "openhymnal": openhymnal, "commons": commons}


def main():
    wanted = [a for a in sys.argv[1:] if a in SOURCES]
    entries = []
    for name, collect in SOURCES.items():
        # raw.json always holds all sources; the ones not asked for come from what is on the disk
        globals()["OFFLINE"] = "index" in sys.argv[1:] or bool(wanted) and name not in wanted
        collect(entries)
    seen = set()
    for e in entries:
        if e["id"] in seen or not re.fullmatch(r"[a-z0-9-]+", e["id"]):
            raise SystemExit("bad or double id: " + e["id"])
        seen.add(e["id"])
    with open(os.path.join(LIB, "raw.json"), "w") as f:
        json.dump(entries, f, ensure_ascii=False, indent=1)
    with open(os.path.join(LIB, "left_out.json"), "w") as f:
        json.dump(left_out, f, ensure_ascii=False, indent=1)
    print(len(entries), "files,", sum(e["bytes"] for e in entries) // 1000, "kB")
    for key, n in sorted(collections.Counter((e["source"], e["licence"]) for e in entries).items()):
        print("  %-12s %-14s %d" % (*key, n))
    for reason, titles in sorted(left_out.items(), key=lambda x: -len(x[1])):
        print("  left out, %s: %d" % (reason, len(titles)))


OFFLINE = False
if __name__ == "__main__":
    main()
