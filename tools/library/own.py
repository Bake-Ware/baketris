"""Tunes everybody knows that the free collections lack or only have as choir or orchestra parts: traditional ones and ones long out of
copyright, set for the game by hand, a tune and its chords, in ABC-like lines (write(dir) makes the .mid files; tools/library/build.py)."""
import os, re, struct, sys

# title, maker, year, style, metre, beats a minute (of the metre's own beat), key, unit of length, the notes
G = "Set for Baketris"
TUNES = [
 ("Oh! Susanna", "Stephen Foster", "1848", "Folk", "2/4", 104, "C", 8, 'C/D/|"C"EGG>A|GEC>D|EEDC|"G"D3C/D/|"C"EGG>A|GEC>D|EE"G"DD|"C"C3C/D/|"C"EGG>A|GEC>D|EEDC|"G"D3C/D/|"C"EGG>A|GEC>D|EE"G"DD|"C"C4|"F"F2F2|AA2A|"C"GGEC|"G"D3C/D/|"C"EGG>A|GEC>D|EE"G"DD|"C"C4|"F"F2F2|AA2A|"C"GGEC|"G"D3C/D/|"C"EGG>A|GEC>D|EE"G"DD|"C"C3'),
 ("Yankee Doodle", "Traditional", "", "Folk", "2/4", 116, "C", 8, '|:"C"ccde|ce"G"d2|"C"ccde|c2"G"B2|"C"ccde|"F"fedc|"G"BGAB|"C"c2c2:||:"F"A>BAG|ABc2|"C"G>AGF|E2G2|"F"A>BAG|ABcA|"C"Gc"G"Bd|"C"c2c2:|'),
 ("When the Saints Go Marching In", "Traditional", "", "Folk", "4/4", 184, "C", 4, '|:"C"zCEF|G4|zCEF|G4|zCEF|G2E2|C2E2|"G"D4|zEED|"C"C3C|E2G2|"F"GF3|z2EF|"C"G2E2|"G"C2D2|"C"C4:|'),
 ("Auld Lang Syne", "Traditional", "", "Folk", "4/4", 112, "F", 4, 'C|"F"F>FFA|"C"G>FGA|"F"F>FAc|"Bb"d3d|"F"c>AAF|"C"G>FGA|"Bb"F>D"C"DC|"F"F3d|"F"c>AAF|"C"G>FGd|"F"c>AAc|"Bb"d3d|"F"c>AAF|"C"G>FGA|"Bb"F>D"C"DC|"F"F3'),
 ("Jingle Bells", "James Pierpont", "1857", "Christmas", "2/4", 100, "G", 8, '"G"DBAG|D3D/D/|DBAG|"C"E4|"Am"EcBA|"D"F4|ddcA|"G"B4|DBAG|D4|DBAG|"C"E3E|"Am"EcBA|"D"dddd|edcA|"G"G2d2|BBB2|BBB2|BdG>A|B4|"C"ccc>c|"G"cBBB/B/|"Am"BAAB|"D"A2d2|"G"BBB2|BBB2|BdG>A|B4|"C"ccc>c|"G"cBBB/B/|"D"ddcA|"G"G4'),
 ("Deck the Halls", "Traditional", "", "Christmas", "4/4", 144, "F", 4, '|:"F"c>BAG|FGAF|"C"G/A/B/G/"F"A>G|"C"FE"F"F2:|"C"G>ABG|"F"A>B"C"cG|"F"A/=B/c"Dm"d/e/f|"G"ed"C"c2|"F"c>BAG|FGAF|"Bb"d/d/d/d/"F"c>B|A"C"G"F"F2|"C"G>ABG|"F"A>B"C"cG|"F"A/=B/c"Dm"d/e/f|"G"ed"C"c2|"F"c>BAG|FGAF|"Bb"d/d/d/d/"F"c>B|A"C"G"F"F2'),
 ("We Wish You a Merry Christmas", "Traditional", "", "Christmas", "3/4", 168, "G", 8, 'D2|"G"G2GAGF|"C"E2E2E2|"A"A2ABAG|"D"F2D2D2|"B"B2BcBA|"Em"G2E2DD|"C"E2A2"D"F2|"G"G4D2|"G"G2G2G2|"D"F4F2|"Em"G2F2E2|"D"D4A2|"G"B2A2G2|"D"d2D2DD|"C"E2A2"D"F2|"G"G4D2|"G"G2GAGF|"C"E2E2E2|"A"A2ABAG|"D"F2D2D2|"B"B2BcBA|"Em"G2E2DD|"C"E2A2"D"F2|"G"G4'),
 ("La Cucaracha", "Traditional", "", "Folk", "4/4", 184, "F", 8, 'CCC|:"F"F3A2CCC|F3A2z3|F3FEEDD|"C"C5CCC|E3G2CCC|E3G2z3|c2dcBAG2|"F"F5CCC:|"F"F3A2CCC|F3A2z3|F3FEEDD|"C"C5CCC|E3G2CCC|E3G2z3|c2dcBAG2|"F"F5'),
 ("Sakura", "Traditional", "", "Folk", "4/4", 92, "Am", 4, '|:"Am"AAB2|AAB2|"F"ABcB|"Dm"AB/A/F2|"C"ECEF|"E"EE/C/B,2|"F"ABcB|"Dm"AB/A/F2|"C"ECEF|"E"EE/C/B,2|"Am"AAB2|AAB2|"Dm"EFB/A/F|"Am"E4:|'),
 ("The Irish Washerwoman", "Traditional", "", "Folk, jig", "6/8", 116, "G", 8, '|:dc|"G"BGGDGG|BGBdcB|"Am"cAAEAA|"D"cAcedc|"G"BGGDGG|BGBdcB|"Am"cBc"D"Adc|"G"BGGG:||:Bc|"G"gdggdg|gdgbag|"D"fdffdf|fdfagf|"C"egg"G"dgg|"C"cgg"G"Bgg|"Am"cBc"D"Adc|"G"BGGG:|'),
 ("The Swallowtail Jig", "Traditional", "", "Folk, jig", "6/8", 112, "Edor", 8, '|:"Em"GEEBEE|GEEBAG|"D"FDDADD|dcdAGF|"Em"GEEBEE|GEEB2c|"D"dcdAGF|"Em"GEEE3:||:"Em"Bcde2f|e2fedB|Bcde2f|"D"edBd3|"Em"Bcde2f|e2fedB|"D"dcdAGF|"Em"GEEE3:|'),
 ("The Kesh Jig", "Traditional", "", "Folk, jig", "6/8", 112, "G", 8, '|:"G"GAGGAB|"D"ABAABd|"G"eddgdd|"Am"edB"D"dBA|"G"GAGGAB|"D"ABAABd|"G"eddgdB|"D"AGF"G"G3:||:"G"BABdBd|"C"ege"G"dBG|BABdBG|"D"ABAAGA|"G"BABdBd|"C"ege"G"dBd|"C"gfg"D"aga|"G"bggg3:|'),
 ("Morrison's Jig", "Traditional", "", "Folk, jig", "6/8", 112, "Edor", 8, '|:"Em"E3B3|EBE"D"AFD|"Em"E3B3|"D"dcBAFD|"Em"E3B3|EBE"D"AFD|"G"G3"D"FGA|dAGFED:||:"Em"Beefee|aeefee|Beefee|"D"a2gfed|"Em"Beefee|aeefee|"C"gfe"D"d2A|"Em"BAG"D"FED:|'),
 ("Drowsy Maggie", "Traditional", "", "Folk, reel", "4/4", 184, "Edor", 8, '|:"Em"E2BEdEBE|E2BE"D"AFDF|"Em"E2BEdEBE|"Bm"BABc"D"dAFD:||:"D"d2fd"A"c2ec|"D"defg"A"afge|"D"d2fd"A"c2ec|"Bm"BABc"D"dAFA:|'),
 ("Can-Can", "Jacques Offenbach", "1858", "Orchestra", "4/4", 160, "C", 8, '|:"C"c4"G"dfed|"C"g2g2gaef|"G"d2d2dfed|"C"cc\'ba"G"gfed|"C"c4"G"dfed|"C"g2g2gaef|"G"d2d2dfed|cgde"C"c4:|'),
 ("William Tell: the Gallop", "Gioachino Rossini", "1829", "Orchestra", "2/4", 144, "C", 16, 'GG|:"C"G2GGG2GG|c2d2e2GG|G2GGc2ee|"G"d2B2G2GG|"C"G2GGG2GG|c2d2e2ce|"G"g5fed|"C"c2e2c2GG|"C"G2GGG2GG|c2d2e2GG|G2GGc2ee|"G"d2B2G2gg|"C"g2ggg2gg|"F"c\'2d\'2e\'2c\'e\'|"G"g\'5f\'e\'d\'|"C"c\'2e\'2c\'2GG:|'),
 ("Twinkle, Twinkle, Little Star", "Traditional", "1761", "Folk", "4/4", 132, "C", 4, '|:"C"CCGG|"F"AA"C"G2|"F"FF"C"EE|"G"DD"C"C2|"C"GG"F"FF|"C"EE"G"D2|"C"GG"F"FF|"C"EE"G"D2|"C"CCGG|"F"AA"C"G2|"F"FF"C"EE|"G"DD"C"C2:|'),
 ("Greensleeves", "Traditional", "1580", "Folk", "6/8", 60, "Am", 8, 'A|:"Am"c2de>fe|"G"d2BG>AB|"Am"c2AA>^GA|"E"B2^GE2A|"Am"c2de>fe|"G"d2BG>AB|"Am"c>BA"E"^G>^F^G|"Am"A3A3|"C"g3g>fe|"G"d2BG>AB|"Am"c2AA>^GA|"E"B2^GE3|"C"g3g>fe|"G"d2BG>AB|"Am"c>BA"E"^G>^F^G|"Am"A3A2A:|'),
 ("Drunken Sailor", "Traditional", "", "Folk", "4/4", 168, "Ddor", 8, '|:"Dm"A2AAA2AA|A2D2F2A2|"C"G2GGG2GG|G2C2E2G2|"Dm"A2AAA2AA|A2B2c2d2|"C"c2A2G2E2|"Dm"D4D4|"Dm"A4A4|A2D2F2A2|"C"G4G4|G2C2E2G2|"Dm"A4A4|A2B2c2d2|"C"c2A2G2E2|"Dm"D4D4:|'),
 ("Ode to Joy", "Ludwig van Beethoven", "1824", "Orchestra", "4/4", 132, "C", 4, '"C"EE"G"FG|"C"GF"G"ED|"C"CC"G"DE|"C"E>D"G"D2|"C"EE"G"FG|"C"GF"G"ED|"C"CC"G"DE|D>C"C"C2|:"G"DD"C"EC|"G"DE/F/"C"EC|"G"DE/F/"E"ED|"Am"C"D"D"G"G,E|"C"EE"G"FG|"C"GF"G"ED|"C"CC"G"DE|D>C"C"C2:|'),
 ("Swan Lake", "P. I. Tchaikovsky", "1876", "Ballet", "4/4", 100, "Bm", 8, '|:"Bm"f4Bcde|f3d"G"f3d|"Bm"f3B"G"dBGd|"Bm"B5edc|"Bm"f4Bcde|f3d"G"f3d|"Bm"f3B"G"dBGd|"Bm"B8:|'),
 ("In the Hall of the Mountain King", "Edvard Grieg", "1875", "Orchestra", "4/4", 138, "Bm", 8, '|:"Bm"B,CDEFDF2|"F#"^ECE2"C"=E=CE2|"Bm"B,CDEFDFB|"D"AFDFA4|"Bm"B,CDEFDF2|"F#"^ECE2"C"=E=CE2|"Bm"B,CDEFDFB|"D"AFDFA4|"F#"F^G^AB^c^Ac2|"G"d^Ad2"F#"cAc2|F^G^AB^cAcf|"F#"^e^cAcf4|"F#"F^G^AB^c^Ac2|"G"d^Ad2"F#"c^Ac2|"Bm"B,CDEFDFB|"Bm"FDFDB,4:|'),
]
STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
SHARPS = {"C": 0, "Am": 0, "G": 1, "Em": 1, "D": 2, "Bm": 2, "Edor": 2, "F": -1, "Dm": -1, "Ddor": 0}


def notes(abc, key, unit):
    """[(at, length, pitch)], [(at, chord)], where the first bar line is; all in 480ths of a quarter note."""
    n, sig = SHARPS[key], {}
    for k in "FCGDAEB"[:max(0, n)]: sig[k] = 1
    for k in "BEADGCF"[:max(0, -n)]: sig[k] = -1
    q = 480 * 4 // unit
    out, chords, bars, at, start, acc, wide = [], [], [], 0, 0, {}, None
    toks = re.findall(r"\"[^\"]*\"|:\|\|:|\|:|:\||\|\|?|[\^=_]?[A-Ga-g][,']*\d*/?\d*[><]?|z\d*/?\d*", abc)
    assert "".join(toks) == abc, (abc, [t for t in toks][:5])
    def again():
        nonlocal at
        d, z = at - start, at
        out.extend([(a + d, l, p) for a, l, p in out if start <= a < z]); chords.extend([(a + d, c) for a, c in chords if start <= a < z]); bars.extend([b + d for b in bars if start <= b < z])
        at = z + d
    for t in toks:
        if t[0] == '"': chords.append((at, t[1:-1])); continue
        if t in ("|", "||", "|:", ":|", ":||:"):
            acc = {}
            if at and t != "|:" or t == "|": bars.append(at)
            if t[0] == ":": again()
            if t[-1] == ":": start = at
            continue
        m = re.match(r"([\^=_]?)([A-Ga-gz])([,']*)(\d*)(/?)(\d*)([><]?)", t)
        a, c, o, num, sl, den, dot = m.groups()
        l = q * int(num or 1) // (int(den or 2) if sl else 1)
        if dot: l, nxt = l * 3 // 2, l // 2
        if wide is not None: l = wide
        wide = nxt if dot else None
        if c != "z":
            if a: acc[c.upper()] = {"^": 1, "=": 0, "_": -1}[a]
            p = 60 + STEP[c.upper()] + (12 if c.islower() else 0) + 12 * o.count("'") - 12 * o.count(",") + acc.get(c.upper(), sig.get(c.upper(), 0))
            out.append((at, l, p))
        at += l
    return out, chords, sorted(set(bars)), at


def vlq(n):
    o = [n & 127]
    while n > 127: n >>= 7; o.append(n & 127 | 128)
    return bytes(reversed(o))


def track(ev):
    o, at = b"", 0
    for t, _, b in sorted(ev, key=lambda e: e[:2]): o += vlq(t - at) + b; at = t
    o += b"\0\xff\x2f\0"
    return b"MTrk" + struct.pack(">I", len(o)) + o


def midi(T):
    title, maker, year, style, metre, bpm, key, unit, abc = T
    ns, ch, bars, end = notes(abc, key, unit)
    num, den = map(int, metre.split("/"))
    bar = 480 * 4 * num // den
    up = bars[0] % bar if bars else 0                       # (an upbeat: the first bar begins with rests)
    off = (bar - up) % bar
    total = off + end
    bad = [i for i, (a, b) in enumerate(zip(bars, bars[1:])) if (b - a) % bar and (b - a) != up and (b - a + up) % bar]
    if bad or total % bar and (total + up) % bar: print("bars that do not add up:", title, bad, total / bar, up, file=sys.stderr)
    total = -(-total // bar) * bar
    beat = 720 if metre == "6/8" else 480
    meta = lambda k, d: bytes([255, k]) + vlq(len(d)) + d
    head = [(0, 0, meta(3, title.encode())), (0, 1, meta(1, maker.encode())), (0, 2, meta(0x51, struct.pack(">I", round(6e7 / bpm * 480 / beat))[1:])), (0, 3, meta(0x58, bytes([num, den.bit_length() - 1, 24, 8]))),
            (0, 4, meta(0x59, struct.pack("bB", SHARPS[key], int(key.endswith("m") or key.endswith("dor")))))]
    tune = [(0, 0, meta(3, b"Melody"))]
    for a, l, p in ns: tune += [(a + off, 3, bytes([0x90, p, 100 if not (a + off) % bar else 88])), (a + off + l, 2, bytes([0x80, p, 0]))]
    harm = [(0, 0, meta(3, b"Harmony")), (0, 1, bytes([0xC1, 48]))]
    ch = [(a + off, c) for a, c in ch] + [(total, "")]
    for (a, c), (b, _) in zip(ch, ch[1:]):
        r = STEP[c[0]] + (1 if c[1:2] == "#" else -1 if c[1:2] == "b" else 0)
        tones = [36 + r if r < 11 else 35] + [48 + (r + k) % 12 for k in (0, 3 if c.endswith("m") else 4, 7)]
        while a < b:                                        # (struck again on each bar)
            z = min(b, (a // bar + 1) * bar)
            for p in tones: harm += [(a, 3, bytes([0x91, p, 72])), (z, 2, bytes([0x81, p, 0]))]
            a = z
    return b"MThd" + struct.pack(">IHHH", 6, 1, 3, 480) + track(head) + track(tune) + track(harm)


def write(d):
    os.makedirs(d, exist_ok=True)
    out = []
    for T in TUNES:
        p = os.path.join(d, re.sub(r"[^a-z]+", "_", T[0].lower()).strip("_") + ".mid")
        open(p, "wb").write(midi(T))
        out.append(dict(title=T[0], composer=T[1], year=T[2], style=T[3], instruments="Tune and chords", licence="Public domain tune, set for Baketris", licence_url="https://creativecommons.org/publicdomain/mark/1.0/",
            attribution="", source_url="https://github.com/Bake-Ware/baketris", path=p))
    return out


if __name__ == "__main__":
    for x in write(sys.argv[1]): print(x["path"])
