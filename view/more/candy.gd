extends RefCounted
## CANDY SHOP: every piece another sweet; round it the shop, its jars, the machine that pulls taffy, lollipops as big as wheels, and
## bears of gum that walk along the counter.

const WHITE := 0
const PINK := 1
const MINT := 2
const BRASS := 3
const RED := 4
const STEEL := 5
const DARK := 6
const MARBLE := 7
const BULB := 8
const CREAM := 9


static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.49, 0.2, 4, 3)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rounded(0.42, 0.30, 2)


static func _p(mesh: Mesh, at: Vector3, k: int, rot := Vector3.ZERO, s := Vector3.ONE, rough := 0.35) -> Array:
	return [mesh, Transform3D(Basis.from_euler(rot).scaled_local(s), at), Color(k * 0.05, rough, 0)]


static func _tints() -> PackedVector4Array:
	var a := PackedVector4Array()
	for c: Array in [["d8bcb8", 0.01], ["d85078", 0.02], ["58b8a4", 0.03], ["e0a040", 0.05], ["d02440", 0.04], ["b8b4b8", 0.02], ["40202c", 0.0], ["b89498", 0.01],
			["ffe0a0", 2.4], ["e0b898", 0.02], ["000000", 0.0], ["000000", 0.0], ["000000", 0.0], ["000000", 0.0], ["000000", 0.0], ["000000", 0.0]]:
		var q := Color(c[0])
		a.append(Vector4(q.r, q.g, q.b, c[1]))
	return a


## A bear, about 1.9 high, that looks along +x.
static func _bear() -> ArrayMesh:
	var b := Kit.ball(1.0, 14)
	var s := Kit.ball(1.0, 9)
	var a := [_p(b, Vector3(0, 0.80, 0), 0, Vector3.ZERO, Vector3(0.44, 0.56, 0.50)), _p(b, Vector3(0.06, 1.48, 0), 0, Vector3.ZERO, Vector3(0.38, 0.37, 0.42)),
		_p(s, Vector3(0.38, 1.40, 0), 0, Vector3.ZERO, Vector3(0.20, 0.15, 0.19))]
	for z in [-1, 1]:
		a.append(_p(s, Vector3(0.0, 1.80, z * 0.29), 0, Vector3.ZERO, Vector3(0.12, 0.17, 0.17)))
		a.append(_p(s, Vector3(0.24, 0.98, z * 0.43), 0, Vector3(0, 0, 0.5), Vector3(0.27, 0.15, 0.16)))
		a.append(_p(s, Vector3(0.10, 0.28, z * 0.26), 0, Vector3.ZERO, Vector3(0.27, 0.30, 0.22)))
	return BlockMesh.merge(a)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("1c060e")
	env.ambient_light_color = Color("b88a90")
	env.ambient_light_energy = 0.40
	env.glow_intensity = 0.5
	Themes._sun(root, Color("ffdcc4"), 1.0, Vector3(-50, 24, 0))
	var back := Kit.backdrop(root, "candy", {}, -16.0).material_override as ShaderMaterial
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var stuff := Kit.m("parts", {"tints": _tints(), "grain": 0.05})
	var parts := []
	# shelves
	const Z := -7.0
	for s in [-1, 1]:
		for y: float in [6.0, 12.8, 19.6]:
			parts.append(_p(Kit.box(13.4, 0.42, 3.6), Vector3(s * 21.6, y, Z), WHITE))
			parts.append(_p(Kit.box(13.6, 0.16, 0.2), Vector3(s * 21.6, y + 0.10, Z + 1.85), BRASS))
			for k in 7:                                        # lace on its edge
				parts.append(_p(Kit.cyl(0.92, 0.92, 0.08, 16), Vector3(s * 21.6 - 5.7 + k * 1.9, y - 0.16, Z + 1.82), PINK if k % 2 else WHITE, Vector3(PI / 2, 0, 0)))
		for x: float in [15.2]:
			parts.append(_p(Kit.box(0.4, 30, 0.5), Vector3(s * x, 10, Z - 1.4), WHITE))
	# the counter
	parts.append(_p(Kit.box(64, 0.5, 7.4), Vector3(0, -2.35, -4.0), MARBLE, Vector3.ZERO, Vector3.ONE, 0.12))
	parts.append(_p(Kit.box(64, 0.18, 0.2), Vector3(0, -2.35, -0.3), BRASS))
	# the taffy machine, left
	var tx := -17.0
	parts.append(_p(Kit.box(4.4, 0.5, 2.2), Vector3(tx, -1.85, -4.6), BRASS))
	parts.append(_p(Kit.box(3.6, 3.6, 1.4), Vector3(tx, 0.1, -5.0), MINT, Vector3.ZERO, Vector3.ONE, 0.2))
	parts.append(_p(Kit.cyl(1.35, 1.35, 1.44, 24), Vector3(tx, 2.4, -5.0), MINT, Vector3(PI / 2, 0, 0), Vector3.ONE, 0.2))
	parts.append(_p(Kit.cyl(1.0, 1.0, 1.6, 24), Vector3(tx, 2.4, -5.0), WHITE, Vector3(PI / 2, 0, 0)))
	parts.append(_p(Kit.box(3.7, 0.16, 1.5), Vector3(tx, -0.7, -5.0), BRASS))
	for k in 3:
		parts.append(_p(Kit.ball(0.17, 8), Vector3(tx - 1.0 + k, -1.15, -4.25), BULB if k == 1 else RED))
	# the gumball machine, right
	var gx := 17.4
	parts.append(_p(Kit.cyl(1.35, 1.75, 0.5, 24), Vector3(gx, -1.85, -4.4), RED))
	parts.append(_p(Kit.cyl(1.15, 1.45, 1.9, 24), Vector3(gx, -0.7, -4.4), RED, Vector3.ZERO, Vector3.ONE, 0.2))
	parts.append(_p(Kit.box(0.95, 0.95, 0.3), Vector3(gx, -0.7, -3.05), STEEL))
	parts.append(_p(Kit.cyl(0.30, 0.30, 0.2, 14), Vector3(gx, -0.55, -2.85), BRASS, Vector3(PI / 2, 0, 0)))
	parts.append(_p(Kit.box(0.62, 0.14, 0.14), Vector3(gx, -0.55, -2.72), STEEL, Vector3(0, 0, 0.5)))
	parts.append(_p(Kit.cyl(1.35, 1.2, 0.3, 24), Vector3(gx, 0.38, -4.4), BRASS))
	parts.append(_p(Kit.cyl(0.85, 1.25, 0.45, 24), Vector3(gx, 4.55, -4.4), RED, Vector3.ZERO, Vector3.ONE, 0.2))
	parts.append(_p(Kit.ball(0.28, 10), Vector3(gx, 4.95, -4.4), BRASS))
	# scales with brass pans, jars' stands
	for s in [-1, 1]:
		parts.append(_p(Kit.cyl(0.9, 1.1, 0.7, 20), Vector3(s * 10.6, -1.75, -5.0), WHITE))
		parts.append(_p(Kit.cyl(0.95, 0.95, 0.12, 20), Vector3(s * 10.6, -1.45, -5.0), PINK))
	Kit.put(root, BlockMesh.merge(parts), stuff)
	# jars
	var xfs := []
	var cus := []
	var lids := []
	var n := 0
	for s in [-1, 1]:
		for j in 3:
			for i in 4:
				var k := rng.randf_range(0.92, 1.04)
				var at := Vector3(s * (16.9 + i * 3.05), 6.2 + j * 6.8 + 2.0 * k, Z + 0.1)
				xfs.append(Transform3D(Basis().scaled(Vector3(0.92, k, 0.92)), at))
				cus.append(Color(((n * 5 + j) % 6) / 6.0, rng.randf_range(0.62, 0.90), fposmod(n * 0.377 + 0.05, 1.0), 0.0))
				lids.append(Transform3D(Basis().scaled(Vector3(0.92, 0.92, 0.92)), at + Vector3(0, 2.0 * k, 0)))
				n += 1
	var jar := Kit.m("candy_jar", {"R": 1.5, "H": 4.0})
	var glass := BlockMesh.merge([_p(Kit.cyl(1.5, 1.5, 3.3, 26), Vector3(0, -0.35, 0), 0), _p(Kit.cyl(1.12, 1.5, 0.42, 26), Vector3(0, 1.51, 0), 0), _p(Kit.cyl(1.12, 1.12, 0.3, 26), Vector3(0, 1.85, 0), 0)])
	Themes._multi(root, glass, jar, xfs, cus)
	var lid := BlockMesh.merge([_p(Kit.cyl(1.22, 1.22, 0.34, 24), Vector3(0, 0.12, 0), BRASS), _p(Kit.cyl(0.7, 1.15, 0.22, 24), Vector3(0, 0.38, 0), BRASS), _p(Kit.ball(0.27, 10), Vector3(0, 0.64, 0), RED)])
	Themes._multi(root, lid, stuff, lids)
	var globe := Kit.m("candy_jar", {"R": 1.95, "H": 3.9})
	Themes._multi(root, Kit.ball(1.95, 30), globe, [Transform3D(Basis(), Vector3(gx, 2.45, -4.4))], [Color(0.0, 0.80, 0.3, 1.0)])
	# taffy
	var taffy := Kit.m("candy_taffy")
	Kit.put(root, Themes._quad(Vector2(7, 7) * 1.12), taffy, Vector3(tx, 2.4, -3.5))
	# lollipops: one bunch each side of the well, their sticks in a pot; two more hang on the shelves' ends
	var discs := []
	var dcus := []
	var sticks := []
	for s in [-1, 1]:
		for k in 5:
			var a: float = (k - 2) * 0.27 * -1.0
			var l: float = [4.0, 5.4, 6.3, 5.2, 3.9][k]
			var from := Vector3(s * 10.6, -1.5, -5.0 + 0.16 * (k % 2))
			var to := from + Vector3(-sin(a) * l, cos(a) * l, 0.0)
			sticks.append(Transform3D(Basis(Vector3.BACK, a).scaled_local(Vector3(1, l, 1)), (from + to) * 0.5))
			var r: float = [1.15, 1.25, 1.5, 1.2, 1.1][k]
			discs.append(Transform3D(Basis(Vector3.BACK, a).scaled_local(Vector3.ONE * r * 2.0), to + Vector3(0, 0, 0.12 + 0.05 * (k % 3))))
			dcus.append(Color(((k + (0 if s < 0 else 2)) % 5) / 4.0, fposmod(k * 0.37 + s * 0.21, 1.0), 0, 0))
	var lolly := Kit.m("candy_lolly")
	Themes._multi(root, Themes._quad(Vector2.ONE), lolly, discs, dcus)
	Themes._multi(root, Kit.cyl(0.075, 0.075, 1.0, 8), Themes._std(Color("f8f0e8"), 0.0, 0.6), sticks)
	# bears
	var bx := []
	var bc := []
	var cols := [Color("ff2848"), Color("ff9a10"), Color("58d020"), Color("ffd820"), Color("20b0f0"), Color("ff5090")]
	for k in 12:
		bx.append(Transform3D(Basis().scaled(Vector3.ONE * (0.95 + 0.25 * fposmod(k * 0.37, 1.0))), Vector3(-22.0 + k * 3.7, -2.08, -2.3 + 0.8 * (k % 3) * 0.6)))
		var q: Color = cols[k % cols.size()]
		bc.append(Color(q.r, q.g, q.b, fposmod(k * 0.618 + 0.1, 1.0)))
	var bear := Kit.m("candy_bear")
	Themes._multi(root, _bear(), bear, bx, bc)
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-40, -10, -20), Vector3(80, 40, 40))
	# lamps over the shelves
	var lamps := []
	for d: Array in [[-17.4, 22.6, -3.0], [17.4, 22.9, -3.0]]:
		var h := Kit.node(root, Vector3(d[0], d[1] + 6.0, d[2]))
		Kit.put(h, BlockMesh.merge([_p(Kit.cyl(0.05, 0.05, 6.0, 5), Vector3(0, -3.0, 0), DARK), _p(Kit.cyl(0.35, 1.9, 1.2, 24), Vector3(0, -6.2, 0), PINK), _p(Kit.cyl(1.92, 1.95, 0.16, 24), Vector3(0, -6.8, 0), BRASS),
			_p(Kit.ball(0.72, 14), Vector3(0, -6.95, 0), BULB)]), stuff)
		var g := Kit.put(h, Themes._quad(Vector2(11, 11)), Kit.m("glow", {"col": Color("ffb870"), "power": 0.26, "shape": 2}), Vector3(0, -7.1, 0.9))
		g.material_override.render_priority = -5
		lamps.append([h, g.material_override, d[0]])
	# canes up the well's sides
	var cane := Kit.m("candy_twist", {"pitch": 0.62})
	out.on_well = []
	for s in [-1, 1]:
		var mi := MeshInstance3D.new()
		mi.mesh = BlockMesh.merge([_p(Kit.cyl(0.30, 0.30, 21.0, 16), Vector3(0, 0, 0), 0), _p(Kit.ball(0.44, 14), Vector3(0, 10.6, 0), 0)])
		mi.material_override = cane
		mi.position = Vector3(s * 5.42, 10.2, 0.42)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.on_well.append(mi)
	Themes._motes(root, 110, {"col": Color("ffd8e8"), "col2": Color("fff4e8"), "size": 0.055, "power": 0.5, "drift": Vector3(0.1, -0.15, 0.0), "sway": 0.6})
	Act.weather(root, out, 320, {"col": Color("ff5a9a"), "col2": Color("ffe070"), "size": 0.13, "power": 1.3, "drift": Vector3(0.6, -5.0, 0.3), "sway": 1.6}, func() -> float: return World.drive)
	# four lines: out of the jars with them
	for q: Array in [["ff3a70", "ffd040", -1.0], ["40b8f0", "a050e0", 1.0]]:
		var s: float = q[2]
		Act.shaken(root, out, BlockMesh.rounded(0.34, 0.30, 2), 110, [[Vector3(s * 19.0, 8.5, -4.6), Vector3(5, 1.0, 0.8)], [Vector3(s * 19.0, 15.0, -4.6), Vector3(5, 1.0, 0.8)], [Vector3(s * 13.0, 3.0, -4.0), Vector3(4, 1.0, 0.8)]],
			{"col": Color(q[0]), "col2": Color(q[1]), "lit": 0.30, "grav": 30.0, "out_": Vector3(9, 13, 8)}, -1.8, 3.4)
	var pass_ := Kit.m("pass_candy")
	var st := {"run": 0.0, "jolt": 0.0, "ang": 0.4, "boom": 99.0, "drive": -1.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var dt := World.dt
		var boom := Act.blast(1.6)
		if World.boom_t < st.boom:
			pass_.set_shader_parameter("side_", World.boom_side)
		st.boom = World.boom_t
		pass_.set_shader_parameter("wind", Act.blast(1.35))
		st.run += dt * (0.10 + 0.10 * heat + 1.5 * World.drive + 4.0 * boom)
		st.jolt += dt * (0.02 * heat + 1.6 * World.clear + 3.2 * boom + 0.55 * World.drive + 0.5 * World.land)
		st.ang += dt * (0.55 + 0.30 * heat + 3.0 * World.drive + 7.0 * boom)
		back.set_shader_parameter("run", st.run)
		back.set_shader_parameter("boom", boom)
		lolly.set_shader_parameter("run", st.run * 1.6)
		lolly.set_shader_parameter("shine", 0.25 * beat * World.drive + 0.4 * boom)
		cane.set_shader_parameter("run", st.run)
		cane.set_shader_parameter("lit", 0.08 + 0.05 * heat * beat + 0.18 * World.drive)
		taffy.set_shader_parameter("ang", -st.ang)
		for m: ShaderMaterial in [jar, globe]:
			m.set_shader_parameter("jolt", st.jolt)
			m.set_shader_parameter("jump", boom)
		bear.set_shader_parameter("t", World.boom_t)
		if absf(World.drive - st.drive) > 0.001:
			st.drive = World.drive
			for m: ShaderMaterial in [back, jar, globe, taffy, bear, pass_]:
				m.set_shader_parameter("drive", World.drive)
			stuff.set_shader_parameter("dim", World.drive * 0.75)
		for i in lamps.size():
			var l: Array = lamps[i]
			(l[0] as Node3D).rotation.z = 0.03 * sin(time * 0.9 + i) + 0.45 * boom * sin(World.boom_t * 5.0 + i) * World.boom_side + 0.08 * World.drive * sin(time * 4.0 + i * 2.0)
			(l[1] as ShaderMaterial).set_shader_parameter("power", (0.26 + 0.08 * heat * beat + 0.35 * World.drive * beat) * (1.0 - 0.7 * World.over) * (1.0 - 0.5 * World.hush)))
	Kit.behind(root)
	out.pass = pass_
	out.pass_well = true
	out.take = 6
	out.soft_frame = true
	out.dusk = Vector3(0.78, 0.60, 0.94)
	out.haze = Color("240814")
	out.haze_k = 0.12
	out.grade = Vector4(0.12, 0.90, 0.32, 1.0)
	out.dust = Color("ffe8f4")
	out.well = {"base": Color(0.030, 0.008, 0.020, 0.95), "line": Color("6a2c4c"), "style": 0, "line_w": 0.022}
	out.frame = {"base": Color("f0b8c8"), "glow": Color("ff6aa0"), "metal": 0.0, "rough": 0.3, "lit": 0.10}
	out.vignette = 0.32
