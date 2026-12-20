extends Node
## The browser build's smoke run (a page opened with ?smoke): every theme put on in turn (its
## shaders compiled under WebGL 2), a game played by the bot with a blast forced, a table of two
## CPUs with a blast across the wells, the music's four stems checked for keeping together, and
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


func until(f: Callable, secs: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - t0 > secs * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _process(dt: float) -> void:
	if timing:
		dts.append(dt)


func _ready() -> void:
	var q := str(JavaScriptBridge.eval("location.search", true)) if OS.has_feature("web") else " ".join(OS.get_cmdline_user_args())
	var m := q.find("smoke=")
	if m >= 0:
		only = q.substr(m + 6).get_slice("&", 0).get_slice(" ", 0)
	run.call_deferred()


func run() -> void:
	say("start, %s" % RenderingServer.get_video_adapter_name())
	check(await until(func() -> bool: return main.state == main.MENU, 120.0), "the menu after %d ms" % Time.get_ticks_msec())
	main.settings.path = "user://smoke_settings.json"
	if only == "" or only == "themes":
		await themes()
	if only == "" or only == "game":
		await game()
	if only == "" or only == "table":
		await table()
	main.go_menu()
	say("DONE, %d failed" % fails)
	if not OS.has_feature("web"):
		get_tree().quit(1 if fails else 0)


## Each theme on in turn, the time it took to be ready to show.
func themes() -> void:
	var slow := []
	for t in Themes.COUNT:
		var t0 := Time.get_ticks_msec()
		main.ask_theme(t)
		var ok: bool = await until(func() -> bool: return main.view.ready_to_show(t), 90.0)
		if ok:
			main.set_theme_now(t)
			await frames(4)
		var ms := Time.get_ticks_msec() - t0
		check(ok, "theme %d %s in %d ms" % [t, Themes.NAMES[t], ms])
		if ms > 5000:
			slow.append(Themes.NAMES[t])
	say("themes over 5 s: %s" % [slow])


func stems() -> void:
	var a: Object = main.audio
	for d in a.decks.size():
		if a.on_deck[d] == null:
			continue
		var pos := []
		for p: AudioStreamPlayer in a.decks[d]:
			pos.append(p.get_playback_position() if p.playing else -1.0)
		var lo: float = pos.min()
		var hi: float = pos.max()
		say("stems on deck %d at %s" % [d, pos])
		check(lo >= 0.0 and hi - lo < 0.03, "deck %d's four stems together (%.1f ms apart)" % [d, (hi - lo) * 1000.0])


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


## The bot plays BAKETRIS; then four lines are set up for it to clear, and the blast flies.
func game() -> void:
	main.start_game(Rules.BAKETRIS)
	main.ready_t = 10
	await frames(3)
	var bot := Bot.new()
	dts.clear()
	timing = true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 12000 and not main.ses.game.over:
		bot.tick(main.ses, get_process_delta_time() * 1000.0, 330.0)
		await get_tree().process_frame
	timing = false
	frame_times("in play")
	check(main.ses.game.pieces > 5, "the bot played (%d pieces)" % main.ses.game.pieces)
	stems()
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
	stems()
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
	await until(func() -> bool: return false, 6.0)
	var hit := [false]
	m.table.blasted.connect(func(_o: Seat, _k: int, h: Array, _s: Dictionary, _c: int) -> void: hit[0] = not h.is_empty())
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
