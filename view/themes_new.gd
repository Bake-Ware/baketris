class_name ThemesNew
extends RefCounted
## Seven more: STORM, PINBALL, HIVE, GARDEN, DISCO, CATHEDRAL, DESERT.

const STORM := 13
const PINBALL := 14
const HIVE := 15
const GARDEN := 16
const DISCO := 17
const CATHEDRAL := 18
const DESERT := 19


static func block_mesh(t: int) -> ArrayMesh:
	match t:
		STORM: return BlockMesh.profiled(0.485, 0.05, [[0.04, 0.0], [0.025, 0.035], [0.035, 0.035], [0.025, -0.02]])      # a ring of copper round a glazed panel
		PINBALL: return BlockMesh.profiled(0.48, 0.09, [[0.02, 0.0], [0.03, -0.03], [0.02, 0.0]])
		HIVE: return BlockMesh.hexcell(0.485, 0.06, 0.345, 0.10)
		GARDEN: return BlockMesh.plant(0.45, 0.10, 64)
		DISCO: return BlockMesh.mosaic(0.472, 4, 0.02)
		CATHEDRAL: return BlockMesh.profiled(0.485, 0.04, [[0.05, 0.0], [0.05, -0.055], [0.01, -0.07]])
	return BlockMesh.sandy(0.488, 0.08, [-0.27, 0.05, 0.31], 6, 0.028)


static func build(t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	match t:
		STORM: _storm(root, env, out)
		PINBALL: _pinball(root, env, out)
		HIVE: _hive(root, env, out)
		GARDEN: _garden(root, env, out)
		DISCO: _disco(root, env, out)
		CATHEDRAL: _cathedral(root, env, out)
		DESERT: _desert(root, env, out)


static func _m(s: String, p := {}) -> ShaderMaterial:
	return Themes.shader_mat(s, p)


static func _cyl(r0: float, r1: float, h: float, segs := 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r0
	c.bottom_radius = r1
	c.height = h
	c.radial_segments = segs
	c.rings = 0
	return c


static func _ball(r: float, segs := 20) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = segs
	s.rings = segs / 2
	return s


static func _ring(r0: float, r1: float, rings := 28) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r0
	t.outer_radius = r1
	t.rings = rings
	t.ring_segments = 8
	return t


static func _storm(root: Node3D, env: Environment, out: Dictionary) -> void:
	Themes._sky(env, "sky_storm", {}, 0.75)
	env.glow_intensity = 0.7
	env.fog_enabled = true
	env.fog_light_color = Color("0c121c")
	env.fog_density = 0.009
	env.fog_sky_affect = 0.0
	Themes._sun(root, Color("bcd0f0"), 1.0, Vector3(-44, -28, 0))
	var flash := Themes._omni(root, Color("a8c4ff"), 0.0, Vector3(-4, 16, 5), 30.0)
	Themes._omni(root, Color("ff9a4a"), 1.2, Vector3(9, 3, 4), 16.0)
	Themes._mesh(root, Themes._quad(Vector2(110, 26)), _m("bg_planks"), Vector3(0, -1.9, 2), Vector3(-PI / 2, 0, 0))
	var iron := Themes._std(Color("20242a"), 0.6, 0.45)
	var copper := Themes._std(Color("8a4a28"), 0.85, 0.35)
	var white := Themes._std(Color("d8d4c8"), 0.0, 0.15)
	var arcs := []
	for d: Array in [[-13.0, -5.0, 17.0], [13.4, -5.5, 15.0], [-20.5, -13.0, 23.0], [21.0, -14.0, 21.0]]:              # towers: lattice, insulators, a ball
		for s in [-1, 1]:
			Themes._mesh(root, BlockMesh.box(Vector3(0.3, d[2], 0.3)), iron, Vector3(d[0] + s * 0.9, -2 + d[2] * 0.5, d[1]), Vector3(0, 0, s * 0.035))
		var k := 0
		var y := 0.0
		while y < d[2] - 2:
			Themes._mesh(root, BlockMesh.box(Vector3(0.14, 2.6, 0.14)), iron, Vector3(d[0], y, d[1]), Vector3(0, 0, 0.8 if k % 2 else -0.8))
			y += 1.7
			k += 1
		for j in 4:
			Themes._mesh(root, _cyl(0.75 - j * 0.08, 0.95 - j * 0.08, 0.34), white, Vector3(d[0], d[2] - 2.0 + j * 0.5, d[1]))
		Themes._mesh(root, _ball(0.9), copper, Vector3(d[0], d[2] + 0.9, d[1]))
		var g := Themes._mesh(root, Themes._quad(Vector2(5, 5)), _m("glow", {"col": Color("8fb4ff"), "power": 0.0, "shape": 2, "beat_k": 0.6, "heat_k": 0.0}), Vector3(d[0], d[2] + 0.9, d[1] + 1.0))
		arcs.append(g)
	for x in [-9.2, 9.2]:                                                          # the rail and its lamps
		Themes._mesh(root, _cyl(0.12, 0.12, 3.4, 8), iron, Vector3(x, -0.2, 1.0))
		Themes._mesh(root, _ball(0.42, 12), Themes._std(Color("ffd9a0"), 0, 0.5, Color("ffa040"), 2.2), Vector3(x, 1.7, 1.0))
	Themes._mesh(root, _cyl(0.10, 0.10, 9, 8), iron, Vector3(-13.6, 1.2, 1.0), Vector3(0, 0, PI / 2))
	Themes._mesh(root, _cyl(0.10, 0.10, 9, 8), iron, Vector3(13.6, 1.2, 1.0), Vector3(0, 0, PI / 2))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = 420
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 420:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var rain := MultiMeshInstance3D.new()
	rain.multimesh = mm
	rain.material_override = _m("rain")
	rain.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 60, 80))
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rain)
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var ph := time * 0.45 + World.heat_t * 0.35                                # as the sky's own flashes
		var f := fposmod(ph, 1.0)
		var on := fposmod(sin(floor(ph) * 91.7) * 4375.5, 1.0) < 0.45 + 0.12 * heat
		flash.light_energy = (exp(-f * 9.0) + 0.6 * exp(-absf(f - 0.16) * 40.0)) * (2.4 + 0.9 * heat) if on else 0.0
		for i in arcs.size():
			var z := 1.0 if fposmod(sin(floor((time * 3.0 + World.heat_t * 2.0)) * 12.9 + i * 7.0) * 437.5, 1.0) < 0.10 + 0.22 * heat else 0.0
			(arcs[i].material_override as ShaderMaterial).set_shader_parameter("power", z * (0.5 + 0.35 * heat)))
	# what the towers do: they spark across to one another as the energy climbs, and a Jacob's ladder
	# climbs between those above the play; danger calls the lightning down on them; a blast brings it all at once
	var blue := Color("9cc4ff")
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		Act.bolt(root, out, Vector3(s * 13.2, 17.4 if i == 0 else 15.4, -4.6), Vector3(s * 20.6, 23.4 if i == 0 else 21.6, -12.5), 4.2, blue, func() -> float:
			return maxf(Act.spit(i, 5.0, 0.06 + 0.16 * World.drive + 0.10 * World.energy + 0.25 * World.danger) * (0.35 + 0.4 * World.drive), Act.blast(1.3)) * World.flash)
		Act.bolt(root, out, Vector3(s * 14.5, 46, -12.0), Vector3(s * 13.2, 17.2 if i == 0 else 15.2, -5.0), 7.0, blue, func() -> float:
			var q := fposmod(World.time * 0.42 + i * 0.5, 1.0)                               # (each at most once in 2.4 s)
			return maxf(exp(-q * 14.0) * 1.3 * smoothstep(0.35, 0.8, World.danger), Act.blast(0.7) * 1.4) * World.flash, {"rate": 7.0})
	var ladder := {"y": 0.0}
	var rung := Act.bolt(root, out, Vector3(-5.2, 21.2, 0.0), Vector3(5.2, 21.2, 0.0), 2.4, Color("b8a4ff"), func() -> float:
		return smoothstep(0.55, 1.0, World.energy) * 0.55 * (1.0 - ladder.y) * World.flash, {"rate": 16.0})
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		ladder.y = fposmod(ladder.y + World.dt * 0.55, 1.0)
		rung.position.y = 21.2 + ladder.y * ladder.y * 5.0)
	Act.bolt(root, out, Vector3(1.5, 48, -1.6), Vector3(-0.5, 1.0, -1.6), 12.0, blue, func() -> float: return Act.blast(0.55) * 2.2 * World.flash, {"rate": 9.0})      # behind the well
	out.fear = Vector4(0.60, 0.72, 1.0, 0.9)
	out.hot_col = Vector4(0.42, 0.66, 1.0, 1.0)
	out.dusk = Vector3(0.62, 0.66, 0.96)
	out.grade = Vector4(0.10, 0.80, 0.34, 1.0)
	out.well = {"base": Color(0.010, 0.014, 0.022, 0.93), "line": Color("33455c"), "style": 0, "line_w": 0.026}
	out.frame = {"base": Color("6a3a20"), "glow": Color("6fa8ff"), "metal": 0.85, "rough": 0.35, "lit": 0.12}
	var fp := []
	for k in 9:
		for s in [-1, 1]:
			fp.append([Vector3(0.75, 0.30, 1.75), Vector3(s * 5.28, 0.8 + k * 2.4, 0)])
	out.frame_parts = fp
	out.vignette = 0.35


static func _pinball(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("0a0418")
	env.ambient_light_color = Color("9a80c8")
	env.ambient_light_energy = 0.6
	env.glow_intensity = 0.75
	ThemesMore._reflect(env, Color("ffd8ff"), Color("5a3a9a"), Color("100620"))
	Themes._sun(root, Color("fff0ff"), 1.0, Vector3(-46, 26, 0))
	Themes._omni(root, Color("ff4fa0"), 1.4, Vector3(-9, 6, 5), 18.0)
	Themes._omni(root, Color("3fb8ff"), 1.4, Vector3(9, 14, 5), 18.0)
	Themes._mesh(root, Themes._quad(Vector2(74, 46)), _m("bg_playfield"), Vector3(0, 10, -6))
	var chrome := Themes._std(Color("c8ccd4"), 0.95, 0.12)
	var caps := []
	for d: Array in [[-11.6, 14.6, "ff3f5a"], [-15.4, 8.2, "ffc21a"], [-10.8, 2.6, "2fc8ff"], [11.8, 11.2, "50e060"], [15.8, 16.2, "ff6ac0"], [14.6, 4.2, "ff8a1e"]]:          # pop bumpers
		var b := Node3D.new()
		b.position = Vector3(d[0], d[1], -4.6)
		root.add_child(b)
		var c := Color(d[2])
		Themes._mesh(b, _cyl(1.25, 1.45, 1.6, 24), Themes._std(Color("f4f0ea"), 0.0, 0.3), Vector3.ZERO, Vector3(PI / 2, 0, 0))
		Themes._mesh(b, _ring(1.35, 1.62), chrome, Vector3(0, 0, 0.4), Vector3(PI / 2, 0, 0))
		var cap := Themes._mesh(b, _cyl(1.5, 1.7, 0.4, 24), Themes._std(c, 0.0, 0.15, c, 0.6), Vector3(0, 0, 1.0), Vector3(PI / 2, 0, 0))
		Themes._mesh(b, _cyl(0.5, 0.5, 0.45, 5), Themes._std(Color("fff6e0"), 0, 0.3, Color("fff0c0"), 0.8), Vector3(0, 0, 1.05), Vector3(PI / 2, 0, 0))
		caps.append([b, cap.material_override])
	for s in [-1, 1]:                                                                    # wire ramps
		for q in 2:
			for k in 16:
				var a := k / 16.0 * 3.2 - 0.4
				var a2 := (k + 1) / 16.0 * 3.2 - 0.4
				var p0 := Vector3(s * (10.0 + sin(a) * 7.0 + q * 0.9), 2.0 + k * 1.15, -3.0 - cos(a) * 0.9)
				var p1 := Vector3(s * (10.0 + sin(a2) * 7.0 + q * 0.9), 2.0 + (k + 1) * 1.15, -3.0 - cos(a2) * 0.9)
				var dir := p1 - p0
				var seg := Themes._mesh(root, _cyl(0.09, 0.09, dir.length() * 1.04, 6), chrome, (p0 + p1) * 0.5)
				seg.basis = Basis(Quaternion(Vector3.UP, dir.normalized()))
	var flips := []
	for s in [-1, 1]:
		var f := Node3D.new()
		f.position = Vector3(s * 10.5, -0.4, -2.2)
		root.add_child(f)
		Themes._mesh(f, _cyl(0.55, 0.55, 0.7, 16), Themes._std(Color("e8303a"), 0, 0.3), Vector3.ZERO, Vector3(PI / 2, 0, 0))
		Themes._mesh(f, BlockMesh.rounded(0.5, 0.2, 2), Themes._std(Color("f4efe6"), 0, 0.3), Vector3(-s * 1.4, 0, 0), Vector3.ZERO, Vector3(3.0, 0.7, 0.6))
		flips.append([f, s])
	var ball := Themes._mesh(root, _ball(0.62), chrome, Vector3(0, 0, -2.6))
	Themes._motes(root, 160, {"col": Color("ff8ad0"), "col2": Color("8ad8ff"), "size": 0.10, "power": 0.6, "drift": Vector3(0.0, 0.5, 0.0), "sway": 0.8})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in caps.size():
			var hit := maxf(0.0, sin((time * 1.6 + World.heat_t * 1.4) + i * 2.1)) ** 12
			(caps[i][1] as StandardMaterial3D).emission_energy_multiplier = 0.35 + 0.25 * heat + hit * 1.8 + beat * heat * 0.4
			(caps[i][0] as Node3D).scale = Vector3.ONE * (1.0 + hit * 0.06 + 0.02 * beat * heat)
		for f: Array in flips:
			f[0].rotation.z = f[1] * (0.5 - 1.0 * clampf(sin((time * 1.2 + World.heat_t) + f[1]) * 6.0 - 4.6, 0.0, 1.0))
		var u := fposmod((time * 0.10 + World.heat_t * 0.07), 2.0)
		var sd := -1.0 if u < 1.0 else 1.0
		var v := fposmod(u, 1.0)
		ball.position = Vector3(sd * (10.4 + sin(v * 3.2 - 0.4) * 7.0), 2.0 + v * 18.4, -2.6 - cos(v * 3.2 - 0.4) * 0.9))
	out.well = {"base": Color(0.028, 0.012, 0.065, 0.94), "line": Color("4a3a9a"), "style": 1, "line_w": 0.045}
	out.frame = {"base": Color("b8bcc8"), "glow": Color("ff4fb0"), "metal": 0.95, "rough": 0.15, "lit": 0.10}
	out.vignette = 0.3


static func _hive(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("1c0e02")
	env.ambient_light_color = Color("c88a3a")
	env.ambient_light_energy = 0.6
	env.glow_intensity = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color("6a3a08")
	env.fog_density = 0.010
	ThemesMore._reflect(env, Color("ffe0a0"), Color("a86a1a"), Color("3a1c04"))
	Themes._sun(root, Color("ffe2a8"), 1.2, Vector3(-44, 28, 0))
	var glow := Themes._omni(root, Color("ffae3a"), 2.0, Vector3(0, 4, 6), 22.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var hex := _cyl(1.0, 1.0, 1.4, 6)
	var xfs := []
	var cus := []
	for y in 17:
		for x in 26:
			var px := (x - 12.5) * 1.82 + (0.91 if y % 2 else 0.0)
			var py := -3.0 + y * 1.58
			var side := clampf((absf(px) - 7.0) / 12.0, 0.0, 1.0)
			xfs.append(Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, 0.0), Vector3(px, py, -9.5 + side * 4.0 + rng.randf() * 0.5)))
			cus.append(Color(rng.randf() * 0.3, rng.randf(), rng.randf(), 0))
	# the cylinder stands on its end: baked lying down, so its face is +z
	var lying := ArrayMesh.new()
	var arr := hex.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in vs.size():
		vs[i] = Vector3(vs[i].x, -vs[i].z, vs[i].y)
		ns[i] = Vector3(ns[i].x, -ns[i].z, ns[i].y)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_TANGENT] = null
	lying.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	for i in xfs.size():
		xfs[i] = Transform3D(Basis(), (xfs[i] as Transform3D).origin)
	Themes._multi(root, lying, _m("bg_comb"), xfs, cus)
	var honey := Themes._std(Color("e88a12"), 0.0, 0.08, Color("ff8a10"), 0.35)
	var drips := []
	for k in 12:                                                                        # honey running down
		var s := -1 if k % 2 else 1
		var d := Node3D.new()
		d.position = Vector3(s * (7.4 + rng.randf() * 12), 23.5, -4.5 - rng.randf() * 3)
		root.add_child(d)
		Themes._mesh(d, _cyl(0.28, 0.16, 1.0, 10), honey, Vector3(0, -0.5, 0))
		Themes._mesh(d, _ball(0.42, 12), honey, Vector3(0, -1.0, 0), Vector3.ZERO, Vector3(1, 1.4, 1))
		d.set_meta("h", 3.0 + rng.randf() * 8.0)
		drips.append(d)
	Themes._mesh(root, BlockMesh.rock(4, Vector3(44, 2.2, 14), 0.3, 12), Themes._std(Color("7a4a10"), 0, 0.5), Vector3(0, -3.4, -6))
	var bees := []
	for k in 9:
		var b := Node3D.new()
		root.add_child(b)
		var blk := Themes._std(Color("1a1208"), 0, 0.6)
		var yel := Themes._std(Color("ffc21a"), 0, 0.5, Color("ffa010"), 0.15)
		for q in 4:
			Themes._mesh(b, _ball(0.36 - 0.05 * absf(q - 1.3), 10), yel if q % 2 else blk, Vector3((q - 1.5) * 0.28, 0, 0), Vector3.ZERO, Vector3(0.8, 1, 1))
		for s in [-1, 1]:
			var w := Themes._mesh(b, Themes._quad(Vector2(0.34, 0.95)), _m("glow", {"col": Color("fff0d0"), "power": 0.45, "shape": 2, "beat_k": 0.0, "heat_k": 0.0}), Vector3(0, 0.45, s * 0.2), Vector3(s * 0.7, 0, 0.3))
			w.set_meta("s", s)
		bees.append(b)
	Themes._motes(root, 200, {"col": Color("ffd870"), "col2": Color("ff9a2a"), "size": 0.10, "power": 0.7, "drift": Vector3(0.1, 0.35, 0), "sway": 1.0})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		glow.light_energy = 1.7 + 0.7 * heat + 0.5 * beat * heat
		for d: Node3D in drips:
			d.scale = Vector3(1, float(d.get_meta("h")) * (0.8 + 0.2 * sin(time * 0.4 + d.position.x)) * (1.0 + 0.12 * heat), 1)
		for i in bees.size():
			var ph := (time * 0.5 + World.heat_t * 0.35) + i * 1.9
			var side := -1.0 if i % 2 else 1.0
			var was: Vector3 = bees[i].position
			bees[i].position = Vector3(side * (12.5 + sin(ph * 1.3 + i) * 4.5), 11 + sin(ph * 0.9 + i * 2.0) * 8.0, -2.5 + cos(ph * 1.7) * 1.8)
			bees[i].rotation.y = PI if bees[i].position.x < was.x else 0.0
			for w: Node3D in bees[i].get_children():
				if w.has_meta("s"):
					w.rotation.x = float(w.get_meta("s")) * (0.7 + 0.5 * sin(time * 60.0)))
	out.well = {"base": Color(0.055, 0.028, 0.006, 0.94), "line": Color("6a4410"), "style": 1, "line_w": 0.045}
	out.frame = {"base": Color("b0761c"), "glow": Color("ffb02a"), "metal": 0.0, "rough": 0.35, "lit": 0.10}
	out.vignette = 0.32


static func _garden(root: Node3D, env: Environment, out: Dictionary) -> void:
	Themes._sky(env, "sky_dusk", {}, 0.7)
	env.glow_intensity = 0.5
	Themes._sun(root, Color("ffd8b0"), 0.95, Vector3(-46, 30, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var green := []                      # the tufts, and what each is
	var gc := []
	var grow := func(at: Vector3, face: Vector3, size: float, kind: int, deep: float, far: float) -> void:
		var f := (face + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), 0.15)).normalized()
		var x := Vector3.UP.cross(f)
		x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT
		green.append(Transform3D(Basis(x, f.cross(x), f).scaled(Vector3.ONE * size), at))
		gc.append(Color(kind, deep, rng.randf(), far))
	# a round bush: tufts over the half of a ball that is seen, flowers among them
	var bush := func(c: Vector3, r: Vector3, n: int, size: float, flower: int, many: float, far: float) -> void:
		for k in n:
			var z := rng.randf_range(-0.1, 1.0)
			var a := rng.randf() * TAU
			var o := Vector3(cos(a) * sqrt(maxf(0.0, 1.0 - z * z)), sin(a) * sqrt(maxf(0.0, 1.0 - z * z)), z)
			var fl := rng.randf() < many
			var low := clampf(0.42 - o.y * 0.42, 0.0, 0.75)
			grow.call(c + o * r * (1.03 if fl else rng.randf_range(0.86, 1.02)), (o / r).normalized(), size * (0.8 if fl else 1.0) * rng.randf_range(0.8, 1.25), flower if fl else 0, low * (0.5 if fl else 1.0), far)
	# roses climb up both sides of the well and meet over it
	var arch: Array[Vector3] = []
	for k in 46:
		var y := -2.0 + k * 0.54
		arch.append(Vector3(6.35 + 0.28 * sin(y * 0.9), y, -3.0))
	for k in 15:
		var a := (k + 1) / 15.0 * PI * 0.5
		arch.append(Vector3(6.4 * cos(a), 22.9 + 3.9 * sin(a), -3.0))
	var wood := Themes._std(Color("2a1a12"), 0.0, 0.95)
	for s in [-1, 1]:
		for q: Vector3 in arch:
			var p := q * Vector3(s, 1, 1)
			for j in 9:
				var a := rng.randf() * TAU
				var d := rng.randf_range(0.35, 1.25)
				var o := Vector3(cos(a), sin(a) * 0.9, 0.0) * d
				grow.call(p + o + Vector3(0, 0, 0.5 - d * 0.5), Vector3(o.x, o.y, 1.1), rng.randf_range(0.75, 1.1), 0, clampf(0.45 - o.y * 0.3 - (0.3 if d < 0.6 else 0.0), 0.0, 0.7), 0.0)
			if rng.randf() < 0.55:
				var o := Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.5, 0.5), 0.75)
				grow.call(p + o, Vector3(o.x, 0.2, 1.4), rng.randf_range(1.3, 2.1), 1 if rng.randf() < 0.75 else 2, 0.0, 0.0)
		Themes._mesh(root, _cyl(0.16, 0.22, 26, 7), wood, Vector3(s * 6.6, 10.5, -3.7))
	# wisteria hangs from the arch
	for k in 9:
		var x := -6.4 + k * 1.6
		var top := 22.6 + 3.6 * sqrt(maxf(0.0, 1.0 - x * x / 49.0))
		var n := 7 + int(rng.randf() * 7)
		for j in n:
			for i in 2:
				grow.call(Vector3(x + rng.randf_range(-1, 1) * 0.42 * (1.0 - float(j) / n), top - j * 0.42, -2.4), Vector3(rng.randf_range(-1, 1), -0.3, 1.0), 1.5 * (1.0 - 0.5 * j / n), 4, 0.1, 0.0)
	# clipped hedges down both sides, bushes in flower before them
	for s in [-1, 1]:
		for k in 5:
			bush.call(Vector3(s * (10.2 + k * 3.6), 0.6 + (k % 2) * 0.5, -5.5 - k * 0.5), Vector3(2.5, 3.6 + (k % 2) * 0.8, 1.6), 150, 1.25, [1, 2, 3, 5, 2][(k + (0 if s < 0 else 2)) % 5], 0.16, 0.05 + 0.03 * k)
			bush.call(Vector3(s * (9.0 + k * 3.1), -1.6, -2.6 - k * 0.3), Vector3(1.7, 1.3, 1.1), 60, 0.9, [3, 5, 2, 1, 3][(k + (0 if s < 0 else 1)) % 5], 0.42, 0.0)
		bush.call(Vector3(s * 12.4, 8.4, -8.5), Vector3(2.1, 2.1, 2.0), 120, 1.2, 2, 0.05, 0.12)             # clipped into balls
		bush.call(Vector3(s * 12.4, 11.6, -8.5), Vector3(1.3, 1.3, 1.3), 60, 1.1, 2, 0.05, 0.12)
	for k in 9:                                                                              # the wood behind
		var x := -36.0 + k * 9.0
		bush.call(Vector3(x, 6.0 + 4.0 * sin(k * 2.4), -30), Vector3(6.4, 9.0, 3.0), 90, 3.6, 5, 0.04, 0.42)
	var bark := Themes._std(Color("2e1c16"), 0.0, 0.95)
	for t: Array in [[-15.5, -9.0, 1.05, 1], [17.5, -10.0, 1.15, -1]]:                       # two cherry trees, leaning in
		var p := Vector3(t[0], -2, t[1])
		var dir := Vector3(0.16 * t[3], 1, 0)
		for k in 7:
			var q: Vector3 = p + dir.normalized() * 2.4 * t[2]
			var seg := Themes._mesh(root, _cyl(0.62 - k * 0.07, 0.72 - k * 0.07, 2.6 * t[2], 9), bark, (p + q) * 0.5)
			seg.basis = Basis(Quaternion(Vector3.UP, (q - p).normalized()))
			p = q
			dir = (dir + Vector3(0.20 * t[3] * sin(k * 1.3), 0.05, 0.1 * cos(k * 2.0))).normalized()
			if k >= 3:
				bush.call(q + Vector3(rng.randf_range(-1.5, 1.5), 0.4, 0), Vector3(4.2, 2.1, 2.4), 190, 1.5, 5, 0.94, 0.06)
	var leaves := _m("verdure")
	Themes._multi(root, BlockMesh.tuft(9), leaves, green, gc)
	var lawn := _m("bg_lawn")
	Themes._mesh(root, Themes._quad(Vector2(110, 60)), lawn, Vector3(0, -2.0, -18), Vector3(-PI / 2, 0, 0))
	var red := Themes._std(Color("a8261a"), 0.0, 0.5, Color("7a1408"), 0.35)
	for s in [-1, 1]:                                                                        # a gate far back
		Themes._mesh(root, _cyl(0.7, 0.85, 20, 14), red, Vector3(s * 8.4, 7.5, -24))
	Themes._mesh(root, BlockMesh.box(Vector3(25, 1.3, 1.6)), red, Vector3(0, 18.4, -24))
	Themes._mesh(root, BlockMesh.box(Vector3(21, 0.9, 1.2)), red, Vector3(0, 15.0, -24))
	var stone := Themes._std(Color("5a5650"), 0.0, 0.9)
	var lan := []
	for d: Array in [[-9.6, 2.4, -2.0], [9.8, 2.4, -2.2], [-13.2, 7.0, -6.0], [15.2, 8.0, -7.0]]:
		var n := Node3D.new()
		n.position = Vector3(d[0], d[1], d[2])
		root.add_child(n)
		if d[1] < 5:                                                                          # of stone, standing
			Themes._mesh(n, _cyl(0.4, 0.6, 3.2, 8), stone, Vector3(0, -2.6, 0))
			Themes._mesh(n, _cyl(0.2, 1.5, 0.8, 6), stone, Vector3(0, 1.0, 0))
			Themes._mesh(n, _cyl(0.9, 0.7, 0.4, 6), stone, Vector3(0, -0.9, 0))
		else:                                                                                 # of paper, hung
			Themes._mesh(n, BlockMesh.box(Vector3(0.04, 10, 0.04)), bark, Vector3(0, 5.6, 0))
		var lamp := Themes._mesh(n, _ball(0.78, 14), Themes._std(Color("ffe2b0"), 0, 0.9, Color("ff9a3a"), 1.4), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.95, 1))
		lan.append([n, lamp.material_override])
	var bees := []
	var bc := []
	for k in 9:
		bees.append(Transform3D())
		bc.append(Color((k + 0.5) / 9.0, 0, 0, 0))
	var bee := _m("bee")
	Themes._multi(root, Themes._quad(Vector2.ONE), bee, bees, bc)
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-20, -10, -10), Vector3(40, 50, 20))
	Themes._motes(root, 150, {"col": Color("ffd890"), "col2": Color("ff9ab0"), "size": 0.15, "power": 0.6, "drift": Vector3(0.7, -0.8, 0.1), "sway": 1.1})
	var st := {"away": 0.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in lan.size():
			var f := 0.9 + 0.1 * sin(time * 6.0 + i * 2.0) * sin(time * 3.7)
			(lan[i][1] as StandardMaterial3D).emission_energy_multiplier = (1.2 + 0.55 * heat + 0.3 * beat * heat) * f
			if i >= 2:
				var q := Act.blast(3.0)
				lan[i][0].rotation.z = sin(time * 0.9 + i) * (0.04 + 0.04 * heat) + sin(World.boom_t * 4.2 + i) * 0.45 * q * q * World.boom_side
		st.away = Act.ease_to(st.away, 1.0 if World.boom_t < 3.0 or World.danger > 0.6 else 0.0, 1.4, 0.25)      # (they come back)
		bee.set_shader_parameter("away", st.away)
		leaves.set_shader_parameter("wind", World.danger * 0.8 + Act.blast(1.6)))
	# the stack near the top is a wind that strips the trees; a blast shakes them bare for a moment
	Act.weather(root, out, 420, {"col": Color("ffc4d0"), "col2": Color("ff7a98"), "size": 0.17, "power": 0.6, "drift": Vector3(9.0, -2.0, 0.6), "sway": 1.8, "centre": Vector3(0, 9, -3), "box": Vector3(44, 26, 14)}, func() -> float: return smoothstep(0.05, 0.9, World.danger))
	Act.shaken(root, out, Themes._quad(Vector2(0.55, 0.42)), 260, [[Vector3(-13, 13, -8), Vector3(5, 4, 3)], [Vector3(15, 13, -9), Vector3(5, 4, 3)], [Vector3(0, 25, -1.4), Vector3(7, 1.5, 0.4)]],
		{"col": Color("ff9ab0"), "col2": Color("ffd4dc"), "lit": 0.35, "grav": 9.0, "drag": 3.0, "out_": Vector3(7, 3, 6)}, -1.9, 4.5)
	out.dusk = Vector3(0.50, 0.42, 0.78)
	out.haze = Color(0.030, 0.045, 0.030)
	out.haze_k = 0.10
	out.grade = Vector4(0.06, 0.92, 0.22, 1.0)
	out.well = {"base": Color(0.022, 0.016, 0.024, 0.94), "line": Color("4a3a44"), "style": 2, "line_w": 0.026}
	out.frame = {"base": Color("4a2214"), "glow": Color("ff9a4a"), "metal": 0.0, "rough": 0.2, "lit": 0.10}
	out.vignette = 0.22


static func _disco(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("08020e")
	env.ambient_light_color = Color("7a5a9a")
	env.ambient_light_energy = 0.6
	env.glow_intensity = 0.8
	ThemesMore._reflect(env, Color("ffb0f0"), Color("4a3a9a"), Color("14041e"))
	Themes._sun(root, Color("fff0ff"), 0.9, Vector3(-46, -24, 0))
	var l1 := Themes._omni(root, Color("ff3fa0"), 2.0, Vector3(-9, 9, 5), 20.0)
	var l2 := Themes._omni(root, Color("3fb8ff"), 2.0, Vector3(9, 9, 5), 20.0)
	Themes._mesh(root, Themes._quad(Vector2(90, 50)), _m("curtain"), Vector3(0, 12, -18))
	Themes._mesh(root, Themes._quad(Vector2(100, 46)), _m("bg_dance"), Vector3(0, -1.8, -6), Vector3(-PI / 2, 0, 0))
	var hang := Node3D.new()
	hang.position = Vector3(-12.2, 17.6, -4.0)
	root.add_child(hang)
	Themes._mesh(hang, _cyl(0.06, 0.06, 8, 6), Themes._std(Color("303036"), 0.8, 0.3), Vector3(0, 6, 0))
	var mb := Themes._mesh(hang, _ball(2.5, 32), _m("mirrorball"))
	var black := Themes._std(Color("131218"), 0.1, 0.6)
	var cones := []
	for s in [-1, 1]:                                                                        # speaker stacks
		for k in 3:
			Themes._mesh(root, BlockMesh.rounded(0.5, 0.06, 1), black, Vector3(s * 14.6, 0.6 + k * 5.0, -4.5), Vector3.ZERO, Vector3(5.2, 4.8, 3.6))
			for q in 2:
				var c := Themes._mesh(root, _cyl(1.55 - q * 0.75, 0.6 - q * 0.25, 0.5, 24), Themes._std(Color("2a2832"), 0.2, 0.5), Vector3(s * (14.6 + (q - 0.5) * 2.0 * 0.0), 0.0 + k * 5.0 + q * 2.4, -2.6), Vector3(PI / 2, 0, 0))
				Themes._mesh(root, _ring(1.5 - q * 0.72, 1.72 - q * 0.75, 24), Themes._std(Color("c04aa0") if k % 2 else Color("4a80d0"), 0.3, 0.3, Color("ff3fb0") if k % 2 else Color("3f90ff"), 0.6), Vector3(s * 14.6, k * 5.0 + q * 2.4, -2.5), Vector3(PI / 2, 0, 0))
				cones.append(c)
	var beams := []
	for k in 8:
		var piv := Node3D.new()
		piv.position = Vector3(-21 + k * 6, 25, -10)
		root.add_child(piv)
		var c := Color.from_hsv(k / 8.0, 0.8, 1.0)
		Themes._mesh(piv, Themes._quad(Vector2(3.2, 32)), _m("glow", {"col": c, "power": 0.26, "shape": 1, "beat_k": 0.5, "heat_k": 0.35}), Vector3(0, -15, 0), Vector3(0, 0, PI))
		beams.append(piv)
	Themes._motes(root, 220, {"col": Color("ffd0ff"), "col2": Color("a0e0ff"), "size": 0.10, "power": 0.9, "drift": Vector3(0.3, -0.5, 0.0), "sway": 0.8})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		mb.rotation.y = (time * 0.4 + World.heat_t * 0.4)
		l1.light_color = Color.from_hsv(fposmod(time * 0.07 + 0.9, 1.0), 0.75, 1.0)
		l2.light_color = Color.from_hsv(fposmod(time * 0.07 + 0.55, 1.0), 0.75, 1.0)
		l1.light_energy = 1.6 + 0.7 * heat + 0.7 * beat * heat
		l2.light_energy = l1.light_energy
		for i in cones.size():
			cones[i].position.z = -2.6 + beat * (0.10 + 0.10 * heat)
		for i in beams.size():
			beams[i].rotation.z = sin((time * 0.5 + World.heat_t * 0.3) + i * 0.8) * 0.55)
	out.well = {"base": Color(0.022, 0.008, 0.034, 0.95), "line": Color("5a2a7a"), "style": 0, "line_w": 0.026}
	out.frame = {"base": Color("3a2a4a"), "glow": Color("ff4fd0"), "metal": 0.8, "rough": 0.15, "lit": 0.45}
	out.vignette = 0.32


static func _cathedral(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("06060c")
	env.ambient_light_color = Color("7a78a0")
	env.ambient_light_energy = 0.75
	env.glow_intensity = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color("16162a")
	env.fog_density = 0.010
	Themes._sun(root, Color("dfe0ff"), 0.8, Vector3(-48, -30, 0))
	var rose_l := Themes._omni(root, Color("9a7aff"), 1.6, Vector3(0, 18, 4), 26.0)
	var stone := _m("bg_stone")
	var pale := Themes._std(Color("77737e"), 0.0, 0.85)
	Themes._mesh(root, BlockMesh.box(Vector3(90, 60, 1)), Themes._std(Color("2a2a36"), 0.0, 1.0), Vector3(0, 14, -30))
	Themes._mesh(root, BlockMesh.box(Vector3(90, 1.4, 70)), Themes._std(Color("2a282c"), 0.0, 0.25), Vector3(0, -2.6, -16))
	Themes._mesh(root, Themes._quad(Vector2(27, 27)), _m("rosewindow"), Vector3(0, 19.0, -29))
	var lanc := []
	for s in [-1, 1]:
		for k in 3:
			lanc.append(Themes._mesh(root, Themes._quad(Vector2(6.4, 21)), _m("rosewindow", {"shape": 1}), Vector3(s * (15.5 + k * 8.2), 12.5, -27)))
		for k in 3:                                                                       # the piers and their arches
			var x: float = s * (9.6 + k * 0.0 + 2.0)
			var z := -4.0 - k * 8.0
			x = s * (10.8 + k * 2.8)
			Themes._mesh(root, _cyl(1.0, 1.0, 22, 12), pale, Vector3(x, 8.4, z))
			for q in 4:
				Themes._mesh(root, _cyl(0.36, 0.36, 22, 8), pale, Vector3(x + cos(q * PI / 2 + 0.78) * 1.0, 8.4, z + sin(q * PI / 2 + 0.78) * 1.0))
			Themes._mesh(root, _cyl(1.5, 1.2, 0.9, 12), pale, Vector3(x, 19.3, z))
			Themes._mesh(root, _cyl(1.3, 1.7, 1.4, 12), pale, Vector3(x, -1.8, z))
			for j in 9:
				var a := j / 9.0 * 1.35
				Themes._mesh(root, BlockMesh.box(Vector3(1.0, 2.3, 1.1)), pale, Vector3(x - s * (sin(a) * 13.0 - 0.0) * 0.85, 19.6 + (1.0 - cos(a)) * 0.0 + sin(a) * 8.0, z), Vector3(0, 0, s * (0.35 + a * 0.75)))
	var shafts := []
	for k in 5:
		shafts.append(Themes._mesh(root, Themes._quad(Vector2(3.6, 40)), _m("sunbeam", {"col": Color.from_hsv(0.62 + k * 0.09, 0.55, 1.0)}), Vector3(-11 + k * 5.5, 9, -10 - k), Vector3(0, 0, 0.34 - k * 0.05)))
	var flames := []
	for s in [-1, 1]:
		for k in 7:                                                                       # candles in a bank
			var h := 1.2 + 0.5 * ((k * 3) % 4)
			var p := Vector3(s * (7.6 + k * 0.85), -1.9 + h * 0.5, 0.6 - (k % 3) * 0.7)
			Themes._mesh(root, _cyl(0.2, 0.22, h, 10), Themes._std(Color("efe6d0"), 0, 0.6, Color("ffcf90"), 0.12), p)
			flames.append(Themes._mesh(root, Themes._quad(Vector2(0.9, 1.3)), _m("glow", {"col": Color("ffae4a"), "power": 1.1, "shape": 2, "beat_k": 0.2, "heat_k": 0.25}), p + Vector3(0, h * 0.5 + 0.35, 0.05)))
	var warm := Themes._omni(root, Color("ffa850"), 1.2, Vector3(-9, 0.5, 3), 12.0)
	var warm2 := Themes._omni(root, Color("ffa850"), 1.2, Vector3(9, 0.5, 3), 12.0)
	Themes._motes(root, 170, {"col": Color("ffe8c0"), "col2": Color("c0b8ff"), "size": 0.07, "power": 0.6, "drift": Vector3(0.1, 0.12, 0.0), "sway": 0.9})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		rose_l.light_color = Color.from_hsv(fposmod(0.70 + time * 0.02 + 0.06 * heat, 1.0), 0.5, 1.0)
		rose_l.light_energy = 1.3 + 0.9 * heat + 0.5 * beat * heat
		for i in flames.size():
			var f := 0.85 + 0.15 * sin(time * 9.0 + i * 2.3) * sin(time * 5.1 + i)
			flames[i].scale = Vector3(1, f * (1.0 + 0.22 * heat), 1)
		warm.light_energy = 1.0 + 0.5 * heat + 0.1 * sin(time * 8.0)
		warm2.light_energy = warm.light_energy)
	out.well = {"base": Color(0.014, 0.014, 0.026, 0.94), "line": Color("3a3a5a"), "style": 2, "line_w": 0.028}
	out.frame = {"base": Color("4a484e"), "glow": Color("9a8aff"), "metal": 0.0, "rough": 0.85, "lit": 0.05}
	var fp := []
	for s in [-1, 1]:
		fp.append([Vector3(0.85, 0.7, 2.0), Vector3(s * 5.28, 20.9, 0)])
		fp.append([Vector3(0.6, 1.2, 1.4), Vector3(s * 5.28, 21.8, 0)])
		fp.append([Vector3(0.85, 1.0, 2.0), Vector3(s * 5.28, -0.1, 0)])
	out.frame_parts = fp
	out.vignette = 0.4


static func _desert(root: Node3D, env: Environment, out: Dictionary) -> void:
	Themes._sky(env, "sky_desert", {}, 0.55)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_intensity = 0.25
	env.glow_hdr_threshold = 1.15
	var sun := Themes._sun(root, Color("ffe6bc"), 1.3, Vector3(-40, 36, 0))
	var pm := PlaneMesh.new()
	pm.size = Vector2(150, 90)
	pm.subdivide_width = 60
	pm.subdivide_depth = 40
	pm.orientation = PlaneMesh.FACE_Z
	Themes._mesh(root, pm, _m("dune"), Vector3(0, -2.6, -34), Vector3(-PI / 2, 0, 0))
	var sand := _m("bg_stone")
	var pal := Themes._std(Color("c89a62"), 0.0, 0.95)
	var pal2 := Themes._std(Color("a87a48"), 0.0, 0.95)
	for d: Array in [[-30.0, -52.0, 20.0], [26.0, -60.0, 26.0]]:                              # far pyramids
		Themes._mesh(root, _cyl(0.0, d[2], d[2] * 0.95, 4), pal2, Vector3(d[0], d[2] * 0.36, d[1]), Vector3(0, PI / 4, 0))
	for s in [-1, 1]:                                                                          # a colonnade, half buried
		for k in 3:
			var x: float = s * (11.6 + k * 4.2)
			var z := -4.0 - k * 4.5
			var h: float = [12.0, 18.0, 9.0][k] if s < 0 else [17.0, 8.0, 15.0][k]
			Themes._mesh(root, _cyl(1.05, 1.25, h, 16), pal, Vector3(x, -2.4 + h * 0.5, z))
			for q in int(h / 2.5):
				Themes._mesh(root, _ring(1.0, 1.32, 18), pal2, Vector3(x, -1.0 + q * 2.5, z))
			if h > 10:
				Themes._mesh(root, _cyl(1.9, 1.1, 1.3, 16), pal, Vector3(x, -2.0 + h, z))
	Themes._mesh(root, BlockMesh.box(Vector3(8.5, 1.5, 2.8)), pal, Vector3(-14.0, 15.6, -6.2), Vector3(0, 0, 0.06))
	var tr := Themes._std(Color("6a4624"), 0.0, 0.95)
	var leaf := []
	for d: Array in [[-9.4, -8.0, 10.5], [10.2, -9.0, 12.5], [21.0, -14.0, 15.0], [-22.5, -12.0, 13.0]]:     # palms
		for k in 8:
			Themes._mesh(root, _cyl(0.36 - k * 0.015, 0.44 - k * 0.015, d[2] / 8 * 1.06, 9), tr, Vector3(d[0] + sin(k * 0.25) * 0.9, -2 + (k + 0.5) * d[2] / 8, d[1]), Vector3(0, 0, -0.10 - k * 0.01))
		for k in 9:
			var piv := Node3D.new()
			piv.position = Vector3(d[0] + 0.9, -2 + d[2], d[1])
			piv.rotation = Vector3(0, k * TAU / 9, 0)
			root.add_child(piv)
			for q in 4:
				Themes._mesh(piv, BlockMesh.box(Vector3(1.5, 0.08, 0.85 - q * 0.17)), Themes._std(Color("4a7a30"), 0.0, 0.8), Vector3(0.7 + q * 1.25, 0.25 - q * q * 0.26, 0), Vector3(0, 0, 0.1 - q * 0.36))
			leaf.append(piv)
	var tiles := Themes.palette(19)
	tiles.append(Color("f6d8a0"))
	var layers := PackedVector3Array()
	for c: Color in tiles:
		c = c.srgb_to_linear()
		layers.append(Vector3(c.r, c.g, c.b))
	for k in 6:                                                                                # bottles, the seven sands laid in them
		var s := -1 if k % 2 else 1
		var jar := Node3D.new()
		jar.position = Vector3(s * (8.0 + k * 0.8), -1.4, 0.4 - (k % 3) * 1.4)
		root.add_child(jar)
		Themes._mesh(jar, _ball(0.95, 20), _m("sandart", {"sands": layers, "seed": k * 1.7}), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.15, 1))
		Themes._mesh(jar, _cyl(0.30, 0.36, 0.9, 14), _m("sandart", {"sands": layers, "seed": k * 1.7 + 0.9}), Vector3(0, 1.3, 0))
		Themes._mesh(jar, _cyl(0.27, 0.24, 0.34, 10), tr, Vector3(0, 1.85, 0))
	Themes._motes(root, 240, {"col": Color("ffe0a8"), "col2": Color("e8b070"), "size": 0.08, "power": 0.35, "drift": Vector3(2.4, 0.05, 0.2), "sway": 0.5})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		sun.light_color = Color("ffe6bc").lerp(Color("ffa060"), heat / 3.4)
		sun.light_energy = 1.3 + 0.06 * heat * beat
		for i in leaf.size():
			leaf[i].rotation.z = sin((time * 0.9 + World.heat_t * 0.5) + i * 0.7) * (0.05 + 0.04 * heat) + sin(time * 13.0 + i * 1.9) * 0.06 * World.danger - 0.16 * World.danger
		env.fog_density = 0.016 * World.danger)
	# the stack near the top is a sandstorm; a blast shakes the sand off the ruins
	env.fog_enabled = true
	env.fog_light_color = Color("c8864a")
	env.fog_density = 0.0
	env.fog_sky_affect = 0.0
	Act.weather(root, out, 800, {"col": Color("ffdca0"), "col2": Color("d89a58"), "size": 0.075, "power": 0.55, "drift": Vector3(26.0, -1.4, 1.5), "sway": 1.4, "centre": Vector3(0, 8, -2), "box": Vector3(46, 26, 14)}, func() -> float: return smoothstep(0.05, 0.9, World.danger))
	Act.shaken(root, out, BlockMesh.rock(4, Vector3.ONE * 0.24, 0.7, 4), 260, [[Vector3(-14, 14, -6), Vector3(4, 0.5, 1)], [Vector3(-11.6, 9, -4), Vector3(1, 0.5, 1)], [Vector3(16, 6, -8.5), Vector3(1, 0.5, 1)], [Vector3(11.6, 14, -4), Vector3(1, 0.5, 1)]],
		{"col": Color("c89a62"), "col2": Color("f0d0a0"), "grav": 15.0, "out_": Vector3(1.6, 0.6, 1.8)}, -2.4, 3.8)
	out.fear = Vector4(1.0, 0.62, 0.26, 0.8)
	out.dusk = Vector3(0.95, 0.42, 0.30)
	out.well = {"base": Color(0.165, 0.105, 0.070, 0.96), "line": Color("70502e"), "style": 0, "line_w": 0.022}
	out.frame = {"base": Color("c8965a"), "glow": Color("ff9a3a"), "metal": 0.0, "rough": 0.9, "lit": 0.0}
	var fp := []
	for s in [-1, 1]:
		for k in 8:
			fp.append([Vector3(0.6, 0.28, 1.8), Vector3(s * 5.27, 0.6 + k * 2.8, 0)])
	out.frame_parts = fp
	out.vignette = 0.18
