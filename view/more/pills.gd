extends RefCounted
## PILLS: glossy two-part capsules in a pharmacy at night; our own germs in its jars and under its microscope, who do not like clears.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.485, 0.40, 5, 2)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rounded(0.34, 0.33, 4)


static func _layer(root: Node3D, mat: ShaderMaterial, pr: int, xfs: Array, cus: Array) -> void:
	mat.render_priority = pr
	Themes._multi(root, Themes._quad(Vector2.ONE), mat, xfs, cus)
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-60, -30, -40), Vector3(120, 80, 60))


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("04100f"))
	Kit.backdrop(root, "pills", {}, -12.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var k := 1.40                                            # (how much bigger things are at that depth than at the well's)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var jars := []
	var jc := []
	var gx := []
	var gc := []
	var put_germ := func(x: float, y: float, s: float, kind: int, roam: float) -> void:
		gx.append(Transform3D(Basis().scaled(Vector3(s, s, 1)), Vector3(x * k, 10.5 + (y - 10.5) * k, -10.6)))
		gc.append(Color((kind + 0.5) / 4.0, rng.randf(), roam, rng.randf()))
	var put_jar := func(x: float, y: float, w: float, h: float, kind: float, full: float, hue: float) -> void:
		jars.append(Transform3D(Basis().scaled(Vector3(w * k, h * k, 1)), Vector3(x * k, 10.5 + (y + h * 0.5 - 10.5) * k, -11.0)))
		jc.append(Color(kind, rng.randf(), full, hue))
	# three boards of jars; the germs have the big ones, where one looks
	for row in 3:
		var y := 4.58 + 6.2 * row
		var x := -20.6
		var n := 0
		while x < 20.5:
			var w := rng.randf_range(2.1, 3.0)
			var mid := x + w * 0.5
			var near := absf(mid) < 5.4
			var big := row == 0 and absf(absf(mid) - 16.3) < 1.7 or row == 2 and absf(absf(mid) - 9.5) < 1.2 or row == 1 and absf(mid + 17.0) < 1.3
			if big:
				w = 4.3
				mid = x + w * 0.5
				put_jar.call(mid, y, w, 5.0, 0.9, 0.84, 0.5)
				for g in 2:
					put_germ.call(mid + (g - 0.5) * 1.5, y + 1.5 + 1.1 * g, 1.75 * k, (row + g * 2 + (1 if mid > 0 else 0)) % 4, 0.5)
			elif not near:
				put_jar.call(mid, y, w, rng.randf_range(2.9, 4.6), [0.0, 0.3, 0.6, 0.0, 0.3][n % 5], rng.randf_range(0.45, 0.85), rng.randf())
			n += 1
			x += w + rng.randf_range(0.1, 0.35)
	# the microscope's round screen on the right, over the middle board
	var sx := 17.2 * k
	var sy := 10.5 + (14.6 - 10.5) * k
	for i in 3:
		put_germ.call(17.2 + [-1.0, 1.1, 0.1][i], 14.6 + [0.7, 0.9, -1.1][i], 2.0 * k, [2, 0, 3][i], 0.75)
	var slide := Kit.m("pills_slide")
	slide.render_priority = -7
	Themes._mesh(root, Themes._quad(Vector2(7.0, 7.0) * k), slide, Vector3(sx, sy, -10.8))
	var rim := Kit.m("pills_slide", {"front": true})
	rim.render_priority = -4
	Themes._mesh(root, Themes._quad(Vector2(7.0, 7.0) * k), rim, Vector3(sx, sy, -10.4))
	var jar := Kit.m("pills_jar")
	var glass := Kit.m("pills_jar", {"front": true})
	var germ := Kit.m("pills_germ")
	_layer(root, jar, -8, jars, jc)
	_layer(root, germ, -6, gx, gc)
	var fx := []
	var fc := []
	for i in jars.size():
		if jc[i].r > 0.8:
			fx.append(jars[i].translated(Vector3(0, 0, 0.6)))
			fc.append(jc[i])
	_layer(root, glass, -5, fx, fc)
	Themes._motes(root, 90, {"col": Color("7affd8"), "col2": Color("ffffff"), "size": 0.10, "power": 0.45, "drift": Vector3(0.05, 1.1, 0.0), "sway": 0.5, "centre": Vector3(0, 10, -5)})
	var mats := [back, jar, glass, germ]
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		for m: ShaderMaterial in mats:
			m.set_shader_parameter("boom_t", World.boom_t)
			m.set_shader_parameter("drive", World.drive))
	# glass tubes up the well's sides, brass caps
	out.on_well = []
	for s: int in [-1, 1]:
		for y: float in [0.0, 20.35]:
			out.on_well.append(Kit.put(null, Kit.cyl(0.30, 0.30, 0.55, 18), Themes._std(Color("c08a3a"), 0.0, 0.4, Color("8a5a1c"), 0.5), Vector3(s * 5.30, y, 0.1)))
	out.no_shadow = true
	out.haze = Color("06201e")
	out.haze_k = 0.30
	out.dusk = Vector3(0.92, 0.80, 1.0)
	out.hot_col = Vector4(0.60, 1.0, 0.86, 0.9)
	out.well = {"base": Color(0.006, 0.030, 0.034, 0.95), "line": Color("1a5a54"), "style": 1, "line_w": 0.035}
	out.frame = {"base": Color("072221"), "glow": Color("38d8a4"), "metal": 0.2, "rough": 0.2, "lit": 0.12}
	out.vignette = 0.22
