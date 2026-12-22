extends SceneTree
## A player's own songs: kept, renamed, removed, remembered; files that are none, or try something; the library's list and looking
## through it; and all of it from a pad, a keyboard and a finger, from the menus, the settings and a pause.
##   godot --headless --path . --fixed-fps 60 -s tests/test_songs.gd

const DIR := "user://songs_test"
var main: Node
var s: Settings

func frames(n: int) -> void:
	for k in n:
		await process_frame

func pad(b: int) -> void:
	main.pad_button(b, true)
	main.pad_button(b, false)
	await frames(1)

func type(t: String) -> void:
	for c in t:
		var e := InputEventKey.new()
		e.pressed = true
		e.unicode = c.unicode_at(0)
		e.keycode = OS.find_keycode_from_string(c.to_upper()) if c != " " else KEY_SPACE
		main._key(e)
	await frames(1)

func key(k: int) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = k as Key
	main._key(e)
	e = e.duplicate()
	e.pressed = false
	main._key(e)
	await frames(1)

func wipe() -> void:
	var d := DirAccess.open(DIR)
	if d:
		for f in d.get_files():
			d.remove(f)

func again() -> void:
	Songs.read_ = false
	Songs.load_own()

func song(n: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes("res://audio/songs/%s.mid" % n)

func _initialize() -> void:
	Songs.dir = DIR
	wipe()
	again()
	store()
	names()
	library()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.settings.path = "user://test_songs.json"
	while main.state == main.BOOT:
		await process_frame
	s = main.settings
	pressed()
	kinds_()
	s.song = 0
	s.mode = Rules.BAKETRIS
	main.mode = Rules.BAKETRIS
	saves()
	await files()
	await by_pad()
	await by_keyboard()
	await by_finger()
	await from_pause()
	wipe()
	quit(TestLib.done("songs"))

func store() -> void:
	TestLib.eq(Songs.all(), range(Songs.count()), "to begin with, the game's songs")
	var a := Songs.add(song("undertow"), "  Ta\tda\n!  ")
	var b := Songs.add(song("victory_lap"), "Another", {"maker": "Somebody", "licence": "CC BY 4.0", "source": "https://example.org/x"})
	TestLib.ok(a >= Songs.OWN and b >= Songs.OWN and a != b, "two songs kept")
	TestLib.eq(Songs.title(a), "TA DA !", "a name on one line")
	TestLib.eq(Songs.all(), range(Songs.count()) + [b, a], "listed after the game's, by name")
	TestLib.eq(Songs.add(song("undertow"), "again"), a, "the same file is the same song")
	again()
	TestLib.eq(Songs.all(), range(Songs.count()) + [b, a], "still there the next time")
	TestLib.eq([Songs.about(b).maker, Songs.about(b).licence, Songs.about(b).source], ["Somebody", "CC BY 4.0", "https://example.org/x"], "whose it is, its licence and where from stay with it")
	TestLib.eq(Songs.bytes(a), song("undertow"), "the file as it was")
	Songs.rename(a, "abc")
	TestLib.eq(Songs.title(a), "ABC", "renamed")
	Songs.remove(a)
	TestLib.ok(not Songs.has(a) and Songs.bytes(a).is_empty(), "removed")
	TestLib.eq(DirAccess.get_files_at(DIR).size(), 2, "with its file")
	var c := Songs.add(song("korobeiniki"), "c")
	TestLib.ok(c != b, "a number is not given twice")
	Songs.remove(b)
	Songs.remove(c)
	TestLib.eq(Songs.add(PackedByteArray(), "x"), -1, "nothing is no song")
	var big := PackedByteArray()
	big.resize(Songs.MAX_BYTES + 1)
	TestLib.eq(Songs.add(big, "x"), -1, "too much is none either")
	# a list somebody has been at
	for bad: String in ["", "{", "[]", '{"songs": 3}', '{"songs": {"x": 1, "-1": {"file": "a.mid"}, "2": {"file": "../../baketris.json"}, "3": {"file": "/etc/passwd"}, "4": {"file": "gone.mid"}, "99999999999": {"file": "a.mid"}}}']:
		var f := FileAccess.open(DIR.path_join("songs.json"), FileAccess.WRITE)
		f.store_string(bad)
		f.close()
		again()
		TestLib.eq(Songs.all(), range(Songs.count()), "a bad list: %s" % bad.left(20))
	wipe()
	again()

func names() -> void:
	for n: Array in [["/home/x/Downloads/02_fur-elise (1).mid", "FUR ELISE"], ["C:\\Music\\Take.On_Me.MIDI", "TAKE ON ME"], ["content://com.android.externalstorage.documents/document/primary%3ADownload%2FMaple%20Leaf.mid", "MAPLE LEAF"],
			["content://media/external/123", ""], ["0123456789abcdef.mid", ""], ["../../../etc/passwd.mid", "PASSWD"], ["Žluťoučký kůň.mid", "ŽLUŤOUČKÝ KŮŇ"], ["7.mid", ""]]:
		TestLib.eq(SongShelf.nice(n[0]), n[1], "a name for " + n[0])

## Godot gives jobs that are not pressing a few of its threads only (one of 4). With all of those taken, as by themes being put together, what the
## main thread waits for must come all the same: 2.0.0 stood still for ever here. (The jobs let go by themselves after 5 s: a failure, not a hang.)
func pressed() -> void:
	var t0 := Time.get_ticks_msec()
	var go := [false]
	var held := []
	for k in OS.get_processor_count():
		held.append(WorkerThreadPool.add_task(func() -> void:
			while not go[0] and Time.get_ticks_msec() - t0 < 5000:
				OS.delay_msec(2)))
	OS.delay_msec(20)
	var a: AudioDirector = main.audio
	var t := 0
	while a.sfx_sets.has(t):
		t += 1
	a.want_theme(t)
	TestLib.ok(a.sfx_set(t).size() == AudioDirector.SFX.size() and a.sfx_set(t)[AudioDirector.SFX[0]] != null, "a theme's sounds come")
	SongLibrary.load_all()
	SongLibrary.ready = false
	SongLibrary.begin()
	SongLibrary.load_all()
	TestLib.ok(SongLibrary.songs.size() > 300, "and the list of songs")
	TestLib.ok(Time.get_ticks_msec() - t0 < 4000, "though every other place is taken (%d ms)" % (Time.get_ticks_msec() - t0))
	go[0] = true
	for h: int in held:
		WorkerThreadPool.wait_for_task_completion(h)

func library() -> void:
	TestLib.eq(SongLibrary.plain("Für Elise (No. 25), l'été"), "fur elise no 25 lete", "plain words")
	SongLibrary.load_all()
	TestLib.ok(SongLibrary.songs.size() > 300 and SongLibrary.shelves.size() >= 8, "the list comes with the game (%d pieces, %d shelves)" % [SongLibrary.songs.size(), SongLibrary.shelves.size()])
	TestLib.eq(SongLibrary.shelves[0][0], "FAMOUS", "the first shelf")
	TestLib.ok(SongLibrary.shelves[0][1].size() >= 20, "twenty tunes everybody knows (%d)" % SongLibrary.shelves[0][1].size())
	for i: int in SongLibrary.shelves[0][1]:
		TestLib.ok(SongLibrary.right(i, SongLibrary.here(i)), "%s comes with the game" % SongLibrary.songs[i].t)
	for e: Dictionary in SongLibrary.songs:
		if e.t == "" or e.c == "" or e.f == "" or not e.u.begins_with("https://") or e.n < 10 or not SongLibrary.licences.has(e.l) or (e.l not in ["PD", "OWN"] and e.a == ""):
			TestLib.ok(false, "a piece without its composer, licence, source or credit: %s" % e)
	for n: Array in [["joplin", "Joplin"], ["maple le", "Maple Leaf Rag"], ["BACH, minuet", "Bach"], ["entertain", "Entertainer"]]:
		var r := SongLibrary.find(n[0])
		TestLib.ok(r.size() > 0 and (SongLibrary.songs[r[0]].t + SongLibrary.songs[r[0]].c).contains(n[1]), "looking for %s (%d)" % [n[0], r.size()])
	TestLib.eq(SongLibrary.find("zzzz qq"), [], "nothing for nonsense")
	var t0 := Time.get_ticks_usec()
	SongLibrary.find("e")
	TestLib.ok(Time.get_ticks_usec() - t0 < 60000, "found as one types (%.1f ms)" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var was := [SongLibrary.songs, SongLibrary.shelves, SongLibrary.licences]
	for bad: String in ["", "<html>", "[]", '{"songs": [], "shelves": [], "licences": {}}', '{"made": "9999", "songs": [1], "shelves": 3, "licences": {}}']:
		TestLib.ok(not SongLibrary.take_index(bad.to_utf8_buffer()), "no list: " + bad.left(12))
	var d: Dictionary = SongLibrary.parse('{"made": "x", "licences": {"PD": ["Public domain", "u"]}, "shelves": [["a", [0, 1, 2, 7, -1, "x"]]], "songs": [{"t": "ok", "l": "PD", "f": "0123456789abcdef.mid"}, {"t": "path", "l": "PD", "f": "../../../../etc/p.mid"}, {"t": "no licence", "l": "?", "f": "0123456789abcdef.mid"}, 5]}')
	TestLib.eq(d.shelves, [["A", [0]]], "pieces that are not right are not shown")
	TestLib.eq([SongLibrary.songs, SongLibrary.shelves, SongLibrary.licences], was, "and the list stays as it was")
	TestLib.ok(not SongLibrary.right(SongLibrary.shelves[0][1][0], song("undertow")), "another file under a piece's name is not taken")

## What 1.9.0 makes of it is tried with 1.9.0 itself (.agent/ROLLBACK.md); here: what is written.
func kinds_() -> void:
	# they are of every kind: a tune alone, piano, two guitars, strings, choir, orchestra; the player reads each and knows its length
	var kinds := {}
	for i: int in SongLibrary.shelves[0][1]:
		var id: int = main.audio.music.give(MusicPlayer.MIDI, SongLibrary.here(i))
		TestLib.ok(id > 0 and absf(main.audio.music.text(MusicPlayer.INFO, id).get_slice("\n", 2).to_float() - SongLibrary.songs[i].n) < 1.0, "%s: read, its length known" % SongLibrary.songs[i].t)
		main.audio.music.ask(MusicPlayer.FORGET, id)
		kinds[SongLibrary.songs[i].i] = true
	TestLib.ok(kinds.size() >= 6, "of many kinds (%d)" % kinds.size())


func saves() -> void:
	var i := Songs.add(song("undertow"), "own")
	s.song = i
	s.vol_music = 4
	s.save()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(s.path))
	TestLib.eq([int(d.song), int(d.own_song), int(d.ver)], [0, i - Songs.OWN, 5], "an older game reads KOROBEINIKI, this one its own")
	var o := Settings.new()
	o.path = s.path
	o.load_file()
	TestLib.eq([o.song, o.vol_music], [i, 4], "picked still, the next time")
	Songs.remove(i)
	o.load_file()
	TestLib.eq(o.song, 0, "gone: KOROBEINIKI")
	s.song = 1
	s.save()
	TestLib.ok(not JSON.parse_string(FileAccess.get_file_as_string(s.path)).has("own_song"), "one of the game's: as ever")
	s.song = 0

func files() -> void:
	var p := "user://A_tune-of mine.mid"
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(song("undertow"))
	f.close()
	main.go_menu()
	main.get_window().files_dropped.emit(PackedStringArray([ProjectSettings.globalize_path(p)]))
	await frames(2)
	TestLib.eq(Songs.title(s.song), "A TUNE OF MINE", "a file dropped on the window: kept, and picked")
	TestLib.ok(main.audio.playing() and main.audio.song == s.song, "it plays")
	Songs.remove(s.song)
	main.shelf.from_outside(PackedStringArray(["--fresh", "res://nothing.mid", ProjectSettings.globalize_path(p)]))
	TestLib.eq(Songs.title(s.song), "A TUNE OF MINE", "one named when the game starts")
	var n := Songs.own.size()
	main.start_game(Rules.ZEN)
	await frames(5)
	var on: int = main.audio.song
	f = FileAccess.open("user://bad.mid", FileAccess.WRITE)
	f.store_string("not a song at all")
	f.close()
	main.shelf._dropped(PackedStringArray(["user://bad.mid", "user://there is none.mid"]))
	TestLib.eq(Songs.own.size(), n, "what is no song is not kept")
	TestLib.ok(main.ui.toast_t > 0.0 and main.audio.song == on, "it is said, and the game's music goes on")
	f = FileAccess.open("user://bad.mid", FileAccess.WRITE)
	f.store_buffer(song("victory_lap"))
	f.close()
	main.shelf._dropped(PackedStringArray(["user://bad.mid"]))
	TestLib.ok(Songs.own.size() == n + 1 and main.audio.song == on, "a good one in play: kept for later, the game's music goes on")
	for q: String in [p, "user://bad.mid"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(q))
	for k: int in Songs.own.keys():
		Songs.remove(Songs.OWN + k)
	s.song = 0
	main.go_menu()

func by_pad() -> void:
	main.go_step(main.STEP_MUSIC)
	TestLib.eq(main.items().slice(-2), ["FIND SONGS", "ADD A MIDI"], "at the end of the songs")
	await pad(JOY_BUTTON_X)
	TestLib.eq([main.state, main.shelf.page], [main.SONGS, SongShelf.FIND], "X: the library")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	var i: int = SongLibrary.shelves[0][1][1]
	TestLib.ok(main.shelf.trial == i and main.audio.song == Songs.TRIAL and main.audio.playing(), "A: listening")
	TestLib.eq(Songs.own.size(), 0, "not kept yet")
	await pad(JOY_BUTTON_A)
	TestLib.eq([Songs.own.size(), Songs.title(s.song)], [1, Songs.clean(SongLibrary.songs[i].t)], "A again: kept, and picked")
	TestLib.ok(str(Songs.about(s.song).licence) != "" and str(Songs.about(s.song).source).begins_with("https://"), "with its licence and its source")
	await pad(JOY_BUTTON_A)
	TestLib.eq([main.state, main.step, main.audio.song], [main.MENU, main.STEP_MUSIC, s.song], "and once more: back, playing it")
	TestLib.eq(main.items()[main.sel], Songs.title(s.song), "the cursor on it")
	await pad(JOY_BUTTON_X)
	await pad(JOY_BUTTON_DPAD_RIGHT)
	TestLib.eq(main.shelf.shelf, 1, "sideways: the next shelf")
	await pad(JOY_BUTTON_LEFT_SHOULDER)
	await pad(JOY_BUTTON_Y)
	TestLib.eq(main.shelf.typing, "search", "Y: the letters")
	for c in "MAPLE":                                     # going to each letter as a thumb does
		for y in SongShelf.LETTERS.size():
			var x: int = SongShelf.LETTERS[y].find(c)
			if x < 0:
				continue
			while main.shelf.key_at.y != y:
				await pad(JOY_BUTTON_DPAD_DOWN)
			while main.shelf.key_at.x != x:
				await pad(JOY_BUTTON_DPAD_RIGHT)
			await pad(JOY_BUTTON_A)
	TestLib.eq(main.shelf.query, "MAPLE", "typed with the pad")
	TestLib.ok(main.shelf.rows.size() > 0 and main.shelf.rows[0].t.contains("Maple"), "and found")
	await pad(JOY_BUTTON_X)
	TestLib.eq(main.shelf.query, "MAPL", "X takes a letter back")
	await pad(JOY_BUTTON_START)
	TestLib.eq([main.shelf.typing, main.shelf.query], ["", "MAPL"], "START: to what was found")
	await pad(JOY_BUTTON_B)
	TestLib.eq([main.state, main.shelf.query], [main.SONGS, ""], "B: all of the shelf again")
	await pad(JOY_BUTTON_B)
	TestLib.eq([main.state, main.step], [main.MENU, main.STEP_MUSIC], "B: out")
	TestLib.eq(main.audio.song, s.song, "the picked song goes on")
	main.sel = main.items().find("ADD A MIDI")
	await pad(JOY_BUTTON_A)
	TestLib.eq([main.state, main.shelf.page], [main.SONGS, SongShelf.ADD], "ADD A MIDI")
	main.shelf.sel = main.shelf.rows.map(func(r: Dictionary) -> String: return r.t).find("YOUR SONGS")
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_A)
	TestLib.eq([main.shelf.page, main.shelf.one], [SongShelf.ONE, s.song], "YOUR SONGS, one of them")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	for k in 60:
		await pad(JOY_BUTTON_X)
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_Y)
	TestLib.eq(Songs.title(s.song), "A", "renamed")
	await pad(JOY_BUTTON_DPAD_DOWN)
	await pad(JOY_BUTTON_A)
	TestLib.eq(Songs.own.size(), 1, "REMOVE asks first")
	await pad(JOY_BUTTON_A)
	TestLib.eq([Songs.own.size(), s.song, main.shelf.page], [0, 0, SongShelf.MINE], "and then it is gone, KOROBEINIKI picked")
	for k in 3:
		await pad(JOY_BUTTON_B)
	TestLib.eq([main.state, main.audio.song], [main.MENU, 0], "out again")

func by_keyboard() -> void:
	main.go_step(main.STEP_MUSIC)
	await key(KEY_F)
	await type("entertai")
	TestLib.eq([main.shelf.query, main.shelf.typing], ["ENTERTAI", "search"], "typing looks for it")
	await key(KEY_ENTER)
	await key(KEY_ENTER)
	TestLib.ok(main.shelf.trial >= 0 and SongLibrary.songs[main.shelf.trial].t.contains("Entertainer"), "ENTER listens")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	TestLib.eq([main.state, main.audio.song, Songs.own.size()], [main.MENU, 0, 0], "ESC, not kept: the picked song is back")
	for bad: String in ["", "not a link", "ftp//x", "javascript:alert(1)"]:
		main.shelf.http_for = ""
		main.shelf.fetch_link(bad)
		TestLib.ok(main.shelf.http_for == "" or main.shelf.link.begins_with("https://"), "no link: " + bad)
	main.shelf.http.cancel_request()
	main.shelf.http_for = ""

func by_finger() -> void:
	main.last_dev = Touch.DEVICE
	main.go_step(main.STEP_MUSIC)
	main.touch_hit("item", main.items().find("FIND SONGS"), Vector2.ZERO)
	TestLib.eq([main.state, main.shelf.page], [main.SONGS, SongShelf.FIND], "a tap: the library")
	main.touch_hit("songs", ["item", 2], Vector2.ZERO)
	TestLib.ok(main.shelf.trial == SongLibrary.shelves[0][1][2], "a tap: listening")
	main.touch_hit("songs", ["item", 2], Vector2.ZERO)
	TestLib.eq(Songs.own.size(), 0, "a second tap does not keep it")
	main.touch_hit("key", "A", Vector2.ZERO)
	TestLib.eq(Songs.own.size(), 1, "KEEP IT does")
	main.touch_hit("songs", ["shelf", 2], Vector2.ZERO)
	TestLib.eq(main.shelf.shelf, 2, "a shelf")
	main.touch_swipe(1)
	TestLib.eq(main.shelf.shelf, 3, "a swipe: the next")
	main.touch_hit("songs", ["search", null], Vector2.ZERO)
	main.touch_hit("songs", ["letter", Vector2i(1, 0)], Vector2.ZERO)
	TestLib.eq(main.shelf.query, "B", "letters by finger")
	main.touch_hit("key", "Y", Vector2.ZERO)
	main.touch_hit("key", "B", Vector2.ZERO)
	main.touch_hit("key", "B", Vector2.ZERO)
	TestLib.eq([main.state, main.audio.song], [main.MENU, s.song], "back, playing the kept one")
	main.last_dev = Multi.KEYBOARD

func from_pause() -> void:
	main.start_game(Rules.ZEN)
	main.ready_t = 0
	await frames(3)
	main.pause_game()
	main.open_settings(main.PAUSE)
	main.sel = main.rows.find("FIND SONGS")
	await pad(JOY_BUTTON_A)
	TestLib.eq(main.state, main.SONGS, "from a pause's settings")
	await pad(JOY_BUTTON_A)
	await pad(JOY_BUTTON_B)
	TestLib.eq([main.state, main.audio.song], [main.SETTINGS, s.song], "back to them, the game's song again")
	await pad(JOY_BUTTON_B)
	TestLib.ok(main.state == main.PAUSE and main.audio.paused, "and to the pause, quiet")
	main.resume_game()
	for k in 200:
		if main.state != main.PLAY:
			await frames(1)
	TestLib.ok(not main.audio.paused and main.audio.playing(), "and on")
	for k: int in Songs.own.keys():
		Songs.remove(Songs.OWN + k)
	s.song = 0
	main.go_menu()
