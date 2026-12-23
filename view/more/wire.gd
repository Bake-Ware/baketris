extends RefCounted
## WIREFRAME: a drawing machine of the eighties. Pieces are line drawings of solids; a rocket and a whale, both only lines, turn behind the well.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.492, 0.012, 1, 3)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rounded(0.36, 0.01, 1)


## Lines ([from, to, what]) as strips the shader turns to face us; drawn in the order they come in.
static func lines(l: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var to := PackedFloat32Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in l.size():
		var a: Vector3 = l[i][0]
		var b: Vector3 = l[i][1]
		for k in 4:
			v.append(a)
			to.append_array([b.x, b.y, b.z, 0.0])
			uv.append(Vector2(k >> 1, (k & 1) * 2 - 1))
			uv2.append(Vector2(float(i) / l.size(), l[i][2]))
		for k: int in [0, 1, 2, 1, 3, 2]:
			ix.append(i * 4 + k)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_CUSTOM0] = to
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	m.custom_aabb = AABB(Vector3(-20, -20, -20), Vector3(40, 40, 40))
	return m


## A net round an axis: rings [along, half height, half width], n lines round.
static func net(rings: Array, n: int, up: bool) -> Array:
	var l := []
	var pt := func(r: Array, k: int) -> Vector3:
		var a := TAU * k / n
		return Vector3(cos(a) * r[2], r[0], sin(a) * r[1]) if up else Vector3(r[0], cos(a) * r[1] + (r[3] if r.size() > 3 else 0.0), sin(a) * r[2])
	for i in rings.size():
		for k in n:
			if rings[i][1] > 0.01:
				l.append([pt.call(rings[i], k), pt.call(rings[i], k + 1), 0.0])
			if i + 1 < rings.size():
				l.append([pt.call(rings[i], k), pt.call(rings[i + 1], k), 0.0])
	return l


static func rocket() -> Array:
	var l := net([[-5.2, 1.0, 1.0], [-4.4, 0.75, 0.75], [-4.2, 1.35, 1.35], [-2.2, 1.55, 1.55], [0.0, 1.60, 1.60], [2.2, 1.45, 1.45], [4.0, 1.05, 1.05], [5.4, 0.50, 0.50], [6.4, 0.0, 0.0]], 10, true)
	for k in 4:
		var d := Vector3(cos(TAU * k / 4), 0, sin(TAU * k / 4))
		var q := [d * 1.45 + Vector3.UP * -1.4, d * 2.9 + Vector3.UP * -4.2, d * 2.9 + Vector3.UP * -5.9, d * 1.35 + Vector3.UP * -4.2]
		for i in 4:
			l.append([q[i], q[(i + 1) % 4], 1.0])
		l.append([q[0], q[2], 1.0])
	for k in 12:                                              # a port in its side
		var a := TAU * k / 12
		var b := TAU * (k + 1) / 12
		l.append([Vector3(cos(a) * 0.55, 2.0 + sin(a) * 0.55, 1.56), Vector3(cos(b) * 0.55, 2.0 + sin(b) * 0.55, 1.56), 1.0])
	for k in 14:
		var a := TAU * k / 14
		var r := 0.85 if k % 2 else 0.45
		l.append([Vector3(cos(a) * r, -5.3, sin(a) * r), Vector3(cos(a) * r * 0.25, -9.4 if k % 2 else -7.8, sin(a) * r * 0.25), 2.0])
	return l


static func whale() -> Array:
	var l := net([[3.9, 0.0, 0.0, -0.1], [3.6, 0.65, 0.75, -0.1], [2.8, 1.25, 1.25, 0.0], [1.5, 1.60, 1.50, 0.05], [0.0, 1.62, 1.50, 0.05], [-1.5, 1.25, 1.10, 0.10], [-2.9, 0.75, 0.62, 0.15], [-4.1, 0.34, 0.26, 0.2], [-4.7, 0.14, 0.14, 0.2]], 10, false)
	for s: float in [-1.0, 1.0]:
		var f := [Vector3(1.6, -0.7, 1.3 * s), Vector3(0.4, -1.5, 3.4 * s), Vector3(-0.4, -1.5, 3.3 * s), Vector3(0.5, -0.8, 1.35 * s)]
		var u := [Vector3(-4.4, 0.2, 0.0), Vector3(-5.5, 0.3, 1.9 * s), Vector3(-6.0, 0.3, 2.1 * s), Vector3(-5.2, 0.2, 0.0)]
		for q: Array in [f, u]:
			for i in 4:
				l.append([q[i], q[(i + 1) % 4], 1.0])
			l.append([q[0], q[2], 1.0])
		for k in 8:
			var a := TAU * k / 8
			var b := TAU * (k + 1) / 8
			l.append([Vector3(2.75 + cos(a) * 0.17, 0.25 + sin(a) * 0.17, 1.26 * s), Vector3(2.75 + cos(b) * 0.17, 0.25 + sin(b) * 0.17, 1.26 * s), 1.0])
		l.append([Vector3(3.75, -0.35, 0.35 * s), Vector3(2.2, -0.55, 1.36 * s), 1.0])
	l.append([Vector3(-1.4, 1.33, 0), Vector3(-2.3, 1.95, 0), 1.0])
	l.append([Vector3(-2.3, 1.95, 0), Vector3(-2.4, 1.10, 0), 1.0])
	return l


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("010402"))
	Kit.backdrop(root, "wire", {}, -11.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var k := 1.33
	var mats := []
	for q: Array in [[0, rocket(), -15.3, 9.6, 0.86, Color(0.10, 1.0, 0.36)], [1, whale(), 15.2, 8.4, 0.64, Color(1.0, 0.52, 0.08)]]:
		var m := Kit.m("wire_line", {"model": q[0], "ink": Vector3(q[5].r, q[5].g, q[5].b)})
		m.render_priority = -4
		var n := Themes._mesh(root, lines(q[1]), m, Vector3(q[2] * k, 10.5 + (q[3] - 10.5) * k, -8.0))
		n.scale = Vector3.ONE * q[4] * k
		mats.append(m)
	Themes._motes(root, 50, {"col": Color("40ff80"), "col2": Color("ffb040"), "size": 0.045, "power": 0.9, "drift": Vector3(0.0, 0.25, 0.0), "sway": 0.1})
	var st := {"d": 0.0, "was": 99.0}
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		if World.boom_t < st.was - 0.5:                       # it flies apart, and is drawn anew
			st.d = 1.0
		st.was = World.boom_t
		st.d = 0.0 if World.boom_t > 2.4 and World.boom_t < 2.5 else minf(st.d + World.dt * 0.33, 1.0)
		for m: ShaderMaterial in mats:
			m.set_shader_parameter("drawn", st.d)
			m.set_shader_parameter("drive", World.drive)
			m.set_shader_parameter("blast", World.boom_t)
		back.set_shader_parameter("blast", World.boom_t)
		back.set_shader_parameter("drive", World.drive)
		back.set_shader_parameter("energy", World.energy))
	out.frame_parts = Kit.sides(1, 10.0, 1.0, Vector3(0.10, 21.0, 0.6), 5.12)
	out.frame_only = [[Vector3(10.4, 0.10, 0.6), Vector3(0, -0.10, 0)]]
	out.no_shadow = true
	out.grade = Vector4(0.0, 1.0, 0.25, 1.0)
	out.haze = Color("010402")
	out.haze_k = 0.05
	out.dusk = Vector3(1.0, 0.88, 0.80)
	out.well = {"base": Color(0.002, 0.008, 0.005, 0.96), "line": Color("0f4a24"), "style": 2, "line_w": 0.02}
	out.frame = {"base": Color("06200e"), "glow": Color("38e070"), "metal": 0.0, "rough": 0.6, "lit": 1.0}
	out.vignette = 0.25
