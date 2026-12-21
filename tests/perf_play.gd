extends SceneTree
## CPU and frame times in ordinary play: a bot plays the same seeded games (BAKETRIS, no theme cycle)
## in a few themes, vsync off. Then one big blast. Needs a display.
##   godot --path . --disable-vsync -s tests/perf_play.gd -- --fresh --nofocus [themes]

func stat(a: Array) -> String:
	a.sort()
	return "med %.2f p99 %.2f max %.2f (n %d)" % [a[a.size() / 2], a[int(a.size() * 0.99)], a[-1], a.size()]

func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await process_frame
	main.settings.path = "user://perf.json"
	main.settings.song = Settings.MUSIC_OFF
	main.settings.theme_cycle = 0
	main.cold.clear()
	var a := OS.get_cmdline_user_args()
	var only: Array = Array((a[2] if a.size() > 2 else "0,13,4,31,40").split(",")).map(func(s: String) -> int: return int(s))
	for t: int in only:
		main.settings.theme = t
		main.set_theme_now(t)
		for lap in 2:                                     # the first warms the pipelines
			main.start_game(Rules.BAKETRIS)
			main.ses.start(Rules.BAKETRIS, 1234)
			main.ready_t = 0
			main.view.menu_k = 0.0
			main.view.menu_to = 0.0
			var bot := Bot.new()
			var frame := []
			var proc := []
			var phys := []
			var draws := []
			var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < (3000 if lap == 0 else 15000) and main.state != main.OVER:
				var b := Time.get_ticks_usec()
				await process_frame
				var d := (Time.get_ticks_usec() - b) / 1000.0
				if main.state == main.PLAY:
					bot.tick(main.ses, d, 300.0)
				frame.append(d)
				proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000)
				phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000)
				draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			if lap == 1:
				draws.sort()
				print("%-12s frame %s | process %s | physics %s | draws %d | lines %d blasts %d" % [Themes.NAMES[t], stat(frame), stat(proc), stat(phys), draws[draws.size() / 2], main.ses.game.lines, main.ses.blasts])
	quit()
