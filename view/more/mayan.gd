extends RefCounted
## MAYAN: carved jade, turquoise and red stone before a stepped pyramid at dawn. A wheel of days turns a notch with every row that goes; a green bird with a tail longer than himself
## watches, and feathers fly up from a clear.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.490, 0.045, 2, 4)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rock(9, Vector3.ONE * 0.36, 0.8, 6)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("6a3820"))
	Kit.backdrop(root, "mayan", {}, -11.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var k := 1.41
	var bird := Kit.m("mayan_bird", {"kind": 0})
	bird.render_priority = -5
	Themes._mesh(root, Themes._quad(Vector2(8.1, 11.7) * k), bird, Vector3(-15.0 * k, 10.5 + (14.6 - 10.5) * k, -10.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	var xfs := []
	var cus := []
	for i in 46:
		xfs.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(1.0, 1.9)), Vector3.ZERO))
		cus.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var fm := Kit.m("mayan_bird", {"kind": 1})
	fm.render_priority = 5
	Themes._multi(root, Themes._quad(Vector2.ONE), fm, xfs, cus)
	var fly := root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D
	fly.custom_aabb = AABB(Vector3(-40, -30, -10), Vector3(80, 60, 20))
	Act.shaken(root, out, BlockMesh.rock(5, Vector3.ONE * 0.36, 0.7, 5), 120, [[Vector3(-13, 14, -7), Vector3(7, 4, 2)], [Vector3(13, 14, -7), Vector3(7, 4, 2)]], {"col": Color("4a3a2c"), "col2": Color("70a078")}, -2.4, 3.6)
	Themes._motes(root, 70, {"col": Color("ffc880"), "col2": Color("a0ffd0"), "size": 0.06, "power": 0.8, "drift": Vector3(0.25, 0.15, 0.0), "sway": 0.6})
	var st := {"n": 0.0, "to": 0, "was": 99.0, "up": 0.0}
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		if World.clear_t < st.was - 0.05:                      # a row: the wheel goes on by one
			st.to += 1
		st.was = World.clear_t
		var slow := floorf(World.time * 0.25) + smoothstep(0.7, 1.0, fposmod(World.time * 0.25, 1.0))
		st.n = lerpf(st.n, float(st.to), 1.0 - exp(-World.dt * 5.0))
		back.set_shader_parameter("notch", (st.n * 2.0 + slow) / 24.0 + World.drive * 0.0)
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("clear_t", World.clear_t)
		back.set_shader_parameter("drive", World.drive)
		back.set_shader_parameter("energy", World.energy)
		st.up = Act.ease_to(st.up, 1.0 if World.clear_t < 1.6 or World.boom_t < 4.0 or World.drive > 0.5 else 0.0, 5.0, 2.5)
		bird.set_shader_parameter("up", smoothstep(0.0, 1.0, st.up))
		fly.visible = World.clear_t < 3.4 and World.clear_n > 0
		if fly.visible:
			fly.position = Vector3(0, World.clear_y, 1.2)
			fm.set_shader_parameter("gone", World.clear_t - 0.30))
	out.frame_parts = Kit.sides(3, 3.6, 7.0, Vector3(0.44, 6.8, 0.9), 5.24)
	out.frame_only = [[Vector3(10.9, 0.44, 0.9), Vector3(0, -0.24, 0)]]
	out.no_shadow = true
	out.grade = Vector4(0.05, 0.98, 0.22, 1.0)
	out.haze = Color("3a2018")
	out.haze_k = 0.08
	out.dusk = Vector3(1.05, 0.88, 0.74)
	out.well = {"base": Color(0.016, 0.030, 0.026, 0.96), "line": Color("2a5a4a"), "style": 1, "line_w": 0.03}
	out.frame = {"base": Color("3a6a58"), "glow": Color("70f0c0"), "metal": 0.0, "rough": 0.7, "lit": 0.22}
	out.vignette = 0.22
