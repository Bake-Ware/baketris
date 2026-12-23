extends RefCounted
## PIPES: every piece is a run of pipe that couples to what it touches; green goo goes through all of it.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.sheet(14)


static func chunk_mesh(_t: int) -> Mesh:
	return Kit.cyl(0.30, 0.30, 0.55, 10)


static func _dial(root: Node3D, kind: int, at: Vector2, size: Vector2, pr := -5) -> ShaderMaterial:
	var m := Kit.m("pipes_dial", {"kind": kind})
	m.render_priority = pr
	Themes._mesh(root, Themes._quad(size * 1.33), m, Vector3(at.x * 1.33, 10.5 + (at.y - 10.5) * 1.33, -8.0))
	return m


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("040a08"))
	Kit.backdrop(root, "pipes", {}, -12.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var g1 := _dial(root, 0, Vector2(-16.6, 15.6), Vector2(5.4, 5.4))
	var g2 := _dial(root, 0, Vector2(18.3, 19.4), Vector2(3.2, 3.2))
	var g3 := _dial(root, 0, Vector2(-9.6, 1.0), Vector2(3.0, 3.0))
	var tank := _dial(root, 2, Vector2(17.2, 10.6), Vector2(4.4, 8.8))
	var w1 := _dial(root, 1, Vector2(-17.2, 6.4), Vector2(4.6, 4.6), -4)
	var w2 := _dial(root, 1, Vector2(10.6, 1.4), Vector2(3.4, 3.4), -4)
	# leaks: at each a joint that gives, one more for every step of the energy; all of them in OVERDRIVE
	var jets := []
	for d: Array in [[-13.6, 11.0, 0.2, 7.0], [14.2, 4.6, 2.7, 6.0], [-19.8, 3.2, 0.5, 8.0], [20.0, 16.0, 2.9, 8.0], [-12.6, 19.5, -0.4, 6.0], [13.0, 1.2, 0.3, 6.0]]:
		var m := Kit.m("pipes_jet", {"soft": 0.0 if jets.size() % 2 == 0 else 1.0, "col": Color("56f02c") if jets.size() % 2 == 0 else Color("d8ece0")})
		m.render_priority = -3
		var l: float = d[3] * 1.3
		var q := Themes._mesh(root, Themes._quad(Vector2(l, l * 0.6)), m, Vector3(d[0] * 1.3, 10.5 + (d[1] - 10.5) * 1.3, -7.0))
		q.rotation.z = d[2]
		q.position += Vector3(cos(d[2]), sin(d[2]), 0) * l * 0.5
		jets.append([q, m, 0.0])
	Themes._motes(root, 110, {"col": Color("6cff3a"), "col2": Color("c8ffb0"), "size": 0.10, "power": 0.7, "drift": Vector3(0.0, -2.6, 0.0), "sway": 0.1})
	var st := {"p": 0.2, "l": 0.3, "spin": 0.0, "kick": 0.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for k in ["boom_t", "drive"]:
			back.set_shader_parameter(k, World.boom_t if k == "boom_t" else World.drive)
		back.set_shader_parameter("clear_t", World.clear_t)
		var to := clampf(0.10 + heat * 0.26 + 0.05 * beat + 0.10 * World.danger + 0.5 * World.boom, 0.0, 1.10)
		st.p = lerpf(st.p, to, 1.0 - exp(-World.dt * 7.0))
		st.l = lerpf(st.l, clampf(0.12 + 0.75 * World.energy + 0.12 * World.danger, 0.0, 1.0), 1.0 - exp(-World.dt * 2.0))
		g1.set_shader_parameter("v", st.p)
		g1.set_shader_parameter("hot", World.drive)
		g2.set_shader_parameter("v", 0.15 + 0.8 * World.height + 0.02 * sin(time * 9.0))
		g3.set_shader_parameter("v", clampf(st.p * 0.8 + 0.1, 0.0, 1.1))
		tank.set_shader_parameter("v", st.l)
		st.kick = maxf(st.kick - World.dt * 2.0, World.clear * 3.0)
		st.spin += World.dt * (0.25 + st.kick * 5.0)
		w1.set_shader_parameter("spin", st.spin + World.heat_t * 0.3)
		w2.set_shader_parameter("spin", -st.spin * 1.4 - World.heat_t * 0.3)
		for i in jets.size():
			var on := clampf((heat - 0.9 - 0.45 * i) * 2.0, 0.0, 0.75)
			on = maxf(on, maxf(World.drive, Act.blast(2.6) * 1.2))
			jets[i][2] = lerpf(jets[i][2], on, 1.0 - exp(-World.dt * 5.0))
			jets[i][0].visible = jets[i][2] > 0.02
			if jets[i][0].visible:
				jets[i][1].set_shader_parameter("power", jets[i][2]))
	# the well stands between two pipes with flanges
	out.frame_only = [[Vector3(0.30, 20.9, 0.9), Vector3(-5.20, 10.1, -0.1)], [Vector3(0.30, 20.9, 0.9), Vector3(5.20, 10.1, -0.1)], [Vector3(10.7, 0.30, 0.9), Vector3(0, -0.18, -0.1)]]
	out.on_well = []
	var steel := Kit.m("pipes_tube", {"col_": Color("7a5a2c")})
	var flange := Kit.m("pipes_tube", {"col_": Color("9a7434"), "bolts": 1.0})
	for s: int in [-1, 1]:
		out.on_well.append(Kit.put(null, Kit.cyl(0.24, 0.24, 20.4, 16), steel, Vector3(s * 5.36, 10.0, 0.35)))
		for k in 6:
			out.on_well.append(Kit.put(null, Kit.cyl(0.36, 0.36, 0.42, 16), flange, Vector3(s * 5.36, 0.2 + k * 4.02, 0.35)))
	out.on_well.append(Kit.put(null, Kit.cyl(0.24, 0.24, 10.6, 16), steel, Vector3(0, -0.34, 0.35), Vector3(0, 0, PI / 2)))
	out.no_shadow = true
	out.haze = Color("0a1a14")
	out.haze_k = 0.32
	out.dusk = Vector3(0.95, 0.90, 0.80)
	out.hot_col = Vector4(0.45, 1.0, 0.18, 0.9)
	out.well = {"base": Color(0.012, 0.022, 0.018, 0.96), "line": Color("24463a"), "style": 1, "line_w": 0.035}
	out.frame = {"base": Color("1a140a"), "glow": Color("6cff3a"), "metal": 0.6, "rough": 0.4, "lit": 0.10}
	out.vignette = 0.25
