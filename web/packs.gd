class_name Packs
extends Node
## The browser build's packs. Its first download (the core) has the code, the pictures, the common
## sounds, the announcer and one song in one style; each theme's own sounds and each song in each
## style are packs of their own (tools/make_packs.gd), fetched when the game first wants them and
## kept in the browser's cache (web/shell.html: bkPacks). Elsewhere, and in a web export made without
## them, everything is in the one pck and every pack is "here".
##   theme_pack(t), music_pack(song, style): a pack's name
##   here(name): mounted (or in the core); want(name): fetch it if it is not
##   failed(name): it could not be fetched (offline, the server): the game goes on without it

const INDEX := "res://web/packs.json"          # tools/build_web.sh writes it into the core: name -> file
const DIR := "/tmp/packs"                      # the browser's in-memory file system (not kept)
const MOUNTED_MAX := 24                        # packs kept mounted; past that the oldest unused goes
const RETRY := 20.0                            # s before a failed one is tried again

enum { FETCHING, MOUNTED, FAILED }

static var on := false
static var index := {}
static var state := {}                         # name -> FETCHING, MOUNTED, FAILED
static var got := {}                           # name -> [bytes, total] while fetching
static var used := {}                          # name -> when it was last wanted (frames)
static var failed_at := {}
static var busy_since := -1.0
static var hold: Callable                      # name -> true while it must stay mounted


static func setup() -> void:
	index = {}
	state = {}
	on = false
	if not OS.has_feature("web") or not FileAccess.file_exists(INDEX):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
	if not d is Dictionary or not (d as Dictionary).has("packs"):
		return
	index = d.packs
	on = true
	DirAccess.make_dir_recursive_absolute(DIR)
	var files := []
	for n: String in index:
		files.append(index[n].file)
	JavaScriptBridge.eval("bkPacks.prune(%s)" % JSON.stringify(files), true)


static func theme_pack(t: int) -> String:
	return "t%d" % t


static func music_pack(song: int, style: int) -> String:
	return "m_%s_%s" % [Songs.STYLES[style], Songs.file(song)]


static func here(n: String) -> bool:
	return not on or not index.has(n) or state.get(n, -1) == MOUNTED


static func failed(n: String) -> bool:
	return on and state.get(n, -1) == FAILED


## Asks for a pack (nothing if it is here or on its way). True if it is here.
static func want(n: String) -> bool:
	used[n] = Engine.get_process_frames()
	if here(n):
		return true
	var s: int = state.get(n, -1)
	if s == FETCHING or (s == FAILED and Time.get_ticks_msec() / 1000.0 - failed_at.get(n, 0.0) < RETRY):
		return false
	state[n] = FETCHING
	got[n] = [0, int(index[n].size)]
	JavaScriptBridge.eval("bkPacks.get('%s', 'packs/%s')" % [n, index[n].file], true)
	return false


## How much of what is being fetched has come: [bytes, of bytes]; [0, 0] if nothing is.
static func progress() -> Array:
	var a := 0
	var b := 0
	for n: String in got:
		a += got[n][0]
		b += got[n][1]
	return [a, b]


static func fetching() -> bool:
	return not got.is_empty()


func _process(_dt: float) -> void:
	if not on:
		return
	for n: String in got.keys():
		var s := str(JavaScriptBridge.eval("bkPacks.state('%s')" % n, true))
		if s.begins_with("p "):
			var p := s.split(" ")
			got[n] = [int(p[1]), maxi(int(p[2]), int(index[n].size))]
		elif s == "ok":
			var b: Variant = JavaScriptBridge.eval("bkPacks.take('%s')" % n, true)
			got.erase(n)
			_mount(n, b if b is PackedByteArray else PackedByteArray())
		else:
			got.erase(n)
			state[n] = FAILED
			failed_at[n] = Time.get_ticks_msec() / 1000.0
			push_warning("pack %s: %s" % [n, s])
	busy_since = -1.0 if got.is_empty() else (busy_since if busy_since >= 0.0 else Time.get_ticks_msec() / 1000.0)


static func _mount(n: String, b: PackedByteArray) -> void:
	var path := "%s/%s.pck" % [DIR, n]
	var f := FileAccess.open(path, FileAccess.WRITE) if b.size() == int(index[n].size) else null
	if f:
		f.store_buffer(b)
		f.close()
	if f == null or not ProjectSettings.load_resource_pack(path, true):
		state[n] = FAILED
		failed_at[n] = Time.get_ticks_msec() / 1000.0
		push_warning("pack %s: %d bytes, could not be mounted" % [n, b.size()])
		return
	state[n] = MOUNTED
	_evict()


## Past MOUNTED_MAX, the longest unwanted pack's file goes (what was read from it stays in memory;
## wanting it again fetches it from the browser's cache).
static func _evict() -> void:
	var m := state.keys().filter(func(k: String) -> bool: return state[k] == MOUNTED)
	if m.size() <= MOUNTED_MAX:
		return
	m.sort_custom(func(x: String, y: String) -> bool: return used.get(x, 0) < used.get(y, 0))
	for k: String in m.slice(0, m.size() - MOUNTED_MAX):
		if hold.is_valid() and hold.call(k):
			continue
		DirAccess.remove_absolute("%s/%s.pck" % [DIR, k])
		state.erase(k)
