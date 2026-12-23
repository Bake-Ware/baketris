extends RefCounted
## SPACE STATION: every piece a container; behind the well the big window of the freight deck, the Earth turning in it, crates that got away
## adrift outside; inside an arm that follows the piece and a little helper on its jets that watches it.

const PANEL := 0
const DARK := 1
const ORANGE := 2
const LAMP := 3
const SCREEN := 4
const WING := 5
const RUN := 6
const RUBBER := 7
const METAL := 8
const ALARM := 9
const L1 := 8.6                  # the arm's two bones
const L2 := 8.0


static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.492, 0.055, 2)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.paneled(0.5, 0.08, 0.12, -0.05)


static func _p(mesh: Mesh, at: Vector3, k: int, rot := Vector3.ZERO, s := Vector3.ONE) -> Array:
	return [mesh, Transform3D(Basis.from_euler(rot).scaled_local(s), at), Color(k * 0.05, 0, 0)]


## A bone of the arm that lies along +x from 0 to l.
static func _bone(l: float, w: float) -> ArrayMesh:
	var a := [_p(Kit.cyl(w * 0.5, w * 0.5, l - 1.0, 14), Vector3(l * 0.5, 0, 0), PANEL, Vector3(0, 0, PI / 2)),
		_p(Kit.cyl(w * 0.62, w * 0.62, 0.5, 14), Vector3(l * 0.28, 0, 0), ORANGE, Vector3(0, 0, PI / 2)), _p(Kit.cyl(w * 0.62, w * 0.62, 0.22, 14), Vector3(l * 0.74, 0, 0), DARK, Vector3(0, 0, PI / 2)),
		_p(Kit.cyl(0.11, 0.11, l - 1.6, 6), Vector3(l * 0.5, w * 0.62, 0.1), RUBBER, Vector3(0, 0, PI / 2)),
		_p(Kit.cyl(w * 0.78, w * 0.78, w * 1.9, 18), Vector3.ZERO, DARK, Vector3(PI / 2, 0, 0)), _p(Kit.cyl(w * 0.52, w * 0.52, w * 2.05, 18), Vector3.ZERO, METAL, Vector3(PI / 2, 0, 0)),
		_p(Kit.cyl(w * 0.18, w * 0.18, w * 2.15, 10), Vector3.ZERO, LAMP, Vector3(PI / 2, 0, 0))]
	return BlockMesh.merge(a)


static func _drone(root: Node3D, hull: Material) -> Dictionary:
	var n := Kit.node(root)
	var a := [_p(Kit.ball(1.15, 28), Vector3.ZERO, PANEL), _p(Kit.ring(1.12, 1.30, 32), Vector3.ZERO, DARK), _p(Kit.cyl(0.05, 0.05, 0.9, 6), Vector3(0.25, 1.45, 0), METAL, Vector3(0, 0, -0.25)),
		_p(Kit.ball(0.12, 8), Vector3(0.36, 1.92, 0), LAMP)]
	for s in [-1, 1]:
		a.append(_p(Kit.cyl(0.30, 0.38, 0.75, 14), Vector3(s * 1.35, -0.1, 0), ORANGE))
		a.append(_p(Kit.cyl(0.26, 0.20, 0.2, 14), Vector3(s * 1.35, -0.55, 0), DARK))
	Kit.put(n, BlockMesh.merge(a), hull)
	var eye := Kit.node(n)
	var e := [_p(Kit.cyl(0.80, 0.86, 0.22, 26), Vector3(0, 0, 0.98), DARK, Vector3(PI / 2, 0, 0))]
	Kit.put(eye, BlockMesh.merge(e), hull)
	var look := Kit.m("station_eye")
	Kit.put(eye, Themes._quad(Vector2(1.5, 1.5)), look, Vector3(0, 0, 1.12))
	var jets := []
	for s in [-1, 1]:
		var m := Kit.m("glow", {"col": Color("50b8ff"), "power": 0.9, "shape": 2})
		m.render_priority = -5
		Kit.put(n, Themes._quad(Vector2(0.9, 2.6)), m, Vector3(s * 1.35, -1.35, 0.1))
		jets.append(m)
	return {"root": n, "eye": eye, "look": look, "jets": jets}


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("02040a")
	env.ambient_light_color = Color("7890b0")
	env.ambient_light_energy = 0.35
	env.glow_intensity = 0.6
	var sun := Themes._sun(root, Color("fff0e0"), 1.5, Vector3(-38, -46, 0))
	var back := Kit.backdrop(root, "station", {}, -34.0).material_override as ShaderMaterial
	var hull := Kit.m("station_hull")
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	# the window's surround, its bars, what hangs on them
	var a := []
	for s in [-1, 1]:
		a.append(_p(Kit.box(9, 46, 2.2), Vector3(s * 29.0, 10, -8.0), PANEL))
		a.append(_p(Kit.box(0.6, 46, 2.6), Vector3(s * 24.4, 10, -7.8), RUBBER))
		a.append(_p(Kit.box(0.22, 40, 0.22), Vector3(s * 24.05, 10, -6.4), RUN))
		a.append(_p(Kit.box(1.25, 44, 1.3), Vector3(s * 17.2, 10, -8.4), DARK, Vector3(0, 0, s * 0.05)))
		a.append(_p(Kit.box(0.75, 44, 0.5), Vector3(s * 17.2, 10, -7.6), PANEL, Vector3(0, 0, s * 0.05)))
		a.append(_p(Kit.box(12.0, 2.6, 2.2), Vector3(s * 23.4, 25.4, -7.9), PANEL, Vector3(0, 0, -s * 0.62)))
		a.append(_p(Kit.box(12.5, 0.5, 2.6), Vector3(s * 22.5, 24.2, -7.7), RUBBER, Vector3(0, 0, -s * 0.62)))
		a.append(_p(Kit.box(12.0, 2.6, 2.2), Vector3(s * 23.6, -4.0, -7.9), PANEL, Vector3(0, 0, s * 0.62)))
		a.append(_p(Kit.box(0.7, 7.0, 0.35), Vector3(s * 25.6, 13.0, -6.4), ORANGE))          # something to hold on to
		for q in [-3.3, 3.3]:
			a.append(_p(Kit.box(0.7, 0.35, 0.9), Vector3(s * 25.6, 13.0 + q, -6.8), DARK))
		a.append(_p(Kit.cyl(0.42, 0.52, 0.8, 16), Vector3(s * 19.7, 24.2, -5.6), ALARM, Vector3(PI, 0, 0)))
		a.append(_p(Kit.cyl(0.62, 0.62, 0.25, 16), Vector3(s * 19.7, 24.7, -5.6), DARK))
	a.append(_p(Kit.box(64, 3.4, 2.4), Vector3(0, 27.4, -8.0), PANEL))
	a.append(_p(Kit.box(40, 0.5, 2.8), Vector3(0, 25.6, -7.8), RUBBER))
	for x: float in [-12.0, 0.0, 12.0]:
		a.append(_p(Kit.box(5.0, 0.24, 0.8), Vector3(x, 25.3, -6.9), LAMP))
	# the desk under it
	a.append(_p(Kit.box(64, 0.5, 5.0), Vector3(0, -2.9, -4.6), DARK, Vector3(0.42, 0, 0)))
	a.append(_p(Kit.box(64, 1.6, 0.5), Vector3(0, -2.5, -7.2), PANEL))
	for d: Array in [[-19.2, 3.4], [-14.6, 3.8], [-9.6, 3.6], [9.4, 3.6], [14.2, 3.8], [18.9, 3.2]]:
		a.append(_p(Kit.box(d[1] + 0.35, 0.3, 2.6), Vector3(d[0], -2.62, -4.5), RUBBER, Vector3(0.62, 0, 0)))
		a.append(_p(Kit.box(d[1], 0.3, 2.25), Vector3(d[0], -2.55, -4.45), SCREEN, Vector3(0.62, 0, 0)))
	for k in 26:
		var x := rng.randf_range(-20, 20)
		if absf(x) > 6.5:
			a.append(_p(Kit.cyl(0.14, 0.17, 0.3, 8), Vector3(x, -2.35 + 0.0, -2.9), [LAMP, ORANGE, METAL, ALARM][k % 4], Vector3(0.5, 0, 0)))
	Kit.put(root, BlockMesh.merge(a), hull)
	# outside: a girder with the sun's wings, that keep turned to it
	var truss := Kit.node(root, Vector3(27.0, 20.5, -20.0))
	truss.rotation.z = -0.30
	var ta := [_p(Kit.box(30, 0.35, 0.35), Vector3(0, 0.8, 0), METAL), _p(Kit.box(30, 0.35, 0.35), Vector3(0, -0.8, 0), METAL)]
	for k in 16:
		ta.append(_p(Kit.box(2.4, 0.2, 0.2), Vector3(-14.0 + k * 1.86, 0, 0), METAL, Vector3(0, 0, 0.72 if k % 2 else -0.72)))
	ta.append(_p(Kit.cyl(1.7, 1.7, 5.5, 20), Vector3(-15.5, 0, 0), PANEL, Vector3(0, 0, PI / 2)))
	ta.append(_p(Kit.cyl(1.1, 1.7, 0.9, 20), Vector3(-18.7, 0, 0), DARK, Vector3(0, 0, PI / 2)))
	ta.append(_p(Kit.ball(0.22, 8), Vector3(-19.2, 0, 0.4), ALARM))
	Kit.put(truss, BlockMesh.merge(ta), hull)
	var wings := []
	for x: float in [-8.0, 0.5]:
		var w := Kit.node(truss, Vector3(x, 0, 0))
		Kit.put(w, BlockMesh.merge([_p(Kit.box(4.4, 9.0, 0.12), Vector3(0, 6.0, 0), WING), _p(Kit.box(4.4, 9.0, 0.12), Vector3(0, -6.0, 0), WING), _p(Kit.box(0.25, 20, 0.25), Vector3.ZERO, METAL)]), hull)
		wings.append(w)
	# crates that got away
	var xf := []
	var cu := []
	var cols := [Color("e84c80"), Color("3a8ce0"), Color("f0b830"), Color("20c4a4"), Color("9060d8"), Color("90c434"), Color("f06428")]
	for d: Array in [[-24, 17, -17, 2.4], [-29, 8, -20, 3.0], [-22, 3.5, -14, 1.7], [-13, 22, -24, 2.2], [-19.5, 11.5, -26, 2.0], [23, 5.5, -16, 2.6], [30, 12, -22, 3.2], [20.5, 14.0, -25, 1.8], [13.5, 3.0, -17, 1.6], [-11.0, 1.5, -19, 1.5], [27.0, 1.5, -24, 2.0]]:
		xf.append(Transform3D(Basis().scaled(Vector3.ONE * float(d[3])), Vector3(d[0], d[1], d[2])))
		var q: Color = cols[xf.size() % 7]
		cu.append(Color(q.r, q.g, q.b, fposmod(xf.size() * 0.618, 1.0)))
	var stray := Kit.m("station_crate")
	Themes._multi(root, BlockMesh.rounded(0.5, 0.05, 2), stray, xf, cu)
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 100, 80))
	# the arm
	var base := Kit.node(root, Vector3(-22.0, -2.6, -4.2))
	Kit.put(base, BlockMesh.merge([_p(Kit.cyl(1.3, 1.7, 1.2, 20), Vector3(0, 0.2, 0), ORANGE), _p(Kit.cyl(0.95, 0.95, 0.8, 20), Vector3(0, 1.0, 0), DARK)]), hull)
	var upper := Kit.node(base, Vector3(0, 1.8, 0))
	Kit.put(upper, _bone(L1, 1.05), hull)
	var lower := Kit.node(upper, Vector3(L1, 0, 0))
	Kit.put(lower, _bone(L2, 0.85), hull)
	var hand := Kit.node(lower, Vector3(L2, 0, 0))
	Kit.put(hand, BlockMesh.merge([_p(Kit.cyl(0.62, 0.62, 1.1, 16), Vector3.ZERO, DARK, Vector3(PI / 2, 0, 0)), _p(Kit.box(0.9, 1.5, 0.8), Vector3(0.6, 0, 0), METAL), _p(Kit.ball(0.20, 8), Vector3(0.4, 0, 0.55), ALARM)]), hull)
	var claws := []
	for s in [-1, 1]:
		var c := Kit.node(hand, Vector3(1.0, s * 0.62, 0))
		Kit.put(c, BlockMesh.merge([_p(Kit.box(1.3, 0.34, 0.6), Vector3(0.5, s * 0.12, 0), ORANGE, Vector3(0, 0, s * 0.35)), _p(Kit.box(0.9, 0.30, 0.6), Vector3(1.35, s * 0.10, 0), DARK, Vector3(0, 0, -s * 0.45))]), hull)
		claws.append(c)
	var held := Kit.put(hand, BlockMesh.merge([[BlockMesh.rounded(0.62, 0.06, 2), Transform3D(), Color(ORANGE * 0.05, 0, 0)], _p(Kit.box(1.27, 0.30, 1.27), Vector3.ZERO, PANEL), _p(Kit.box(0.4, 0.4, 1.3), Vector3.ZERO, DARK)]), hull, Vector3(1.75, 0, 0))
	var bot := _drone(root, hull)
	# lights that run up the well's sides, and the clamps that hold it
	out.on_well = []
	var wa := []
	for s in [-1, 1]:
		wa.append(_p(Kit.box(0.14, 20.6, 0.10), Vector3(s * 5.40, 10.1, 0.80), RUN))
		for k in 6:
			wa.append(_p(Kit.box(0.62, 0.85, 1.5), Vector3(s * 5.42, 0.9 + k * 3.75, 0.10), DARK))
			wa.append(_p(Kit.box(0.50, 0.30, 0.20), Vector3(s * 5.42, 0.9 + k * 3.75, 0.88), ORANGE))
	var clamps := MeshInstance3D.new()
	clamps.mesh = BlockMesh.merge(wa)
	clamps.material_override = hull
	clamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.on_well.append(clamps)
	Themes._motes(root, 90, {"col": Color("c8e4ff"), "col2": Color("fff0d8"), "size": 0.05, "power": 0.55, "drift": Vector3(0.12, 0.03, 0.0), "sway": 0.5})
	Act.weather(root, out, 260, {"col": Color("ffd090"), "col2": Color("90ffd0"), "size": 0.10, "power": 1.8, "drift": Vector3(5.0, 0.5, 0.6), "sway": 0.8}, func() -> float: return World.drive)
	for q: Array in [["d0dce8", "f07828", -1.0], ["3a8ce0", "d0dce8", 1.0]]:
		Act.shaken(root, out, BlockMesh.paneled(0.42, 0.06, 0.1, -0.05), 60, [[Vector3(q[2] * 14.0, 2.0, -3.4), Vector3(6, 2.0, 1.0)], [Vector3(q[2] * 18.0, 12.0, -4.4), Vector3(3, 8.0, 1.0)]],
			{"col": Color(q[0]), "col2": Color(q[1]), "lit": 0.12, "grav": 0.0, "drag": 0.7, "rough": 0.45, "out_": Vector3(13, 13, 9)}, -60.0, 3.8)
	var pass_ := Kit.m("pass_station")
	var st := {"spin": 0.0, "run": 0.0, "y": 10.0, "by": 10.0, "bx": 17.0, "push": 0.0, "side": 1.0, "boom": 99.0, "drive": -1.0, "grab": 0.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var dt := World.dt
		var boom := Act.blast(1.7)
		if World.boom_t < st.boom:
			st.side = World.boom_side
			pass_.set_shader_parameter("side_", st.side)
		st.boom = World.boom_t
		pass_.set_shader_parameter("vent", Act.blast(1.45))
		st.spin += dt * (0.010 + 0.006 * heat + 0.05 * World.drive + 0.10 * boom)
		st.run += dt * (2.2 + 1.8 * heat + 7.0 * World.drive + 10.0 * boom)
		back.set_shader_parameter("spin", st.spin)
		back.set_shader_parameter("boom", boom * 0.3)
		hull.set_shader_parameter("run", st.run)
		hull.set_shader_parameter("alarm", maxf(boom, World.danger * 0.8))
		hull.set_shader_parameter("power", (0.75 + 0.25 * World.drive * beat + 0.1 * heat * beat) * (1.0 - 0.75 * World.over) * (1.0 - 0.6 * World.hush))
		if absf(World.drive - st.drive) > 0.001:
			st.drive = World.drive
			for m: ShaderMaterial in [back, pass_]:
				m.set_shader_parameter("drive", World.drive)
			sun.light_color = Color("fff0e0").lerp(Color("ffb060"), World.drive)
		st.push = lerpf(st.push, 1.0 if World.boom_t < 1.4 else 0.0, 1.0 - exp(-dt * (4.0 if World.boom_t < 1.4 else 0.6)))
		stray.set_shader_parameter("push", st.push)
		for i in wings.size():
			(wings[i] as Node3D).rotation.y = 0.55 + 0.25 * sin(time * 0.13 + i * 0.3) + 0.4 * World.drive
		# the arm keeps its crate as high as the piece is, and lets it go as rows do
		st.y = lerpf(st.y, clampf(World.piece_y, 2.5, 18.0), 1.0 - exp(-dt * 3.5))
		var to := Vector2(6.4 + 0.5 * sin(time * 0.7) + 0.12 * World.piece_x, float(st.y) + 1.0 + 0.3 * sin(time * 0.9)) + Vector2(sin(time * 41.0), cos(time * 37.0)) * 0.22 * boom
		var l := clampf(to.length(), 3.0, L1 + L2 - 0.2)
		var an := to.angle()
		var a1 := acos(clampf((l * l + L1 * L1 - L2 * L2) / (2.0 * l * L1), -1.0, 1.0))
		var a2 := acos(clampf((L1 * L1 + L2 * L2 - l * l) / (2.0 * L1 * L2), -1.0, 1.0))
		upper.rotation.z = an + a1
		lower.rotation.z = a2 - PI
		hand.rotation.z = -(upper.rotation.z + lower.rotation.z) + 0.12 * sin(time * 0.8)
		var open_ := maxf(boom, World.clear)
		st.grab = lerpf(st.grab, open_, 1.0 - exp(-dt * 9.0))
		for i in 2:
			(claws[i] as Node3D).rotation.z = [-1.0, 1.0][i] * (0.02 + 0.75 * float(st.grab))
		held.position = Vector3(1.75 + 3.2 * boom * minf(World.boom_t * 3.0, 1.0), 0.6 * boom, 0.5 * boom)
		held.rotation = Vector3(0.3, 0.8, 1.4) * boom * World.boom_t * 3.0
		# the helper: up and down with it, blinks, is frightened near the top, dances all out, is blown head over heels
		st.by = lerpf(st.by, clampf(World.piece_y, 3.0, 18.5), 1.0 - exp(-dt * 2.0))
		var n: Node3D = bot.root
		n.position = Vector3(16.4 + 0.5 * sin(time * 0.6) + 0.7 * World.drive * sin(time * 3.0) + 2.6 * boom * sin(World.boom_t * 3.0), float(st.by) + 0.35 * sin(time * 1.3) + 0.4 * World.drive * absf(sin(time * 4.2)), -3.2)
		n.rotation = Vector3(0.0, 0.0, 0.10 * sin(time * 0.9) + 0.25 * World.drive * sin(time * 3.0) + TAU * 2.0 * smoothstep(0.0, 1.5, World.boom_t) * (1.0 if World.boom_t < 1.5 else 0.0))
		n.scale = Vector3.ONE * 1.12
		var eye: Node3D = bot.eye
		eye.rotation = Vector3(clampf((float(st.by) - World.piece_y) * 0.07, -0.4, 0.4), -0.62 + 0.04 * World.piece_x, 0)
		var look: ShaderMaterial = bot.look
		look.set_shader_parameter("mood_", Vector3(World.danger, World.drive, maxf(boom, World.clear)))
		for j: ShaderMaterial in bot.jets:
			j.set_shader_parameter("power", 0.55 + 0.15 * sin(time * 31.0) + 0.5 * World.drive + 0.4 * World.clear))
	Kit.behind(root)
	out.pass = pass_
	out.pass_well = true
	out.take = 7
	out.soft_frame = true
	out.dusk = Vector3(0.62, 0.66, 1.0)
	out.haze = Color("060c18")
	out.haze_k = 0.14
	out.grade = Vector4(0.10, 0.92, 0.32, 1.0)
	out.dust = Color("e4f4ff")
	out.well = {"base": Color(0.008, 0.012, 0.022, 0.95), "line": Color("28405c"), "style": 0, "line_w": 0.022}
	out.frame = {"base": Color("9aa4b0"), "glow": Color("4ab8ff"), "metal": 0.5, "rough": 0.4, "lit": 0.07}
	out.vignette = 0.32
