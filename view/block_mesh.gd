class_name BlockMesh
extends RefCounted
## The themes' block shapes, built in code: unit blocks centred on the origin.

const AX := [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
	[Vector3.FORWARD, Vector3.UP, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT],
	[Vector3.RIGHT, Vector3.FORWARD, Vector3.UP], [Vector3.RIGHT, Vector3.BACK, Vector3.DOWN]]   # u, v, normal


## Corners that are the same are one: a third fewer to work out, each block, each frame.
static func _done(st: SurfaceTool) -> ArrayMesh:
	st.index()
	return finish(st)


## What a SurfaceTool has made, as a mesh that knows its points (points()).
static func finish(st: SurfaceTool) -> ArrayMesh:
	var arr := st.commit_to_arrays()
	var how := 0
	for k in 4:                                             # (each of the CUSTOMs in the format it was given)
		if st.get_custom_format(k) != SurfaceTool.CUSTOM_MAX:
			how |= st.get_custom_format(k) << (Mesh.ARRAY_FORMAT_CUSTOM_BASE + k * Mesh.ARRAY_FORMAT_CUSTOM_BITS)
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(st.get_primitive_type(), arr, [], {}, how)
	m.set_meta("points", arr)
	return m


## A cube with rounded edges: half size h, edge radius r, seg steps round a corner; its flat part in `flat_` strips each way
## (for a shader that bends it).
static func rounded(h: float, r: float, seg: int, flat_ := 1) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cs := PackedFloat32Array()
	for k in seg + 1:
		cs.append(-h + r - r * tan((1.0 - float(k) / seg) * PI / 4))
	for k in range(1, flat_):
		cs.append(lerpf(-h + r, h - r, float(k) / flat_))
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
	return _welds(_done(st), h, h - r, h - r)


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
	return _welds(_done(st), h, o, i2)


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
				st.set_uv2(Vector2(0.72 + 0.28 * fmod(g.x * 0.37 + g.y * 0.61 + g.z * 0.23, 1.0), float(x + y + z) / (3 * n - 3)))
				for f: Array in AX:
					if (g + f[2]).clamp(Vector3.ONE, Vector3.ONE * (n - 2)) == g + f[2]:
						continue                            # facing the hollow middle
					_quad(st, c + (f[2] + f[0] - f[1]) * hh, c + (f[2] + f[0] + f[1]) * hh, c + (f[2] - f[0] + f[1]) * hh, c + (f[2] - f[0] - f[1]) * hh)
	st.generate_normals()
	return _done(st)


## A cube, chamfered (bev), each face a stack of square rings: [[inset, height], ...] from
## the edge in, flat between.
static func profiled(h: float, bev: float, rings: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := h - bev
	for f: Array in AX:
		var u: Vector3 = f[0]
		var v: Vector3 = f[1]
		var w: Vector3 = f[2]
		for s: Array in [[u, v], [v, -u], [-u, -v], [-v, u]]:
			var a: Vector3 = s[0]
			var b: Vector3 = s[1]
			var e := o
			var z := h
			for r: Array in rings:
				var e2: float = e - r[0]
				var z2: float = h + r[1]
				_quad(st, w * z + a * e - b * e, w * z + a * e + b * e, w * z2 + a * e2 + b * e2, w * z2 + a * e2 - b * e2)
				e = e2
				z = z2
			_tri(st, w * z + a * e - b * e, w * z + a * e + b * e, w * z)
			_quad(st, w * h + a * o + b * o, w * h + a * o - b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 - b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 + b * o)
			_tri(st, w * h + a * o + b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 + b * o, (w + a + b) * (h - bev * 0.66))
			_tri(st, w * h + a * o + b * o, (w + a + b) * (h - bev * 0.66), w * (h + o) * 0.5 + b * (h + o) * 0.5 + a * o)
	st.generate_normals()
	var pan := o
	for r: Array in rings:
		pan -= r[0]
	return _welds(_done(st), h, o, pan)


## A cut stone: chamfered, each face rising in eight facets to an octagonal table.
static func gem(h: float, rise := 0.06) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bev := h * 0.26
	var o := h - bev
	var ta := o * 0.80
	var tb := o * 0.36
	var z2 := h + rise * h
	for f: Array in AX:
		var u: Vector3 = f[0]
		var v: Vector3 = f[1]
		var w: Vector3 = f[2]
		for s: Array in [[u, v], [v, -u], [-u, -v], [-v, u]]:
			var a: Vector3 = s[0]
			var b: Vector3 = s[1]
			var c1 := w * h + a * o - b * o
			var c2 := w * h + a * o + b * o
			var t1 := w * z2 + a * ta - b * tb
			var t2 := w * z2 + a * ta + b * tb
			var t3 := w * z2 + a * tb + b * ta
			_quad(st, c1, c2, t2, t1)
			_tri(st, c2, t3, t2)
			_tri(st, t1, t2, w * z2)
			_tri(st, t2, t3, w * z2)
			_quad(st, w * h + a * o + b * o, w * h + a * o - b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 - b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 + b * o)
			_tri(st, w * h + a * o + b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 + b * o, (w + a + b) * (h - bev * 0.66))
			_tri(st, w * h + a * o + b * o, (w + a + b) * (h - bev * 0.66), w * (h + o) * 0.5 + b * (h + o) * 0.5 + a * o)
	st.generate_normals()
	return _done(st)


## Folded paper: each face a pinwheel of eight creased triangles.
static func origami(h: float, out := 0.05, fold := 0.045) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Array in AX:
		var u: Vector3 = f[0]
		var v: Vector3 = f[1]
		var w: Vector3 = f[2]
		var mid := w * (h + out)
		for s: Array in [[u, v], [v, -u], [-u, -v], [-v, u]]:
			var a: Vector3 = s[0]
			var b: Vector3 = s[1]
			var c1 := (w + a - b) * h
			var c2 := (w + a + b) * h
			var m := (w + a) * (h - fold)
			_tri(st, c1, m, mid)
			_tri(st, m, c2, mid)
	st.generate_normals()
	return _welds(_done(st), h, h - fold - 0.001, h)


## Half a ball, flat side down the z axis, radius r: segs round, rings up, smooth.
static func cap(r: float, segs: int, rings: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings + 1:
		for i in segs + 1:
			var th := PI * 0.5 * j / rings
			var ph := TAU * i / segs
			var d := Vector3(cos(th) * cos(ph), cos(th) * sin(ph), sin(th))
			st.set_normal(d)
			st.set_uv(Vector2(d.x * 0.5 + 0.5, 0.5 - d.y * 0.5))
			st.add_vertex(d * r)
	for j in rings:
		for i in segs:
			var a := j * (segs + 1) + i
			var b := a + segs + 1
			for q in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(q)
	return _done(st)


## The top half of rounded(): a soft slab to lay on a face.
static func pillow(h: float, r: float, seg: int) -> ArrayMesh:
	var arr := points(rounded(h, r, seg)).duplicate()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for k in range(0, ix.size(), 3):
		if vs[ix[k]].z > -0.001 or vs[ix[k + 1]].z > -0.001 or vs[ix[k + 2]].z > -0.001:
			if (vs[ix[k]].z + vs[ix[k + 1]].z + vs[ix[k + 2]].z) / 3.0 > -0.05:
				for q in 3:
					keep.append(ix[k + q])
	arr[Mesh.ARRAY_INDEX] = keep
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.set_meta("points", arr)
	return m


## A block whose faces have a hexagonal cell sunk in them (depth), a rim round it.
static func hexcell(h: float, bev: float, r: float, depth: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o := h - bev
	for f: Array in AX:
		var u: Vector3 = f[0]
		var v: Vector3 = f[1]
		var w: Vector3 = f[2]
		var sq := []                                        # the face's edge, twelve points round
		for k in 12:
			var a := TAU * k / 12
			var d := Vector2(cos(a), sin(a))
			d /= maxf(absf(d.x), absf(d.y))
			sq.append(w * h + (u * d.x + v * d.y) * o)
		for k in 12:
			var a0 := TAU * k / 12
			var a1 := TAU * (k + 1) / 12
			# a hexagon: straight between its six corners
			var p0 := _hexpt(a0, r)
			var p1 := _hexpt(a1, r)
			var t0 := w * h + u * p0.x + v * p0.y
			var t1 := w * h + u * p1.x + v * p1.y
			var b0 := w * (h - depth) + (u * p0.x + v * p0.y) * 0.9
			var b1 := w * (h - depth) + (u * p1.x + v * p1.y) * 0.9
			_quad(st, sq[k], sq[(k + 1) % 12], t1, t0)
			_quad(st, t0, t1, b1, b0)
			_tri(st, b0, b1, w * (h - depth * 0.75))
		for s: Array in [[u, v], [v, -u], [-u, -v], [-v, u]]:
			var a: Vector3 = s[0]
			var b: Vector3 = s[1]
			_quad(st, w * h + a * o + b * o, w * h + a * o - b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 - b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 + b * o)
			_tri(st, w * h + a * o + b * o, w * (h + o) * 0.5 + a * (h + o) * 0.5 + b * o, (w + a + b) * (h - bev * 0.66))
			_tri(st, w * h + a * o + b * o, (w + a + b) * (h - bev * 0.66), w * (h + o) * 0.5 + b * (h + o) * 0.5 + a * o)
	st.generate_normals()
	return _done(st)


static func _hexpt(a: float, r: float) -> Vector2:
	var s := PI / 3
	var m := fposmod(a, s) - s * 0.5
	return Vector2(cos(a), sin(a)) * r * cos(s * 0.5) / cos(m)


## A block tiled with n x n little mirrors, each tilted its own way.
static func mosaic(h: float, n: int, tilt: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var s := 2.0 * h / n
	for fi in 6:
		var f: Array = AX[fi]
		var u: Vector3 = f[0]
		var v: Vector3 = f[1]
		var w: Vector3 = f[2]
		for x in n:
			for y in n:
				var c := u * (-h + (x + 0.5) * s) + v * (-h + (y + 0.5) * s) + w * h
				var k := fposmod(sin(x * 12.9 + y * 78.2 + fi * 37.7) * 43758.5, 1.0)
				var du := (k - 0.5) * 2.0 * tilt
				var dv := (fposmod(k * 17.3, 1.0) - 0.5) * 2.0 * tilt
				var g := s * 0.46
				var q := func(a: float, b: float) -> Vector3: return c + u * a * g + v * b * g + w * (a * du + b * dv - tilt)
				_quad(st, q.call(1, -1), q.call(1, 1), q.call(-1, 1), q.call(-1, -1))
	# the dark body between them
	for f: Array in AX:
		var e := h - tilt * 2.2
		_quad(st, f[2] * e + f[0] * h * 0.99 - f[1] * h * 0.99, f[2] * e + f[0] * h * 0.99 + f[1] * h * 0.99, f[2] * e - f[0] * h * 0.99 + f[1] * h * 0.99, f[2] * e - f[0] * h * 0.99 - f[1] * h * 0.99)
	st.generate_normals()
	return _done(st)


static func gear(r: float, teeth: int, thick: float, hole := 0.0, front_only := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := []
	for k in teeth:
		for j: Array in [[0.0, 0.80], [0.22, 0.80], [0.32, 1.0], [0.68, 1.0], [0.78, 0.80]]:
			var ang: float = TAU * (k + j[0]) / teeth
			pts.append(Vector3(cos(ang), sin(ang), 0) * r * j[1])
	var z := Vector3(0, 0, thick * 0.5)
	var n := pts.size()
	for i in n:
		var p: Vector3 = pts[i]
		var q: Vector3 = pts[(i + 1) % n]
		_quad(st, p - z, q - z, q + z, p + z)
		if hole > 0.0:
			var pi_ := p.normalized() * hole
			var qi := q.normalized() * hole
			_quad(st, p + z, q + z, qi + z, pi_ + z)
			if front_only:                                  # it lies on a face: the back is never seen
				continue
			_quad(st, q - z, p - z, pi_ - z, qi - z)
			_quad(st, q - z - q + qi, p - z - p + pi_, pi_ + z, qi + z)
		else:
			_tri(st, p + z, q + z, z)
			_tri(st, q - z, p - z, -z)
	st.generate_normals()
	return _done(st)


## A mesh's points and all that goes with them: what finish() made has them with it. The engine reads a box's, a ball's and their like's back through
## the renderer; the headless one (the tests') now and then loses a mesh when two threads make one at a time, and the theme was left half made:
## then a fresh copy is asked.
static func points(m: Mesh) -> Array:
	if m.has_meta("points"):
		return m.get_meta("points")
	var arr := m.surface_get_arrays(0)
	for k in 20:
		if arr.size() == Mesh.ARRAY_MAX and arr[Mesh.ARRAY_VERTEX] != null:
			break
		m = m.duplicate()
		arr = m.surface_get_arrays(0)
	return arr


## Several meshes as one: [[mesh, transform, colour], ...]; the colour marks the part for the shader. It is
## carried as UV2: in the Compatibility renderer a many-times-drawn mesh's own COLOR is black.
static func merge(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := 0
	for p: Array in parts:
		var arr := points(p[0])
		var x: Transform3D = p[1]
		var nb := x.basis.inverse().transposed()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		for i in vs.size():
			st.set_uv2(Vector2(p[2].r, p[2].g))
			st.set_normal((nb * ns[i]).normalized())
			st.set_uv(Vector2(vs[i].x + 0.5, 0.5 - vs[i].y))
			st.add_vertex(x * vs[i])
		var ix: Variant = arr[Mesh.ARRAY_INDEX]
		if ix != null and ix.size():
			for i: int in ix:
				st.add_index(base + i)
		else:
			for i in vs.size():
				st.add_index(base + i)
		base += vs.size()
	var m := _done(st)
	if (parts[0][0] as Mesh).has_meta("join") and (parts[0][1] as Transform3D) == Transform3D():     # (what lies on it, a part with a colour, is moved out of the way: block_join)
		m.set_meta("join", parts[0][0].get_meta("join"))
	return m


## Two of these side by side can be one thing (block.gdshaderinc's join): half its size, half its flat
## face, where the face's panel begins.
static func _welds(m: ArrayMesh, h: float, o: float, panel: float) -> ArrayMesh:
	m.set_meta("join", Vector3(h, o, panel))
	return m


## A bush with what grows on it: a soft cube, and n leaves of six corners each that the shader puts where
## its kind of plant has them. A leaf's corners: UV how far along it and across it, UV2.x its number, red 1.
## The leaves come first: the bush is mostly behind them, and need not be shaded there.
static func plant(h: float, r: float, n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const L := [[0.0, 0.0], [0.36, -1.0], [0.36, 1.0], [0.74, -1.0], [0.74, 1.0], [1.0, 0.0]]
	const T := [0, 2, 1, 1, 2, 4, 1, 4, 3, 3, 4, 5]
	st.set_normal(Vector3.BACK)
	for i in n:
		st.set_uv2(Vector2(i, 1))                    # (y: a petal, not the bush)
		for c: Array in L:
			st.set_uv(Vector2(c[0], c[1]))
			st.add_vertex(Vector3(c[0] - 0.5, c[1] * 0.1, 0.5))
		for k: int in T:
			st.add_index(i * L.size() + k)
	_cube_of(st, rounded(h, r, 2), n * L.size())
	return _welds(_done(st), h, h - r, h - r)


## n leaves (or petals) by themselves, for the scenery's shaders to put: UV along and across, UV2.x which.
static func tuft(n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	const L := [[0.0, 0.0], [0.42, -1.0], [0.42, 1.0], [0.78, -1.0], [0.78, 1.0], [1.0, 0.0]]
	for i in n:
		st.set_uv2(Vector2(i, 0))
		for c: Array in L:
			st.set_uv(Vector2(c[0], c[1]))
			st.add_vertex(Vector3(c[0] - 0.5, c[1] * 0.1, 0))
		for k: int in [0, 2, 1, 1, 2, 4, 1, 4, 3, 3, 4, 5]:
			st.add_index(i * L.size() + k)
	return _done(st)


## A soft cube and, for each stream of grains that may run off its underside, n tiny ones (UV2: where across
## it, and their number; red 1).
static func sandy(h: float, r: float, streams: Array, n: int, size: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := _cube_of(st, rounded(h, r, 2), 0)
	st.set_normal(Vector3.BACK)
	st.set_uv(Vector2.ZERO)
	for i in streams.size():
		for k in n:
			st.set_uv2(Vector2(streams[i], 1 + i * n + k))
			for c: Array in [[-1, 0], [0, -1], [1, 0], [0, 1]]:
				st.add_vertex(Vector3(c[0], c[1], 0) * size)
			for q: int in [0, 2, 1, 0, 3, 2]:
				st.add_index(base + q)
			base += 4
	return _welds(_done(st), h, h - r, h - r)


## The block itself among them, its corners numbered from `from`; gives how many there are then.
static func _cube_of(st: SurfaceTool, m: ArrayMesh, from: int) -> int:
	var arr := points(m)
	st.set_uv2(Vector2.ZERO)
	for i in (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		st.set_normal(arr[Mesh.ARRAY_NORMAL][i])
		st.set_uv(arr[Mesh.ARRAY_TEX_UV][i])
		st.add_vertex(arr[Mesh.ARRAY_VERTEX][i])
	for i: int in arr[Mesh.ARRAY_INDEX]:
		st.add_index(from + i)
	return from + arr[Mesh.ARRAY_VERTEX].size()


## A plate (a flat box, its front at z0) and over it a sheet of n x n squares (UV2.x 1, at z 0) that a shader raises: pipes, bodies, whatever
## runs from side to side. The shader pulls the plate out to its welded sides itself.
static func sheet(n: int, h := 0.488, z0 := -0.2, z1 := -0.48) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv2(Vector2.ZERO)
	var c := [Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]
	st.set_normal(Vector3.BACK)
	for k: int in [0, 2, 1, 0, 3, 2]:
		st.set_uv(Vector2(c[k].x + 0.5, 0.5 - c[k].y))
		st.add_vertex(Vector3(c[k].x, c[k].y, z0))
	for i in 4:
		var a: Vector2 = c[i]
		var b: Vector2 = c[(i + 1) % 4]
		var m := (a + b).normalized()
		st.set_normal(Vector3(m.x, m.y, 0))
		var q := [Vector3(a.x, a.y, z0), Vector3(b.x, b.y, z0), Vector3(b.x, b.y, z1), Vector3(a.x, a.y, z1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_uv(Vector2(q[k].x + 0.5, 0.5 - q[k].y))
			st.add_vertex(q[k])
	st.set_uv2(Vector2.RIGHT)
	st.set_normal(Vector3.BACK)
	for j in n:
		for i in n:
			var x := (float(i) / n - 0.5)
			var y := (float(j) / n - 0.5)
			var d := 1.0 / n
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]:
				st.set_uv(Vector2(x + k.x * d + 0.5, 0.5 - y - k.y * d))
				st.add_vertex(Vector3(x + k.x * d, y + k.y * d, 0.0))
	st.index()
	return _welds(finish(st), 0.5, 0.5, 0.5)


## A cube as a heap of balls (foam, lumps, clods), each corner with the middle and the number of its ball as in fracture: what a clear that is a
## theme's own is made of when what comes loose is round.
static func balls(r: float, seeds: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_R_FLOAT)
	const N := 8
	const M := 5
	for i in seeds.size():
		var c := seeds[i]
		for j in M + 1:
			for k in N + 1:
				var a := TAU * k / N
				var b := PI * j / M
				var d := Vector3(sin(b) * cos(a), cos(b), sin(b) * sin(a))
				st.set_custom(0, Color(c.x, c.y, c.z, float(i)))
				st.set_custom(1, Color(0, 0, 0, 0))
				st.set_normal(d)
				st.set_color(Color(0, 0, 0))
				st.set_uv(Vector2(float(k) / N, float(j) / M))
				st.add_vertex(c + d * r)
		for j in M:
			for k in N:
				var a := (i * (M + 1) + j) * (N + 1) + k
				if j > 0:
					for q: int in [a, a + 1, a + N + 2]:
						st.add_index(q)
				if j < M - 1:
					for q: int in [a, a + N + 2, a + N + 1]:
						st.add_index(q)
	return finish(st)


## A cube in pieces: cut by the planes half way between the seeds (in -0.5..0.5). Each corner carries
## the middle and the number of the piece it is of (CUSTOM0), and whether it is of a cut face (CUSTOM1.x).
static func fracture(h: float, seeds: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_R_FLOAT)
	for i in seeds.size():
		var polys := []                                      # [points, normal, inside]
		for f: Array in AX:
			polys.append([PackedVector3Array([(f[2] + f[0] - f[1]) * h, (f[2] + f[0] + f[1]) * h, (f[2] - f[0] + f[1]) * h, (f[2] - f[0] - f[1]) * h]), f[2], 0.0])
		for j in seeds.size():
			if j == i:
				continue
			var n := (seeds[j] - seeds[i]).normalized()
			var d := n.dot((seeds[i] + seeds[j]) * 0.5)
			var cut := PackedVector3Array()
			var left := []
			for p: Array in polys:
				var pts: PackedVector3Array = p[0]
				var keep := PackedVector3Array()
				for k in pts.size():
					var a := pts[k]
					var b := pts[(k + 1) % pts.size()]
					var da := n.dot(a) - d
					var db := n.dot(b) - d
					if da <= 0.0:
						keep.append(a)
					if (da < 0.0 and db > 0.0) or (da > 0.0 and db < 0.0):
						var x := a.lerp(b, da / (da - db))
						keep.append(x)
						cut.append(x)
				if keep.size() >= 3:
					left.append([keep, p[1], p[2]])
			if cut.size() >= 3:                                # the cut face, its corners in order round its middle
				var mid := Vector3.ZERO
				for q in cut:
					mid += q / cut.size()
				var u := (cut[0] - mid).normalized()
				var v := n.cross(u)
				var order := Array(cut)
				order.sort_custom(func(a: Vector3, b: Vector3) -> bool: return atan2((a - mid).dot(v), (a - mid).dot(u)) < atan2((b - mid).dot(v), (b - mid).dot(u)))
				left.append([PackedVector3Array(order), n, 1.0])
			polys = left
		var c := Vector3.ZERO
		var m := 0
		for p: Array in polys:
			for q: Vector3 in p[0]:
				c += q
				m += 1
		c /= maxf(m, 1)
		st.set_custom(0, Color(c.x, c.y, c.z, float(i)))
		for p: Array in polys:
			var pts: PackedVector3Array = p[0]
			st.set_custom(1, Color(p[2], 0, 0, 0))
			st.set_normal(p[1])
			st.set_color(Color(0, 0, 0))
			for k in range(1, pts.size() - 1):
				for q: Vector3 in [pts[0], pts[k + 1], pts[k]]:
					st.set_uv(Vector2(q.x + 0.5, 0.5 - q.y))
					st.add_vertex(q)
	return _done(st)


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
	return _done(st)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.set_smooth_group(-1)
	for p: Vector3 in [a, c, b]:          # Godot's front faces wind clockwise
		st.set_uv(Vector2(p.x + 0.5, 0.5 - p.y))
		st.add_vertex(p)
