extends RefCounted
## EXCAVATOR: a pit full of machines. The pieces are heaps of earth; a cleared row is taken by a bucket that comes in from the side.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.497, 0.13, 2, 5)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rock(5, Vector3.ONE * 0.42, 0.7, 5)


static func paint(col: Color, kind := 0, far := 0.0, mud := -2.0) -> ShaderMaterial:
	return Kit.m("digger_paint", {"col_": col, "kind": kind, "far": far, "mud": mud})


## A bucket: its pivot at the origin, open towards +x, r how big, w how wide (z).
static func bucket(root: Node3D, r: float, w: float, body: Material, teeth: Material) -> Node3D:
	var n := Kit.node(root)
	var pts := []
	for k in 8:
		var a := deg_to_rad(125.0 + 26.0 * k)
		pts.append(Vector3(cos(a) * r * 0.92, sin(a) * r - r * 0.55, 0))
	for k in 7:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		Kit.put(n, Kit.box(a.distance_to(b) * 1.12, r * 0.13, w), body, (a + b) * 0.5, Vector3(0, 0, atan2(b.y - a.y, b.x - a.x)))
	var side := PackedVector3Array(pts)
	for s: float in [-0.5, 0.5]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in range(1, side.size() - 1):
			for q: Vector3 in ([side[0], side[k + 1], side[k]] if s > 0 else [side[0], side[k], side[k + 1]]):
				st.set_normal(Vector3(0, 0, signf(s)))
				st.set_uv(Vector2.ZERO)
				st.add_vertex(q)
		Kit.put(n, BlockMesh.finish(st), body, Vector3(0, 0, s * w * 0.98))
	var tip: Vector3 = pts[7]
	var d := (pts[7] - pts[6] as Vector3).normalized()
	for k in 5:
		Kit.put(n, Kit.box(r * 0.55, r * 0.12, w * 0.11), teeth, tip + d * r * 0.18 + Vector3(0, 0, (k - 2) * w * 0.22), Vector3(0, 0, atan2(d.y, d.x)))
	Kit.put(n, Kit.box(r * 0.5, r * 0.5, w * 0.3), body, Vector3(-r * 0.1, r * 0.05, 0))
	return n


## An excavator, side on, looking to +x. Gives the parts that move.
static func excavator(root: Node3D, at: Vector3, s: float, col: Color, far: float) -> Dictionary:
	var y := paint(col, 0, far)
	var dark := paint(Color("2a2622"), 0, far)
	var steel := paint(Color("8a857c"), 1, far)
	var glass := paint(Color.WHITE, 2, far)
	var track := paint(Color("35302a"), 4, far, at.y + 0.6 * s)
	var stripes := paint(col, 3, far)
	var n := Kit.node(root, at)
	n.scale = Vector3.ONE * s
	for z: float in [-1.15, 1.15]:
		Kit.put(n, BlockMesh.box(Vector3(5.0, 1.15, 0.8)), track, Vector3(0, 0.6, z))
		for e: float in [-2.5, 2.5]:
			Kit.put(n, Kit.cyl(0.575, 0.575, 0.8, 16), track, Vector3(e, 0.6, z), Vector3(PI / 2, 0, 0))
		for k in 5:
			Kit.put(n, Kit.cyl(0.30, 0.30, 0.86, 10), steel, Vector3(-1.9 + k * 0.95, 0.5, z), Vector3(PI / 2, 0, 0))
	Kit.put(n, Kit.cyl(1.0, 1.1, 0.35, 16), dark, Vector3(0, 1.3, 0))
	var h := Kit.node(n, Vector3(0, 1.45, 0))
	Kit.put(h, BlockMesh.box(Vector3(4.4, 1.35, 2.5)), y, Vector3(-0.55, 0.75, 0))
	Kit.put(h, BlockMesh.box(Vector3(0.9, 1.6, 2.6)), dark, Vector3(-2.75, 0.85, 0))
	Kit.put(h, BlockMesh.box(Vector3(0.10, 0.5, 2.62)), stripes, Vector3(-3.18, 0.5, 0))
	Kit.put(h, BlockMesh.box(Vector3(1.9, 0.5, 2.0)), y, Vector3(-1.5, 1.6, 0))
	for k in 4:
		Kit.put(h, Kit.box(0.10, 0.8, 0.06), dark, Vector3(-2.0 + k * 0.3, 0.85, 1.27))
	Kit.put(h, Kit.cyl(0.09, 0.09, 1.0, 8), dark, Vector3(-1.9, 2.2, 0.5))
	Kit.put(h, BlockMesh.box(Vector3(1.55, 2.1, 1.1)), y, Vector3(0.95, 1.6, 0.72))
	Kit.put(h, Kit.box(1.25, 1.15, 1.14), glass, Vector3(1.0, 1.85, 0.74))
	Kit.put(h, Kit.box(0.08, 1.2, 1.18), y, Vector3(0.75, 1.85, 0.74))
	Kit.put(h, Kit.box(1.75, 0.12, 1.25), dark, Vector3(0.98, 2.7, 0.74))
	var lamp := Kit.put(h, Themes._quad(Vector2(3.2, 3.2)), Kit.m("glow", {"col": Color("ffb040"), "power": 0.0, "shape": 2, "beat_k": 0.0, "heat_k": 0.0}), Vector3(0.6, 3.05, 1.5))
	Kit.put(h, Kit.cyl(0.13, 0.16, 0.26, 10), paint(Color("ff8a10"), 0, far), Vector3(0.6, 2.9, 0.74))
	var b := Kit.node(h, Vector3(1.3, 0.75, -0.35))
	Kit.put(b, BlockMesh.box(Vector3(3.5, 0.78, 0.62)), y, Vector3(1.55, 0.75, 0), Vector3(0, 0, 0.46))
	Kit.put(b, BlockMesh.box(Vector3(3.6, 0.66, 0.60)), y, Vector3(4.55, 1.30, 0), Vector3(0, 0, -0.10))
	Kit.put(b, Kit.cyl(0.15, 0.15, 2.8, 8), steel, Vector3(1.9, 0.10, 0.42), Vector3(0, 0, -PI / 2 + 0.62))
	Kit.put(b, Kit.cyl(0.13, 0.13, 2.6, 8), steel, Vector3(4.2, 1.95, 0), Vector3(0, 0, -PI / 2 - 0.05))
	var k_ := Kit.node(b, Vector3(6.2, 1.15, 0))
	Kit.put(k_, BlockMesh.box(Vector3(0.62, 4.0, 0.5)), y, Vector3(0, -1.2, 0))
	Kit.put(k_, Kit.cyl(0.11, 0.11, 1.9, 8), steel, Vector3(0.45, -0.9, 0), Vector3(0, 0, 0.06))
	Kit.put(k_, Kit.cyl(0.22, 0.22, 0.72, 10), dark, Vector3(0, 0, 0), Vector3(PI / 2, 0, 0))
	var u := bucket(k_, 0.95, 1.25, steel, paint(Color("c8c2b4"), 1, far))
	u.position = Vector3(0, -3.15, 0)
	var load_ := Kit.put(u, BlockMesh.rock(3, Vector3(0.75, 0.45, 0.55), 0.5, 5), paint(Color("7a4a24"), 0, far), Vector3(0, -0.35, 0))
	return {"root": n, "house": h, "boom": b, "stick": k_, "bucket": u, "load": load_, "track": track, "lamp": lamp.material_override}


static func truck(root: Node3D, at: Vector3, s: float, col: Color, far: float) -> Dictionary:
	var y := paint(col, 0, far)
	var dark := paint(Color("2a2622"), 0, far)
	var tyre := paint(Color("2c2824"), 5, far, at.y + 0.8 * s)
	var n := Kit.node(root, at)
	n.scale = Vector3.ONE * s
	Kit.put(n, BlockMesh.box(Vector3(7.6, 0.6, 2.2)), dark, Vector3(0, 1.5, 0))
	Kit.put(n, BlockMesh.box(Vector3(1.9, 2.2, 2.4)), y, Vector3(3.0, 2.6, 0))
	Kit.put(n, Kit.box(1.2, 0.95, 2.45), paint(Color.WHITE, 2, far), Vector3(3.2, 3.1, 0))
	Kit.put(n, BlockMesh.box(Vector3(0.9, 1.0, 2.3)), y, Vector3(4.2, 2.0, 0))
	Kit.put(n, Kit.box(0.12, 0.6, 1.8), dark, Vector3(4.68, 2.0, 0))
	var bed := Kit.node(n, Vector3(-3.4, 1.9, 0))
	Kit.put(bed, BlockMesh.box(Vector3(5.4, 0.35, 2.7)), y, Vector3(2.5, 0.25, 0))
	for z: float in [-1.3, 1.3]:
		Kit.put(bed, BlockMesh.box(Vector3(5.4, 1.6, 0.22)), y, Vector3(2.5, 1.0, z))
		for k in 5:
			Kit.put(bed, Kit.box(0.18, 1.6, 0.34), paint(col.darkened(0.25), 0, far), Vector3(0.3 + k * 1.1, 1.0, z))
	Kit.put(bed, BlockMesh.box(Vector3(0.25, 2.0, 2.7)), y, Vector3(5.2, 1.2, 0))
	Kit.put(bed, BlockMesh.box(Vector3(2.0, 0.2, 2.6)), y, Vector3(6.0, 2.2, 0))
	var heap := Kit.put(bed, BlockMesh.rock(7, Vector3(2.5, 1.2, 1.15), 0.45, 7), paint(Color("7a4a24"), 0, far), Vector3(2.5, 1.3, 0))
	var wheels := []
	for x: float in [-2.4, -0.4, 3.2]:
		wheels.append(Kit.put(n, Kit.cyl(1.0, 1.0, 0.8, 20), tyre, Vector3(x, 1.0, 1.05), Vector3(PI / 2, 0, 0)))
		Kit.put(n, Kit.cyl(0.45, 0.45, 0.86, 12), y, Vector3(x, 1.0, 1.05), Vector3(PI / 2, 0, 0))
	return {"root": n, "bed": bed, "heap": heap, "tyre": tyre}


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("3a2010"))
	Kit.backdrop(root, "digger", {}, -30.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var a := excavator(root, Vector3(-21.5, -2.6, -8.0), 1.45, Color("f2b010"), 0.0)
	var c := excavator(root, Vector3(27.5, 4.6, -22.0), 1.15, Color("e8641c"), 0.18)
	(c.root as Node3D).rotation.y = PI
	var tr := truck(root, Vector3(18.5, -2.6, -7.0), 1.30, Color("f2b010"), 0.0)
	(tr.root as Node3D).rotation.y = -0.16
	var tr2 := truck(root, Vector3(0, 3.2, -24.0), 0.72, Color("d8d0c0"), 0.34)
	Themes._mesh(root, Themes._quad(Vector2(90, 30)), Kit.m("digger_ground"), Vector3(0, -2.6, -10), Vector3(-PI / 2, 0, 0))
	# the bucket that takes a cleared row
	var steel := paint(Color("e0a010"), 0, 0.0, -9.0)
	var big := bucket(root, 1.5, 1.9, steel, paint(Color("d0c8b8"), 1, 0.0, -9.0))
	Kit.put(big, BlockMesh.box(Vector3(0.9, 7.0, 0.8)), steel, Vector3(-1.7, 3.0, 0), Vector3(0, 0, 0.42))
	Kit.put(big, Kit.cyl(0.18, 0.18, 5.0, 8), paint(Color("b8b2a8"), 1, 0.0, -9.0), Vector3(-0.7, 2.8, 0), Vector3(0, 0, 0.36))
	Kit.put(big, BlockMesh.box(Vector3(0.95, 0.5, 0.84)), paint(Color("f2b010"), 3, 0.0, -9.0), Vector3(-2.9, 5.6, 0), Vector3(0, 0, 0.42))
	big.visible = false
	Act.shaken(root, out, BlockMesh.rock(4, Vector3.ONE * 0.34, 0.6, 4), 130, [[Vector3(-16, 9, -9), Vector3(5, 5, 3)], [Vector3(16, 9, -9), Vector3(5, 5, 3)]], {"col": Color("7a4a26"), "col2": Color("c08a50")}, -2.4, 3.6)
	Themes._motes(root, 200, {"col": Color("ffc880"), "col2": Color("fff0d0"), "size": 0.07, "power": 0.55, "drift": Vector3(0.9, 0.25, 0.1), "sway": 0.9})
	var st := {"drv": 0.0, "bed": 0.0, "full": 0.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var w := time * 0.55 + World.heat_t * 0.30
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("drive", World.drive)
		back.set_shader_parameter("wheel", w * 0.5)
		var bang := Act.blast(1.6)
		for i in 2:
			var e: Dictionary = a if i == 0 else c
			var u := fposmod(w * 0.28 + i * 0.4, 1.0)
			# dig (0..0.3), lift (..0.5), let go (..0.7), and back
			var dig := smoothstep(0.02, 0.26, u) * (1.0 - smoothstep(0.52, 0.66, u))
			var up := smoothstep(0.26, 0.46, u) * (1.0 - smoothstep(0.76, 0.98, u))
			(e.boom as Node3D).rotation.z = -0.30 + 0.52 * up + 0.04 * sin(time * 9.0) * dig * (1.0 - up) + 0.25 * bang
			(e.stick as Node3D).rotation.z = 0.55 - 0.85 * dig * (1.0 - up) - 0.25 * up + 0.3 * bang
			(e.bucket as Node3D).rotation.z = -0.5 - 1.0 * dig + 0.9 * smoothstep(0.52, 0.64, u) * up
			(e.load as Node3D).visible = u > 0.2 and u < 0.58
			(e.house as Node3D).position.y = 1.45 + 0.03 * sin(time * 31.0) + 0.03 * beat * heat
			var roll := sin(w * 0.35 + i * 2.0) * 1.6
			(e.root as Node3D).position.x = (-21.5 if i == 0 else 27.5) + roll * (0.6 if i == 0 else -0.6)
			(e.track as ShaderMaterial).set_shader_parameter("roll", roll)
			(e.lamp as ShaderMaterial).set_shader_parameter("power", (0.25 + 0.75 * maxf(World.danger, World.drive)) * pow(0.5 + 0.5 * sin(time * 7.0 + i), 4.0))
		# the lorry fills up with the energy, tips on a blast; the one behind drives by
		st.bed = lerpf(st.bed, 0.85 if World.boom_t < 1.5 else 0.0, 1.0 - exp(-World.dt * 4.0))
		(tr.bed as Node3D).rotation.z = st.bed
		st.full = lerpf(st.full, 0.15 + 0.85 * World.energy if World.boom_t > 1.0 else 0.05, 1.0 - exp(-World.dt * 1.5))
		(tr.heap as Node3D).scale = Vector3(1, maxf(st.full, 0.05), 1)
		(tr.root as Node3D).position.y = -2.6 + 0.04 * sin(time * 27.0) + 0.05 * beat * heat
		var go := w * 2.6
		(tr2.root as Node3D).position.x = fposmod(go, 90.0) - 45.0
		(tr2.root as Node3D).position.y = 3.2 + 0.08 * sin(go * 2.0)
		(tr2.tyre as ShaderMaterial).set_shader_parameter("roll", -go * 2.6)
		# the bucket: in from the left, through the row, up and away (block_digger's swept() is the same line)
		var k := World.clear_t / 1.0
		big.visible = k < 0.85 and World.clear_n > 0 and World.clear_n < 4
		if big.visible:
			var x := -5.0 + (k - 0.03) / 0.042
			var lift := maxf(k - 0.44, 0.0)
			big.position = Vector3(minf(x, 5.8 + lift * 9.0) + 0.9, World.clear_y + 1.1 + lift * lift * 90.0, 1.5)
			big.rotation.z = -0.35 + 0.05 * sin(time * 50.0) + minf(lift * 5.0, 1.0)
			big.scale = Vector3.ONE * (0.92 + 0.22 * (World.clear_n - 1)))
	out.frame_only = [[Vector3(0.42, 20.7, 0.9), Vector3(-5.24, 10.1, 0)], [Vector3(0.42, 20.7, 0.9), Vector3(5.24, 10.1, 0)], [Vector3(10.9, 0.42, 0.9), Vector3(0, -0.23, 0)]]
	out.on_well = []
	var stripes := paint(Color("f2b010"), 3, 0.0, -9.0)
	for s: int in [-1, 1]:
		for y: float in [2.0, 10.0, 18.0]:
			out.on_well.append(Kit.put(null, BlockMesh.box(Vector3(0.52, 2.4, 1.0)), stripes, Vector3(s * 5.26, y, 0.02)))
	out.on_well.append(Kit.put(null, BlockMesh.box(Vector3(11.3, 0.52, 1.0)), stripes, Vector3(0, -0.26, 0.02)))
	out.no_shadow = true
	out.haze = Color("2a180c")
	out.haze_k = 0.14
	out.grade = Vector4(0.10, 0.82, 0.22, 1.0)
	out.dusk = Vector3(1.0, 0.80, 0.70)
	out.well = {"base": Color(0.040, 0.026, 0.018, 0.96), "line": Color("5a4028"), "style": 1, "line_w": 0.035}
	out.frame = {"base": Color("2a2622"), "glow": Color("ffb020"), "metal": 0.3, "rough": 0.7, "lit": 0.10}
	out.vignette = 0.20
