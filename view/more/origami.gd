extends RefCounted
## ORIGAMI: washi, folded sharp. Few things, much air: a red disc, mountains folded out of one sheet each, a pleated lake, cranes.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.492, 0.045, 1, 2)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.box(Vector3(0.9, 0.9, 0.02))


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, wing: Array, back := 0.0) -> void:
	st.set_normal((c - a).cross(b - a).normalized())
	var p := [a, b, c]
	for k in 3:
		st.set_color(Color(wing[k], back, 0))
		st.add_vertex(p[k])


## A crane, looking to +x: body, neck with its bent head, tail, two wings (along z) of two facets each.
static func crane() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := [0.0, 0.0, 0.0]
	for s: float in [-1.0, 1.0]:
		var w := Vector3(0, 0, 0.13 * s)
		_tri(st, Vector3(-0.42, 0.05, 0), Vector3(0.42, 0.05, 0), Vector3(0, -0.24, 0) + w, z)                      # body
		_tri(st, Vector3(-0.42, 0.05, 0), Vector3(0, 0.22, 0), Vector3(0, -0.02, 0) + w * 1.3, z, 0.5)
		_tri(st, Vector3(0.42, 0.05, 0), Vector3(0, 0.22, 0), Vector3(0, -0.02, 0) + w * 1.3, z, 0.5)
		_tri(st, Vector3(0.18, -0.10, 0) + w * 0.6, Vector3(0.30, 0.10, 0), Vector3(1.02, 0.66, 0), z)                 # neck
		_tri(st, Vector3(-0.18, -0.10, 0) + w * 0.6, Vector3(-0.30, 0.10, 0), Vector3(-1.10, 0.62, 0), z)              # tail
		_tri(st, Vector3(0.94, 0.68, 0) + w * 0.15, Vector3(1.02, 0.54, 0), Vector3(1.30, 0.40, 0), z, 1.0)              # head
		_tri(st, Vector3(-0.36, 0.05, 0.03 * s), Vector3(0.36, 0.05, 0.03 * s), Vector3(-0.02, 0.12, 0.62 * s), [0.0, 0.0, 1.0])
		_tri(st, Vector3(-0.36, 0.05, 0.03 * s), Vector3(-0.02, 0.12, 0.62 * s), Vector3(-0.30, 0.02, 1.35 * s), [0.0, 1.0, 1.0], 0.6)
		_tri(st, Vector3(0.36, 0.05, 0.03 * s), Vector3(-0.02, 0.12, 0.62 * s), Vector3(-0.30, 0.02, 1.35 * s), [0.0, 1.0, 1.0])
	return BlockMesh.finish(st)


static func boat() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := [0.0, 0.0, 0.0]
	for s: float in [-1.0, 1.0]:
		var w := Vector3(0, 0, 0.32 * s)
		_tri(st, Vector3(-1.15, 0.34, 0), Vector3(-0.55, -0.12, 0) + w * 0.5, Vector3(0, 0.30, 0) + w, z)
		_tri(st, Vector3(1.15, 0.34, 0), Vector3(0.55, -0.12, 0) + w * 0.5, Vector3(0, 0.30, 0) + w, z)
		_tri(st, Vector3(-0.55, -0.12, 0) + w * 0.5, Vector3(0.55, -0.12, 0) + w * 0.5, Vector3(0, 0.30, 0) + w, z)
		_tri(st, Vector3(-0.46, 0.22, 0) + w * 0.4, Vector3(0.46, 0.22, 0) + w * 0.4, Vector3(0, 0.98, 0), z, 1.0)
	return BlockMesh.finish(st)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("b8ae98"))
	Kit.backdrop(root, "origami", {}, -30.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var fly := Kit.m("origami_crane")
	var rng := RandomNumberGenerator.new()
	rng.seed = 76
	var xfs := []
	var cus := []
	for i in 64:
		var few := i < 7
		var z := -5.0 - rng.randf() * 15.0
		var s := rng.randf_range(1.7, 2.7) if few else rng.randf_range(0.8, 1.7)
		var y: float = [15.5, 9.2, 19.0, 4.2, 12.4, 17.2, 7.0][i] if few else rng.randf_range(0.0, 22.0)
		xfs.append(Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(0, y, z)))
		cus.append(Color(i / 7.0 + 0.03 if few else rng.randf(), rng.randf(), rng.randf_range(0.4, 1.0), rng.randf() * 0.99 + (0.0 if few else 1.001)))
	Themes._multi(root, crane(), fly, xfs, cus)
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-60, -20, -40), Vector3(120, 70, 60))
	var row := Kit.m("origami_crane", {"kind": 1})
	Themes._multi(root, boat(), row, [Transform3D(Basis.from_euler(Vector3(0, 0.3, 0)).scaled(Vector3.ONE * 2.0), Vector3(-17.5, -1.4, -4)), Transform3D(Basis.from_euler(Vector3(0, -0.4, 0)).scaled(Vector3.ONE * 1.2), Vector3(13.4, -0.4, -8)),
		Transform3D(Basis.from_euler(Vector3(0, 0.6, 0)).scaled(Vector3.ONE * 0.8), Vector3(-11.6, 0.0, -10))], [Color(0.1, 0, 0, 0.09), Color(0.5, 0, 0, 0.02), Color(0.8, 0, 0, 0.13)])
	var st := {"gone": 0.0, "flock": 0.0, "fold": 0.0, "to": 0.0, "was": 99.0}
	out.tick.append(func(_time: float, heat: float, _beat: float) -> void:
		if World.boom_t < st.was - 0.5:
			st.to += 1.0
		st.was = World.boom_t
		st.fold = move_toward(st.fold, st.to, World.dt * 0.8)
		st.gone += World.dt * (World.clear * 6.0 + 9.0 * Act.blast(1.5))
		st.flock = Act.ease_to(st.flock, clampf(maxf(World.drive, clampf((3.2 - World.boom_t) * 0.8, 0.0, 1.0)) + maxf(heat - 2.4, 0.0) * 0.3, 0.0, 1.0), 1.4, 0.5)
		back.set_shader_parameter("folds", fmod(st.fold, 64.0))
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("drive", World.drive)
		fly.set_shader_parameter("gone", st.gone)
		fly.set_shader_parameter("flock", st.flock))
	out.frame_only = [[Vector3(0.14, 20.4, 0.7), Vector3(-5.08, 10.1, 0)], [Vector3(0.14, 20.4, 0.7), Vector3(5.08, 10.1, 0)], [Vector3(10.3, 0.14, 0.7), Vector3(0, -0.08, 0)]]
	out.on_well = []
	var cord := Themes._std(Color("9a2430"), 0.0, 0.8, Color("9a2430"), 0.25)
	for s: int in [-1, 1]:                                    # tied with a red cord
		for y: float in [0.6, 19.4]:
			out.on_well.append(Kit.put(null, Kit.ring(0.10, 0.20, 16), cord, Vector3(s * 5.12, y, 0.42), Vector3(PI / 2, 0, 0)))
			out.on_well.append(Kit.put(null, Kit.cyl(0.05, 0.02, 0.9, 6), cord, Vector3(s * 5.20, y - 0.5, 0.42), Vector3(0, 0, s * 0.18)))
	out.no_shadow = true
	out.haze = Color("c8bca4")
	out.haze_k = 0.10
	out.grade = Vector4(0.05, 1.0, 0.12, 0.7)
	out.fear = Vector4(1.0, 0.62, 0.52, 0.6)
	out.dusk = Vector3(0.96, 0.86, 0.84)
	out.ghost_ink = Vector4(0.10, 0.07, 0.10, 0.8)
	out.ghost = 1.6
	out.hot_col = Vector4(1.0, 0.36, 0.12, 0.7)
	out.well = {"base": Color(0.86, 0.83, 0.75, 0.985), "line": Color("b0a48c"), "style": 1, "line_w": 0.030}
	out.frame = {"base": Color("3a2420"), "glow": Color("c03a30"), "metal": 0.0, "rough": 0.8, "lit": 0.10}
	out.vignette = 0.08
