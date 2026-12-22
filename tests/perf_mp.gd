extends SceneTree
## Frame times at a table, the worst case: every well full and blasting at once (each throw
## hitting its neighbours), CPUs playing between. Per theme, per number of players.
##   godot --path . --disable-vsync -s tests/perf_mp.gd -- --fresh --nofocus THEMES PLAYERS
## (THEMES and PLAYERS comma lists; needs a display.)

var main: Node

func stat(a: Array) -> String:
	a.sort()
	var s := 0.0
	for v: float in a:
		s += v
	return "med %.2f avg %.2f p99 %.2f max %.2f" % [a[a.size() / 2], s / a.size(), a[int(a.size() * 0.99)], a[-1]]

## What the main thread has spent running and waiting for a core, ms (Linux): on a busy machine the
## frames' times are mostly the others'; less the waiting they can still be compared.
func sched() -> Vector2:
	var f := FileAccess.open("/proc/self/schedstat", FileAccess.READ)
	if f == null:
		return Vector2.ZERO
	var w := f.get_line().split(" ")
	return Vector2(int(w[0]) / 1000000.0, int(w[1]) / 1000000.0)


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	main.settings.path = "user://perf.json"
	main.settings.song = Settings.MUSIC_OFF
	main.settings.theme_cycle = ThemeCycle.OFF             # (the same theme all through)
	for k in 30:
		await process_frame
	var vp := root.get_viewport_rid()
	var v3: RID = main.view.vp.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	RenderingServer.viewport_set_measure_render_time(v3, true)
	var a := OS.get_cmdline_user_args()
	var themes: Array = Array(a[2].split(",")).map(func(s: String) -> int: return int(s)) if a.size() > 2 else [0]
	var counts: Array = Array(a[3].split(",")).map(func(s: String) -> int: return int(s)) if a.size() > 3 else [2, 4, 8]
	var blasters: int = int(a[4]) if a.size() > 4 else 99           # how many wells blast at once (the rest are hit)
	var m: Multi = main.multi

	for t: int in themes:
		main.settings.theme = t
		main.set_theme_now(t)
		for n: int in counts:
			for warm in 2:
				m.leave()
				m.slots = []
				for i in n:
					m.slots.append({"kind": Multi.CPU, "device": -1, "cpu": Cpu.BRUTAL, "level": 10})
				main.start_multi(Multi.M_VERSUS)
				m.ready_t = 0
				main.view.menu_k = 0.0
				for k in 20:
					await process_frame
				var gpu := []
				var cpu := []
				var proc := []
				var phys := []
				var delta := []
				var ran := []
				var alone := []
				var bodies := 0
				var d0 := TableDraw.us
				var b0 := TableBlast.us
				var frames := 0
				var worst := []
				for lap in 3:
					for s in m.seats:
						var g := s.game
						g.grid.fill(0)
						for r in 16:
							for c in 10:
								if c != 9 or r > 3:
									g.grid[r * 10 + c] = 1 + (r * 3 + c + s.index) % 7
						for r in range(0, 16):
							g.grid[r * 10 + 9] = 0
						s.energy.e = 1.0
						s.energy.full = true
						if s.index * mini(blasters, n) / n != (s.index + 1) * mini(blasters, n) / n or blasters >= n:
							pass
						else:
							continue
						s.hold_piece()
						m.table.blast_from(s, Blast.BAKETRIS, Vector2(0, 1.5), PackedInt32Array(), 1, range(40).map(func(i: int) -> int: return 1 + i % 7))
					var t0 := Time.get_ticks_msec()
					var fixed := OS.get_cmdline_args().has("--fixed-fps")          # (then two versions do the same work)
					var fr := 0
					while fr < 156 if fixed else Time.get_ticks_msec() - t0 < 2600:
						fr += 1
						var b := Time.get_ticks_usec()
						var c0 := sched()
						await process_frame
						bodies = maxi(bodies, m.table.blast.flying)
						frames += 1
						delta.append((Time.get_ticks_usec() - b) / 1000.0)
						var c1 := sched()
						ran.append(c1.x - c0.x)
						alone.append(maxf(delta[-1] - (c1.y - c0.y), 0.0))
						worst.append([delta[-1], Time.get_ticks_msec() - t0, lap, m.table.blast.flying])
						gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp) + RenderingServer.viewport_get_measured_render_time_gpu(v3))
						cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.viewport_get_measured_render_time_cpu(v3))
						proc.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000)
						phys.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000)
				if warm == 1:
					print("%s, %d players, %d blasting at once (%d bodies in the air at most):" % [Themes.NAMES[t], n, mini(blasters, n), bodies])
					print("   gpu ms ", stat(gpu))
					print("   render cpu ms ", stat(cpu))
					print("   process ms ", stat(proc))
					print("   physics ms ", stat(phys))
					print("   frame ms ", stat(delta))
					print("   main thread ran ms ", stat(ran))
					print("   frame less waiting for a core ms ", stat(alone))
					worst.sort()
					worst.reverse()
					print("   worst [ms, ms into the throw, lap, in the air]: ", worst.slice(0, 6))
					print("   of it: drawing the wells %.2f ms, the throw's tick %.2f ms a frame" % [(TableDraw.us - d0) / 1000.0 / frames, (TableBlast.us - b0) / 1000.0 / frames])
	quit()
