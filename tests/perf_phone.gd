extends SceneTree
## A phone's GPU time per theme (run it at a phone's size, upright: RES=1080x2400): FULL, LIGHT
## with the pass, and LIGHT with no pass (what the pass costs). At OVERDRIVE with half a well.
##   godot --path . --disable-vsync -s tests/perf_phone.gd -- --fresh --nofocus [themes]

func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await process_frame
	main.settings.path = "user://perf.json"
	main.settings.song = Settings.MUSIC_OFF
	var vps := [root.get_viewport_rid(), main.view.vp.get_viewport_rid()]
	for v in vps:
		RenderingServer.viewport_set_measure_render_time(v, true)
	var a := OS.get_cmdline_user_args()
	var only: Array = Array(a[2].split(",")).map(func(s: String) -> int: return int(s)) if a.size() > 2 else range(Themes.COUNT)
	var v: BoardView = main.view
	print("theme            FULL   LIGHT   LIGHT no pass  (pass alone)   FULL 70%   LIGHT 70%   (ms, render scale 100% unless said)")
	for t: int in only:
		main.settings.theme = t
		main.set_theme_now(t)
		main.start_game(Rules.ZEN)
		main.ready_t = 0
		v.menu_k = 0.0
		v.menu_to = 0.0
		for i in 100:
			main.ses.game.grid[i] = 0 if i % 10 == 9 else 1 + (i * 3) % 7
		var res := []
		for mode in 5:
			v.set_graphics(0.7 if mode >= 3 else 1.0, mode in [1, 2, 4])
			v.light_passes = [t] if mode == 2 or (mode == 4 and BoardView.LIGHT_PASSES.has(Themes.NAMES[t])) else []
			v.screen.material = v._pass()
			var g := []
			for k in 200:
				main.ses.energy.e = 1.0
				main.ses.energy.full = true
				main.ses.game.grav_acc = 0.0
				await process_frame
				if k >= 80 and v.theme == t and not v.morphing():
					g.append(RenderingServer.viewport_get_measured_render_time_gpu(vps[0]) + RenderingServer.viewport_get_measured_render_time_gpu(vps[1]))
			g.sort()
			res.append(g[g.size() / 2] if g else -1.0)
		print("%-16s %5.2f  %5.2f   %5.2f          %5.2f          %5.2f      %5.2f" % [Themes.NAMES[t], res[0], res[1], res[2], res[1] - res[2], res[3], res[4]])
	quit()
