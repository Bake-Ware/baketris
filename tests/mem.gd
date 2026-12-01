extends SceneTree
## Memory and start time (needs a display):  godot --path . -s tests/mem.gd -- --fresh --nofocus
func rss() -> int:
	var f := FileAccess.open("/proc/self/status", FileAccess.READ)
	while not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("VmRSS"):
			return int(l.split(":")[1].strip_edges().split(" ")[0]) / 1024
	return 0
func say(w: String) -> void:
	print("%s: RSS %d MB, static %d MB, video %d MB, nodes %d" % [w, rss(), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await process_frame
	print("ready after %d ms (%d from the start of the process)" % [Time.get_ticks_msec() - t0, Time.get_ticks_msec()])
	for k in 30: await process_frame
	say("menu")
	main.settings.path = "user://mem.json"
	main.start_game(4)
	main.ready_t = 0
	for k in 120: await process_frame
	say("in play")
	for t in 12:
		main.next_theme = (main.theme_now + 1) % Themes.COUNT
		main.upcoming = -1
		while main.next_theme >= 0:
			main.ses.hitstop = maxf(main.ses.hitstop, 30.0)          # (a frozen moment: where the loader works)
			await process_frame
		for k in 60: await process_frame
	say("after 12 theme changes")
	quit()
