extends RefCounted
## MUTATION: flesh, hoses and steel grown into each other, over a painted city at night. The well stands on what has grown out of it, and
## that grows with the energy.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.497, 0.15, 3, 4)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rounded(0.42, 0.36, 3)


## A hose along points: UV.y along it, UV2 its number and what it is of.
static func hose(points: PackedVector3Array, r: float, no: float, steel: bool, sides := 8) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	for i in n:
		var d := (points[mini(i + 1, n - 1)] - points[maxi(i - 1, 0)]).normalized()
		var u := d.cross(Vector3.BACK).normalized()
		var v := u.cross(d)
		for k in sides + 1:
			var a := TAU * k / sides
			var o := u * cos(a) + v * sin(a)
			st.set_normal(o)
			st.set_uv(Vector2(float(k) / sides, float(i) / (n - 1)))
			st.set_uv2(Vector2(no, 1.0 if steel else 0.0))
			st.add_vertex(points[i] + o * r)
	for i in n - 1:
		for k in sides:
			var a := i * (sides + 1) + k
			for q: int in [a, a + 1, a + sides + 1, a + 1, a + sides + 2, a + sides + 1]:
				st.add_index(q)
	return BlockMesh.finish(st)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("05030a"))
	var city := Kit.m("back_mutation")
	Kit.paint(city, "city", "mutation_city")
	var mid := Themes._mesh(root, Themes._quad(Vector2(41.0, 25.6) * 2.4), city, Vector3(0, 10.5, -34))
	mid.set_meta("back", true)
	var near := Kit.m("mutation_near")
	Kit.paint(near, "sheet", "mutation_near")
	near.render_priority = -6
	Themes._mesh(root, Themes._quad(Vector2(41.0 * 1.24, 25.6 * 1.08) * 1.45), near, Vector3(0, 10.5, -11.0))
	# the high road that sweeps past, and signs on the towers
	var road := Kit.m("mutation_road")
	road.render_priority = -4
	Themes._mesh(root, Themes._quad(Vector2(41.0, 25.6) * 1.435), road, Vector3(0, 10.5, -10.6))
	var lit := [city, near, road]
	for n: Array in [[0, -16.4, 16.4, 4.6], [1, 14.6, 16.3, 3.6], [2, -13.6, 11.2, 2.7], [3, 17.4, 11.6, 3.0]]:
		var nm := Kit.m("mutation_neon", {"kind": n[0]})
		nm.render_priority = -5
		Themes._mesh(root, Themes._quad(Vector2(n[3], n[3]) * 1.44), nm, Vector3(n[1] * 1.44, 10.5 + (n[2] - 10.5) * 1.44, -10.8))
		lit.append(nm)
	# hoses up both sides of the well, wound round each other
	var hm := Kit.m("mutation_flesh", {"kind": 0, "along": 21.0})
	var parts := []
	for s: int in [-1, 1]:
		for k in 4:
			var pts := PackedVector3Array()
			for i in 56:
				var y := -0.7 + 21.6 * i / 55.0
				var a := y * (0.42 + 0.07 * k) + k * 1.9 + s
				pts.append(Vector3(s * (5.30 + 0.10 * k + 0.17 * sin(a)), y, 0.10 + 0.30 * cos(a)))
			parts.append(hose(pts, [0.17, 0.13, 0.10, 0.07][k], k * 0.31 + (0.5 if s > 0 else 0.0), k % 2 == 1))
	for k in 3:                                              # and along the floor
		var pts := PackedVector3Array()
		for i in 40:
			var x := -5.7 + 11.4 * i / 39.0
			pts.append(Vector3(x, -0.33 - 0.09 * k + 0.09 * sin(x * (0.8 + 0.3 * k) + k * 2.0), 0.35 - 0.2 * k + 0.12 * cos(x * 0.9 + k)))
		parts.append(hose(pts, [0.20, 0.15, 0.12][k], 0.2 + k * 0.4, k == 1))
	out.on_well = []
	for m: ArrayMesh in parts:
		m.get_rid()
		out.on_well.append(Kit.put(null, m, hm))
	out.frame_only = [[Vector3(0.10, 20.6, 1.0), Vector3(-5.05, 10.0, 0)], [Vector3(0.10, 20.6, 1.0), Vector3(5.05, 10.0, 0)], [Vector3(10.2, 0.12, 1.0), Vector3(0, -0.06, 0)]]
	# the growth: lumps heaped at the well's foot on both sides, more and higher the more energy there is
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	var xfs := []
	var cus := []
	for i in 150:
		var s := -1.0 if i % 2 else 1.0
		var u := rng.randf()
		var h := pow(rng.randf(), 1.5)
		var x := s * (5.9 + u * 10.5)
		var top := 1.2 + 9.5 * exp(-pow((u - 0.42) * 2.6, 2.0))
		var y := -2.6 + h * top
		var r := lerpf(1.25, 0.42, h) * rng.randf_range(0.6, 1.2)
		xfs.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf()) * TAU).scaled(Vector3(r, r * rng.randf_range(0.8, 1.2), r)), Vector3(x, y, -3.4 - rng.randf() * 1.6 + r * 0.3)))
		cus.append(Color(clampf(0.04 + h * 0.66 + rng.randf() * 0.10, 0.0, 0.76), rng.randf(), rng.randf(), rng.randf()))
	var fm := Kit.m("mutation_flesh", {"kind": 1, "grown": 0.2})
	Themes._multi(root, Kit.ball(1.0, 14), fm, xfs, cus)
	# and tentacles out of it, hoses among them, that reach up into the picture when the energy is high
	var tm := Kit.m("mutation_flesh", {"kind": 0, "along": 12.0, "reach": 0.30, "grown": 0.0, "col_": Color("a02a38")})
	for i in 12:
		var s := -1.0 if i % 2 else 1.0
		var pts := PackedVector3Array()
		var x := s * (7.6 + 1.55 * (i / 2) + rng.randf() * 0.8)
		var h := rng.randf_range(6.0, 13.0)
		var b := rng.randf_range(0.8, 2.2) * (1.0 if i % 3 else -1.0)
		for k in 34:
			var u := k / 33.0
			pts.append(Vector3(x + b * sin(u * 4.2 + i) * u * 1.3 - s * 1.2 * u * u, -2.4 + h * u - 2.6 * maxf(u - 0.75, 0.0) * 4.0 * maxf(u - 0.75, 0.0), -4.6 + 1.2 * sin(u * 3.0 + i * 1.7)))
		Kit.put(root, hose(pts, rng.randf_range(0.16, 0.30), rng.randf(), i % 3 == 0, 9), tm)
	var st := {"g": 0.15, "p": 0.0}
	out.tick.append(func(_time: float, heat: float, _beat: float) -> void:
		var to := clampf(0.14 + heat * 0.17 + World.drive * 0.40 + World.danger * 0.12, 0.0, 1.0)
		st.g = lerpf(st.g, to, 1.0 - exp(-World.dt * 1.4))
		fm.set_shader_parameter("grown", st.g)
		tm.set_shader_parameter("grown", clampf(st.g * 1.5 - 0.28, 0.0, 1.05))
		st.p = lerpf(st.p, clampf(World.energy, 0.0, 1.0), 1.0 - exp(-World.dt * 0.9))
		fm.set_shader_parameter("blast", World.boom_t)
		for m: ShaderMaterial in lit:
			m.set_shader_parameter("blast", World.boom_t)
			m.set_shader_parameter("power", st.p)
			m.set_shader_parameter("drive", World.drive))
	Themes._motes(root, 130, {"col": Color("ff5a40"), "col2": Color("c8e8e8"), "size": 0.06, "power": 0.8, "drift": Vector3(0.4, 0.9, 0.2), "sway": 0.8})
	out.pass = Kit.m("pass_mutation")
	out.pass_well = true
	out.no_shadow = true
	out.haze = Color("0a1418")
	out.haze_k = 0.06
	out.grade = Vector4(0.08, 0.92, 0.25, 1.0)
	out.dusk = Vector3(1.0, 0.86, 0.84)
	out.hot_col = Vector4(1.0, 0.20, 0.10, 1.0)
	out.well = {"base": Color(0.016, 0.010, 0.022, 0.96), "line": Color("3a1a28"), "style": 1, "line_w": 0.045}
	out.frame = {"base": Color("120a14"), "glow": Color("ff2018"), "metal": 0.4, "rough": 0.5, "lit": 0.5}
	out.vignette = 0.25
