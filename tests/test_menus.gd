extends SceneTree
## The menus over a game that is playing: the demo plays behind them, framed straight on in the
## part of the screen they leave (on its side and upright), silent but for the music; it cycles
## the themes as it clears lines (not while one is being picked); the wizard's MUSIC and THEME go
## to it; starting a game is a fresh board; pausing is over the paused game as before.
##   godot --headless --fixed-fps 60 --path . -s tests/test_menus.gd

var main: Node

func frames(n: int) -> void:
	for k in n:
		await process_frame

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	main.settings.path = "user://test_menus.json"
	main.settings.song = 0
	main.settings.theme_cycle = ThemeCycle.EVERY_10
	main.settings.theme_shuffle = true
	await side()
	await upright()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.settings.path))
	quit(TestLib.done("menus"))

func well_rect() -> Rect2:
	var v: BoardView = main.view
	var a: Vector2 = v.on_screen(Vector3(-5.6, 21.0, 0.5))
	var b: Vector2 = v.on_screen(Vector3(5.6, -0.7, 0.5))
	return Rect2(a.min(b), (a - b).abs())

func side() -> void:
	main.go_menu()
	await frames(120)
	var v: BoardView = main.view
	var g: Rules = main.ses.game
	TestLib.ok(main.demo and main.ses.running, "the menu: a game plays behind it")
	var n := g.pieces
	await frames(200)
	TestLib.ok(g.pieces > n, "and goes on (%d pieces)" % (g.pieces - n))
	TestLib.ok(main.audio.playing(), "the music plays under the menus")
	var w := well_rect()
	var vs: Vector2 = root.get_visible_rect().size
	TestLib.ok(w.position.x > main.MENU_W - 60 and w.end.x <= vs.x + 1 and w.position.y >= -1 and w.end.y <= vs.y + 1, "on its side, the game's well in the part the menus leave, whole (%s)" % w)
	TestLib.ok(absf(v.cam.rotation.y) < 0.05, "seen straight on, as in play")
	main.audio.log_.clear()
	await frames(300)
	var loud: Array = main.audio.log_.filter(func(x: String) -> bool: return not x.begins_with("music") and x != "move" and x != "tick")
	TestLib.ok(loud.is_empty(), "the demo makes no sound, says nothing (%s)" % [loud.slice(0, 4)])
	# the cycle: ten lines, the theme turns
	var was: int = main.theme_now
	main.ses.game.lines = 10
	main._on_locked({"cleared": 1, "rows": [], "colors": [], "spin": 0, "b2b": false, "combo": 0, "pc": false, "hard": false, "level_up": false, "landing": false, "cascade": false, "chain": 0})
	TestLib.ok(main.next_theme >= 0, "ten lines in the demo: the next theme of the cycle")
	var t0 := Time.get_ticks_msec()                     # (it waits for a bar line of the music: real time)
	while main.theme_now == was and Time.get_ticks_msec() - t0 < 12000:
		await frames(1)
	TestLib.ok(main.theme_now != was, "and it turns into it (%.1f s)" % ((Time.get_ticks_msec() - t0) / 1000.0))
	var k := 0
	# the wizard's THEME and MUSIC go to the game behind
	main.mode = Rules.BAKETRIS
	main.go_step(main.STEP_MUSIC)
	main.sel = 1
	main.take_choice()
	await frames(10)
	TestLib.eq(main.audio.song, 1, "MUSIC: the song under the cursor plays")
	main.go_step(main.STEP_THEME)
	await frames(2)
	main.ses.game.lines = 30
	main.cycle.mark = 2
	TestLib.ok(not main.demo_cycles(), "in the wizard's steps the demo does not cycle")
	main.sel = 4
	main.take_choice()
	var t: int = main.tab_list(main.tab)[4]
	t0 = Time.get_ticks_msec()
	while main.theme_now != t and Time.get_ticks_msec() - t0 < 12000:
		await frames(1)
	TestLib.eq(main.theme_now, t, "THEME: the game behind shows the theme under the cursor")
	# play: a fresh board
	main.start_game(Rules.BAKETRIS)
	TestLib.eq([main.ses.game.blocks(), main.view.menu_to], [0, 0.0], "starting: a fresh board, play's framing")
	main.ready_t = 0
	await frames(120)
	TestLib.ok(main.view.menu_k < 0.05, "the camera has come to play's")
	main.pause_game()
	await frames(5)
	TestLib.eq([main.state, main.view.menu_to], [main.PAUSE, 0.0], "pausing: the pause menu over the paused game")
	main.go_menu()
	await frames(3)

func upright() -> void:
	var w := root.get_window()
	var was := w.size
	w.size = Vector2i(540, 1200)
	await frames(2)
	main._orient()
	main.go_menu()
	await frames(150)
	var r := well_rect()
	var ys: Array = main.ui.hits.map(func(h: Array) -> float: return (h[0] as Rect2).position.y)
	TestLib.ok(r.position.y >= -1 and r.end.y < ys.min(), "upright, the game's well over the menus (to %.0f; the menus from %.0f)" % [r.end.y, ys.min()])
	TestLib.ok(main.ses.running, "playing")
	w.size = was
	await frames(2)
	main._orient()
	await frames(2)
