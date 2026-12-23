extends RefCounted
## LAUNDROMAT: pink tiles, a wall of machines tumbling, the wash on the line, two sock puppets who have been waiting for their
## owner for a while. The blocks are the wash itself.

const FRONT := -4.0                                        # where the machines' fronts are


static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.492, 0.17, 3, 4)


static func chunk_mesh(_t: int) -> Mesh:                   # suds
	return Kit.ball(0.5, 12)


static func _door() -> ArrayMesh:
	var parts := [[Kit.ring(1.60, 2.06, 40), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), Color(0, 0, 0)]]
	var cap := SphereMesh.new()                            # the glass: a shallow bowl of it
	cap.radius = 1.66
	cap.height = 1.66
	cap.is_hemisphere = true
	cap.radial_segments = 28
	cap.rings = 5
	parts.append([cap, Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(1, 0.30, 1)), Vector3(0, 0, 0.02)), Color(0.5, 0, 0)])
	parts.append([Kit.box(0.34, 0.95, 0.30), Transform3D(Basis(), Vector3(2.06, 0, 0.12)), Color(1, 0, 0)])
	parts.append([Kit.cyl(0.13, 0.13, 1.1, 8), Transform3D(Basis(), Vector3(-2.06, 0, 0.10)), Color(1, 0, 0)])
	return BlockMesh.merge(parts)


## A rope that hangs from a to b.
static func _rope(a: Vector3, b: Vector3, sag: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 20
	for i in N + 1:
		var u := float(i) / N
		var c := a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
		for k in 6:
			var d := Vector3(0, cos(TAU * k / 6.0), sin(TAU * k / 6.0))
			st.set_normal(d)
			st.add_vertex(c + d * 0.06)
	for i in N:
		for k in 6:
			var p := i * 6 + k
			var q := i * 6 + (k + 1) % 6
			for v: int in ([p, p + 6, q, q, p + 6, q + 6] if b.x < a.x else [p, q, p + 6, q, q + 6, p + 6]):
				st.add_index(v)
	return BlockMesh.finish(st)


static func _last(root: Node3D) -> MultiMeshInstance3D:
	var mi: MultiMeshInstance3D = root.get_child(root.get_child_count() - 1)
	mi.custom_aabb = AABB(Vector3(-60, -40, -40), Vector3(120, 120, 80))
	return mi


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("40202c")
	env.ambient_light_color = Color("fff0f0")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 0.95
	Themes._sun(root, Color("fff4ea"), 0.9, Vector3(-44, 24, 0), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 68
	var mach := Kit.m("laundry_machine")
	var door := Kit.m("laundry_door")
	door.render_priority = -6
	var wall := Kit.m("laundry_room")
	var floor_ := Kit.m("laundry_room", {"what": 1})
	var tube := Kit.m("laundry_room", {"what": 3})
	var dial := Kit.m("laundry_room", {"what": 2})
	Themes._mesh(root, Themes._quad(Vector2(90, 70)), wall, Vector3(0, 20, -9.5))
	Themes._mesh(root, Themes._quad(Vector2(80, 26)), floor_, Vector3(0, -1.35, 2), Vector3(-PI / 2, 0, 0))
	var xfs := []
	var drs := []
	var cus := []
	for s: float in [-1.0, 1.0]:
		for i in 5:
			for j in 2:
				var at := Vector3(s * (7.8 + 5.5 * i), 1.75 + 6.1 * j, FRONT - 2.4)
				xfs.append(Transform3D(Basis.from_scale(Vector3(5.4, 6.0, 4.8)), at))
				drs.append(Transform3D(Basis(), at + Vector3(0, -0.40, 2.42)))
				cus.append(Color(rng.randf(), float(j), rng.randf(), 0))
	Themes._multi(root, BlockMesh.rounded(0.5, 0.035, 2), mach, xfs, cus)
	Themes._multi(root, _door(), door, drs, cus)
	# what stands on them
	var shelf := Kit.m("laundry_shelf")
	xfs = []
	cus = []
	var bxf := []
	var bcu := []
	for s: float in [-1.0, 1.0]:
		var x := 6.4
		while x < 31.0:
			var bottle := rng.randf() < 0.4
			var w := rng.randf_range(1.3, 1.7) if bottle else rng.randf_range(1.7, 2.5)
			var h := rng.randf_range(2.6, 3.4) if bottle else rng.randf_range(2.6, 4.0)
			var tr := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)).scaled(Vector3(w, h, 1.4)), Vector3(s * (x + w / 2), 10.87 + h / 2, -5.4 - rng.randf()))
			(bxf if bottle else xfs).append(tr)
			(bcu if bottle else cus).append(Color(rng.randf(), rng.randf(), rng.randf(), 0))
			x += w + rng.randf_range(0.12, 0.7) + (1.6 if rng.randf() < 0.18 else 0.0)
	Themes._multi(root, BlockMesh.rounded(0.5, 0.05, 1), shelf, xfs, cus)
	Themes._multi(root, BlockMesh.merge([[Kit.cyl(0.42, 0.5, 0.72, 16), Transform3D(Basis(), Vector3(0, -0.14, 0)), Color(0.4, 0, 0)], [Kit.cyl(0.18, 0.42, 0.12, 16), Transform3D(Basis(), Vector3(0, 0.28, 0)), Color(0.4, 0, 0)],
		[Kit.cyl(0.22, 0.22, 0.16, 12), Transform3D(Basis(), Vector3(0, 0.42, 0)), Color(1, 0, 0)]]), shelf, bxf, bcu)
	# the line, and what is on it
	var rope := Kit.m("laundry_thing", {"what": 4})
	var cloth := Kit.m("laundry_cloth")
	xfs = []
	cus = []
	var pegs := []
	for s: float in [-1.0, 1.0]:
		for d: Array in [[Vector3(4.0, 20.6, -2.6), Vector3(24.0, 21.4, -3.4), 1.0, 7, 3.5], [Vector3(-1.0, 28.2, -3.0), Vector3(22.0, 29.0, -4.0), 1.6, 7, 4.2]]:
			var a: Vector3 = d[0] * Vector3(s, 1, 1)
			var b: Vector3 = d[1] * Vector3(s, 1, 1)
			Themes._mesh(root, _rope(a, b, d[2]), rope)
			for i: int in d[3]:
				var u := (i + 0.55) / float(d[3])
				var at := a.lerp(b, u) - Vector3(0, float(d[2]) * 4.0 * u * (1.0 - u), 0)
				var k := (i * 3 + (1 if s > 0 else 0) + (2 if d[0].y > 25 else 0)) % 4
				var z: float = d[4] * (0.80 if k == 0 else 1.0)
				xfs.append(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.06, 0.06)).scaled(Vector3(z * (1.0 if k != 0 else s), z, z)), at + Vector3(0, -z * 0.46, 0.06)))
				cus.append(Color(rng.randf(), (k + 0.5) / 4.0, rng.randf(), 0))
				for e: float in ([-0.10] if k == 0 else [-0.21, 0.21]):
					pegs.append(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.15, 0.15)), at + Vector3(e * z * (s if k == 0 else 1.0), 0.02, 0.16)))
	var sheet := Themes._quad(Vector2.ONE)
	sheet.subdivide_width = 6
	sheet.subdivide_depth = 8
	Themes._multi(root, sheet, cloth, xfs, cus)
	Themes._multi(root, Kit.box(0.14, 0.62, 0.12), Kit.m("laundry_thing", {"col": Color("e8b870")}), pegs)
	# out of the drums, when it blows
	var fl := Kit.m("laundry_cloth", {"fling": 1})
	xfs = []
	cus = []
	for i in 72:
		var at: Transform3D = drs[(i * 7) % 20]
		xfs.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(1.9, 3.1)), at.origin))
		cus.append(Color(rng.randf(), rng.randf(), rng.randf(), 0))
	Themes._multi(root, sheet, fl, xfs, cus)
	var flung := _last(root)
	flung.visible = false
	# light
	for s: float in [-1.0, 1.0]:
		Kit.put(root, Kit.box(9.0, 0.34, 0.34), tube, Vector3(s * 15.5, 24.4, -7.0))
		Kit.put(root, Kit.box(9.6, 0.5, 0.8), Themes._std(Color("e8e0e0"), 0, 0.6, Color("806068"), 0.6), Vector3(s * 15.5, 24.8, -7.0))
	Kit.put(root, Themes._quad(Vector2(3.8, 3.8)), dial, Vector3(21.4, 17.6, -8.6))
	# two who wait
	var pals := [_puppet(root, Vector3(-14.7, -1.3, 0.2), Color("f4a024"), Color("e8405c"), 1.0), _puppet(root, Vector3(14.7, -1.3, 0.2), Color("38b8c8"), Color("f8f0dc"), -1.0)]
	# foam, bubbles
	var foam := Kit.m("laundry_foam")
	var fm := Kit.put(root, Themes._quad(Vector2(70, 13)), foam, Vector3(0, 4.1, -3.15))
	fm.visible = false
	var bub := Kit.m("laundry_bubble")
	bub.render_priority = -3
	xfs = []
	cus = []
	for i in 90:
		xfs.append(Transform3D())
		cus.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	Themes._multi(root, Themes._quad(Vector2.ONE), bub, xfs, cus)
	var bubs := _last(root)
	out.pass = Kit.m("pass_laundry")
	out.pass_well = true
	var all := [mach, door, wall, floor_, tube, dial, shelf, cloth, fl, rope, foam, bub]
	for p: Dictionary in pals:
		all.append_array(p.mats)
	var st := {"boom": -1.0, "drive": -1.0, "danger": -1.0, "spin": 0.0, "up": 0.0, "high": 0.0, "n": -1}
	out.tick.append(func(time: float, _heat: float, _beat: float) -> void:
		st.spin += World.dt * (1.5 + 1.2 * World.energy + 13.0 * World.drive)
		mach.set_shader_parameter("spin", st.spin)
		st.up += World.dt * (0.035 + 0.05 * World.drive)
		bub.set_shader_parameter("up", st.up)
		var n := clampi(int(14 + 22 * World.energy + 54 * World.drive + 40 * Act.blast(4.0) + 20 * World.danger), 1, 90)
		if n != st.n:
			st.n = n
			bubs.multimesh.visible_instance_count = n
		var b := minf(World.boom_t, 9.0)
		if b != st.boom:
			st.boom = b
			for m: ShaderMaterial in all:
				m.set_shader_parameter("boom_", b)
			out.pass.set_shader_parameter("boom_", b)
			flung.visible = b < 3.3
		if absf(World.danger - st.danger) > 0.01:
			st.danger = World.danger
			for m: ShaderMaterial in [mach, tube]:
				m.set_shader_parameter("danger", World.danger)
		if absf(World.drive - st.drive) > 0.002:
			st.drive = World.drive
			for m: ShaderMaterial in all:
				m.set_shader_parameter("drive_", World.drive)
			out.pass.set_shader_parameter("drive", World.drive)
		var want := 6.0 * World.danger + 1.1 * World.drive + 5.0 * Act.blast(2.6) * smoothstep(0.0, 0.5, World.boom_t) + 1.2 * World.clear
		st.high = move_toward(st.high, want, World.dt * (5.0 if want > st.high else 2.2))
		fm.visible = st.high > 0.03
		if fm.visible:
			foam.set_shader_parameter("high", st.high)
		for i in 2:
			_puppet_tick(pals[i], i, time))
	out.take = 5
	out.soft_frame = true
	out.haze = Color(0.34, 0.16, 0.20)
	out.haze_k = 0.05
	out.fear = Vector4(1.0, 0.50, 0.46, 0.50)
	out.dusk = Vector3(0.80, 0.80, 1.0)
	out.well = {"base": Color(0.012, 0.060, 0.082, 0.96), "line": Color("1c6a78"), "style": 0, "line_w": 0.024}
	out.frame = {"base": Color("f4ece4"), "glow": Color("ff8aa0"), "metal": 0.05, "rough": 0.35, "lit": 0.25}
	out.vignette = 0.22


## A sock with googly eyes in a basket of what is not folded yet.
static func _puppet(root: Node3D, at: Vector3, a: Color, b: Color, side: float) -> Dictionary:
	var n := Kit.node(root, at)
	var bas := Kit.m("laundry_thing", {"what": 1})
	Kit.put(n, BlockMesh.merge([[Kit.cyl(2.5, 2.1, 2.9, 28), Transform3D(Basis(), Vector3(0, 1.4, 0)), Color(0, 0, 0)], [Kit.ring(2.36, 2.72, 28), Transform3D(Basis(), Vector3(0, 2.85, 0)), Color(0.5, 0, 0)]]), bas)
	var heap := []
	for i in 7:
		var an := TAU * i / 7.0
		heap.append([Kit.ball(1.0, 10), Transform3D(Basis.from_euler(Vector3(0.3 * i, i, 0.2)) * Basis.from_scale(Vector3(1.0, 0.55, 0.8)), Vector3(cos(an) * 1.45, 2.9 + 0.12 * (i % 3), sin(an) * 1.3)), Color([0.4, 0.7, 0.4, 0.0][i % 4], 0, 0)])
	var wash := Kit.m("laundry_thing", {"what": 2, "col": Color("2f86e0" if side > 0 else "ec4a78"), "col2": Color("f6efe0")})
	Kit.put(n, BlockMesh.merge(heap), wash)
	var knit := Kit.m("laundry_thing", {"what": 2, "col": a, "col2": b})
	var neck := Kit.node(n, Vector3(0, 2.4, 0.2))
	var arm := CapsuleMesh.new()
	arm.radius = 0.78
	arm.height = 4.6
	arm.radial_segments = 18
	arm.rings = 4
	Kit.put(neck, arm, knit, Vector3(0, 1.6, 0))
	var head := Kit.node(neck, Vector3(0, 3.7, 0.1))
	var ball := Kit.ball(1.0, 18)
	var x := func(s: Vector3, p: Vector3) -> Transform3D: return Transform3D(Basis.from_scale(s), p)
	Kit.put(head, BlockMesh.merge([[ball, x.call(Vector3(1.05, 0.72, 1.45), Vector3(0, 0.30, 0.45)), Color(0.5, 0, 0)], [ball, x.call(Vector3(0.90, 0.30, 1.20), Vector3(0, 0.02, 0.52)), Color(1, 0, 0)],
		[ball, x.call(Vector3(0.20, 0.18, 0.18), Vector3(0, 0.55, 1.88)), Color(0.7, 0, 0)]]), knit)
	var jaw := Kit.node(head, Vector3(0, 0.0, -0.5))
	Kit.put(jaw, BlockMesh.merge([[ball, x.call(Vector3(0.95, 0.36, 1.25), Vector3(0, -0.24, 0.92)), Color(0.5, 0, 0)], [ball, x.call(Vector3(0.82, 0.24, 1.12), Vector3(0, -0.06, 0.92)), Color(1, 0, 0)]]), knit)
	var hair := []
	for k in 5:                                            # wool for hair
		hair.append([Kit.cyl(0.05, 0.09, 1.0, 6), Transform3D(Basis.from_euler(Vector3(-0.2, 0, -(k - 2) * 0.32)), Vector3((k - 2) * 0.22, 1.25, -0.1)), Color(0.7, 0, 0)])
	Kit.put(head, BlockMesh.merge(hair), knit)
	var eyes := []
	var mats := [bas, wash, knit]
	for s: float in [-1.0, 1.0]:
		var m := Kit.m("laundry_thing", {"what": 3, "col": a})
		eyes.append(Kit.put(head, ball, m, Vector3(s * 0.46, 1.05, 0.95), Vector3.ZERO, Vector3(0.46, 0.46, 0.34)))
		mats.append(m)
	return {"neck": neck, "head": head, "jaw": jaw, "eyes": eyes, "mats": mats, "at": at, "side": side, "down": 0.0}


static func _puppet_tick(p: Dictionary, i: int, time: float) -> void:
	# follows the piece with all of its neck, sings along, ducks into the wash when it blows or gets tight
	var at: Vector3 = p.at + Vector3(0, 6.5, 0)
	var look := Vector2(World.piece_x - at.x, World.piece_y - at.y).limit_length(14.0) / 14.0
	var hide := 1.0 if World.boom_t < 1.9 + 0.5 * i else 0.45 * smoothstep(0.75, 0.95, World.danger)
	p.down = move_toward(p.down, hide, World.dt * (7.0 if hide > p.down else 2.2))
	var s: float = p.side
	var b := sin(time * 2.1 + i * 1.4)
	var g := sin(time * 1.1 + World.heat_t * 1.6 + i)
	p.neck.position.y = 2.4 - 5.6 * p.down + 0.18 * absf(g) + 0.5 * World.clear
	p.neck.rotation = Vector3(0.08, 0.10 * b, -s * 0.12 + 0.07 * g * (1.0 + World.drive * 2.5))
	p.head.rotation = Vector3(clampf(-look.y * 0.55, -0.5, 0.45), s * 0.35 + look.x * 0.55, 0.12 * b + 0.25 * g * World.drive)
	var talk := smoothstep(0.35, 0.8, sin(time * 0.9 + i * PI)) * absf(sin(time * 8.0 + i))
	p.jaw.rotation.x = 0.10 + 0.40 * maxf(talk, World.clear) + 0.35 * World.drive * absf(sin(time * 9.0)) + 0.25 * World.danger
	var shut := fmod(time + i * 2.3, 4.7) < 0.14
	for e: MeshInstance3D in p.eyes:
		var m: ShaderMaterial = e.material_override
		if p.get("look", Vector2.INF).distance_to(look) > 0.01:
			m.set_shader_parameter("look", look)
		if p.get("shut", false) != shut:
			m.set_shader_parameter("shut", 1.0 if shut else 0.0)
	p.look = look
	p.shut = shut
