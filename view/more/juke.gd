extends RefCounted
## JUKEBOX: chrome mouldings with something lit in each; a diner late in the evening, its box of bubbles and records, salt and pepper who dance; clears are singles that spin off.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.488, 0.42, 3, 6)


static func chunk_mesh(_t: int) -> Mesh:
	return Kit.cyl(0.42, 0.42, 0.05, 22)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("12060c"))
	Kit.backdrop(root, "juke", {}, -10.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var k := 1.35
	var put := func(m: ShaderMaterial, x: float, y: float, w: float, h: float, z: float, pr: int) -> MeshInstance3D:
		m.render_priority = pr
		return Themes._mesh(root, Themes._quad(Vector2(w, h) * k), m, Vector3(x * k, 10.5 + (y + h * 0.5 - 10.5) * k, z))
	var box := Kit.m("juke_box")
	put.call(box, -14.75, -0.3, 9.6, 15.6, -8.6, -6)
	var salt := Kit.m("juke_prop", {"kind": 1, "tint": Color("ff4a6a")})
	var pepper := Kit.m("juke_prop", {"kind": 2, "tint": Color("ffd040")})
	put.call(salt, 15.3, 5.9, 1.9, 1.9, -8.5, -5)
	put.call(pepper, 16.8, 5.9, 1.9, 1.9, -8.5, -5)
	put.call(Kit.m("juke_prop", {"kind": 0, "tint": Color("ff8ab0")}), 13.3, 5.9, 3.4, 3.4, -8.5, -5)
	put.call(Kit.m("juke_prop", {"kind": 0, "tint": Color("7a4a2c")}), 18.2, 5.9, 3.1, 3.1, -8.5, -5)
	put.call(Kit.m("juke_prop", {"kind": 3, "tint": Color("d02040")}), 9.6, 5.9, 4.4, 4.4, -8.5, -5)
	Act.shaken(root, out, Kit.cyl(0.55, 0.55, 0.05, 24), 70, [[Vector3(-14.6, 13, -7), Vector3(5, 5, 1)], [Vector3(0, 24, -7), Vector3(18, 2, 1)]], {"col": Color("0c0a10"), "col2": Color("e0305a")}, -2.4, 3.6)
	Themes._motes(root, 60, {"col": Color("ffb0c8"), "col2": Color("9af0ff"), "size": 0.07, "power": 0.5, "drift": Vector3(0.1, 0.35, 0.0), "sway": 0.4})
	var st := {"f": 0.0, "n": 1.0, "b": 0.0, "go": false}
	out.tick.append(func(_t2: float, heat: float, beat: float) -> void:
		for m: ShaderMaterial in [back, box]:
			m.set_shader_parameter("boom_t", World.boom_t)
			m.set_shader_parameter("drive", World.drive)
		# a clear changes the record
		if World.clear_t < 0.1 and not st.go:
			st.go = true
			st.f = 0.0
		if st.go:
			st.f += World.dt / 1.1
			if st.f >= 1.0:
				st.go = false
				st.f = 0.0
		box.set_shader_parameter("flip", st.f)
		# salt and pepper: a hop to every beat, one this way, one that way; higher the more there is going on
		if beat > st.b + 0.3:
			st.n = -1.0 if st.n > 0.0 else 1.0
		st.b = beat
		var a: float = st.n * sin(clampf(1.0 - beat, 0.0, 1.0) * PI)
		var up := 0.25 + 0.25 * minf(heat, 2.0) + 0.8 * Act.blast(1.5)
		salt.set_shader_parameter("hop", a * up)
		pepper.set_shader_parameter("hop", -a * up))
	out.frame_parts = Kit.sides(1, 10.0, 1.0, Vector3(0.34, 21.0, 0.8), 5.20)
	out.frame_only = [[Vector3(10.8, 0.34, 0.8), Vector3(0, -0.19, 0)]]
	out.no_shadow = true
	out.haze = Color("1a0810")
	out.haze_k = 0.20
	out.grade = Vector4(0.06, 0.94, 0.34, 1.0)
	out.dusk = Vector3(1.0, 0.82, 0.90)
	out.well = {"base": Color(0.030, 0.012, 0.026, 0.96), "line": Color("5a2038"), "style": 1, "line_w": 0.035}
	out.frame = {"base": Color("8890a4"), "glow": Color("ff4a7a"), "metal": 0.5, "rough": 0.2, "lit": 0.10}
	out.vignette = 0.22
