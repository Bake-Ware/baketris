extends RefCounted
## LUNAR NEW YEAR, SUMMER, WITCHCRAFT, HOLOGRAM, SCRIBBLES.

static func block_mesh(t: int) -> ArrayMesh:
	match t:
		60: return BlockMesh.profiled(0.49, 0.05, [[0.03, 0.02], [0.02, 0.0]])
		61: return BlockMesh.rounded(0.492, 0.20, 5)
		62: return BlockMesh.rounded(0.485, 0.09, 3)
		63: return BlockMesh.rounded(0.478, 0.015, 1)
	return BlockMesh.rounded(0.495, 0.01, 1)


static func chunk_mesh(t: int) -> Mesh:
	match t:
		60: return BlockMesh.box(Vector3(0.9, 0.45, 0.04))
		61: return Kit.ball(0.45, 10)
		62: return BlockMesh.rock(4, Vector3(0.5, 0.4, 0.15), 0.6, 3)
		63: return BlockMesh.gem(0.4, 0.1)
	return BlockMesh.box(Vector3(1.0, 0.8, 0.03))


static func build(t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	match t:
		60: _lunar(root, env, out)
		61: _summer(root, env, out)
		62: _witch(root, env, out)
		63: _holo(root, env, out)
		64: _scrib(root, env, out)


static func _lunar(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("280408")
	env.ambient_light_color = Color("e8a080")
	env.ambient_light_energy = 0.6
	env.glow_intensity = 0.4
	Kit.backdrop(root, "lunar", {}, -26.0)
	Themes._sun(root, Color("ffd8a0"), 1.0, Vector3(-44, 28, 0))
	Themes._omni(root, Color("ff9a40"), 1.6, Vector3(0, 4, 6), 20.0)
	var lm := Kit.m("lantern")
	var gold := Themes._std(Color("e8b040"), 0.6, 0.35)
	for d: Array in [[-10.4, 16.2, -5.0, 1.15], [-14.6, 13.4, -7.0, 1.4], [-19.4, 17.0, -10.0, 1.5], [-12.0, 7.4, -8.0, 1.0], [11.0, 14.6, -5.5, 1.2], [15.4, 17.6, -8.0, 1.4], [19.8, 12.6, -10.0, 1.5], [13.2, 7.0, -8.0, 1.0], [-22.5, 8.5, -13.0, 1.4], [23.5, 7.6, -13.0, 1.4]]:
		var n := Kit.node(root, Vector3(d[0], d[1], d[2]))
		n.scale = Vector3.ONE * float(d[3])
		var s := Kit.ball(1.0, 22)
		s.height = 1.8
		Kit.put(n, s, lm, Vector3.ZERO, Vector3.ZERO, Vector3(1.15, 1.0, 1.15))
		Kit.put(n, Kit.cyl(0.02, 0.02, 12, 4), gold, Vector3(0, 6.9, 0))
		Kit.put(n, Kit.cyl(0.5, 0.5, 0.16, 14), gold, Vector3(0, 0.92, 0))
		Kit.put(n, Kit.cyl(0.5, 0.5, 0.16, 14), gold, Vector3(0, -0.92, 0))
		Kit.put(n, Kit.cyl(0.06, 0.14, 1.3, 6), Themes._std(Color("d82018"), 0, 0.9), Vector3(0, -1.65, 0))
	# a dragon, carried round and over
	var body := []
	var dm := Kit.m("dragon")
	for k in 26:
		var r := 1.0 if k < 20 else 1.0 - (k - 20) * 0.14
		body.append(Kit.put(root, Kit.ball(r, 14), dm if k % 5 else Kit.m("dragon", {"col": Color("e8a020")}), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 0.75)))
	var head := Kit.node(root)
	Kit.put(head, Kit.ball(1.35, 16), dm, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.9, 1.1))
	Kit.put(head, Kit.box(1.6, 0.5, 1.6), Kit.m("dragon", {"col": Color("e8a020")}), Vector3(0, -0.55, 1.1))
	Kit.put(head, Kit.box(1.5, 0.3, 1.4), dm, Vector3(0, -1.1, 1.0), Vector3(0.25, 0, 0))
	for s in [-1, 1]:
		Kit.put(head, Kit.ball(0.36, 12), Themes._std(Color("fff0c0"), 0, 0.2, Color("ffd060"), 1.0), Vector3(s * 0.6, 0.5, 0.95))
		Kit.put(head, Kit.cyl(0.0, 0.22, 1.7, 7), gold, Vector3(s * 0.65, 1.35, -0.4), Vector3(-0.7, 0, -s * 0.3))
		Kit.put(head, Kit.cyl(0.03, 0.08, 2.2, 5), gold, Vector3(s * 1.1, -0.3, 1.9), Vector3(0.9, 0, s * 0.9))
	var pearl := Kit.put(root, Kit.ball(0.7, 14), Themes._std(Color("fff4d0"), 0, 0.2, Color("ffd880"), 1.6))
	Themes._motes(root, 200, {"col": Color("ffd060"), "col2": Color("ff6030"), "size": 0.09, "power": 1.0, "drift": Vector3(0.1, 0.7, 0), "sway": 1.0})
	var path := func(u: float) -> Vector3:
		var a := u * TAU
		return Vector3(sin(a) * 21.0, 10.0 + sin(a * 2.0) * 6.5 + sin(a * 5.0) * 1.2, -8.5 + cos(a) * 4.5 - 2.5 * absf(cos(a * 0.5)))
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var u := (time * 0.035 + World.heat_t * 0.025)
		for i in body.size():
			var p: Vector3 = path.call(u - i * 0.0125 - 0.012)
			p.y += sin((time * 3.0 + World.heat_t) - i * 0.5) * 0.4
			body[i].position = p
			body[i].look_at_from_position(p, (path.call(u - i * 0.0125 - 0.002) as Vector3) + Vector3(0, 0.001, 0), Vector3.UP)
		var h: Vector3 = path.call(u)
		head.look_at_from_position(h, path.call(u + 0.01), Vector3.UP, true)
		head.rotate_object_local(Vector3.BACK, sin(time * 4.0) * 0.15)
		head.scale = Vector3.ONE * (1.0 + 0.08 * beat * heat)
		pearl.position = (path.call(u + 0.035) as Vector3) + Vector3(0, sin(time * 5.0) * 0.6, 0))
	out.pass = Kit.m("pass_lunar")
	out.pass_well = true
	out.take = 4
	out.well = {"base": Color(0.040, 0.008, 0.012, 0.94), "line": Color("6a1a1a"), "style": 0, "line_w": 0.025}
	out.frame = {"base": Color("b81818"), "glow": Color("ffc040"), "metal": 0.1, "rough": 0.3, "lit": 0.10}
	out.frame_parts = Kit.sides(6, 0.5, 3.9, Vector3(0.75, 0.45, 1.8), 5.3)
	out.vignette = 0.25


static func _summer(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("80c8f0")
	env.ambient_light_color = Color("e0f0ff")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.glow_intensity = 0.25
	env.glow_hdr_threshold = 1.1
	ThemesMore._reflect(env, Color("d8f0ff"), Color("f8f0d0"), Color("e8c890"))
	Kit.backdrop(root, "summer", {}, -34.0)
	Themes._sun(root, Color("fff4d8"), 1.35, Vector3(-52, -30, 0))
	Kit.put(root, BlockMesh.rock(12, Vector3(46, 3.0, 16), 0.2, 14), Themes._std(Color("f0d098"), 0, 1.0), Vector3(0, -4.1, -7))
	var trunk := Themes._std(Color("a87848"), 0, 0.9)
	var leaf := Themes._std(Color("2a9a4a"), 0, 0.7)
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	var palms := []
	for d: Array in [[-15.0, -6.0, 13.0, 0.16], [-20.0, -9.0, 16.0, -0.1], [18.4, -7.0, 14.0, -0.16]]:
		var n := Kit.node(root, Vector3(d[0], -2.6, d[1]))
		for k in 8:
			Kit.put(n, Kit.cyl(0.32, 0.40, d[2] / 8.0 * 1.1, 8), trunk, Vector3(d[3] * k * k * 0.16, d[2] * (k + 0.5) / 8.0, 0), Vector3(0, 0, -d[3] * k * 0.25))
		var top := Kit.node(n, Vector3(d[3] * 64 * 0.16, d[2], 0))
		for k in 9:
			var fr := Kit.node(top)
			fr.rotation = Vector3(0, TAU * k / 9.0, 0)
			for j in 4:
				Kit.put(fr, Kit.box(0.9 - j * 0.15, 0.06, 1.5), leaf, Vector3(0, 0.25 - j * j * 0.26, 0.7 + j * 1.25), Vector3(0.18 + j * 0.28, 0, 0))
		for k in 3:
			Kit.put(top, Kit.ball(0.34, 10), Themes._std(Color("6a4420"), 0, 0.8), Vector3(cos(k * 2.1) * 0.4, -0.3, sin(k * 2.1) * 0.4))
		palms.append(top)
	var shade := func(at: Vector3, a: String, s: float) -> Node3D:
		var n := Kit.node(root, at)
		n.scale = Vector3.ONE * s
		Kit.put(n, Kit.cyl(0.07, 0.07, 5.0, 8), Themes._std(Color("f4f4f0")), Vector3(0, 2.5, 0))
		Kit.put(n, Kit.cyl(0.05, 3.0, 1.2, 20), Kit.m("popbox", {"a": Color(a), "b": Color("fff8ec"), "stripes": 4.0}), Vector3(0, 4.8, 0))
		n.rotation.z = 0.10
		return n
	var umb := [shade.call(Vector3(-11.4, -2.6, -3.2), "e84a3a", 1.0), shade.call(Vector3(14.6, -2.6, -4.4), "2a8ae0", 1.15)]
	var towel := Kit.put(root, Kit.box(2.0, 0.05, 3.4), Themes._std(Color("ffc83a"), 0, 0.9), Vector3(-9.0, -2.1, -1.2), Vector3(0, 0.5, 0))
	towel.name = "T"
	var castle := Kit.node(root, Vector3(10.4, -2.4, -2.2))
	var sand := Themes._std(Color("dcb478"), 0, 1.0)
	Kit.put(castle, Kit.box(2.6, 1.1, 1.8), sand, Vector3(0, 0.5, 0))
	for s in [-1, 1]:
		Kit.put(castle, Kit.cyl(0.5, 0.62, 2.0, 12), sand, Vector3(s * 1.3, 1.0, 0.4))
		Kit.put(castle, Kit.cyl(0.0, 0.5, 0.8, 12), sand, Vector3(s * 1.3, 2.4, 0.4))
	Kit.put(castle, Kit.box(0.05, 1.0, 0.05), Themes._std(Color("ffffff")), Vector3(0, 1.6, 0))
	Kit.put(castle, Kit.box(0.6, 0.36, 0.03), Themes._std(Color("e8303a")), Vector3(0.32, 1.9, 0))
	var balls := []
	for d: Array in [[-13.5, 1.1, "ff5a8a"], [16.8, 1.3, "ffb020"]]:
		var b := Kit.put(root, Kit.ball(d[1], 20), Kit.m("popbox", {"a": Color(d[2]), "b": Color("ffffff"), "stripes": 3.0}), Vector3(d[0], -1.2, -1.6))
		b.set_meta("x", d[0])
		balls.append(b)
	var gulls := []
	for k in 5:
		var g := Kit.node(root)
		for s in [-1, 1]:
			var w := Kit.put(g, Kit.box(1.0, 0.05, 0.32), Themes._std(Color("ffffff"), 0, 0.8), Vector3(s * 0.45, 0, 0))
			w.set_meta("s", s)
		gulls.append(g)
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in palms.size():
			palms[i].rotation = Vector3(sin(time * 0.9 + i) * 0.05 * (1.0 + heat), 0, cos(time * 0.7 + i * 2.0) * 0.06 * (1.0 + heat))
		for i in umb.size():
			umb[i].rotation.y = time * 0.2
			umb[i].rotation.z = 0.10 + sin(time * 1.3 + i) * 0.02 * (1.0 + heat)
		for i in balls.size():
			var h := absf(sin((time * 1.6 + World.heat_t * 0.6) + i)) * (0.6 + 1.8 * heat)
			balls[i].position = Vector3(float(balls[i].get_meta("x")) + sin(time * 0.5 + i) * 0.8, -1.2 + h, -1.6)
			balls[i].rotation = Vector3(time * 1.2, 0, time)
			balls[i].scale = Vector3(1.0, 1.0 - 0.12 * maxf(0.0, 1.0 - h * 3.0), 1.0) * (1.0 + 0.04 * beat * heat)
		for i in gulls.size():
			var u := (time * 0.2 + World.heat_t * 0.08) + i * 1.3
			gulls[i].position = Vector3(cos(u) * (14 + i * 2), 16.0 + (i % 3) * 1.6 + sin(u * 3.0) * 0.5, -20.0 + sin(u) * 5.0)
			gulls[i].rotation.y = -u
			for w in gulls[i].get_children():
				w.rotation.z = float(w.get_meta("s")) * (0.25 + 0.35 * sin(time * 5.0 + i)))
	out.pass = Kit.m("pass_summer")
	out.pass_well = true
	out.take = 0
	out.soft_frame = true
	out.well = {"base": Color(0.020, 0.090, 0.150, 0.92), "line": Color("2a7a98"), "style": 1, "line_w": 0.06}
	out.frame = {"base": Color("d8a868"), "glow": Color("ffe080"), "metal": 0.0, "rough": 0.8, "lit": 0.0}
	out.frame_parts = Kit.sides(8, 0.4, 2.9, Vector3(0.66, 0.5, 1.6), 5.28)
	out.vignette = 0.05


static func _witch(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("0a0612")
	env.ambient_light_color = Color("9078b8")
	env.ambient_light_energy = 0.5
	env.glow_intensity = 0.5
	Kit.backdrop(root, "witch", {}, -14.0)
	Themes._sun(root, Color("d0b8ff"), 0.6, Vector3(-40, 25, 0))
	var gl := Themes._omni(root, Color("60ff80"), 1.8, Vector3(-9, 0, 2), 16.0)
	Themes._omni(root, Color("ffa850"), 1.4, Vector3(9, 3, 4), 16.0)
	var iron := Themes._std(Color("16141a"), 0.5, 0.5)
	var brew := Themes._std(Color("2aff60"), 0, 0.2, Color("30ff60"), 1.2)
	var pot := Kit.node(root, Vector3(-13.0, -0.6, -4.0))
	Kit.put(pot, Kit.ball(2.4, 22), iron, Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.85, 1))
	Kit.put(pot, Kit.ring(1.7, 2.15, 26), iron, Vector3(0, 1.55, 0))
	Kit.put(pot, Kit.cyl(1.75, 1.75, 0.1, 22), brew, Vector3(0, 1.5, 0))
	for k in 3:
		Kit.put(pot, Kit.cyl(0.16, 0.22, 1.2, 8), iron, Vector3(cos(k * 2.1) * 1.4, -2.0, sin(k * 2.1) * 1.4))
	var bubs := []
	for k in 12:
		bubs.append(Kit.put(pot, Kit.ball(0.22 + 0.12 * (k % 3), 10), brew))
	var books := []
	var pal := Themes.palette(62)
	for k in 7:                                                       # books that have come down by themselves
		var b := Kit.node(root)
		for s in [-1, 1]:
			Kit.put(b, Kit.box(1.5, 0.08, 2.0), Themes._std(pal[k].darkened(0.4), 0, 0.7), Vector3(s * 0.72, 0.18, 0), Vector3(0, 0, s * 0.42))
			Kit.put(b, Kit.box(1.36, 0.20, 1.8), Themes._std(Color("e8dcc0"), 0, 0.9), Vector3(s * 0.66, 0.30, 0), Vector3(0, 0, s * 0.40))
		books.append(b)
	var flames := []
	var wax := Themes._std(Color("e8dcc8"), 0, 0.6)
	for d: Array in [[-9.2, -2.2, 1.6], [-10.0, -1.6, 2.4], [9.4, -2.0, 2.2], [10.4, -1.4, 1.5], [11.6, -2.4, 2.8], [14.5, -4.0, 2.0], [16.2, -3.4, 3.0], [-17.5, -4.2, 2.6], [-18.6, -3.4, 1.7]]:
		Kit.put(root, Kit.cyl(0.26, 0.30, d[2], 10), wax, Vector3(d[0], -2.6 + d[2] * 0.5, d[1]))
		var f := Kit.put(root, Kit.ball(0.16, 8), Themes._std(Color("ffd890"), 0, 1, Color("ffb040"), 3.0), Vector3(d[0], -2.6 + d[2] + 0.26, d[1]), Vector3.ZERO, Vector3(1, 1.9, 1))
		Kit.put(root, Themes._quad(Vector2(2.4, 2.4)), Kit.m("glow", {"col": Color("ff9a40"), "power": 0.35, "shape": 2, "beat_k": 0.3}), Vector3(d[0], -2.6 + d[2] + 0.3, d[1] + 0.2))
		flames.append(f)
	var orb := Kit.node(root, Vector3(13.4, 0.6, -4.6))                # a glass to look in
	Kit.put(orb, Kit.ball(1.9, 24), Kit.m("alienflora", {"col": Color("301860"), "glow": Color("b070ff"), "bulb": 0.4}))
	Kit.put(orb, Kit.ring(1.2, 1.7, 22), Themes._std(Color("a87830"), 0.8, 0.35), Vector3(0, -1.7, 0))
	Themes._motes(root, 240, {"col": Color("b080ff"), "col2": Color("60ff90"), "size": 0.08, "power": 0.9, "drift": Vector3(0.1, 0.6, 0), "sway": 1.2})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		gl.light_energy = 1.5 + heat * 0.6 + beat * heat * 0.5
		brew.emission_energy_multiplier = 0.9 + 0.35 * heat + 0.4 * beat * heat * 0.4
		for i in bubs.size():
			var u := fposmod((time * 0.5 + World.heat_t * 0.25) + i * 0.083, 1.0)
			bubs[i].position = Vector3(cos(i * 2.4) * (0.4 + 0.1 * i) * (1.0 - u * 0.4), 1.4 + u * (1.0 + 2.2 * heat), sin(i * 2.4) * (0.4 + 0.1 * i))
			bubs[i].scale = Vector3.ONE * maxf(0.01, sin(u * PI))
		for i in books.size():
			var s := -1.0 if i % 2 else 1.0
			var a := (time * 0.22 + World.heat_t * 0.12) + i * 0.9
			books[i].position = Vector3(s * (12.0 + sin(a) * 4.0 + (i / 2) * 1.4), 8.5 + (i % 4) * 3.2 + sin(a * 1.7) * 0.9, -7.0 + cos(a) * 1.5)
			books[i].rotation = Vector3(0.7 + sin(a) * 0.2, a * 0.6, sin(a * 1.3) * 0.3)
			books[i].scale = Vector3(1.0 + 0.16 * sin((time * 4.0 + World.heat_t * 2.0) + i), 1.0, 1.0)
		for i in flames.size():
			flames[i].scale = Vector3(1.0, 1.9 + 0.5 * sin(time * 9.0 + i * 2.0) + 0.4 * heat * 0.5, 1.0)
		orb.rotation.y = time * 0.5)
	out.pass = Kit.m("pass_witch")
	out.pass_well = true
	out.take = 0
	out.well = {"base": Color(0.018, 0.008, 0.032, 0.93), "line": Color("4a2a70"), "style": 1, "line_w": 0.055}
	out.frame = {"base": Color("2a1a3a"), "glow": Color("a060ff"), "metal": 0.1, "rough": 0.8, "lit": 0.40}
	out.frame_parts = Kit.sides(5, 0.5, 4.9, Vector3(0.8, 0.8, 1.7), 5.3)
	out.vignette = 0.35


static func _holo(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("02060a")
	env.ambient_light_color = Color("60a0b0")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.45
	env.glow_hdr_threshold = 0.9
	Kit.backdrop(root, "holo", {}, -26.0)
	var cy := Color("30d8ff")
	var globe := Kit.put(root, Kit.ball(3.6, 32), Kit.m("holowire", {"col": cy, "grid": Vector2(24, 12)}), Vector3(-14.6, 12.0, -7))
	var ring := Kit.put(root, Kit.ring(4.4, 4.7, 60), Kit.m("holowire", {"col": Color("60ffe0"), "grid": Vector2(60, 2)}), Vector3(-14.6, 12.0, -7))
	var hel := Kit.node(root, Vector3(14.4, 9.5, -7))                 # a double helix
	for k in 26:
		var a := k * 0.42
		for s in [0.0, PI]:
			Kit.put(hel, Kit.ball(0.30, 8), Kit.m("holowire", {"col": Color("40b0ff") if s > 0 else Color("ff70c0"), "grid": Vector2(4, 4), "power": 0.9}), Vector3(cos(a + s) * 2.0, (k - 13) * 0.55, sin(a + s) * 2.0))
		if k % 2 == 0:
			Kit.put(hel, Kit.cyl(0.05, 0.05, 4.0, 5), Kit.m("holowire", {"col": Color("30a0c0"), "grid": Vector2(1, 8), "power": 0.6}), Vector3(0, (k - 13) * 0.55, 0), Vector3(PI / 2, 0, -a + PI / 2).rotated(Vector3.UP, 0.0))
	var city := Kit.node(root, Vector3(13.6, -2.6, -4.5))
	var city2 := Kit.node(root, Vector3(-13.6, -2.6, -4.5))
	var rng := RandomNumberGenerator.new()
	rng.seed = 63
	for n: Node3D in [city, city2]:
		for k in 16:
			var h := 0.8 + rng.randf() * 3.6
			Kit.put(n, Kit.box(0.9, h, 0.9), Kit.m("holowire", {"col": cy if k % 3 else Color("ffb040"), "grid": Vector2(3, floorf(h * 3.0)), "power": 0.55}), Vector3((k % 4 - 1.5) * 1.3, h * 0.5, (k / 4 - 1.5) * 1.3))
		Kit.put(n, Kit.cyl(4.0, 4.0, 0.2, 40), Themes._std(Color("0c1218"), 0.6, 0.4), Vector3(0, -0.3, 0))
		Kit.put(n, Kit.ring(3.8, 4.0, 48), Kit.m("holowire", {"col": Color("80ffff"), "grid": Vector2(48, 1)}), Vector3(0, -0.15, 0))
	Themes._motes(root, 200, {"col": Color("60e0ff"), "col2": Color("a0fff0"), "size": 0.06, "power": 1.0, "drift": Vector3(0, 1.2, 0), "sway": 0.2, "square": true})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		globe.rotation = Vector3(0.35, (time * 0.35 + World.heat_t * 0.25), 0)
		ring.rotation = Vector3(0.5 + sin(time * 0.4) * 0.3, time * 0.3, 0.2)
		hel.rotation.y = (time * 0.6 + World.heat_t * 0.4)
		city.rotation.y = time * 0.2
		city2.rotation.y = -time * 0.2
		for n: Node3D in [globe, hel]:
			n.scale = Vector3.ONE * (1.0 + 0.06 * beat * heat))
	out.pass = Kit.m("pass_holo")
	out.pass_well = true
	out.take = 6
	out.well = {"base": Color(0.004, 0.016, 0.024, 0.92), "line": Color("1a6a80"), "style": 0, "line_w": 0.025}
	out.frame = {"base": Color("0a2430"), "glow": Color("40e0ff"), "metal": 0.3, "rough": 0.3, "lit": 1.1}
	out.frame_only = [[Vector3(0.07, 21.0, 0.6), Vector3(-5.08, 10.1, 0)], [Vector3(0.07, 21.0, 0.6), Vector3(5.08, 10.1, 0)], [Vector3(10.2, 0.07, 0.6), Vector3(0, -0.06, 0)], [Vector3(11.6, 0.30, 2.2), Vector3(0, -0.55, 0)]]
	out.vignette = 0.35


static func _scrib(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("f0f0e8"))
	Kit.backdrop(root, "scrib", {}, -12.0)
	out.pass = Kit.m("pass_scrib")
	out.pass_well = true
	out.take = 5
	out.still = true
	out.ghost = 1.2
	out.ghost_ink = Vector4(0.04, 0.07, 0.34, 0.8)
	out.well = {"base": Color(0.93, 0.93, 0.90, 0.97), "line": Color(-3.0, -1.6, -0.4), "style": 0, "line_w": 0.022}
	out.frame = {"base": Color("141c5a"), "glow": Color("3048c0"), "metal": 0.0, "rough": 1.0, "lit": 0.2}
	out.frame_only = []
	for k in 12:                                                     # drawn with a ruler that slipped
		for s in [-1, 1]:
			out.frame_only.append([Vector3(0.08, 1.95, 0.2), Vector3(s * (5.10 + 0.05 * ((k * 5) % 3)), 0.8 + k * 1.78, 0.4)])
	out.frame_only.append([Vector3(10.7, 0.08, 0.2), Vector3(0, -0.08, 0.4)])
	out.frame_only.append([Vector3(10.2, 0.06, 0.2), Vector3(0.2, -0.24, 0.4)])
	out.vignette = 0.05
