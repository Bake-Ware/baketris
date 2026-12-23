extends RefCounted
## SNOW GLOBE: the well stands in one: little glazed houses with snow on them, a town, penguins on a pond, a snowman, a cable car, glass that bends it all.
## Every clear shakes it.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.490, 0.055, 2, 1)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rock(3, Vector3.ONE * 0.34, 0.25, 6)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("0a0c1a"))
	Kit.backdrop(root, "globe", {}, -12.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var rng := RandomNumberGenerator.new()
	rng.seed = 82
	var xfs := []
	var cus := []
	for i in 620:
		xfs.append(Transform3D())
		cus.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var snow := Kit.m("globe_snow")
	snow.render_priority = -4
	Themes._multi(root, Themes._quad(Vector2(2, 2)), snow, xfs, cus)
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-60, -30, -40), Vector3(120, 80, 60))
	var st := {"spin": 0.0, "v": 0.0, "storm": 0.0, "shake": 0.0, "was": 99.0}
	out.tick.append(func(_time: float, heat: float, _beat: float) -> void:
		if World.clear_t < st.was:                          # shaken: the more rows, the harder
			var n := maxi(World.clear_n, 1)
			st.v = minf(st.v + 0.9 + 0.75 * n, 5.5)
			st.shake = clampf(0.22 * n, 0.25, 1.0)
			st.storm = minf(st.storm + 0.20 + 0.16 * n, 1.0)
		st.was = World.clear_t
		var least := 0.05 + 0.10 * heat + 1.6 * World.drive
		st.v = maxf(least, st.v * exp(-World.dt * 0.55))
		st.spin += st.v * World.dt
		st.shake *= exp(-World.dt * 2.2)
		st.storm = maxf(0.75 * World.drive, st.storm * exp(-World.dt * 0.28))
		snow.set_shader_parameter("spin", st.spin)
		snow.set_shader_parameter("storm", st.storm)
		back.set_shader_parameter("shake", st.shake if st.shake > 0.004 else 0.0)
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("drive", World.drive))
	out.frame_parts = Kit.sides(1, 10.0, 1.0, Vector3(0.34, 21.0, 0.8), 5.20)
	out.frame_only = [[Vector3(10.8, 0.34, 0.8), Vector3(0, -0.19, 0)]]
	out.no_shadow = true
	out.haze = Color("1a2440")
	out.haze_k = 0.12
	out.grade = Vector4(0.05, 0.95, 0.26, 1.0)
	out.dusk = Vector3(0.90, 0.90, 1.05)
	out.hot_col = Vector4(1.0, 0.66, 0.36, 0.8)
	out.well = {"base": Color(0.020, 0.030, 0.062, 0.95), "line": Color("3a5484"), "style": 1, "line_w": 0.03}
	out.frame = {"base": Color("6a4a2a"), "glow": Color("ffd890"), "metal": 0.3, "rough": 0.3, "lit": 0.12}
	out.vignette = 0.10
