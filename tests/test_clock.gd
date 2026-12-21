extends SceneTree
## Nothing in the scenery may race when the energy changes. No shader and no tick multiplies its clock by a
## live value (ClockLint); no shader reads TIME, which rolls over in the middle of a game; and every
## theme's own moving parts, their clock half an hour old, go no faster while the energy steps 0 1 2 3 0
## than they do at steady energies (tests/clock_look.gd does the same for the pictures; it needs a GPU).
##   godot --headless --path . -s tests/test_clock.gd [-- --theme=N]

func files(dir: String, ends: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for f in DirAccess.get_files_at(dir):
		if "." + f.get_extension() in ends:
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(files(dir.path_join(d), ends))
	return out


func _initialize() -> void:
	lint()
	shared()
	await ticks()
	quit(TestLib.done("clock"))


## Three themes put together at once that want the same shader all get it (1.8.1 told only one of them, and
## the game stood still for good when the others' turn came).
func shared() -> void:
	Themes.shaders.erase("dust")
	var got := [null, null, null]
	var ids := []
	for i in 3:
		ids.append(WorkerThreadPool.add_task(func() -> void: got[i] = Themes.shader("dust")))
	OS.delay_msec(30)
	var until := Time.get_ticks_msec() + 3000
	var in_ := func() -> int: return ids.filter(func(k: int) -> bool: return WorkerThreadPool.is_task_completed(k)).size()
	while in_.call() < 3 and Time.get_ticks_msec() < until:
		var ask := Themes.next_asked()
		if ask != "":
			Themes.give(ask)
		OS.delay_msec(1)
	TestLib.eq(in_.call(), 3, "three that want one shader all get it")
	Themes.giving_up = true                                  # (whoever still waits is let go)
	for k: int in ids:
		WorkerThreadPool.wait_for_task_completion(k)
	Themes.giving_up = false


func lint() -> void:
	var bad := func(s: String, shader := true) -> int: return ClockLint.check(s, shader).size()
	TestLib.eq(bad.call("float T = TIME * (0.6 + 0.4 * heat);"), 1, "the lint sees a speed that follows heat")
	TestLib.eq(bad.call("float k = 1.0 + beat; float a = sin(3.0 + clock * 0.2 * k);"), 1, "and through a name")
	TestLib.eq(bad.call("float T = clock * 0.5; x += T * mood.x;"), 1, "and through the clock's")
	TestLib.eq(bad.call("float T = floor((clock + 2.0) * (6.0 + heat * 6.0)) / 6.0;"), 1, "and in brackets")
	TestLib.eq(bad.call("\tn.rotation.y = time * (1.2 + World.danger) + i", false), 1, "and in a tick")
	TestLib.eq(bad.call("float a = sin(clock * 2.0 + heat_t) * (1.0 + heat);"), 0, "an amount may follow it")
	TestLib.eq(bad.call("float T = clock * 0.6 + heat_t * 0.4; vec2 p = vec2(T, heat);"), 0, "and heat_t is how a speed does")
	for f in files("res://view", [".gdshader", ".gdshaderinc", ".gd"]) + files("res://ui", [".gdshader", ".gd"]):
		var s := FileAccess.get_file_as_string(f)
		var sh := not f.ends_with(".gd")
		for q: Array in ClockLint.check(s, sh):
			TestLib.ok(false, "%s:%d: a clock times a live value: %s" % [f, q[0], q[1]])
		if sh:
			TestLib.ok(RegEx.create_from_string("(?m)^(?!\\s*//)[^\\n/]*\\bTIME\\b").search(s) == null, f + " reads clock, not TIME")


## Where a theme's parts are.
func pose(n: Node, out: Array) -> void:
	for c in n.get_children():
		if c is Node3D:
			out.append((c as Node3D).transform)
		pose(c, out)


func ticks() -> void:
	var only := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--theme="):
			only = int(a.trim_prefix("--theme="))
	for t in Themes.COUNT if "COUNT" in Themes else Themes.NAMES.size():
		if only >= 0 and t != only:
			continue
		var holder := Node3D.new()
		root.add_child(holder)
		var data := Themes.build(t, holder)
		var most := {}
		for kind: String in ["steady", "steps"]:
			most[kind] = PackedFloat32Array()
			var time := 1800.0
			World.heat_t = 2000.0
			var heat := 0.0
			var last: Array = []
			var before := PackedFloat32Array()
			before.resize(4000)
			for k in 60 * 10:
				var want := float([0, 1, 2, 3, 0][k / 120])
				heat = want if kind == "steady" else lerpf(heat, want, 1.0 - exp(-4.0 / 60.0))
				time += 1.0 / 60.0
				World.heat_t += heat / 60.0
				for f: Callable in data.tick:
					f.call(time, heat, 0.0)
				var now: Array = []
				pose(holder, now)
				if last.size() == now.size() and (kind == "steps" or k % 120 > 1):
					if most[kind].is_empty():
						most[kind].resize(now.size())
					for j in now.size():
						var a: Transform3D = last[j]
						var b: Transform3D = now[j]
						if a != b:
							var d := a.origin.distance_to(b.origin) + (a.basis.x - b.basis.x).length() + (a.basis.y - b.basis.y).length()
							most[kind][j] = maxf(most[kind][j], minf(d, before[j]))     # (one frame alone is a thing starting its way again)
							before[j] = d
						else:
							before[j] = 0.0
				last = now
			await process_frame
		var worst := 0.0
		for j in most.steps.size():
			worst = maxf(worst, most.steps[j] - most.steady[j] * 1.6)
		TestLib.ok(worst < 0.4, "%s: a part jumps %.2f further in a frame while the energy changes" % [Themes.NAMES[t], worst])
		holder.free()
