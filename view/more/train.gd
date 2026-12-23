extends RefCounted
## TRAIN SET: every piece a little train, over a model railway on its table in the attic; two trains go by in the landscape, a third
## runs down, under and up the frame of the well.

const DARK := 0
const RED := 1
const BRASS := 2
const GLOW := 3
const LAMP := 4
const CREAM := 5
const GREEN := 6
const BLUE := 7
const COAL := 8
const WOOD := 9
const STONE := 10
const ROOF := 11
const PLASTER := 12
const LEAF := 13


static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.492, 0.04, 2)


static func chunk_mesh(_t: int) -> Mesh:
	return Kit.cyl(0.5, 0.5, 0.18, 10)                         # wheels


static func _p(mesh: Mesh, at: Vector3, k: int, rot := Vector3.ZERO, s := Vector3.ONE, rough := 0.45) -> Array:
	return [mesh, Transform3D(Basis.from_euler(rot).scaled_local(s), at), Color(k * 0.05, rough, 0)]


static func _tints() -> PackedVector4Array:
	var a := PackedVector4Array()
	for c: Array in [["1c1a1e", 0.0], ["c02818", 0.03], ["e0a030", 0.05], ["ffa23a", 1.7], ["ffe8b0", 3.0], ["f0dcb0", 0.0], ["2c7a4a", 0.02], ["2a68b0", 0.02],
			["101014", 0.0], ["8a5228", 0.0], ["9a8a74", 0.0], ["a8402a", 0.0], ["e8d8b8", 0.0], ["2a5a24", 0.0], ["ff3018", 2.0], ["b8c0c8", 0.0]]:
		var q := Color(c[0])
		a.append(Vector4(q.r, q.g, q.b, c[1]))
	return a


## An engine that goes to +x, about 2.4 long, its wheels on y 0.
static func _loco(x: float, body: int, parts: Array) -> void:
	parts.append(_p(Kit.box(2.1, 0.13, 0.66), Vector3(x, 0.42, 0), DARK))
	for z in [-0.34, 0.34]:
		for q: float in [-0.60, -0.02, 0.56]:
			parts.append(_p(Kit.cyl(0.27, 0.27, 0.07, 14), Vector3(x + q, 0.27, z), RED, Vector3(PI / 2, 0, 0)))
			parts.append(_p(Kit.cyl(0.10, 0.10, 0.10, 8), Vector3(x + q, 0.27, z), BRASS, Vector3(PI / 2, 0, 0)))
		parts.append(_p(Kit.box(1.24, 0.05, 0.05), Vector3(x, 0.24, z * 1.2), 15))
	parts.append(_p(Kit.cyl(0.33, 0.33, 1.25, 18), Vector3(x + 0.28, 0.86, 0), body, Vector3(0, 0, PI / 2), Vector3.ONE, 0.25))
	for q: float in [0.0, 0.42]:
		parts.append(_p(Kit.cyl(0.345, 0.345, 0.04, 18), Vector3(x + q, 0.86, 0), BRASS, Vector3(0, 0, PI / 2)))
	parts.append(_p(Kit.cyl(0.35, 0.35, 0.28, 18), Vector3(x + 0.96, 0.86, 0), DARK, Vector3(0, 0, PI / 2)))
	parts.append(_p(Kit.cyl(0.19, 0.11, 0.42, 12), Vector3(x + 0.94, 1.36, 0), DARK))
	parts.append(_p(Kit.cyl(0.20, 0.20, 0.06, 12), Vector3(x + 0.94, 1.56, 0), BRASS))
	parts.append(_p(Kit.ball(0.17, 12), Vector3(x + 0.36, 1.18, 0), BRASS, Vector3.ZERO, Vector3(1, 1.3, 1), 0.25))
	parts.append(_p(Kit.box(0.64, 0.92, 0.78), Vector3(x - 0.64, 0.92, 0), body, Vector3.ZERO, Vector3.ONE, 0.3))
	parts.append(_p(Kit.box(0.34, 0.28, 0.80), Vector3(x - 0.64, 1.10, 0), GLOW))
	parts.append(_p(Kit.box(0.86, 0.07, 0.94), Vector3(x - 0.64, 1.41, 0), DARK))
	parts.append(_p(Kit.box(0.09, 0.18, 0.72), Vector3(x + 1.10, 0.44, 0), RED))
	parts.append(_p(Kit.ball(0.12, 10), Vector3(x + 1.12, 1.06, 0), LAMP))


static func _wagon(x: float, kind: int, body: int, parts: Array) -> void:
	parts.append(_p(Kit.box(1.86, 0.12, 0.66), Vector3(x, 0.40, 0), DARK))
	parts.append(_p(Kit.box(0.40, 0.06, 0.08), Vector3(x + 1.05, 0.40, 0), 15))
	for z in [-0.33, 0.33]:
		for q: float in [-0.58, 0.58]:
			parts.append(_p(Kit.cyl(0.21, 0.21, 0.07, 12), Vector3(x + q, 0.21, z), DARK, Vector3(PI / 2, 0, 0)))
			parts.append(_p(Kit.cyl(0.08, 0.08, 0.09, 8), Vector3(x + q, 0.21, z), 15, Vector3(PI / 2, 0, 0)))
	match kind:
		0:                                                     # a coach
			parts.append(_p(Kit.box(1.82, 0.72, 0.74), Vector3(x, 0.84, 0), body, Vector3.ZERO, Vector3.ONE, 0.3))
			for q in 4:
				parts.append(_p(Kit.box(0.30, 0.28, 0.76), Vector3(x - 0.63 + q * 0.42, 0.95, 0), GLOW))
			parts.append(_p(Kit.cyl(0.46, 0.46, 1.94, 16), Vector3(x, 1.10, 0), CREAM, Vector3(0, 0, PI / 2), Vector3(0.36, 1, 0.92)))
		1:                                                     # a tank
			parts.append(_p(Kit.cyl(0.37, 0.37, 1.74, 18), Vector3(x, 0.85, 0), body, Vector3(0, 0, PI / 2), Vector3.ONE, 0.2))
			for q: float in [-0.5, 0.5]:
				parts.append(_p(Kit.cyl(0.385, 0.385, 0.06, 18), Vector3(x + q, 0.85, 0), 15, Vector3(0, 0, PI / 2)))
			parts.append(_p(Kit.cyl(0.15, 0.17, 0.22, 12), Vector3(x, 1.28, 0), BRASS))
		2:                                                     # coal
			parts.append(_p(Kit.box(1.80, 0.52, 0.74), Vector3(x, 0.74, 0), body))
			parts.append(_p(BlockMesh.rock(4, Vector3(0.84, 0.24, 0.34), 0.5, 6), Vector3(x, 1.02, 0), COAL))
		_:                                                     # timber
			for q: Array in [[-0.2, 0.62], [0.2, 0.62], [-0.2, 0.98], [0.2, 0.98], [0.0, 1.28]]:
				parts.append(_p(Kit.cyl(0.19, 0.19, 1.86, 10), Vector3(x, q[1], q[0]), WOOD, Vector3(0, 0, PI / 2)))
			for q: float in [-0.62, 0.62]:
				parts.append(_p(Kit.box(0.07, 0.85, 0.80), Vector3(x + q, 0.85, 0), DARK))


static func _train(root: Node3D, mat: Material, body: int, kinds: Array, cols: Array) -> Node3D:
	var parts := []
	_loco(0.0, body, parts)
	for i in kinds.size():
		_wagon(-2.35 - i * 2.15, kinds[i], cols[i], parts)
	var n := Kit.node(root)
	Kit.put(n, BlockMesh.merge(parts), mat)
	return n


static func _house(parts: Array, at: Vector3, w: float, h: float, d: float, wall: int, roof: int, rng: RandomNumberGenerator) -> void:
	parts.append(_p(Kit.box(w, h, d), at + Vector3(0, h * 0.5, 0), wall, Vector3.ZERO, Vector3.ONE, 0.9))
	var pr := PrismMesh.new()
	pr.size = Vector3(w * 1.18, h * 0.62, d * 1.14)
	parts.append(_p(pr, at + Vector3(0, h * 1.31, 0), roof, Vector3.ZERO, Vector3.ONE, 0.9))
	parts.append(_p(Kit.box(w * 0.14, h * 0.6, w * 0.14), at + Vector3(w * 0.28, h * 1.45, 0), STONE))
	var nx := maxi(2, int(w / 0.75))
	for i in nx:
		for j in maxi(1, int(h / 1.2)):
			parts.append(_p(Kit.box(w / nx * 0.44, 0.46, 0.06), at + Vector3((i + 0.5) / nx * w - w * 0.5, 0.75 + j * 1.05, d * 0.5 + 0.02), GLOW if rng.randf() < 0.80 else BLUE))


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("120c08")
	env.ambient_light_color = Color("a89888")
	env.ambient_light_energy = 0.55
	env.glow_intensity = 0.55
	Themes._sun(root, Color("ffe0b0"), 1.35, Vector3(-48, 30, 0))
	var back := Kit.backdrop(root, "train", {}, -24.0).material_override as ShaderMaterial
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var toy := Kit.m("parts", {"tints": _tints()})
	var town := Kit.m("parts", {"tints": _tints(), "grain": 0.22})
	var ground := Kit.m("train_land")
	var arch := Kit.m("train_arch", {"size": Vector2(60, 5.6), "arches": 13.0})
	Kit.put(root, Themes._quad(Vector2(90, 30)), ground, Vector3(0, -2.6, -13), Vector3(-PI / 2, 0, 0))
	# hills, one either side, and a tunnel in each for the line that crosses on the arches
	var land := Kit.m("train_land", {"flat_": 0.0, "snow": 11.5})
	Kit.put(root, BlockMesh.rock(14, Vector3(10.5, 13.5, 6.5), 0.55, 16), land, Vector3(-28.0, -1.5, -14.0))
	Kit.put(root, BlockMesh.rock(23, Vector3(11.5, 18.0, 7.0), 0.55, 18), land, Vector3(28.5, -2.0, -15.0))
	Kit.put(root, BlockMesh.rock(31, Vector3(5.5, 4.0, 3.5), 0.4, 10), land, Vector3(-21.5, -2.4, -8.0))
	Kit.put(root, BlockMesh.rock(37, Vector3(5.0, 3.4, 3.5), 0.4, 10), land, Vector3(22.5, -2.4, -7.4))
	Kit.put(root, Themes._quad(Vector2(60, 5.6)), arch, Vector3(0, 0.2, -10.0))
	var parts := []
	parts.append(_p(Kit.box(60, 0.3, 1.9), Vector3(0, 2.95, -10.9), STONE))
	for z in [-10.6, -11.2]:
		parts.append(_p(Kit.box(60, 0.10, 0.08), Vector3(0, 3.15, z), 15))
	parts.append(_p(Kit.box(60, 0.42, 0.12), Vector3(0, 3.22, -10.0), STONE))
	for s in [-1, 1]:                                          # the tunnels' mouths
		parts.append(_p(Kit.box(1.0, 5.2, 4.4), Vector3(s * 21.4, 4.4, -11.0), STONE, Vector3(0, 0, 0)))
		parts.append(_p(Kit.box(1.3, 0.5, 4.8), Vector3(s * 21.4, 7.1, -11.0), CREAM))
	# the town, a station by the near line, a church
	for d: Array in [[-13.4, -6.8, 2.6, 2.6, 2.0, PLASTER, ROOF], [-10.2, -7.4, 2.2, 2.0, 1.8, CREAM, DARK], [-7.2, -6.6, 2.4, 2.8, 2.0, PLASTER, ROOF], [12.8, -7.2, 2.4, 3.2, 2.0, CREAM, ROOF], [18.6, -5.8, 2.6, 2.2, 1.8, PLASTER, GREEN]]:
		_house(parts, Vector3(d[0], -2.6, d[1]), d[2], d[3], d[4], d[5], d[6], rng)
	_house(parts, Vector3(8.6, -2.6, -6.0), 4.6, 2.0, 1.9, CREAM, GREEN, rng)
	parts.append(_p(Kit.box(6.2, 0.35, 1.2), Vector3(8.6, -2.42, -4.95), STONE))
	parts.append(_p(Kit.box(5.8, 0.10, 1.3), Vector3(8.6, -0.55, -4.9), ROOF, Vector3(0.12, 0, 0)))
	for q: float in [-2.6, 0.0, 2.6]:
		parts.append(_p(Kit.cyl(0.06, 0.06, 1.8, 6), Vector3(8.6 + q, -1.4, -4.5), DARK))
	parts.append(_p(Kit.box(1.5, 4.8, 1.5), Vector3(-17.0, -0.2, -6.4), PLASTER))
	parts.append(_p(Kit.cyl(0.0, 1.22, 3.2, 4), Vector3(-17.0, 3.8, -6.4), GREEN, Vector3(0, PI / 4, 0)))
	parts.append(_p(Kit.cyl(0.5, 0.5, 0.08, 16), Vector3(-17.0, 1.2, -5.62), GLOW, Vector3(PI / 2, 0, 0)))
	Kit.put(root, BlockMesh.merge(parts), town)
	# trees of wire and moss
	var tree := BlockMesh.merge([_p(Kit.cyl(0.10, 0.14, 0.7, 5), Vector3(0, 0.3, 0), WOOD), _p(Kit.cyl(0.0, 0.80, 1.5, 7), Vector3(0, 1.25, 0), LEAF, Vector3.ZERO, Vector3.ONE, 0.95),
		_p(Kit.cyl(0.0, 0.64, 1.3, 7), Vector3(0, 1.95, 0), LEAF, Vector3(0, 0.4, 0), Vector3.ONE, 0.95), _p(Kit.cyl(0.0, 0.46, 1.1, 7), Vector3(0, 2.6, 0), LEAF, Vector3(0, 0.8, 0), Vector3.ONE, 0.95)])
	var xfs := []
	for k in 70:
		var x := rng.randf_range(-24, 24)
		var z := rng.randf_range(-9.2, -5.0)
		if absf(x) < 5.0 or (absf(x) > 6.0 and absf(x) < 11.8 and z > -8.4) or absf(x + 17.4) < 1.6 or absf(x - 15.2) < 1.4 or absf(x + 13.4) < 1.7 or absf(x - 12.8) < 1.6 or absf(x - 18.6) < 1.7:
			continue
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * 6.0).scaled(Vector3.ONE * rng.randf_range(0.55, 1.05)), Vector3(x, -2.6, z)))
	Themes._multi(root, tree, town, xfs)
	# two trains
	var far := _train(root, toy, GREEN, [0, 0, 0, 0], [RED, RED, RED, RED])
	far.scale = Vector3.ONE * 1.35
	var near := _train(root, toy, RED, [2, 1, 3, 1, 2], [BLUE, GREEN, DARK, CREAM, RED])
	near.scale = Vector3.ONE * 1.45                            # (the other way)
	near.rotation.y = PI
	var steams := []
	for t: Array in [[far, 0.16], [near, 0.16]]:
		var m := Kit.m("steam", {"col": Color("fff4e4"), "power": 0.75, "seed_": 3.0 * steams.size() + 1.0, "rise": 0.8, "wide": 0.8, "lean": -0.42})
		m.render_priority = -4
		Kit.put(t[0], Themes._quad(Vector2(6.4, 5.2)), m, Vector3(0.94, 4.1, 0.3))
		Kit.put(t[0], Themes._quad(Vector2(2.6, 2.6)), Kit.m("glow", {"col": Color("ffdc90"), "power": 0.8, "shape": 2}), Vector3(1.3, 1.06, 0.2)).material_override.render_priority = -5
		var bm := Kit.put(t[0], Themes._quad(Vector2(9.0, 2.6)), Kit.m("glow", {"col": Color("ffd080"), "power": 0.0, "shape": 2}), Vector3(3.6, 0.95, 0.15))
		bm.material_override.render_priority = -5
		steams.append([m, bm.material_override])
	# signals, that drop their arms as a train comes, and a crossing's lamps
	var arms := []
	for d: Array in [[-12.0, -2.2, 0], [12.4, -2.2, 1]]:
		var sg := Kit.node(root, Vector3(d[0], -2.6, d[1]))
		Kit.put(sg, Kit.cyl(0.09, 0.12, 5.4, 7), Themes._std(Color("e8e0d0"), 0, 0.6), Vector3(0, 2.7, 0))
		var arm := Kit.node(sg, Vector3(0, 5.0, 0.12))
		Kit.put(arm, Kit.box(1.5, 0.34, 0.08), Themes._std(Color("d02a18"), 0, 0.5, Color("d02a18"), 0.25), Vector3(0.75, 0, 0))
		Kit.put(arm, Kit.box(0.18, 0.35, 0.09), Themes._std(Color("fff4e0"), 0, 0.5), Vector3(1.15, 0, 0))
		var l := Themes._std(Color("301008"), 0, 0.4, Color("ff3a18"), 2.0)
		Kit.put(sg, Kit.ball(0.20, 10), l, Vector3(0, 4.4, 0.18))
		arms.append([arm, l])
	# toys that hang from the roof: a balloon, a tin flier
	var hang := Kit.node(root, Vector3(-17.4, 25.0, -4.0))
	Kit.put(hang, Kit.cyl(0.02, 0.02, 5.6, 4), Themes._std(Color("c8b89a")), Vector3(0, -2.4, 0))
	var bparts := []
	for k in 8:
		bparts.append(_p(Kit.ball(2.05, 16), Vector3(0, -7.2, 0), [RED, CREAM][k % 2], Vector3(0, k * PI / 8.0, 0), Vector3(1.0, 1.12, 0.36)))
	bparts.append(_p(Kit.cyl(0.62, 0.34, 0.6, 12), Vector3(0, -9.5, 0), BRASS))
	bparts.append(_p(Kit.box(0.8, 0.6, 0.8), Vector3(0, -11.0, 0), WOOD))
	for q: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		bparts.append(_p(Kit.cyl(0.02, 0.02, 1.2, 4), Vector3(q[0] * 0.36, -10.2, q[1] * 0.36), DARK))
	Kit.put(hang, BlockMesh.merge(bparts), toy)
	var fly := Kit.node(root, Vector3(17.2, 25.0, -4.5))
	Kit.put(fly, Kit.cyl(0.02, 0.02, 8.0, 4), Themes._std(Color("c8b89a")), Vector3(0, -4.0, 0))
	var fp := [_p(Kit.ball(0.55, 14), Vector3(0, -8.3, 0), BLUE, Vector3.ZERO, Vector3(3.4, 1.0, 1.0), 0.25), _p(Kit.box(1.0, 0.10, 5.6), Vector3(0.45, -8.1, 0), RED, Vector3.ZERO, Vector3.ONE, 0.3),
		_p(Kit.box(0.9, 0.08, 5.0), Vector3(0.45, -7.0, 0), RED, Vector3.ZERO, Vector3.ONE, 0.3), _p(Kit.box(0.7, 0.08, 1.9), Vector3(-1.6, -8.2, 0), CREAM), _p(Kit.box(0.7, 0.9, 0.08), Vector3(-1.6, -7.8, 0), RED)]
	for q: Array in [[-1.6], [1.6]]:
		fp.append(_p(Kit.cyl(0.05, 0.05, 1.1, 5), Vector3(0.6, -7.55, q[0]), BRASS))
	Kit.put(fly, BlockMesh.merge(fp), toy)
	var prop := Kit.node(fly, Vector3(1.95, -8.3, 0))
	Kit.put(prop, Kit.box(0.06, 1.9, 0.22), Themes._std(Color("e0a030"), 0.6, 0.3))
	# the third, on the well's own frame: rails down its right side, under it and up its left; it is inside a tunnel over the top
	var trk := []
	for s in [-1, 1]:
		trk.append(_p(Kit.box(0.10, 21.2, 0.10), Vector3(s * 5.50, 10.3, 0.86), 15))
		trk.append(_p(Kit.box(0.10, 21.2, 0.10), Vector3(s * 5.50, 10.3, 0.52), 15))
		for k in 36:
			trk.append(_p(Kit.box(0.09, 0.22, 0.62), Vector3(s * 5.45, 0.1 + k * 0.58, 0.69), WOOD))
		trk.append(_p(Kit.box(1.0, 0.9, 1.1), Vector3(s * 5.62, 21.0, 0.62), STONE))
		trk.append(_p(Kit.box(1.16, 0.2, 1.24), Vector3(s * 5.62, 21.5, 0.62), CREAM))
	for z in [0.86, 0.52]:
		trk.append(_p(Kit.box(11.1, 0.10, 0.10), Vector3(0, -0.60, z), 15))
	for k in 19:
		trk.append(_p(Kit.box(0.22, 0.09, 0.62), Vector3(-5.2 + k * 0.578, -0.55, 0.69), WOOD))
	var rails := MeshInstance3D.new()
	rails.mesh = BlockMesh.merge(trk)
	rails.material_override = town
	rails.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.on_well = [rails]
	var cars := []
	for k in 5:
		var ps := []
		if k == 0:
			_loco(0.0, RED, ps)
		else:
			_wagon(0.0, [2, 0, 1, 3][k - 1], [DARK, BLUE, GREEN, WOOD][k - 1], ps)
		var mi := MeshInstance3D.new()
		mi.mesh = BlockMesh.merge(ps)
		mi.material_override = toy
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3.ONE * 0.40
		out.on_well.append(mi)
		cars.append(mi)
	var puffs := []
	var pm := Kit.m("train_puff")
	pm.render_priority = -3
	for k in 9:
		var mi := MeshInstance3D.new()
		mi.mesh = Themes._quad(Vector2.ONE)
		mi.material_override = pm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.on_well.append(mi)
		puffs.append([mi, Vector3(0, -50, 0), Vector2.ZERO, 9.0])
	var lamp := MeshInstance3D.new()
	lamp.mesh = Themes._quad(Vector2(1.5, 1.5))
	lamp.material_override = Kit.m("glow", {"col": Color("ffd890"), "power": 1.0, "shape": 2})
	lamp.material_override.render_priority = -3
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.on_well.append(lamp)
	Themes._motes(root, 110, {"col": Color("ffdca0"), "col2": Color("fff0d0"), "size": 0.06, "power": 0.5, "drift": Vector3(0.15, 0.1, 0.0), "sway": 0.6})
	Act.weather(root, out, 260, {"col": Color("ff9a30"), "col2": Color("ffe090"), "size": 0.11, "power": 2.0, "drift": Vector3(6.0, 2.0, 0.4), "sway": 1.0, "centre": Vector3(0, 3, -4), "box": Vector3(46, 14, 12)}, func() -> float: return World.drive)
	Act.shaken(root, out, tree, 26, [[Vector3(-13, 1.0, -5.5), Vector3(6, 1, 2)], [Vector3(13, 1.0, -5.5), Vector3(6, 1, 2)]], {"col": Color("2a5a24"), "col2": Color("4a7a2a"), "lit": 0.1, "grav": 24.0, "out_": Vector3(5, 22, 5)}, -2.5, 3.0)
	# what the windows throw about them at night
	var halo := Kit.m("glow", {"col": Color("ff9030"), "power": 0.0, "shape": 2})
	halo.render_priority = -5
	var hx := []
	for d: Array in [[-17.0, 1.2, -5.5, 5.0], [-13.4, -1.2, -5.6, 6.5], [-10.2, -1.4, -6.2, 5.0], [-7.2, -1.0, -5.4, 6.0], [12.8, -0.8, -6.0, 6.5], [18.6, -1.4, -4.7, 6.0], [8.6, -1.4, -4.8, 8.0]]:
		hx.append(Transform3D(Basis().scaled(Vector3.ONE * float(d[3])), Vector3(d[0], d[1], d[2])))
	Themes._multi(root, Themes._quad(Vector2.ONE), halo, hx)
	var dims := [toy, town, land, ground, arch]
	var pass_ := Kit.m("pass_train")
	var st := {"far": 0.0, "near": 0.3, "loop": 6.0, "n": 0, "puff": 0.0, "push": 0.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var dt := World.dt
		var boom := Act.blast(2.2)
		# a clear and they all put on steam; a blast sends the express through
		st.push = Act.ease_to(st.push, 1.0 if World.boom_t < 1.6 else 0.35 * float(World.clear_t < 0.8), 5.0, 0.8)
		var go: float = dt * (0.55 + 0.45 * heat + 1.6 * World.drive + 5.0 * st.push) * (1.0 - 0.9 * World.over)
		st.far = fposmod(st.far + go * 3.6 / 74.0, 1.0)
		st.near = fposmod(st.near + go * 3.0 / 74.0, 1.0)
		var sh := 0.02 * sin(time * 23.0) * (0.4 + heat * 0.3)
		far.position = Vector3(st.far * 74.0 - 30.0, 3.2 + sh, -10.9)
		near.position = Vector3(31.0 - st.near * 74.0, -2.5 + sh, -3.6)
		for i in 2:
			(steams[i][0] as ShaderMaterial).set_shader_parameter("power", 0.65 + 0.12 * heat + 0.3 * st.push)
			(steams[i][1] as ShaderMaterial).set_shader_parameter("power", 0.10 + 0.95 * World.drive + 0.5 * st.push + 0.12 * World.level)
		toy.set_shader_parameter("power", 0.55 + 0.35 * World.level + 0.25 * heat + 0.7 * World.drive + 0.2 * beat * heat * 0.5)
		town.set_shader_parameter("power", (0.40 + 0.6 * World.level + 1.1 * World.drive * (0.8 + 0.5 * beat)) * (1.0 - 0.8 * World.hush) * (1.0 - 0.7 * boom * Act.spit(1, 14.0, 0.5)))
		# the little one: 20 down, 11 along, 20 up, 9 out of sight
		st.loop += go * 2.4
		var L := 62.0
		for i in cars.size():
			var s := fposmod(st.loop - i * 0.90 - (0.12 if i else 0.0), L)
			var at := _on(s)
			var c: MeshInstance3D = cars[i]
			c.visible = s < 52.6
			c.position = Vector3(at[0].x, at[0].y, 0.69)
			c.rotation.z = at[1]
			if i == 0:
				var f := Vector2.from_angle(at[1])
				var u := Vector2(-f.y, f.x)
				lamp.visible = c.visible
				lamp.position = c.position + Vector3(f.x * 0.5 + u.x * 0.42, f.y * 0.5 + u.y * 0.42, 0.25)
				st.puff += go * 2.2
				if st.puff > 1.0 and c.visible:
					st.puff = 0.0
					st.n = (st.n + 1) % puffs.size()
					puffs[st.n][1] = c.position + Vector3(f.x * 0.38 + u.x * 0.66, f.y * 0.38 + u.y * 0.66, 0.05)
					puffs[st.n][2] = u
					puffs[st.n][3] = 0.0
		for p: Array in puffs:
			p[3] += dt
			var a: float = p[3] / 1.5
			(p[0] as Node3D).visible = a < 1.0
			if a < 1.0:
				(p[0] as Node3D).position = p[1] + Vector3(p[2].x * 0.35 * a, 0.75 * a + p[2].y * 0.2 * a, 0.0)
				(p[0] as Node3D).scale = Vector3.ONE * (0.30 + 0.75 * a) * smoothstep(1.0, 0.55, a)
		for i in arms.size():
			var clear_ := absf(near.position.x - (-12.0 if i == 0 else 12.4) - 4.0) < 13.0
			var arm: Node3D = arms[i][0]
			arm.rotation.z = lerpf(arm.rotation.z, -0.75 if clear_ else 0.0, 1.0 - exp(-dt * 7.0)) + 0.02 * sin(time * 30.0) * boom
			var warn := maxf(World.drive, World.danger)
			(arms[i][1] as StandardMaterial3D).emission_energy_multiplier = 2.0 + 3.0 * warn * (1.0 if fmod(time * 2.0 + i, 2.0) < 1.0 else 0.0)
			(arms[i][1] as StandardMaterial3D).emission = Color("38ff70") if clear_ and warn < 0.5 else Color("ff3a18")
		hang.rotation.z = 0.05 * sin(time * 0.9) + 0.35 * boom * sin(World.boom_t * 4.5) * World.boom_side + 0.03 * World.land
		hang.rotation.y = time * 0.15
		var turn := time * 0.55 + World.heat_t * 0.45
		fly.rotation = Vector3(0.05 * sin(time * 0.8), -turn, 0.05 * cos(time * 0.7) + 0.35 * boom * sin(World.boom_t * 4.0))
		prop.rotation.x = time * 17.0
		var dark: float = clampf(World.drive * 1.15, 0.0, 1.0) * (1.0 - 0.6 * boom)
		for m: ShaderMaterial in dims:
			m.set_shader_parameter("dim", dark)
		halo.set_shader_parameter("power", dark * (0.45 + 0.12 * beat))
		back.set_shader_parameter("boom", boom)
		back.set_shader_parameter("drive", World.drive)
		pass_.set_shader_parameter("drive", World.drive)
		pass_.set_shader_parameter("steam", Act.blast(1.9)))
	Kit.behind(root)
	out.pass = pass_
	out.pass_well = true
	out.take = 3
	out.dusk = Vector3(0.62, 0.60, 0.88)
	out.haze = Color("1a120a")
	out.haze_k = 0.14
	out.grade = Vector4(0.12, 0.92, 0.34, 1.0)
	out.dust = Color("ffffff")
	out.well = {"base": Color(0.022, 0.018, 0.014, 0.95), "line": Color("5a4a34"), "style": 0, "line_w": 0.022}
	out.frame = {"base": Color("6a3a1c"), "glow": Color("ffa040"), "metal": 0.0, "rough": 0.5, "lit": 0.07}
	out.vignette = 0.34


## The little line: where a place that far along it is, and which way it goes there (its wheels on the frame's side).
static func _on(s: float) -> Array:
	const X := 5.56
	const Y := -0.66
	const R := 0.55
	var a := 20.9 - R - Y                                      # down the right
	var q := PI * 0.5 * R
	if s < a:
		return [Vector2(X, 20.9 - s), -PI / 2]
	s -= a
	if s < q:
		var k := s / R
		return [Vector2(X - R + R * cos(k), Y + R - R * sin(k)), -PI / 2 - k]
	s -= q
	var b := 2.0 * (X - R)
	if s < b:
		return [Vector2(X - R - s, Y), -PI]
	s -= b
	if s < q:
		var k := s / R
		return [Vector2(-X + R - R * sin(k), Y + R - R * cos(k)), -PI - k]
	return [Vector2(-X, Y + R + s - q), -PI * 1.5]
