extends RefCounted
## VOLCANO ISLAND: carved logs, a face on each piece, on a lagoon at dusk; the mountain over it goes with the game.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.488, 0.075, 2)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rock(5, Vector3(0.55, 0.42, 0.5), 0.6, 4)


## A palm's leaf, l long, going out along x and down: its rib, and leaflets both sides (UV.x along it; UV.y 0 at the rib, 1 at a tip).
static func _frond(l: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(t: float) -> Vector3: return Vector3(t * l * (1.0 - 0.12 * t * t), l * (0.42 * t - 0.62 * t * t), 0)
	var add := func(p: Vector3, u: float, v: float) -> void:
		st.set_uv(Vector2(u, v))
		st.add_vertex(p)
	for i in 10:
		var a: Vector3 = at.call(i / 10.0)
		var b: Vector3 = at.call((i + 1) / 10.0)
		var w := 0.10 * (1.0 - i / 12.0)
		for q: Array in [[a, w], [b, w], [a, -w], [a, -w], [b, w], [b, -w]]:
			add.call(q[0] + Vector3(0, q[1] * 0.4, q[1]), i / 10.0, 0.0)
	for i in 20:
		var t := 0.10 + 0.88 * i / 19.0
		var a: Vector3 = at.call(t)
		var b: Vector3 = at.call(minf(t + 0.055, 1.0))
		var k := l * 0.40 * sin(PI * pow(t, 0.75) * 0.92) + 0.12
		for s in [-1, 1]:
			var tip := a + (b - a) * 3.4 + Vector3(0, -0.62 * k, s * k)
			var mid := (a + tip) * 0.5 + (b - a) * 0.75 + Vector3(0, 0.12 * k, 0)
			add.call(a, t, 0.05)
			add.call(mid, t, 0.6)
			add.call(b, t, 0.05)
			add.call(a, t, 0.05)
			add.call(tip, t, 1.0)
			add.call(mid, t, 0.6)
	st.generate_normals()
	return BlockMesh.finish(st)


## A trunk that bends: rings going up a curve.
static func _trunk(h: float, bend: float) -> ArrayMesh:
	var parts := []
	for i in 11:
		var t := i / 11.0
		var x0 := bend * t * t
		var x1 := bend * pow(t + 1.0 / 11.0, 2.0)
		var a := atan2(x1 - x0, h / 11.0)
		parts.append([Kit.cyl(0.36 - 0.17 * t, 0.27 - 0.13 * t, h / 11.0 * 1.12, 9), Transform3D(Basis(Vector3.BACK, -a), Vector3((x0 + x1) * 0.5, h * (t + 0.5 / 11.0), 0)), Color(0, 0, 0)])
	return BlockMesh.merge(parts)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("30141c")
	env.ambient_light_color = Color("c08a90")
	env.ambient_light_energy = 0.62
	env.glow_intensity = 0.55
	Themes._sun(root, Color("ffd0a0"), 1.25, Vector3(-38, -34, 0))
	var fire := Themes._omni(root, Color("ff6a2a"), 1.0, Vector3(6, 6, 6), 26.0)
	var back := Kit.backdrop(root, "volcano", {}, -60.0).material_override as ShaderMaterial
	var beach := Kit.m("volcano_beach")
	Kit.put(root, Themes._quad(Vector2(120, 34)), beach, Vector3(0, -3.0, -13.0), Vector3(-PI / 2, 0, 0))
	# palms, either side
	var bark := Themes._std(Color("5a3826"), 0.0, 0.9)
	var frond := Kit.m("volcano_frond")
	var xfs := []
	var cus := []
	var crowns := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for d: Array in [[-12.6, -5.0, 19.5, -6.4, 1.05], [-27.0, -10.0, 24.0, 3.0, 1.2], [14.6, -4.0, 9.4, 6.4, 0.8]]:
		Kit.put(root, _trunk(d[2], d[3]), bark, Vector3(d[0], -3.0, d[1]), Vector3.ZERO, Vector3(1.0, 1.0, 1.0))
		var top := Vector3(d[0] + d[3], -3.0 + d[2], d[1])
		crowns.append([top + Vector3(0, -0.4, 0), Vector3(0.6, 0.3, 0.5)])
		for k in 10:
			var a := TAU * k / 10.0 + rng.randf() * 0.4
			var s: float = d[4] * rng.randf_range(0.85, 1.12)
			var b := Basis(Vector3.UP, a) * Basis(Vector3.BACK, rng.randf_range(-0.25, 0.42))
			xfs.append(Transform3D(b.scaled_local(Vector3(s, s, s)), top))
			cus.append(Color(rng.randf(), rng.randf(), 0, 0))
		for k in 4:
			Kit.put(root, Kit.ball(0.34, 8), Themes._std(Color("6a4a22"), 0, 0.8), top + Vector3(cos(k * 1.6) * 0.42, -0.42, sin(k * 1.6) * 0.42))
	Themes._multi(root, _frond(6.0), frond, xfs, cus)
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-45, -6, -20), Vector3(90, 40, 30))
	# the posts
	var tikis := []
	for d: Array in [[-17.6, -4.2, 7.4, 1.5, "c8502a", "2a8a8a", 2, 0], [-22.8, -7.5, 11.5, 1.75, "d89a2a", "a83a5a", 3, 4], [18.0, -4.4, 8.4, 1.55, "2f8a9a", "d8702a", 2, 5], [23.4, -8.0, 12.0, 1.8, "8a4a9a", "d8a030", 3, 1]]:
		var m := Kit.m("volcano_tiki", {"col": Color(d[4]), "col2": Color(d[5]), "faces": float(d[6]), "first": float(d[7])})
		var n := Kit.node(root, Vector3(d[0], -3.0, d[1]))
		n.rotation.y = -0.045 * d[0] * 0.5
		var cy := Kit.cyl(1.0, 0.92, 1.0, 22)
		cy.rings = 1
		Kit.put(n, cy, m, Vector3(0, d[2] * 0.5, 0), Vector3.ZERO, Vector3(d[3], d[2], d[3]))
		tikis.append([n, m])
	# torches
	var torches := []
	var cane := Themes._std(Color("7a4c26"), 0.0, 0.8)
	for d: Array in [[-10.8, -2.2, 6.6, 1.0], [11.0, -2.2, 6.2, 1.0], [-20.4, -2.8, 8.6, 1.1], [21.0, -2.8, 8.2, 1.1]]:
		Kit.put(root, Kit.cyl(0.13, 0.10, d[2], 7), cane, Vector3(d[0], -3.0 + d[2] * 0.5, d[1]))
		Kit.put(root, Kit.cyl(0.42, 0.18, 0.9, 9), Themes._std(Color("3a2214"), 0.0, 0.7), Vector3(d[0], -3.0 + d[2] + 0.2, d[1]))
		var m := Kit.m("volcano_fire", {"seed_": d[0]})
		m.render_priority = -5
		Kit.put(root, Themes._quad(Vector2(3.6, 4.4) * float(d[3])), m, Vector3(d[0], -3.0 + d[2] + 2.3 * float(d[3]), d[1] + 0.1))
		torches.append(m)
	# a boat with an outrigger, drawn up in the shallows
	var boat := Kit.node(root, Vector3(-14.6, -2.4, -14.0))
	Kit.put(boat, Kit.ball(1.0, 16), Themes._std(Color("9a3a22"), 0.0, 0.6), Vector3.ZERO, Vector3.ZERO, Vector3(4.6, 0.75, 0.75))
	Kit.put(boat, Kit.ball(1.0, 16), Themes._std(Color("2a120c"), 0.0, 0.9), Vector3(0, 0.30, 0), Vector3.ZERO, Vector3(4.1, 0.52, 0.52))
	Kit.put(boat, Kit.ball(1.0, 10), cane, Vector3(0.2, -0.2, 2.6), Vector3.ZERO, Vector3(3.2, 0.25, 0.25))
	for x in [-1.4, 1.6]:
		Kit.put(boat, Kit.cyl(0.07, 0.07, 3.2, 5), cane, Vector3(x, 0.35, 1.3), Vector3(PI / 2 - 0.15, 0, 0))
	# a crab, about its business
	var crab := Kit.node(root, Vector3(13.0, -2.6, -1.6))
	var shell := Themes._std(Color("e8482a"), 0.0, 0.4)
	Kit.put(crab, Kit.ball(0.62, 14), shell, Vector3(0, 0.35, 0), Vector3.ZERO, Vector3(1.25, 0.62, 0.85))
	var legs := []
	for s in [-1, 1]:
		Kit.put(crab, Kit.cyl(0.04, 0.04, 0.42, 5), shell, Vector3(s * 0.22, 0.80, 0.25))
		Kit.put(crab, Kit.ball(0.11, 8), Themes._std(Color("1a1010"), 0, 0.2), Vector3(s * 0.22, 1.02, 0.27))
		var claw := Kit.node(crab, Vector3(s * 0.85, 0.45, 0.35))
		Kit.put(claw, Kit.ball(0.32, 10), shell, Vector3(s * 0.12, 0.22, 0.0), Vector3(0, 0, -s * 0.5), Vector3(0.8, 1.3, 0.6))
		legs.append([claw, s, -1])
		for k in 3:
			var l := Kit.node(crab, Vector3(s * 0.62, 0.32, 0.22 - 0.26 * k))
			Kit.put(l, Kit.cyl(0.05, 0.03, 0.75, 5), shell, Vector3(s * 0.28, -0.08, 0), Vector3(0, 0, s * 1.15))
			legs.append([l, s, k])
	Themes._motes(root, 130, {"col": Color("ffb050"), "col2": Color("ffe0a0"), "size": 0.08, "power": 0.8, "drift": Vector3(0.4, 0.5, 0.1), "sway": 1.0})
	Act.weather(root, out, 420, {"col": Color("ff5a1a"), "col2": Color("ffc050"), "size": 0.14, "power": 1.9, "drift": Vector3(-2.2, -3.6, 0.5), "sway": 1.5, "centre": Vector3(0, 9, -3), "box": Vector3(44, 28, 14)},
		func() -> float: return maxf(maxf(World.drive, World.danger * 0.7), Act.blast(3.6)))
	Act.shaken(root, out, Kit.ball(0.42, 8), 16, crowns, {"col": Color("6a4422"), "col2": Color("8a9a3a"), "lit": 0.1, "grav": 24.0, "out_": Vector3(4, 3, 3)}, -2.7, 3.2)
	Act.shaken(root, out, BlockMesh.rock(3, Vector3.ONE * 0.42, 0.6, 4), 90, [[Vector3(16, 24, -8), Vector3(12, 3, 5)], [Vector3(-14, 27, -8), Vector3(9, 3, 5)]],
		{"col": Color("ff5a14"), "col2": Color("401408"), "lit": 1.4, "grav": 20.0, "out_": Vector3(-5, 2, 4)}, -2.9, 3.0)
	var pass_ := Kit.m("pass_volcano")
	var st := {"blow": 0.0, "erupt": 0.0, "walk": 0.0, "x": 0.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var dt := World.dt
		var bang := Act.blast(2.4)
		st.erupt = Act.ease_to(st.erupt, maxf(World.drive * 0.85, 1.0 if World.boom_t < 1.8 else 0.0), 3.5, 0.45)
		for m: ShaderMaterial in [back, pass_, beach]:
			m.set_shader_parameter("erupt", st.erupt)
		frond.set_shader_parameter("erupt", st.erupt)
		back.set_shader_parameter("bang", bang * bang)
		pass_.set_shader_parameter("bang", bang * bang)
		back.set_shader_parameter("sink", World.level)
		beach.set_shader_parameter("wave", sin(minf(World.boom_t * 1.4, PI)) if World.boom_t < 2.3 else 0.0)
		st.blow = lerpf(st.blow, bang * 0.6 + World.clear * 0.25 + 0.05 * World.drive, 1.0 - exp(-dt * 6.0))
		frond.set_shader_parameter("blow", st.blow)
		var low := (1.0 - 0.8 * World.over) * (1.0 - 0.6 * World.hush)
		for i in torches.size():
			(torches[i] as ShaderMaterial).set_shader_parameter("power", (0.72 + 0.13 * heat + 0.12 * beat * heat * 0.5 + 0.9 * World.clear + 0.5 * World.drive) * low)
			(torches[i] as ShaderMaterial).set_shader_parameter("lean", st.blow * 1.6 * World.boom_side)
		# the posts drum with it
		for i in tikis.size():
			var n: Node3D = tikis[i][0]
			var up := maxf(0.0, sin(World.boom_t * 6.0 - i * 0.4)) * exp(-World.boom_t * 1.8) * 2.0 if World.boom_t < 3.0 else 0.0
			n.position.y = -3.0 + up + 0.45 * World.drive * beat * (1.0 if i % 2 else 0.55)
			n.rotation.z = (0.03 + 0.05 * World.drive) * sin(time * 2.0 + World.heat_t * 1.2 + i * 2.0) + 0.04 * World.danger * sin(time * 27.0 + i)
			(tikis[i][1] as ShaderMaterial).set_shader_parameter("fire", (0.35 + 0.55 * heat + 0.45 * beat * heat * 0.5 + 1.5 * bang + World.danger) * low)
		boat.position.y = -2.35 + 0.14 * sin(time * 0.9)
		boat.rotation = Vector3(0.04 * sin(time * 1.1), 0.12, 0.03 * sin(time * 0.8 + 1.0) + 0.25 * bang * sin(World.boom_t * 6.0))
		# the crab runs to where it likes it, a stretch at a time; a bang, and it ducks
		var go := sin(time * 0.35) * 2.6
		var want: float = 14.6 + (go if absf(sin(time * 0.35 * 3.0)) > 0.4 else st.x)
		st.x = lerpf(st.x, want - 14.6, 1.0 - exp(-dt * 2.0))
		st.walk += absf(want - 14.6 - st.x) * dt * 14.0
		crab.position.x = 14.6 + st.x
		crab.position.y = -2.6 - 0.35 * clampf(bang * 3.0, 0.0, 1.0)
		for l: Array in legs:
			(l[0] as Node3D).rotation.z = (l[1] * (0.25 * sin(st.walk * 6.0 + l[2] * 2.0 + l[1]))) if l[2] >= 0 else l[1] * (0.1 - 0.5 * (0.5 + 0.5 * sin(time * 3.0)) * clampf(heat * 0.4 + World.danger, 0.0, 1.0))
		fire.light_energy = 0.9 + 0.5 * heat + 0.4 * beat * heat * 0.5 + 5.0 * st.erupt * (0.8 + 0.2 * sin(time * 13.0)) + 2.0 * World.clear)
	Kit.behind(root)
	out.pass = pass_
	out.pass_well = true
	out.take = 1
	out.dusk = Vector3(0.78, 0.66, 0.95)
	out.fear = Vector4(1.0, 0.46, 0.34, 0.8)
	out.haze = Color("2a1420")
	out.haze_k = 0.16
	out.well = {"base": Color(0.026, 0.014, 0.024, 0.95), "line": Color("6a3a3a"), "style": 1, "line_w": 0.04}
	out.frame = {"base": Color("8a5630"), "glow": Color("ff7a2a"), "metal": 0.0, "rough": 0.85, "lit": 0.10}
	out.frame_parts = Kit.sides(6, 1.2, 3.7, Vector3(0.62, 0.42, 1.75), 5.28)
	out.vignette = 0.26
	out.grade = Vector4(0.12, 0.92, 0.26, 1.0)
