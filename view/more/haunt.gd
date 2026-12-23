extends RefCounted
## HAUNTED MANSION: the hall of an old house at night. Two flights of stairs, the family on the walls, whose eyes go with the piece, a suit
## of armour that nobody is in, a clock with its own idea of time, candles. The blocks are those who never moved out.

const T := 1.0 / 20.0                                      # (a part's number in UV2: haunt_wood.gdshader)
const FLOOR := -2.8
const STEPS := 12


static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.49, 0.13, 3, 5)


static func chunk_mesh(_t: int) -> Mesh:                   # what is left of a ghost: a drop of it
	return Kit.ball(0.5, 10)


static func _x(at: Vector3, s := Vector3.ONE, r := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(r) * Basis.from_scale(s), at)


static func _post(parts: Array, at: Vector3, h: float, r: float) -> void:             # turned on a lathe
	parts.append([Kit.cyl(r * 0.55, r * 0.55, h, 8), _x(at + Vector3(0, h * 0.5, 0)), Color(0, 0, 0)])
	parts.append([Kit.ball(r, 8), _x(at + Vector3(0, h * 0.34, 0), Vector3(1, 1.9, 1)), Color(0, 0, 0)])
	parts.append([Kit.cyl(r * 0.95, r * 0.95, h * 0.05, 8), _x(at + Vector3(0, h * 0.64, 0)), Color(0, 0, 0)])


static func _stairs(parts: Array, s: float) -> void:
	for k in STEPS:
		var x := 6.4 + 1.05 * (k + 0.5)
		var y := 8.6 - 0.95 * (k + 1)
		parts.append([Kit.box(1.05, 0.95, 4.4), _x(Vector3(s * x, y - 0.475, -7.6)), Color(3 * T, 0, 0)])
		parts.append([Kit.box(1.22, 0.13, 4.7), _x(Vector3(s * (x + 0.06), y + 0.02, -7.55)), Color(0, 0, 0)])
		parts.append([Kit.box(1.24, 0.10, 3.0), _x(Vector3(s * (x + 0.07), y + 0.09, -7.6)), Color(1 * T, 0, 0)])
		parts.append([Kit.box(0.08, 0.92, 3.0), _x(Vector3(s * (x + 0.54), y - 0.45, -7.6)), Color(1 * T, 0, 0)])
		_post(parts, Vector3(s * x, y + 0.08, -5.45), 2.5, 0.17)
	var a := atan2(0.95, 1.05)
	var l := STEPS * sqrt(1.05 * 1.05 + 0.95 * 0.95)
	parts.append([Kit.box(l, 0.26, 0.46), _x(Vector3(s * 12.7, 5.55, -5.45), Vector3.ONE, Vector3(0, 0, -s * a)), Color(0, 0, 0)])
	parts.append([Kit.box(l, 0.55, 0.22), _x(Vector3(s * 12.7, 2.55, -5.36), Vector3.ONE, Vector3(0, 0, -s * a)), Color(0, 0, 0)])
	# the post at its foot
	var f := Vector3(s * 19.6, FLOOR, -5.45)
	parts.append([Kit.box(1.0, 4.0, 1.0), _x(f + Vector3(0, 2.0, 0)), Color(0, 0, 0)])
	parts.append([Kit.box(1.3, 0.3, 1.3), _x(f + Vector3(0, 4.1, 0)), Color(0, 0, 0)])
	parts.append([Kit.box(1.3, 0.5, 1.3), _x(f + Vector3(0, 0.25, 0)), Color(0, 0, 0)])


## The side of a flight, down to the floor.
static func _side(s: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	st.set_uv2(Vector2(3 * T, 0))
	var v := [Vector3(s * 6.4, 8.0, -5.42), Vector3(s * 6.4, FLOOR, -5.42), Vector3(s * 18.3, FLOOR, -5.42)]
	for k: int in ([0, 1, 2] if s < 0 else [0, 2, 1]):
		st.add_vertex(v[k])
	return BlockMesh.finish(st)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("06090c")
	env.ambient_light_color = Color("90a8b0")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.65
	env.glow_strength = 1.05
	env.glow_hdr_threshold = 0.90
	Themes._sun(root, Color("ffd8a0"), 0.5, Vector3(-44, 24, 0), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 70
	var wall := Kit.m("haunt_wall")
	var floor_ := Kit.m("haunt_wall", {"what": 1})
	Themes._mesh(root, Themes._quad(Vector2(100, 60)), wall, Vector3(0, 16, -10))
	Themes._mesh(root, Themes._quad(Vector2(100, 22)), floor_, Vector3(0, FLOOR, 0), Vector3(-PI / 2, 0, 0))
	var wood := Kit.m("haunt_wood")
	var parts := []
	for s: float in [-1.0, 1.0]:
		_stairs(parts, s)
		parts.append([_side(s), Transform3D(), Color(3 * T, 0, 0)])
		parts.append([Kit.cyl(0.05, 0.05, 2.2, 6), _x(Vector3(s * 19.6, 2.4, -5.45)), Color(2 * T, 0, 0)])            # three arms with candles on the post
		parts.append([Kit.ring(0.72, 0.84, 24), _x(Vector3(s * 19.6, 2.3, -5.45), Vector3.ONE, Vector3(PI / 2, 0, 0)), Color(2 * T, 0, 0)])
		for x: float in [17.0, 24.4]:                                                                                   # brackets by the big picture
			parts.append([Kit.ball(0.42, 12), _x(Vector3(s * x, 6.9, -9.8), Vector3(1, 1.6, 0.4)), Color(2 * T, 0, 0)])
			parts.append([Kit.ring(0.45, 0.57, 18), _x(Vector3(s * x, 6.7, -9.3), Vector3.ONE, Vector3(0, 0, PI / 2)), Color(2 * T, 0, 0)])
			parts.append([Kit.cyl(0.42, 0.15, 0.25, 12), _x(Vector3(s * x, 7.25, -8.8)), Color(2 * T, 0, 0)])
	parts.append([Kit.box(12.8, 0.7, 4.6), _x(Vector3(0, 8.25, -7.6)), Color(0, 0, 0)])                              # the landing
	parts.append([Kit.box(12.8, 0.26, 0.46), _x(Vector3(0, 11.2, -5.45)), Color(0, 0, 0)])
	for k in 13:
		_post(parts, Vector3(-6.0 + k, 8.6, -5.45), 2.5, 0.17)
	# the chandelier
	var ch := Vector3(0, 25.4, -2.5)
	parts.append([Kit.ring(3.3, 3.55, 36), _x(ch), Color(2 * T, 0, 0)])
	parts.append([Kit.ring(1.6, 1.8, 28), _x(ch + Vector3(0, 1.8, 0)), Color(2 * T, 0, 0)])
	parts.append([Kit.cyl(0.08, 0.08, 14.0, 6), _x(ch + Vector3(0, 7.5, 0)), Color(2 * T, 0, 0)])
	parts.append([Kit.ball(0.6, 14), _x(ch + Vector3(0, 0.2, 0), Vector3(1, 1.4, 1)), Color(2 * T, 0, 0)])
	for k in 8:
		var a := TAU * k / 8.0
		parts.append([Kit.cyl(0.05, 0.05, 3.0, 5), _x(ch + Vector3(cos(a) * 2.55, 0.95, sin(a) * 2.55), Vector3.ONE, Vector3(0, -a, 0.74)), Color(2 * T, 0, 0)])
		parts.append([Kit.cyl(0.30, 0.12, 0.22, 10), _x(ch + Vector3(cos(a) * 3.42, 0.15, sin(a) * 3.42)), Color(2 * T, 0, 0)])
	Kit.put(root, BlockMesh.merge(parts), wood)
	# the family
	var paint := Kit.m("haunt_portrait")
	var xfs := []
	var cus := []
	for d: Array in [[-20.7, 15.2, 8.4, 0.10], [20.7, 15.2, 8.4, 0.35], [-11.6, 16.0, 5.4, 0.60], [11.6, 16.0, 5.4, 0.85]]:
		xfs.append(Transform3D(Basis.from_scale(Vector3(d[2], d[2] * 1.24, 1)), Vector3(d[0], d[1], -9.75)))
		cus.append(Color(d[3], rng.randf(), 0, 0))
	Themes._multi(root, Themes._quad(Vector2.ONE), paint, xfs, cus)
	var window := Kit.m("haunt_window")
	Kit.put(root, Themes._quad(Vector2.ONE), window, Vector3(0, 18.2, -9.8), Vector3.ZERO, Vector3(8.4, 12.2, 1))
	# the clock: its case, its front
	var cl := Kit.m("haunt_clock")
	var cn := Kit.node(root, Vector3(14.6, FLOOR, -2.6))
	cn.rotation.y = -0.22
	Kit.put(cn, BlockMesh.merge([[Kit.box(3.0, 10.0, 1.6), _x(Vector3(0, 5.0, 0)), Color(0, 0, 0)], [Kit.box(3.6, 0.5, 2.0), _x(Vector3(0, 10.1, 0)), Color(0, 0, 0)], [Kit.box(3.5, 0.8, 1.9), _x(Vector3(0, 0.4, 0)), Color(0, 0, 0)],
		[Kit.cyl(1.55, 1.55, 1.7, 28), _x(Vector3(0, 10.2, 0), Vector3(1, 1, 0.62), Vector3(PI / 2, 0, 0)), Color(0, 0, 0)], [Kit.ball(0.36, 12), _x(Vector3(0, 11.7, 0.1), Vector3(1, 1.5, 1)), Color(2 * T, 0, 0)],
		[Kit.ball(0.28, 12), _x(Vector3(-1.5, 10.7, 0.3), Vector3(1, 1.5, 1)), Color(2 * T, 0, 0)], [Kit.ball(0.28, 12), _x(Vector3(1.5, 10.7, 0.3), Vector3(1, 1.5, 1)), Color(2 * T, 0, 0)]]), wood)
	Kit.put(cn, Themes._quad(Vector2(3.0, 10.0)), cl, Vector3(0, 5.0, 0.82))
	var kn := _armour(root, wood)
	# candles
	xfs = []
	cus = []
	var fxf := []
	var fcu := []
	var add := func(at: Vector3, h: float, w: float) -> void:
		var r := rng.randf()
		xfs.append(Transform3D(Basis.from_scale(Vector3(w, h, w)), at))
		fxf.append(Transform3D(Basis.from_scale(Vector3.ONE * clampf(w * 11.0, 2.4, 3.6)), at + Vector3(0, h + 0.36, 0.05)))
		cus.append(Color(r, rng.randf(), 0, 0))
		fcu.append(Color(r, h + 0.36, 0, 0))
	for s: float in [-1.0, 1.0]:
		for x: float in [-0.8, 0.0, 0.8]:
			add.call(Vector3(s * 19.6 + x, 2.3 if x != 0.0 else 3.4, -5.45), 0.95, 0.16)
		for x: float in [17.0, 24.4]:
			add.call(Vector3(s * x, 7.3, -8.8), 1.3, 0.22)
		for k in 7:                                                                                             # a crowd of them on the floor in front
			add.call(Vector3(s * (16.2 + 0.72 * k * (0.6 if k % 2 else 0.52)), FLOOR + 0.5, 1.2 + 0.8 * (k * 3 % 4) * 0.6), [2.6, 1.5, 2.0, 0.9, 2.9, 1.2, 1.7][k], [0.30, 0.24, 0.26, 0.30, 0.24, 0.32, 0.22][k])
		for k: int in [2, 5, 8]:
			add.call(Vector3(s * (6.9 + 1.05 * k), 8.6 - 0.95 * (k + 1) + 0.15, -5.95), 0.8, 0.17)
	for k in 8:
		var a := TAU * k / 8.0
		add.call(ch + Vector3(cos(a) * 3.42, 0.25, sin(a) * 3.42), 1.2, 0.17)
	var wax := CylinderMesh.new()
	wax.top_radius = 0.85
	wax.bottom_radius = 1.0
	wax.height = 1.0
	wax.radial_segments = 14
	wax.rings = 3
	var cand := Kit.m("haunt_candle")
	Themes._multi(root, BlockMesh.merge([[wax, _x(Vector3(0, 0.5, 0)), Color(0, 0, 0)]]), cand, xfs, cus)
	_wide(root)
	var flame := Kit.m("haunt_flame")
	flame.render_priority = -4
	Themes._multi(root, Themes._quad(Vector2(2, 2)), flame, fxf, fcu)
	_wide(root)
	# those without a body
	var gh := Kit.m("haunt_ghost")
	gh.render_priority = -5
	xfs = []
	cus = []
	for k in 18:
		xfs.append(Transform3D())
		cus.append(Color(rng.randf(), rng.randf(), 0.25 if k % 2 else 0.75, 0.0 if k < 3 else 0.05 + 0.9 * (k - 3) / 15.0))
	var sheet := Themes._quad(Vector2.ONE)
	sheet.subdivide_depth = 8
	Themes._multi(root, sheet, gh, xfs, cus)
	_wide(root)
	var mist := Kit.m("haunt_mist")
	mist.render_priority = -3
	Kit.put(root, Themes._quad(Vector2(70, 6)), mist, Vector3(0, 0.4, 1.0))
	var web := Kit.m("haunt_mist", {"what": 1})
	web.render_priority = -3
	Kit.put(root, Themes._quad(Vector2(7.5, 7.5)), web, Vector3(-15.6, 18.6, 0.4), Vector3(PI, 0, 0))
	Kit.put(root, Themes._quad(Vector2(6.0, 6.0)), web, Vector3(16.4, 19.3, 0.4), Vector3(0, 0, PI))
	(web as ShaderMaterial).set_shader_parameter("what", 1)
	Themes._motes(root, 130, {"col": Color("ffc880"), "col2": Color("80c0c0"), "size": 0.06, "power": 0.38, "drift": Vector3(0.10, 0.05, 0.0), "sway": 1.1})
	Act.weather(root, out, 260, {"col": Color("60ffc0"), "col2": Color("90a0ff"), "size": 0.18, "power": 1.2, "drift": Vector3(0.5, 2.4, 0.3), "sway": 1.8, "centre": Vector3(0, 10, -2), "box": Vector3(42, 28, 9)}, func() -> float: return World.drive)
	# two candles on the well's own posts
	var well_c := []
	var n := Node3D.new()
	var cw := Kit.m("haunt_candle")
	var fw := Kit.m("haunt_flame")
	fw.render_priority = 3
	var one := MultiMesh.new()
	var two := MultiMesh.new()
	for d: Array in [[one, BlockMesh.merge([[wax, _x(Vector3(0, 0.5, 0)), Color(0, 0, 0)]]), cw, Vector3(0.21, 0.85, 0.21), 20.75], [two, Themes._quad(Vector2(2, 2)), fw, Vector3.ONE * 2.3, 21.93]]:
		var mm: MultiMesh = d[0]
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = d[1]
		mm.instance_count = 2
		for k in 2:
			mm.set_instance_transform(k, Transform3D(Basis.from_scale(d[3]), Vector3(-5.27 if k == 0 else 5.27, d[4], 0.45)))
			mm.set_instance_custom_data(k, Color(0.15 + 0.5 * k, 0, 0, 0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = d[2]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		well_c.append(d[2])
	out.on_well = [n]
	out.pass = Kit.m("pass_haunt")
	out.pass_well = true
	var all: Array = [wall, floor_, wood, paint, window, cl, cand, flame, gh, mist, web, kn.eyes]
	var st := {"boom": -1.0, "drive": -1.0, "danger": -1.0, "bolt": -1.0, "way": 0.0, "hand": 5.0}
	out.tick.append(func(time: float, _heat: float, _beat: float) -> void:
		var b := minf(World.boom_t, 9.0)
		if b != st.boom:
			st.boom = b
			for m: ShaderMaterial in all + well_c:
				m.set_shader_parameter("boom_", b)
			out.pass.set_shader_parameter("boom_", b)
		if absf(World.danger - st.danger) > 0.01:
			st.danger = World.danger
			for m: ShaderMaterial in all + well_c:
				m.set_shader_parameter("danger_", World.danger)
			out.pass.set_shader_parameter("danger_", World.danger)
		if absf(World.drive - st.drive) > 0.002:
			st.drive = World.drive
			for m: ShaderMaterial in all:                      # (the two on the well stay where they are)
				m.set_shader_parameter("drive_", World.drive)
			out.pass.set_shader_parameter("drive", World.drive)
		# lightning, now and then; and a blast is one
		var t := fposmod(time, 12.7)
		var l := (exp(-t * 7.0) + (exp(-(t - 0.32) * 5.0) if t > 0.32 else 0.0)) * 0.55 * World.flash
		l = maxf(l, (exp(-World.boom_t * 3.0) + (0.7 * exp(-(World.boom_t - 0.8) * 5.0) if World.boom_t > 0.8 else 0.0)) * World.flash)
		l = 0.0 if l < 0.01 else l
		if absf(l - st.bolt) > 0.004:
			st.bolt = l
			for m: ShaderMaterial in all:
				m.set_shader_parameter("bolt", l)
		st.way += World.dt * (0.35 + 1.3 * World.drive)
		gh.set_shader_parameter("way", st.way)
		# the clock goes forward, and when it goes wild, back
		st.hand += World.dt * (0.12 + 0.15 * World.energy - 5.0 * World.drive - (14.0 * Act.blast(2.0)))
		cl.set_shader_parameter("hand", st.hand)
		cn.rotation.z = 0.05 * sin(World.boom_t * 13.0) * Act.blast(1.6) + 0.012 * World.drive * sin(time * 9.0)
		_knight(kn, time))
	out.take = 6
	out.haze = Color(0.010, 0.022, 0.026)
	out.haze_k = 0.10
	out.grade = Vector4(0.08, 0.86, 0.32, 1.0)
	out.fear = Vector4(0.62, 1.0, 0.74, 0.28)
	out.dusk = Vector3(0.80, 0.86, 1.0)
	out.well = {"base": Color(0.010, 0.012, 0.018, 0.96), "line": Color("2c2a34"), "style": 1, "line_w": 0.024}
	out.frame = {"base": Color("4a2814"), "glow": Color("ffb050"), "metal": 0.1, "rough": 0.4, "lit": 0.18}
	out.vignette = 0.30


static func _wide(root: Node3D) -> void:
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-60, -20, -30), Vector3(120, 80, 60))


## Nobody is in it.
static func _armour(root: Node3D, metal: Material) -> Dictionary:
	var n := Kit.node(root, Vector3(-14.4, FLOOR, -2.0))
	n.rotation.y = 0.30
	var b := Kit.ball(1.0, 18)
	var st := Color(4 * T, 0, 0)
	var parts := [[Kit.box(3.6, 0.8, 2.6), _x(Vector3(0, 0.4, 0)), Color(7 * T, 0, 0)], [Kit.box(3.1, 0.3, 2.2), _x(Vector3(0, 0.95, 0)), Color(7 * T, 0, 0)],
		[b, _x(Vector3(0, 6.5, 0), Vector3(1.12, 1.35, 0.85)), st], [b, _x(Vector3(0, 5.3, 0), Vector3(0.85, 0.75, 0.65)), st], [Kit.cyl(0.75, 1.35, 1.1, 18), _x(Vector3(0, 4.6, 0)), st],
		[Kit.cyl(0.55, 0.85, 0.5, 18), _x(Vector3(0, 7.85, 0)), st], [Kit.cyl(0.09, 0.09, 1.9, 6), _x(Vector3(0, 6.6, 0.82), Vector3.ONE, Vector3(0.12, 0, 0)), Color(2 * T, 0, 0)]]
	for k in 3:
		parts.append([Kit.ring(0.80 + 0.17 * k, 0.94 + 0.17 * k, 22), _x(Vector3(0, 5.0 - 0.36 * k, 0)), Color(2 * T, 0, 0)])
	for s: float in [-1.0, 1.0]:
		parts.append([b, _x(Vector3(s * 1.35, 7.25, 0), Vector3(0.68, 0.62, 0.66)), st])
		parts.append([Kit.ring(0.52, 0.66, 18), _x(Vector3(s * 1.55, 6.95, 0), Vector3.ONE, Vector3(0, 0, s * 0.5)), Color(2 * T, 0, 0)])
		parts.append([Kit.cyl(0.36, 0.30, 1.5, 12), _x(Vector3(s * 1.62, 6.1, 0.1), Vector3.ONE, Vector3(0, 0, s * 0.10)), st])
		parts.append([b, _x(Vector3(s * 1.68, 5.3, 0.15), Vector3(0.36, 0.36, 0.40)), st])
		parts.append([Kit.cyl(0.30, 0.38, 1.3, 12), _x(Vector3(s * 1.25, 4.95, 0.75), Vector3.ONE, Vector3(1.15, 0, s * 0.75)), st])
		parts.append([b, _x(Vector3(s * 0.55, 4.72, 1.28), Vector3(0.36, 0.30, 0.34)), st])
		parts.append([Kit.cyl(0.50, 0.40, 1.7, 14), _x(Vector3(s * 0.62, 3.5, 0)), st])
		parts.append([b, _x(Vector3(s * 0.62, 2.72, 0.12), Vector3(0.42, 0.38, 0.44)), st])
		parts.append([Kit.cyl(0.36, 0.34, 1.5, 14), _x(Vector3(s * 0.62, 1.95, 0)), st])
		parts.append([b, _x(Vector3(s * 0.62, 1.25, 0.35), Vector3(0.36, 0.26, 0.72)), st])
	# both hands on a sword
	parts.append([Kit.box(0.44, 3.7, 0.10), _x(Vector3(0, 2.7, 1.45)), st])
	parts.append([Kit.box(1.9, 0.24, 0.26), _x(Vector3(0, 4.42, 1.45)), Color(2 * T, 0, 0)])
	parts.append([Kit.ball(0.26, 10), _x(Vector3(0, 5.35, 1.40)), Color(2 * T, 0, 0)])
	Kit.put(n, BlockMesh.merge(parts), metal)
	var head := Kit.node(n, Vector3(0, 8.1, 0))
	parts = [[b, _x(Vector3(0, 0.75, 0), Vector3(0.80, 0.95, 0.88)), st], [Kit.cyl(0.74, 0.62, 0.9, 18), _x(Vector3(0, 0.35, 0.04)), st], [b, _x(Vector3(0, 0.52, 0.50), Vector3(0.52, 0.48, 0.62)), st],
		[Kit.box(1.15, 0.17, 0.5), _x(Vector3(0, 0.92, 0.66)), Color(6 * T, 0, 0)], [Kit.box(0.10, 1.5, 1.5), _x(Vector3(0, 1.0, -0.15)), Color(2 * T, 0, 0)]]
	for k in 4:
		parts.append([Kit.box(0.05, 0.28, 0.1), _x(Vector3(-0.21 + 0.14 * k, 0.45, 1.09)), Color(6 * T, 0, 0)])
	for k in 7:                                            # a plume
		var u := k / 6.0
		parts.append([b, _x(Vector3(0, 1.85 + 0.75 * sin(u * 2.6), 0.15 - 1.5 * u), Vector3(0.22, 0.42 - 0.16 * u, 0.40)), Color(5 * T, 0, 0)])
	Kit.put(head, BlockMesh.merge(parts), metal)
	var em := Kit.m("haunt_eyes")
	Kit.put(head, Themes._quad(Vector2(1.3, 0.55)), em, Vector3(0, 0.92, 0.94))
	return {"n": n, "head": head, "eyes": em, "look": Vector2.INF, "up": 0.0}


static func _knight(k: Dictionary, time: float) -> void:
	# its head turns after the piece; a blast takes it off for a while
	var look := Vector2(World.piece_x + 14.4, World.piece_y - 6.0).limit_length(16.0) / 16.0
	var t := World.boom_t
	var up := maxf(0.0, 13.0 * t - 11.5 * t * t) if t < 1.14 else maxf(0.0, 3.0 * (t - 1.14) - 9.0 * (t - 1.14) * (t - 1.14))
	var h: Node3D = k.head
	h.position.y = 8.1 + up + 0.05 * World.clear
	h.rotation = Vector3(-0.35 * look.y, 0.55 * look.x + (t * 9.0 if t < 1.14 else 0.0), 0.05 * sin(time * 0.7) + 0.10 * World.drive * sin(time * 6.0))
	(k.n as Node3D).rotation.z = 0.05 * sin(t * 17.0) * Act.blast(1.4) + 0.010 * World.drive * sin(time * 11.0)
	if look.distance_to(k.look) > 0.01:
		k.look = look
		k.eyes.set_shader_parameter("look", look)
