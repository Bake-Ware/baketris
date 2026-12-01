extends SceneTree
## Frame times with a full board exploding at OVERDRIVE, per theme (needs a display).
##   godot --path . --disable-vsync -s tests/perf.gd -- --fresh --nofocus

var main: Node

func stat(a: Array) -> String:
	a.sort()
	var s := 0.0
	for v: float in a:
		s += v
	return "avg %.2f p99 %.2f max %.2f" % [s / a.size(), a[int(a.size() * 0.99)], a[-1]]

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	main.settings.path = "user://perf.json"
	for k in 30:
		await process_frame
	var vp := root.get_viewport_rid()
	var v3: RID = main.view.vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	RenderingServer.viewport_set_measure_render_time(v3, true)
	var only: Array = Array(OS.get_cmdline_user_args()[2].split(",")) if OS.get_cmdline_user_args().size() > 2 else []
	for t in Themes.COUNT:
		if only and not str(t) in only:
			continue
		main.settings.theme = t
		main.set_theme_now(t)
		for warm in 2:                                     # the first run warms the pipelines
			main.start_game(Rules.BAKETRIS)
			main.ready_t = 0
			main.view.menu_k = 0.0
			for k in 4:
				await process_frame
			var gpu := []
			var cpu := []
			var proc := []
			var phys := []
			var delta := []
			var spikes := []
			for lap in 3:
				var g: Rules = main.ses.game
				g.grid.fill(0)
				for r in 20:
					for c in 10:
						if c != 9 or r > 3:
							g.grid[r * 10 + c] = 1 + (r * 3 + c) % 7
				for r in range(17, 21):
					for c in range(6, 10):
						g.grid[r * 10 + c] = 0
				for r in range(0, 20):
					g.grid[r * 10 + 9] = 0
				g.cur = -1
				main.ses.energy.e = 1.0
				main.ses.energy.full = true
				main.ses.chain = Session.CHAIN_MAX - 1           # the last blast of a full cascade
				main.ses.pending = {"kind": Blast.BAKETRIS, "centre": Vector2(0, 1.5), "fixed": PackedInt32Array()}
				main.ses.hitstop = 0.0
				main.ses.stash = []
				var t0 := Time.get_ticks_msec()
				while Time.get_ticks_msec() - t0 < 1900:
					var a := Time.get_ticks_usec()
					await process_frame
					delta.append((Time.get_ticks_usec() - a) / 1000.0)
					spikes.append([delta[-1], Time.get_ticks_msec() - t0, lap, main.ses.blast.used, Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)])
					gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp) + RenderingServer.viewport_get_measured_render_time_gpu(v3))
					cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.viewport_get_measured_render_time_cpu(v3))
					proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000)
					phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000)
			if warm == 1:
				var late := 0
				for v: float in delta:
					late += int(v > 20.0)
				print("   frames over 20 ms: %d of %d" % [late, delta.size()])
				spikes.sort()
				spikes.reverse()
				print("   worst [ms, at ms of the lap, lap, bodies, pipelines]: ", spikes.slice(0, 6))
				print("%-10s gpu ms: %s | render cpu: %s | script: %s | physics: %s | frame: %s (n %d, draws %d, tris %d)" % [Themes.NAMES[t], stat(gpu), stat(cpu), stat(proc), stat(phys), stat(delta), delta.size(),
					Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	quit()
