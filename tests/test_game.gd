extends SceneTree
## The whole game, headless: the pad, the menus, the states, the OVERDRIVE call and its
## cooldown, the music's layers and stems, and a soak with the bot in every mode.
##   godot --headless --fixed-fps 60 --path . -s tests/test_game.gd

var main: Node

func frames(n: int) -> void:
	for k in n:
		await process_frame

func tap(b: int, n := 2) -> void:
	main.pad_button(b, true)
	await frames(n)
	main.pad_button(b, false)
	await frames(1)

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	await frames(3)
	main.settings.path = "user://test_game.json"
	main.settings.bests = [0, 0, 0, 0, 0]
	await menus()
	await pad()
	await overdrive()
	music()
	await themes()
	await cycling()
	await soak()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.settings.path))
	quit(TestLib.done("game"))

func menus() -> void:
	TestLib.eq(main.state, main.MENU, "starts on the menu")
	TestLib.eq(main.items()[main.sel], "BAKETRIS", "on BAKETRIS")
	main.sel = 5
	await tap(JOY_BUTTON_A)
	TestLib.eq(main.state, main.SETTINGS, "settings")
	for i in main.ROWS.size():
		main.sel = i
		for b in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_LEFT]:
			await tap(b, 1)
		if main.ROWS[i] != "BACK":
			TestLib.ok(main.value(main.ROWS[i]) != "", "a value for " + main.ROWS[i])
	main.settings.das = 150
	await tap(JOY_BUTTON_B)
	TestLib.eq(main.state, main.MENU, "B goes back")
	TestLib.ok(FileAccess.file_exists(main.settings.path), "and saves")
	main.sel = 6
	await tap(JOY_BUTTON_A)
	TestLib.eq(main.state, main.CONTROLS, "controls")
	await tap(JOY_BUTTON_B)
	main.stick(0.0, 1.0)
	await frames(1)
	TestLib.eq(main.items()[main.sel], "QUIT", "the stick moves in menus")
	main.stick(0.0, 0.0)
	main.settings = main.settings
	var fresh := Settings.new()
	for k: String in Settings.KEYS:
		main.settings.set(k, fresh.get(k))
	main.audio.apply()
	main.view.set_theme(0)

func play(mode: int) -> void:
	main.start_game(mode)
	main.ready_t = 10
	await frames(3)

func pad() -> void:
	main.sel = 2
	await tap(JOY_BUTTON_A)
	TestLib.eq(main.state, main.READY, "A starts")
	TestLib.eq(main.ses.game.mode, Rules.MARATHON, "Marathon")
	await frames(100)
	TestLib.eq(main.state, main.PLAY, "and plays after READY")
	var g: Rules = main.ses.game
	var x := g.px
	await tap(JOY_BUTTON_DPAD_LEFT)
	TestLib.eq(g.px, x - 1, "d-pad left")
	main.pad_button(JOY_BUTTON_DPAD_RIGHT, true)
	await frames(40)
	main.pad_button(JOY_BUTTON_DPAD_RIGHT, false)
	TestLib.ok(not g.fits(g.cur, g.rot, g.px + 1, g.py), "held: DAS and ARR to the wall")
	main.stick(-0.9, 0.0)
	await frames(2)
	main.stick(0.0, 0.0)
	var t := g.cur
	await tap(JOY_BUTTON_X)
	TestLib.eq(g.hold, t, "X holds")
	var r := g.rot
	await tap(JOY_BUTTON_A)
	TestLib.ok(g.rot != r or g.cur == Rules.O, "A turns")
	await tap(JOY_BUTTON_B)
	TestLib.eq(g.rot, r, "B turns back")
	await tap(JOY_BUTTON_Y)
	TestLib.ok(g.rot == (r + 2) % 4 or g.cur == Rules.O, "Y half a turn")
	var y := g.py
	main.pad_button(JOY_BUTTON_DPAD_DOWN, true)
	await frames(20)
	main.pad_button(JOY_BUTTON_DPAD_DOWN, false)
	TestLib.ok(g.py < y - 2, "down: soft drop")
	var n := g.pieces
	main.trigger(true, 0.9)
	await frames(2)
	main.trigger(true, 0.35)
	main.trigger(true, 0.9)
	TestLib.eq(g.pieces, n + 1, "R2 hard drops, once until it is let go")
	main.trigger(true, 0.0)
	await frames(12)
	await tap(JOY_BUTTON_DPAD_UP)
	TestLib.eq(g.pieces, n + 2, "up hard drops")
	main.settings.up_drop = false
	await frames(12)
	await tap(JOY_BUTTON_DPAD_UP)
	TestLib.eq(g.pieces, n + 2, "unless it is off")
	main.settings.up_drop = true
	await frames(12)
	for d in [[JOY_BUTTON_DPAD_RIGHT, 1], [JOY_BUTTON_DPAD_LEFT, -1]]:     # through the engine's own events
		x = g.px
		for down in [true, false]:
			var e := InputEventJoypadButton.new()
			e.button_index = d[0]
			e.pressed = down
			Input.parse_input_event(e)
			await frames(2)
		TestLib.eq(g.px, x + d[1], "a pad event moves the piece")
	n = g.pieces
	for v in [0.2, 0.6, 1.0, 0.1]:
		var e := InputEventJoypadMotion.new()
		e.axis = JOY_AXIS_TRIGGER_RIGHT
		e.axis_value = v
		Input.parse_input_event(e)
		await frames(2)
	TestLib.eq(g.pieces, n + 1, "a trigger event drops it")
	var held := g.hold
	main.trigger(false, 0.9)
	await frames(2)
	TestLib.ok(g.hold != held or g.hold_used, "L2 holds")
	main.trigger(false, 0.0)
	await tap(JOY_BUTTON_START)
	TestLib.eq(main.state, main.PAUSE, "START pauses")
	var ms := g.time_ms
	await frames(20)
	TestLib.eq(g.time_ms, ms, "and time stands still")
	main.sel = 2
	await tap(JOY_BUTTON_A)
	TestLib.eq(main.state, main.SETTINGS, "settings from the pause")
	await tap(JOY_BUTTON_B)
	TestLib.eq(main.state, main.PAUSE, "and back to it")
	await tap(JOY_BUTTON_B)
	await frames(40)
	TestLib.eq(main.state, main.PLAY, "B resumes")
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	TestLib.eq(main.state, main.PAUSE, "losing the focus pauses")
	main.go_menu()
	await frames(2)

func fill_meter() -> void:
	main.ses.energy.reset()
	main.ses.energy.e = 0.99
	main.ses.energy.gain(0.5)

func overdrive() -> void:
	await play(Rules.BAKETRIS)
	var a: AudioDirector = main.audio
	a.log_.clear()
	a.over_cd = 0.0
	fill_meter()
	await frames(2)
	TestLib.ok(a.log_.has("say:overdrive") and a.log_.has("armed"), "entering OVERDRIVE: the call")
	TestLib.ok(main.ui.ban == "OVERDRIVE" and main.ui.ban_t < 0.2, "and the banner")
	main.ses.energy.spend()
	await frames(2)
	fill_meter()
	await frames(2)
	TestLib.eq(a.log_.count("say:overdrive"), 1, "not again within the cooldown")
	TestLib.ok(main.ses.smash.armed, "but the smash is armed all the same")
	await frames(60 * 12)
	main.ses.energy.spend()
	await frames(2)
	fill_meter()
	await frames(2)
	TestLib.eq(a.log_.count("say:overdrive"), 2, "again after it")
	a.over_cd = 0.0
	main.settings.announcer = false
	TestLib.ok(not a.call_overdrive(), "ANNOUNCER off: no call")
	main.settings.announcer = true
	await play(Rules.MARATHON)
	fill_meter()
	await frames(2)
	TestLib.ok(not main.ses.smash.armed and main.ui.ban_sub == "", "Marathon: announced, not armed")
	main.go_menu()

func music() -> void:
	var a: AudioDirector = main.audio
	for i in 4:
		var s := a.load_song(i)
		TestLib.ok(s != null, "song %d loads" % i)
		if s == null:
			continue
		var lens := []
		for k in 4:
			lens.append(s.get_sync_stream(k).get_length())
		TestLib.ok(lens.max() - lens.min() < 1e-9, "stems of %s the same length %s" % [a.SONG_FILES[i], lens])
		a.song = i
		var bars: float = lens[0] / a.bar_len()
		TestLib.ok(absf(bars - roundf(bars)) < 1e-5, "a whole number of bars (%.6f)" % bars)
	# the layers: in on the line the step is reached, out only at a line and after KEEP_BARS
	a.layer_on = [true, false, false, false]
	a.layer_bar = [0, 0, 0, 0]
	a.bars_done = 0
	a.want_layers = 0
	a.peak_layers = 0
	a.want_layers = 2
	TestLib.eq(a.layer_on, [true, false, false, false], "nothing between the lines")
	a.on_bar()
	TestLib.eq(a.layer_on, [true, true, true, false], "SURGING: the bass and the second guitar")
	a.want_layers = 3
	a.on_bar()
	TestLib.eq(a.layer_on, [true, true, true, true], "OVERDRIVE: the lead on top")
	a.want_layers = 0
	a.on_bar()
	TestLib.eq(a.layer_on, [true, false, false, true], "out again, the newest kept its two bars")
	a.on_bar()
	TestLib.eq(a.layer_on, [true, false, false, false], "then out")
	a.want_layers = 3
	a.want_layers = 0
	TestLib.eq(a.layer_on, [true, false, false, false], "OVERDRIVE spent between two lines")
	a.on_bar()
	TestLib.eq(a.layer_on, [true, true, true, true], "still brings its parts in at the line")
	a.on_bar()
	TestLib.eq(a.layer_on, [true, true, true, true], "for two bars")
	a.on_bar()
	TestLib.eq(a.layer_on, [true, false, false, false], "and out on a line, not cut")
	TestLib.ok(AudioServer.get_bus_index("Voice") > 0 and a.voice.bus == "Voice", "the announcer has its own bus")
	TestLib.ok(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Voice")) >= 3.0, "hotter by default")
	for v: String in a.VOICES:
		TestLib.ok(a.voices[v] != null, "voice " + v)
	for n: String in a.SHARED:
		TestLib.ok(a.sfx[n] != null, "sfx " + n)
	TestLib.eq(a.music.pitch_scale, 1.0, "the music's rate never moves")

func themes() -> void:
	for t in Themes.COUNT:
		main.settings.theme = t
		main.audio.use_theme(t)
		main.set_theme_now(t)
		await frames(3)
		for n: String in AudioDirector.SFX:
			TestLib.ok(main.audio.sfx[n] != null, "theme %d sfx %s" % [t, n])
		TestLib.eq(main.view.pal.size(), 7, "palette")
	main.view.set_theme(0)
	main.settings.theme = 0

func cycling() -> void:
	var s: Settings = main.settings
	s.theme_shuffle = false
	main.set_theme_now(3)
	s.theme = 3
	s.theme_cycle = ThemeCycle.EACH_GAME
	for want in [4, 5, 6]:
		await play(Rules.SPRINT)
		TestLib.eq([main.theme_now, main.view.theme, main.audio.theme, s.theme_at], [want, want, want, want], "EACH GAME")
	for mode in 5:
		main.set_theme_now(11)
		s.theme_cycle = ThemeCycle.EVERY_10
		await play(mode)
		TestLib.eq(main.theme_now, 11, "EVERY 10: starts where it was")
		var g: Rules = main.ses.game
		for k in 2:
			g.grid.fill(0)
			for c in 9:
				g.grid[c] = 1
			g.grid[10] = 1
			g.lines = 9 + k * 10
			g.cur = Rules.I
			g.rot = 1
			g.px = 7
			g.py = 18
			main.ses.clock += 500
			main.ses.press("hard")
			await frames(1)
			TestLib.eq(main.view.theme, 12 if k == 0 else 0, "%s: ten lines, the next theme" % Rules.MODE_NAMES[mode])
			TestLib.ok(g.cur >= 0 and main.view.piece_mm.multimesh.visible_instance_count >= 4, "the piece is still drawn")
			TestLib.ok(main.state == main.PLAY and not main.ses.busy(), "and play has not stopped")
			await frames(40)
		# a blast that passes ten waits for it to be over
		if mode == Rules.BAKETRIS or mode == Rules.ZEN:
			g.grid.fill(0)
			for r in 4:
				for c in 9:
					g.grid[r * 10 + c] = 2
			for c in 7:
				g.grid[50 + c] = 3
			g.lines = 27
			g.cur = Rules.I
			g.rot = 1
			g.px = 7
			g.py = 18
			main.ses.clock += 500
			main.ses.press("hard")
			await frames(20)
			TestLib.ok(main.ses.busy() and main.view.theme == 0, "not during the blast")
			for k in 300:
				if not main.ses.busy():
					break
				await frames(1)
			await frames(2)
			TestLib.eq(main.view.theme, 1, "right after it")
		main.go_menu()
		await frames(3)
	s.theme_cycle = ThemeCycle.OFF
	s.theme = 2
	await play(Rules.ZEN)
	TestLib.eq(main.theme_now, 2, "OFF: back to the picked one")
	main.go_menu()
	await frames(2)
	TestLib.ok(main.view.built.size() == Themes.COUNT, "every theme was built at the start")


func soak() -> void:
	main.settings.smash_all = true
	main.settings.theme_cycle = ThemeCycle.EVERY_10
	main.settings.theme_shuffle = true
	for mode in 5:
		await play(mode)
		var bot := Bot.new()
		var smashes := 0
		var worst := 0
		for f in 60 * 75:
			bot.tick(main.ses, 1000.0 / 60, 330.0)
			await process_frame
			var g: Rules = main.ses.game
			worst = maxi(worst, g.blocks())
			if g.over:
				break
		var g: Rules = main.ses.game
		smashes = main.ses.smashes
		print("soak %s: %d pieces, %d lines, score %d, %d smashes, %d blasts, over %s won %s, most blocks %d" % [
			Rules.MODE_NAMES[mode], g.pieces, g.lines, g.score, smashes, main.ses.blasts, g.over, g.won, worst])
		TestLib.ok(g.pieces > 40, "played")
		if mode == Rules.ZEN or mode == Rules.BAKETRIS:
			TestLib.ok(smashes > 0, "smashed")
			TestLib.ok(g.time_ms > 20000, "it lasts")
		if mode == Rules.ZEN:
			TestLib.ok(not g.over and g.level == 1, "ZEN goes on at level 1")
		if g.over:
			TestLib.eq(main.state, main.OVER, "the end screen")
			await frames(60)
			await tap(JOY_BUTTON_B)
			TestLib.eq(main.state, main.MENU, "and back to the menu")
		else:
			main.go_menu()
		await frames(3)
