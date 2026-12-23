class_name Songs
extends RefCounted
## The songs, as MIDI files: the four that come with the game (audio/songs, made by tools/make_songs.py), and the player's own,
## kept in user://songs with what is known of each in songs.json. A song's number: 0, 1, 2... for the game's, OWN + n for a player's
## (n is its own for good, whatever else is added or taken away).
## KOROBEINIKI (folk); VICTORY LAP and UNDERTOW were written for the game (1.5), TAKE TWO for its PILLS (2.1).

const LIST := [
	["korobeiniki", "KOROBEINIKI"],
	["victory_lap", "VICTORY LAP"],
	["undertow", "UNDERTOW"],
	["take_two", "TAKE TWO"],
]
## The themes' music styles, by theme (audio/styles.txt has them in this order).
static var STYLES: Array = OLD_STYLES + More.col("file")
const OLD_STYLES := ["garage", "neon", "forge", "glacier", "voxel", "toybox", "abyss", "paper", "clockwork", "circuit", "temple", "bakery", "cosmos",
	"storm", "pinball", "hive", "garden", "disco", "cathedral", "desert",
	"bit8", "bit16", "bit32", "bit64", "dotlcd",
	"tui", "nixie", "comic", "clay", "studs",
	"kaiju", "retro", "desk", "toon", "squig",
	"invent", "video", "fuzzy", "marbles", "blacksun",
	"oils", "fractal", "planck", "amoeba", "jewels",
	"zombies", "dino", "alien", "deco", "cyber",
	"glitch", "eink", "cards", "quantum", "chat",
	"memes", "popcorn", "christmas", "halloween", "newyear",
	"lunar", "summer", "witch", "holo", "scribbles"]
const OWN := 1000                        # a player's songs are numbered from here
const TRIAL := 999                       # one being listened to before it is kept (song_library.gd)
const MAX_OWN := 200
const MAX_BYTES := 4 << 20               # a MIDI file bigger than this is not a song
const NAME_MAX := 40

static var dir := "user://songs"
static var own := {}                     # n -> {file, title, maker, licence, source, added}
static var trial := {}                   # {bytes, title, ...} of TRIAL
static var read_ := false


static func count() -> int:
	return LIST.size()


## Every song there is, in the order the menus show them: the game's, then the player's by name.
static func all() -> Array:
	load_own()
	var a := range(LIST.size())
	var mine := own.keys()
	mine.sort_custom(func(x: int, y: int) -> bool: return str(own[x].title).naturalnocasecmp_to(str(own[y].title)) < 0)
	return a + mine.map(func(n: int) -> int: return OWN + n)


static func has(i: int) -> bool:
	load_own()
	return (i >= 0 and i < LIST.size()) or own.has(i - OWN) or (i == TRIAL and not trial.is_empty())


static func is_own(i: int) -> bool:
	return i >= OWN


static func about(i: int) -> Dictionary:
	return trial if i == TRIAL else own.get(i - OWN, {})


static func title(i: int) -> String:
	return LIST[i][1] if i >= 0 and i < LIST.size() else str(about(i).get("title", "?"))


static func path(i: int) -> String:
	return "res://audio/songs/%s.mid" % LIST[i][0] if i < LIST.size() else dir.path_join(str(about(i).get("file", "")))


static func bytes(i: int) -> PackedByteArray:
	if i == TRIAL:
		return trial.get("bytes", PackedByteArray())
	return FileAccess.get_file_as_bytes(path(i)) if has(i) else PackedByteArray()


## The list on disk: read once. What is not as it should be is left out; a file is only ever one in the folder itself.
static func load_own() -> void:
	if read_:
		return
	read_ = true
	own = {}
	var p := dir.path_join("songs.json")
	if not FileAccess.file_exists(p):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	if not d is Dictionary or not (d as Dictionary).get("songs") is Dictionary:
		return
	for k: String in d.songs:
		var e: Variant = d.songs[k]
		if not e is Dictionary or not k.is_valid_int() or int(k) < 0 or int(k) > 1000000 or own.size() >= MAX_OWN:
			continue
		var f := str((e as Dictionary).get("file", ""))
		if f != f.get_file() or not f.ends_with(".mid") or not f.is_valid_filename() or not FileAccess.file_exists(dir.path_join(f)):
			continue
		var c := {"file": f}
		for w: String in ["title", "maker", "licence", "source"]:
			c[w] = str(e.get(w, "")).left(200)
		c.title = clean(c.title)
		own[int(k)] = c


static func save_own() -> bool:
	var s := {}
	for n: int in own:
		s[str(n)] = own[n]
	var p := dir.path_join("songs.json")
	var tmp := p if OS.has_feature("web") else p + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null or not f.store_string(JSON.stringify({"songs": s}, " ")):
		return false
	f.close()
	return tmp == p or DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(p)) == OK


## A name as the menus can show it: one line, no control characters, not too long.
static func clean(s: String) -> String:
	var o := ""
	for c in s:
		o += c if c.unicode_at(0) >= 32 and c.unicode_at(0) != 127 and not (c.unicode_at(0) >= 0x202A and c.unicode_at(0) <= 0x202E) and not (c.unicode_at(0) >= 0x2066 and c.unicode_at(0) <= 0x2069) else " "
	while o.contains("  "):
		o = o.replace("  ", " ")
	o = o.strip_edges()
	return o.left(NAME_MAX).strip_edges().to_upper() if o else "NO NAME"


## Keeps a song. Answers its number, or -1 (the folder is full, or cannot be written).
static func add(b: PackedByteArray, name: String, more := {}) -> int:
	load_own()
	if b.is_empty() or b.size() > MAX_BYTES:
		return -1
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(b)
	var f := h.finish().hex_encode().left(16) + ".mid"          # (named by what is in it: no name from outside becomes a path)
	for n: int in own:
		if own[n].file == f:
			return OWN + n
	if own.size() >= MAX_OWN or DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir)) != OK:
		return -1
	var o := FileAccess.open(dir.path_join(f), FileAccess.WRITE)
	if o == null:
		return -1
	o.store_buffer(b)
	o.close()
	var k := 0
	for n: int in own:
		k = maxi(k, n + 1)
	own[k] = {"file": f, "title": clean(name), "maker": str(more.get("maker", "")).left(200), "licence": str(more.get("licence", "")).left(200), "source": str(more.get("source", "")).left(200)}
	return OWN + k if save_own() else -1


static func remove(i: int) -> void:
	if not is_own(i) or not own.has(i - OWN):
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path(i)))
	own.erase(i - OWN)
	save_own()


static func rename(i: int, name: String) -> void:
	if is_own(i) and own.has(i - OWN):
		own[i - OWN].title = clean(name)
		save_own()
