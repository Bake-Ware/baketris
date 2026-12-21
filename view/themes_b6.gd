extends RefCounted
## ZOMBIES, PREHISTORY, ALIEN WORLD, METROPOLIS, CYBERPUNK.

static func block_mesh(t: int) -> ArrayMesh:
	match t:
		45: return BlockMesh.rounded(0.485, 0.11, 3)
		46: return BlockMesh.profiled(0.488, 0.05, [[0.05, 0.0], [0.015, -0.02]])
		47: return BlockMesh.rounded(0.485, 0.16, 4)
		48: return BlockMesh.profiled(0.49, 0.03, [[0.03, 0.02], [0.02, 0.0], [0.02, 0.02]])
	return BlockMesh.paneled(0.49, 0.09, 0.07, 0.03, 0.03, 0.04)


static func chunk_mesh(t: int) -> Mesh:
	match t:
		45: return BlockMesh.rock(5, Vector3(0.5, 0.4, 0.45), 0.5, 4)
		46: return BlockMesh.rock(8, Vector3(0.6, 0.4, 0.5), 0.8, 4)
		47: return Kit.cyl(0.0, 0.4, 1.0, 5)
		48: return Kit.cyl(0.45, 0.45, 0.12, 8)
	return BlockMesh.box(Vector3(0.9, 0.5, 0.15))


static func build(t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	match t:
		45: _zombie(root, env, out)
		46: _dino(root, env, out)
		47: _alien(root, env, out)
		48: _deco(root, env, out)
		49: _cyber(root, env, out)


static func _zombie(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("0a100c")
	env.ambient_light_color = Color("8a9a80")
	env.ambient_light_energy = 0.55
	env.glow_intensity = 0.4
	Kit.backdrop(root, "zombie", {}, -30.0)
	Themes._sun(root, Color("d8e8b0"), 0.9, Vector3(-40, -30, 0))
	var low := Themes._omni(root, Color("9aff4a"), 1.6, Vector3(0, -1, 5), 18.0)
	var stone := Themes._std(Color("4a5048"), 0.0, 0.95)
	var dark := Themes._std(Color("1c2018"), 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	Kit.put(root, BlockMesh.rock(3, Vector3(46, 3.5, 20), 0.35, 14), Themes._std(Color("1a2218"), 0, 1.0), Vector3(0, -4.0, -8))
	for d: Array in [[-11.0, -4.2, 1.0], [-15.0, -6.5, 1.3], [-19.5, -5.0, 1.1], [11.6, -4.0, 1.1], [16.0, -6.8, 1.4], [20.0, -4.6, 1.0], [-8.8, -8.5, 1.2], [9.2, -9.0, 1.2]]:
		var g := Kit.node(root, Vector3(d[0], -2.2, d[1]))
		g.rotation = Vector3(rng.randf_range(-0.15, 0.1), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.22, 0.22))
		g.scale = Vector3.ONE * float(d[2])
		Kit.put(g, Kit.box(1.8, 2.6, 0.4), stone, Vector3(0, 1.3, 0))
		Kit.put(g, Kit.cyl(0.9, 0.9, 0.4, 18), stone, Vector3(0, 2.6, 0), Vector3(PI / 2, 0, 0))
		Kit.put(g, Kit.box(2.3, 0.4, 0.8), stone, Vector3(0, 0.1, 0))
	for d: Array in [[-17.5, -9.0, 1.3], [18.2, -10.0, 1.5]]:          # dead trees
		var t := Kit.node(root, Vector3(d[0], -2.5, d[1]))
		t.scale = Vector3.ONE * float(d[2])
		Kit.put(t, Kit.cyl(0.35, 0.8, 8, 7), dark, Vector3(0, 4, 0), Vector3(0, 0, 0.08))
		for k in 7:
			var a := rng.randf() * TAU
			Kit.put(t, Kit.cyl(0.05, 0.26, 4.0, 5), dark, Vector3(cos(a) * 1.3, 6.0 + k * 0.5, sin(a) * 0.6), Vector3(0, 0, -cos(a) * (0.8 + 0.2 * rng.randf())))
	var hands := []
	for d: Array in [[-9.2, -2.2, 0.0], [-13.2, -3.0, 1.7], [10.2, -2.4, 0.8], [14.0, -2.6, 2.4], [-6.9, -4.0, 3.3], [7.4, -4.2, 4.1]]:          # out of the ground
		var h := Kit.node(root, Vector3(d[0], -2.4, d[1]))
		var skin := Themes._std(Color("6a7a4a"), 0.0, 0.8)
		Kit.put(h, Kit.cyl(0.20, 0.26, 1.7, 8), skin, Vector3(0, 0.6, 0))
		Kit.put(h, Kit.ball(0.30, 10), skin, Vector3(0, 1.5, 0), Vector3.ZERO, Vector3(1, 1.1, 0.6))
		for k in 4:
			Kit.put(h, Kit.cyl(0.05, 0.085, 0.62, 6), skin, Vector3(-0.24 + k * 0.16, 1.95, 0.05), Vector3(0.5, 0, 0.25 - k * 0.16))
		Kit.put(h, Kit.cyl(0.05, 0.09, 0.45, 6), skin, Vector3(0.36, 1.5, 0.05), Vector3(0.3, 0, -0.9))
		h.set_meta("p", d[2])
		hands.append(h)
	Themes._motes(root, 160, {"col": Color("a0c060"), "col2": Color("607848"), "size": 0.09, "power": 0.5, "drift": Vector3(0.25, 0.12, 0), "sway": 1.0})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		low.light_energy = 1.4 + heat * 0.6 + beat * heat * 0.4
		for h: Node3D in hands:
			var p: float = h.get_meta("p")
			var up := 0.5 + 0.5 * sin((time * 0.5 + World.heat_t * 0.35) + p)
			h.position.y = -3.6 + 1.5 * up + 0.2 * heat
			h.rotation = Vector3(sin(time * 1.7 + p) * 0.2, time * 0.3 + p, sin((time * 1.2 + World.heat_t) + p * 2.0) * 0.35))
	out.pass = Kit.m("pass_zombie")
	out.pass_well = true
	out.take = 4
	out.well = {"base": Color(0.016, 0.022, 0.016, 0.94), "line": Color("34442c"), "style": 0, "line_w": 0.026}
	out.frame = {"base": Color("3a3028"), "glow": Color("a0ff50"), "metal": 0.0, "rough": 1.0, "lit": 0.06}
	out.frame_only = []
	for k in 15:                                                     # nailed-up boards
		for s in [-1, 1]:
			out.frame_only.append([Vector3(0.62 + 0.14 * ((k * 7) % 3), 1.32, 0.8), Vector3(s * (5.34 + 0.05 * (k % 3)), 0.2 + k * 1.42, 0)])
	out.frame_only.append([Vector3(11.8, 0.5, 1.2), Vector3(0, -0.32, 0)])
	out.vignette = 0.3


static func _dino(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("a85a30")
	env.ambient_light_color = Color("e0b080")
	env.ambient_light_energy = 0.6
	env.glow_intensity = 0.4
	Kit.backdrop(root, "dino", {}, -30.0)
	Themes._sun(root, Color("ffd8a0"), 1.2, Vector3(-34, -36, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	var pm := PlaneMesh.new()
	pm.orientation = PlaneMesh.FACE_Z
	pm.size = Vector2(1.5, 5.0)
	pm.subdivide_depth = 8
	pm.center_offset = Vector3(0, 2.5, 0)
	for d: Array in [[-11.2, -4.0, 1.0], [-15.6, -6.5, 1.35], [-20.5, -5.0, 1.2], [11.6, -4.0, 1.05], [16.4, -6.2, 1.3], [21.0, -5.0, 1.25], [-8.4, -2.2, 0.55], [8.6, -2.2, 0.55], [-18.0, -11.0, 1.8], [18.5, -11.5, 1.9]]:
		for k in 9:
			var a := TAU * k / 9.0 + rng.randf()
			Kit.put(root, pm, Kit.m("fern", {"col": Color("123a1c"), "tip": Color("8ac040") if k % 2 else Color("c8a840"), "bend": 0.35 + rng.randf() * 0.4}), Vector3(d[0], -2.4, d[1]), Vector3(0, a, 0), Vector3.ONE * float(d[2]) * (0.8 + 0.4 * rng.randf()))
	var trunk := Themes._std(Color("4a2c1a"), 0.0, 0.95)
	for d: Array in [[-13.2, -8.0, 10.0], [14.6, -8.5, 12.0], [-23.0, -12.0, 15.0], [24.0, -13.0, 14.0]]:          # tree ferns
		Kit.put(root, Kit.cyl(0.35, 0.6, d[2], 8), trunk, Vector3(d[0], d[2] * 0.5 - 2.5, d[1]), Vector3(0, 0, 0.04 * signf(d[0])))
		for k in 12:
			Kit.put(root, pm, Kit.m("fern", {"col": Color("1a4420"), "tip": Color("a8c850"), "bend": 0.9}), Vector3(d[0], d[2] - 2.5, d[1]), Vector3(0.5, TAU * k / 12.0, 0), Vector3.ONE * 1.1)
	var bone := Themes._std(Color("d8c8a0"), 0.0, 0.85)
	var rib := Kit.node(root, Vector3(12.5, -2.3, -2.4))               # what is left of one
	for k in 6:
		var tm := Kit.ring(0.9 - absf(k - 2.5) * 0.10, 1.05 - absf(k - 2.5) * 0.10, 20)
		Kit.put(rib, tm, bone, Vector3(-1.8 + k * 0.72, 0.2, 0), Vector3(0, 0, PI / 2), Vector3(1, 1, 1))
	Kit.put(rib, Kit.cyl(0.14, 0.14, 4.6, 8), bone, Vector3(0, 1.2, 0), Vector3(0, 0, PI / 2))
	var eggs := Kit.node(root, Vector3(-10.6, -2.0, -1.6))
	for k in 4:
		Kit.put(eggs, Kit.ball(0.42, 14), Themes._std(Color("e0d0b0"), 0, 0.6), Vector3(-0.6 + (k % 3) * 0.6, 0.0, (k / 3) * 0.5 - 0.1), Vector3(0.2, 0, 0.3 * k), Vector3(0.85, 1.2, 0.85))
	Themes._motes(root, 260, {"col": Color("ffb060"), "col2": Color("ff6a2a"), "size": 0.09, "power": 0.9, "drift": Vector3(0.35, -0.7, 0.1), "sway": 0.9})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for k in 4:
			(eggs.get_child(k) as Node3D).rotation.z = 0.3 * k + maxf(0.0, sin((time * 0.8 + World.heat_t) + k * 1.9) - 0.7) * sin(time * 30.0) * 0.5
		eggs.scale = Vector3.ONE * (1.0 + 0.03 * beat * heat))
	out.pass = Kit.m("pass_dino")
	out.pass_well = true
	out.take = 4
	out.well = {"base": Color(0.045, 0.030, 0.020, 0.93), "line": Color("5a4228"), "style": 0, "line_w": 0.03}
	out.frame = {"base": Color("c8b488"), "glow": Color("ffb050"), "metal": 0.0, "rough": 0.9, "lit": 0.0}
	out.soft_frame = true
	out.frame_only = []
	for k in 12:                                                     # bones, end on end
		for s in [-1, 1]:
			out.frame_only.append([Vector3(0.34, 1.5, 0.5), Vector3(s * 5.26, 0.5 + k * 1.75, 0)])
			out.frame_only.append([Vector3(0.62, 0.42, 0.7), Vector3(s * 5.26, -0.35 + k * 1.75, 0)])
	out.frame_only.append([Vector3(11.2, 0.42, 0.8), Vector3(0, -0.3, 0)])
	out.vignette = 0.25


static func _alien(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("0c0820")
	env.ambient_light_color = Color("80a0d0")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 0.9
	Kit.backdrop(root, "alien", {}, -34.0)
	Themes._sun(root, Color("ffc8d8"), 0.8, Vector3(-40, -30, 0), false)
	Themes._omni(root, Color("40ffd0"), 1.2, Vector3(8, 3, 5), 18.0)
	Themes._omni(root, Color("ff60d0"), 1.2, Vector3(-8, 14, 5), 18.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var cols := [["103a4a", "40ffd0"], ["3a1048", "ff60d8"], ["1a2a5a", "60b0ff"], ["3a3010", "ffd050"]]
	Kit.put(root, BlockMesh.rock(9, Vector3(44, 3.0, 18), 0.4, 14), Kit.m("alienflora", {"col": Color("0c1c34"), "glow": Color("2080a0")}), Vector3(0, -4.2, -9))
	for k in 34:
		var s := -1 if k % 2 else 1
		var u := rng.randf()
		var x: float = s * (7.6 + u * 14.0)
		var z := -1.5 - rng.randf() * 9.0
		var c: Array = cols[rng.randi() % 4]
		var mat := Kit.m("alienflora", {"col": Color(c[0]), "glow": Color(c[1]), "bulb": 0.0})
		var h := 2.0 + rng.randf() * 5.0
		match k % 4:
			0:                                                        # a stalk with a lamp on it
				Kit.put(root, Kit.cyl(0.07, 0.16, h, 8), mat, Vector3(x, -2.6 + h * 0.5, z))
				Kit.put(root, Kit.ball(0.5 + 0.3 * rng.randf(), 14), Kit.m("alienflora", {"col": Color(c[0]), "glow": Color(c[1]), "bulb": 1.0}), Vector3(x, -2.6 + h, z), Vector3.ZERO, Vector3(1, 1.25, 1))
			1:                                                        # a trumpet
				Kit.put(root, Kit.cyl(0.9, 0.10, h * 0.8, 14), mat, Vector3(x, -2.6 + h * 0.4, z))
				Kit.put(root, Kit.ring(0.78, 0.98, 20), mat, Vector3(x, -2.6 + h * 0.8, z))
			2:                                                        # a bunch of fingers
				for j in 5:
					Kit.put(root, Kit.cyl(0.05, 0.22, h * 0.6, 7), mat, Vector3(x + (j - 2) * 0.3, -2.6 + h * 0.3, z), Vector3(0.1 * (j % 2), 0, (2 - j) * 0.16))
			3:                                                        # a cap
				Kit.put(root, Kit.cyl(0.16, 0.22, h * 0.5, 8), mat, Vector3(x, -2.6 + h * 0.25, z))
				Kit.put(root, Kit.ball(1.1, 18), mat, Vector3(x, -2.6 + h * 0.5, z), Vector3.ZERO, Vector3(1, 0.45, 1))
	var drift := []
	for k in 6:                                                       # things that float
		var n := Kit.node(root)
		var c: Array = cols[k % 4]
		Kit.put(n, Kit.ball(0.9, 18), Kit.m("alienflora", {"col": Color(c[0]), "glow": Color(c[1]), "bulb": 0.5}), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.7, 1))
		for j in 5:
			Kit.put(n, Kit.cyl(0.03, 0.06, 2.2, 5), Kit.m("alienflora", {"col": Color(c[0]), "glow": Color(c[1])}), Vector3(cos(j * 1.257) * 0.5, -1.3, sin(j * 1.257) * 0.5))
		drift.append(n)
	Themes._motes(root, 260, {"col": Color("60ffd8"), "col2": Color("ff80e0"), "size": 0.09, "power": 0.9, "drift": Vector3(0.1, 0.5, 0), "sway": 1.2})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in drift.size():
			var s := -1.0 if i % 2 else 1.0
			drift[i].position = Vector3(s * (10.5 + (i / 2) * 3.0 + sin(time * 0.2 + i) * 1.4), 7.0 + (i * 2.7) + sin((time * 0.5 + World.heat_t * 0.2) + i * 2.0) * 1.2, -7.0 - i)
			var p := 0.5 + 0.5 * sin((time * 2.0 + World.heat_t) + i)
			drift[i].scale = Vector3(1.0 + 0.15 * p, 1.15 - 0.2 * p, 1.0 + 0.15 * p) * (1.0 + 0.08 * beat * heat))
	out.pass = Kit.m("pass_alien")
	out.pass_well = true
	out.take = 0
	out.soft_frame = true
	out.well = {"base": Color(0.010, 0.012, 0.040, 0.92), "line": Color("24607a"), "style": 1, "line_w": 0.06}
	out.frame = {"base": Color("1a3a4a"), "glow": Color("40ffd0"), "metal": 0.4, "rough": 0.3, "lit": 0.35}
	out.frame_parts = Kit.sides(9, 0.4, 2.45, Vector3(0.66, 0.9, 1.5), 5.3)
	out.vignette = 0.3


static func _deco(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("100c10"))
	Kit.backdrop(root, "deco", {}, -14.0)
	var blimp := Kit.node(root, Vector3(-12, 16.5, -10))
	var grey := Kit.m("soft64", {"top": Color("c8a868"), "low": Color("2a1c10"), "near_": 900.0, "far_": 1000.0, "tex": 0.0})
	Kit.put(blimp, Kit.ball(1.0, 22), grey, Vector3.ZERO, Vector3.ZERO, Vector3(3.4, 1.05, 1.05))
	for a in 4:
		Kit.put(blimp, Kit.box(0.9, 1.1, 0.06), grey, Vector3(-3.0, cos(a * PI / 2) * 0.7, sin(a * PI / 2) * 0.7), Vector3(a * PI / 2, 0, 0))
	Kit.put(blimp, Kit.box(1.4, 0.4, 0.5), grey, Vector3(0.2, -1.15, 0))
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		blimp.position.x = fposmod((time * 0.6 + World.heat_t * 0.4), 56.0) - 28.0
		blimp.position.y = 16.3 + sin(time * 0.5) * 0.4)
	out.pass = Kit.m("pass_deco")
	out.pass_well = true
	out.take = 7
	out.still = true
	out.well = {"base": Color(0.012, 0.010, 0.016, 0.95), "line": Color("5a4420"), "style": 2, "line_w": 0.03}
	out.frame = {"base": Color("b8883a"), "glow": Color("ffd070"), "metal": 0.2, "rough": 0.4, "lit": 0.25}
	out.frame_only = []
	for s in [-1, 1]:                                                 # three steps up each side
		for d: Array in [[5.14, 21.4, 1.0, 0.16], [5.36, 20.2, 0.8, 0.16], [5.58, 18.6, 0.6, 0.16]]:
			out.frame_only.append([Vector3(d[3], d[1], d[2]), Vector3(s * d[0], d[1] * 0.5 - 0.4, 0)])
	out.frame_only += [[Vector3(10.5, 0.18, 1.0), Vector3(0, -0.12, 0)], [Vector3(11.4, 0.18, 1.2), Vector3(0, -0.36, 0)], [Vector3(12.4, 0.18, 1.4), Vector3(0, -0.60, 0)]]
	out.vignette = 0.25


static func _cyber(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("12041a")
	env.ambient_light_color = Color("7080b0")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.55
	env.glow_hdr_threshold = 0.9
	Kit.backdrop(root, "cyber", {}, -80.0)
	Themes._sun(root, Color("a0c0ff"), 0.6, Vector3(-40, 25, 0), false)
	Themes._omni(root, Color("ff2a90"), 2.0, Vector3(-8, 6, 5), 18.0)
	Themes._omni(root, Color("20c0ff"), 2.0, Vector3(8, 14, 5), 18.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var xfs := []
	var cus := []
	for k in 90:
		var s := -1 if k % 2 else 1
		var dz := (k / 2) * 1.5
		var h := 18.0 + rng.randf() * 34.0
		var w := 3.2 + rng.randf() * 4.0
		var x: float = s * (9.6 + rng.randf() * 4.0 + w * 0.5 + dz * 0.16 + (rng.randi() % 3) * (4.0 + dz * 0.1))
		xfs.append(Transform3D(Basis().scaled(Vector3(w, h, w)), Vector3(x, -8.0 + h * 0.5, -5.0 - dz)))
		cus.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	for k in 8:
		xfs.append(Transform3D(Basis().scaled(Vector3(5, 22 + k * 4, 5)), Vector3((k - 3.5) * 6.0, 4, -70.0)))
		cus.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	Themes._multi(root, BlockMesh.box(Vector3.ONE), Kit.m("cytower"), xfs, cus)
	var cars := []
	for k in 14:                                                      # traffic, in the air
		var c := Kit.node(root)
		Kit.put(c, Kit.box(1.5, 0.35, 0.7), Themes._std(Color("101218"), 0.6, 0.4))
		Kit.put(c, Themes._quad(Vector2(1.6, 0.9)), Kit.m("glow", {"col": Color("ff3a5a") if k % 2 else Color("c0e8ff"), "power": 1.0, "shape": 2, "beat_k": 0.2}), Vector3(0, 0, 0.5))
		cars.append(c)
	var mm := MultiMesh.new()                                          # and the rain
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = 300
	for i in 300:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var rain := MultiMeshInstance3D.new()
	rain.multimesh = mm
	rain.material_override = Kit.m("rain")
	rain.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 60, 80))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rain)
	out.tick.append(func(time: float, heat: float, _beat: float) -> void:
		for i in cars.size():
			var sd := 1.0 if i % 2 else -1.0
			var u := fposmod(i / 14.0 + (time * 0.045 + World.heat_t * 0.04), 1.0)
			if i % 2 == 0:
				cars[i].position = Vector3(-6.6 - (i % 5) * 0.5, 12.0 + (i % 4) * 2.2, lerpf(-70.0, 6.0, u))
			else:
				cars[i].position = Vector3(6.8 + (i % 5) * 0.5, 8.0 + (i % 4) * 2.4, lerpf(6.0, -70.0, u))
			cars[i].rotation.y = PI / 2 * sd)
	out.pass = Kit.m("pass_cyber")
	out.pass_well = true
	out.take = 3
	out.well = {"base": Color(0.010, 0.010, 0.022, 0.94), "line": Color("2a4a6a"), "style": 1, "line_w": 0.045}
	out.frame = {"base": Color("14161e"), "glow": Color("ff2a90"), "metal": 0.7, "rough": 0.3, "lit": 1.0}
	out.frame_only = [[Vector3(0.10, 21.0, 0.9), Vector3(-5.10, 10.1, 0)], [Vector3(0.10, 21.0, 0.9), Vector3(5.10, 10.1, 0)], [Vector3(10.4, 0.12, 0.9), Vector3(0, -0.12, 0)]]
	out.frame_only += Kit.sides(6, 1.6, 3.4, Vector3(0.5, 2.4, 1.2), 5.45)
	out.vignette = 0.35
