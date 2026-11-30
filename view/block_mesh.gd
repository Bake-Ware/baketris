class_name BlockMesh
extends RefCounted
## The themes' block shapes, built in code: unit blocks centred on the origin.

const AX := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
	[Vector3.FORWARD, Vector3.UP, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT],
	[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.RIGHT, Vector3.BACK, Vector3.DOWN]]   # u, v, normal


## A cube with rounded edges: half size h, edge radius r, seg steps round a corner.
static func rounded(h: float, r: float, seg: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cs := PackedFloat32Array()
	for k in seg + 1:
		cs.append(-h + r - r * tan((1.0 - float(k) / seg) * PI / 4))
	for k in seg + 1:
		cs.append(h - r + r * tan(float(k) / seg * PI / 4))
	var n := cs.size()
	var base := 0
	for f: Array in AX:
		for j in n:
			for i in n:
				var p: Vector3 = f[0] * cs[i] + f[1] * cs[j] + f[2] * h
				var inner := p.clamp(Vector3.ONE * -(h - r), Vector3.ONE * (h - r))
				var nn := (p - inner).normalized()
				st.set_normal(nn)
				st.set_uv(Vector2(cs[i] + 0.5, 0.5 - cs[j]))
				st.add_vertex(inner + nn * r)
		for j in n - 1:
			for i in n - 1:
				var a := base + j * n + i
				for q in [a, a + n, a + 1, a + 1, a + n, a + n + 1]:
					st.add_index(q)
		base += n * n
	return st.commit()


## A cube with chamfered edges (bev) and, on each face, a rim (rim wide) and a panel
## pushed in or out by depth. Flat shaded: hard, machined.
static func paneled(h: float, bev: float, rim: float, depth: float, rivets := 0.0, slope := 0.05) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := h - bev
	var i1 := o - rim
	var i2 := i1 - slope
	for f: Array in AX:
		var u: Vector3 = f[0]
		var v: Vector3 = f[1]
		var w: Vector3 = f[2]
		var sides := [[u, v], [v, -u], [-u, -v], [-v, u]]
		for s: Array in sides:
			var a: Vector3 = s[0]
			var b: Vector3 = s[1]
			# rim: from the face edge in, at height h
			_quad(st, w * h + a * o - b * o, w * h + a * o + b * o, w * h + a * i1 + b * i1, w * h + a * i1 - b * i1)
			# slope down (or up) to the panel
			_quad(st, w * h + a * i1 - b * i1, w * h + a * i1 + b * i1, w * (h + depth) + a * i2 + b * i2, w * (h + depth) + a * i2 - b * i2)
			# chamfer: half of the edge each (two faces share it)
			_quad(st, w * h + a * o + b * o, w * h + a * o - b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 - b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 + b * o)
			# corner third
			_tri(st, w * h + a * o + b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 + b * o, (w + a + b) * (h - bev * 0.66))
			_tri(st, w * h + a * o + b * o, (w + a + b) * (h - bev * 0.66), w * (h + o) * 0.5 + b * (h + o) * 0.5 + a * o)
		_quad(st, w * (h + depth) + u * i2 - v * i2, w * (h + depth) + u * i2 + v * i2, w * (h + depth) - u * i2 + v * i2, w * (h + depth) - u * i2 - v * i2)
		if rivets > 0:
			for c: Array in [[1, 1], [-1, 1], [-1, -1], [1, -1]]:
				_dome(st, w * h + (u * c[0] + v * c[1]) * (o - rim * 0.5), u, v, w, rivets)
	st.generate_normals()
	return st.commit()


static func _dome(st: SurfaceTool, at: Vector3, u: Vector3, v: Vector3, w: Vector3, r: float) -> void:
	var n := 6
	for k in n:
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var p0 := u * cos(a0) + v * sin(a0)
		var p1 := u * cos(a1) + v * sin(a1)
		_quad(st, at + p1 * r, at + p0 * r, at + p0 * r * 0.65 + w * r * 0.55, at + p1 * r * 0.65 + w * r * 0.55)
		_tri(st, at + p1 * r * 0.65 + w * r * 0.55, at + p0 * r * 0.65 + w * r * 0.55, at + w * r * 0.7)


## n x n x n little cubes with gaps (only the shell).
static func voxels(h: float, n: int, gap: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := 2.0 * h / n
	for x in n:
		for y in n:
			for z in n:
				if x > 0 and x < n - 1 and y > 0 and y < n - 1 and z > 0 and z < n - 1:
					continue
				var c := Vector3(x + 0.5, y + 0.5, z + 0.5) * s - Vector3.ONE * h
				var g := Vector3(x, y, z)
				var hh := s * 0.5 - gap
				st.set_color(Color(0.72 + 0.28 * fmod(g.x * 0.37 + g.y * 0.61 + g.z * 0.23, 1.0), float(x + y + z) / (3 * n - 3), 0))
				for f: Array in AX:
					if (g + f[2]).clamp(Vector3.ONE, Vector3.ONE * (n - 2)) == g + f[2]:
						continue                            # facing the hollow middle
					_quad(st, c + (f[2] + f[0] - f[1]) * hh, c + (f[2] + f[0] + f[1]) * hh, c + (f[2] - f[0] + f[1]) * hh, c + (f[2] - f[0] - f[1]) * hh)
	st.generate_normals()
	return st.commit()


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


## A rough rock: a low icosphere-like ball pushed about by noise, flat shaded.
static func rock(seed_: int, size: Vector3, rough: float, n := 8) -> ArrayMesh:
	var rng := FastNoiseLite.new()
	rng.seed = seed_
	rng.frequency = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for j in n + 1:
		var row := []
		for i in 2 * n:
			var th := PI * j / n
			var ph := PI * i / n
			var d := Vector3(sin(th) * cos(ph), cos(th), sin(th) * sin(ph))
			row.append(d * size * (1.0 + rough * rng.get_noise_3dv(d * 1.7)))
		pts.append(row)
	for j in n:
		for i in 2 * n:
			var i2 := (i + 1) % (2 * n)
			_quad(st, pts[j][i], pts[j][i2], pts[j + 1][i2], pts[j + 1][i])
	st.generate_normals()
	return st.commit()


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.set_smooth_group(-1)
	for p: Vector3 in [a, c, b]:          # Godot's front faces wind clockwise
		st.set_uv(Vector2(p.x + 0.5, 0.5 - p.y))
		st.add_vertex(p)
