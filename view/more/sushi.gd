extends RefCounted
## SUSHI BAR: whole pieces of it, seven kinds, over a counter with a belt and a canal that boats come down; a tank, lanterns, a cat that
## beckons; the evening on the paper screens behind.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.488, 0.12, 3)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rounded(0.40, 0.39, 2)                  # (a grain of rice, near enough, once it is thrown)


## A hull: ribs along x, each a U; its ends drawn up to a point.
static func _hull(l: float, w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ribs := []
	for i in 13:
		var u := i / 6.0 - 1.0
		var k := pow(maxf(1.0 - pow(absf(u), 2.4), 0.0), 0.7)
		var up := 0.55 * pow(absf(u), 3.0) * h
		var rib := []
		for j in 7:
			var a := PI * j / 6.0
			rib.append(Vector3(u * l * 0.5, up + h * (1.0 - sin(a)) - h * 0.5 + (h * 0.25 * (1.0 - k)) * sin(a), -cos(a) * w * 0.5 * maxf(k, 0.04)))
		ribs.append(rib)
	for i in 12:
		for j in 6:
			BlockMesh._quad(st, ribs[i][j], ribs[i][j + 1], ribs[i + 1][j + 1], ribs[i + 1][j])
		BlockMesh._quad(st, ribs[i][0] - Vector3(0, h * 0.3, 0), ribs[i + 1][0] - Vector3(0, h * 0.3, 0), ribs[i + 1][6] - Vector3(0, h * 0.3, 0), ribs[i][6] - Vector3(0, h * 0.3, 0))      # its deck
	st.generate_normals()
	return BlockMesh.finish(st)


static func _x(at: Vector3, s := Vector3.ONE, ry := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, ry).scaled_local(s), at)


static func _part(k: int) -> Color:
	return Color(k * 0.1 + 0.001, 0, 0)


## One piece of nigiri at a place: rice, fish, sometimes a belt.
static func _nigiri(parts: Array, at: Vector3, s: float, ry := 0.0, belt := false) -> void:
	parts.append([BlockMesh.rounded(0.5, 0.28, 2), _x(at + Vector3(0, 0.20 * s, 0), Vector3(1.0, 0.42, 0.52) * s, ry), _part(1)])
	parts.append([BlockMesh.rounded(0.5, 0.36, 3), _x(at + Vector3(0, 0.45 * s, 0), Vector3(1.22, 0.26, 0.60) * s, ry), _part(2)])
	if belt:
		parts.append([BlockMesh.rounded(0.5, 0.2, 1), _x(at + Vector3(0, 0.32 * s, 0), Vector3(0.22, 0.60, 0.64) * s, ry), _part(3)])


static func _plate() -> ArrayMesh:
	var parts := [[Kit.cyl(0.95, 0.62, 0.14, 22), _x(Vector3(0, 0.07, 0)), _part(0)]]
	_nigiri(parts, Vector3(0, 0.12, -0.27), 0.92, 0.22)
	_nigiri(parts, Vector3(0.05, 0.12, 0.30), 0.92, 0.22, true)
	return BlockMesh.merge(parts)


static func _boat() -> ArrayMesh:
	var parts := [[_hull(5.4, 1.9, 0.8), Transform3D(), _part(4)]]
	parts.append([Kit.cyl(0.06, 0.08, 1.7, 6), _x(Vector3(-1.9, 1.0, 0)), _part(4)])
	parts.append([Kit.box(0.10, 0.10, 1.5), _x(Vector3(-1.9, 1.5, 0)), _part(4)])
	for q: Array in [[-1.0, 0.32], [-0.1, 0.36], [0.8, 0.30]]:
		_nigiri(parts, Vector3(q[0], 0.14, q[1]), 0.86, 0.45, q[0] < -0.5)
	for q: Array in [[-0.7, -0.30], [0.3, -0.34], [1.3, -0.05]]:
		parts.append([Kit.cyl(0.32, 0.32, 0.5, 14), _x(Vector3(q[0], 0.40, q[1])), _part(3)])
		parts.append([Kit.cyl(0.28, 0.28, 0.06, 14), _x(Vector3(q[0], 0.66, q[1])), _part(1)])
		parts.append([Kit.ball(0.15, 10), _x(Vector3(q[0], 0.68, q[1])), _part(2)])
	parts.append([Kit.cyl(0.0, 0.55, 0.9, 3), Transform3D(Basis(Vector3.RIGHT, 0.2).scaled_local(Vector3(1, 1.2, 0.12)), Vector3(1.9, 0.85, 0.1)), _part(5)])
	return BlockMesh.merge(parts)


## The cat that beckons: its paw goes with the beat.
static func _cat(root: Node3D, at: Vector3) -> Dictionary:
	var c := Kit.node(root, at)
	var fur := Themes._std(Color("fff4e2"), 0.0, 0.32)
	var ink := Themes._std(Color("241a18"), 0.0, 0.35)
	var rust := Themes._std(Color("d8762a"), 0.0, 0.35)
	var red := Themes._std(Color("c8201a"), 0.0, 0.4)
	var gold := Themes._std(Color("f0b030"), 0.7, 0.28, Color("ff9a20"), 0.25)
	Kit.put(c, Kit.ball(1.25, 22), fur, Vector3(0, 1.1, 0), Vector3.ZERO, Vector3(1.0, 1.05, 0.9))
	var head := Kit.node(c, Vector3(0, 2.75, 0.1))
	Kit.put(head, Kit.ball(1.12, 22), fur, Vector3.ZERO, Vector3.ZERO, Vector3(1.12, 0.92, 0.95))
	Kit.put(head, Kit.ball(0.5, 14), rust, Vector3(0.62, 0.55, 0.30), Vector3.ZERO, Vector3(1.0, 0.75, 0.95))
	for s in [-1, 1]:
		Kit.put(head, Kit.cyl(0.0, 0.46, 0.85, 4), fur if s < 0 else rust, Vector3(s * 0.72, 0.95, 0.0), Vector3(0, PI / 4, -s * 0.30))
		Kit.put(head, Kit.cyl(0.0, 0.26, 0.5, 4), red, Vector3(s * 0.70, 0.90, 0.22), Vector3(0, PI / 4, -s * 0.30))
		for k in 3:
			Kit.put(head, Kit.box(0.62, 0.025, 0.025), ink, Vector3(s * 0.92, -0.16 + 0.13 * k, 0.72), Vector3(0, s * 0.55, s * (k - 1) * 0.14))
		Kit.put(c, Kit.ball(0.36, 12), fur, Vector3(s * 0.62, 0.15, 0.80), Vector3.ZERO, Vector3(1.0, 0.7, 1.3))
	var eyes := []
	for s in [-1, 1]:
		var e := Kit.node(head, Vector3(s * 0.43, 0.14, 0.93))
		Kit.put(e, Kit.ball(0.20, 12), ink, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.15, 0.5))
		Kit.put(e, Kit.ball(0.065, 8), fur, Vector3(0.06, 0.08, 0.10))
		eyes.append(e)
	Kit.put(head, Kit.ball(0.10, 8), red, Vector3(0, -0.10, 1.06))
	Kit.put(c, Kit.ring(0.78, 1.0, 22), red, Vector3(0, 1.98, 0.08))
	Kit.put(c, Kit.ball(0.24, 12), gold, Vector3(0, 1.82, 1.0))
	Kit.put(c, Kit.cyl(0.52, 0.52, 0.12, 20), gold, Vector3(0.30, 0.95, 1.10), Vector3(1.35, 0, 0.12), Vector3(0.78, 1, 1.15))
	var arm := Kit.node(c, Vector3(-1.02, 1.75, 0.35))
	Kit.put(arm, Kit.ball(0.34, 12), fur, Vector3(0, 0.62, 0), Vector3.ZERO, Vector3(1.0, 2.3, 1.0))
	Kit.put(arm, Kit.ball(0.40, 12), fur, Vector3(0, 1.36, 0.08))
	return {"root": c, "head": head, "arm": arm, "eyes": eyes}


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("120604")
	env.ambient_light_color = Color("b08468")
	env.ambient_light_energy = 0.55
	env.glow_intensity = 0.5
	Themes._sun(root, Color("ffe2bc"), 1.15, Vector3(-46, 26, 0))
	var glow := Themes._omni(root, Color("ff6a30"), 2.4, Vector3(0, 13, 5), 26.0)
	var back := Kit.backdrop(root, "sushi", {}, -16.0).material_override as ShaderMaterial
	var wood := Themes._std(Color("6a3416"), 0.0, 0.45)
	var pale := Themes._std(Color("b8743c"), 0.0, 0.5)
	# the canal, between two rails of cedar; a counter behind it with the belt on top
	var water := Kit.m("sushi_water")
	Kit.put(root, Themes._quad(Vector2(60, 5.0)), water, Vector3(0, -1.5, -2.4), Vector3(-PI / 2, 0, 0))
	Kit.put(root, Kit.box(60, 0.7, 0.55), pale, Vector3(0, -1.45, 0.35))
	Kit.put(root, Kit.box(60, 0.9, 0.5), pale, Vector3(0, -1.2, -5.1))
	Kit.put(root, Kit.box(60, 3.6, 0.4), wood, Vector3(0, 0.4, -5.5))
	for k in 16:
		Kit.put(root, Kit.box(0.10, 3.4, 0.14), pale, Vector3(-22.5 + k * 3.0, 0.5, -5.25))
	Kit.put(root, Kit.box(60, 0.35, 0.5), pale, Vector3(0, 2.15, -5.5))
	Kit.put(root, Themes._quad(Vector2(60, 2.5)), Kit.m("sushi_belt", {"speed": -0.7, "fast": -0.45}), Vector3(0, 2.15, -7.0), Vector3(-PI / 2, 0, 0))
	Kit.put(root, Kit.box(60, 0.5, 0.4), pale, Vector3(0, 2.25, -8.4))
	# what comes down them
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var xfs := []
	var cus := []
	for k in 16:
		xfs.append(_x(Vector3(0, 2.2, -7.0), Vector3.ONE * 1.12, 0.0))
		cus.append(Color(fmod(k * 0.43 + 0.05, 1.0), (k + 0.18 * rng.randf()) / 16.0, rng.randf(), 0.0))
	var plates := Kit.m("sushi_dish", {"len": 54.0, "speed": -0.7, "fast": -0.45})
	Themes._multi(root, _plate(), plates, xfs, cus)
	xfs = []
	cus = []
	for k in 5:
		xfs.append(_x(Vector3(0, -1.15, -2.1 - 0.9 * (k % 2)), Vector3.ONE * 1.15, 0.0))
		cus.append(Color(fmod(k * 0.29 + 0.02, 1.0), (k + 0.2 * rng.randf()) / 5.0, rng.randf(), 1.0))
	var boats := Kit.m("sushi_dish", {"len": 54.0, "speed": 1.1, "fast": 0.55})
	Themes._multi(root, _boat(), boats, xfs, cus)
	for n in root.get_children():
		if n is MultiMeshInstance3D:
			(n as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-32, -6, -12), Vector3(64, 24, 16))
	# the tank in the wall, on its shelf
	var tank := Kit.m("sushi_tank")
	Kit.put(root, Themes._quad(Vector2(9.2, 6.8)), tank, Vector3(-20.4, 10.0, -8.2), Vector3(0, 0.14, 0))
	Kit.put(root, Kit.box(10.6, 0.45, 2.4), wood, Vector3(-20.4, 6.35, -8.6))
	# and the cat on hers
	Kit.put(root, Kit.box(8.2, 0.45, 2.8), wood, Vector3(19.6, 6.9, -8.0))
	Kit.put(root, Kit.box(5.0, 0.35, 2.0), Themes._std(Color("8a1c14"), 0.0, 0.5), Vector3(19.6, 7.3, -7.8))
	var cat := _cat(root, Vector3(19.6, 7.5, -7.6))
	(cat.root as Node3D).scale = Vector3.ONE * 1.45
	(cat.root as Node3D).rotation.y = -0.30
	# lanterns, and the curtain
	var lamps := []
	for d: Array in [[-17.2, 17.3, -3.4, 1.0], [17.0, 17.6, -3.4, 1.0], [-22.4, 18.6, -7.0, 0.9], [22.4, 18.9, -7.0, 0.9], [-9.6, 20.6, -5.0, 0.8], [9.4, 20.9, -5.0, 0.8]]:
		var n := Kit.node(root, Vector3(d[0], d[1] + 4.5, d[2]))
		Kit.put(n, Kit.cyl(0.03, 0.03, 4.0, 5), wood, Vector3(0, -1.6, 0))
		var m := Kit.m("sushi_lamp", {"seed_": d[0] * 3.0})
		Kit.put(n, Kit.ball(1.0, 26), m, Vector3(0, -4.7, 0), Vector3.ZERO, Vector3(1.45, 1.55, 1.45) * float(d[3]))
		Kit.put(n, Kit.cyl(0.16, 0.02, 1.0, 6), Themes._std(Color("c8301c"), 0.0, 0.7), Vector3(0, -4.7 - 2.05 * float(d[3]), 0))
		lamps.append([n, m, d[0]])
	var cloth := Kit.m("sushi_cloth")
	for s in [-1, 1]:
		var pm := PlaneMesh.new()
		pm.size = Vector2(12.0, 4.2)
		pm.orientation = PlaneMesh.FACE_Z
		pm.subdivide_width = 19
		pm.subdivide_depth = 8
		Kit.put(root, pm, cloth, Vector3(s * 19.0, 22.0, -5.6))
	Kit.put(root, Kit.cyl(0.14, 0.14, 60, 8), pale, Vector3(0, 24.0, -5.6), Vector3(0, 0, PI / 2))
	var steams := []
	for d: Array in [[-15.5, 6.4, -4.4, 6.0, 9.0, 0.3], [16.4, 6.0, -4.4, 6.5, 9.0, 1.7], [-24.5, 8.0, -9.0, 7.0, 12.0, 4.0]]:
		var m := Kit.m("steam", {"col": Color("ffeadc"), "power": 0.34, "seed_": d[5], "lean": 0.10 * signf(d[0])})
		m.render_priority = -4
		Kit.put(root, Themes._quad(Vector2(d[3], d[4])), m, Vector3(d[0], d[1], d[2]))
		steams.append(m)
	var grill := []
	for sd in [-1, 1]:
		var m := Kit.m("flames", {"wide": 5.0, "seed_": sd * 3.0 + 4.0})
		m.render_priority = -5
		var g := Kit.put(root, Themes._quad(Vector2(24, 13)), m, Vector3(sd * 19.5, 8.4, -9.4))
		g.visible = false
		grill.append([g, m])
	Themes._motes(root, 90, {"col": Color("ffb070"), "col2": Color("ffe6c0"), "size": 0.08, "power": 0.5, "drift": Vector3(0.2, 0.5, 0.0), "sway": 0.7})
	# all out: the grill spits; four lines: chopsticks, rice and leaves jump off the counter
	Act.weather(root, out, 300, {"col": Color("ff6a1a"), "col2": Color("ffd070"), "size": 0.13, "power": 2.0, "drift": Vector3(0.8, 6.5, 0.4), "sway": 1.4}, func() -> float: return World.drive)
	Act.shaken(root, out, BlockMesh.rounded(0.16, 0.15, 1), 260, [[Vector3(-14, 2.6, -3.5), Vector3(6, 0.3, 1.5)], [Vector3(14, 2.6, -3.5), Vector3(6, 0.3, 1.5)]],
		{"col": Color("fff6e4"), "col2": Color("f0dcc0"), "lit": 0.35, "grav": 24.0, "out_": Vector3(5, 26, 5)}, -1.6, 2.6)
	var pass_ := Kit.m("pass_sushi")
	var st := {"t": 0.0, "blow": 0.0, "look": Vector2.ZERO, "dart": 0.0, "side": 1.0, "boom": 99.0, "drive": -1.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var dt := clampf(time - st.t, 0.0, 0.05)
		st.t = time
		var boom := Act.blast(1.5)
		if World.boom_t < st.boom:
			st.side = World.boom_side
		st.boom = World.boom_t
		var cut := Act.blast(1.05)
		pass_.set_shader_parameter("cut", cut)
		pass_.set_shader_parameter("side_", st.side)
		if absf(World.drive - st.drive) > 0.001:
			st.drive = World.drive
			for m: ShaderMaterial in [pass_, back, water]:
				m.set_shader_parameter("drive", World.drive)
			for l: Array in lamps:
				(l[1] as ShaderMaterial).set_shader_parameter("drive", World.drive)
			for m: ShaderMaterial in steams:
				m.set_shader_parameter("power", 0.34 + 0.25 * World.drive)
			for g: Array in grill:
				(g[0] as Node3D).visible = World.drive > 0.01
				(g[1] as ShaderMaterial).set_shader_parameter("power", World.drive * 0.8)
		back.set_shader_parameter("boom", boom)
		water.set_shader_parameter("wave", boom)
		boats.set_shader_parameter("wave", boom)
		var hop := maxf(0.0, sin(minf(World.boom_t, 1.0) * PI)) * (1.0 if World.boom_t < 1.0 else 0.0)
		plates.set_shader_parameter("hop", hop)
		boats.set_shader_parameter("hop", hop * 0.8)
		st.blow = lerpf(st.blow, maxf(boom, 0.30 * World.drive + 1.6 * World.clear), 1.0 - exp(-dt * 7.0))
		cloth.set_shader_parameter("blow", st.blow)
		for i in lamps.size():
			var l: Array = lamps[i]
			(l[0] as Node3D).rotation.z = sin(time * 1.1 + i * 1.3) * 0.035 + sin(World.boom_t * 5.2 + i) * 0.42 * boom * World.boom_side + 0.05 * World.drive * sin(time * 5.0 + i)
			(l[1] as ShaderMaterial).set_shader_parameter("dim", (1.0 - 0.7 * World.over) * (1.0 - 0.5 * World.hush))
		var to := Vector2(clampf(World.piece_x / 5.0, -1.0, 1.0), clampf((World.piece_y - 10.0) / 10.0, -1.0, 1.0))
		st.look = (st.look as Vector2).lerp(to, 1.0 - exp(-dt * 7.0))
		tank.set_shader_parameter("look", st.look)
		st.dart += (boom * 2.4 + World.clear * 1.5) * dt
		tank.set_shader_parameter("dart", st.dart)
		tank.set_shader_parameter("near", World.danger)
		# the cat beckons; near the top she waves with all she has, a blast spins her head round
		var wave := time * 2.4 + World.heat_t * 1.3 + World.danger_t * 6.0
		(cat.arm as Node3D).rotation.x = -0.15 + 0.42 * sin(wave) * (1.0 + 0.4 * World.drive) + 0.10 * beat * heat
		var h: Node3D = cat.head
		h.rotation.y = 0.28 * (st.look as Vector2).x - 0.25 + TAU * smoothstep(0.05, 1.0, World.boom_t) * (1.0 if World.boom_t < 1.0 else 0.0)
		h.rotation.x = -0.16 * (st.look as Vector2).y
		h.rotation.z = 0.06 * sin(time * 0.8) + 0.05 * sin(time * 31.0) * World.danger
		(cat.root as Node3D).position.y = 7.5 + 1.6 * maxf(0.0, sin(minf(World.boom_t, 0.7) / 0.7 * PI)) * (1.0 if World.boom_t < 0.7 else 0.0)
		var blink := 0.12 if fmod(time, 4.3) < 0.12 else 1.0
		for e: Node3D in cat.eyes:
			e.scale = Vector3(1.0 + 0.35 * World.danger, blink * (1.0 + 0.35 * World.danger), 1.0)
		glow.light_energy = 2.2 + 0.4 * heat + 0.4 * beat * heat + 3.0 * World.clear + 2.0 * World.drive)
	Kit.behind(root)
	out.pass = pass_
	out.pass_well = true
	out.take = 6
	out.soft_frame = true
	out.dusk = Vector3(0.74, 0.62, 0.92)
	out.haze = Color("2a1208")
	out.dust = Color("fff0dc")
	out.well = {"base": Color(0.026, 0.012, 0.009, 0.95), "line": Color("6a3a20"), "style": 0, "line_w": 0.022}
	out.frame = {"base": Color("a8602c"), "glow": Color("ff7a30"), "metal": 0.0, "rough": 0.42, "lit": 0.10}
	out.frame_parts = [[Vector3(0.85, 0.34, 1.9), Vector3(-5.3, 20.9, 0)], [Vector3(0.85, 0.34, 1.9), Vector3(5.3, 20.9, 0)], [Vector3(12.8, 0.3, 2.6), Vector3(0, -0.72, 0)]]
	out.vignette = 0.32
	out.grade = Vector4(0.14, 0.86, 0.32, 1.0)
