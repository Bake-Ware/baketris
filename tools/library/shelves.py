"""What is on which shelf of the song library, and its hand-made corrections (tools/library/build.py)."""
import re

NOT = [r"^test\b", r"exercise"]
TITLES = {"Sonate Opus KV 331 - Rondo Alla Turca": "Rondo alla Turca", "Sonata No. 14 “Moonlight” (1st Movement: Adagio sostenuto)": "Moonlight Sonata", "The Blue Danube Waltz (main theme)": "The Blue Danube", "La Primavera / Spring": "The Four Seasons: Spring",
    "Suite Bergamasque: Clair de Lune": "Clair de Lune", "Carmen - Prelude": "Carmen: Prelude", "Das Wohltemperierte Clavier II, Praeludium I": "Prelude in C (The Well-Tempered Clavier, Book 2)", "Air ('on the G string')": "Air on the G String", "Für Elise": "Für Elise"}
MAKERS = [(r"\bbach\b.*(c p e|carl|emanuel)|(c p e|carl|emanuel).*\bbach\b", "C. P. E. Bach"), (r"\bbach\b.*christian|christian.*\bbach\b", "J. C. Bach"), (r"\b(j s|johann sebastian|sebastian) bach\b|^bach$|bach j", "J. S. Bach"),
    (r"beethoven", "Ludwig van Beethoven"), (r"\bmozart\b(?!.*leopold)", "W. A. Mozart"), (r"handel|haendel", "G. F. Handel"), (r"\bjoplin\b", "Scott Joplin"), (r"schumann.*clara|clara.*schumann", "Clara Schumann"), (r"schumann", "Robert Schumann"),
    (r"schubert", "Franz Schubert"), (r"chopin", "Frederic Chopin"), (r"vivaldi", "Antonio Vivaldi"), (r"haydn.*michael|michael.*haydn", "Michael Haydn"), (r"haydn", "Joseph Haydn"), (r"tchaikovsky|chaikovsky|tschaikow", "P. I. Tchaikovsky"),
    (r"mussorgsky|moussorgsky|musorgsky", "Modest Mussorgsky"), (r"grieg", "Edvard Grieg"), (r"brahms", "Johannes Brahms"), (r"mendelssohn", "Felix Mendelssohn"), (r"satie", "Erik Satie"), (r"debussy", "Claude Debussy"), (r"lully", "J.-B. Lully"),
    (r"sousa", "John Philip Sousa"), (r"diabelli", "Anton Diabelli"), (r"burgmuller", "Friedrich Burgmueller"), (r"strauss.*johann|johann.*strauss", "Johann Strauss II"), (r"liszt", "Franz Liszt"), (r"purcell", "Henry Purcell"), (r"telemann", "G. P. Telemann"),
    (r"scarlatti", "Domenico Scarlatti"), (r"pachelbel", "Johann Pachelbel"), (r"^(trad|traditional|folk|anon|anonymous|unknown).*", "Traditional")]
# the first shelf: tunes everybody knows, in this order: (title, maker) as patterns over the plain title
FAMOUS = [(r"mountain king", "Grieg"), (r"entertainer", "Joplin"), (r"^ode to joy", ""), (r"fur elise", ""), (r"william tell", ""), (r"can can", ""), (r"maple leaf", ""), (r"^greensleeves", ""), (r"rondo alla turca|turkish march|alla turca", ""), (r"moonlight|mondschein", "Beethoven"),
    (r"jingle bells", ""), (r"drunken sailor", ""), (r"oh susanna", ""), (r"\bcanon\b", "Pachelbel"), (r"swan lake", ""), (r"blue danube|schonen blauen donau", ""), (r"toccata.*d minor|toccata and fug", "Bach"), (r"when the saints", ""), (r"badinerie", ""), (r"eine kleine nachtmusik", ""),
    (r"spring|primavera", "Vivaldi"), (r"irish washerwoman", ""), (r"gymnop", ""), (r"minuet in g|menuet.*g major", "Bach"), (r"clair de lune", "Debussy"), (r"habanera|carmen", ""), (r"cucaracha", ""), (r"amazing grace", ""), (r"auld lang syne", ""), (r"yankee doodle", ""), (r"sakura", ""), (r"silent night|stille nacht", ""),
    (r"stars and stripes", ""), (r"wedding march|hochzeitsmarsch", ""), (r"praeludium i$|prelude.*c major", "Bach"), (r"\baria\b.*g|air on", "Bach"), (r"funeral march|marche funebre", "Chopin")]
SPOOKY = r"mountain king|bald mountain|danse macabre|funeral|funebre|toccata|catacomb|gnom|baba yaga|dies irae|moonlight|mondschein|witch|ghost|devil|teufel|diable|erlk|tod\b|death|dead|night|nacht|unquiet|lachrim|flow my tears|d minor|c minor|chromati"
CAROLS = r"christmas|noel|carol|silent night|stille nacht|holy night|manger|bethlehem|herald angels|jingle|wenceslas|deck the hall|first nowell|joy to the world|adeste|faithful|midnight clear|holly|rest (ye|you) merry|we three kings|tannenbaum|dulci jubilo|shepherds|nativity|emmanuel|weihnacht"


def fill(songs, plain):
    T = [plain(e["t"]) for e in songs]
    n = range(len(songs))
    first = []
    for pat, who in FAMOUS:
        c = [i for i in n if re.search(pat, T[i]) and (not who or who in songs[i]["c"]) and i not in first]
        c.sort(key=lambda i: (songs[i]["l"] != "OWN", songs[i]["l"] != "PD", abs(songs[i]["n"] - 100)))
        first += c[:1]
    first = first[:32]
    st = lambda *k: [i for i in n if any(re.search(q, plain(songs[i]["s"])) for q in k)]
    by = lambda w: [i for i in n if w in songs[i]["c"]]
    quick = sorted(n, key=lambda i: -songs[i]["_"]["busy"] * songs[i]["_"]["bpm"])
    fast = [i for i in quick if 150 <= songs[i]["_"]["busy"] * songs[i]["_"]["bpm"] <= 420 and songs[i]["n"] >= 30 and "Hymn" not in songs[i]["s"]][:80]
    spooky = [i for i in n if re.search(SPOOKY, T[i]) and not re.search(CAROLS, T[i]) and "minor" in songs[i]["_"]["key"] and "Hymn" not in songs[i]["s"]]
    s = [["FAMOUS", first], ["RAGTIME", sorted(set(st("rag", "jazz") + by("Joplin")), key=lambda i: T[i])], ["FOLK", st("folk", "jig", "reel", "traditional")], ["SPOOKY", spooky], ["FAST", fast], ["CHRISTMAS", [i for i in n if re.search(CAROLS, T[i]) or "Christmas" in songs[i]["s"]]],
        ["BACH", by("J. S. Bach")], ["BEETHOVEN", by("Beethoven")], ["MOZART", by("Mozart")], ["CHOPIN", by("Chopin")], ["PIANO", [i for i in n if re.fullmatch(r"(piano|harpsichord|clavier).*", plain(songs[i]["i"])) and len(plain(songs[i]["i"])) < 14]], ["GUITAR", [i for i in n if "guitar" in plain(songs[i]["i"])]],
        ["MARCHES", [i for i in n if re.search(r"march", T[i] + " " + plain(songs[i]["s"]))]], ["DANCES", [i for i in n if re.search(r"walt?z|walzer|valse|minuet|menuet|polka|mazurka|tango|gavotte|bourree|gigue|dance|danse|tanz|landler", T[i])]], ["HYMNS", st("hymn")], ["ALL", list(n)]]
    return [x for x in s if len(x[1]) >= 4 or x[0] == "FAMOUS"], first
