extends RefCounted
## DEEP SEA: inside a submarine a long way down. Ports with what lives out there going by, a sonar whose beam goes round over the
## stack too, clocks, lamps, pipes that leak when it gets tight, and an octopus who has moved into the diving helmet.

const PORTS := [Vector3(-17.4, 10.8, 4.7), Vector3(-8.8, 2.4, 2.5), Vector3(8.8, 2.4, 2.5), Vector3(0.0, 13.0, 4.2), Vector3(-34.0, 9.0, 4.0)]
const SONAR := Vector3(17.4, 11.6, 4.5)
const T := 1.0 / 20.0                                      # (a part's number in UV2: sub_metal.gdshader)


static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.49, 0.055, 2, 5)


static func chunk_mesh(_t: int) -> Mesh:                   # air
	return Kit.ball(0.5, 12)


static func _pipe(parts: Array, pts: Array, r: float, col: int) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := (b - a).normalized()
		var x := d.cross(Vector3.BACK).normalized()
		var bas := Basis(x, d, x.cross(d))
		parts.append([Kit.cyl(r, r, a.distance_to(b), 14), Transform3D(bas, (a + b) * 0.5), Color(col * T, 0, 0)])
		if i > 0:
			parts.append([Kit.ball(r * 1.12, 14), Transform3D(Basis(), a), Color(col * T, 0, 0)])
			parts.append([Kit.cyl(r * 1.4, r * 1.4, r * 0.5, 14), Transform3D(bas, a + d * r * 1.3), Color(0, 0, 0)])
		if i < pts.size() - 2:
			parts.append([Kit.cyl(r * 1.4, r * 1.4, r * 0.5, 14), Transform3D(bas, b - d * r * 1.3), Color(0, 0, 0)])
		var n := int(a.distance_to(b) / 5.0)
		for k in n:
			parts.append([Kit.cyl(r * 1.3, r * 1.3, r * 0.7, 14), Transform3D(bas, a.lerp(b, (k + 0.5) / n)), Color(4 * T, 0, 0)])


static func _wheel(parts: Array, at: Vector3, r: float) -> void:
	var f := Basis(Vector3.RIGHT, PI / 2)
	parts.append([Kit.ring(r * 0.82, r, 24), Transform3D(f, at), Color(3 * T, 0, 0)])
	for k in 3:
		parts.append([Kit.cyl(r * 0.08, r * 0.08, r * 1.8, 6), Transform3D(Basis(Vector3.BACK, PI * k / 3.0), at), Color(3 * T, 0, 0)])
	parts.append([Kit.cyl(r * 0.16, r * 0.16, 1.4, 10), Transform3D(f, at + Vector3(0, 0, -0.5)), Color(0, 0, 0)])


## An arm to be bent by its shader: along x 0..1, a unit thick.
static func _arm() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 26
	const S := 9
	for i in N + 1:
		for k in S + 1:
			var a := TAU * k / S
			st.set_normal(Vector3(0, cos(a), sin(a)))
			st.set_uv(Vector2(float(i) / N, float(k) / S))
			st.add_vertex(Vector3(float(i) / N, cos(a), sin(a)))
	for i in N:
		for k in S:
			var a := i * (S + 1) + k
			for q: int in [a, a + 1, a + S + 1, a + 1, a + S + 2, a + S + 1]:
				st.add_index(q)
	return BlockMesh.finish(st)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("020a10")
	env.ambient_light_color = Color("80b0b0")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_hdr_threshold = 0.90
	Themes._sun(root, Color("ffe0b0"), 0.6, Vector3(-44, 24, 0), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 69
	var sea := Kit.m("sub_sea")
	Themes._mesh(root, Themes._quad(Vector2(110, 60)), sea, Vector3(0, 10.5, -16))
	var hull := Kit.node(root, Vector3(0, 10.5, -6.0))         # all of the boat hangs on this: it rolls
	var h := Kit.node(hull, Vector3(0, -10.5, 6.0))
	var holes := PackedVector3Array()
	for p: Vector3 in PORTS:
		holes.append(p)
	var wall := Kit.m("sub_wall", {"ports": holes})
	Themes._mesh(h, Themes._quad(Vector2(100, 70)), wall, Vector3(0, 0, -6.0))
	var metal := Kit.m("sub_metal")
	# the ports' rings, the sonar's
	var parts := [[Kit.ring(0.95, 1.20, 48), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Color(0, 0, 0)], [Kit.ring(1.14, 1.27, 48), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -0.05)), Color(4 * T, 0, 0)]]
	for k in 12:
		var a := TAU * (k + 0.5) / 12.0
		parts.append([Kit.cyl(0.050, 0.050, 0.12, 6), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(cos(a) * 1.075, sin(a) * 1.075, 0.12)), Color(4 * T, 0, 0)])
	var ring := BlockMesh.merge(parts)
	var xfs := []
	var gls := []
	for p: Vector3 in PORTS + [SONAR]:
		xfs.append(Transform3D(Basis.from_scale(Vector3(p.z, p.z, minf(p.z, 3.0))), Vector3(p.x, p.y, -5.95)))
		if p != SONAR:
			gls.append(Transform3D(Basis.from_scale(Vector3(p.z * 2, p.z * 2, 1)), Vector3(p.x, p.y, -5.9)))
	Themes._multi(h, ring, metal, xfs)
	var glass := Kit.m("sub_glass")
	glass.render_priority = -8
	Themes._multi(h, Themes._quad(Vector2.ONE), glass, gls)
	var sonar := Kit.m("sub_sonar")
	Kit.put(h, Themes._quad(Vector2.ONE), sonar, Vector3(SONAR.x, SONAR.y, -5.85), Vector3.ZERO, Vector3(SONAR.z * 2, SONAR.z * 2, 1))
	var halos := []
	var reds := []
	# pipes, wheels, lamps in cages: one mesh
	parts = []
	for s: float in [-1.0, 1.0]:
		var o := func(x: float, y: float, z: float) -> Vector3: return Vector3(s * x, y, z)
		_pipe(parts, [o.call(-0.5, 23.4, -4.6), o.call(14.4, 23.4, -4.6), o.call(14.4, 18.6, -4.6), o.call(30, 18.6, -4.6)], 0.55, 1)
		_pipe(parts, [o.call(-0.5, 25.4, -5.0), o.call(30, 25.4, -5.0)], 0.8, 2)
		_pipe(parts, [o.call(11.0, 25.4, -5.2), o.call(11.0, 6.4, -5.2), o.call(13.6, 5.2, -5.2), o.call(13.6, -6.0, -5.2)], 0.42, 2)
		_pipe(parts, [o.call(6.1, 30, -4.4), o.call(6.1, 7.2, -4.4), o.call(5.6, 6.2, -4.4), o.call(5.6, -6.0, -4.4)], 0.50, 1 if s < 0 else 3)
		_pipe(parts, [o.call(23.4, 30, -4.8), o.call(23.4, -6.0, -4.8)], 0.7, 1)
		_wheel(parts, o.call(11.0, 9.4, -4.4), 1.15)
		_wheel(parts, o.call(6.1, 14.0, -3.6), 0.9)
		_wheel(parts, o.call(20.4, 18.6, -3.7), 1.15)
		# the lamp
		var l: Vector3 = o.call(17.4, 21.4, -4.6)
		parts.append([Kit.ball(0.62, 14), Transform3D(Basis.from_scale(Vector3(1, 1.25, 1)), l), Color(6 * T, 0, 0)])
		parts.append([Kit.cyl(0.5, 0.75, 0.7, 14), Transform3D(Basis(), l + Vector3(0, 1.0, 0)), Color(0, 0, 0)])
		for k in 4:
			parts.append([Kit.ring(0.80, 0.88, 20), Transform3D(Basis(Vector3.UP, PI * k / 4.0) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(1, 1, 1.25)), l), Color(4 * T, 0, 0)])
		var b: Vector3 = o.call(21.4, 21.6, -4.6)                # the red one
		parts.append([Kit.ball(0.55, 14), Transform3D(Basis(), b), Color(7 * T, 0, 0)])
		parts.append([Kit.cyl(0.72, 0.72, 0.4, 14), Transform3D(Basis(), b - Vector3(0, 0.5, 0)), Color(4 * T, 0, 0)])
	for s: float in [-1.0, 1.0]:
		var gm := Kit.m("glow", {"col": Color("ffb050"), "power": 0.55, "shape": 2, "beat_k": 0.1})
		gm.render_priority = -6
		Kit.put(h, Themes._quad(Vector2(9, 9)), gm, Vector3(s * 17.4, 21.4, -3.6))
		halos.append([gm, 0.55])
		var rm := Kit.m("glow", {"col": Color("ff2008"), "power": 0.0, "shape": 2, "beat_k": 0.0})
		rm.render_priority = -6
		Kit.put(h, Themes._quad(Vector2(11, 11)), rm, Vector3(s * 21.4, 21.6, -3.6))
		reds.append(rm)
	# the desks' bodies
	for s: float in [-1.0, 1.0]:
		parts.append([Kit.box(9.8, 6.0, 2.6), Transform3D(Basis(), Vector3(s * 18.4, -2.2, -4.0)), Color(4 * T, 0, 0)])
	Kit.put(h, BlockMesh.merge(parts), metal)
	var desks := []
	for s: float in [-1.0, 1.0]:
		var m := Kit.m("sub_console", {"sd": 1.0 + s})
		Kit.put(h, Themes._quad(Vector2(9.0, 4.6)), m, Vector3(s * 18.4, 2.35, -3.7), Vector3(-0.52, 0, 0))
		desks.append(m)
	# who lives in the helmet
	var octo := _octopus(h, metal, rng)
	# leaks, the water that comes in
	var jet := Kit.m("sub_jet")
	jet.render_priority = -5
	xfs = []
	var cus := []
	for d: Array in [[-6.1, 9.0, -1.0, 0.25, 5.0], [6.1, 12.0, 1.0, 0.40, 5.0], [-14.4, 18.9, 1.0, 0.30, 6.5], [14.4, 19.4, -1.0, 0.55, 6.5], [-11.0, 6.6, -1.0, 0.65, 6.0], [11.0, 6.4, 1.0, 0.35, 6.0], [-23.0, 14.0, 1.0, 0.5, 6.0], [22.8, 6.0, -1.0, 0.6, 6.0]]:
		xfs.append(Transform3D(Basis.from_scale(Vector3(d[4] * d[2], d[4], 1)), Vector3(d[0] + d[2] * d[4] * 0.5, d[1] - d[4] * 0.42, -3.5)))
		cus.append(Color(d[3], rng.randf(), 0, 0))
	Themes._multi(h, Themes._quad(Vector2.ONE), jet, xfs, cus)
	var jets: MultiMeshInstance3D = h.get_child(h.get_child_count() - 1)
	jets.visible = false
	var flood := Kit.m("sub_flood")
	flood.render_priority = -4
	var fm := Kit.put(root, Themes._quad(Vector2(70, 16)), flood, Vector3(0, 0, -2.4))
	fm.visible = false
	Themes._motes(root, 110, {"col": Color("60c8d0"), "col2": Color("ffc070"), "size": 0.06, "power": 0.30, "drift": Vector3(0.10, 0.08, 0.0), "sway": 0.9, "centre": Vector3(0, 10, -2)})
	Act.weather(root, out, 260, {"col": Color("40ffd0"), "col2": Color("a070ff"), "size": 0.17, "power": 1.2, "drift": Vector3(0.4, 1.6, 0.3), "sway": 1.6, "centre": Vector3(0, 10, -2), "box": Vector3(42, 28, 8)}, func() -> float: return World.drive)
	# the beam in the well
	var field := Kit.m("sub_well")
	field.render_priority = -2
	out.on_well = [Themes._mesh(null, Themes._quad(Vector2(10, 20)), field, Vector3(0, 10, -0.52))]
	out.pass = Kit.m("pass_sub")
	out.pass_well = true
	var all: Array = [sea, wall, metal, glass, sonar, jet, flood, field] + desks + octo.mats
	var st := {"boom": -1.0, "drive": -1.0, "danger": -1.0, "high": -4.0, "look": Vector2.INF, "red": 0.0, "out": false}
	out.tick.append(func(time: float, _heat: float, _beat: float) -> void:
		var b := minf(World.boom_t, 9.0)
		if b != st.boom:
			st.boom = b
			for m: ShaderMaterial in all:
				m.set_shader_parameter("boom_", b)
			out.pass.set_shader_parameter("boom_", b)
		if absf(World.danger - st.danger) > 0.01:
			st.danger = World.danger
			for m: ShaderMaterial in all:
				m.set_shader_parameter("danger_", World.danger)
		if absf(World.drive - st.drive) > 0.002:
			st.drive = World.drive
			for m: ShaderMaterial in all:
				m.set_shader_parameter("drive_", World.drive)
			out.pass.set_shader_parameter("drive", World.drive)
		# she rolls, a little; a blast lays her over
		var bl := sin(World.boom_t * 3.1) * exp(-World.boom_t * 0.75) * 0.11 * World.boom_side if World.boom_t < 8.0 else 0.0
		hull.rotation.z = 0.010 * sin(time * 0.43) + 0.006 * sin(time * 0.71 + 1.0) + bl + 0.02 * World.drive * sin(time * 1.3)
		hull.position.y = 10.5 + 0.12 * sin(time * 0.31) - 0.10 * World.land
		var look := Vector2(World.piece_x + 17.0, World.piece_y - 10.0).limit_length(16.0) / 16.0
		if look.distance_to(st.look) > 0.01:
			st.look = look
			sea.set_shader_parameter("look", look)
		var out_ := World.boom_t > 0.05 and World.boom_t < 2.9
		var red := maxf(World.danger, 1.0 if out_ else 0.0) * (0.35 + 0.65 * (0.5 + 0.5 * cos(time * 4.0)))
		if absf(red - st.red) > 0.01 or out_ != st.out:
			st.red = red
			st.out = out_
			for m: ShaderMaterial in reds:
				m.set_shader_parameter("power", 0.9 * red)
			for g: Array in halos:
				g[0].set_shader_parameter("power", 0.0 if out_ else float(g[1]))
		jets.visible = World.danger > 0.2 or World.boom_t < 3.4
		var want := -3.6 + 8.4 * smoothstep(0.25, 1.0, World.danger) + (3.0 * Act.blast(3.6) if World.boom_t < 3.6 else 0.0)
		st.high = move_toward(st.high, want, World.dt * (5.0 if want > st.high else 1.4))
		fm.visible = st.high > -2.9
		if fm.visible:
			flood.set_shader_parameter("high", st.high)
		_octo_tick(octo, time))
	out.take = 3
	out.haze = Color(0.006, 0.030, 0.040)
	out.haze_k = 0.12
	out.grade = Vector4(0.08, 0.84, 0.32, 1.0)
	out.fear = Vector4(1.0, 0.50, 0.42, 0.35)
	out.dusk = Vector3(0.80, 0.82, 1.0)
	out.well = {"base": Color(0.004, 0.022, 0.026, 0.96), "line": Color("0c3a34"), "style": 0, "line_w": 0.018}
	out.frame = {"base": Color("c07a30"), "glow": Color("50ffb0"), "metal": 0.55, "rough": 0.4, "lit": 0.22}
	out.vignette = 0.30


static func _octopus(h: Node3D, metal: Material, rng: RandomNumberGenerator) -> Dictionary:
	var n := Kit.node(h, Vector3(-13.2, 1.75, -1.6))
	n.rotation = Vector3(0, 0.30, 0.03)
	var f := Basis(Vector3.RIGHT, PI / 2)
	var parts := [[Kit.ball(2.0, 28), Transform3D(), Color(0, 0, 0)], [Kit.ring(0.95, 1.34, 28), Transform3D(f, Vector3(0, 0.05, 1.62)), Color(1 * T, 0, 0)],
		[Kit.cyl(1.75, 2.1, 0.7, 28), Transform3D(Basis(), Vector3(0, -1.75, 0)), Color(1 * T, 0, 0)], [Kit.cyl(2.5, 2.7, 0.35, 28), Transform3D(Basis(), Vector3(0, -2.2, 0)), Color(0, 0, 0)],
		[Kit.cyl(0.35, 0.5, 0.6, 14), Transform3D(Basis(), Vector3(0, 2.1, 0)), Color(1 * T, 0, 0)]]
	for s: float in [-1.0, 1.0]:
		var bs := Basis(Vector3.UP, s * 1.25)
		parts.append([Kit.ring(0.55, 0.85, 20), Transform3D(bs * f, bs * Vector3(0, 0.15, 1.85)), Color(1 * T, 0, 0)])
		parts.append([Kit.ball(0.6, 14), Transform3D(bs, bs * Vector3(0, 0.15, 1.55)), Color(5 * T, 0, 0)])
	for k in 8:
		var a := TAU * k / 8.0
		parts.append([Kit.ball(0.16, 8), Transform3D(Basis(), Vector3(cos(a) * 1.15, 0.05 + sin(a) * 1.15, 1.92)), Color(0, 0, 0)])
		parts.append([Kit.ball(0.20, 8), Transform3D(Basis(), Vector3(cos(a) * 2.4, -2.02, sin(a) * 2.4)), Color(4 * T, 0, 0)])
	Kit.put(n, BlockMesh.merge(parts), metal)
	var face := Kit.m("sub_octo")
	Kit.put(n, Themes._quad(Vector2(1.0, 1.0)), face, Vector3(0, 0.05, 2.02), Vector3.ZERO, Vector3(2.0, 2.0, 1))
	var arm := Kit.m("sub_octo", {"what": 1})
	var xfs := []
	var cus := []
	for k in 6:
		var s := -1.0 if k % 2 else 1.0
		xfs.append(Transform3D(Basis(Vector3.UP, (0.0 if s > 0 else PI) - s * 0.35 * (k / 2 - 0.5)).rotated(Vector3.BACK, 0.0), Vector3(s * (1.2 + 0.2 * (k / 2)), -2.15 + 0.12 * (k / 2), 1.5 - 0.7 * (k / 2))))
		cus.append(Color(rng.randf(), (k / 2) / 2.0, 0.0 if k != 2 else 1.0, 0))
	Themes._multi(n, _arm(), arm, xfs, cus)
	var mi: MultiMeshInstance3D = n.get_child(n.get_child_count() - 1)
	mi.custom_aabb = AABB(Vector3(-6, -5, -6), Vector3(12, 12, 12))
	return {"n": n, "face": face, "arm": arm, "mats": [face, arm], "look": Vector2.INF, "shut": -1.0, "hide": 0.0, "hid": -1.0}


static func _octo_tick(o: Dictionary, time: float) -> void:
	var look := Vector2(World.piece_x + 13.0, World.piece_y - 2.0).limit_length(14.0) / 14.0
	if look.distance_to(o.look) > 0.01:
		o.look = look
		o.face.set_shader_parameter("look", look)
	var shut := 1.0 if fmod(time, 4.3) < 0.13 or fmod(time + 1.0, 9.1) < 0.10 else 0.0
	if shut != o.shut:
		o.shut = shut
		o.face.set_shader_parameter("shut", shut)
	o.hide = move_toward(o.hide, 1.0 if World.boom_t < 2.2 else 0.35 * World.danger, World.dt * (6.0 if World.boom_t < 2.2 else 1.2))
	if absf(o.hide - o.hid) > 0.004:
		o.hid = o.hide
		for m: ShaderMaterial in o.mats:
			m.set_shader_parameter("hide", o.hide)
	(o.n as Node3D).rotation = Vector3(0, 0.30 + 0.12 * look.x, 0.03 + 0.05 * sin(time * 1.3) * (1.0 + 2.0 * World.drive) + 0.25 * sin(World.boom_t * 11.0) * Act.blast(1.2))
	(o.n as Node3D).position.y = 1.75 + 0.25 * World.clear + 0.10 * absf(sin(time * 2.6)) * World.drive
