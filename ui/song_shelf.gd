class_name SongShelf
extends Node
## Songs of one's own: looking through the library (FIND), adding a file (ADD: chosen, from a folder, dropped, opened with the
## game, by a link), and the ones already kept (MINE). One state of the game (main.SONGS) with its own pages; everything on them can
## be done with a pad, a finger, a mouse or a keyboard. Nothing is ever sent anywhere: a song is fetched, or read, and played here.

enum { FIND, ADD, FOLDER, MINE, ONE }
const TITLES := ["FIND SONGS", "ADD A MIDI", "FROM A FOLDER", "YOUR SONGS", ""]
const LETTERS := ["ABCDEFGHI", "JKLMNOPQR", "STUVWXYZ'", "0123456789"]
const LINKS := ["abcdefghijklm", "nopqrstuvwxyz", "0123456789./:", "-_%?=&~+#"]
const KEYS_END := ["SPACE", "DELETE", "DONE"]
const TOP := 226.0
const LINE := 50.0
const JUNK := ["control track", "untitled", "track 0", "track 1", "track", "midi", "conductor", "piano", "sequence", "new song", "no name", "song", "right", "left", "up", "down", "upper", "lower"]

var main: Node
var page := FIND
var pages: Array = []                    # where BACK goes: [page, sel] each
var sel := 0
var shelf := 0
var rows: Array = []                     # what is listed: {t, d, ...}
var query := ""
var typing := ""                         # "", "search", "name", "link": the letters are up for it
var text := ""                           # what is being typed (a name, a link)
var key_at := Vector2i.ZERO
var note := ""                           # a line under the list: what is going on
var bad := false
var note_t := 0.0
var trial := -1                          # the library's piece being listened to
var want := -1                           # ... and one on its way
var one := -1                            # the song ONE is about
var sure := false                        # REMOVE pressed once
var got := {}                            # pieces fetched since the game began: number -> bytes
var http: HTTPRequest
var http_for := ""                       # "index", "piece", "link"
var link := ""
var top := 0.0                           # how far the list is scrolled, in rows
var look_t := 0.0
var from_menu := true
var picking := false                     # (a browser's file window is up)
var intent_seen := ""
var intent_t := 0.0


func _ready() -> void:
	http = HTTPRequest.new()
	http.use_threads = not OS.has_feature("web")
	http.timeout = 20.0
	http.max_redirects = 6
	http.request_completed.connect(_fetched)
	add_child(http)
	get_window().files_dropped.connect(_dropped)


func open(p: int) -> void:
	if main.state != main.SONGS:
		from_menu = main.state == main.MENU
		main.shelf_from = main.state
		main.state = main.SONGS
	pages = []
	SongLibrary.load_all()
	_to(p)
	if p == FIND and SongLibrary.stale() and http_for == "" and DisplayServer.get_name() != "headless":
		_ask(SongLibrary.base + "index.json", "index")


func _to(p: int, back_too := true) -> void:
	if back_too and main.state == main.SONGS and pages.size() < 8 and page != p:
		pages.append([page, sel])
	page = p
	sel = 0
	top = 0.0
	typing = ""
	sure = false
	say("")
	fill()


func say(s: String, wrong := false) -> void:
	note = s
	bad = wrong
	note_t = 0.0


# -- what is listed --------------------------------------------------------------------------------
func fill() -> void:
	rows = []
	match page:
		FIND:
			for i: int in SongLibrary.find(query, shelf):
				var e: Dictionary = SongLibrary.songs[i]
				rows.append({"t": e.t, "d": "%s%s" % [e.c, ", " + e.y if e.y else ""], "n": SongLibrary.clock(e.n), "id": i})
		ADD:
			if can_choose():
				rows.append({"t": "CHOOSE A FILE", "d": "a .mid or .midi file on this device", "do": "file"})
			if not folders().is_empty():
				var n := files().size()
				rows.append({"t": "FROM A FOLDER", "d": "%s in %s" % ["%d MIDI file%s" % [n, "" if n == 1 else "s"] if n else "nothing yet", ", ".join(folders().map(func(f: Array) -> String: return f[0]))], "do": "folder"})
			rows.append({"t": "FROM A LINK", "d": "the address of a .mid file on the web", "do": "link"})
			rows.append({"t": "FIND SONGS", "d": "%d free pieces, to listen to and keep" % SongLibrary.find("").size() if SongLibrary.shelves.is_empty() else "free pieces, to listen to and keep", "do": "find"})
			rows.append({"t": "YOUR SONGS", "d": "%d kept" % Songs.own.size() if Songs.own.size() else "none yet", "do": "mine"})
		FOLDER:
			for f: Dictionary in files():
				rows.append({"t": f.name, "d": "%s, %d KB" % [f.where, ceili(f.size / 1024.0)], "path": f.path})
		MINE:
			for i: int in Songs.all():
				if Songs.is_own(i):
					rows.append({"t": Songs.title(i), "d": str(Songs.about(i).get("maker", "")), "song": i})
		ONE:
			rows = [{"t": "PLAY IT", "d": "", "do": "play"}, {"t": "RENAME", "d": "", "do": "name"}, {"t": "REMOVE", "d": "", "do": "remove"}]
	sel = clampi(sel, 0, maxi(0, rows.size() - 1))


## The folders looked in for files, where a game may look: [what it is called, where].
static func folders() -> Array:
	var o := []
	if OS.get_name() in ["Linux", "Windows", "macOS"]:
		for d: Array in [["Downloads", OS.SYSTEM_DIR_DOWNLOADS], ["Music", OS.SYSTEM_DIR_MUSIC]]:
			var p := OS.get_system_dir(d[1])
			if p != "" and DirAccess.dir_exists_absolute(p) and not o.any(func(x: Array) -> bool: return x[1] == p):
				o.append([d[0], p])
		if OS.has_feature("template"):
			var here_ := OS.get_executable_path().get_base_dir().path_join("midi")
			if DirAccess.dir_exists_absolute(here_):
				o.append(["the game's midi folder", here_])
	elif OS.get_name() == "iOS":
		var u := ProjectSettings.globalize_path("user://midi")       # (Files shows it: On My iPhone, Baketris)
		DirAccess.make_dir_recursive_absolute(u)
		o.append(["Files, Baketris, midi", u])
	return o


static func files() -> Array:
	var o := []
	for f: Array in folders():
		_look(f[1], f[0], 1 if f[0] != "Downloads" else 0, o)
	o.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at > b.at)
	return o


static func _look(dir: String, where: String, deep: int, o: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for n in d.get_files():
		if n.get_extension().to_lower() in ["mid", "midi"] and o.size() < 500:
			var p := dir.path_join(n)
			var f := FileAccess.open(p, FileAccess.READ)
			if f and f.get_length() <= Songs.MAX_BYTES:
				o.append({"name": n.get_basename(), "path": p, "where": where, "size": f.get_length(), "at": FileAccess.get_modified_time(p)})
	if deep > 0:
		for n in d.get_directories().slice(0, 200):
			if not n.begins_with("."):
				_look(dir.path_join(n), where + "/" + n, deep - 1, o)


static func game_mode() -> bool:             # Steam's own full-screen session: no other window can come up there
	return OS.get_environment("SteamGamepadUI") == "1" or OS.get_environment("XDG_CURRENT_DESKTOP").to_lower() == "gamescope" or OS.get_environment("GAMESCOPE_WAYLAND_DISPLAY") != ""


static func can_choose() -> bool:
	return OS.has_feature("web") or (DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE) and not game_mode())


# -- a song comes in ----------------------------------------------------------------------------------
## A file's bytes: kept if they are a song. Answers its number, or -1 (and says why).
func take_in(b: PackedByteArray, file: String, more := {}) -> int:
	var c := check(b)
	if c.has("why"):
		say(c.why, true)
		if main.state != main.SONGS:
			main.ui.toast(str(c.why).to_upper())
		main.audio.play("tick", 0.4, 0.7)
		return -1
	var name := nice(file)
	var t := str(c.title).strip_edges()
	if name.length() < 3 and t.length() >= 3 and not t.to_lower() in JUNK:
		name = t
	if not more.has("maker") and str(c.maker) != "":
		more.maker = c.maker
	var i := Songs.add(b, name if name else "MY SONG", more)
	if i < 0:
		say("It could not be kept: " + ("%d songs is the most." % Songs.MAX_OWN if Songs.own.size() >= Songs.MAX_OWN else "no room, or the folder cannot be written."), true)
		return -1
	if main.state in [main.MENU, main.SETTINGS, main.SONGS]:
		choose(i)
		main.audio.play("level", 0.5)
		if main.state == main.MENU and main.step == main.STEP_MUSIC:
			main.go_step(main.STEP_MUSIC)
	main.ui.toast("ADDED: " + Songs.title(i))
	say("Added: %s. It is playing." % Songs.title(i))
	fill()
	return i


## Is it a song? {title, maker, secs}, or {why}.
func check(b: PackedByteArray) -> Dictionary:
	if b.is_empty():
		return {"why": "That file could not be read."}
	if b.size() > Songs.MAX_BYTES:
		return {"why": "That file is too big to be a song."}
	var m: MusicPlayer = main.audio.music
	if not m.works():
		return {"why": m.why if m.why else "There is no music on this device."}
	var id := m.give(MusicPlayer.MIDI, b)
	if id <= 0:
		return {"why": m.text(MusicPlayer.ERROR)}
	var v := m.text(MusicPlayer.INFO, id).split("\n")
	m.ask(MusicPlayer.FORGET, id)
	return {"title": v[0], "maker": v[1] if v.size() > 1 else "", "secs": float(v[2]) if v.size() > 2 else 0.0}


## A file's name as a song's: "02_fur-elise (1).mid" is FUR ELISE.
static func nice(file: String) -> String:
	var s := file.uri_decode().replace("\\", "/").get_file()
	if s.contains(":"):
		s = s.get_slice(":", s.get_slice_count(":") - 1).get_file()
	if s.get_extension().to_lower() in ["mid", "midi", "kar", "rmi"]:
		s = s.get_basename()
	s = RegEx.create_from_string("[_+\\s]+|(?<=\\w)-(?=\\w)|\\.").sub(s, " ", true)
	s = RegEx.create_from_string("\\(\\d+\\)$|^\\d{1,3}\\s+(?=\\D)").sub(s, "", true).strip_edges()
	if RegEx.create_from_string("\\p{L}{2}").search(s) == null or RegEx.create_from_string("^[0-9a-fA-F-]{12,}$").search(s.replace(" ", "")):
		return ""
	return Songs.clean(s)


func choose(i: int) -> void:
	_trial_off()
	main.settings.song = i
	main.settings.save()
	if not from_menu and main.state == main.SONGS:
		main._start_music()
		main.audio.pause_music(false)
	else:
		main.audio.start_song(i)


func _trial_off() -> void:
	if trial >= 0:
		trial = -1
		main.audio.forget(Songs.TRIAL)
		Songs.trial = {}


## Listening to a piece of the library, in the theme that is on.
func listen(i: int) -> void:
	want = -1
	var b: PackedByteArray = got[i] if got.has(i) else SongLibrary.here(i)
	if b.is_empty():
		want = i
		say("Fetching %s" % SongLibrary.songs[i].t)
		_ask(SongLibrary.base + str(SongLibrary.songs[i].f), "piece")
		return
	got[i] = b
	main.audio.forget(Songs.TRIAL)
	Songs.trial = SongLibrary.about(i)
	Songs.trial.bytes = b
	trial = i
	main.audio.start_song(Songs.TRIAL)
	if not main.audio.playing():
		say(main.audio.music.why if main.audio.music.why else "That one does not play.", true)
	else:
		say("")


func kept(i: int) -> int:
	for n: int in Songs.own:
		if Songs.own[n].file == SongLibrary.songs[i].f:
			return Songs.OWN + n
	return -1


func keep() -> void:
	if trial < 0:
		return
	var b: PackedByteArray = got[trial]
	var k := kept(trial)
	if k < 0:
		var a := SongLibrary.about(trial)
		k = Songs.add(b, a.title, a)
	if k < 0:
		say("It could not be kept.", true)
		return
	main.settings.song = k                               # (it goes on playing as it is)
	main.settings.save()
	main.audio.play("level", 0.5)
	say("Kept: %s is in your songs, and picked." % Songs.title(k))


# -- the web ------------------------------------------------------------------------------------------------
func _ask(url: String, what: String) -> void:
	if http_for != "":
		http.cancel_request()
	http_for = what
	http.body_size_limit = SongLibrary.INDEX_MAX if what == "index" else Songs.MAX_BYTES
	if http.request(url) != OK:
		_fetched(HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray())


func _fetched(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var what := http_for
	http_for = ""
	var ok := result == HTTPRequest.RESULT_SUCCESS and code == 200
	match what:
		"index":
			if ok and SongLibrary.take_index(body) and main.state == main.SONGS and page == FIND:
				fill()
		"piece":
			var i := want
			want = -1
			if i < 0 or i >= SongLibrary.songs.size():
				return
			if ok and SongLibrary.right(i, body):
				got[i] = body
				if main.state == main.SONGS and page == FIND:
					listen(i)
			else:
				say("It could not be fetched: is there a connection?" if code == 0 else "It could not be fetched (%d)." % code, true)
		"link":
			if ok:
				if take_in(body, link.get_slice("?", 0), {"source": link}) >= 0:
					typing = ""
			elif result == HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED:
				say("What is there is too big to be a song.", true)
			elif code == 0 and OS.has_feature("web"):
				say("That site does not let other pages read its files. Save it, then CHOOSE A FILE.", true)
			else:
				say("Nothing could be fetched there%s." % (" (%d)" % code if code else ""), true)


func fetch_link(s: String) -> void:
	link = s.strip_edges()
	if not (link.begins_with("http://") or link.begins_with("https://")):
		link = "https://" + link
	if link.length() > 2000 or not link.contains(".") or link.contains(" "):
		say("That is not a link.", true)
		return
	say("Fetching %s" % SongLibrary.host(link))
	_ask(link, "link")


# -- files from outside: a window's, dropped, opened with the game ---------------------------------------------
func choose_file() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.bkFiles && bkFiles.pick()", true)
		picking = true
		return
	var e := DisplayServer.file_dialog_show("Add a MIDI file", OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS), "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
		PackedStringArray(["*.mid,*.midi;MIDI files;audio/midi,audio/x-midi,audio/mid"]), func(ok: bool, paths: PackedStringArray, _f: int) -> void:
			if ok:
				_dropped.call_deferred(paths))
	if e != OK:
		say("No file window could be opened here." + (" Try FROM A FOLDER." if not folders().is_empty() else ""), true)


func _dropped(paths: PackedStringArray) -> void:
	for p in paths.slice(0, 20):
		take_file(p)


func take_file(p: String) -> int:
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null or f.get_length() > Songs.MAX_BYTES:
		say("That file could not be read." if f == null else "That file is too big to be a song.", true)
		if main.state != main.SONGS:
			main.ui.toast(note.to_upper())
		return -1
	return take_in(f.get_buffer(f.get_length()), p)


## A file named when the game was started, or (Android) opened or shared with it while it runs.
func from_outside(args: PackedStringArray) -> void:
	for a in args:
		if a.get_extension().to_lower() in ["mid", "midi"] and not a.begins_with("-") and FileAccess.file_exists(a):
			take_file(a)


func _android_intent() -> void:
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var act: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	var it: Variant = act.getIntent() if act else null
	if it == null:
		return
	var what := str(it.getAction())
	if what != "android.intent.action.VIEW" and what != "android.intent.action.SEND":
		return
	var uri: Variant = it.getData() if what.ends_with("VIEW") else it.getParcelableExtra("android.intent.extra.STREAM")
	var u := str(uri.toString()) if uri else ""
	if u == "" or u == intent_seen:
		return
	intent_seen = u
	it.setAction("android.intent.action.MAIN")           # (once)
	take_file(u)


# -- every frame --------------------------------------------------------------------------------------------------
func tick(dt: float) -> void:
	note_t += dt
	if OS.get_name() == "Android" and main.state != main.BOOT:
		intent_t -= dt
		if intent_t <= 0.0:
			intent_t = 1.0
			_android_intent()
	if picking:
		var n: Variant = JavaScriptBridge.eval("window.bkFiles ? bkFiles.name() : ''", true)
		if n is String and n != "":
			var d: Variant = JavaScriptBridge.eval("bkFiles.take()", true)
			picking = false
			if d is PackedByteArray:
				take_in(d, n)
	if main.state != main.SONGS:
		return
	look_t += dt
	if look_t > 2.0:
		look_t = 0.0
		if page == FOLDER or (page == ADD and typing == ""):      # (a file saved meanwhile shows up)
			var was: String = rows[sel].t if rows else ""
			fill()
			for k in rows.size():
				if rows[k].t == was:
					sel = k
	var show_ := shown()
	var to := clampf(sel - floorf(show_ / 2.0), 0.0, maxf(0.0, rows.size() - show_))
	top = lerpf(top, to, 1.0 - exp(-dt * 18.0))
	if absf(top - to) < 0.004:
		top = to


func shown() -> int:
	return 4 if typing else 8


# -- what is pressed --------------------------------------------------------------------------------------------------
func grid() -> Array:
	return LINKS if typing == "link" else LETTERS


func nav(d: String) -> void:
	main.audio.play("move", 0.5)
	if typing:
		var g := grid()
		var v: Vector2i = {"left": Vector2i.LEFT, "right": Vector2i.RIGHT, "up": Vector2i.UP, "down": Vector2i.DOWN}[d]
		var y := posmod(key_at.y + v.y, g.size() + 1)
		var n: int = KEYS_END.size() if y == g.size() else (g[y] as String).length()
		if y != key_at.y:                             # (the keys under one another, whatever a row's number of them)
			var was: int = KEYS_END.size() if key_at.y == g.size() else (g[key_at.y] as String).length()
			key_at = Vector2i(clampi(int((key_at.x + 0.5) / was * n), 0, n - 1), y)
		else:
			key_at.x = posmod(key_at.x + v.x, n)
		return
	match d:
		"up", "down":
			if rows:
				sel = posmod(sel + (1 if d == "down" else -1), rows.size())
				sure = false
		"left", "right":
			if page == FIND:
				tab(1 if d == "right" else -1)


func tab(d: int) -> void:
	if page != FIND or SongLibrary.shelves.is_empty() or typing:
		return
	query = ""
	shelf = posmod(shelf + d, SongLibrary.shelves.size())
	sel = 0
	top = 0.0
	fill()


func press() -> void:                               # A, ENTER
	if typing:
		_key_pressed(KEYS_END[key_at.x] if key_at.y == grid().size() else grid()[key_at.y][key_at.x])
		return
	if rows.is_empty():
		return
	main.audio.play("tick", 0.6)
	var r: Dictionary = rows[sel]
	if r.has("id"):
		if trial == r.id:
			if kept(trial) >= 0:
				if main.settings.song != kept(trial):
					main.settings.song = kept(trial)
					main.settings.save()
				leave()
			else:
				keep()
		elif want != r.id:
			listen(r.id)
	elif r.has("path"):
		take_file(r.path)
	elif r.has("song"):
		one = r.song
		_to(ONE)
		if main.audio.song != one:
			main.audio.start_song(one)
	else:
		match r.do:
			"file": choose_file()
			"folder": _to(FOLDER)
			"find": _to(FIND)
			"mine": _to(MINE)
			"link":
				if OS.has_feature("web"):
					var u: Variant = JavaScriptBridge.eval("prompt('The address of a .mid file') || ''", true)
					if u is String and u != "":
						fetch_link(u)
					return
				text = ""
				if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) and DisplayServer.clipboard_has():
					var c := DisplayServer.clipboard_get().strip_edges()
					if c.length() < 2000 and (c.begins_with("http://") or c.begins_with("https://")) and not c.contains("\n"):
						text = c
				type("link")
			"play":
				choose(one)
				leave()
			"name":
				text = Songs.title(one)
				type("name")
			"remove":
				if not sure:
					sure = true
					return
				sure = false
				var t := Songs.title(one)
				main.audio.forget(one)
				Songs.remove(one)
				if main.settings.song == one:
					main.settings.song = 0
					main.settings.save()
				back()
				fill()
				say("Removed: %s" % t)


func type(what: String) -> void:
	typing = what
	key_at = Vector2i.ZERO
	if main.by_touch() and what != "search" and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) and not OS.has_feature("web"):
		DisplayServer.virtual_keyboard_show(text, Rect2(), DisplayServer.KEYBOARD_TYPE_URL if what == "link" else DisplayServer.KEYBOARD_TYPE_DEFAULT)
	fill()


func typed() -> String:
	return query if typing == "search" else text


func _typed(s: String) -> void:
	if typing == "search":
		query = s.left(40)
		sel = 0
		top = 0.0
		fill()
	else:
		text = s.left(Songs.NAME_MAX if typing == "name" else 2000)


func _key_pressed(k: String) -> void:
	main.audio.play("tick", 0.4)
	match k:
		"SPACE": _typed(typed() + " ")
		"DELETE": _typed(typed().left(-1))
		"DONE": done()
		_: _typed(typed() + k)


func done() -> void:
	var what := typing
	typing = ""
	DisplayServer.virtual_keyboard_hide()
	match what:
		"name":
			if text.strip_edges():
				Songs.rename(one, text)
				say("Its name is %s now." % Songs.title(one))
		"link":
			if text.strip_edges():
				fetch_link(text)
	fill()


func pad_x() -> void:
	if typing:
		_key_pressed("DELETE")
	elif page == FIND:
		keep()


func pad_y() -> void:
	if typing:
		done()
	elif page == FIND:
		type("search")


## A key of a keyboard; true if it was for here.
func key(e: InputEventKey) -> bool:
	if not e.pressed:
		return false
	if e.keycode == KEY_ESCAPE:
		back()
		return true
	if e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER:
		if typing == "search" and rows:
			done()
		elif typing:
			done()
			return true
		else:
			press()
		return true
	if e.keycode == KEY_BACKSPACE and (typing or (page == FIND and query)):
		if not typing:
			typing = "search"
		_typed("" if e.ctrl_pressed else typed().left(-1))
		return true
	if (e.ctrl_pressed or e.meta_pressed) and e.keycode == KEY_V and DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		if typing or page == ADD:
			if not typing:
				text = ""
				type("link")
			_typed(typed() + DisplayServer.clipboard_get().strip_edges().replace("\n", ""))
		return true
	if e.unicode >= 32 and e.unicode != 127 and not e.ctrl_pressed and not e.meta_pressed and (typing or (page == FIND and e.unicode != 32)):
		if not typing:                                # on the library's page one just types
			typing = "search"
		var c := String.chr(e.unicode)
		_typed(typed() + (c.to_upper() if typing != "link" else c))
		return true
	return typing != "" and not e.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]


func hit(kind: String, arg: Variant) -> void:
	match kind:
		"shelf":
			if arg != shelf or query:
				main.audio.play("tick", 0.5)
				query = ""
				typing = ""
				shelf = arg
				sel = 0
				top = 0.0
				fill()
		"search": 
			main.audio.play("tick", 0.4)
			type("search")
		"letter":
			key_at = arg
			press()
		"item":
			var again: bool = arg == sel
			sel = arg
			sure = sure and again
			if typing == "search":
				done()
			var r: Dictionary = rows[sel]
			if r.has("id") and trial == r.id:             # (a tap listens; KEEP is a button)
				main.audio.play("move", 0.5)
			else:
				press()


func back() -> void:
	main.audio.play("tick", 0.4)
	if typing:
		if typing == "search":
			done()
		else:
			typing = ""
			DisplayServer.virtual_keyboard_hide()
		return
	if page == FIND and query:
		query = ""
		fill()
		return
	if pages.is_empty():
		leave()
		return
	var p: Array = pages.pop_back()
	_to(p[0], false)
	sel = clampi(p[1], 0, maxi(0, rows.size() - 1))


## Out of here, back where it was opened from; the picked song plays (or, in a pause, waits).
func leave() -> void:
	if http_for == "piece":
		http.cancel_request()
		http_for = ""
	want = -1
	typing = ""
	pages = []
	DisplayServer.virtual_keyboard_hide()
	var was: bool = trial >= 0 and main.settings.song == kept(trial)
	if was and main.audio.song == Songs.TRIAL:             # kept while it played: it goes on as what it is now
		main.audio.adopt(Songs.TRIAL, main.settings.song)
		trial = -1
		Songs.trial = {}
	_trial_off()
	main.shelf_left()


# -- drawing ----------------------------------------------------------------------------------------------------------------
func draw(ui: GameUI) -> void:
	const R := Rect2(48, 34, 640, 700)
	const X := 84.0
	ui.panel(R)
	ui.txt(TITLES[page] if page != ONE else Songs.title(one), X, 92, ui.fit(TITLES[page] if page != ONE else Songs.title(one), 330.0 if page == FIND else 560.0, 42, GameUI.HEAVY), ui.col("accent"), 0, GameUI.HEAVY)
	var y0 := 118.0
	if page == FIND:
		var box := Rect2(430, 58, 234, 42)                    # what is looked for
		ui.draw_rect(box, ui.col("text", 0.10))
		ui.draw_rect(box, ui.col("accent") if typing else ui.col("line", 0.8), false, 2.0)
		var q := query if query or typing else "SEARCH"
		if typing and fmod(ui.t, 1.0) < 0.5:
			q += "|"
		ui.txt(q, box.position.x + 14, 87, ui.fit(q, 206.0, 23), ui.col("text") if query or typing else ui.col("dim"))
		ui.hit(box.grow(8), "songs", ["search", null])
		_shelves(ui, y0)
		y0 = 166.0
	if typing == "name" or typing == "link":
		var s := text + ("|" if fmod(ui.t, 1.0) < 0.5 else " ")
		ui.txt("ITS NAME" if typing == "name" else "THE ADDRESS OF A .MID FILE", X, 150, 20, ui.col("dim"))
		ui.draw_rect(Rect2(X - 10, 162, 588, 48), ui.col("text", 0.10))
		ui.txt(s if s.length() < 60 else "…" + s.right(58), X + 4, 195, ui.fit(s if s.length() < 60 else "…" + s.right(58), 566.0, 26), ui.col("text"))
	else:
		_list(ui, y0)
	if typing:
		_letters(ui, 430.0)
	else:
		_foot(ui)
	if main.by_touch():
		ui._touch_row(_buttons())
	else:
		ui._hints(_buttons())


func _buttons() -> Array:
	if typing:
		return [["A", "TYPE"], ["X", "DELETE"], ["Y", "DONE"], ["B", "BACK"]] if not main.by_touch() else [["Y", "DONE"], ["B", "BACK"]]
	var r: Dictionary = rows[sel] if rows else {}
	match page:
		FIND:
			var on: bool = r.has("id") and r.id == trial
			if main.by_touch():
				return [["A", ("PLAY WITH IT" if kept(trial) >= 0 else "KEEP IT") if on else "LISTEN"], ["B", "BACK"], ["Y", "SEARCH"]]
			return [["A", ("PLAY WITH IT" if kept(trial) >= 0 else "KEEP") if on else "LISTEN"], ["B", "BACK"], ["Y", "SEARCH"]] + ([["X", "KEEP"]] if trial >= 0 and not on and kept(trial) < 0 else [])
		FOLDER: return [["A", "ADD"], ["B", "BACK"]]
		ONE: return [["A", "SURE?" if sure else "OK"], ["B", "BACK"]]
	return [["A", "OPEN"], ["B", "BACK"]]


func _shelves(ui: GameUI, y: float) -> void:
	var all := SongLibrary.shelves
	if query or typing:
		ui.txt("%d FOUND" % rows.size() if query else "TYPE A TITLE, A COMPOSER OR A KIND OF MUSIC", 84, y + 24, 20, ui.col("dim"))
		return
	if all.is_empty():
		return
	var ws := all.map(func(s: Array) -> float: return GameUI.HEAVY.get_string_size(s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x + 26.0)
	var from := shelf                                        # as many as fit, the one that is on among them
	var room: float = 556.0 - ws[shelf]
	while from > 0 and room > ws[from - 1] and shelf - from < 2:
		from -= 1
		room -= ws[from]
	var x := 88.0
	if from > 0:
		ui.txt("◂", 70, y + 24, 20, ui.col("dim"), 1)
		ui.hit(Rect2(50, y - 6, 36, 44), "songs", ["shelf", from - 1])
	for i in range(from, all.size()):
		if x + ws[i] > 662.0:
			ui.txt("▸", 672, y + 24, 20, ui.col("dim"), 1)
			ui.hit(Rect2(650, y - 6, 38, 44), "songs", ["shelf", i])
			break
		if i == shelf:
			ui.slab(Rect2(x - 4, y, ws[i] - 6, 34), ui.col("accent", 0.95), 6)
		ui.txt(all[i][0], x + ws[i] * 0.5 - 7, y + 25, 21, ui.on_accent() if i == shelf else ui.col("text", 0.8), 1, GameUI.HEAVY)
		ui.hit(Rect2(x - 6, y - 6, ws[i], 46), "songs", ["shelf", i])
		x += ws[i]


func _list(ui: GameUI, y0: float) -> void:
	var n := shown()
	var clip := Rect2(60, y0, 616, n * LINE)
	if rows.is_empty():
		var s := {FIND: "Nothing with that in it." if query else "The list has not come yet: is there a connection?",
			FOLDER: "No .mid files there yet. Save some, and they show up here.", MINE: "None yet. FIND SONGS has plenty, and any MIDI file will do."}.get(page, "") as String
		ui.txt(s, 368, y0 + 90, 21, ui.col("text", 0.8), 1)
		return
	for i in range(maxi(0, floori(top)), mini(rows.size(), ceili(top) + n)):
		var y := y0 + (i - top) * LINE
		if y < y0 - 1.0 or y + LINE > clip.end.y + 1.0:
			continue
		var r: Dictionary = rows[i]
		var on := i == sel
		ui.hit(Rect2(60, y, 616, LINE), "songs", ["item", i])
		if on:
			ui.slab(Rect2(70, y + 2, 592, LINE - 4), ui.col("accent", 0.95), 8)
		var c := ui.on_accent() if on else ui.col("text")
		var t: String = "REMOVE: SURE?" if r.get("do") == "remove" and sure and on else r.t
		var right := 652.0
		if r.has("n"):
			ui.txt(r.n, right - 4, y + 32, 19, c if on else ui.col("dim"), 2)
			right -= 58.0
		if r.has("id"):
			if trial == r.id and main.audio.playing():
				for b in 5:
					var h: float = 5.0 + 17.0 * absf(sin(ui.t * (5.0 + b) + b * 1.7)) * (0.4 + 0.6 * main.audio.beat)
					ui.draw_rect(Rect2(right - 46 + b * 8, y + 34 - h, 5, h), c)
				right -= 54.0
			elif want == r.id:
				ui.txt("…", right - 20, y + 32, 24, c, 1)
				right -= 54.0
			if kept(r.id) >= 0:
				ui.txt("KEPT", right - 4, y + 32, 17, c if on else ui.col("accent"), 2, GameUI.HEAVY)
				right -= 48.0
		elif r.has("song") and r.song == main.settings.song:
			ui.txt("PICKED", right - 4, y + 32, 17, c if on else ui.col("accent"), 2, GameUI.HEAVY)
			right -= 70.0
		if r.d:
			ui.txt(t, 92, y + 25, ui.fit(t, right - 104.0, 25, GameUI.HEAVY), c, 0, GameUI.HEAVY)
			ui.txt(r.d, 92, y + 43, ui.fit(r.d, right - 104.0, 16), c if on else ui.col("dim"))
		else:
			ui.txt(t, 92, y + 34, ui.fit(t, right - 104.0, 28, GameUI.HEAVY), c, 0, GameUI.HEAVY)
	if top > 0.5:
		ui.txt("▲", 670, y0 + 8, 15, ui.col("dim"), 1)
	if top + n < rows.size() - 0.5:
		ui.txt("▼", 670, clip.end.y - 2, 15, ui.col("dim"), 1)


## Under the list: what is known of the piece the cursor is on (its licence, where it is from), or what is going on.
func _foot(ui: GameUI) -> void:
	var y := 166.0 + 8 * LINE + 30.0 if page == FIND else 640.0
	var l: Array = []
	if rows and page == FIND and rows[sel].has("id"):
		var i: int = rows[sel].id
		var e: Dictionary = SongLibrary.songs[i]
		l = ["%s.  %s, %s" % [e.s if e.s else "Music", e.i.to_lower() if e.i else "", SongLibrary.clock(e.n)], "%s%s" % [SongLibrary.licence(i), ", " + e.a if e.a else ""], "From " + SongLibrary.host(e.u) if e.l != "OWN" else ""]
	elif page in [MINE, ONE] and (rows or page == ONE):
		var a := Songs.about(one if page == ONE else rows[sel].song)
		l = [a.get("maker", ""), a.get("licence", ""), ("From " + SongLibrary.host(a.source)) if a.get("source") else ""].filter(func(s: String) -> bool: return s != "")
	elif page == ADD:
		l = [["Or drop one on the window.", "Or open or share one with Baketris, from any app."][1 if OS.get_name() == "Android" else 0]] if OS.get_name() in ["Linux", "Windows", "macOS", "Web", "Android"] and not game_mode() and not main.phone() or OS.get_name() == "Android" else []
		l.append("What you add stays on this device: the game sends nothing.")
	if note and (page != FIND or note_t < 6.0 or bad or want >= 0):
		ui.draw_rect(Rect2(60, 698, 616, 28), ui.col("accent", 0.18))
		ui.txt(note, 368, 718, ui.fit(note, 596.0, 20), ui.col("hot") if bad else ui.col("text"), 1)
	for s: String in l.slice(0, 3):
		ui.txt(s, 84, y, ui.fit(s, 580.0, 18), ui.col("text", 0.75))
		y += 24.0


func _letters(ui: GameUI, y: float) -> void:
	var g := grid()
	for r in g.size() + 1:
		var n: int = KEYS_END.size() if r == g.size() else (g[r] as String).length()
		var w := 584.0 / n
		for k in n:
			var q := Rect2(76 + k * w, y + r * 50.0, w - 6, 44)
			var on := key_at == Vector2i(k, r)
			ui.draw_rect(q, ui.col("accent", 0.95) if on else ui.col("text", 0.10))
			var s: String = KEYS_END[k] if r == g.size() else g[r][k]
			ui.txt(s, q.get_center().x, q.position.y + 31, 25, ui.on_accent() if on else ui.col("text"), 1, GameUI.HEAVY if typing != "link" or r == g.size() else GameUI.SEMI)
			ui.hit(q.grow(3), "songs", ["letter", Vector2i(k, r)])
