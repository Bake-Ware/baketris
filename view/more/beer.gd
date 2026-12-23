extends RefCounted
## OKTOBERFEST: every square a mug, seven of them, all with foam on. Round them the tent at night: guests who are mugs themselves sway at the long
## tables, and on the galleries the band plays: a bear with a tuba, a dachshund with an accordion, a pig with the big drum.

const WHITE := 0
const FUR := 1
const MUZZLE := 2
const DARK := 3
const RED := 4
const GREEN := 5
const BRASS := 6
const WOOD := 7
const PINK := 8
const BLUE := 9
const LEAF := 10
const HOUND := 11
const OAK := 12
const BULB := 13
const CAKE := 14
const ICING := 15


## Turned on a lathe: points (radius, height) from below up, round (x, 0).
static func _lathe(line: Array, segs: int, x := 0.0) -> ArrayMesh:
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in line.size():
		var a: Vector2 = line[maxi(j - 1, 0)]
		var b: Vector2 = line[mini(j + 1, line.size() - 1)]
		var d := (b - a).normalized()
		for i in segs + 1:
			var w := TAU * i / segs + PI
			vs.append(Vector3(x + sin(w) * line[j].x, line[j].y, cos(w) * line[j].x))
			ns.append(Vector3(sin(w) * d.y, -d.x, cos(w) * d.y))
			if i < segs and j < line.size() - 1:
				var k: int = j * (segs + 1) + i
				ix.append_array([k, k + segs + 1, k + 1, k + 1, k + segs + 1, k + segs + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.set_meta("points", arr)
	return m


## A sausage along a line of points, thick(0..1) wide.
static func _tube(pts: Array, thick: Callable, n: int, segs: int) -> ArrayMesh:
	var at := func(u: float) -> Vector3:
		var f := clampf(u, 0.0, 1.0) * (pts.size() - 1)
		var i := mini(int(f), pts.size() - 2)
		return (pts[i] as Vector3).cubic_interpolate(pts[i + 1], pts[maxi(i - 1, 0)], pts[mini(i + 2, pts.size() - 1)], f - i)
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in n + 1:
		var u := float(j) / n
		var p: Vector3 = at.call(u)
		var d: Vector3 = (at.call(u + 0.01) - at.call(u - 0.01)).normalized()
		var s := d.cross(Vector3.BACK).normalized()
		var q := s.cross(d)
		var r: float = thick.call(u)
		for i in segs + 1:
			var w := -TAU * i / segs
			var v := s * cos(w) + q * sin(w)
			vs.append(p + v * r)
			ns.append(v)
			if i < segs and j < n:
				var k := j * (segs + 1) + i
				ix.append_array([k, k + segs + 1, k + 1, k + 1, k + segs + 1, k + segs + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_NORMAL] = ns
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.set_meta("points", arr)
	return m


static func _p(mesh: Mesh, at: Vector3, k: int, rot := Vector3.ZERO, s := Vector3.ONE, rough := 0.6) -> Array:
	return [mesh, Transform3D(Basis.from_euler(rot).scaled_local(s), at), Color(k * 0.05, rough, 0)]


static func _mug(mat: bool) -> ArrayMesh:
	var rows := []
	for i in 9:
		rows.append(Vector2(0.36, -0.455 + 0.79 * [0.0, 0.07, 0.12, 0.3, 0.5, 0.7, 0.88, 0.93, 1.0][i]))
	rows.push_front(Vector2(0.001, -0.455))
	var handle := _tube([Vector3(0.24, 0.10, 0), Vector3(0.36, 0.125, 0), Vector3(0.445, 0.03, 0), Vector3(0.45, -0.14, 0), Vector3(0.37, -0.29, 0), Vector3(0.24, -0.29, 0)], func(_u: float) -> float: return 0.048, 12, 7)
	var a := [_p(_lathe(rows, 20, -0.055), Vector3.ZERO, 1), _p(handle, Vector3.ZERO, 2), _p(Kit.ball(1.0, 18), Vector3(-0.055, 0.338, 0), 3, Vector3.ZERO, Vector3(0.38, 0.185, 0.38))]
	if mat:
		a.push_front(_p(BlockMesh.rounded(0.488, 0.05, 1), Vector3(0, 0, -0.39), 0, Vector3.ZERO, Vector3(1, 1, 0.18)))
	return BlockMesh.merge(a)


static func _pretzel() -> ArrayMesh:
	return _tube([Vector3(-0.46, -0.60, 0.10), Vector3(0.0, 0.02, 0.10), Vector3(0.36, 0.50, 0), Vector3(0.78, 0.50, 0), Vector3(0.95, 0.02, 0), Vector3(0.62, -0.52, 0), Vector3(0, -0.74, -0.04), Vector3(-0.62, -0.52, 0),
		Vector3(-0.95, 0.02, 0), Vector3(-0.78, 0.50, 0), Vector3(-0.36, 0.50, 0), Vector3(0.0, 0.02, -0.08), Vector3(0.46, -0.60, 0.10)], func(u: float) -> float: return lerpf(0.12, 0.25, pow(sin(u * PI), 1.5)), 44, 7)


static func block_mesh(_t: int) -> ArrayMesh:
	return _mug(true)


static func chunk_mesh(_t: int) -> Mesh:
	return Kit.ball(0.42, 9)                                   # foam and drops


static func _tints() -> PackedVector4Array:
	var a := PackedVector4Array()
	for c: Array in [["e0c8a0", 0.02], ["7a4422", 0.02], ["d8a870", 0.03], ["20140f", 0.0], ["c42a24", 0.05], ["2c6a3a", 0.05], ["e8a030", 0.10], ["4a2410", 0.0], ["e8707c", 0.03], ["2c5cb0", 0.05],
			["4c8a2c", 0.03], ["a85020", 0.03], ["7e4418", 0.0], ["ffb050", 1.8], ["8a4818", 0.03], ["f8e8e0", 0.08]]:
		var q := Color(c[0])
		a.append(Vector4(q.r, q.g, q.b, c[1]))
	return a


static func _hat(a: Array, at: Vector3, s: float, tilt: float) -> void:
	var b := Basis(Vector3.BACK, tilt)
	for q: Array in [[Kit.cyl(1.02, 1.12, 0.12, 22), Vector3.ZERO, GREEN], [Kit.cyl(0.44, 0.72, 0.85, 20), Vector3(0, 0.45, 0), GREEN], [Kit.cyl(0.69, 0.75, 0.20, 20), Vector3(0, 0.14, 0), RED], [Kit.ball(1.0, 8), Vector3(0.62, 0.85, 0.2), WHITE]]:
		var plume: bool = q[2] == WHITE
		a.append([q[0], Transform3D((b * Basis(Vector3.BACK, -0.45 if plume else 0.0)).scaled_local((Vector3(0.14, 0.62, 0.10) if plume else Vector3.ONE) * s), at + b * (q[1] as Vector3) * s), Color(int(q[2]) * 0.05, 0.9, 0)])


static func _eyes(a: Array, y: float, z: float, dx: float, r: float) -> void:
	for s in [-1, 1]:
		a.append(_p(Kit.ball(1.0, 10), Vector3(s * dx, y, z), ICING, Vector3.ZERO, Vector3(r, r * 1.2, r * 0.6)))
		a.append(_p(Kit.ball(1.0, 8), Vector3(s * dx * 0.92, y - r * 0.05, z + r * 0.42), DARK, Vector3.ZERO, Vector3(r * 0.56, r * 0.72, r * 0.4), 0.2))


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("140a06")
	env.ambient_light_color = Color("a87850")
	env.ambient_light_energy = 0.30
	env.glow_intensity = 0.5
	var sun := Themes._sun(root, Color("ffd8a0"), 0.95, Vector3(-40, 34, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 89
	var back := Kit.backdrop(root, "beer", {}, -20.0).material_override as ShaderMaterial
	var toy := Kit.m("parts", {"tints": _tints(), "grain": 0.10})
	var b := Kit.ball(1.0, 18)
	var sm := Kit.ball(1.0, 10)
	var parts := []
	# galleries, posts wound with hops, barrels under them
	const GY := 9.0
	const GZ := -6.5
	var leaves := []
	for s in [-1, 1]:
		parts.append(_p(Kit.box(15.0, 0.5, 5.0), Vector3(s * 19.6, GY, GZ), WOOD))
		parts.append(_p(Kit.box(15.0, 0.9, 0.25), Vector3(s * 19.6, GY - 0.15, GZ + 2.55), OAK))
		parts.append(_p(Kit.cyl(0.38, 0.42, 34.0, 12), Vector3(s * 12.9, 8.0, GZ + 1.6), OAK))
		for k in 70:
			var u := k * 0.36
			leaves.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, u)).scaled(Vector3.ONE * rng.randf_range(0.30, 0.52)), Vector3(s * 12.9 + cos(u) * 0.52, -3.0 + k * 0.38, GZ + 1.6 + sin(u) * 0.52)))
		for k in 60:                                           # and in bows along the gallery
			var x := k * 0.22
			leaves.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, x)).scaled(Vector3.ONE * rng.randf_range(0.26, 0.46)), Vector3(s * (13.4 + x), GY - 0.15 - 0.95 * absf(sin(x * 0.95)), GZ + 2.85)))
		for q: Array in [[16.0, 4.9, 1.9], [20.0, 4.9, 1.9], [18.0, 8.0, 1.0]]:
			if q[2] < 1.5:
				continue
			var at := Vector3(s * q[0], q[1], GZ - 0.4)
			var r: float = q[2]
			parts.append(_p(_lathe([Vector2(0.001, -1.7), Vector2(r * 0.80, -1.7), Vector2(r * 0.97, -0.7), Vector2(r, 0.0), Vector2(r * 0.97, 0.7), Vector2(r * 0.86, 1.6), Vector2(r * 0.80, 1.7)], 22), at, OAK, Vector3(PI / 2, 0, 0)))
			parts.append(_p(Kit.cyl(r * 0.78, r * 0.78, 0.1, 22), at + Vector3(0, 0, 1.55), CAKE, Vector3(PI / 2, 0, 0)))
			parts.append(_p(Kit.ring(r * 0.82, r * 0.89, 22), at + Vector3(0, 0, 1.62), DARK, Vector3(PI / 2, 0, 0), Vector3(1, 1.4, 1)))
			parts.append(_p(Kit.box(r * 1.4, 0.26, 0.12), at + Vector3(0, r * 0.28, 1.64), OAK))
			parts.append(_p(Kit.cyl(0.10, 0.10, 0.8, 8), at + Vector3(0, -r * 0.45, 1.9), BRASS, Vector3(PI / 2, 0, 0)))
			parts.append(_p(Kit.box(0.5, 0.12, 0.12), at + Vector3(0, -r * 0.45 + 0.28, 2.15), BRASS))
			parts.append(_p(Kit.box(3.6, 0.5, 2.6), at + Vector3(0, -r - 0.12, 0), WOOD))
	# long tables
	for q: Array in [[1.9, -8.0], [-0.9, -4.6], [-3.4, -2.2]]:
		parts.append(_p(Kit.box(70, 0.32, 2.4), Vector3(0, q[0], q[1]), OAK, Vector3.ZERO, Vector3.ONE, 0.45))
		parts.append(_p(Kit.box(70, 0.55, 0.12), Vector3(0, q[0] - 0.3, q[1] + 1.1), WOOD))
	Kit.put(root, BlockMesh.merge(parts), toy)
	var leaf := BlockMesh.merge([_p(sm, Vector3.ZERO, LEAF, Vector3.ZERO, Vector3(0.95, 0.60, 0.22), 0.9), _p(sm, Vector3(0.5, -0.45, 0.2), LEAF, Vector3.ZERO, Vector3(0.34, 0.50, 0.34), 0.9)])
	Themes._multi(root, leaf, toy, leaves)
	# the guests
	var gx := []
	var gc := []
	for q: Array in [[1.9, -8.0, 1.75, 1.95], [-0.9, -4.6, 1.95, 2.15], [-3.4, -2.2, 1.9, 2.1]]:
		for k in range(-12, 13):
			var x: float = k * q[3] + rng.randf_range(-0.12, 0.12)
			var s: float = q[2] * rng.randf_range(0.9, 1.08)
			gx.append(Transform3D(Basis().scaled(Vector3.ONE * s), Vector3(x, q[0] + 0.16 + 0.46 * s, q[1] + rng.randf_range(-0.2, 0.4))))
			gc.append(Color(rng.randf(), rng.randf_range(0.25, 1.0), rng.randf(), s))
	var folk := Kit.m("beer_folk")
	Themes._multi(root, _mug(false), folk, gx, gc)
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-40, -10, -20), Vector3(80, 40, 40))
	# hearts of gingerbread on the galleries' edge
	var hearts := []
	for s in [-1, 1]:
		for k in 3:
			var h := Kit.node(root, Vector3(s * (14.7 + k * 2.35), GY - 0.5, GZ + 3.2))
			var hp := []
			for q: Array in [[1.0, CAKE, 0.0], [0.84, [RED, ICING, PINK][k], 0.10], [0.74, CAKE, 0.16]]:
				var r: float = 0.52 * q[0]
				for e in [-1, 1]:
					hp.append(_p(b, Vector3(e * 0.36, -1.35 + 0.18, q[2]), q[1], Vector3(0, 0, e * 0.72), Vector3(r, r * 1.55, 0.20)))
			for e: Array in [[0, -1.12], [-0.3, -0.95], [0.3, -0.95], [-0.2, -1.4], [0.2, -1.4], [0, -1.65]]:
				hp.append(_p(sm, Vector3(e[0], e[1], 0.42), ICING, Vector3.ZERO, Vector3(0.09, 0.09, 0.05)))
			hp.append(_p(Kit.box(0.05, 1.0, 0.05), Vector3(-0.22, -0.32, 0), RED, Vector3(0, 0, -0.4)))
			hp.append(_p(Kit.box(0.05, 1.0, 0.05), Vector3(0.22, -0.32, 0), RED, Vector3(0, 0, 0.4)))
			Kit.put(h, BlockMesh.merge(hp), toy)
			hearts.append(h)
	# the bear, and what he blows
	var band := []
	var bear := Kit.node(root, Vector3(-17.0, GY + 0.25, GZ + 0.2))
	var a := [_p(b, Vector3(0, 3.1, 0), WHITE, Vector3.ZERO, Vector3(1.95, 2.15, 1.6), 0.9), _p(b, Vector3(0, 1.6, 0), GREEN, Vector3.ZERO, Vector3(1.85, 1.25, 1.55), 0.9)]
	for s in [-1, 1]:
		a.append(_p(Kit.cyl(0.62, 0.72, 1.3, 12), Vector3(s * 0.85, 0.75, 0.1), GREEN))
		a.append(_p(b, Vector3(s * 0.9, 0.28, 0.45), FUR, Vector3.ZERO, Vector3(0.68, 0.36, 0.95), 0.9))
		a.append(_p(Kit.box(0.30, 2.6, 0.2), Vector3(s * 0.95, 3.4, 1.40), RED, Vector3(-0.15, 0, s * -0.08)))
	Kit.put(bear, BlockMesh.merge(a), toy)
	var bh := Kit.node(bear, Vector3(0, 5.0, 0.2))
	a = [_p(b, Vector3(0, 0.95, 0), FUR, Vector3.ZERO, Vector3(1.42, 1.28, 1.25), 0.9), _p(b, Vector3(0, 0.55, 1.05), MUZZLE, Vector3.ZERO, Vector3(0.70, 0.52, 0.55), 0.9), _p(sm, Vector3(0, 0.88, 1.52), DARK, Vector3.ZERO, Vector3(0.25, 0.17, 0.15), 0.2)]
	for s in [-1, 1]:
		a.append(_p(b, Vector3(s * 1.12, 1.95, -0.1), FUR, Vector3.ZERO, Vector3(0.48, 0.48, 0.3), 0.9))
		a.append(_p(b, Vector3(s * 1.12, 1.95, 0.1), MUZZLE, Vector3.ZERO, Vector3(0.28, 0.28, 0.2), 0.9))
	_eyes(a, 1.25, 1.02, 0.52, 0.21)
	_hat(a, Vector3(0, 2.02, 0), 0.92, 0.10)
	Kit.put(bh, BlockMesh.merge(a), toy)
	var cheeks := Kit.put(bh, BlockMesh.merge([_p(b, Vector3(-0.68, 0.45, 0.85), PINK, Vector3.ZERO, Vector3(0.34, 0.30, 0.25)), _p(b, Vector3(0.68, 0.45, 0.85), PINK, Vector3.ZERO, Vector3(0.34, 0.30, 0.25))]), toy)
	var tuba := Kit.node(bear, Vector3(0.1, 2.6, 1.9))
	a = [_p(Kit.ring(0.95, 1.45, 26), Vector3(0, 0, 0), BRASS, Vector3(PI / 2, 0, 0), Vector3.ONE, 0.2), _p(Kit.ring(0.45, 0.80, 22), Vector3(0, 0, 0.12), BRASS, Vector3(PI / 2, 0, 0), Vector3.ONE, 0.2),
		_p(_lathe([Vector2(0.24, -1.6), Vector2(0.30, 0.0), Vector2(0.42, 1.6), Vector2(0.70, 2.7), Vector2(1.25, 3.35), Vector2(1.95, 3.62), Vector2(2.02, 3.62), Vector2(1.90, 3.55), Vector2(0.4, 2.6)], 26), Vector3(-1.35, 1.0, -0.2), BRASS, Vector3(0.35, 0, 0.16), Vector3.ONE, 0.2),
		_p(Kit.cyl(0.13, 0.13, 1.6, 8), Vector3(0.45, 1.35, -0.1), BRASS, Vector3(-0.35, 0, 0.35), Vector3.ONE, 0.2)]
	for k in 3:
		a.append(_p(Kit.cyl(0.17, 0.17, 1.0, 10), Vector3(-0.42 + k * 0.42, 0.2, 0.42), BRASS, Vector3.ZERO, Vector3.ONE, 0.2))
		a.append(_p(sm, Vector3(-0.42 + k * 0.42, 0.78, 0.42), WHITE, Vector3.ZERO, Vector3(0.17, 0.12, 0.17)))
	for s in [-1, 1]:                                          # his arms round it
		a.append(_p(b, Vector3(s * 1.75, 0.45, -0.75), WHITE, Vector3(0.5, 0, s * 0.5), Vector3(0.55, 1.05, 0.6), 0.9))
		a.append(_p(b, Vector3(s * 1.15, 0.05, 0.30), FUR, Vector3.ZERO, Vector3(0.50, 0.42, 0.45), 0.9))
	Kit.put(tuba, BlockMesh.merge(a), toy)
	band.append([bear, bh, bear.position, 0.0])
	# the dachshund: long, as they are
	var dog := Kit.node(root, Vector3(14.9, GY + 0.25, GZ + 0.8))
	a = [_p(b, Vector3(0, 2.5, 0), HOUND, Vector3.ZERO, Vector3(1.0, 2.6, 0.95), 0.9), _p(b, Vector3(0, 2.4, 0.18), MUZZLE, Vector3.ZERO, Vector3(0.70, 2.1, 0.85), 0.9), _p(b, Vector3(0, 1.0, 0), WOOD, Vector3.ZERO, Vector3(1.10, 0.85, 1.05), 0.9), _p(Kit.ring(0.52, 0.80, 18), Vector3(0, 4.62, 0.05), RED)]
	for s in [-1, 1]:
		a.append(_p(b, Vector3(s * 0.55, 0.2, 0.35), HOUND, Vector3.ZERO, Vector3(0.42, 0.26, 0.72), 0.9))
	Kit.put(dog, BlockMesh.merge(a), toy)
	var dh := Kit.node(dog, Vector3(0, 5.0, 0.15))
	a = [_p(b, Vector3(0, 0.62, 0), HOUND, Vector3.ZERO, Vector3(0.95, 0.88, 0.88), 0.9), _p(b, Vector3(-0.62, 0.32, 0.72), HOUND, Vector3(0, -0.75, 0.10), Vector3(0.42, 0.36, 1.05), 0.9), _p(b, Vector3(-0.72, 0.18, 0.80), MUZZLE, Vector3(0, -0.75, 0.10), Vector3(0.36, 0.26, 0.95), 0.9),
		_p(sm, Vector3(-1.32, 0.44, 1.42), DARK, Vector3.ZERO, Vector3(0.23, 0.19, 0.19), 0.2)]
	_eyes(a, 0.95, 0.74, 0.40, 0.17)
	_hat(a, Vector3(0.05, 1.32, 0), 0.66, -0.12)
	Kit.put(dh, BlockMesh.merge(a), toy)
	var ears := []
	for s in [-1, 1]:
		var e := Kit.node(dh, Vector3(s * 0.85, 1.0, 0.0))
		Kit.put(e, BlockMesh.merge([_p(b, Vector3(s * 0.12, -0.75, 0), FUR, Vector3(0, 0, s * 0.12), Vector3(0.36, 0.92, 0.22), 0.9)]), toy)
		ears.append(e)
	var acc := Kit.node(dog, Vector3(0, 2.95, 1.35))
	var bellows := []
	for k in 9:
		bellows.append(_p(Kit.box(0.10, 1.75 if k % 2 else 1.5, 1.05 if k % 2 else 0.85), Vector3((k - 4) * 0.125, 0, 0), RED if k % 2 else WHITE))
	var fold := Kit.put(acc, BlockMesh.merge(bellows), toy)
	var ends := []
	for s in [-1, 1]:
		var e := Kit.node(acc)
		a = [_p(BlockMesh.rounded(0.5, 0.12, 2), Vector3(s * 0.36, 0, 0), BLUE, Vector3.ZERO, Vector3(0.72, 2.0, 1.15), 0.25), _p(Kit.box(0.10, 1.85, 0.06), Vector3(s * 0.10, 0, 0.58), BRASS),
			_p(b, Vector3(s * 0.95, 0.05, -0.05), HOUND, Vector3.ZERO, Vector3(0.36, 0.34, 0.45), 0.9), _p(b, Vector3(s * 1.05, 0.55, -0.7), HOUND, Vector3(0.6, 0, s * -0.3), Vector3(0.32, 0.95, 0.32), 0.9)]
		for k in 6:
			a.append(_p(Kit.box(0.36, 0.20, 0.08) if s > 0 else Kit.ball(0.10, 8), Vector3(s * 0.42, -0.72 + k * 0.29, 0.60), ICING if k % 2 == 0 or s < 0 else DARK))
		Kit.put(e, BlockMesh.merge(a), toy)
		ends.append(e)
	band.append([dog, dh, dog.position, 1.3])
	# the pig and its drum
	var pig := Kit.node(root, Vector3(18.9, GY + 0.25, GZ - 0.2))
	a = [_p(b, Vector3(0, 2.4, -0.3), WHITE, Vector3.ZERO, Vector3(1.65, 2.0, 1.4), 0.9), _p(b, Vector3(0, 1.2, -0.3), BLUE, Vector3.ZERO, Vector3(1.6, 1.1, 1.4), 0.9)]
	Kit.put(pig, BlockMesh.merge(a), toy)
	var ph := Kit.node(pig, Vector3(0, 4.3, 0.1))
	a = [_p(b, Vector3(0, 0.85, 0), PINK, Vector3.ZERO, Vector3(1.30, 1.15, 1.12), 0.7), _p(Kit.cyl(0.50, 0.54, 0.45, 18), Vector3(0, 0.62, 1.15), PINK, Vector3(PI / 2, 0, 0)), _p(sm, Vector3(-0.17, 0.62, 1.40), DARK, Vector3.ZERO, Vector3(0.09, 0.15, 0.05)), _p(sm, Vector3(0.17, 0.62, 1.40), DARK, Vector3.ZERO, Vector3(0.09, 0.15, 0.05)),
		_p(sm, Vector3(0, 0.02, 0.98), RED, Vector3.ZERO, Vector3(0.40, 0.15, 0.15))]
	for s in [-1, 1]:
		a.append(_p(Kit.cyl(0.02, 0.42, 0.85, 4), Vector3(s * 1.0, 1.75, 0.0), PINK, Vector3(0.3, 0, s * -0.7), Vector3(1, 1, 0.4)))
	_eyes(a, 1.15, 0.92, 0.48, 0.18)
	_hat(a, Vector3(0, 1.82, 0), 0.72, -0.10)
	Kit.put(ph, BlockMesh.merge(a), toy)
	var drum := Kit.node(pig, Vector3(0, 1.85, 1.75))
	a = [_p(Kit.cyl(1.72, 1.72, 1.0, 30), Vector3.ZERO, RED, Vector3(PI / 2, 0, 0)), _p(Kit.cyl(1.55, 1.55, 1.08, 30), Vector3.ZERO, WHITE, Vector3(PI / 2, 0, 0)), _p(Kit.ring(1.55, 1.82, 30), Vector3(0, 0, 0.5), BRASS, Vector3(PI / 2, 0, 0), Vector3.ONE, 0.2)]
	for e in [-1, 1]:
		a.append(_p(b, Vector3(e * 0.36, 0.10, 0.50), RED, Vector3(0, 0, e * 0.72), Vector3(0.50, 0.80, 0.08)))
	Kit.put(drum, BlockMesh.merge(a), toy)
	var sticks := []
	for s in [-1, 1]:
		var e := Kit.node(pig, Vector3(s * 1.6, 3.2, 0.5))
		Kit.put(e, BlockMesh.merge([_p(b, Vector3(s * 0.25, -0.35, 0.35), WHITE, Vector3(0.7, 0, s * 0.5), Vector3(0.45, 0.85, 0.45), 0.9), _p(b, Vector3(s * 0.40, -0.75, 1.05), PINK, Vector3.ZERO, Vector3(0.32, 0.32, 0.32)), _p(Kit.cyl(0.08, 0.08, 1.7, 8), Vector3(s * -0.1, -0.75, 1.75), OAK, Vector3(PI / 2, 0, s * -0.9)),
			_p(b, Vector3(s * -0.7, -0.75, 2.25), ICING, Vector3.ZERO, Vector3(0.36, 0.36, 0.36), 0.9)]), toy)
		sticks.append(e)
	band.append([pig, ph, pig.position, 2.6])
	# bunting
	var flag := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.52, 0, 0), Vector3(0.52, 0, 0), Vector3(0.26, -0.62, 0), Vector3(-0.26, -0.62, 0), Vector3(0, -1.24, 0)])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3, 3, 2, 4])
	flag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var fx := []
	var fc := []
	var cols := [Color("2c62b8"), Color("e8dcc4"), Color("c43028"), Color("e8a030"), Color("3c8040")]
	for q: Array in [[23.6, -5.0, 14.0, 2.4, 0.0], [21.2, -9.0, 17.0, 2.6, 8.0]]:
		for k in range(-24, 25):
			var x: float = k * 1.12
			var w: float = q[2]
			var u := (fposmod(x + q[4], w) - w * 0.5) / (w * 0.5)
			fx.append(Transform3D(Basis(Vector3.BACK, u * 0.55 * q[3] / 3.0), Vector3(x, q[0] - q[3] * (1.0 - u * u), q[1])))
			var c: Color = cols[posmod(k, cols.size())]
			fc.append(Color(c.r, c.g, c.b, rng.randf()))
	var bunt := Kit.m("beer_flag")
	Themes._multi(root, flag, bunt, fx, fc)
	# striped poles up the well's sides
	var pole := Kit.m("candy_twist", {"pitch": 0.50, "ca": Color("2c62c0"), "cb": Color("f0e8d8")})
	out.on_well = []
	for s in [-1, 1]:
		var mi := MeshInstance3D.new()
		mi.mesh = BlockMesh.merge([_p(Kit.cyl(0.24, 0.24, 20.8, 14), Vector3.ZERO, 0), _p(Kit.ball(0.40, 14), Vector3(0, 10.6, 0), 0)])
		mi.material_override = pole
		mi.position = Vector3(s * 5.42, 10.2, 0.42)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.on_well.append(mi)
	Themes._motes(root, 90, {"col": Color("ffd890"), "col2": Color("ffb050"), "size": 0.05, "power": 0.6, "drift": Vector3(0.1, 0.2, 0.0), "sway": 0.7})
	Act.weather(root, out, 300, {"col": Color("ffe8b0"), "col2": Color("ffc040"), "size": 0.14, "power": 1.1, "drift": Vector3(0.2, 4.0, 0.3), "sway": 1.4}, func() -> float: return World.drive)
	var pr := _pretzel()
	Act.shaken(root, out, BlockMesh.merge([_p(pr, Vector3.ZERO, 0, Vector3.ZERO, Vector3.ONE * 1.15)]), 100, [[Vector3(-15, 28.0, -3.0), Vector3(8, 7.0, 1.5)], [Vector3(15, 28.0, -3.0), Vector3(8, 7.0, 1.5)]], {"col": Color("a04a10"), "col2": Color("c87020"), "lit": 0.14, "grav": 20.0, "out_": Vector3(1.0, 2, 0.4)}, -2.6, 4.2)
	var pass_ := Kit.m("pass_beer")
	var st := {"ph": 0.0, "drive": -1.0, "hop": 0.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var dt := World.dt
		var boom := Act.blast(1.8)
		var drive := World.drive
		pass_.set_shader_parameter("wave", Act.blast(2.3))
		if absf(drive - st.drive) > 0.001:
			st.drive = drive
			pass_.set_shader_parameter("drive", drive)
			back.set_shader_parameter("drive", drive)
			folk.set_shader_parameter("drive", drive)
			sun.light_color = Color("ffd8a0").lerp(Color("ffb870"), drive)
		back.set_shader_parameter("boom", boom)
		folk.set_shader_parameter("jump", boom * absf(sin(World.boom_t * 7.0)))
		folk.set_shader_parameter("cheer", clampf(World.clear + boom, 0.0, 1.0))
		bunt.set_shader_parameter("wind", boom * 0.6)
		pole.set_shader_parameter("run", World.heat_t * 0.10 + time * 0.03)
		pole.set_shader_parameter("lit", 0.08 + 0.05 * heat * beat + 0.18 * drive)
		# oom-pah: he on the one, they on the other
		st.ph += dt * (3.6 + 0.8 * heat + 3.5 * drive)
		var ph_: float = st.ph
		var om := pow(maxf(0.0, sin(ph_)), 3.0)
		var pah := pow(maxf(0.0, -sin(ph_)), 3.0)
		var fear := World.danger
		for q: Array in band:
			var n: Node3D = q[0]
			var o: float = q[3]
			var up := (0.10 + 0.9 * drive) * absf(sin(ph_ * 0.5 + o)) + 2.2 * boom * absf(sin(World.boom_t * 5.0 + o))
			n.position = (q[2] as Vector3) + Vector3(fear * 0.06 * sin(time * 41.0 + o), up, 0)
			n.rotation = Vector3(0, 0.10 * sin(ph_ * 0.25 + o), (0.05 + 0.05 * drive) * sin(ph_ * 0.5 + o))
			(q[1] as Node3D).rotation = Vector3(0.06 * om, 0.16 * sin(time * 0.6 + o), (0.08 + 0.10 * drive) * sin(ph_ * 0.5 + o + 0.6))
		cheeks.scale = Vector3(1.0, 1.0, 1.0) * (0.92 + 0.35 * om + 0.3 * boom)
		tuba.scale = Vector3.ONE * (1.0 + 0.05 * om)
		tuba.rotation = Vector3(-0.04 * om, 0, 0.03 * sin(ph_ * 0.5))
		var wide := 0.62 + 0.42 * sin(ph_ * 0.5) + 0.12 * drive
		fold.scale = Vector3(maxf(wide, 0.2) * 1.55, 1, 1)
		for i in 2:
			(ends[i] as Node3D).position.x = (i * 2 - 1) * maxf(wide, 0.2) * 0.86
			(ends[i] as Node3D).rotation.z = (i * 2 - 1) * -0.10 * sin(ph_ * 0.5)
			(ears[i] as Node3D).rotation.z = (i * 2 - 1) * (0.10 + 0.22 * absf(sin(ph_ * 0.5 + 0.5)) + 0.9 * drive * absf(sin(ph_ * 0.5)))
			(sticks[i] as Node3D).rotation.x = -0.75 * (1.0 - (om if i == 0 else pah)) - 0.4 * drive
		drum.scale = Vector3.ONE * (1.0 + 0.05 * maxf(om, pah))
		for i in hearts.size():
			(hearts[i] as Node3D).rotation = Vector3(0, 0.25 * sin(time * 0.7 + i * 1.7), 0.08 * sin(time * 1.1 + i) + 0.5 * boom * sin(World.boom_t * 8.0 + i)))
	Kit.behind(root)
	out.pass = pass_
	out.pass_well = true
	out.take = 3
	out.dusk = Vector3(0.95, 0.74, 0.72)
	out.haze = Color("140a04")
	out.haze_k = 0.12
	out.grade = Vector4(0.06, 0.96, 0.36, 1.0)
	out.dust = Color("fff0d0")
	out.well = {"base": Color(0.022, 0.013, 0.008, 0.95), "line": Color("5a4028"), "style": 0, "line_w": 0.022}
	out.frame = {"base": Color("6a3c1c"), "glow": Color("ffc040"), "metal": 0.0, "rough": 0.6, "lit": 0.10}
	out.vignette = 0.34
