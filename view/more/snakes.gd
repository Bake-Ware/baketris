extends RefCounted
## SNAKES: every piece is one patterned snake; a courtyard at dusk with baskets, and a cobra or two that dance to the music.

static func block_mesh(_t: int) -> ArrayMesh:
	var m := BlockMesh.sheet(14)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(m, 0, Transform3D())
	st.set_normal(Vector3.BACK)
	st.set_uv2(Vector2(2, 0))                                # the tongue: the shader puts it
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
		st.set_uv(q)
		st.add_vertex(Vector3(q.x - 0.5, q.y - 0.5, 0) * 0.1)
	st.index()
	var r := BlockMesh.finish(st)
	r.set_meta("join", m.get_meta("join"))
	return r


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rounded(0.30, 0.28, 3)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("140812"))
	Kit.backdrop(root, "snakes", {}, -12.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var cob := Kit.m("snakes_cobra")
	cob.render_priority = -4
	var xfs := []
	var cus := []
	# x, foot, size, comes out at, colour, a cobra
	for d: Array in [[-10.0, 1.7, 2.1, 0.62, 0.5, 0.0], [9.6, 1.9, 2.0, 0.55, 0.1, 0.0], [-20.6, 1.0, 2.6, 0.70, 0.9, 0.0], [20.4, 0.8, 2.6, 0.45, 0.5, 0.0],
			[-13.0, -0.6, 2.4, 0.42, 0.9, 0.0], [12.4, -0.8, 2.5, 0.72, 0.9, 0.0], [-16.8, -2.2, 5.2, 0.0, 0.1, 1.0], [16.9, -2.2, 5.0, 0.12, 0.9, 1.0], [-8.6, -2.5, 2.4, 0.35, 0.5, 0.0], [8.8, -2.5, 2.4, 0.66, 0.5, 0.0]]:
		var s: float = d[2]
		xfs.append(Transform3D(Basis().scaled(Vector3(s, s * 1.5, 1)), Vector3(d[0], d[1] + s * 0.75, -0.6)))
		cus.append(Color(d[3], fposmod(d[0] * 0.37, 1.0), d[4], d[5]))
	Themes._multi(root, Themes._quad(Vector2.ONE), cob, xfs, cus)
	var mm: MultiMeshInstance3D = root.get_child(root.get_child_count() - 1)
	mm.position = Vector3(0, 0, -5.0)
	mm.scale = Vector3(1.2, 1.2, 1)
	mm.position.y = 10.5 - 10.5 * 1.2
	mm.custom_aabb = AABB(Vector3(-40, -20, -10), Vector3(80, 60, 20))
	Themes._motes(root, 150, {"col": Color("ffb060"), "col2": Color("ffe0a0"), "size": 0.08, "power": 0.75, "drift": Vector3(0.2, 0.5, 0.1), "sway": 0.9})
	var st := {"r": 0.2, "h": 0.0}
	out.tick.append(func(_time: float, heat: float, _beat: float) -> void:
		st.r = lerpf(st.r, clampf(0.26 + heat * 0.18 + 0.35 * World.drive + 0.1 * World.danger, 0.0, 1.0), 1.0 - exp(-World.dt * 1.6))
		st.h = lerpf(st.h, clampf(World.danger * 1.2 + World.drive + World.clear * 2.0 + Act.blast(2.0) * 2.0, 0.0, 1.0), 1.0 - exp(-World.dt * 5.0))
		cob.set_shader_parameter("rise", st.r)
		cob.set_shader_parameter("hood", st.h)
		cob.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("drive", World.drive))
	out.frame_only = [[Vector3(0.40, 20.7, 0.9), Vector3(-5.22, 10.1, 0)], [Vector3(0.40, 20.7, 0.9), Vector3(5.22, 10.1, 0)], [Vector3(10.9, 0.40, 0.9), Vector3(0, -0.22, 0)]]
	out.on_well = []
	var gold := Themes._std(Color("d89a3a"), 0.0, 0.5, Color("a05a18"), 0.45)
	for s: int in [-1, 1]:
		for y: float in [0.0, 5.0, 10.0, 15.0, 20.2]:
			out.on_well.append(Kit.put(null, Kit.ball(0.36, 14), gold, Vector3(s * 5.24, y, 0.25)))
	out.no_shadow = true
	out.haze = Color("2a1018")
	out.haze_k = 0.18
	out.grade = Vector4(0.06, 0.92, 0.26, 1.0)
	out.dusk = Vector3(1.0, 0.78, 0.92)
	out.well = {"base": Color(0.034, 0.016, 0.022, 0.96), "line": Color("6a3c28"), "style": 1, "line_w": 0.035}
	out.frame = {"base": Color("4a2412"), "glow": Color("ffb040"), "metal": 0.2, "rough": 0.6, "lit": 0.14}
	out.vignette = 0.22
