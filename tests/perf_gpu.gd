extends SceneTree
## GPU time of every theme standing at OVERDRIVE with half a well of blocks, passes and all (needs a display).
##   godot --path . --disable-vsync -s tests/perf_gpu.gd -- --fresh --nofocus
func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await process_frame
	main.settings.path = "user://perf.json"
	var vps := [root.get_viewport_rid(), main.view.vp.get_viewport_rid()]
	for v in vps:
		RenderingServer.viewport_set_measure_render_time(v, true)
	var out := []
	for t in Themes.COUNT:
		main.settings.theme = t
		main.set_theme_now(t)
		main.start_game(Rules.ZEN)
		main.ready_t = 0
		main.view.menu_k = 0.0
		main.view.menu_to = 0.0
		for i in 100:
			main.ses.game.grid[i] = 0 if i % 10 == 9 else 1 + (i * 3) % 7
		var g := []
		for k in 420:
			main.ses.energy.e = 1.0
			main.ses.energy.full = true
			main.ses.game.grav_acc = 0.0
			await process_frame
			if k >= 160 and main.view.theme == t and not main.view.morphing():
				g.append(RenderingServer.viewport_get_measured_render_time_gpu(vps[0]) + RenderingServer.viewport_get_measured_render_time_gpu(vps[1]))
		g.sort()
		out.append([g[g.size() / 2], g[int(g.size() * 0.95)], Themes.NAMES[t]])
	out.sort()
	out.reverse()
	for o in out:
		print("%-16s median %.2f  p95 %.2f  x6: %.1f" % [o[2], o[0], o[1], o[0] * 6])
	quit()
