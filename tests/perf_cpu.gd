extends SceneTree
## What a frame costs the processor: the time the main thread really ran (Linux's own count of it, so another
## program's load hardly shows), one player: a bot at a tall stack, and blasts. Each frame is a sixtieth of
## the game's time however long it takes, so two versions do the same work. Needs a display.
##   godot --path . --disable-vsync --fixed-fps 60 -s tests/perf_cpu.gd -- --fresh --nofocus [themes] [full,light]

var main: Node


func ran() -> float:
	var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	return int(f.get_line().get_slice(" ", 0)) / 1000000.0 if f else Time.get_ticks_usec() / 1000.0


func stat(a: Array) -> String:
	a.sort()
	var s := 0.0
	for v: float in a:
		s += v
	return "avg %5.2f  med %5.2f  p99 %5.2f  max %5.2f" % [s / a.size(), a[a.size() / 2], a[int(a.size() * 0.99)], a[-1]]


func rows(g: Rules, n: int, from := 0) -> void:
	for r in range(from, n):
		for c in 10:
			g.grid[r * 10 + c] = 0 if c == (r * 7) % 10 else 1 + (r * 3 + c / 2) % 7


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await process_frame
	main.settings.path = "user://perf.json"
	main.settings.song = Settings.MUSIC_OFF
	main.settings.theme_cycle = 0
	main.cold.clear()
	var a := OS.get_cmdline_user_args()
	var only: Array = Array((a[2] if a.size() > 2 else "40,0,19").split(",")).map(func(s: String) -> int: return int(s))
	var modes: Array = Array((a[3] if a.size() > 3 else "full,light").split(","))
	for t: int in only:
		main.settings.theme = t
		main.set_theme_now(t)
		for mode: String in modes:
			main.view.set_graphics(1.0, mode == "light")
			var play := []
			var blast := []
			var g: Rules
			for lap in 2:                                    # the first warms everything
				main.start_game(Rules.BAKETRIS)
				main.ses.start(Rules.BAKETRIS, 1234)
				main.ready_t = 0
				main.view.menu_k = 0.0
				main.view.menu_to = 0.0
				g = main.ses.game
				rows(g, 12)
				main.view.dirty = true
				var bot := Bot.new()
				for k in (200 if lap == 0 else 1200):
					if g.over or main.state == main.OVER:
						break
					var c := ran()
					await process_frame
					if lap == 1 and k > 20 and not main.ses.busy():
						play.append(ran() - c)
					if main.state == main.PLAY and k % 240 == 239 and not main.ses.busy():      # (it stays tall)
						rows(g, 12)
					bot.tick(main.ses, 1000.0 / 60.0, 300.0)
				for n in 4:
					for k in 600:
						if not main.ses.busy():
							break
						await process_frame
					if g.over or main.state != main.PLAY:
						main.start_game(Rules.BAKETRIS)
						main.ready_t = 0
						await process_frame
						g = main.ses.game
					g.grid.fill(0)
					rows(g, 14, 4)
					for r in 4:
						for c in 9:
							g.grid[r * 10 + c] = 2
					for r in range(4, 14):
						g.grid[r * 10 + 9] = 0
					g.cur = Rules.I
					g.rot = 1
					g.px = 7
					g.py = 18
					main.ses.clock += 500
					main.ses.press("hard")
					for k in 110:
						var c := ran()
						await process_frame
						if lap == 1:
							blast.append(ran() - c)
			print("%-12s %-5s play   %s" % [Themes.NAMES[t], mode, stat(play)])
			print("%-12s %-5s blast  %s  (%d blasts)" % [Themes.NAMES[t], mode, stat(blast), main.ses.blasts])
	quit()
