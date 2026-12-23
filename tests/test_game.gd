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
	await wizard()
	await picker()
	await pad()
	await overdrive()
	music()
	await themes()
	await cycling()
	await morphs()
	await soak()
	await kept()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.settings.path))
	quit(TestLib.done("game"))

func menus() -> void:
	TestLib.eq(main.state, main.MENU, "starts on the menu")
	TestLib.eq([main.step, main.items()[main.sel]], [main.STEP_MODE, "BAKETRIS"], "on MODE, BAKETRIS")
	main.sel = main.MENU_ITEMS.find("SETTINGS")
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
	main.sel = main.MENU_ITEMS.find("CONTROLS")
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

## A pad button through the engine's own events, as the Deck sends it.
func send(b: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)

func wizard() -> void:
	var s: Settings = main.settings
	var A := JOY_BUTTON_A
	var B := JOY_BUTTON_B
	var DOWN := JOY_BUTTON_DPAD_DOWN
	main.mode = Rules.BAKETRIS
	s.song = 0
	s.theme = 0
	s.theme_cycle = 0
	main.set_theme_now(0)
	main.go_menu()
	await frames(2)
	TestLib.eq(main.steps(), [main.STEP_MODE, main.STEP_MUSIC, main.STEP_THEME], "BAKETRIS has no options: no such step")
	await send(B)
	TestLib.eq([main.state, main.step], [main.MENU, main.STEP_MODE], "B on the first step stays")
	for k in 2:
		await send(DOWN)
	TestLib.eq([main.mode, s.mode], [Rules.MARATHON, Rules.MARATHON], "the cursor picks")
	await send(A)
	TestLib.eq(main.step, main.STEP_LEVEL, "Marathon asks its start level")
	for k in 3:
		await send(JOY_BUTTON_DPAD_RIGHT)
	await send(JOY_BUTTON_DPAD_UP)
	TestLib.eq(s.start_level, 9, "right one, up five")
	await send(A)
	TestLib.eq(main.step, main.STEP_MUSIC, "then the music")
	TestLib.ok(main.audio.playing() and main.audio.song == 0, "the song under the cursor plays")
	TestLib.eq(Settings.song_choices(), range(Songs.count()) + [Settings.CYCLE, Settings.MUSIC_OFF], "the songs, CYCLE and OFF")
	for i in range(1, Songs.count()):
		await send(DOWN)
		TestLib.ok(main.audio.playing() and main.audio.song == i and s.song == i, "and the next as it moves")
	await send(DOWN)
	TestLib.ok(s.song == Settings.CYCLE and main.audio.playing(), "CYCLE plays one of them")
	await send(DOWN)
	TestLib.ok(s.song == Settings.MUSIC_OFF and not main.audio.playing(), "OFF is silent")
	await send(JOY_BUTTON_DPAD_UP)
	TestLib.eq(s.song, Settings.CYCLE, "CYCLE")
	main.sel = Songs.count() - 1
	main.take_choice()
	await send(A)
	TestLib.eq(main.step, main.STEP_THEME, "then the theme")
	TestLib.ok(main.audio.playing() and main.audio.song == Songs.count() - 1, "the music plays on")
	main.tab = main.TAB_ALL
	main.sel = 0
	await send(DOWN)
	await send(JOY_BUTTON_DPAD_RIGHT)
	TestLib.eq([s.theme, main.rest_on], [4, 4], "three across: the theme under the cursor is the one")
	for k in 12:
		await frames(1)
	TestLib.eq(main.theme_to, 4, "and is asked for once the cursor rests")
	TestLib.ok(await themed(4), "and shown")
	await send(B)
	TestLib.eq(main.step, main.STEP_MUSIC, "B goes back")
	TestLib.eq([s.theme, main.theme_to], [0, 0], "B on THEME: the theme picked before it is back")
	TestLib.eq(main.sel, Songs.count() - 1, "to what was picked")
	s.theme = 3                                     # (picked as it was, for what follows)
	main.set_theme_now(3)
	await send(B)
	await send(B)
	TestLib.eq([main.step, main.items()[main.sel]], [main.STEP_MODE, "MARATHON"], "all the way")
	await send(JOY_BUTTON_Y)
	TestLib.eq(main.state, main.SETTINGS, "Y: the settings, from any step")
	await send(B)
	TestLib.eq([main.state, main.step], [main.MENU, main.STEP_MODE], "and back to the step")
	main.go_menu()
	for k in 4:
		await send(A)
	await themed(3)
	TestLib.eq([main.state, main.ses.game.mode, main.ses.game.level, main.view.theme, main.audio.song], [main.READY, Rules.MARATHON, 9, 3, Songs.count() - 1], "A, A, A, A: again, as it was")
	TestLib.ok(absf(main.ses.game.gravity_ms() - 1000.0 * pow(0.8 - 8 * 0.007, 8)) < 0.001, "at level 9's speed")
	var f := Settings.new()
	f.path = s.path
	f.load_file()
	TestLib.eq([f.mode, f.start_level, f.song, f.theme], [Rules.MARATHON, 9, Songs.count() - 1, 3], "remembered on disk")
	main.go_menu()
	await send(A)
	await send(A)
	await send(A)
	TestLib.eq(main.tab_list(main.tab)[main.sel], 3, "the cursor is where it was")
	# the tabs
	var R1 := JOY_BUTTON_RIGHT_SHOULDER
	var L1 := JOY_BUTTON_LEFT_SHOULDER
	s.favs = []
	await send(JOY_BUTTON_X)
	TestLib.eq(s.favs, [3], "X: a favourite")
	await send(L1)
	TestLib.eq([main.tab, main.items(), main.sel], [0, [Themes.NAMES[3]], 0], "L1: the favourites")
	await send(JOY_BUTTON_X)
	TestLib.eq([s.favs, main.items()], [[], []], "X again: not one any more")
	await send(DOWN)
	await send(A)
	TestLib.eq([main.state, main.step, main.sel], [main.MENU, main.STEP_THEME, 0], "an empty list does nothing")
	await send(R1)
	var all_ := []
	for g in Themes.GROUPS.size():
		await send(R1)
		TestLib.ok(main.tab == g + 2, "R1 goes through the groups")
		for t: int in main.tab_list(main.tab):
			if g == Themes.NEWEST:                          # (the newest have their own groups too)
				TestLib.ok(Themes.is_new(t) and t >= 65, "the new ones, by themselves")
				continue
			all_.append(t)
			TestLib.eq(Themes.GROUP[t], g, "a group's own")
	all_.sort()
	TestLib.eq(all_, range(Themes.COUNT), "every theme is in one group")
	TestLib.eq(Themes.in_group(Themes.NEWEST), range(65, Themes.COUNT), "and NEW IN 2.1 has the new ones")
	for k in 12:
		await frames(1)
	TestLib.eq([s.theme, main.theme_to], [main.tab_list(main.tab)[main.sel], main.tab_list(main.tab)[main.sel]], "each tab shows the theme its cursor lands on")
	s.theme_cycle = ThemeCycle.OFF                     # (from the old defaults: the test turns them on itself)
	s.theme_shuffle = false
	await send(R1)
	TestLib.ok(main.on_cycle(), "then the cycle")
	await send(JOY_BUTTON_DPAD_RIGHT)
	await send(A)
	TestLib.eq([s.theme_cycle, main.step], [ThemeCycle.EVERY_10, main.STEP_THEME], "right and A change its rows")
	await send(DOWN)
	s.favs = [2, 7]
	await send(JOY_BUTTON_DPAD_RIGHT)
	TestLib.eq([s.cycle_from, main.cycle.pool, s.pool()], [1, [2, 7], [2, 7]], "from the favourites")
	await send(JOY_BUTTON_DPAD_RIGHT)
	TestLib.eq([s.cycle_from, s.pool()], [2, Themes.in_group(0)], "from a group")
	TestLib.ok(main.upcoming in s.pool(), "what comes next is one of them")
	for k in 2:
		await send(JOY_BUTTON_DPAD_LEFT)
	await send(DOWN)
	await send(JOY_BUTTON_DPAD_RIGHT)
	TestLib.ok(s.theme_shuffle and s.cycle_from == 0, "and the order")
	await send(B)
	await send(A)
	TestLib.ok(not main.on_cycle() and main.tab_list(main.tab)[main.sel] == main.theme_to, "coming to the step again: the theme, so A plays")
	for k in 3:                                       # the lists, walked all over
		main.tab = k * 3
		main._to_theme()
		for q in 40:
			main.nav(["up", "down", "left", "right"][randi() % 4])
			TestLib.ok(main.tab_list(main.tab).is_empty() or main.sel >= 0 and main.sel < main.tab_list(main.tab).size(), "the cursor stays in the list")
	s.favs = []
	s.theme = 3
	main.picked = false
	main.rest_on = -1
	await send(JOY_BUTTON_START)
	TestLib.eq(main.state, main.READY, "START begins at once")
	main.go_menu()
	await send(A)
	await send(JOY_BUTTON_START)
	TestLib.eq([main.state, main.ses.game.mode], [main.READY, Rules.MARATHON], "from any step")
	main.go_menu()
	main.sel = main.MENU_ITEMS.find("SETTINGS")
	await send(JOY_BUTTON_START)
	TestLib.eq([main.state, main.ses.game.mode], [main.READY, Rules.MARATHON], "even on SETTINGS: the last mode")
	main.ses.game.lines = 95
	main.ses.game.clear_colors = [PackedByteArray([1, 1, 1, 1, 1, 1, 1, 1, 1, 1])]
	main.ses.game._award(1, [0] as Array[int], 100, false, 0, false, true)
	TestLib.eq(main.ses.game.level, 10, "the levels go on from there: 96 lines is level 10")
	s.start_level = 1
	s.theme_cycle = 0
	s.theme_shuffle = false
	s.song = 0
	main.set_theme_now(0)
	s.theme = 0
	main.go_menu()
	await frames(2)

func pad() -> void:
	main.mode = Rules.MARATHON
	main.go_menu()
	await tap(JOY_BUTTON_START)
	TestLib.eq(main.state, main.READY, "START starts")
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

## Until the theme asked for is on. (It may wait for a bar of the music, which is real time, and in play up to
## BoardView.ASK_MAX, 25 s, for the theme to be put together: on 2 cores it does.) In play the change waits for
## play, so with keep_playing the well is kept empty meanwhile: nobody is playing, and a topped-out game never
## changes theme.
func themed(t: int, keep_playing := false) -> bool:
	var t0 := Time.get_ticks_msec()
	for k in 100000:
		if main.theme_now == t and main.view.theme == t:
			return true
		if k > 900 and Time.get_ticks_msec() - t0 > 40000:
			return false
		if keep_playing and main.state == main.PLAY and not main.ses.busy():
			main.ses.game.grid.fill(0)
		await frames(1)
	return false

## The theme shown and the style sounding, once the change has settled (the music crosses on a
## bar line, real time).
func heard(t: int, secs := 6.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		var a: AudioDirector = main.audio
		if main.theme_now == t and main.view.theme == t and not main.view.morphing() and a.style == t and a.next_style < 0 and a.playing():
			return true
		await frames(1)
	return false


func sounding() -> String:
	var a: AudioDirector = main.audio
	return "cursor %s, shown %d (view %d), style %d, next %d, playing %s, picked %d, paused %s" % [main.tab_list(main.tab)[main.sel] if main.state == main.MENU and main.step == main.STEP_THEME and not main.tab_list(main.tab).is_empty() and not main.on_cycle() else "-", main.theme_now, main.view.theme, a.style, a.next_style, a.playing(), main.settings.theme, a.paused]


## The cursor's theme.
func under() -> int:
	return main.tab_list(main.tab)[main.sel]


## The THEME step and the settings' THEME row, driven by pad events: after every move and every
## tab the picture AND the music are the theme under the cursor.
func picker() -> void:
	var s: Settings = main.settings
	var A := JOY_BUTTON_A
	var B := JOY_BUTTON_B
	var R1 := JOY_BUTTON_RIGHT_SHOULDER
	var L1 := JOY_BUTTON_LEFT_SHOULDER
	var RIGHT := JOY_BUTTON_DPAD_RIGHT
	var DOWN := JOY_BUTTON_DPAD_DOWN
	s.song = mini(1, Songs.count() - 1)
	s.favs = []
	main.mode = Rules.BAKETRIS
	main.set_theme_now(0)
	s.theme = 0
	for cyc in [ThemeCycle.OFF, ThemeCycle.EVERY_10, ThemeCycle.EACH_GAME]:
		s.theme_cycle = cyc
		main.go_menu()
		await frames(2)
		await send(A)
		await send(A)
		TestLib.eq(main.step, main.STEP_THEME, "the THEME step")
		TestLib.ok(await heard(main.theme_now), "on it, its music (%s)" % sounding())
		var entry: int = s.theme
		for b in [RIGHT, RIGHT, DOWN, RIGHT, DOWN]:
			await send(b)
			TestLib.ok(await heard(under()), "cycle %d: a move, shown and heard (%s)" % [cyc, sounding()])
		for k in 4:
			await send(R1)
			if main.on_cycle():
				continue
			TestLib.ok(await heard(under()), "cycle %d: a tab, its theme shown and heard at once (%s)" % [cyc, sounding()])
		await send(B)
		TestLib.eq([main.step, s.theme], [main.STEP_MUSIC, entry], "cycle %d: B puts the picked theme back" % cyc)
		TestLib.ok(await heard(entry), "and its music (%s)" % sounding())
	s.theme_cycle = ThemeCycle.OFF
	# tabs remember where they were
	main.go_menu()
	await send(A)
	await send(A)
	await send(R1)                                   # the first group
	await send(RIGHT)
	await send(RIGHT)
	var there := under()
	await send(R1)
	TestLib.ok(await heard(under()), "the next group shown (%s)" % sounding())
	await send(L1)
	TestLib.eq(under(), there, "back on a tab: where its cursor was")
	TestLib.ok(await heard(there), "and that theme shown and heard (%s)" % sounding())
	# the favourites
	await send(JOY_BUTTON_X)
	for k in 2:
		await send(RIGHT)
	await send(JOY_BUTTON_X)
	var favs: Array = s.favs.duplicate()
	TestLib.eq(favs.size(), 2, "two favourites")
	while main.tab != 0:
		await send(L1)
	TestLib.ok(await heard(under()) and favs.has(under()), "the favourites: one of them shown and heard (%s)" % sounding())
	var gone := under()
	await send(JOY_BUTTON_X)
	TestLib.ok(not s.favs.has(gone) and s.favs.size() == 1, "X takes it off")
	TestLib.ok(await heard(s.favs[0]), "and the one left is shown and heard (%s)" % sounding())
	await send(JOY_BUTTON_X)
	TestLib.eq(s.favs, [], "none left")
	var before: int = main.theme_now
	await send(R1)
	await send(L1)
	await frames(30)
	TestLib.eq([main.items(), main.theme_now], [[], before], "an empty favourites tab changes nothing")
	# the cycle tab keeps what is shown
	while not main.on_cycle():
		await send(L1)
	before = main.theme_now
	await frames(30)
	TestLib.ok(await heard(before), "on the cycle tab the theme stays (%s)" % sounding())
	# fast, in the middle of a morph: only where it stops counts
	while main.tab != main.TAB_ALL:
		await send(R1)
	for k in 9:
		await send(RIGHT)
		await frames(2 + k % 3 * 9)
	TestLib.ok(await heard(under()), "fast moves through morphs: the last one shown and heard (%s)" % sounding())
	# the settings' THEME row, from the wizard and from a game
	await send(JOY_BUTTON_Y)
	TestLib.eq([main.state, main.ROWS[main.sel]], [main.SETTINGS, "THEME"], "Y: the settings, on THEME")
	for k in 3:
		await send(RIGHT)
		TestLib.ok(await heard(s.theme), "settings from the wizard: THEME shown and heard (%s)" % sounding())
	await send(B)
	TestLib.ok(main.step == main.STEP_THEME and under() == s.theme, "back on the step, on that theme")
	TestLib.ok(await heard(s.theme), "still heard (%s)" % sounding())
	await play(Rules.ZEN)
	await frames(60)
	main.pause_game()
	main.sel = 2
	await send(A)
	TestLib.eq([main.state, main.ROWS[main.sel]], [main.SETTINGS, "THEME"], "settings from the pause")
	for k in 2:
		await send(JOY_BUTTON_DPAD_LEFT)
	await frames(60)
	await heard(s.theme)                                  # (the style is made ready beside the game: real time)
	TestLib.eq([main.theme_now, main.view.theme, main.audio.style], [s.theme, s.theme, s.theme], "paused: the theme and the style changed")
	await send(B)
	TestLib.eq(main.state, main.PAUSE, "B: back to the pause")
	await send(JOY_BUTTON_DPAD_UP)
	await send(JOY_BUTTON_DPAD_UP)
	await send(A)
	await frames(60)
	TestLib.eq(main.state, main.PLAY, "RESUME")
	TestLib.ok(await heard(s.theme), "and playing on, heard (%s)" % sounding())
	main.go_menu()
	main.set_theme_now(0)
	s.theme = 0
	s.song = 0
	await frames(3)


func fill_meter() -> void:
	main.ses.energy.reset()
	main.ses.energy.e = 0.99
	main.ses.energy.gain(0.5)

func overdrive() -> void:
	await play(Rules.BAKETRIS)
	var a: AudioDirector = main.audio
	a.hush()
	a.log_.clear()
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
	await frames(60 * 13)
	main.ses.energy.spend()
	await frames(2)
	fill_meter()
	await frames(2)
	TestLib.eq(a.log_.count("say:overdrive"), 2, "again after it")
	a.hush()
	main.settings.announcer = false
	TestLib.ok(not a.say("baketris"), "ANNOUNCER off: no call")
	main.settings.announcer = true
	await play(Rules.MARATHON)
	fill_meter()
	await frames(2)
	TestLib.ok(not main.ses.smash.armed and main.ui.ban_sub == "", "Marathon: announced, not armed")
	# one line at a time, now or never
	a.hush()
	a.said_at.clear()
	a.log_.clear()
	for l in ["single", "double", "triple", "combo"]:
		TestLib.ok(a.say(l), l + " cuts in on the one before")
		await frames(2)
		TestLib.ok(a.saying == l and a.speaking(), "and is the one being said")
	TestLib.ok(a.say("baketris"), "a big one cuts in")
	for l in ["single", "charged", "combo", "surging", "levelup", "tspin", "danger"]:
		TestLib.ok(not a.say(l), l + " does not cut a big one")
	TestLib.eq(a.saying, "baketris", "it is still that")
	TestLib.ok(a.say("smash") and a.say("cascade3") and not a.say("cascade2") and a.say("overdrive"), "a bigger one does, a lesser one not")
	for k in 60 * 5:
		await frames(1)
	TestLib.ok(not a.speaking() and a.log_.count("say:single") == 1 and not a.log_.has("say:danger"), "what was dropped is never said late")
	var fading := 0
	a.say("double")
	await frames(6)
	a.say("triple")
	await frames(1)
	for m in a.mouths:
		fading += int(m.playing)
	TestLib.ok(fading == 2, "the cut line fades under the new one")
	await frames(4)
	TestLib.ok(a.mouths[1 - a.mouth].playing == false, "for an instant")
	a.hush()
	a.said_at.clear()
	# the meter's lines do not chatter
	a.log_.clear()
	for k in 40:
		main.ses.energy.full = false
		main.ses.energy.e = 0.26 if k % 2 else 0.24
		await frames(3)
	TestLib.eq(a.log_.count("say:charged"), 1, "hovering on CHARGED is called once")
	main.ses.energy.e = 0.9
	await frames(3)
	TestLib.ok(a.log_.has("say:surging") or a.log_.has("say:almost"), "the last stretch")
	var took := {}
	for k in 12:
		a.said_at.clear()
		a.hush()
		a.say("start")
		TestLib.ok(a.last_take["start"] != took.get("last", -1), "never the same take twice running")
		took["last"] = a.last_take["start"]
	for k in 3:
		main.settings.call_take = k
		a.say("baketris", true)
		TestLib.eq(a.mouths[a.mouth].stream, a.voices["baketris"][k], "BAKETRIS CALL picks its take")
	main.settings.call_take = 0
	a.hush()
	a.said_at.clear()
	a.log_.clear()
	for i in 17 * 10:
		main.ses.game.grid[i] = 1 if i % 10 else 0
	await frames(3)
	TestLib.ok(a.log_.has("say:danger"), "near the top: danger")
	await frames(200)
	a.hush()
	TestLib.eq(a.log_.count("say:danger"), 1, "once")
	main.go_menu()

func music() -> void:
	var a: AudioDirector = main.audio
	# (that the songs are whole, in every style: test_stems; the layers, the bar lines: test_music)
	TestLib.eq(Songs.STYLES.size(), Themes.COUNT, "a style a theme")
	TestLib.eq(int(a.music.ask(MusicPlayer.STYLES)), Themes.COUNT, "and the player has as many")
	for i in 12:
		a.start_song(i % Songs.count())
	TestLib.ok(a.ids.size() <= AudioDirector.KEEP, "only a few songs stay loaded")
	a.stop_music()
	TestLib.ok(AudioServer.get_bus_index("Voice") > 0 and a.mouths[0].bus == "Voice", "the announcer has its own bus")
	TestLib.ok(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Voice")) >= 3.0, "hotter by default")
	for v: String in a.lines:                   # (the table's numbered ones too)
		for k: AudioStream in a.voices[v]:
			TestLib.ok(k != null, "voice " + v)
	for n: String in a.SHARED:
		TestLib.ok(a.sfx[n] != null, "sfx " + n)
	TestLib.eq(a.music.out.pitch_scale, 1.0, "the music's rate never moves")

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
		await themed(want)
		TestLib.eq([main.theme_now, main.view.theme, main.audio.theme, s.theme_at], [want, want, want, want], "EACH GAME")
		TestLib.ok(await heard(want), "EACH GAME: and its music, in the cycle (%s)" % sounding())
		TestLib.ok(main.state == main.READY or main.state == main.PLAY, "the game waited for it at most")
	for mode in 5:
		main.set_theme_now(Themes.COUNT - 2)
		s.theme_cycle = ThemeCycle.EVERY_10
		await play(mode)
		TestLib.eq(main.theme_now, Themes.COUNT - 2, "EVERY 10: starts where it was")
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
			TestLib.ok(g.cur >= 0 and main.state == main.PLAY, "play goes on while it is loaded")
			await themed(Themes.COUNT - 1 if k == 0 else 0, true)
			TestLib.eq(main.view.theme, Themes.COUNT - 1 if k == 0 else 0, "%s: ten lines, the next theme" % Rules.MODE_NAMES[mode])
			if k == 0 and mode == 0:
				TestLib.ok(await heard(Themes.COUNT - 1), "EVERY 10: and its music (%s)" % sounding())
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
			await themed(1, true)
			TestLib.eq(main.view.theme, 1, "after it")
		main.go_menu()
		await frames(3)
	s.theme_cycle = ThemeCycle.OFF
	s.theme = 2
	await play(Rules.ZEN)
	await themed(2)
	TestLib.eq(main.theme_now, 2, "OFF: back to the picked one")
	# one picked by hand comes first, whatever the cycle
	s.theme_cycle = ThemeCycle.EACH_GAME
	main.go_menu()
	main.go_step(main.STEP_THEME)
	main.tab = main.TAB_ALL
	main.sel = 8
	main.take_choice()
	await play(Rules.ZEN)
	await themed(8)
	TestLib.eq(main.theme_now, 8, "a theme picked by hand is where EACH GAME starts")
	s.favs = [4, 11]
	s.cycle_from = 1
	for want in [11, 4, 11]:
		await play(Rules.ZEN)
		await themed(want)
		TestLib.eq(main.theme_now, want, "EACH GAME, from the favourites")
	s.cycle_from = 0
	s.favs = []
	s.theme_cycle = ThemeCycle.OFF
	s.theme = 2
	await play(Rules.ZEN)
	await themed(2)
	main.go_menu()
	await frames(2)
	for k in 120:
		await frames(1)
	TestLib.ok(main.view.built.size() <= BoardView.RESIDENT, "only a few themes stay in memory (%d)" % main.view.built.size())
	var seen := []
	for t in [5, 9, 14, 7, 2]:
		main.ask_theme(t)
		await frames(1)
		seen.append(main.theme_now)
	var got := await themed(2)
	TestLib.ok(got and not seen.has(14) and not seen.has(7), "a cursor moving on: only the last is shown %s %s" % [seen, got])
	for k in 200:
		await frames(1)
	TestLib.ok(main.view.built.size() <= BoardView.RESIDENT and main.view.trash.is_empty(), "and the others are let go")


## One theme into another: the states of it.
func morphs() -> void:
	var v: BoardView = main.view
	main.set_theme_now(0)
	main.settings.theme = 0
	main.settings.theme_cycle = ThemeCycle.OFF
	await play(Rules.ZEN)
	for t in [3, 9]:
		v.want(t)
		for k in 900:
			if v.ready_to_show(t):
				break
			await frames(1)
	v.morph(3)
	TestLib.ok(v.morphing() and v.theme == 0, "the old one is on while its picture is kept")
	await frames(3)
	TestLib.ok(v.theme == 3 and v.morph_from == 0 and v.morph_k < 0.2 and v.veil.visible, "then the new one, turning")
	TestLib.ok(v.built[0].stack.get_shader_parameter("role") == -1.0 and v.built[3].piece.get_shader_parameter("role") == 1.0, "one goes, one comes")
	TestLib.ok(not v.built[0].root.visible and v.built[3].root.visible and v.built[0].well.visible and v.built[3].well.visible, "both wells, the new surroundings")
	var tw: MultiMesh = v.twins[v.piece_mm.multimesh].multimesh
	TestLib.ok(tw.visible_instance_count == v.piece_mm.multimesh.visible_instance_count and tw.visible_instance_count >= 4, "the piece is drawn as both")
	TestLib.ok(v.twins[v.piece_mm.multimesh].visible and tw.mesh == v.built[0].mesh, "the old one's shape too")
	var px: int = main.ses.game.px
	main.ses.press("left")
	await frames(1)
	main.ses.release("left")
	TestLib.eq(main.ses.game.px, px - 1, "and it moves")
	var n0: int = main.ses.game.pieces
	main.ses.clock += 500
	main.ses.press("hard")
	await frames(2)
	TestLib.ok(main.ses.game.pieces > n0 and v.morphing(), "and drops, the picture still turning")
	var f := 0
	while v.morphing() and f < 300:
		await frames(1)
		f += 1
	TestLib.ok(f > 40 and f < 110, "it takes about 1.3 s (%d frames)" % f)
	TestLib.ok(not v.veil.visible and not v.twins[v.stack_mm.multimesh].visible and v.built[0].stack.get_shader_parameter("role") == 0.0 and v.built[3].stack.get_shader_parameter("role") == 0.0 and not v.built[0].well.visible, "and leaves nothing behind")
	# another asked for in the middle of it
	v.morph(9, 1.3)
	await frames(20)
	v.morph(0, 0.45)
	await frames(4)
	TestLib.ok(v.theme == 0 and v.morph_from == 9 and v.built[3].stack.get_shader_parameter("role") == 0.0 and not v.built[3].well.visible, "a third takes over cleanly")
	v.set_theme(3)
	TestLib.ok(v.theme == 3 and not v.morphing() and v.built[0].stack.get_shader_parameter("role") == 0.0 and v.built[9].stack.get_shader_parameter("role") == 0.0, "and one put on at once ends it")
	v.morph(3)
	TestLib.ok(not v.morphing(), "the same theme is nothing to do")
	# in time with the music
	if main.audio.song >= 0 and main.audio.playing():
		var lefts := []
		var lags := []                                   # the frame's real time: the game looked within it
		for k in 3:
			main.next_theme = [0, 3, 9][k]
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 4000:
				var l: float = main.audio.to_bar()
				var r0 := Time.get_ticks_usec()
				await frames(1)
				if main.next_theme < 0:
					lefts.append(l)
					lags.append((Time.get_ticks_usec() - r0) / 1e6)
					break
			for q in 120:
				await frames(1)
		TestLib.eq(lefts.size(), 3, "three began")
		print("seconds to the bar line when three morphs began (0.65 wanted), and the frames' real time: ", lefts, " ", lags)
		for i in lefts.size():
			var l: float = lefts[i]
			var e := l - 0.65
			TestLib.ok(l <= lags[i] or (e > -0.09 and e < 0.09 + lags[i]), "the middle of it is on the bar line")
		# a slow machine: a frame of 0.4 s steps over the moment (2.0.1 then waited for a bar it would hit: minutes, at two frames a second)
		await play(Rules.ZEN)                            # (a new game: nobody plays, and these frames are much faster than the time they stand for)
		var to: int = 9 if main.theme_now != 9 else 3
		for slow in [false, true]:
			var till := Time.get_ticks_msec() + 20000
			while Time.get_ticks_msec() < till and (v.morphing() or not v.ready_to_show(to) or main.audio.to_bar() < (0.75 if slow else 0.3) or main.audio.to_bar() > (0.95 if slow else 0.5)):
				v.want(to)
				main.ses.game.py = 20
				main.ses.game.grav_acc = 0.0
				await frames(1)
			TestLib.ok(main.state == main.PLAY and not main.ses.busy() and v.ready_to_show(to), "in play, the next theme ready")
			main.next_theme = to
			if slow:
				OS.delay_msec(400)
			var left: float = main.audio.to_bar()
			await frames(1)
			if slow:
				TestLib.ok(main.next_theme < 0 and main.theme_now == to, "a frame that steps over the moment (%.2f s to the bar line after it) starts the change all the same" % left)
			else:
				TestLib.eq(main.next_theme, to, "asked for after the moment, it waits for the next bar")
				main.next_theme = -1
				# and if the sound's clock jumps over it each time: a bar at most (here by frames that say they took 0.05 s)
				while main.audio.to_bar() < 0.4 or main.audio.to_bar() > 0.5:
					main.ses.game.py = 20
					await frames(1)
				var n := 0
				while n < 200 and not main._on_time(0.05):
					n += 1
					await frames(1)
				var most := ceili((main.audio.bar_len() + 0.1) / 0.05) + 1
				TestLib.ok(n > 5 and n <= most, "never longer than a bar (%d looks of 0.05 s, %d at most)" % [n, most])
	main.go_menu()
	main.set_theme_now(0)
	await frames(3)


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


func on_disk() -> Array:
	var f := Settings.new()
	f.path = main.settings.path
	f.load_file()
	return f.bests

## Scores are kept as they are reached: ZEN never ends, and an app is killed without a goodbye. The
## menus' demo (ZEN as well), the lobby and the benchmark never count.
func kept() -> void:
	const Z := Rules.ZEN
	var s: Settings = main.settings
	s.bests = [0, 0, 0, 0, 0]
	s.save()
	# the demo: a minute of it, a score, and every way out of it
	main.go_menu()
	main.ses.game.score = 99999
	await frames(60 * 25)
	TestLib.ok(not main.own_game and main.ses.game.mode == Z and main.ses.game.score >= 99999, "the demo is a ZEN game with a score")
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	main.open_settings(main.MENU)
	main.back()
	await play(Z)
	TestLib.eq([s.bests, on_disk()], [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0]], "the demo's score is nobody's best")
	# while it is played: within KEEP_EVERY, and no write without a new best
	main.ses.game.score = 5000
	await frames(int(60 * main.KEEP_EVERY) + 30)
	TestLib.ok(on_disk()[Z] >= 5000, "ZEN: kept while it is played (%d)" % on_disk()[Z])
	TestLib.eq(main.best_of(Z), 0, "the best to beat stays the one it began with")
	main.ses.game.score = 0
	s.bests[Z] = 900000
	DirAccess.remove_absolute(ProjectSettings.globalize_path(s.path))
	await frames(int(60 * main.KEEP_EVERY) + 30)
	TestLib.ok(not FileAccess.file_exists(s.path), "no write without a new best")
	s.bests[Z] = 0
	# every way out
	for how: String in ["pause", "focus", "app", "restart", "menu", "table", "quit"]:
		s.bests[Z] = 0
		s.save()
		await play(Z)
		main.ses.game.score = 7000
		match how:
			"pause": main.pause_game()
			"focus": main.pause_game() if OS.get_cmdline_user_args().has("--nofocus") else main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			"app": main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
			"restart": main.start_game(Z)
			"menu": main.go_menu()
			"table": main.start_multi(Multi.M_VERSUS)
			"quit": main.leave_game()                       # (what quit_game does first)
		TestLib.eq(on_disk()[Z], 7000, "ZEN's best is on the disk after: " + how)
		await frames(3)
		main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		main.go_menu()
		await frames(2)
	TestLib.eq(s.bests[Z], 7000, "and shown on the menu, as the others' are")
	# the others, left half way: a score counts, a time does not
	for m: int in [Rules.BAKETRIS, Rules.MARATHON, Rules.SPRINT, Rules.ULTRA]:
		s.bests[m] = 0
		await play(m)
		main.ses.game.score = 3000
		main.go_menu()
		TestLib.eq(on_disk()[m], 3000 if m in [Rules.BAKETRIS, Rules.MARATHON] else 0, "%s left half way" % Rules.MODE_NAMES[m])
	# a new best that was kept on the way is still one at the end
	await play(Rules.BAKETRIS)
	main.ses.game.score = 4000
	main.pause_game()
	main.resume_game()
	await frames(40)
	main._on_end(false)
	TestLib.ok(main.new_best and on_disk()[Rules.BAKETRIS] >= 4000, "GAME OVER says NEW BEST")
	main.go_menu()
	await play(Rules.BAKETRIS)
	main.ses.game.score = 100
	main._on_end(false)
	TestLib.ok(not main.new_best and s.bests[Rules.BAKETRIS] >= 4000, "and not for less")
	main.go_menu()
	# what the write takes
	var worst := 0
	var all := 0
	for k in 50:
		var t0 := Time.get_ticks_usec()
		s.save()
		var us := Time.get_ticks_usec() - t0
		worst = maxi(worst, us)
		all += us
	print("a write of the settings: %.2f ms on average, %.2f at worst" % [all / 50000.0, worst / 1000.0])
