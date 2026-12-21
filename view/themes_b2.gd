extends RefCounted
## TERMINAL, NIXIE, COMIC, CLAY, STUDS.

static func block_mesh(t: int) -> ArrayMesh:
	match t:
		25: return BlockMesh.rounded(0.49, 0.01, 1)
		26: return BlockMesh.rounded(0.475, 0.10, 3)
		27: return BlockMesh.rounded(0.495, 0.015, 1)
		28: return BlockMesh.rounded(0.475, 0.17, 5)
	var parts := [[BlockMesh.rounded(0.492, 0.02, 1), Transform3D(), Color(0, 0, 0)]]
	var stud := Kit.cyl(0.135, 0.135, 0.075, 12)
	for s: Array in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		parts.append([stud, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(s[0] * 0.245, s[1] * 0.245, 0.525)), Color(1, 0, 0)])
	return BlockMesh.merge(parts)


static func chunk_mesh(t: int) -> Mesh:
	match t:
		25: return BlockMesh.box(Vector3(0.7, 1.0, 0.1))                    # characters
		26: return BlockMesh.rock(8, Vector3(0.6, 0.5, 0.12), 0.7, 3)       # glass
		27: return BlockMesh.box(Vector3(1.0, 0.8, 0.1))
		28: return BlockMesh.rounded(0.45, 0.3, 2)
	return BlockMesh.box(Vector3(1.0, 0.5, 0.5))


static func build(t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	match t:
		25: _tui(root, env, out)
		26: _nixie(root, env, out)
		27: _comic(root, env, out)
		28: _clay(root, env, out)
		29: _brick(root, env, out)


static func _tui(root: Node3D, env: Environment, out: Dictionary) -> void:
	var font: Texture2D = load("res://assets/font5x7.png")
	Kit.flat(env)
	Kit.backdrop(root, "tui")
	var land := PlaneMesh.new()
	land.size = Vector2(90, 70)
	land.subdivide_width = 60
	land.subdivide_depth = 46
	var lm := Kit.put(root, land, Kit.m("tuiland"), Vector3(0, -4.5, -28))
	lm.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 40, 120))
	var grn := Kit.m("tuiscene", {"col": Color("40ff90")})
	var cya := Kit.m("tuiscene", {"col": Color("40c0ff"), "stripes": 10.0})
	var mag := Kit.m("tuiscene", {"col": Color("ff50c0")})
	var yel := Kit.m("tuiscene", {"col": Color("ffd040"), "stripes": 6.0})
	var tor := Kit.put(root, Kit.ring(2.0, 4.4, 30), cya, Vector3(-13.5, 14.5, -7))
	var cub := Kit.put(root, Kit.box(5.0, 5.0, 5.0), mag, Vector3(14.0, 4.0, -8))
	var sph := Kit.put(root, Kit.ball(3.1, 26), yel, Vector3(15.0, 15.0, -9))
	var pyr := Kit.put(root, Kit.cyl(0.0, 3.6, 5.2, 4), grn, Vector3(-14.0, 4.2, -7))
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var s := (time * 0.5 + World.heat_t * 0.35)
		tor.rotation = Vector3(s * 1.1, s * 0.7, 0)
		cub.rotation = Vector3(s * 0.8, s, 0.3)
		sph.rotation = Vector3(0.4, s * 0.6, 0)
		pyr.rotation = Vector3(0.15 * sin(s), s * 1.3, 0)
		for n: Node3D in [tor, cub, sph, pyr]:
			n.scale = Vector3.ONE * (1.0 + 0.10 * beat * heat * 0.5))
	out.pass = Kit.m("pass_tui", {"font": font})
	out.pass_well = true
	out.block_params = {"font": font}
	out.take = 3
	out.still = true
	out.ghost = 1.2
	out.well = {"base": Color(0.004, 0.010, 0.008, 0.97), "line": Color("1f7a4a"), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("1c8a50"), "glow": Color("30ff90"), "metal": 0.0, "rough": 1.0, "lit": 0.5}
	out.frame_only = []
	for x in [-5.14, -5.32, 5.14, 5.32]:                             # a double line, as they are drawn
		out.frame_only.append([Vector3(0.07, 20.6 if absf(x) < 5.2 else 20.9, 0.1), Vector3(x, 10.2 if absf(x) < 5.2 else 10.05, 0.4)])
	out.frame_only.append([Vector3(10.35, 0.07, 0.1), Vector3(0, -0.12, 0.4)])
	out.frame_only.append([Vector3(10.71, 0.07, 0.1), Vector3(0, -0.36, 0.4)])
	out.vignette = 0.25


static func _nixie(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("080402")
	env.ambient_light_color = Color("6a4a38")
	env.ambient_light_energy = 0.5
	env.glow_intensity = 0.55
	ThemesMore._reflect(env, Color("ffd8b0"), Color("6a3a20"), Color("120804"))
	Themes._sun(root, Color("ffd8b0"), 0.6, Vector3(-40, 25, 0))
	var low := Themes._omni(root, Color("ff6a1a"), 2.2, Vector3(0, 3, 6), 20.0)
	Kit.backdrop(root, "nixie", {}, -9.0)
	var brass := Themes._std(Color("b8863a"), 0.9, 0.28)
	var black := Themes._std(Color("14100e"), 0.2, 0.35)
	var k := 0
	for d: Array in [[-13.2, 15.5, -6.0, 1.0], [-9.4, 15.5, -6.2, 1.0], [-17.4, 15.5, -5.8, 1.0], [10.6, 15.5, -6.2, 1.0], [14.6, 15.5, -6.0, 1.0], [18.6, 15.5, -5.8, 1.0],
			[-16.0, 6.6, -5.4, 1.5], [-9.8, 6.6, -5.6, 1.5], [11.0, 6.6, -5.6, 1.5], [17.2, 6.6, -5.4, 1.5]]:
		var s: float = d[3]
		Kit.put(root, Themes._quad(Vector2(4.2, 6.7) * s), Kit.m("nixietube", {"id": float(k), "rate": 0.25 + 0.35 * (k % 3)}), Vector3(d[0], d[1], d[2]))
		Kit.put(root, Kit.cyl(1.1, 1.35, 0.8, 18), black, Vector3(d[0], d[1] - 3.1 * s, d[2] - 0.3), Vector3.ZERO, Vector3.ONE * s)
		Kit.put(root, Kit.ring(1.2, 1.5, 22), brass, Vector3(d[0], d[1] - 2.85 * s, d[2] - 0.3), Vector3.ZERO, Vector3.ONE * s)
		k += 1
	for x in [-13.4, 14.2]:
		Kit.put(root, Kit.box(13.0, 0.5, 2.4), brass, Vector3(x, 11.7, -6.6))
		Kit.put(root, Kit.box(13.0, 0.6, 3.0), brass, Vector3(x, 0.9, -6.2))
	var bulbs := []
	for j in 9:                                                      # indicator lamps under the shelf
		for s in [-1, 1]:
			bulbs.append(Kit.put(root, Kit.ball(0.28, 10), Themes._std(Color("300c04"), 0, 0.3, Color("ff5a1a"), 0.2), Vector3(s * (8.4 + j * 1.35), 0.95, -4.6)))
	Themes._motes(root, 120, {"col": Color("ffa050"), "col2": Color("ff6a2a"), "size": 0.06, "power": 0.6, "drift": Vector3(0.05, 0.25, 0), "sway": 0.6})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		low.light_energy = 1.8 + heat * 0.7 + beat * heat * 0.4
		for i in bulbs.size():
			var on := sin((time * 2.0 + World.heat_t * 2.0) - i * 0.55) > 0.55 - 0.2 * heat
			(bulbs[i].material_override as StandardMaterial3D).emission_energy_multiplier = 2.6 if on else 0.15)
	out.pass = Kit.m("pass_nixie")
	out.take = 4
	out.soft_frame = true
	out.well = {"base": Color(0.012, 0.006, 0.004, 0.94), "line": Color("4a2410"), "style": 0, "line_w": 0.022}
	out.frame = {"base": Color("8a5a22"), "glow": Color("ff7a2a"), "metal": 0.9, "rough": 0.3, "lit": 0.08}
	out.frame_parts = Kit.sides(4, 1.0, 6.2, Vector3(0.8, 0.8, 1.8), 5.28)
	out.vignette = 0.4


static func _comic(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env)
	Kit.backdrop(root, "comic", {}, -14.0)
	out.pass = Kit.m("pass_comic")
	out.pass_well = true
	out.take = 2
	out.still = true
	out.ghost = 1.2
	out.well = {"base": Color(0.72, 0.80, 0.86, 0.96), "line": Color(-1.2, -0.9, -0.5), "style": 0, "line_w": 0.035}
	out.frame = {"base": Color("f8f2e0"), "glow": Color("ffe060"), "metal": 0.0, "rough": 1.0, "lit": 0.3}
	out.frame_only = [[Vector3(0.5, 21.4, 0.4), Vector3(-5.3, 10.2, 0.3)], [Vector3(0.5, 21.4, 0.4), Vector3(5.3, 10.2, 0.3)], [Vector3(11.1, 0.5, 0.4), Vector3(0, -0.3, 0.3)]]
	out.ghost_ink = Vector4(0.05, 0.05, 0.09, 0.75)
	out.vignette = 0.0


static func _clay(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("7ab8d8")
	env.ambient_light_color = Color("d8d0e0")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.glow_enabled = false
	Kit.backdrop(root, "clay", {}, -24.0)
	Themes._sun(root, Color("fff0d8"), 1.25, Vector3(-44, 34, 0))
	Themes._omni(root, Color("ffc890"), 1.0, Vector3(-9, 14, 6), 22.0)
	var g := func(c: String, c2: String, l := 0.16, sc := 0.7) -> ShaderMaterial: return Kit.m("clayset", {"col": Color(c), "col2": Color(c2), "lumpy": l, "scale": sc})
	var grass: ShaderMaterial = g.call("6ab04a", "4a8a3a")
	var grass2: ShaderMaterial = g.call("8ac05a", "5f9a44")
	var trunk: ShaderMaterial = g.call("9a6238", "7a4a28", 0.1, 1.4)
	for d: Array in [[-15, -9, -7, 13, 9, 7, 0], [15, -9.5, -8, 13, 9, 7, 1], [0, -11, -12, 22, 10, 8, 1], [-26, -8, -16, 16, 13, 8, 1], [27, -8, -17, 17, 13, 8, 0]]:
		Kit.put(root, Kit.ball(1.0, 30), grass2 if d[6] else grass, Vector3(d[0], d[1], d[2]), Vector3.ZERO, Vector3(d[3], d[4], d[5]))
	var sun := Kit.node(root, Vector3(-14.5, 17.8, -13))
	var yel: ShaderMaterial = g.call("ffc83a", "f0a020", 0.08, 1.2)
	Kit.put(sun, Kit.ball(2.2, 22), yel, Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.5))
	for k in 11:
		var a := TAU * k / 11
		Kit.put(sun, Kit.cyl(0.0, 0.5, 1.5, 8), yel, Vector3(cos(a), sin(a), 0) * 3.3, Vector3(0, 0, a - PI / 2))
	var clouds := []
	var white: ShaderMaterial = g.call("f8f4ea", "dcd8d8", 0.12, 1.0)
	for d: Array in [[12.5, 18.0, -11, 1.0], [19.0, 13.2, -15, 1.3], [-20.5, 11.0, -15, 1.1]]:
		var c := Kit.node(root, Vector3(d[0], d[1], d[2]))
		for q: Array in [[0, 0, 1.6], [1.7, -0.3, 1.2], [-1.7, -0.35, 1.25], [0.7, 0.8, 1.1]]:
			Kit.put(c, Kit.ball(q[2], 16), white, Vector3(q[0], q[1], 0), Vector3.ZERO, Vector3(1, 0.85, 0.5))
		Kit.put(c, Kit.cyl(0.03, 0.03, 9, 5), Themes._std(Color("40404a")), Vector3(0, 5.2, -0.3))     # on its wire
		c.scale = Vector3.ONE * float(d[3])
		clouds.append(c)
	var trees := []
	for d: Array in [[-12.6, -0.6, -5, 1.0, "e0506a"], [-17.6, 0.6, -9, 1.3, "e8963a"], [13.2, -0.6, -5.5, 1.1, "3aa08a"], [18.4, 0.4, -9, 1.4, "b060c0"]]:
		var tr := Kit.node(root, Vector3(d[0], d[1], d[2]))
		Kit.put(tr, Kit.cyl(0.35, 0.55, 3.2, 10), trunk)
		Kit.put(tr, Kit.ball(1.7, 18), g.call(d[4], Color(d[4]).darkened(0.25).to_html(), 0.18, 1.0), Vector3(0, 2.6, 0))
		tr.scale = Vector3.ONE * float(d[3])
		trees.append(tr)
	var snail := Kit.node(root, Vector3(12, -0.9, -2.0))             # someone who lives here
	Kit.put(snail, Kit.ball(0.55, 14), g.call("d8b070", "c09858", 0.05, 2.0), Vector3(0.2, 0, 0), Vector3.ZERO, Vector3(1.9, 0.6, 0.8))
	Kit.put(snail, Kit.ring(0.12, 0.75, 20), g.call("a05a8a", "7a3a6a", 0.05, 2.0), Vector3(0.0, 0.75, 0), Vector3(PI / 2, 0, 0))
	for s in [0.75, 1.1]:
		Kit.put(snail, Kit.cyl(0.06, 0.07, 0.7, 6), g.call("d8b070", "c09858", 0.02, 2.0), Vector3(s, 0.55, 0), Vector3(0, 0, -0.3))
		Kit.put(snail, Kit.ball(0.14, 8), Themes._std(Color("101010"), 0, 0.2), Vector3(s + 0.12, 0.92, 0))
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var st := floorf(time * 12.0) / 12.0                           # on twos, all of it
		var hs := floorf(World.heat_t * 12.0) / 12.0
		sun.rotation.z = (st + hs) * 0.15
		sun.scale = Vector3.ONE * (1.0 + 0.04 * heat * roundf(beat * 2.0) * 0.5)
		for i in clouds.size():
			clouds[i].position.x = [12.5, 19.0, -20.5][i] + sin(st * 0.25 + hs * 0.1 + i * 2.0) * 1.6
			clouds[i].rotation.z = sin(st * 0.9 + i) * 0.04
		for i in trees.size():
			trees[i].rotation.z = sin(st * 1.1 + hs * 0.8 + i * 1.3) * (0.03 + 0.06 * heat)
			trees[i].scale.y = trees[i].scale.x * (1.0 + 0.10 * heat * absf(sin(st * 3.0 + i)) * 0.5)
		snail.position.x = 11.0 + fposmod(st * 0.3 + hs * 0.5, 9.0)
		snail.scale.x = 1.0 + 0.12 * sin(st * 5.0))
	out.pass = Kit.m("pass_clay")
	out.pass_well = true
	out.take = 5
	out.still = true
	out.soft_frame = true
	out.well = {"base": Color(0.10, 0.09, 0.13, 0.95), "line": Color("4a4456"), "style": 1, "line_w": 0.06}
	out.frame = {"base": Color("c86a3a"), "glow": Color("ffb050"), "metal": 0.0, "rough": 0.8, "lit": 0.0}
	out.frame_parts = Kit.sides(11, 0.2, 2.0, Vector3(0.62, 1.7, 1.6), 5.32)
	out.vignette = 0.3


static func _brick(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("a8c8e0")
	env.ambient_light_color = Color("e8e8f0")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.glow_enabled = false
	ThemesMore._reflect(env, Color("f4f8ff"), Color("b8c8d8"), Color("8a7a6a"))
	Kit.backdrop(root, "brick", {}, -40.0)
	Themes._sun(root, Color("fff6e4"), 1.3, Vector3(-46, 32, 0))
	# what is built: one kind of part, studs on it, hundreds of them
	var part := BlockMesh.merge([[BlockMesh.rounded(0.495, 0.02, 1), Transform3D(), Color.BLACK],
		[Kit.cyl(0.30, 0.30, 0.16, 12), Transform3D(Basis(), Vector3(0, 0.56, 0)), Color.BLACK]])
	var xfs := []
	var cus := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var b := func(x: float, y: float, z: float, c: Color) -> void:
		xfs.append(Transform3D(Basis().scaled(Vector3(1.2, 1.0, 1.2)), Vector3(x * 1.2, y - 1.2, z * 1.2)))
		cus.append(Color(c.r, c.g, c.b, rng.randf()).srgb_to_linear())
	var green := [Color("3f9a3a"), Color("4aa844"), Color("358a34")]
	for z in range(-26, 2):                                            # the ground, rising
		for x in range(-24, 25):
			if absf(x) < 5 and z > -3:
				continue
			var h := maxi(0, int((absf(x) - 9.0) * 0.22 + (-z - 6.0) * 0.12 + sin(x * 0.7) * 0.9 + sin(z * 0.5 + x * 0.2) * 0.8))
			b.call(x, h - 0.4, z, green[rng.randi() % 3] if h < 4 else Color("b8b0a0") if h < 6 else Color("f4f4f4"))
			if h > 1 and z > -14:
				b.call(x, h - 1.4, z, Color("8a5a34"))
	for d: Array in [[-11, -4, "d83a2a", "f4f0e4"], [12, -5, "2a6ad8", "f4d030"]]:      # two houses
		for y in 4:
			for x in 5:
				for z in 4:
					if x in [0, 4] or z in [0, 3]:
						var hole: bool = y in [1, 2] and z == 3 and x in [1, 3]
						b.call(d[0] + x - 2, y + 1, d[1] + z - 2, Color("2a3a4a") if hole else Color(d[3]))
		for y in 3:
			for x in 7 - y * 2:
				for z in 4:
					b.call(d[0] + x - 3 + y, 5 + y, d[1] + z - 2, Color(d[2]))
	for d: Array in [[-8, -7], [9, -9], [-16, -8], [17, -7], [-13, -13], [14, -14]]:     # trees
		for y in 3:
			b.call(d[0], y + 1, d[1], Color("7a4a2a"))
		for y in 3:
			for x in range(-1, 2):
				for z in range(-1, 2):
					if absi(x) + absi(z) + y < 4:
						b.call(d[0] + x, y + 4, d[1] + z, Color("2f8a3a") if rng.randf() < 0.7 else Color("f0a030"))
	Themes._multi(root, part, Kit.m("brickset"), xfs, cus)
	var kite := Kit.node(root, Vector3(0, 0, 0))                          # a plane of them, going round
	var kx := []
	var kc := []
	for x in range(-3, 4):
		kx.append(Transform3D(Basis(), Vector3(0, 0, x)))
		kc.append(Color("f4d030").srgb_to_linear())
	for x in range(-3, 3):
		kx.append(Transform3D(Basis(), Vector3(x, 0.0, 0)))
		kc.append(Color("d83a2a").srgb_to_linear())
	for q: Vector3 in [Vector3(3, 0, 0), Vector3(3, 1, 0), Vector3(3, 0, 1), Vector3(3, 0, -1)]:
		kx.append(Transform3D(Basis(), q))
		kc.append(Color("2a6ad8").srgb_to_linear())
	Themes._multi(kite, part, Kit.m("brickset"), kx, kc)
	out.tick.append(func(time: float, heat: float, _beat: float) -> void:
		var a := (time * 0.35 + World.heat_t * 0.2)
		kite.position = Vector3(cos(a) * 17.0, 15.5 + sin(a * 2.0) * 1.5, -13.0 + sin(a) * 6.0)
		kite.rotation = Vector3(0.25, -a + PI / 2, 0.0)
		kite.scale = Vector3.ONE * 0.6)
	out.pass = Kit.m("pass_brick")
	out.pass_well = true
	out.take = 1
	out.well = {"base": Color(0.10, 0.11, 0.13, 0.95), "line": Color("3a4048"), "style": 1, "line_w": 0.12}
	out.frame = {"base": Color("f0c020"), "glow": Color("ffe060"), "metal": 0.0, "rough": 0.2, "lit": 0.02}
	out.frame_only = Kit.sides(22, -0.4, 1.0, Vector3(0.5, 0.94, 1.0), 5.3)
	for k in 11:
		out.frame_only.append([Vector3(0.94, 0.5, 1.0), Vector3(k - 5.0, -0.3, 0)])
	out.vignette = 0.1
