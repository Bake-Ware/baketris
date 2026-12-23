extends Node
## The browser build's smoke run (a page opened with ?smoke): every theme put on in turn (its
## shaders compiled under WebGL 2), a game played by the bot with a blast forced, a table of two
## CPUs with a blast across the wells, the music checked for its time, songs fetched and kept, and
## the frames' times. It says what it finds on the console, with "[smoke]" in front, and ends with
## "[smoke] DONE" (and how many checks failed). tests/web_smoke.mjs reads it.

var main: Node
var fails := 0
var dts: Array[float] = []
var timing := false
var only := ""                 # ?smoke=game: only that part


func say(s: String) -> void:
	print("[smoke] ", s)


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	say(("ok   " if ok else "FAIL ") + what)


func frames(n: int) -> void:
	for k in n:
		await get_tree().process_frame


## Waits for it so many seconds, and as many frames as five a second would be in that time: much of the game goes by the frame (a theme is put
## together in 200 to 700 of them), and a machine without a GPU has two a second.
func until(f: Callable, secs: float) -> bool:
	var t0 := Time.get_ticks_msec()
	var n := 0
	while not f.call():
		if Time.get_ticks_msec() - t0 > secs * 1000.0 and n > secs * 5.0:
			return false
		await get_tree().process_frame
		n += 1
	return true


func pause(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		await get_tree().process_frame


var last_us := 0


func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()                 # (real time: the engine's delta is capped)
	if timing and last_us > 0:
		dts.append((now - last_us) / 1e6)
		if now - last_us > 100000 and only in ["cycle", "revisit"]:
			var st := {}
			for t: int in main.view.built:
				st[t] = main.view.built[t].state
			say("a long frame, %d ms: theme %d, morphing %s, built %s, tasks %s, ask %s" % [(now - last_us) / 1000, main.theme_now, main.view.morphing(), st, main.view.tasks.keys(), Themes.next_asked()])
		if now - last_us > 150000 and main.ses != null and main.ses.game != null:
			var g: Rules = main.ses.game
			say("a long frame, %d ms: %d pieces, %d lines, blast %s, theme %d, built %s, %d nodes, %d pipelines" % [(now - last_us) / 1000, g.pieces, g.lines, main.ses.busy(), main.theme_now, main.view.built.keys(), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW)])
	last_us = now


func _ready() -> void:
	var q := str(JavaScriptBridge.eval("location.search", true)) if OS.has_feature("web") else " ".join(OS.get_cmdline_user_args())
	var m := q.find("smoke=")
	if m >= 0:
		only = q.substr(m + 6).get_slice("&", 0).get_slice(" ", 0)
	run.call_deferred()


func run() -> void:
	say("start, %s; paced %s (%d themes' shader lists), renderer %s" % [RenderingServer.get_video_adapter_name(), BoardView.paced, BoardView.theme_shaders.size(), RenderingServer.get_current_rendering_method()])
	check(await until(func() -> bool: return main.state == main.MENU, 120.0), "the menu after %d ms" % Time.get_ticks_msec())
	say("memory at the menu: %s" % heap())
	if only == "saves2":                             # (before anything here saves over them)
		await saves2()
	main.settings.path = "user://smoke_settings.json"
	if only == "saves1":
		await saves1()
	if only == "" or only == "packs" or only == "ci":                # (first: later every theme's pack has been fetched)
		await packs()
	if only == "" or only == "themes":
		await themes()
	if only == "" or only == "game" or only == "ci":
		await game()
	if only == "" or only == "table" or only == "ci":
		await table()
	if only == "styles":
		await styles()
	if only == "cached":
		await cached()
	if only == "late":
		await late()
	if only == "" or only == "songs" or only == "ci":
		await songs()
	if only == "music":
		main.start_game(Rules.ZEN)
		main.ready_t = 10
		await frames(3)
		await music()
	if only == "" or only == "input" or only == "ci":
		await input()
	if only == "" or only == "cycle" or only == "revisit":
		await cycle()

	main.go_menu()
	say("DONE, %d failed" % fails)
	if not OS.has_feature("web"):
		get_tree().quit(1 if fails else 0)


## Each theme on in turn, the time it took to be ready to show.
func themes() -> void:
	var slow := []
	dts.clear()
	timing = true
	for t in Themes.COUNT:
		var t0 := Time.get_ticks_msec()
		main.ask_theme(t)
		var ok: bool = await until(func() -> bool: return main.view.ready_to_show(t), 90.0)
		if ok:
			main.set_theme_now(t)
			await frames(4)
		var ms := Time.get_ticks_msec() - t0
		check(ok, "theme %d %s in %d ms" % [t, Themes.NAMES[t], ms])
		if not More.pictures(t).is_empty():
			check(Kit.late.is_empty() and Packs.here(Packs.theme_pack(t)), "%s came with its painted pictures" % Themes.NAMES[t])
		if ms > 5000:
			slow.append(Themes.NAMES[t])
	timing = false
	frame_times("while every theme is put together")
	say("themes over 5 s: %s" % [slow])
	say("memory after every theme: %s" % heap())


## The music: in time, none of it late, its layers in and out, and what the clock says is what is heard.
func music() -> void:
	var a: AudioDirector = main.audio
	check(a.music.works(), "the music's player works " + a.music.why)
	check(await until(func() -> bool: return a.playing() and a.music.ask(MusicPlayer.WAITING) == 0.0, 15.0), "and plays")
	var late := a.music.ask(MusicPlayer.MISSED)
	var len_ := a.music.ask(MusicPlayer.LEN)
	await frames(3)                                  # (after a long frame the page has yet to hear where the song is)
	var p0 := a.place()
	var t0 := Time.get_ticks_usec()
	var heard := func() -> float: return float(JavaScriptBridge.eval("bakeMusic.context.currentTime", true)) if OS.has_feature("web") else Time.get_ticks_usec() / 1e6
	var h0: float = heard.call()                     # by the sound's own clock: without a sound card a busy browser's runs behind the real time, and the song with it
	a.want_layers = 3
	var ok := await until(func() -> bool: return int(a.music.ask(MusicPlayer.LAYERS)) != 0, 12.0)
	check(ok, "the energy's layers come in")
	var frame := [0, Time.get_ticks_usec()]          # the longest: the page hears where the song is between frames, so what it says can be one old
	await until(func() -> bool:
		var now := Time.get_ticks_usec()
		frame[0] = maxi(frame[0], now - frame[1])
		frame[1] = now
		return now - t0 > 3000000, 5.0)
	var moved := fposmod(a.place() - p0, len_)
	var real: float = heard.call() - h0
	check(absf(moved - real) < 0.12 + frame[0] / 1e6, "the music's clock: %.3f s in %.3f s of sound (%.3f s of time, the longest frame %.3f s)" % [moved, real, (Time.get_ticks_usec() - t0) / 1e6, frame[0] / 1e6])
	check(real > 0.3, "and it runs")
	check(a.music.ask(MusicPlayer.MISSED) - late <= 1.0, "late %d times (its notes take %.1f MB)" % [int(a.music.ask(MusicPlayer.MISSED) - late), a.music.ask(MusicPlayer.USED) / 1e6])


## Songs: the library's list from the site, a piece fetched, listened to, kept.
func songs() -> void:
	main.go_menu()
	main.go_step(main.STEP_MUSIC)
	main.shelf.open(SongShelf.FIND)
	var i := -1
	for k in SongLibrary.songs.size():               # one that does not come with the game
		if SongLibrary.songs[k].f != "" and SongLibrary.here(k).is_empty():
			i = k
			break
	check(i >= 0, "the library's list is here (%d pieces, from %s)" % [SongLibrary.songs.size(), SongLibrary.base])
	main.shelf.listen(i)
	check(await until(func() -> bool: return main.shelf.trial == i or main.shelf.bad, 15.0) and main.shelf.trial == i, "a piece fetched: %s %s" % [SongLibrary.songs[i].t, main.shelf.note])
	check(await until(func() -> bool: return main.audio.song == Songs.TRIAL and main.audio.music.ask(MusicPlayer.WAITING) == 0.0, 15.0), "and heard")
	main.shelf.keep()
	check(Songs.own.size() == 1, "and kept")
	main.shelf.leave()
	check(main.audio.song == main.settings.song and Songs.is_own(main.settings.song), "it is the picked song")
	check(await until(func() -> bool: return main.audio.music.take(MusicPlayer.NEW_LEVELS).size() > 0 or FileAccess.file_exists(MusicPlayer.OWN_LEVELS), 60.0), "measured while it plays")
	JavaScriptBridge.eval("bkFiles.pick()", true)            # (without a finger the browser opens nothing: harmless)
	main.go_menu()


func frame_times(what: String) -> void:
	var s := dts.duplicate()
	s.sort()
	if s.is_empty():
		return
	var sum := 0.0
	for v: float in s:
		sum += v
	say("frame time %s: mean %.1f ms, median %.1f, 95%% %.1f, worst %.1f over %d frames" % [what, sum / s.size() * 1000.0, s[s.size() / 2] * 1000.0, s[int(s.size() * 0.95)] * 1000.0, s[-1] * 1000.0, s.size()])
	dts.clear()
	say("memory %s: %s" % [what, heap()])


## The browser's heaps (MB): the engine's (wasm) and the page's (JS).
func heap() -> String:
	if not OS.has_feature("web"):
		return "%d MB" % (OS.get_static_memory_usage() / 1048576)
	return str(JavaScriptBridge.eval("JSON.stringify({wasm: typeof engine !== 'undefined' && engine.rtenv ? Math.round(engine.rtenv.HEAP8.length / 1e6) : -1, js: performance.memory ? Math.round(performance.memory.usedJSHeapSize / 1e6) : -1})", true))


## The bot plays BAKETRIS; then four lines are set up for it to clear, and the blast flies.
func game() -> void:
	main.start_game(Rules.BAKETRIS)
	main.ready_t = 10
	await frames(3)
	var bot := Bot.new()
	dts.clear()
	timing = true
	var t0 := Time.get_ticks_msec()
	var sec := -1
	while (Time.get_ticks_msec() - t0 < 12000 or main.ses.game.pieces < 8) and Time.get_ticks_msec() - t0 < 90000 and not main.ses.game.over:
		bot.tick(main.ses, get_process_delta_time() * 1000.0, 330.0)
		await get_tree().process_frame
		if (Time.get_ticks_msec() - t0) / 1000 != sec:
			sec = (Time.get_ticks_msec() - t0) / 1000
			if sec % 4 == 0:
				say("at %d s: %s, %d pieces, %d lines, theme %d" % [sec, heap(), main.ses.game.pieces, main.ses.game.lines, main.theme_now])
	timing = false
	frame_times("in play")
	check(main.ses.game.pieces > 5, "the bot played (%d pieces)" % main.ses.game.pieces)
	await music()
	await until(func() -> bool: return not main.ses.busy(), 10.0)
	var g: Rules = main.ses.game
	var before: int = main.ses.blasts
	g.grid.fill(0)
	for r in 4:
		for c in 9:
			g.grid[r * 10 + c] = 2
	for c in 7:
		g.grid[50 + c] = 3
	g.cur = Rules.I
	g.rot = 1
	g.px = 7
	g.py = 18
	main.ses.clock += 500
	main.ses.press("hard")
	timing = true
	check(await until(func() -> bool: return main.ses.busy(), 3.0), "four lines: a blast")
	var flew := 0
	var t1 := Time.get_ticks_msec()
	var pf0 := Engine.get_physics_frames()
	var f0 := Engine.get_process_frames()
	var top := 0.0
	var fast := 0.0
	var b: Blast = main.ses.blast
	while main.ses.busy() and Time.get_ticks_msec() - t1 < 20000:
		flew = maxi(flew, b.flying)
		for k in b.used:
			if b.state[k] == Blast.FLY:
				top = maxf(top, (PhysicsServer3D.body_get_state(b.pool[k], PhysicsServer3D.BODY_STATE_TRANSFORM) as Transform3D).origin.y)
				fast = maxf(fast, (PhysicsServer3D.body_get_state(b.pool[k], PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY) as Vector3).length())
		await get_tree().process_frame
	timing = false
	say("the blast: %d physics ticks in %d frames, blast clock %.2f s" % [Engine.get_physics_frames() - pf0, Engine.get_process_frames() - f0, b.t])
	say("the blast: %d thrown, %d in the air at most, as high as %.1f, as fast as %.1f, %d out" % [b.used, flew, top, fast, b.out.size()])
	check(main.ses.blasts > before and flew > 0 and top > 6.0 and not main.ses.busy(), "the blast flew and landed in %d ms" % (Time.get_ticks_msec() - t1))
	frame_times("during the blast")
	await music()
	main.go_menu()
	await frames(10)


## Two CPUs at a table; a blast from the first well thrown across at the second.
func table() -> void:
	var m: Object = main.multi
	m.slots[0] = {"kind": Multi.CPU, "device": -1, "cpu": 2, "level": 5}
	m.slots[1] = {"kind": Multi.CPU, "device": -1, "cpu": 1, "level": 5}
	main.start_multi(Multi.M_VERSUS)
	check(await until(func() -> bool: return m.state == Multi.PLAY, 20.0), "a table of two CPUs plays")
	dts.clear()
	timing = true
	await pause(6.0)
	var hit := [false]
	m.table.blasted.connect(func(_o: Seat, _k: int, h: Array, _s: Dictionary, _c: int) -> void: hit[0] = not h.is_empty())
	var g: Rules = m.seats[0].game                    # (something to throw: on a slow machine nobody has placed a piece yet)
	for i in 40:
		if i % 10 != 9 and g.grid[i] == 0:
			g.grid[i] = 1 + i % 7
	say("the wells have %s blocks" % [m.seats.map(func(o: Seat) -> int: return o.game.blocks())])
	m.table.blast_from(m.seats[0], Blast.BAKETRIS, Vector2(0, 3), PackedInt32Array(), 1)
	var t1 := Time.get_ticks_msec()
	check(await until(func() -> bool: return not m.table.blast.done, 5.0), "a blast at the table")
	check(await until(func() -> bool: return m.table.blast.done, 30.0), "the table's blast landed in %d ms" % (Time.get_ticks_msec() - t1))
	check(hit[0], "and hit the other well")
	timing = false
	frame_times("at the table")
	m.leave()
	main.go_menu()
	await frames(10)



## The music crossing through styles in play: what the browser keeps of each.
func styles() -> void:
	main.settings.song = 2
	main.start_game(Rules.ZEN)
	main.ready_t = 10
	await frames(3)
	dts.clear()
	timing = true
	for t in range(1, 16):
		main.set_theme_now(t)
		var ok: bool = await until(func() -> bool: return main.audio.style == t, 30.0)
		await frames(20)
		say("style %d (%s): %s" % [t, "crossed" if ok else "NOT crossed", heap()])
	timing = false
	frame_times("while the themes change")
	main.go_menu()


## The cycle in play, as a game does it: the next theme asked for ahead, put together while the game
## goes on, changed to on a bar line. What the frames take while it happens.
func cycle() -> void:
	main.start_game(Rules.ZEN)
	main.ready_t = 10
	await frames(3)
	var bot := Bot.new()
	var worst := []
	for t in ([5, 17, 5, 17, 5] if only == "revisit" else [5, 17, 33, 48, 60]):
		main.upcoming = t
		main.view.want(t)
		main.audio.want_theme(t)
		await frames(2)
		dts.clear()
		timing = true
		main.next_theme = t
		var t0 := Time.get_ticks_msec()
		var p0: float = main.audio.place()
		while main.theme_now != t and Time.get_ticks_msec() - t0 < 30000:
			bot.tick(main.ses, 16.7, 330.0)
			if main.ses.game.over:
				main.ses.game.grid.fill(0)
			await get_tree().process_frame
		for k in 60:
			await get_tree().process_frame
		timing = false
		var w: float = dts.max() if dts.size() else 0.0
		var len_: float = maxf(1.0, main.audio.music.ask(MusicPlayer.LEN))
		var moved := fposmod(main.audio.place() - p0, len_)
		var drift := (Time.get_ticks_msec() - t0) / 1000.0 - moved
		say("the music moved %.3f s in %.3f s of real time (%+.0f ms)" % [moved, (Time.get_ticks_msec() - t0) / 1000.0, drift * 1000.0])
		worst.append(roundi(w * 1000.0))
		check(main.theme_now == t, "the cycle came to %s in %d ms (the longest frame %d ms)" % [Themes.NAMES[t], Time.get_ticks_msec() - t0, roundi(w * 1000.0)])
		frame_times("while the cycle changes to " + Themes.NAMES[t])
	say("the longest frames while the cycle changed: %s ms" % [worst])
	main.go_menu()


## What a theme that is to come on (main.next_theme) waited for: its pack, its picture put together, then the bar line.
var waits := {}
func wait_look(t: int) -> void:
	var now := Time.get_ticks_msec()
	if waits.get("t", -1) != t:
		waits = {"t": t, "from": now, "last": now, "frames": 0, "worst": 0, "asks": [], "off": 0}
	waits.frames += 1
	waits.worst = maxi(waits.worst, now - waits.last)
	waits.last = now
	if not waits.has("pack") and main.packs_in(t):
		waits.pack = now - waits.from
	if not waits.has("built") and main.view.ready_to_show(t):
		waits.built = now - waits.from
	if main.state != main.PLAY or main.ses.busy() or main.view.morphing():
		waits.off += 1
	elif waits.has("pack") and waits.has("built"):
		waits.asks.append(snappedf(main.audio.to_bar(), 0.01))


func wait_say(what: String) -> void:
	var a: Array = waits.asks
	say("%s: pack after %s ms, put together after %s, on after %d; %d frames (longest %d ms, %d not in play); a bar is %.2f s; asked %d times how far the bar line is: %s" % [what, waits.get("pack", "-"), waits.get("built", "-"), Time.get_ticks_msec() - waits.from, waits.frames, waits.worst, waits.off, main.audio.bar_len(), a.size(), a.slice(-60)])


## How long a theme that is ready waits for the music's bar line, at frames of ?ms= each (a machine that slow): never much more than a bar.
func late() -> void:
	var q := str(JavaScriptBridge.eval("location.search", true)) if OS.has_feature("web") else ""
	var ms := q.get_slice("ms=", 1).to_int() if q.contains("ms=") else 200
	main.settings.song = 0
	main.settings.theme_cycle = ThemeCycle.OFF         # (a cycle has a third theme put together, and one of these two would go for it)
	main.start_game(Rules.ZEN)
	main.ready_t = 10
	await until(func() -> bool: return main.state == main.PLAY and main.audio.playing(), 20.0)
	var took := []
	var worst := 0
	var made := 0
	for k in 14:
		var to: int = 26 if main.theme_now != 26 else 0
		main.view.want(to)
		main.audio.want_theme(to)
		var ready: bool = await until(func() -> bool:
			main.ses.game.py = 20
			return main.view.ready_to_show(to) and main.packs_in(to) and not main.view.morphing(), 60.0)
		if not ready:
			break
		made += 1
		await pause(0.1 + randf())
		main.next_theme = to
		var t0 := Time.get_ticks_msec()
		while main.next_theme >= 0 and Time.get_ticks_msec() - t0 < 60000:
			main.ses.game.py = 20
			var u := Time.get_ticks_msec()
			OS.delay_msec(maxi(0, ms - 8))
			await get_tree().process_frame
			worst = maxi(worst, Time.get_ticks_msec() - u)
		took.append(snappedf((Time.get_ticks_msec() - t0) / 1000.0, 0.1))
	var bar: float = main.audio.bar_len()
	say("not in play %s, busy %s" % [main.state != main.PLAY, main.ses.busy()])
	check(made == 14 and took.max() < bar + 2.0 * worst / 1000.0 + 0.2, "frames of %d ms (the longest %d), a bar of %.2f s: the change waited %s s" % [ms, worst, bar, took])
	main.go_menu()


## The packs: the cycle's next theme fetched ahead, a theme waited for while its sounds come, and
## when the server fails, a theme that is here instead (tests/web_serve.py's /__packs?fail=1).
func packs() -> void:
	if not Packs.on:
		say("no packs in this build")
		return
	check(Packs.here(Packs.theme_pack(0)), "the first theme is in the core")
	main.settings.theme_cycle = ThemeCycle.EVERY_10
	main.settings.cycle_from = 1                       # one theme to go to, always the same: any of them, 150 to 700 frames of work, made it a lottery
	main.settings.favs = [0, 26]
	main.settings.song = 0
	main.start_game(Rules.ZEN)
	main.ready_t = 10
	await frames(3)
	var up: int = main.upcoming
	check(up >= 0 and up != main.theme_now, "the cycle's next one is known from the start (%d)" % up)
	var t0 := Time.get_ticks_msec()
	check(await until(func() -> bool: return main.packs_in(up), 20.0), "and fetched ahead, in %d ms" % (Time.get_ticks_msec() - t0))
	# one nobody asked for: waited for, the corner says so
	var t2 := -1
	for t in range(1, Themes.COUNT):
		if t != up and not Packs.here(Packs.theme_pack(t)):
			t2 = t
			break
	var said := [""]
	main.next_theme = t2
	var t1 := Time.get_ticks_msec()
	var ok: bool = await until(func() -> bool:
		if said[0] == "" and main.loading_text() != "":
			said[0] = main.loading_text()
		wait_look(t2)
		return main.theme_now == t2, 240.0)              # (without a GPU, at a few frames a second, it takes a while)
	check(ok, "a theme not fetched yet comes on once it has been, in %d ms" % (Time.get_ticks_msec() - t1))
	wait_say("theme %d" % t2)
	check(said[0].begins_with("LOADING"), "and the corner said so (%s)" % said[0])
	check(await until(func() -> bool: return main.audio.style == t2, 15.0), "its style of the song plays")
	check(main.audio.sfx.get("lock") != null, "and its sounds")
	# the server fails
	say("outage on (pack errors expected)")
	JavaScriptBridge.eval("fetch('/__packs?fail=1')", true)
	await pause(0.5)
	await act("offline 1")                            # (and the browser off the network too)
	check(await until(func() -> bool: return not bool(JavaScriptBridge.eval("navigator.onLine", true)), 5.0), "the browser offline")
	var t3 := -1
	for t in range(1, Themes.COUNT):
		if t != t2 and t != up and not Packs.here(Packs.theme_pack(t)):
			t3 = t
			break
	main.next_theme = t3
	var t4 := Time.get_ticks_msec()
	ok = await until(func() -> bool:
		wait_look(main.next_theme if main.next_theme >= 0 else main.theme_now)
		return main.theme_now != t2, 180.0)
	wait_say("the one instead")
	check(ok and main.theme_now != t3 and Packs.here(Packs.theme_pack(main.theme_now)), "the server down: the cycle goes to one that is here instead (%s, not %s), in %d ms" % [Themes.NAMES[main.theme_now], Themes.NAMES[t3], Time.get_ticks_msec() - t4])
	check(Packs.failed(Packs.theme_pack(t3)), "and the one that could not be fetched is marked so")
	check(main.audio.playing(), "the music goes on")
	await act("offline 0")
	await until(func() -> bool: return bool(JavaScriptBridge.eval("navigator.onLine", true)), 5.0)
	JavaScriptBridge.eval("fetch('/__packs?fail=0')", true)
	await pause(2.0)      # (a retry made between the two may still come back failed: CI saw one land 0.9 s on)
	say("outage off")
	var fetched := []
	for n: String in Packs.state:
		if Packs.state[n] == Packs.MOUNTED:
			fetched.append(n)
	JavaScriptBridge.eval("localStorage.setItem('bk_smoke_fetched', %s)" % JSON.stringify(JSON.stringify(fetched)), true)
	say("packs fetched: %s" % [fetched])
	main.go_menu()
	await frames(5)


## (a second load, after packs) What was fetched comes from the browser's cache, not the network.
func cached() -> void:
	var names: Variant = JSON.parse_string(str(JavaScriptBridge.eval("localStorage.getItem('bk_smoke_fetched') || '[]'", true)))
	check(names is Array and not (names as Array).is_empty(), "the last load's packs are known (%d)" % (names as Array).size())
	for n: String in names:
		Packs.want(n)
	var t0 := Time.get_ticks_msec()
	check(await until(func() -> bool: return (names as Array).all(func(n: String) -> bool: return Packs.here(n)), 10.0), "all here again in %d ms" % (Time.get_ticks_msec() - t0))
	var net := int(JavaScriptBridge.eval("performance.getEntriesByType('resource').filter((e) => e.name.includes('/packs/')).length", true))
	check(net == 0, "none of them over the network (%d)" % net)


## Saves in the browser: the settings and the bests written (to the browser's IndexedDB, under
## user://), then the page loaded again (--then=saves2) finds them, with the settings' version.
func saves1() -> void:
	main.settings.path = Settings.PATH
	main.settings.das = 123
	main.settings.vol_music = 3
	main.settings.bests[0] = 4242
	var own := Songs.add(FileAccess.get_file_as_bytes("res://audio/songs/undertow.mid"), "kept here")
	main.settings.song = own
	check(main.settings.save(), "the settings saved")
	await pause(3.0)     # (the engine copies user:// to IndexedDB after a write)
	check(FileAccess.file_exists(Settings.PATH), "and there (user:// persistent %s, holds %s)" % [OS.is_userfs_persistent(), DirAccess.get_files_at("user://")])


func saves2() -> void:
	var s: Settings = main.settings
	say("user:// persistent %s, holds %s" % [OS.is_userfs_persistent(), DirAccess.get_files_at("user://")])
	check(s.das == 123 and s.vol_music == 3, "after a reload the settings are back (das %d, music %d)" % [s.das, s.vol_music])
	check(Songs.is_own(s.song) and Songs.title(s.song) == "KEPT HERE" and Songs.bytes(s.song).size() > 1000, "and a song of one's own (%s)" % Songs.title(s.song))
	check(s.bests[0] == 4242, "and the bests (%d)" % s.bests[0])
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(Settings.PATH))
	check(d is Dictionary and float(d.get("ver", 0)) >= 5.0, "with the settings' version (%s)" % [d.get("ver") if d is Dictionary else null])


## Where the UI drew something to tap (kind, arg), as shares of the page; Vector2(-1, -1): nowhere.
func spot(kind: String, arg: Variant) -> Vector2:
	var vis: Vector2 = get_viewport().get_visible_rect().size
	for h: Array in main.ui.hits:
		if h[1] == kind and h[2] == arg:
			return (h[0] as Rect2).get_center() / vis
	return Vector2(-1, -1)


## The page's driver does it (a real mouse, finger or key through the browser).
func act(what: String, at := Vector2(-1, -1)) -> void:
	say("do %s" % what if at.x < 0 else "do %s %.4f %.4f" % [what, at.x, at.y])
	await frames(2)


## Real input through the browser: the mouse points and clicks in the menus, the keys move, pick,
## go back and play; on a phone a tap picks once (no mouse made of it as well) and turns the piece;
## the page resized (an address bar, a phone turned) and the layout following.
func input() -> void:
	main.go_menu()
	await frames(10)
	var ph: bool = main.phone()
	say("input on a %s; touch %s, safe %s, graphics %d, render scale %d, rows %s" % ["phone" if ph else "desk", Touch.available(), main.safe_frac(), main.settings.graphics, main.settings.render_scale, main.rows])
	if main.web_ios():
		check(main.settings.graphics == 1 and Settings.SCALES[main.settings.render_scale - 1] == 0.7 and not main.rows.has("HAPTICS"), "an iPhone's browser starts LIGHT at 70%, without HAPTICS")
	if not ph:
		await act("move", spot("item", 1))
		check(await until(func() -> bool: return main.sel == 1, 5.0), "the mouse points at the second item")
		await act("key ArrowDown")
		check(await until(func() -> bool: return main.sel == 2, 5.0), "the down key goes to the third")
		await act("key ArrowUp")
		await act("key ArrowUp")
		check(await until(func() -> bool: return main.sel == 0, 5.0), "up twice to the first")
		await act("key Enter")
		check(await until(func() -> bool: return main.step != main.STEP_MODE, 5.0), "enter picks it (step %d)" % main.step)
		await act("key Escape")
		check(await until(func() -> bool: return main.step == main.STEP_MODE, 5.0), "escape goes back")
		await frames(5)
		await act("click", spot("item", 0))
		check(await until(func() -> bool: return main.step != main.STEP_MODE, 5.0), "a click picks it")
		main.go_menu()
	else:
		var n: int = main.touch.log_.size()
		await act("tap", spot("item", 0))
		check(await until(func() -> bool: return main.step != main.STEP_MODE, 5.0), "a tap picks it")
		await frames(20)
		var taps: Array = main.touch.log_.slice(n)
		check(taps.size() == 1, "once (%s)" % [taps])
		main.go_menu()
	await frames(5)
	main.start_game(Rules.BAKETRIS)
	main.ready_t = 10
	check(await until(func() -> bool: return main.state == main.PLAY and main.ses.game.cur >= 0, 10.0), "a game on")
	var g: Rules = main.ses.game
	if not ph:
		var x0 := g.px
		await act("key ArrowLeft")
		check(await until(func() -> bool: return g.px < x0, 5.0), "the left key moves the piece")
		var r0 := g.rot
		var o := g.cur == Rules.O                    # (an O does not turn)
		await act("key KeyX")
		check(await until(func() -> bool: return o or g.rot != r0, 5.0), "X turns it")
		var c0 := g.pieces
		await act("key ArrowUp")
		check(await until(func() -> bool: return g.pieces != c0, 5.0), "up drops it")
		await act("key Escape")
		check(await until(func() -> bool: return main.state == main.PAUSE, 5.0), "escape pauses")
	else:
		var r0 := g.rot
		var c0: int = g.pieces
		main.touch.last_rot = ""
		await act("tap", Vector2(0.5, 0.55))
		var o := g.cur == Rules.O
		check(await until(func() -> bool: return main.touch.last_rot != "" and (o or g.rot != r0 or g.pieces != c0), 5.0), "a tap turns it (%s)" % main.touch.last_rot)
		await grab(g)
	main.go_menu()
	await frames(5)
	var w0: Vector2i = get_window().size
	var tall0: bool = main.ui.portrait
	var sz := "915 412" if ph else "620 900"
	await act("resize " + sz)
	check(await until(func() -> bool: return main.ui.portrait != tall0, 5.0), "the page turned %s: the layout follows (%s → %s, portrait %s)" % [sz, w0, get_window().size, main.ui.portrait])
	await act("insets 30 0 20 0")
	check(await until(func() -> bool: return main.safe_frac().position.y > 0.01, 5.0), "the safe area follows the page's insets (%s)" % main.safe_frac())
	await act("insets 0 0 0 0")
	await act("restore")
	check(await until(func() -> bool: return main.ui.portrait == tall0, 5.0), "and back (%s)" % get_window().size)


## The piece's middle on the page (shares of it).
func piece_at(g: Rules) -> Vector2:
	var cl: PackedInt32Array = Rules.CELLS[g.cur][g.rot]
	var a := Vector2.ZERO
	for k in range(0, 8, 2):
		a += main.view.on_screen(Vector3(g.px + cl[k] - 4.5, g.py - cl[k + 1] + 0.5, 0)) / 4.0
	return a / get_viewport().get_visible_rect().size


## A phone: a finger held on the piece grabs it, takes it two columns over and four rows down, lets go.
func grab(g: Rules) -> void:
	await until(func() -> bool: return main.ses.can_play() and g.cur >= 0 and g.py >= 15, 10.0)
	var was := [0.0]                                   # (the camera settled from the menus' framing: the blocks keep their size)
	await until(func() -> bool:
		var c: float = main.touch._cell()
		var still := absf(c - was[0]) < 0.05
		was[0] = c
		return still and main.view.menu_k < 0.001, 5.0)
	await frames(3)
	var cell: float = main.touch._cell() / get_viewport().get_visible_rect().size.x
	var cell_y: float = main.touch._cell() / get_viewport().get_visible_rect().size.y
	var p := piece_at(g)
	var x := g.px
	var y := g.py
	var n: int = g.pieces
	await act("fdown", p)
	await until(func() -> bool: return not main.touch.ptrs.is_empty() or main.state != main.PLAY, 2.0)
	var vp := p * get_viewport().get_visible_rect().size
	say("the finger at %s (the piece's middle %s): on the piece %s; fingers %s; state %d, top %.0f" % [p, vp, main.touch.on_piece(main.ses, vp), main.touch.ptrs.values().map(func(q: Dictionary) -> String: return "%s on %s grab %s" % [q.get("at"), q.get("on"), q.get("grab")]), main.state, main.touch._top_y(main.ses)])
	check(await until(func() -> bool: return main.ses.grabbed, 3.0), "a finger kept on the piece grabs it")
	var dx := 2 if x < 6 else -2
	for k in 4:
		await act("fmove", p + Vector2(cell * dx * (k + 1) / 4.0, cell_y * 4.0 * (k + 1) / 4.0))
		await frames(3)
	var ok: bool = await until(func() -> bool: return g.px == x + dx and g.py <= y - 4, 3.0)
	check(ok, "held, it follows the finger: %d columns, down %d rows (%d, %d to %d, %d)" % [dx, 4, x, y, g.px, g.py])
	if not ok:
		say("(the finger: %s; a block %.1f; the piece %s rot %d)" % [main.touch.ptrs.values().map(func(q: Dictionary) -> String: return "from %.0f,%.0f at %s col0 %d row0 %d grab %s dead %s" % [q.x0, q.y0, q.at, q.col0, q.row0, q.grab, q.dead]), main.touch._cell(), g.cur, g.rot])
	await act("fup")
	check(await until(func() -> bool: return not main.ses.grabbed, 3.0) and g.pieces == n, "let go: it stays, no drop")
