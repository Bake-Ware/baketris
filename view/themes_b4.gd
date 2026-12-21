extends RefCounted
## INVENTOR, VIDEO HOUR, FUZZY, MARBLES, BLACK SUN.

static func block_mesh(t: int) -> ArrayMesh:
	match t:
		35: return BlockMesh.rounded(0.494, 0.01, 1)
		36: return BlockMesh.profiled(0.487, 0.06, [[0.05, 0.0], [0.03, -0.03]])
		37:                                                         # skins one over another: the fur
			var parts := []
			var skin := BlockMesh.rounded(0.435, 0.12, 1)
			for k in 7:
				parts.append([skin, Transform3D(), Color(k / 6.0, 0, 0)])
			return BlockMesh.merge(parts)             # (every skin joins its neighbour's: block_fuzzy)
		38: return BlockMesh.merge([[Kit.ball(0.49, 24), Transform3D(), Color.BLACK]])
	return BlockMesh.profiled(0.488, 0.05, [[0.03, 0.0], [0.05, -0.02]])


static func chunk_mesh(t: int) -> Mesh:
	match t:
		35: return BlockMesh.box(Vector3(1.0, 0.7, 0.04))
		36: return BlockMesh.box(Vector3(0.7, 0.9, 0.5))
		37: return Kit.ball(0.5, 8)
		38: return BlockMesh.rock(4, Vector3(0.55, 0.4, 0.2), 0.6, 4)
	return BlockMesh.rock(9, Vector3.ONE * 0.55, 0.7, 4)


static func build(t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	match t:
		35: _invent(root, env, out)
		36: _video(root, env, out)
		37: _fuzzy(root, env, out)
		38: _marble(root, env, out)
		39: _blacksun(root, env, out)


static func _invent(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("e6cfa4"))
	Kit.backdrop(root, "invent", {}, -16.0)
	var mat := Kit.m("sketch")
	var dark := Kit.m("sketch", {"tone": 0.6})
	var cloth := Kit.m("sketch", {"tone": 0.95, "rib": 2.2})
	# a machine to fly with: ribbed wings, a frame, a screw at its tail
	var fly := Kit.node(root, Vector3(-14.2, 11.5, -7))
	Kit.put(fly, Kit.cyl(0.18, 0.18, 6.5, 8), dark, Vector3.ZERO, Vector3(0, 0, 1.2))
	Kit.put(fly, Kit.ball(0.7, 12), mat, Vector3(1.6, 0.8, 0), Vector3.ZERO, Vector3(1.3, 0.8, 0.8))
	var wings := []
	for s in [-1, 1]:
		var w := Kit.node(fly, Vector3(0.6, 0.3, s * 0.3))
		for k in 5:
			var pr := PrismMesh.new()
			pr.size = Vector3(1.6, 4.6 - k * 0.5, 0.04)
			Kit.put(w, pr, cloth, Vector3(-k * 0.8, 2.0 - k * 0.15, 0), Vector3(0, 0, 0.10 * k))
		w.set_meta("s", s)
		wings.append(w)
	var screw := Kit.node(root, Vector3(14.6, 13.6, -7))             # a screw for the air
	Kit.put(screw, Kit.cyl(0.12, 0.12, 6.0, 8), dark, Vector3(0, -1.0, 0))
	var turn := Kit.node(screw)
	for k in 14:
		var a := k * 0.5
		var pr2 := BoxMesh.new()
		pr2.size = Vector3(2.6 - k * 0.09, 0.05, 0.9)
		var v := Kit.put(turn, pr2, cloth, Vector3(cos(a) * (1.3 - k * 0.045), k * 0.22 - 1.2, sin(a) * (1.3 - k * 0.045)), Vector3(0, -a, 0.12))
		v.set_meta("k", k)
	Kit.put(screw, Kit.cyl(2.3, 2.3, 0.2, 20), mat, Vector3(0, -3.9, 0))
	var gears := []
	for d: Array in [[-17.5, 3.0, 2.6, 14, 1.0], [-13.0, 1.2, 1.7, 9, -1.55], [-11.0, 4.2, 1.2, 7, 2.1], [13.0, 3.6, 2.2, 12, 1.0], [16.6, 5.6, 1.7, 9, -1.33], [17.0, 1.2, 2.0, 11, -1.1]]:
		var g := Kit.put(root, BlockMesh.gear(d[2], d[3], 0.6, d[2] * 0.35), mat, Vector3(d[0], d[1], -6.5))
		g.set_meta("r", d[4])
		gears.append(g)
	var arm := Kit.node(root, Vector3(15.2, 7.4, -6.2))               # a crank and its rod
	Kit.put(arm, Kit.box(0.35, 4.6, 0.3), dark, Vector3(0, 1.6, 0))
	Kit.put(arm, Kit.ball(0.5, 10), mat, Vector3(0, 3.9, 0))
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var s := (time * 0.5 + World.heat_t * 0.6)
		for w: Node3D in wings:
			w.rotation.x = float(w.get_meta("s")) * (0.35 + 0.45 * sin(s * 3.2))
		fly.position.y = 11.5 + sin(s * 3.2 + 1.2) * 0.6
		fly.rotation.z = 0.08 * sin(s * 1.1)
		turn.rotation.y = s * 2.4
		screw.position.y = 13.6 + absf(sin(s)) * 0.5 + 0.1 * beat * heat
		for g: Node3D in gears:
			g.rotation.z = s * float(g.get_meta("r")) * 0.8
		arm.rotation.z = sin(s * 1.6) * 0.7)
	out.pass = Kit.m("pass_invent")
	out.pass_well = true
	out.take = 4
	out.still = true
	out.ghost = 1.2
	out.ghost_ink = Vector4(0.10, 0.045, 0.02, 0.85)
	out.well = {"base": Color(0.93, 0.84, 0.66, 0.97), "line": Color(-2.4, -2.6, -2.8), "style": 0, "line_w": 0.025}
	out.frame = {"base": Color("6a4424"), "glow": Color("b8743a"), "metal": 0.0, "rough": 1.0, "lit": 0.12}
	out.frame_only = [[Vector3(0.16, 21.6, 0.2), Vector3(-5.12, 10.3, 0.4)], [Vector3(0.16, 21.6, 0.2), Vector3(5.12, 10.3, 0.4)], [Vector3(11.2, 0.16, 0.2), Vector3(0, -0.10, 0.4)],
		[Vector3(0.06, 22.4, 0.2), Vector3(-5.36, 10.3, 0.4)], [Vector3(0.06, 22.4, 0.2), Vector3(5.36, 10.3, 0.4)], [Vector3(12.0, 0.06, 0.2), Vector3(0, -0.34, 0.4)]]
	out.vignette = 0.2


static func _video(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("0a0810")
	env.ambient_light_color = Color("a0a0c0")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.4
	Themes._sun(root, Color("ffffff"), 0.6, Vector3(-40, 25, 0), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var xfs := []
	var cus := []
	for y in 7:                                                     # the sets, stacked
		for x in 13:
			var px := (x - 6) * 4.3 + rng.randf_range(-0.12, 0.12)
			if absf(px) < 5.0:
				continue
			var big := rng.randf() < 0.12
			xfs.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.07, 0.07)).scaled(Vector3(4.05, 3.35, 2.4) * (1.0 if not big else 1.08)), Vector3(px, -1.4 + y * 3.55, -7.0 - rng.randf() * 1.4 + (1.2 if big else 0.0))))
			cus.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	Themes._multi(root, BlockMesh.box(Vector3.ONE), Kit.m("tvset"), xfs, cus)
	Kit.backdrop(root, "video", {}, -14.0)
	Themes._motes(root, 60, {"col": Color("ff40a0"), "col2": Color("40ffe0"), "size": 0.14, "power": 0.6, "drift": Vector3(0.0, 0.8, 0), "sway": 0.8, "square": true})
	out.pass = Kit.m("pass_video")
	out.pass_well = true
	out.take = 3
	out.well = {"base": Color(0.010, 0.008, 0.016, 0.95), "line": Color("4a4a60"), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("16161c"), "glow": Color("ffe030"), "metal": 0.2, "rough": 0.5, "lit": 0.7}
	out.frame_only = []
	for k in 24:                                                     # a strip of film up each side
		for s in [-1, 1]:
			out.frame_only.append([Vector3(0.22, 0.42, 0.5), Vector3(s * 5.34, 0.0 + k * 0.88, 0.1)])
	for s in [-1, 1]:
		out.frame_only.append([Vector3(0.09, 21.0, 0.5), Vector3(s * 5.13, 10.1, 0.1)])
		out.frame_only.append([Vector3(0.09, 21.0, 0.5), Vector3(s * 5.55, 10.1, 0.1)])
	out.frame_only.append([Vector3(11.0, 0.3, 0.6), Vector3(0, -0.2, 0.1)])
	out.vignette = 0.3


static func _fuzzy(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("6a7ad0")
	env.ambient_light_color = Color("f0d8e8")
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.glow_enabled = false
	Kit.backdrop(root, "fuzzy", {}, -26.0)
	Themes._sun(root, Color("fff0e0"), 1.1, Vector3(-46, 30, 0))
	var f := func(a: String, b: String, sp := 0.0) -> ShaderMaterial: return Kit.m("furry", {"col": Color(a), "col2": Color(b), "spots": sp})
	var eyew := Themes._std(Color("ffffff"), 0, 0.25)
	var eyeb := Themes._std(Color("0c0c10"), 0, 0.15)
	var folk := []
	# the furry folk: a tall one, a round one, one with many eyes, a small one that hops
	for d: Array in [[-14.0, 1.2, -5.5, 2.6, 4.2, "e85a9a", "7a2a8a", 2], [15.2, 0.6, -6.0, 3.4, 3.2, "4ac8a0", "1a6a7a", 1], [-20.5, 2.4, -11.0, 3.6, 5.4, "f0a83a", "b04a2a", 3], [21.5, 2.6, -12.5, 3.2, 6.0, "7a7af0", "3a2a9a", 2], [-9.6, -1.0, -3.2, 1.1, 1.2, "b8e04a", "4a8a2a", 1], [10.0, -1.1, -3.4, 1.0, 1.0, "ff7a5a", "a02a4a", 2]]:
		var n := Kit.node(root, Vector3(d[0], d[1], d[2]))
		n.set_meta("y", d[1])
		Kit.put(n, Kit.ball(1.0, 26), f.call(d[5], d[6], 0.8), Vector3.ZERO, Vector3.ZERO, Vector3(d[3], d[4], d[3] * 0.9))
		for e in int(d[7]):
			var ex: float = (e - (d[7] - 1) * 0.5) * d[3] * 0.52
			var ey := Kit.node(n, Vector3(ex, d[4] * 0.42 + (0.2 if e % 2 else 0.0), d[3] * 0.76))
			var r: float = d[3] * 0.25 * (1.0 if d[7] < 3 or e == 1 else 0.8)
			Kit.put(ey, Kit.ball(r, 16), eyew)
			Kit.put(ey, Kit.ball(r * 0.5, 12), eyeb, Vector3(0.1 * r, -0.1 * r, r * 0.66))
			ey.name = "Eye%d" % e
		for s in [-1, 1]:
			Kit.put(n, Kit.cyl(0.0, d[3] * 0.18, d[3] * 0.55, 8), f.call(d[6], d[5]), Vector3(s * d[3] * 0.45, d[4] * 0.98, 0), Vector3(0, 0, -s * 0.4))
		Kit.put(n, Kit.ball(d[3] * 0.34, 12), eyeb, Vector3(0, -d[4] * 0.02, d[3] * 0.82), Vector3.ZERO, Vector3(1.0, 0.34, 0.3))
		folk.append(n)
	for d: Array in [[-16, -8.5, -9, 15, 7], [16, -8.8, -10, 16, 7], [0, -12, -16, 26, 10]]:
		Kit.put(root, Kit.ball(1.0, 26), f.call("d86a8a", "9a4a9a", 0.5), Vector3(d[0], d[1], d[2]), Vector3.ZERO, Vector3(d[3], d[4], 9))
	for d: Array in [[-12.2, 15.8, -9, 1.5, "f8d04a"], [13.0, 17.0, -10, 1.9, "ff7ab0"], [19.5, 12.6, -13, 1.3, "6ad0f0"], [-19.5, 13.6, -13, 1.6, "a8e06a"]]:         # pompoms on strings
		var p := Kit.node(root, Vector3(d[0], d[1], d[2]))
		Kit.put(p, Kit.ball(d[3], 18), f.call(d[4], Color(d[4]).darkened(0.3).to_html()))
		Kit.put(p, Kit.cyl(0.04, 0.04, 14, 5), Themes._std(Color("f0e0e0")), Vector3(0, 7 + d[3], 0))
		p.set_meta("pom", true)
		folk.append(p)
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in folk.size():
			var n: Node3D = folk[i]
			if n.has_meta("pom"):
				n.rotation.z = sin((time + World.heat_t * 0.5) + i) * 0.05
				n.scale = Vector3.ONE * (1.0 + 0.06 * beat * heat)
				continue
			var b := absf(sin((time * 1.5 + World.heat_t) + i * 1.3))
			n.position.y = float(n.get_meta("y")) + b * (0.15 + 0.45 * heat)
			n.scale = Vector3(1.0 + 0.05 * (1.0 - b) * (1.0 + heat), 1.0 - 0.06 * (1.0 - b) * (1.0 + heat) + 0.02, 1.0)
			n.rotation.z = sin(time * 0.9 + i * 2.0) * (0.03 + 0.03 * heat)
			for e in 3:
				var ey := n.get_node_or_null("Eye%d" % e)
				if ey:
					ey.rotation = Vector3(sin(time * 0.7 + i) * 0.35, sin(time * 0.53 + i * 1.7 + e * 0.2) * 0.5, 0)
					ey.scale.y = 0.08 if fposmod(time * 0.27 + i * 0.31, 1.0) > 0.97 else 1.0)
	out.pass = Kit.m("pass_fuzzy")
	out.no_shadow = true
	out.pass_well = true
	out.take = 0
	out.soft_frame = true
	out.well = {"base": Color(0.14, 0.09, 0.20, 0.94), "line": Color("5a4070"), "style": 1, "line_w": 0.06}
	out.frame = {"base": Color("f0a0b8"), "glow": Color("ffd0a0"), "metal": 0.0, "rough": 1.0, "lit": 0.02}
	out.frame_only = Kit.sides(24, -0.2, 0.9, Vector3(0.72, 0.98, 1.1), 5.36)
	for k in 12:
		out.frame_only.append([Vector3(0.98, 0.72, 1.1), Vector3((k - 5.5) * 0.94, -0.36, 0)])
	out.vignette = 0.12


static func _marble(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("8a5a2a")
	env.ambient_light_color = Color("e8d0b0")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.glow_intensity = 0.3
	Kit.backdrop(root, "marble", {}, -9.0)
	Themes._sun(root, Color("fff0d0"), 1.2, Vector3(-44, -30, 0))
	var wood := Themes._std(Color("c8904a"), 0.0, 0.5)
	var wood2 := Themes._std(Color("8a5626"), 0.0, 0.5)
	# runs: troughs going to and fro down both sides, marbles in them
	var paths := []
	for s in [-1, 1]:
		var pts := []
		for k in 6:
			var y := 19.0 - k * 3.7
			var x0: float = s * 8.0
			var x1: float = s * 19.0
			var l := x0 if k % 2 else x1
			var r := x1 if k % 2 else x0
			pts.append(Vector3(l, y, -5.0))
			pts.append(Vector3(r, y - 2.2, -5.0))
			var mid := Vector3((l + r) * 0.5, y - 1.1 - 0.75, -5.0)
			var an := atan2(-2.2, r - l)
			if r < l:
				an += PI
			for z: Array in [[0.0, 0.16, 1.5, -0.1], [-0.72, 0.55, 0.14, 0.12], [0.72, 0.55, 0.14, 0.12]]:
				var tr := Kit.put(root, Kit.box(11.4, z[1], z[2]), wood if z[2] > 1.0 else wood2, mid + Vector3(0, z[3], z[0]), Vector3(0, 0, an))
				tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			Kit.put(root, Kit.cyl(0.22, 0.22, 4.4, 10), wood2, Vector3((l + r) * 0.5 + s * 3.6, y - 3.0, -5.6))
		paths.append(pts)
	var balls := []
	var pal := Themes.palette(38)
	for k in 22:
		balls.append(Kit.put(root, Kit.ball(0.55, 16), Kit.m("marbleball", {"col": pal[k % 7]}), Vector3.ZERO))
	for d: Array in [[-11.5, -0.9, -1.6, 1.5, 1], [-14.6, -1.2, -2.6, 1.0, 4], [12.4, -1.0, -1.8, 1.3, 2], [15.4, -1.2, -2.4, 1.0, 6], [9.6, -1.4, -0.6, 0.7, 3]]:
		Kit.put(root, Kit.ball(d[3], 22), Kit.m("marbleball", {"col": pal[d[4]]}), Vector3(d[0], d[1], d[2]))
	out.tick.append(func(time: float, heat: float, _beat: float) -> void:
		for i in balls.size():
			var pts: Array = paths[i % 2]
			var u := fposmod((time * 0.045 + World.heat_t * 0.035) + (i / 2) / 11.0, 1.0)
			var f := u * (pts.size() - 1)
			var k := mini(int(f), pts.size() - 2)
			var fr := f - k
			if k % 2 == 1:
				fr = fr * fr                                    # it drops from one to the next
			var p: Vector3 = (pts[k] as Vector3).lerp(pts[k + 1], fr)
			balls[i].position = p + Vector3(0, -0.15, 0.0)
			balls[i].rotation.z = -p.x * 1.8
			balls[i].rotation.x = p.y)
	out.pass = Kit.m("pass_marble")
	out.pass_well = true
	out.take = 7
	out.soft_frame = true
	out.well = {"base": Color(0.055, 0.032, 0.020, 0.94), "line": Color("5a3a20"), "style": 1, "line_w": 0.10}
	out.frame = {"base": Color("a8682c"), "glow": Color("ffc060"), "metal": 0.0, "rough": 0.35, "lit": 0.0}
	out.vignette = 0.25


static func _blacksun(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("f09050"))
	Kit.backdrop(root, "blacksun", {}, -80.0)
	var B := func(a: String, b: String, k := 0, ln := 1.0) -> ShaderMaterial: return Kit.m("suburb", {"col": Color(a), "col2": Color(b), "kind_": k, "lean": ln})
	var lawn := PlaneMesh.new()
	lawn.size = Vector2(150, 90)
	lawn.subdivide_width = 40
	lawn.subdivide_depth = 24
	var lm := Kit.put(root, lawn, B.call("7ae04a", "3aa05a", 1, 0.6), Vector3(0, -3.0, -38))
	lm.custom_aabb = AABB(Vector3(-100, -20, -100), Vector3(200, 60, 200))
	var road := PlaneMesh.new()
	road.size = Vector2(11, 90)
	road.subdivide_width = 4
	road.subdivide_depth = 24
	Kit.put(root, road, B.call("6a5a7a", "4a3a5a", 0, 0.6), Vector3(0, -2.95, -38))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var cols := ["f8e0a8", "f0b8c8", "b8e0e8", "e8f0b0", "f0c898"]
	var houses := []
	for k in 8:
		for s in [-1, 1]:
			var z := -6.0 - k * 8.5
			var x: float = s * (13.5 + (k % 2) * 1.5)
			var c: String = cols[(k * 2 + (s + 1) / 2) % 5]
			var body: ShaderMaterial = B.call(c, Color(c).darkened(0.35).to_html(), 2)
			var h := Kit.node(root, Vector3(x, 0, z))
			houses.append(h)
			Kit.put(h, Kit.box(6.0, 4.4, 5.0), body, Vector3(0, -0.8, 0))
			var pr := PrismMesh.new()
			pr.size = Vector3(7.2, 2.8, 5.6)
			Kit.put(h, pr, B.call("b84a4a", "6a2a4a") if (k + s) % 2 else B.call("5a6a9a", "3a3a6a"), Vector3(0, 2.8, 0))
			for wx in [-1.7, 1.7]:
				Kit.put(h, Kit.box(1.3, 1.3, 0.1), B.call("2a2440", "181428"), Vector3(wx, 0.0, 2.55))
				Kit.put(h, Kit.box(1.5, 0.12, 0.14), B.call("ffffff", "d0c8d8"), Vector3(wx, -0.7, 2.6))
			Kit.put(h, Kit.box(1.1, 2.0, 0.1), B.call("e04a3a", "8a2a3a"), Vector3(0, -1.9, 2.55))
			Kit.put(h, Kit.box(0.8, 1.8, 0.8), B.call("a86a5a", "6a3a4a"), Vector3(1.8, 3.4, -0.6))
			for f in 9:                                              # pickets
				Kit.put(h, Kit.box(0.24, 1.1, 0.1), B.call("ffffff", "c8c0d0"), Vector3(-3.4 + f * 0.85, -2.5, 4.2))
			Kit.put(h, Kit.box(7.0, 0.14, 0.08), B.call("ffffff", "c8c0d0"), Vector3(0, -2.4, 4.2))
			Kit.put(h, Kit.ball(1.1, 12), B.call("3ab04a", "1a6a4a"), Vector3(-s * 4.4, -1.9, 2.0))
	# nothing holds the street down when the sun is near; a blast throws it up in the air
	out.tick.append(func(time: float, _heat: float, _beat: float) -> void:
		var up := World.danger
		var q := maxf(0.0, sin(minf(World.boom_t * 2.4, PI))) * exp(-World.boom_t * 0.5) if World.boom_t < 1.4 else 0.0
		for i in houses.size():
			var h: Node3D = houses[i]
			var k := 0.6 + 0.13 * (i * 5 % 7)
			h.position.y = up * k * (3.4 + sin(time * 0.7 + i * 1.7) * 0.8) + q * 4.5 * k
			h.rotation = Vector3(sin(time * 0.31 + i) * 0.22, sin(time * 0.23 + i * 2.0) * 0.5, sin(time * 0.4 + i * 1.3) * 0.30) * up + Vector3(0.10, 0.2, 0.26) * q * (1.0 if i % 2 else -1.0))
	out.fear = Vector4(1.0, 0.46, 0.30, 0.55)
	out.dusk = Vector3(0.86, 0.66, 0.92)
	out.pass = Kit.m("pass_blacksun")
	out.pass_well = true
	out.take = 0
	out.well = {"base": Color(0.012, 0.006, 0.016, 0.94), "line": Color("5a3040"), "style": 0, "line_w": 0.025}
	out.frame = {"base": Color("0c080e"), "glow": Color("ffb060"), "metal": 0.0, "rough": 1.0, "lit": 0.9}
	out.frame_only = [[Vector3(0.30, 21.2, 0.9), Vector3(-5.2, 10.1, 0)], [Vector3(0.30, 21.2, 0.9), Vector3(5.2, 10.1, 0)], [Vector3(10.7, 0.30, 0.9), Vector3(0, -0.2, 0)]]
	out.vignette = 0.3
