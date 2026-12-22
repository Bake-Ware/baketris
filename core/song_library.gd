class_name SongLibrary
extends RefCounted
## The library of songs to look through (FIND SONGS): free pieces, each with its composer, its licence and where it came from. The list
## (tools/library makes it) comes with the game, a newer one is fetched now and then and kept; looking through it needs no connection.
## The pieces themselves are small MIDI files, fetched when one is listened to; the first shelf's come with the game.

const BUILT_IN := "res://audio/library/index.json"
const FILES := "res://audio/library/"
const KEPT := "user://library.json"
const SITE := "https://baketris.bake.systems/midi/"
const INDEX_MAX := 4 << 20
const FRESH := 3 * 86400                 # s before a newer list is asked for

static var base := SITE                  # (tests put their own here)
static var songs: Array = []             # {t title, c composer, y year, i instruments, s style, n seconds, l licence, u source, f file, b bytes, a credit}
static var shelves: Array = []           # [name, [song numbers]]
static var licences := {}                # code -> [name, link]
static var words: PackedStringArray = []         # what each is found by
static var made := ""
static var ready := false


static func load_all() -> void:
	if ready:
		return
	ready = true
	if OS.has_feature("web"):
		var o := str(JavaScriptBridge.eval("location.origin", true))
		if o.begins_with("http"):
			base = o + "/midi/"
	var a: Variant = parse(FileAccess.get_file_as_string(BUILT_IN)) if FileAccess.file_exists(BUILT_IN) else null
	var b: Variant = parse(FileAccess.get_file_as_string(KEPT)) if FileAccess.file_exists(KEPT) else null
	if a != null and (b == null or str(a.made) >= str(b.made)):
		use(a)
	elif b != null:
		use(b)


## A list as text into what the game uses of it, or null: nothing in it is taken on trust.
static func parse(s: String) -> Variant:
	var d: Variant = JSON.parse_string(s) if s else null
	if not d is Dictionary or not d.get("songs") is Array or not d.get("shelves") is Array or not d.get("licences") is Dictionary:
		return null
	var o := {"made": str(d.get("made", "")).left(20), "songs": [], "shelves": [], "licences": {}}
	for k: String in d.licences:
		if d.licences[k] is Array and d.licences[k].size() >= 2:
			o.licences[k] = [str(d.licences[k][0]).left(60), str(d.licences[k][1]).left(200)]
	for e: Variant in d.songs:
		var c := {"t": "?", "c": "", "y": "", "i": "", "s": "", "l": "", "u": "", "a": "", "f": "", "n": 0, "b": 0}
		if e is Dictionary:
			for k: String in c:
				if c[k] is String:
					c[k] = str(e.get(k, c[k])).left(200)
				elif e.get(k) is float or e.get(k) is int:
					c[k] = clampi(int(e[k]), 0, 1 << 24)
			if not is_file(c.f) or not o.licences.has(c.l):
				c.f = ""
		o.songs.append(c)                             # (one that is not good keeps its number, and is not shown)
	for h: Variant in d.shelves:
		if h is Array and h.size() == 2 and h[1] is Array:
			o.shelves.append([str(h[0]).left(24).to_upper(), (h[1] as Array).filter(func(v: Variant) -> bool: return (v is float or v is int) and int(v) >= 0 and int(v) < o.songs.size() and o.songs[int(v)].f != "").map(func(v: Variant) -> int: return int(v))])
	return o if o.songs.size() > 0 and o.shelves.size() > 0 else null


static func is_file(f: String) -> bool:
	return f.length() == 20 and f.ends_with(".mid") and f.left(16).is_valid_hex_number() and f == f.to_lower()


static func use(d: Dictionary) -> void:
	songs = d.songs
	shelves = d.shelves
	licences = d.licences
	made = d.made
	words = PackedStringArray()
	for e: Dictionary in songs:
		var w := plain("%s %s %s %s" % [e.t, e.c, e.s, e.i])
		for x in w.split(" "):                        # (a menuet is a minuet too)
			if ALSO.has(x):
				w += " " + ALSO[x]
		words.append(" " + w)


## A newer list has come: kept if it is one.
static func take_index(b: PackedByteArray) -> bool:
	if b.size() > INDEX_MAX:
		return false
	var s := b.get_string_from_utf8()
	var d: Variant = parse(s)
	if d == null or str(d.made) < made:
		return false
	var f := FileAccess.open(KEPT, FileAccess.WRITE)
	if f:
		f.store_string(s)
		f.close()
	if str(d.made) > made:
		use(d)
	return true


static func stale() -> bool:
	return not FileAccess.file_exists(KEPT) or Time.get_unix_time_from_system() - FileAccess.get_modified_time(KEPT) > FRESH


const FOLD := {"à": "a", "á": "a", "â": "a", "ã": "a", "ä": "a", "å": "a", "ā": "a", "ą": "a", "æ": "ae", "ç": "c", "ć": "c", "č": "c", "ď": "d", "è": "e", "é": "e", "ê": "e", "ë": "e", "ę": "e", "ě": "e", "ì": "i", "í": "i", "î": "i", "ï": "i",
	"ł": "l", "ñ": "n", "ń": "n", "ň": "n", "ò": "o", "ó": "o", "ô": "o", "õ": "o", "ö": "o", "ø": "o", "ő": "o", "œ": "oe", "ř": "r", "ś": "s", "š": "s", "ß": "ss", "ť": "t", "ù": "u", "ú": "u", "û": "u", "ü": "u", "ů": "u", "ű": "u", "ý": "y", "ź": "z", "ż": "z", "ž": "z"}
const ALSO := {"menuet": "minuet", "menuett": "minuet", "minuetto": "minuet", "menuetto": "minuet", "marche": "march", "marsch": "march", "walzer": "waltz", "valse": "waltz", "nacht": "night", "stille": "silent", "mondschein": "moonlight", "primavera": "spring",
	"inverno": "winter", "estate": "summer", "autunno": "autumn", "praeludium": "prelude", "fuga": "fugue", "sonate": "sonata", "etude": "study", "polonaise": "polonez", "noel": "christmas", "weihnacht": "christmas", "freude": "joy", "tanz": "dance", "danse": "dance", "turca": "turkish"}
## Letters and figures only, small, without accents; words apart by one space.
static func plain(s: String) -> String:
	var o := ""
	var gap := false
	for c in s.to_lower():
		c = FOLD.get(c, c)
		var u := c.unicode_at(0)
		if (u >= 97 and u <= 122) or (u >= 48 and u <= 57) or u > 191:
			if gap and o != "":
				o += " "
			gap = false
			o += c
		elif u != 39 and u != 0x2019:              # (don't is one word)
			gap = true
	return o


## The pieces with every word of `q` in them (a word may be its beginning only), the best first. No q: a shelf's.
static func find(q: String, shelf := 0) -> Array:
	load_all()
	var p := plain(q)
	if p == "":
		return shelves[shelf][1] if shelf >= 0 and shelf < shelves.size() else []
	var parts := p.split(" ")
	var got := []
	for i in songs.size():
		if songs[i].f == "":
			continue
		var w := words[i]
		var all := true
		for x in parts:
			if not w.contains(" " + x):
				all = false
				break
		if all:
			var t := " " + plain(songs[i].t)
			got.append([0 if t.begins_with(" " + p) else 1 if t.contains(" " + p) else 2 if t.contains(" " + parts[0]) else 3, 0 if not shelves.is_empty() and shelves[0][1].has(i) else 1, i])
	got.sort()
	return got.map(func(a: Array) -> int: return a[2])


## A piece that came with the game (else nothing: it is to be fetched).
static func here(i: int) -> PackedByteArray:
	var p: String = FILES + str(songs[i].f)
	return FileAccess.get_file_as_bytes(p) if songs[i].f != "" and FileAccess.file_exists(p) else PackedByteArray()


## Is this the file the list means? (Its name is the beginning of its SHA-256.)
static func right(i: int, b: PackedByteArray) -> bool:
	if b.is_empty() or b.size() > Songs.MAX_BYTES:
		return false
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	return h.finish().hex_encode().left(16) == str(songs[i].f).left(16)


static func licence(i: int) -> String:
	return licences.get(songs[i].l, ["?"])[0]


## What is said of a piece where it is shown, and kept with it.
static func about(i: int) -> Dictionary:
	var e: Dictionary = songs[i]
	var maker: String = e.c + (" (%s)" % e.y if e.y else "")
	return {"title": e.t, "maker": maker, "licence": licence(i) + (", " + e.a if e.a else ""), "source": e.u}


static func host(url: String) -> String:
	return url.get_slice("//", 1).get_slice("/", 0).trim_prefix("www.") if url.contains("//") else url


static func clock(n: int) -> String:
	return "%d:%02d" % [n / 60, n % 60]
