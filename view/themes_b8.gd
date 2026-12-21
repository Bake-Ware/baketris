extends RefCounted
## MEMES, POPCORN, CHRISTMAS, HALLOWEEN, NEW YEAR.

static func block_mesh(t: int) -> ArrayMesh:
	match t:
		55: return BlockMesh.rounded(0.496, 0.02, 1)
		56:                                                         # a popped one: lumps on lumps
			var rng := RandomNumberGenerator.new()
			rng.seed = 9
			var parts := [[Kit.ball(0.33, 12), Transform3D(), Color(0, 0, 0)]]
			for d: Array in [[0.22, 0.24, 0.10], [-0.25, 0.21, 0.12], [0.24, -0.22, 0.14], [-0.22, -0.25, 0.10], [0.0, 0.04, 0.27], [0.03, 0.27, -0.14], [0.02, -0.27, -0.10], [0.27, 0.0, -0.12], [-0.28, 0.02, -0.10]]:
				var r := 0.20 + rng.randf() * 0.035
				parts.append([Kit.ball(r, 11), Transform3D(Basis(), Vector3(d[0], d[1], d[2])), Color(1, 0, 0)])
			return BlockMesh.merge(parts)
		57:                                                         # a present, tied
			var parts := [[BlockMesh.rounded(0.482, 0.03, 1), Transform3D(), Color(0, 0, 0)]]
			for s in [-1, 1]:
				var lp := Kit.ring(0.045, 0.135, 12)
				lp.ring_segments = 6
				parts.append([lp, Transform3D(Basis(Vector3.BACK, s * 0.6) * Basis(Vector3.RIGHT, PI / 2 - 0.5) * Basis().scaled(Vector3(1.3, 0.6, 0.9)), Vector3(s * 0.125, 0.05, 0.50)), Color(1, 0, 0)])
			parts.append([Kit.ball(0.06, 8), Transform3D(Basis(), Vector3(0, 0, 0.52)), Color(1, 0, 0)])
			return BlockMesh.merge(parts)
		58: return BlockMesh.rounded(0.488, 0.15, 3)
	return BlockMesh.rounded(0.488, 0.05, 2)


static func chunk_mesh(t: int) -> Mesh:
	match t:
		55: return BlockMesh.box(Vector3(0.9, 0.9, 0.04))
		56: return Kit.ball(0.5, 8)
		57: return BlockMesh.box(Vector3(1.0, 0.35, 0.05))
		58: return BlockMesh.rock(4, Vector3(0.55, 0.4, 0.2), 0.6, 4)
	return BlockMesh.box(Vector3(0.9, 0.5, 0.04))


static func build(t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	match t:
		55: _meme(root, env, out)
		56: _popc(root, env, out)
		57: _xmas(root, env, out)
		58: _hallow(root, env, out)
		59: _newy(root, env, out)


static func _meme(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("989ea8"))
	Kit.backdrop(root, "meme", {}, -12.0)
	var font: Font = load("res://assets/fonts/FiraSansCompressed-HeavyItalic.ttf")
	var lines := ["ONE MORE", "THEN BED", "LEFT A GAP", "ON PURPOSE", "WHERE IS", "THE LONG ONE", "IT FITS", "IT DID NOT", "NOBODY:", "ME AT 3 AM:", "STACKING", "RESPONSIBLY", "FOUR ROWS", "ZERO WITNESSES", "I MEANT", "TO DO THAT"]
	var caps := []
	for k in 8:
		var l := Label3D.new()
		l.font = font
		l.font_size = 150
		l.outline_size = 34
		l.pixel_size = 0.0085
		l.modulate = Color.WHITE
		l.outline_modulate = Color.BLACK
		l.shaded = false
		l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
		l.text = lines[k * 2]
		l.width = 900
		root.add_child(l)
		var l2 := l.duplicate() as Label3D
		l2.text = lines[k * 2 + 1]
		root.add_child(l2)
		caps.append([l, l2])
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in caps.size():
			var s := 1.0 if i % 2 else -1.0
			var u := fposmod(i / 8.0 + (time * 0.030 + World.heat_t * 0.03), 1.0)
			var y := lerpf(-9.0, 29.0, u)
			var x := s * (19.8 + 0.8 * sin(i * 2.0))
			for j in 2:
				var l: Label3D = caps[i][j]
				l.position = Vector3(x, y + (1.6 if j == 0 else -1.6), -9.0)
				l.scale = Vector3.ONE * (1.0 + 0.12 * beat * heat * 0.5)
				l.rotation.z = sin(time * 2.0 + i) * 0.04 * (0.4 + heat))
	out.pass = Kit.m("pass_meme")
	out.pass_well = true
	out.take = 1
	out.still = true
	out.ghost = 1.2
	out.well = {"base": Color(0.045, 0.045, 0.055, 0.97), "line": Color("50505a"), "style": 1, "line_w": 0.06}
	out.frame = {"base": Color("f8f8f8"), "glow": Color("ffffff"), "metal": 0.0, "rough": 1.0, "lit": 0.3}
	out.frame_only = [[Vector3(0.40, 21.4, 0.5), Vector3(-5.24, 10.2, 0.1)], [Vector3(0.40, 21.4, 0.5), Vector3(5.24, 10.2, 0.1)], [Vector3(10.9, 0.45, 0.5), Vector3(0, -0.26, 0.1)]]
	out.vignette = 0.0


static func _popc(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("100606")
	env.ambient_light_color = Color("e8c8a0")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.5
	env.glow_enabled = false
	Kit.backdrop(root, "popc", {}, -16.0)
	Themes._sun(root, Color("fff0d0"), 1.15, Vector3(-46, 28, 0))
	var low := Themes._omni(root, Color("ffb040"), 1.6, Vector3(0, -1, 5), 18.0)
	for s in [-1, 1]:
		var pm := PlaneMesh.new()
		pm.orientation = PlaneMesh.FACE_Z
		pm.size = Vector2(9, 34)
		pm.subdivide_width = 40
		Kit.put(root, pm, Kit.m("popbox", {"cur": 1.0, "a": Color("a8141c")}), Vector3(s * 23.5, 10, -13.0))
	var white := Themes._std(Color("fff4dc"), 0, 0.8, Color("ffe8b0"), 0.10)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var boxes := []
	for d: Array in [[-12.6, -4.5, 1.2], [13.4, -5.0, 1.35], [-18.5, -8.0, 1.5], [19.0, -8.5, 1.5]]:
		var n := Kit.node(root, Vector3(d[0], -2.2, d[1]))
		n.scale = Vector3.ONE * float(d[2])
		Kit.put(n, Kit.cyl(2.1, 1.5, 4.6, 20), Kit.m("popbox", {"stripes": 8.0}), Vector3(0, 2.3, 0))
		for k in 26:
			var a := rng.randf() * TAU
			var r := rng.randf() * 1.9
			Kit.put(n, Kit.ball(0.36 + rng.randf() * 0.16, 9), white, Vector3(cos(a) * r, 4.6 + (1.9 - r) * 0.55 * rng.randf() + 0.1, sin(a) * r))
		boxes.append(n)
	var pops := []
	for k in 46:                                                      # and it keeps coming
		var m := Kit.node(root)
		for j in 3:
			Kit.put(m, Kit.ball(0.22, 8), white, Vector3(cos(j * 2.1) * 0.17, sin(j * 2.1) * 0.17, 0.05 * j))
		pops.append([m, rng.randf(), rng.randf(), rng.randf()])
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		low.light_energy = 1.4 + 0.5 * heat + 0.3 * beat * heat
		for i in pops.size():
			var p: Array = pops[i]
			var go: bool = i < 14 + int(heat * 10.0)
			p[0].visible = go
			if not go:
				continue
			var u := fposmod((time + World.heat_t * 0.3) * (0.45 + 0.25 * p[2]) + p[1], 1.0)
			var b: Node3D = boxes[i % 4]
			var dir: float = (p[2] - 0.5) * 7.0
			p[0].position = b.position + Vector3(dir * u, 5.0 * b.scale.y + u * (9.0 + 7.0 * p[3]) - u * u * (14.0 + 8.0 * p[3]), 0.6 + (p[3] - 0.5) * 2.0)
			p[0].rotation = Vector3(time * 5.0 * p[3], time * 4.0 * p[2], p[1] * 6.0)
		for i in boxes.size():
			boxes[i].rotation.z = sin((time * 9.0 + World.heat_t * 4.0) + i) * 0.008 * (1.0 + heat * 1.5))
	out.pass = Kit.m("pass_popc")
	out.pass_well = true
	out.take = 7
	out.well = {"base": Color(0.055, 0.022, 0.020, 0.95), "line": Color("5a2a22"), "style": 1, "line_w": 0.06}
	out.frame = {"base": Color("c81820"), "glow": Color("ffd860"), "metal": 0.0, "rough": 0.6, "lit": 0.05}
	out.frame_parts = []
	for k in 11:
		for s in [-1, 1]:
			out.frame_parts.append([Vector3(0.50, 0.5, 1.6), Vector3(s * 5.24, 0.4 + k * 1.95, 0)])
	out.vignette = 0.3


static func _xmas(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("0a1030")
	env.ambient_light_color = Color("a8b8e8")
	env.ambient_light_energy = 0.45
	env.glow_intensity = 0.25
	Kit.backdrop(root, "xmas", {}, -26.0)
	Themes._sun(root, Color("d8e0ff"), 0.55, Vector3(-46, -28, 0))
	var warm := Themes._omni(root, Color("ffb050"), 2.0, Vector3(-7, 4, 6), 20.0)
	var snow := Themes._std(Color("e8f0ff"), 0, 0.9)
	Kit.put(root, BlockMesh.rock(6, Vector3(46, 3.2, 18), 0.25, 14), snow, Vector3(0, -4.2, -8))
	var tree := Kit.m("xtree")
	for d: Array in [[-13.8, -6.0, 1.15], [17.5, -9.0, 1.0]]:
		var n := Kit.node(root, Vector3(d[0], -2.6, d[1]))
		n.scale = Vector3.ONE * float(d[2])
		Kit.put(n, Kit.cyl(0.4, 0.5, 1.6, 8), Themes._std(Color("3a2010")), Vector3(0, 0.6, 0))
		for k in 4:
			var cm := Kit.cyl(0.25, 4.0 - k * 0.8, 4.2 - k * 0.3, 26)
			cm.rings = 6
			Kit.put(n, cm, tree, Vector3(0, 3.0 + k * 2.7, 0))
		Kit.put(n, BlockMesh.gem(0.6, 0.3), Themes._std(Color("ffe080"), 0, 0.3, Color("ffd040"), 2.0), Vector3(0, 13.6, 0), Vector3(0, 0, PI / 4))
	var man := Kit.node(root, Vector3(12.0, -2.3, -2.6))              # somebody made of it
	Kit.put(man, Kit.ball(1.25, 18), snow, Vector3(0, 0.9, 0))
	Kit.put(man, Kit.ball(0.9, 16), snow, Vector3(0, 2.6, 0))
	Kit.put(man, Kit.ball(0.62, 14), snow, Vector3(0, 3.85, 0))
	var coal := Themes._std(Color("101014"), 0, 0.5)
	for s in [-1, 1]:
		Kit.put(man, Kit.ball(0.09, 8), coal, Vector3(s * 0.2, 4.02, 0.55))
		Kit.put(man, Kit.cyl(0.05, 0.07, 1.8, 5), Themes._std(Color("4a2c18")), Vector3(s * 1.4, 2.9, 0), Vector3(0, 0, -s * 1.0))
	Kit.put(man, Kit.cyl(0.0, 0.11, 0.7, 8), Themes._std(Color("ff7a20")), Vector3(0, 3.85, 0.85), Vector3(PI / 2, 0, 0))
	for k in 3:
		Kit.put(man, Kit.ball(0.08, 8), coal, Vector3(0, 2.2 + k * 0.4, 0.86))
	Kit.put(man, Kit.ring(0.42, 0.72, 18), Themes._std(Color("c81828"), 0, 0.9), Vector3(0, 3.3, 0))
	var hat := Kit.node(man, Vector3(0, 4.32, 0))
	Kit.put(hat, Kit.cyl(0.42, 0.42, 0.7, 14), coal, Vector3(0, 0.33, 0))
	Kit.put(hat, Kit.cyl(0.72, 0.72, 0.08, 16), coal)
	Themes._motes(root, 460, {"col": Color("ffffff"), "col2": Color("c0d8ff"), "size": 0.10, "power": 0.8, "drift": Vector3(0.4, -1.4, 0.1), "sway": 0.9, "centre": Vector3(0, 10, -3), "box": Vector3(40, 28, 18)})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		warm.light_energy = 1.7 + heat * 0.5 + beat * heat * 0.4
		man.rotation.z = sin((time * 1.2 + World.heat_t)) * (0.02 + 0.05 * heat)
		man.position.y = -2.3 + absf(sin((time * 2.4 + World.heat_t))) * 0.25 * heat)
	# a blast: the trees drop their snow, and somebody loses their hat for a moment
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		var t := World.boom_t
		var up := maxf(0.0, 9.0 * t - 7.5 * t * t) if t < 1.2 else 0.0
		hat.position = Vector3(sin(t * 3.0) * up * 0.12, 4.32 + up, 0)
		hat.rotation.z = t * 5.24 if t < 1.2 else 0.0)
	Act.shaken(root, out, Kit.ball(0.16, 6), 260, [[Vector3(-13.8, 6.0, -5.0), Vector3(3.6, 6.0, 2.0)], [Vector3(17.5, 5.0, -8.0), Vector3(3.2, 5.5, 2.0)]],
		{"col": Color("e8f0ff"), "col2": Color("b8c8f0"), "lit": 0.4, "grav": 11.0, "drag": 1.5, "out_": Vector3(3, 1, 3)}, -2.4, 3.6)
	Act.weather(root, out, 520, {"col": Color("ffffff"), "col2": Color("d0e0ff"), "size": 0.15, "power": 0.9, "drift": Vector3(15.0, -3.2, 0.6), "sway": 1.4, "centre": Vector3(0, 9, -2), "box": Vector3(44, 28, 8)}, func() -> float: return smoothstep(0.05, 0.9, World.danger))
	out.fear = Vector4(0.72, 0.84, 1.0, 0.8)
	out.dusk = Vector3(0.74, 0.76, 1.05)
	out.pass = Kit.m("pass_xmas")
	out.pass_well = true
	out.take = 0
	out.well = {"base": Color(0.020, 0.030, 0.075, 0.93), "line": Color("3a4a8a"), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("f0f0f0"), "glow": Color("ffd060"), "metal": 0.0, "rough": 0.4, "lit": 0.0}
	out.frame_parts = []
	out.frame_only = []
	for k in 22:                                                     # a stick of it up each side
		for s in [-1, 1]:
			out.frame_only.append([Vector3(0.42, 0.5, 0.7), Vector3(s * 5.24, -0.1 + k * 0.96, 0)])
			out.frame_parts.append([Vector3(0.30, 0.46, 0.55), Vector3(s * 5.24, 0.38 + k * 0.96, 0)])
	out.frame_only.append([Vector3(10.9, 0.4, 0.8), Vector3(0, -0.25, 0)])
	out.soft_frame = true
	out.vignette = 0.2


static func _hallow(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("14040c")
	env.ambient_light_color = Color("a880b8")
	env.ambient_light_energy = 0.5
	env.glow_intensity = 0.5
	Kit.backdrop(root, "hallow", {}, -26.0)
	Themes._sun(root, Color("ffb070"), 0.9, Vector3(-40, 30, 0))
	var can := Themes._omni(root, Color("ff8a2a"), 2.4, Vector3(0, 0, 6), 20.0)
	Kit.put(root, BlockMesh.rock(8, Vector3(46, 3.2, 18), 0.35, 14), Themes._std(Color("1c0c1a"), 0, 1.0), Vector3(0, -4.2, -8))
	var pmat := Themes._std(Color("e0701a"), 0, 0.5, Color("ff6010"), 0.10)
	var lit := Themes._std(Color("ffd060"), 0, 0.5, Color("ffa020"), 2.4)
	var lamps := []
	for d: Array in [[-10.8, -2.4, 1.25], [-14.6, -4.8, 1.7], [-18.8, -3.4, 1.2], [11.2, -2.6, 1.3], [15.4, -5.2, 1.8], [19.6, -3.6, 1.1], [-8.0, -1.6, 0.6], [8.2, -1.6, 0.65]]:
		var n := Kit.node(root, Vector3(d[0], -2.2 + d[2] * 0.6, d[1]))
		n.scale = Vector3.ONE * float(d[2])
		for k in 8:
			var a := TAU * k / 8
			Kit.put(n, Kit.ball(0.62, 12), pmat, Vector3(cos(a) * 0.52, 0, sin(a) * 0.52), Vector3.ZERO, Vector3(1, 1.25, 1))
		Kit.put(n, Kit.cyl(0.10, 0.16, 0.5, 6), Themes._std(Color("3a5a20")), Vector3(0, 0.9, 0), Vector3(0, 0, 0.25))
		for s in [-1, 1]:
			var pr := PrismMesh.new()
			pr.size = Vector3(0.36, 0.30, 0.1)
			Kit.put(n, pr, lit, Vector3(s * 0.36, 0.22, 1.06), Vector3(0, s * 0.28, 0))
		for k in 5:
			Kit.put(n, Kit.box(0.17, 0.16 if k % 2 else 0.26, 0.1), lit, Vector3((k - 2) * 0.19, -0.28 + 0.05 * absf(k - 2.0), 1.10 - 0.05 * absf(k - 2.0)), Vector3(0, (k - 2) * 0.16, 0))
		lamps.append(n)
	var ghosts := []
	for k in 4:
		var g := Kit.node(root)
		var gm := Kit.m("alienflora", {"col": Color("8878a8"), "glow": Color("d8c8ff"), "bulb": 0.0})
		Kit.put(g, Kit.ball(0.9, 16), gm, Vector3(0, 0.9, 0))
		Kit.put(g, Kit.cyl(0.9, 1.15, 2.0, 18), gm, Vector3(0, -0.1, 0))
		for s in [-1, 1]:
			Kit.put(g, Kit.ball(0.16, 8), Themes._std(Color("080410")), Vector3(s * 0.3, 1.0, 0.82), Vector3.ZERO, Vector3(1, 1.6, 0.5))
		ghosts.append(g)
	Themes._motes(root, 160, {"col": Color("ff9a3a"), "col2": Color("b060ff"), "size": 0.09, "power": 0.8, "drift": Vector3(0.2, 0.6, 0), "sway": 1.0})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var fl := 0.8 + 0.2 * sin(time * 9.0) * sin(time * 5.3)
		can.light_energy = (2.0 + heat * 0.6 + beat * heat * 0.4) * fl
		lit.emission_energy_multiplier = (2.0 + 0.6 * heat) * fl
		for i in lamps.size():
			lamps[i].position.y += (absf(sin(time * 3.0 + i)) * 0.35 * maxf(0.0, heat - 1.0) - (float(lamps[i].get_meta("o", 0.0))))
			lamps[i].set_meta("o", absf(sin(time * 3.0 + i)) * 0.35 * maxf(0.0, heat - 1.0))
		for i in ghosts.size():
			var s := -1.0 if i % 2 else 1.0
			ghosts[i].position = Vector3(s * (11.0 + (i / 2) * 5.0 + sin(time * 0.4 + i * 2.0) * 3.0), 8.0 + i * 2.6 + sin((time * 0.7 + World.heat_t * 0.3) + i) * 1.3, -8.0 - i)
			ghosts[i].rotation = Vector3(0, sin(time * 0.5 + i) * 0.6, sin(time * 0.9 + i) * 0.2)
			ghosts[i].scale = Vector3.ONE * (0.9 + 0.08 * heat * beat))
	out.pass = Kit.m("pass_hallow")
	out.pass_well = true
	out.take = 4
	out.well = {"base": Color(0.022, 0.010, 0.030, 0.94), "line": Color("5a2a5a"), "style": 0, "line_w": 0.026}
	out.frame = {"base": Color("2a1420"), "glow": Color("ff8a2a"), "metal": 0.0, "rough": 0.9, "lit": 0.25}
	out.frame_only = []
	for k in 8:                                                      # a fence with points
		for s in [-1, 1]:
			out.frame_only.append([Vector3(0.14, 21.6, 0.3), Vector3(s * 5.12, 10.3, 0.3)] if k == 0 else [Vector3(0.10, 2.2, 0.3), Vector3(s * 5.46, 0.2 + k * 2.7, 0.0)])
			out.frame_only.append([Vector3(0.62, 0.10, 0.2), Vector3(s * 5.30, 0.6 + k * 2.7, 0.1)])
	out.frame_only.append([Vector3(11.4, 0.3, 0.8), Vector3(0, -0.2, 0)])
	out.vignette = 0.3


static func _newy(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("04040c")
	env.ambient_light_color = Color("a0a0d8")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.55
	env.glow_hdr_threshold = 0.85
	Kit.backdrop(root, "newy", {}, -30.0)
	Themes._sun(root, Color("d0d0ff"), 0.6, Vector3(-40, 25, 0), false)
	var glow := []
	for k in 4:                                                      # balloons, on their strings
		for s in [-1, 1]:
			var n := Kit.node(root, Vector3(s * (9.0 + k * 3.2), 2.0 + (k * 5) % 9, -4.0 - k * 1.5))
			var c: Color = [Color("ffd060"), Color("ff70b0"), Color("70c8ff"), Color("f0f0ff")][k]
			Kit.put(n, Kit.ball(1.0, 18), Themes._std(c, 0.75, 0.2, c, 0.12), Vector3.ZERO, Vector3.ZERO, Vector3(0.9, 1.1, 0.9))
			Kit.put(n, Kit.cyl(0.02, 0.02, 4.0, 4), Themes._std(Color("c0c0d0")), Vector3(0, -3.0, 0))
			glow.append(n)
	ThemesMore._reflect(env, Color("ffe8c0"), Color("6a5aa0"), Color("100c20"))
	Themes._motes(root, 260, {"col": Color("ffe090"), "col2": Color("ff90d0"), "size": 0.08, "power": 1.0, "drift": Vector3(0.0, 0.9, 0.0), "sway": 0.6})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in glow.size():
			glow[i].position.y += cos((time * 0.8 + World.heat_t * 0.3) + i * 1.7) * 0.006
			glow[i].rotation.z = sin(time * 0.9 + i) * 0.1
			glow[i].scale = Vector3.ONE * (1.0 + 0.06 * beat * heat))
	out.pass = Kit.m("pass_newy")
	out.pass_well = true
	out.hist = 0.14
	out.take = 2
	out.well = {"base": Color(0.010, 0.010, 0.030, 0.93), "line": Color("40406a"), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("d8b050"), "glow": Color("ffe080"), "metal": 0.95, "rough": 0.2, "lit": 0.25}
	out.frame_parts = Kit.sides(7, 0.6, 3.2, Vector3(0.6, 0.35, 1.7), 5.28)
	out.vignette = 0.3
