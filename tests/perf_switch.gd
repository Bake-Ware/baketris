extends SceneTree
## Frame times round theme switches in play, at OVERDRIVE on a full-ish board (needs a display).
##   godot --path . [--disable-vsync] -s tests/perf_switch.gd -- --fresh --nofocus [SHOTDIR]

var main: Node

func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	var worst_boot := 0.0
	while main.state == main.BOOT:
		var a := Time.get_ticks_usec()
		await process_frame
		worst_boot = maxf(worst_boot, (Time.get_ticks_usec() - a) / 1000.0)
	print("boot to menu: %d ms, longest frame %.0f ms" % [Time.get_ticks_msec() - t0, worst_boot])
	main.settings.path = "user://perf.json"
	var args := OS.get_cmdline_user_args()
	main.settings.song = 4
	main.start_game(Rules.ZEN)
	main.ready_t = 0
	main.view.menu_k = 0.0
	for k in 30:
		await process_frame
	var g: Rules = main.ses.game
	for i in 120:
		g.grid[i] = 0 if i % 10 == 9 else 1 + (i * 3) % 7
	var all := []
	var frozen := []
	var at := []
	for lap in 2:
		for t in Themes.COUNT:
			main.ses.energy.e = 1.0
			main.ses.energy.full = true
			g.py = 20
			if not args.has("control"):
				main.next_theme = (main.theme_now + 1) % Themes.COUNT if lap == 0 else (main.theme_now + 5) % Themes.COUNT
			var worst := 0.0
			main.ses.hitstop = 0.0
			var t1 := Time.get_ticks_msec()
			var n := 0
			while Time.get_ticks_msec() - t1 < 1500 or main.next_theme >= 0:
				main.ses.energy.e = 1.0
				main.ses.energy.full = true
				g.grav_acc = 0.0
				if n % 50 == 20:
					main.ses.hitstop = 75.0             # a clear now and then, as in play: the loader's moments
				var a := Time.get_ticks_usec()
				await process_frame
				var d := (Time.get_ticks_usec() - a) / 1000.0
				if main.ses.hitstop > 0.0:
					frozen.append(d)
				else:
					all.append(d)
				worst = maxf(worst, d)
				if d > 22.0 and main.ses.hitstop <= 0.0:
					print("  %.1f ms: %d ms after the change to %s (style %d, crossing %.2f, loading %s)" % [d, Time.get_ticks_msec() - t1, Themes.NAMES[main.theme_now], main.audio.style, main.audio.xf, main.audio.asked])
				n += 1
				if args.size() > 2 and lap == 0 and t in [5, 6, 11] and n in [9, 20]:
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png("%s/sw_%d_%d.png" % [args[2], t, n])
			at.append(snappedf(worst, 0.1))
	var late := 0
	var s := 0.0
	for d: float in all:
		late += int(d > 20.0)
		s += d
	all.sort()
	print("%d switches, %d frames: avg %.2f ms, p99 %.2f, max %.2f, over 20 ms: %d, style now %d" % [Themes.COUNT * 2, all.size(), s / all.size(), all[int(all.size() * 0.99)], all[-1], late, main.audio.style])
	frozen.sort()
	print("frames inside a hitstop: %d, longest %.1f" % [frozen.size(), frozen[-1] if frozen else 0.0])
	print("longest frame in the 2.3 s after each: ", at)
	quit()
