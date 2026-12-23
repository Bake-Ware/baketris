extends RefCounted
## NEON ARCADE: a dark room of cabinets that play games nobody has ever played, a claw machine, tubes along the walls, a carpet that
## shines under the black light. The blocks are marquee signs with bulbs chasing round each whole piece.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.49, 0.045, 1)


static func chunk_mesh(_t: int) -> Mesh:                   # it pays out: tokens
	return Kit.cyl(0.62, 0.62, 0.16, 12)


const PROFILE := [Vector2(0.24, 0.0), Vector2(0.24, 0.40), Vector2(0.36, 0.445), Vector2(0.36, 0.475), Vector2(0.15, 0.535), Vector2(0.03, 0.80), Vector2(0.20, 0.835), Vector2(0.225, 0.965), Vector2(0.17, 1.0), Vector2(-0.28, 1.0), Vector2(-0.28, 0.0)]
const PARTS := [0, 1, 1, 2, 3, 1, 5, 1, 8]


## One cabinet, a unit high, facing +z. UV2.x: which part, in twentieths.
static func _cabinet() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const W := 0.225
	var quad := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, part: int) -> void:      # a b along the bottom, c d back along the top
		var n := (b - a).cross(d - a).normalized()
		var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		var v := [a, b, c, d]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_uv(uv[k])
			st.set_uv2(Vector2(part / 20.0, 0))
			st.add_vertex(v[k])
	for i in PARTS.size():
		var p: Vector2 = PROFILE[i]
		var q: Vector2 = PROFILE[i + 1]
		quad.call(Vector3(-W, p.y, p.x), Vector3(W, p.y, p.x), Vector3(W, q.y, q.x), Vector3(-W, q.y, q.x), PARTS[i])
	var poly := PackedVector2Array()                       # the sides stand out a little beyond the front of it
	for p: Vector2 in PROFILE:
		poly.append(Vector2(p.x + (0.022 if p.x > 0.0 else 0.0), p.y))
	var tri := Geometry2D.triangulate_polygon(poly)
	for s: float in [-1.0, 1.0]:
		for x: float in [W, W + 0.022]:
			for k in tri:
				st.set_normal(Vector3(s, 0, 0))
				st.set_uv(Vector2(poly[k].x + 0.3, poly[k].y))
				st.set_uv2(Vector2(9 / 20.0, 0))
				st.add_vertex(Vector3(s * x, poly[k].y, poly[k].x))
		for i in PARTS.size():                             # and a strip of light runs down their edge
			var p := poly[i]
			var q := poly[i + 1]
			var a := Vector3(s * W, p.y, p.x)
			var b := Vector3(s * (W + 0.022), p.y, p.x)
			var c := Vector3(s * (W + 0.022), q.y, q.x)
			var d := Vector3(s * W, q.y, q.x)
			if s > 0:
				quad.call(a, b, c, d, 13)
			else:
				quad.call(b, a, d, c, 13)
	var parts := [[BlockMesh.finish(st), Transform3D(), Color(0, 0, 0)]]
	var m := SurfaceTool.new()
	m.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	# (merge would write one UV2 over all of it: the same by hand, its own kept)
	var add := func(mesh: Mesh, x: Transform3D, part: int, uv: Vector2, from: int) -> int:
		var arr := BlockMesh.points(mesh)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in vs.size():
			m.set_normal(arr[Mesh.ARRAY_NORMAL][i] if part < 0 else (x.basis * (arr[Mesh.ARRAY_NORMAL][i] as Vector3)).normalized())
			m.set_uv(arr[Mesh.ARRAY_TEX_UV][i] if part < 0 else uv)
			m.set_uv2(arr[Mesh.ARRAY_TEX_UV2][i] if part < 0 else Vector2(part / 20.0, 0))
			m.add_vertex(x * vs[i])
		var ix: Variant = arr[Mesh.ARRAY_INDEX]
		if ix != null and ix.size() > 0:
			for i: int in ix:
				m.add_index(from + i)
		else:
			for i in vs.size():
				m.add_index(from + i)
		return from + vs.size()
	base = add.call(parts[0][0], Transform3D(), -1, Vector2.ZERO, base)
	base = add.call(Kit.cyl(0.008, 0.008, 0.055, 6), Transform3D(Basis(), Vector3(-0.10, 0.535, 0.262)), 10, Vector2.ZERO, base)
	base = add.call(Kit.ball(0.024, 10), Transform3D(Basis(), Vector3(-0.10, 0.572, 0.262)), 11, Vector2.ZERO, base)
	for k in 4:
		var at := Vector3(0.02 + 0.045 * k, 0.512 + 0.006 * (k % 2), 0.255 - 0.022 * (k % 2))
		base = add.call(Kit.cyl(0.014, 0.014, 0.016, 8), Transform3D(Basis(Vector3.RIGHT, 0.28), at), 12, Vector2((k + 0.5) / 5.0, 0.5), base)
	return BlockMesh.finish(m)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("0c0418")
	env.ambient_light_color = Color("8060c0")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.60
	env.glow_strength = 1.05
	env.glow_hdr_threshold = 0.90
	Themes._sun(root, Color("ff90d0"), 0.5, Vector3(-44, 24, 0), false)
	var cab := Kit.m("arcade_cab")
	var room := []
	for d: Array in [[0, Vector2(70, 60), Vector3(0, -2.4, -20), Vector3(-PI / 2, 0, 0)], [1, Vector2(60, 27), Vector3(-22.5, 10.5, -20), Vector3(0, PI / 2, 0)], [1, Vector2(60, 27), Vector3(22.5, 10.5, -20), Vector3(0, -PI / 2, 0)],
			[2, Vector2(50, 60), Vector3(0, 23.2, -20), Vector3(PI / 2, 0, 0)], [3, Vector2(50, 27), Vector3(0, 10.5, -48), Vector3.ZERO]]:
		var m := Kit.m("arcade_room", {"what": d[0]})
		Themes._mesh(root, Themes._quad(d[1]), m, d[2], d[3])
		room.append(m)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var xfs := []
	var cus := []
	var n := 0
	for s: float in [-1.0, 1.0]:
		for k in 8:
			if s > 0 and k == 1:                              # (the claw stands here)
				continue
			var h := 11.4 * rng.randf_range(0.93, 1.05)
			var turn := -s * (0.72 - 0.0 * k)
			xfs.append(Transform3D(Basis(Vector3.UP, turn + rng.randf_range(-0.05, 0.05)).scaled(Vector3(h * 0.98, h, h)), Vector3(s * (17.9 - 0.10 * k), -2.4, -4.4 - 5.1 * k)))
			cus.append(Color(([0, 3, 7, 5, 2, 4, 6, 1][k] if s < 0 else [1, 0, 2, 6, 3, 7, 0, 4][k]) / 8.0 + 0.06, rng.randf(), rng.randf(), 0))
			n += 1
	for k in 6:                                                # an island back to back down the middle, far off
		xfs.append(Transform3D(Basis().scaled(Vector3.ONE * 10.5), Vector3(-13.0 + 5.2 * k, -2.4, -34.0)))
		cus.append(Color((n * 3 % 8 + 0.5) / 8.0, rng.randf(), rng.randf(), 0))
		n += 1
	Themes._multi(root, _cabinet(), cab, xfs, cus)
	var signs := []
	for d: Array in [[0, "ff3a80", "ffb030", -21.6, 14.6, -9.5, 7.4], [2, "40b8ff", "ff50d0", -21.6, 20.4, -17.0, 6.6], [4, "ffd040", "ff4070", -21.6, 14.0, -23.0, 6.4],
			[1, "30f0c0", "ff4060", 21.6, 15.0, -9.5, 7.2], [3, "ff60c0", "80ff60", 21.6, 20.6, -17.0, 6.8], [0, "60a0ff", "ff60a0", 21.6, 14.0, -24.0, 6.4]]:
		var m := Kit.m("arcade_sign", {"what": d[0], "a": Color(d[1]), "b": Color(d[2]), "sd": float(signs.size())})
		m.render_priority = -5                             # (under the plates and their text)
		Themes._mesh(root, Themes._quad(Vector2(d[6], d[6])), m, Vector3(d[3], d[4], d[5]), Vector3(0, -signf(d[3]) * 0.95, 0))
		signs.append(m)
	var claw := _claw(root, Vector3(16.4, -2.4, -9.6), rng)
	# stools before them, a cup left on one
	var seat := Themes._std(Color("c01848"), 0.0, 0.35, Color("50081c"), 0.6)
	var leg := Themes._std(Color("9088a8"), 0.7, 0.3, Color("302848"), 0.6)
	for d: Array in [[-12.6, -3.8], [-11.6, -10.5], [11.8, -4.6]]:
		Kit.put(root, Kit.cyl(1.0, 1.0, 0.45, 20), seat, Vector3(d[0], 1.9, d[1]))
		Kit.put(root, Kit.cyl(0.13, 0.13, 4.0, 8), leg, Vector3(d[0], -0.2, d[1]))
		Kit.put(root, Kit.cyl(0.25, 0.95, 0.25, 16), leg, Vector3(d[0], -2.2, d[1]))
	Themes._motes(root, 150, {"col": Color("ff70d0"), "col2": Color("60c0ff"), "size": 0.10, "power": 0.45, "drift": Vector3(0.15, 0.18, 0.0), "sway": 1.4})
	Act.weather(root, out, 320, {"col": Color("ffd040"), "col2": Color("ff60d0"), "size": 0.20, "power": 1.4, "drift": Vector3(0.3, -7.0, 0.4), "sway": 0.6, "square": true, "centre": Vector3(0, 9, -4), "box": Vector3(42, 28, 14)}, func() -> float: return World.drive)
	# a blast knocks the coins out of them
	Act.shaken(root, out, Kit.cyl(0.42, 0.42, 0.10, 12), 170, [[Vector3(-14.5, 2.0, -3.5), Vector3(3, 1.5, 1)], [Vector3(14.5, 2.0, -4.0), Vector3(3, 1.5, 1)], [Vector3(-12.0, 2.0, -10.0), Vector3(2, 1.5, 2)], [Vector3(12.0, 2.0, -10.0), Vector3(2, 1.5, 2)]],
		{"col": Color("ffc030"), "col2": Color("ffe890"), "lit": 0.55, "grav": 24.0, "rough": 0.25, "out_": Vector3(6, 15, 7)}, -2.3, 3.8)
	var st := {"boom": -1.0, "win": -1.0, "drive": -1.0, "danger": -1.0}
	out.pass = Kit.m("pass_arcade")
	var all := room + signs + [cab]
	out.tick.append(func(time: float, _heat: float, _beat: float) -> void:
		var b := minf(World.boom_t, 9.0)
		if b != st.boom:
			st.boom = b
			for m: ShaderMaterial in all:
				m.set_shader_parameter("boom_", b)
		if World.clear != st.win:
			st.win = World.clear
			cab.set_shader_parameter("win", clampf(World.clear * 3.0, 0.0, 1.0))
		if absf(World.danger - st.danger) > 0.01:
			st.danger = World.danger
			cab.set_shader_parameter("danger", World.danger)
		if absf(World.drive - st.drive) > 0.002:
			st.drive = World.drive
			for m: ShaderMaterial in all:
				m.set_shader_parameter("drive", World.drive)
			out.pass.set_shader_parameter("drive", World.drive)
		_claw_tick(claw, time))
	out.pass_well = true
	out.take = 4
	out.haze = Color(0.040, 0.012, 0.070)
	out.haze_k = 0.10
	out.grade = Vector4(0.05, 0.86, 0.30, 1.0)
	out.dusk = Vector3(0.72, 0.66, 1.05)
	out.well = {"base": Color(0.014, 0.007, 0.030, 0.95), "line": Color("3a1c70"), "style": 0, "line_w": 0.024}
	out.frame = {"base": Color("1a0c30"), "glow": Color("ff3ab0"), "metal": 0.4, "rough": 0.25, "lit": 1.3}
	out.frame_only = [[Vector3(0.10, 21.0, 0.2), Vector3(-5.10, 10.2, 0.5)], [Vector3(0.10, 21.0, 0.2), Vector3(5.10, 10.2, 0.5)], [Vector3(10.4, 0.10, 0.2), Vector3(0, -0.09, 0.5)]]
	var post := _bulbs(true)
	out.on_well = [post]
	out.vignette = 0.28


## The well is a marquee too: a dark trough round it, bulbs that chase up both sides.
static func _bulbs(_on: bool) -> Node3D:
	var n := Node3D.new()
	var m := Kit.m("arcade_bulbs")
	for s: float in [-1.0, 1.0]:
		Themes._mesh(n, Themes._quad(Vector2(0.62, 22.0)), m, Vector3(s * 5.47, 10.3, 0.30), Vector3(0, 0, 0 if s < 0 else PI))
	Themes._mesh(n, Themes._quad(Vector2(0.62, 11.56)), m, Vector3(0, -0.45, 0.30), Vector3(0, 0, PI / 2))
	return n


## A claw machine: a glass case of soft things, the claw over them that never holds on to one.
static func _claw(root: Node3D, at: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var n := Kit.node(root, at)
	n.rotation.y = -0.62
	var body := Themes._std(Color("701048"), 0.2, 0.4, Color("400828"), 0.8)
	var steel := Themes._std(Color("c8c0d8"), 0.7, 0.25, Color("504860"), 0.7)
	Kit.put(n, Kit.box(5.2, 4.2, 4.6), body, Vector3(0, 2.1, 0))
	Kit.put(n, Kit.box(5.2, 1.6, 4.6), body, Vector3(0, 11.0, 0))
	var arrow := Kit.m("arcade_sign", {"what": 4, "a": Color("ffd040"), "b": Color("ff70c0"), "sd": 7.0})
	arrow.render_priority = -5
	Kit.put(n, Themes._quad(Vector2(5.0, 1.4)), arrow, Vector3(0, 11.0, 2.35))
	for x: float in [-2.5, 2.5]:
		for z: float in [-2.2, 2.2]:
			Kit.put(n, Kit.box(0.2, 6.2, 0.2), steel, Vector3(x, 7.2, z))
	Kit.put(n, Themes._quad(Vector2(5.0, 6.0)), Kit.m("glow", {"col": Color("ff80e0"), "power": 0.16, "beat_k": 0.5}), Vector3(0, 7.2, -2.1))
	var xfs := []
	var cus := []
	for k in 34:
		var r := rng.randf_range(0.45, 0.75)
		var x := rng.randf_range(-2.0, 2.0)
		var z := rng.randf_range(-1.8, 1.8)
		xfs.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.9, 0.9), rng.randf_range(-0.7, 0.7))).scaled(Vector3.ONE * r), Vector3(x, 4.5 + rng.randf() * 1.3 + 0.2 * (z + 1.8) * -0.5, z)))
		cus.append(Color(rng.randf(), rng.randf(), rng.randf(), 0))
	var plush := Kit.ball(1.0, 14)
	var toy := BlockMesh.merge([[plush, Transform3D(Basis(), Vector3.ZERO), Color(0, 0, 0)], [plush, Transform3D(Basis.from_scale(Vector3.ONE * 0.38), Vector3(-0.62, 0.78, 0)), Color(0, 0, 0)], [plush, Transform3D(Basis.from_scale(Vector3.ONE * 0.38), Vector3(0.62, 0.78, 0)), Color(0, 0, 0)],
		[plush, Transform3D(Basis.from_scale(Vector3(0.42, 0.32, 0.25)), Vector3(0, -0.12, 0.84)), Color(0.5, 0, 0)], [plush, Transform3D(Basis.from_scale(Vector3.ONE * 0.12), Vector3(-0.33, 0.22, 0.88)), Color(1, 0, 0)], [plush, Transform3D(Basis.from_scale(Vector3.ONE * 0.12), Vector3(0.33, 0.22, 0.88)), Color(1, 0, 0)]])
	Themes._multi(n, toy, Kit.m("arcade_toy"), xfs, cus)
	var arm := Kit.node(n, Vector3(0, 10.2, 0))
	Kit.put(arm, Kit.cyl(0.07, 0.07, 6.0, 6), steel, Vector3(0, 3.0, 0))
	Kit.put(arm, Kit.ball(0.42, 12), steel, Vector3.ZERO)
	var fingers := []
	for k in 3:
		var f := Kit.node(arm)
		f.rotation = Vector3(0, TAU * k / 3.0 + 0.4, 0)
		var g := Kit.node(f)
		Kit.put(g, Kit.box(0.14, 1.0, 0.10), steel, Vector3(0, -0.45, 0.45), Vector3(-0.75, 0, 0))
		Kit.put(g, Kit.box(0.14, 0.8, 0.10), steel, Vector3(0, -1.05, 0.55), Vector3(0.6, 0, 0))
		fingers.append(g)
	var toy1 := Kit.put(arm, plush, Themes._std(Color("50d8ff"), 0, 0.9, Color("1a5878"), 0.8), Vector3(0, -1.2, 0), Vector3.ZERO, Vector3.ONE * 0.5)
	return {"arm": arm, "fingers": fingers, "toy": toy1}


static func _claw_tick(c: Dictionary, time: float) -> void:
	var u := fposmod(time * 0.14, 1.0)                         # over, down, shut, up, along, and it slips
	var lap := floorf(time * 0.14)
	var a := sin(lap * 2.4) * 1.5
	var b := sin((lap + 1.0) * 2.4) * 1.5
	var down := smoothstep(0.28, 0.42, u) * (1.0 - smoothstep(0.52, 0.66, u))
	var x := lerpf(a, b, smoothstep(0.0, 0.25, u))
	var shut := smoothstep(0.42, 0.50, u) * (1.0 - smoothstep(0.80, 0.83, u))
	var arm: Node3D = c.arm
	arm.position = Vector3(x, 9.7 - 3.6 * down, 0.5 * sin(lap))
	arm.rotation.z = 0.10 * sin(time * 2.3) * (1.0 - down) + sin(World.boom_t * 9.0) * 0.5 * Act.blast(1.6)
	for f: Node3D in c.fingers:
		f.rotation.x = lerpf(-0.45, 0.10, shut)
	var held := smoothstep(0.47, 0.50, u)
	var fall := maxf(0.0, u - 0.82) / 0.14
	(c.toy as Node3D).position.y = -1.15 - 20.0 * fall * fall
	(c.toy as Node3D).visible = held > 0.5 and fall < 0.55
