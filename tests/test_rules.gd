extends SceneTree
## The GDScript rules against Game.java's own traces (fixtures/baketris_trace.json.gz):
## every script replayed, the whole state compared after every command.
##   godot --headless --path . -s tests/test_rules.gd

class Rec:
	var events := []
	func on_move() -> void: events.append("move")
	func on_rotate() -> void: events.append("rotate")
	func on_hold() -> void: events.append("hold")
	func on_hard_drop(t, rot, x, f, to) -> void: events.append(["hard", t, rot, x, f, to])
	func on_lock(cleared, rows, spin, b2b, combo, pc, hard) -> void:
		events.append(["lock", cleared, Array(rows), spin, b2b, combo, pc, hard])
	func on_end(win) -> void: events.append(["end", win])
	func on_smash(_t, _r, _x, _f, _to, hit) -> void: events.append(["smash", hit.size()])
	func on_topout() -> void: events.append("topout")

func run_cmd(g: Rules, rec: Rec, line: String) -> Variant:
	var p := line.split(" ")
	rec.events = []
	match p[0]:
		"reset":
			g.reset(int(p[1]), int(p[2]))
			g.next_piece()
		"L": return g.shift(-1)
		"R": return g.shift(1)
		"cw": return g.rotate(1)
		"ccw": return g.rotate(-1)
		"180": return g.rotate(2)
		"soft": return g.soft_step()
		"hard": g.hard_drop()
		"hold": g.do_hold()
		"u": g.update(p[1].to_float(), p[2] == "1", int(p[3]))
		"set": g.grid[int(p[1]) * Rules.W + int(p[2])] = int(p[3])
		"clear": g.grid.fill(0)
		"put":
			g.cur = int(p[1]); g.rot = int(p[2]); g.px = int(p[3]); g.py = int(p[4])
			g.last_rotate = false; g.last_kick = -1; g.lock_timer = 0.0; g.resets = 0; g.lowest_y = g.py
		_: TestLib.ok(false, "unknown command " + line)
	return null

func state(g: Rules, rec: Rec, ret: Variant) -> Dictionary:
	var s := ""
	for i in 240:
		s += str(g.grid[i])
	return {"ret": ret, "cur": g.cur, "rot": g.rot, "px": g.px, "py": g.py, "hold": g.hold, "holdUsed": g.hold_used,
		"queue": g.queue, "score": g.score, "lines": g.lines, "level": g.level, "combo": g.combo, "b2b": g.b2b,
		"pieces": g.pieces, "over": g.over, "won": g.won, "lastKick": g.last_kick, "resets": g.resets,
		"lockTimer": g.lock_timer, "timeMs": g.time_ms, "grid": s, "events": rec.events}

func same(a: Variant, b: Variant) -> bool:
	if a is Array and b is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not same(a[i], b[i]):
				return false
		return true
	if (a is int or a is float) and (b is int or b is float):
		return absf(float(a) - float(b)) <= 1e-9 * maxf(1.0, absf(float(b)))
	return typeof(a) == typeof(b) and a == b

func _init() -> void:
	var raw := FileAccess.get_file_as_bytes("res://tests/fixtures/baketris_trace.json.gz")
	var fx: Dictionary = JSON.parse_string(raw.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	var g := Rules.new()
	var grav := []
	for lv in range(1, 23):
		g.level = lv
		grav.append(g.gravity_ms())
	TestLib.ok(same(grav, fx["grav"]["states"][0]["grav"]), "gravity table")
	var n := 0
	for name: String in fx:
		if name == "grav":
			continue
		g = Rules.new()
		var rec := Rec.new()
		g.listener = rec
		var cmds: Array = fx[name]["commands"]
		for i in cmds.size():
			var ret: Variant = run_cmd(g, rec, cmds[i])
			var got := state(g, rec, ret)
			var want: Dictionary = fx[name]["states"][i]
			n += 1
			var bad := []
			for k: String in want:
				if not same(got.get(k), want[k]):
					bad.append("%s got %s want %s" % [k, got.get(k), want[k]])
			if bad:
				TestLib.ok(false, "%s, command %d (%s): %s" % [name, i, cmds[i], bad])
				break
	TestLib.ok(n > 10000, "commands replayed")
	print("commands compared: ", n, " in ", fx.size() - 1, " scripts")
	quit(TestLib.done("rules"))
