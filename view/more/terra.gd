extends RefCounted
## TERRARIUM: moss, ferns, mushrooms and a snail behind a wet pane. The blocks are cushions of moss with what grows on them; the snail
## creeps up the well's frame, over the branch across its top, down the other side, and starts again.

static func block_mesh(_t: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	# five domes (UV across them, UV2 which and 1), 34 leaves (UV along and across, UV2 which and 2), then the moss itself
	const SEG := 11
	const RINGS := 3
	for i in 5:
		st.set_uv2(Vector2(i, 1))
		for j in RINGS + 1:
			for k in SEG if j < RINGS else 1:
				var th := PI * 0.5 * j / RINGS
				var ph := TAU * k / SEG
				var d := Vector3(cos(th) * cos(ph), cos(th) * sin(ph), sin(th))
				st.set_normal(d)
				st.set_uv(Vector2(d.x, d.y))
				st.add_vertex(d)
		for j in RINGS:
			for k in SEG:
				var a := n + j * SEG + k
				var b := n + j * SEG + (k + 1) % SEG
				if j == RINGS - 1:
					for q: int in [a, n + RINGS * SEG, b]:
						st.add_index(q)
				else:
					for q: int in [a, a + SEG, b, b, a + SEG, b + SEG]:
						st.add_index(q)
		n += RINGS * SEG + 1
	const L := [[0.0, 0.0], [0.36, -1.0], [0.36, 1.0], [0.74, -1.0], [0.74, 1.0], [1.0, 0.0]]
	st.set_normal(Vector3.BACK)
	for i in 34:
		st.set_uv2(Vector2(i, 2))
		for c: Array in L:
			st.set_uv(Vector2(c[0], c[1]))
			st.add_vertex(Vector3(c[0] - 0.5, c[1] * 0.1, 0.5))
		for k: int in [0, 2, 1, 1, 2, 4, 1, 4, 3, 3, 4, 5]:
			st.add_index(n + k)
		n += L.size()
	BlockMesh._cube_of(st, BlockMesh.rounded(0.488, 0.17, 3, 3), n)
	return BlockMesh._welds(BlockMesh._done(st), 0.488, 0.318, 0.318)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rock(6, Vector3(0.6, 0.45, 0.5), 0.7, 4)


static func _high(x: float, z: float, nz: FastNoiseLite) -> float:
	var a := absf(x)
	var h := -2.6 + 4.2 * smoothstep(5.0, 15.0, a) + 4.5 * smoothstep(13.0, 30.0, a) + (-z - 3.0) * 0.10
	return h + nz.get_noise_2d(x, z) * 1.9 + nz.get_noise_2d(x * 3.1, z * 3.1) * 0.55


## The ground: a sheet over that, finer near.
static func _ground(nz: FastNoiseLite) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 64
	const NZ := 22
	for j in NZ + 1:
		for i in NX + 1:
			var x := lerpf(-34.0, 34.0, float(i) / NX)
			var z := -2.2 - 24.0 * pow(float(j) / NZ, 1.5)
			var e := 0.25
			st.set_normal(Vector3(_high(x - e, z, nz) - _high(x + e, z, nz), 2.0 * e, _high(x, z - e, nz) - _high(x, z + e, nz)).normalized())
			st.add_vertex(Vector3(x, _high(x, z, nz), z))
	for j in NZ:
		for i in NX:
			var a := j * (NX + 1) + i
			for q: int in [a, a + NX + 1, a + 1, a + 1, a + NX + 1, a + NX + 2]:
				st.add_index(q)
	return BlockMesh.finish(st)


## What is under its near edge, down out of sight. UV.y: how far under.
static func _cut(nz: FastNoiseLite) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 64
	for i in NX + 1:
		var x := lerpf(-34.0, 34.0, float(i) / NX)
		var y := _high(x, -2.2, nz)
		for d: float in [0.0, 14.0]:
			st.set_uv(Vector2(0, d))
			st.add_vertex(Vector3(x, y - d, -2.2))
	for i in NX:
		for q: int in [0, 2, 1, 1, 2, 3]:
			st.add_index(i * 2 + q)
	return BlockMesh.finish(st)


## A tube along a path that may wind: at(u) gives [middle, how thick], u 0..1. UV: along, round.
static func _tube(n: int, segs: int, at: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n + 1:
		var u := float(i) / n
		var c: Array = at.call(u)
		var t: Vector3 = ((at.call(u + 0.004)[0] as Vector3) - (at.call(u - 0.004)[0] as Vector3)).normalized()
		var s := t.cross(Vector3.BACK).normalized()
		var b := s.cross(t)
		for k in segs + 1:
			var a := TAU * k / segs
			var d := s * cos(a) + b * sin(a)
			st.set_normal(d)
			st.set_uv(Vector2(u, float(k) / segs))
			st.add_vertex((c[0] as Vector3) + d * float(c[1]))
	for i in n:
		for k in segs:
			var a := i * (segs + 1) + k
			for q: int in [a, a + segs + 1, a + 1, a + 1, a + segs + 1, a + segs + 2]:
				st.add_index(q)
	return BlockMesh.finish(st)


## A snail's shell, half its height to 1: three turns, its middle standing out towards +z.
static func _shell() -> ArrayMesh:
	return _tube(64, 9, func(u: float) -> Array:
		var a := u * TAU * 2.85
		var r := 0.62 * exp(0.245 * (a - TAU * 2.85))
		return [Vector3(cos(a) * r, sin(a) * r, 0.40 * (1.0 - u) * (1.0 - u * 0.4)), r * 0.60 + 0.004])


## The snail, from the end of its foot to its head: flat below, round above.
static func _slug() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 22
	const S := 10
	for i in N + 1:
		var u := float(i) / N
		var x := lerpf(-1.05, 1.0, u)
		var w := 0.27 * pow(sin(PI * clampf(pow(u, 0.75) * 0.94 + 0.03, 0.0, 1.0)), 0.6)
		var h := 0.06 + 0.24 * smoothstep(0.0, 0.5, u) + 0.16 * smoothstep(0.72, 0.95, u) - 0.24 * smoothstep(0.93, 1.0, u)
		var lift := 0.16 * smoothstep(0.78, 1.0, u)
		for k in S + 1:
			var a := PI * k / S
			st.set_normal(Vector3(0.0, sin(a) + 0.05, cos(a)).normalized())
			st.set_uv(Vector2(u, float(k) / S))
			st.add_vertex(Vector3(x, lift * 0.6 + sin(a) * h, cos(a) * w))
	for i in N:
		for k in S:
			var a := i * (S + 1) + k
			for q: int in [a, a + S + 1, a + 1, a + 1, a + S + 1, a + S + 2]:
				st.add_index(q)
	return BlockMesh.finish(st)


## A tree frog, sitting: all of it but its eyes and its throat one mesh. [node, eyes, throat, how far up it is in a leap]
static func _frog(root: Node3D, at: Vector3, side: float) -> Dictionary:
	var n := Kit.node(root, at)
	n.rotation = Vector3(0.0, -side * 0.50, 0.0)
	n.scale = Vector3.ONE * 1.25
	var b := Kit.ball(1.0, 16)
	var x := func(at_: Vector3, s: Vector3, r := Vector3.ZERO) -> Transform3D: return Transform3D(Basis.from_euler(r) * Basis.from_scale(s), at_)
	var parts := [[b, x.call(Vector3(0, 0.02, -0.25), Vector3(0.62, 0.52, 0.80), Vector3(-0.35, 0, 0)), Color(0, 0, 0)], [b, x.call(Vector3(0, 0.40, 0.40), Vector3(0.62, 0.38, 0.55)), Color(0, 0, 0)]]
	for s: float in [-1.0, 1.0]:
		parts.append([b, x.call(Vector3(s * 0.36, 0.70, 0.42), Vector3(0.21, 0.21, 0.21)), Color(0, 0, 0)])                     # the lids
		parts.append([b, x.call(Vector3(s * 0.72, -0.16, -0.28), Vector3(0.24, 0.40, 0.56), Vector3(-0.5, s * 0.35, 0)), Color(0.5, 0, 0)])     # thighs
		parts.append([b, x.call(Vector3(s * 0.62, -0.26, 0.42), Vector3(0.12, 0.36, 0.13), Vector3(0.1, 0, s * 0.35)), Color(0, 0, 0)])          # arms
		for k in 3:
			parts.append([b, x.call(Vector3(s * (0.62 + 0.16 * (k - 1)), -0.58, 0.60 - 0.05 * absf(k - 1.0)), Vector3(0.085, 0.07, 0.10)), Color(1, 0, 0)])        # toes
			parts.append([b, x.call(Vector3(s * (0.98 + 0.13 * (k - 1)), -0.58, 0.14), Vector3(0.085, 0.07, 0.12)), Color(1, 0, 0)])
	Kit.put(n, BlockMesh.merge(parts), Kit.m("terra_frog", {"side": side}))
	var th := Kit.put(n, b, Kit.m("terra_frog", {"what": 1}), Vector3(0, 0.12, 0.62), Vector3.ZERO, Vector3(0.36, 0.20, 0.30))
	var eyes := []
	for s: float in [-1.0, 1.0]:
		eyes.append(Kit.put(n, b, Kit.m("terra_frog", {"what": 2}), Vector3(s * 0.42, 0.68, 0.60), Vector3.ZERO, Vector3.ONE * 0.20))
	return {"n": n, "eyes": eyes, "throat": th, "at": at, "ry": n.rotation.y}


static func _frog_tick(f: Dictionary, i: int, time: float, _dt: float) -> void:
	# it watches the piece, blinks, croaks on the beat when it is lively; a blast sends it up in the air
	var n: Node3D = f.n
	var t := maxf(0.0, World.boom_t - 0.05 - 0.10 * i)
	var up := maxf(0.0, sin(minf(t, 1.1) / 1.1 * PI)) if World.boom_t < 2.0 else 0.0
	n.position = f.at + Vector3(0, up * 3.4, 0)
	n.rotation = Vector3(-0.5 * up, f.ry + clampf((World.piece_x - (f.at as Vector3).x) * 0.012, -0.35, 0.35), clampf((World.piece_y - 12.0) * 0.012, -0.1, 0.1) * (1.0 if i == 0 else -1.0))
	var shut := fmod(time + i * 1.7, 5.3 + i) < 0.13 or fmod(time + i, 11.7) < 0.10
	var look := Vector2(World.piece_x - (f.at as Vector3).x, World.piece_y - (f.at as Vector3).y).limit_length(12.0) / 12.0
	for e: MeshInstance3D in f.eyes:
		var m: ShaderMaterial = e.material_override
		if f.get("look", Vector2.INF).distance_to(look) > 0.01:
			m.set_shader_parameter("look", look)
		if f.get("shut", false) != shut:
			m.set_shader_parameter("shut", 1.0 if shut else 0.0)
	f.look = look
	f.shut = shut
	f.throat.scale = Vector3(0.36, 0.20, 0.30) * (1.0 + 0.10 * sin(time * 6.0 + i) + 0.75 * smoothstep(0.6, 1.0, sin(time * 0.8 + World.heat_t * 0.5 + i * 2.6)) * absf(sin(time * 7.0)))


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("08160e")
	env.ambient_light_color = Color("a0c8a0")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 0.95
	Themes._sun(root, Color("fff4d0"), 0.9, Vector3(-48, -30, 0), false)
	var back := Kit.backdrop(root, "terra", {}, -30.0)
	var nz := FastNoiseLite.new()
	nz.seed = 3
	nz.frequency = 0.16
	var moss := Kit.m("terra_moss")
	Themes._mesh(root, _ground(nz), moss)
	var soil := Kit.m("terra_soil")
	Themes._mesh(root, _cut(nz), soil)
	var rng := RandomNumberGenerator.new()
	rng.seed = 66
	# ferns: thick at both sides, great ones in front, a few small ones far back
	var xfs := []
	var cus := []
	var fern := func(x: float, z: float, l: float, lean: float, turn := 0.0) -> void:
		var b := Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.35))
		xfs.append(Transform3D(b, Vector3(x, _high(x, z, nz) - 0.25, z)))
		cus.append(Color(l, clampf(lean, -1.0, 1.0), rng.randf(), rng.randf()))
	for s: float in [-1.0, 1.0]:
		for c: Array in [[15.0, -5.5, 8.6, 7], [20.5, -8.0, 11.0, 8], [11.4, -7.5, 5.2, 6], [25.0, -13.0, 12.0, 7], [16.5, -13.0, 8.0, 6], [10.0, -14.0, 6.0, 5]]:
			var n: int = c[3]
			for k in n:
				var f := (k + 0.5) / n * 2.0 - 1.0
				fern.call(s * (c[0] + rng.randf_range(-0.5, 0.5)), c[1] + rng.randf_range(-0.6, 0.6), c[2] * rng.randf_range(0.72, 1.08), f * 0.95 - s * 0.10, rng.randf_range(-0.5, 0.5))
	for k in 12:
		var x := rng.randf_range(-24.0, 24.0)
		fern.call(x, rng.randf_range(-20.0, -16.0), rng.randf_range(3.0, 6.0), rng.randf_range(-0.8, 0.8))
	var frond := Kit.m("terra_frond")
	Themes._multi(root, BlockMesh.tuft(36), frond, xfs, cus)
	_wide(root)
	# broad leaves with bright veins, low down
	xfs = []
	cus = []
	for d: Array in [[-8.6, -3.4, 1.5, 0.2], [-13.0, -3.4, 2.1, 0.8], [-16.6, -4.0, 1.7, 0.3], [8.8, -3.6, 1.6, 0.8], [12.2, -3.2, 1.9, 0.2], [16.8, -4.2, 2.1, 0.7], [-11.0, -9.0, 1.8, 0.9], [13.6, -9.0, 1.9, 0.1]]:
		xfs.append(Transform3D(Basis(), Vector3(d[0], _high(d[0], d[1], nz) + 0.15, d[1])))
		cus.append(Color(d[2], 0.0, rng.randf(), d[3]))
	var broad := Kit.m("terra_frond", {"kind": 1})
	Themes._multi(root, BlockMesh.tuft(12), broad, xfs, cus)
	_wide(root)
	var hang := []
	var hangc := []
	var frogs := []
	var limb := Kit.m("terra_moss", {"bark": 1.0})
	# mushrooms in troops
	var stalk := _tube(8, 9, func(u: float) -> Array: return [Vector3(0.10 * sin(u * 2.0), u, 0.0), lerpf(0.15, 0.085, u)])
	var cap := SphereMesh.new()
	cap.radius = 0.5
	cap.height = 0.62
	cap.is_hemisphere = false
	cap.radial_segments = 18
	cap.rings = 9
	var shroom := BlockMesh.merge([[stalk, Transform3D(), Color(0, 0, 0)], [cap, Transform3D(Basis(), Vector3(0.09, 1.0, 0)), Color(1, 0, 0)]])
	xfs = []
	cus = []
	for d: Array in [[-10.4, -4.4, 0, 6, 2.3], [-15.0, -3.2, 1, 7, 1.7], [14.4, -3.6, 0, 7, 2.4], [10.2, -5.0, 2, 6, 2.0], [-18.6, -6.0, 2, 5, 3.0], [19.6, -7.0, 1, 6, 3.0], [-12.0, -12.0, 0, 5, 3.4], [15.0, -13.0, 2, 5, 3.6]]:
		for k in int(d[3]):
			var x: float = d[0] + rng.randf_range(-1.3, 1.3)
			var z: float = d[1] + rng.randf_range(-0.8, 0.8)
			var h: float = d[4] * rng.randf_range(0.40, 1.0)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(h * 0.85, h, h * 0.85))
			xfs.append(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.3, 0.3)) * b, Vector3(x, _high(x, z, nz) - 0.12, z)))
			cus.append(Color((d[2] + 0.5) / 3.0, rng.randf(), 0, 0))
	var shrooms := Kit.m("terra_shroom")
	Themes._multi(root, shroom, shrooms, xfs, cus)
	# old boughs across the upper corners, ferns hanging off them, and a frog on each side's
	for d: Array in [[-1.0, 0.0], [1.0, 1.4]]:
		var sd: float = d[0]
		var dy: float = d[1]
		var path := func(u: float) -> Vector3: return Vector3(sd * lerpf(27.0, 7.6, u), 19.2 + dy - 3.4 * sin(u * 2.3) + 1.6 * u * u * u + 0.35 * sin(u * 13.0), -7.0 + 1.6 * sin(u * 3.0))
		Themes._mesh(root, _tube(36, 10, func(u: float) -> Array: return [path.call(u), lerpf(0.85, 0.14, pow(clampf(u, 0.0, 1.0), 1.4)) * (1.0 + 0.10 * sin(u * 31.0))]), limb)
		Themes._mesh(root, _tube(14, 7, func(u: float) -> Array: return [(path.call(0.52) as Vector3) + Vector3(-sd * u * 2.6, u * 3.0 + 0.5 * sin(u * 5.0), 0.3), lerpf(0.26, 0.05, u)]), limb)
		for k in 15:
			var u := 0.18 + 0.78 * (k + rng.randf()) / 15.0
			var b := Basis(Vector3.BACK, PI + rng.randf_range(-0.5, 0.5)) * Basis(Vector3.UP, rng.randf_range(-0.7, 0.7))
			hang.append(Transform3D(b, (path.call(u) as Vector3) + Vector3(0, -0.1, 0.3)))
			hangc.append(Color(rng.randf_range(2.2, 4.6) * (1.15 - 0.6 * u), rng.randf_range(-0.7, 0.7), rng.randf(), rng.randf()))
		for k in 9:
			var u := 0.15 + 0.7 * (k + rng.randf()) / 9.0
			hang.append(Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.5)), (path.call(u) as Vector3) + Vector3(0, 0.2, 0.1)))
			hangc.append(Color(rng.randf_range(1.2, 2.4), rng.randf_range(-0.9, 0.9), rng.randf(), rng.randf()))
		frogs.append(_frog(root, (path.call(0.47 if sd < 0 else 0.50) as Vector3) + Vector3(0, 0.62, 0.45), sd))
	Themes._multi(root, BlockMesh.tuft(36), frond, hang, hangc)
	_wide(root)
	# empty shells lie about
	var shell := _shell()
	for d: Array in [[-12.2, -2.7, 1.3, "e8923a", 0.5], [11.0, -2.6, 1.0, "d8b070", -0.6], [17.6, -3.6, 1.6, "c8683a", 0.9], [-17.8, -3.4, 1.0, "e0c890", -0.3]]:
		var y := _high(d[0], d[1], nz)
		Themes._mesh(root, shell, Kit.m("terra_snail", {"col": Color(d[3])}), Vector3(d[0], y + d[2] * 0.42, d[1]), Vector3(-0.35, d[4], d[4] * 2.0), Vector3.ONE * d[2] * 0.95)
	# spores in the light, fireflies when it lights itself
	Themes._motes(root, 170, {"col": Color("e8ffb0"), "col2": Color("a0e8c0"), "size": 0.075, "power": 0.55, "drift": Vector3(0.12, 0.22, 0.0), "sway": 1.4})
	Act.weather(root, out, 260, {"col": Color("60ffd0"), "col2": Color("d8ff50"), "size": 0.26, "power": 1.5, "drift": Vector3(0.6, 1.1, 0.2), "sway": 2.2, "centre": Vector3(0, 9, -3), "box": Vector3(40, 26, 10)}, func() -> float: return World.drive)
	# a blast tears leaves off, and moss
	Act.shaken(root, out, Themes._quad(Vector2(0.62, 0.30)), 150, [[Vector3(-14, 7, -5), Vector3(4, 5, 2)], [Vector3(14, 7, -5), Vector3(4, 5, 2)]],
		{"col": Color("3a8a24"), "col2": Color("b0d84a"), "lit": 0.35, "grav": 9.0, "drag": 3.0, "out_": Vector3(8, 5, 7)}, -1.6, 4.4)
	Act.shaken(root, out, Kit.ball(0.16, 6), 130, [[Vector3(-13, 21, -2), Vector3(5, 2, 2)], [Vector3(13, 21, -2), Vector3(5, 2, 2)]],
		{"col": Color("b8f0e0"), "col2": Color("ffffff"), "lit": 0.8, "grav": 30.0, "rough": 0.1, "out_": Vector3(1, 0, 3)}, -2.2, 2.6)
	# the branch over the well, and the snail
	var bark := Kit.m("terra_moss", {"bark": 1.0})
	var bough := _tube(26, 8, func(u: float) -> Array: return [Vector3(lerpf(-6.1, 6.1, u), 21.05 + 0.16 * sin(u * 9.0), 0.1), 0.24 + 0.05 * sin(u * 23.0) + 0.05 * sin(u * 51.0)])
	var branch := Themes._mesh(null, bough, bark)
	var slime := Kit.m("terra_slime", {"len": 21.5})
	var strip := Themes._mesh(null, Themes._quad(Vector2(1.1, 21.5)), slime, Vector3(5.465, 10.2, 0.25), Vector3(0, PI / 2, 0))
	var snail := Node3D.new()
	var skin := Kit.m("terra_snail", {"what": 1})
	Themes._mesh(snail, _slug(), skin)
	var house := Themes._mesh(snail, shell, Kit.m("terra_snail", {"col": Color("ff8a1e")}), Vector3(-0.20, 0.80, 0.02), Vector3(0, 0, 0.35), Vector3.ONE * 0.80)
	var eyes := []
	var flesh := Themes._std(Color("d0a468"), 0.0, 0.5, Color("8a6434"), 0.5)
	var black := Themes._std(Color("100804"), 0.0, 0.1)
	for s: float in [-1.0, 1.0]:
		var e := Kit.node(snail, Vector3(0.84, 0.36, s * 0.11))
		Kit.put(e, Kit.cyl(0.026, 0.045, 0.52, 6), flesh, Vector3(0, 0.26, 0))
		Kit.put(e, Kit.ball(0.066, 8), black, Vector3(0, 0.54, 0))
		eyes.append(e)
	out.on_well = [branch, strip, snail]
	var st := {"s": 9.0, "tuck": 0.0, "drive": 0.0, "run": 3.0, "blow": 0.0}
	var mats := [back.material_override, moss, soil, bark, limb, frond, broad, shrooms]
	out.pass = Kit.m("pass_terra")
	out.tick.append(func(time: float, _heat: float, _beat: float) -> void:
		var dt := World.dt
		# the snail: draws in when something lands hard near it or goes off, waits, looks out again
		var scare := World.boom_t < 2.4 or World.hush > 0.3 or World.land > 0.7 and World.piece_x > 1.0
		st.tuck = move_toward(st.tuck, 1.0 if scare else 0.0, dt * (9.0 if scare else 0.55))
		st.s += dt * (0.30 + 0.25 * World.drive + 0.35 * World.danger) * (1.0 - st.tuck)
		var w := _way(fposmod(st.s, 58.0))
		snail.position = w[0]
		snail.basis = w[1]
		skin.set_shader_parameter("tuck", st.tuck)
		skin.set_shader_parameter("go", st.s)
		house.position = Vector3(-0.20, 0.80 - 0.20 * st.tuck, 0.02)
		house.rotation.z = 0.35 + 0.05 * sin(st.s * 4.5)
		slime.set_shader_parameter("at", fposmod(st.s, 58.0))
		var to := snail.global_transform.affine_inverse() * Vector3(World.piece_x, World.piece_y, 1.0) if snail.is_inside_tree() else Vector3.RIGHT
		for i in 2:
			eyes[i].scale = Vector3.ONE * maxf(0.01, 1.0 - 1.25 * st.tuck)
			eyes[i].rotation = Vector3((-0.30 + 0.6 * i) + 0.12 * sin(time * 0.9 + i * 2.0), 0.0, -0.35 - 0.45 * clampf(to.x * 0.2, -1.0, 1.0) + 0.16 * sin(time * 0.7 + i))
		for i in frogs.size():
			_frog_tick(frogs[i], i, time, dt)
		# rain on the glass
		st.run += dt * (0.085 + 0.10 * World.danger + 0.10 * World.drive + 0.95 * Act.blast(0.9))
		out.pass.set_shader_parameter("run", st.run)
		var k := Act.blast(1.5)
		var blow := k * k * 1.1
		if absf(blow - st.blow) > 0.001:
			st.blow = blow
			frond.set_shader_parameter("blow", blow)
			broad.set_shader_parameter("blow", blow)
		if absf(World.drive - st.drive) > 0.002:
			st.drive = World.drive
			for m: ShaderMaterial in mats:
				m.set_shader_parameter("drive", st.drive)
			out.pass.set_shader_parameter("drive", st.drive))
	out.pass_well = true
	out.take = 0
	out.haze = Color(0.020, 0.060, 0.035)
	out.haze_k = 0.10
	out.grade = Vector4(0.10, 0.88, 0.20, 1.0)
	out.dusk = Vector3(0.62, 0.78, 0.92)
	out.fear = Vector4(0.80, 0.78, 0.36, 0.7)                 # (not red: what dries out goes yellow)
	out.dust = Color("c8e890")
	out.well = {"base": Color(0.012, 0.030, 0.020, 0.95), "line": Color("24502e"), "style": 1, "line_w": 0.05}
	out.soft_frame = true
	out.frame = {"base": Color("3a4a22"), "glow": Color("a0ff60"), "metal": 0.0, "rough": 0.9, "lit": 0.10}
	out.vignette = 0.22


## The snail's way: up the right post, over the branch, down the left. Where it is, and how it lies there.
static func _way(s: float) -> Array:
	var up := 22.6
	if s < up:                                                # its foot on the post's outer side
		return [Vector3(5.46, -1.6 + s, 0.95), Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)).rotated(Vector3.UP, -0.30)]
	s -= up
	if s < 1.0:                                               # over the corner
		var a := s * PI * 0.5
		return [Vector3(5.46 - 0.33 * s, 21.0 + 0.32 * sin(a), 0.95 - 0.65 * s), Basis(Vector3(-sin(a), cos(a), 0), Vector3(cos(a), sin(a), 0), Vector3(0, 0, -1)).rotated(Vector3.UP, -0.30 * (1.0 - s))]
	s -= 1.0
	if s < 10.2:
		return [Vector3(5.13 - s, 21.32 + 0.16 * sin((5.13 - s + 6.1) / 12.2 * 9.0) - 0.02, 0.30), Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))]
	s -= 10.2
	if s < 1.0:                                               # it turns down, and round to the front
		var a := s * PI * 0.5
		return [Vector3(-5.07 - 0.17 * sin(a), 21.3 - 0.4 * s, 0.30 + 0.48 * s), Basis(Vector3(-cos(a), -sin(a), 0), Vector3(-sin(a), cos(a), 0).lerp(Vector3(0, 0, 1), s).normalized(), Vector3.FORWARD).orthonormalized()]
	s -= 1.0
	return [Vector3(-5.24, 20.9 - s, 0.78), Basis(Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))]


## Things put along the shader's own ways are bigger than their mesh: they are never left out.
static func _wide(root: Node3D) -> void:
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 80, 80))
