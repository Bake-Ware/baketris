extends SceneTree
## GPU time per theme, the same on any version of the game: the median and the 10th percentile (the
## cleaner of the two on a desktop that is doing other things), in one fixed scene (half a well, the
## T piece hanging, OVERDRIVE), FULL and LIGHT. Every viewport that is drawn counts. Needs a display.
##   godot --path . --disable-vsync -s tests/perf_look.gd -- --fresh --nofocus OUT.json [themes] [full,light]

func vps(main: Node) -> Array:
	var a := [root.get_viewport_rid()]
	for n: SubViewport in main.find_children("*", "SubViewport", true, false):
		a.append(n.get_viewport_rid())
	return a

func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await process_frame
	main.settings.path = "user://perf.json"
	main.settings.song = Settings.MUSIC_OFF
	main.cold.clear()
	var a := OS.get_cmdline_user_args()
	var only: Array = range(Themes.COUNT)
	if a.size() > 3 and a[3] != "all":
		only = Array(a[3].split(",")).map(func(s: String) -> int: return int(s))
	var modes: Array = Array((a[4] if a.size() > 4 else "full,light").split(","))
	var v: BoardView = main.view
	var res := {}
	for t: int in only:
		main.settings.theme = t
		main.set_theme_now(t)
		main.start_game(Rules.ZEN)
		main.ready_t = 0
		v.menu_k = 0.0
		v.menu_to = 0.0
		var r := RandomNumberGenerator.new()
		r.seed = 5
		main.ses.game.grid.fill(0)
		for row in 10:
			var hole := r.randi() % 10
			for c in 10:
				if c != hole:
					main.ses.game.grid[row * 10 + c] = 1 + r.randi() % 7
		v.dirty = true
		res[Themes.NAMES[t]] = {}
		for mode: String in modes:
			v.set_graphics(1.0, mode == "light")
			var g := []
			var late := 0
			var draws := 0.0
			for k in 260:
				main.ses.energy.e = 1.0
				main.ses.energy.full = true
				var gm: Rules = main.ses.game
				gm.cur = Rules.T
				gm.rot = 0
				gm.px = 4
				gm.py = 15
				gm.grav_acc = 0.0
				main.ui.ban_t = 9.0
				await process_frame
				if k == 40:
					for vp: RID in vps(main):
						RenderingServer.viewport_set_measure_render_time(vp, true)
				if k >= 100 and v.theme == t:
					var s := 0.0
					for vp: RID in vps(main):
						s += RenderingServer.viewport_get_measured_render_time_gpu(vp)
					g.append(s)
					draws = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			g.sort()
			res[Themes.NAMES[t]][mode] = {"med": g[g.size() / 2], "p10": g[g.size() / 10], "draws": draws}
		print(Themes.NAMES[t], " ", res[Themes.NAMES[t]])
	var f := FileAccess.open(a[2], FileAccess.WRITE)
	f.store_string(JSON.stringify(res, " "))
	f.close()
	quit()
