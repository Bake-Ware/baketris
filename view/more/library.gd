extends RefCounted
## LIBRARY: pieces are old books bound to measure; shelves up to the ceiling, a ladder that rolls after the piece, a green lamp, an owl who minds the silence. In OVERDRIVE the books fly.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.490, 0.045, 2, 3)


static func chunk_mesh(_t: int) -> Mesh:
	return Kit.box(0.42, 0.56, 0.05)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("0c0603"))
	Kit.backdrop(root, "library", {}, -10.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var k := 1.35
	var owl := Kit.m("library_owl", {"kind": 0})
	var lamp := Kit.m("library_owl", {"kind": 1})
	for d: Array in [[owl, 14.5, 8.0], [lamp, -14.7, 8.2]]:
		(d[0] as ShaderMaterial).render_priority = -5
		Themes._mesh(root, Themes._quad(Vector2(1.0, 1.25) * d[2] * k), d[0], Vector3(d[1] * k, 10.5 + (-1.1 + 0.625 * d[2] - 10.5) * k, -8.6))
	# books that fly
	var pl := PlaneMesh.new()
	pl.size = Vector2(2, 1)
	pl.subdivide_width = 1
	pl.orientation = PlaneMesh.FACE_Z
	var rng := RandomNumberGenerator.new()
	rng.seed = 80
	var xfs := []
	var cus := []
	for i in 22:
		xfs.append(Transform3D())
		cus.append(Color(rng.randf(), (i + 0.5) / 22.0, rng.randf(), rng.randf()))
	var fm := Kit.m("library_fly")
	Themes._multi(root, pl, fm, xfs, cus)
	var fly := root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D
	fly.custom_aabb = AABB(Vector3(-60, -30, -40), Vector3(120, 80, 60))
	fly.visible = false
	Act.shaken(root, out, Kit.box(0.75, 1.0, 0.22), 70, [[Vector3(-15, 14, -6), Vector3(6, 7, 1)], [Vector3(15, 14, -6), Vector3(6, 7, 1)]], {"col": Color("6a1c18"), "col2": Color("d8b070")}, -2.4, 3.6)
	Themes._motes(root, 110, {"col": Color("ffd890"), "col2": Color("fff4d8"), "size": 0.055, "power": 0.6, "drift": Vector3(0.12, 0.10, 0.0), "sway": 0.5})
	var st := {"shh": 0.0, "on": 0.0, "lad": 0.0, "fly": 0.0}
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("drive", World.drive)
		# the ladder is pushed after the piece, slowly
		st.lad = lerpf(st.lad, clampf(World.piece_x / 5.0, -1.0, 1.0), 1.0 - exp(-World.dt * 0.9))
		back.set_shader_parameter("ladder", st.lad)
		# a loud clear (two rows or more), a blast: shh!
		if (World.clear_t < 0.1 and World.clear_n >= 2) or World.boom_t < 0.1:
			st.on = 1.9
		st.on = maxf(0.0, st.on - World.dt)
		st.shh = Act.ease_to(st.shh, 1.0 if st.on > 0.0 else 0.0, 4.5, 2.2)
		owl.set_shader_parameter("shh", st.shh)
		owl.set_shader_parameter("boom_t", World.boom_t)
		lamp.set_shader_parameter("boom_t", World.boom_t)
		st.fly = Act.ease_to(st.fly, World.drive, 0.9, 0.8)
		fly.visible = st.fly > 0.01
		if fly.visible:
			fm.set_shader_parameter("up", st.fly * 1.3))
	out.frame_parts = Kit.sides(1, 10.0, 1.0, Vector3(0.40, 21.0, 0.9), 5.22)
	out.frame_only = [[Vector3(10.9, 0.40, 0.9), Vector3(0, -0.22, 0)]]
	out.no_shadow = true
	out.haze = Color("180c04")
	out.haze_k = 0.15
	out.grade = Vector4(0.06, 0.94, 0.30, 1.0)
	out.dusk = Vector3(1.0, 0.86, 0.72)
	out.well = {"base": Color(0.030, 0.017, 0.010, 0.96), "line": Color("5a3a1c"), "style": 1, "line_w": 0.03}
	out.frame = {"base": Color("4a2410"), "glow": Color("f0c060"), "metal": 0.0, "rough": 0.5, "lit": 0.10}
	out.vignette = 0.28
