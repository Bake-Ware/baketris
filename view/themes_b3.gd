extends RefCounted
## KAIJU, RETROWAVE, DESKTOP, TOON, SQUIGGLE.

static func block_mesh(t: int) -> ArrayMesh:
	match t:
		30: return BlockMesh.paneled(0.49, 0.02, 0.03, -0.02, 0.0, 0.01)
		31: return BlockMesh.profiled(0.485, 0.07, [[0.05, 0.02], [0.02, 0.035]])
		32: return BlockMesh.rounded(0.497, 0.005, 1)
		33: return BlockMesh.rounded(0.492, 0.045, 2)
	return BlockMesh.rounded(0.497, 0.01, 1)


static func chunk_mesh(t: int) -> Mesh:
	match t:
		30: return BlockMesh.rock(6, Vector3(0.6, 0.45, 0.5), 0.7, 4)
		31: return BlockMesh.gem(0.45, 0.3)
		32: return BlockMesh.box(Vector3(1.0, 0.7, 0.08))
		33: return BlockMesh.rounded(0.5, 0.3, 1)
	return Kit.cyl(0.0, 0.7, 0.9, 3)


static func build(t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	match t:
		30: _kaiju(root, env, out)
		31: _retro(root, env, out)
		32: _desk(root, env, out)
		33: _toon(root, env, out)
		34: _squig(root, env, out)


## Two beasts of the game's own: one like a hill of horns with a lamp in its chest, one a long neck on a crab's legs.
static func _beast_a(root: Node3D, hide: Material, eye: Material) -> Node3D:
	var b := Kit.node(root, Vector3(-25.0, -2, -24))
	Kit.put(b, Kit.ball(6.0, 22), hide, Vector3(0, 6.5, 0), Vector3.ZERO, Vector3(1, 1.25, 0.85))
	Kit.put(b, Kit.ball(4.2, 18), hide, Vector3(0.5, 13.8, 1.0), Vector3.ZERO, Vector3(1.15, 0.85, 0.9))
	for s in [-1, 1]:
		Kit.put(b, Kit.cyl(1.2, 1.9, 8, 10), hide, Vector3(s * 3.4, 1.5, 0))
		var arm := Kit.put(b, Kit.cyl(1.5, 1.0, 9, 10), hide, Vector3(s * 7.0, 7.0, 1.5), Vector3(0.3, 0, s * 0.45))
		arm.name = "ArmL" if s < 0 else "ArmR"
		Kit.put(b, Kit.ball(1.7, 12), hide, Vector3(s * 8.8, 2.8, 2.8))
		Kit.put(b, Kit.cyl(0.0, 0.9, 5.0, 7), hide, Vector3(s * 3.4, 17.5, 0.5), Vector3(0, 0, -s * 0.5))
		Kit.put(b, Kit.cyl(0.0, 0.6, 3.2, 7), hide, Vector3(s * 1.5, 18.2, 0.8), Vector3(0, 0, -s * 0.15))
		Kit.put(b, Kit.cyl(0.0, 0.5, 2.4, 7), hide, Vector3(s * 2.0, 12.0, 4.6), Vector3(0.5, 0, s * 0.2))          # tusks
	for e: Vector3 in [Vector3(-1.5, 14.6, 4.6), Vector3(1.9, 14.6, 4.6), Vector3(-2.7, 15.4, 4.0), Vector3(3.1, 15.4, 4.0), Vector3(0.2, 16.0, 4.5)]:
		Kit.put(b, Kit.ball(0.42, 8), eye, e)
	Kit.put(b, Kit.ball(1.9, 14), eye, Vector3(0, 8.2, 4.4), Vector3.ZERO, Vector3(1, 1, 0.4))
	for k in 5:
		Kit.put(b, Kit.cyl(0.0, 1.1, 3.0, 6), hide, Vector3(-4.6 + k * 2.3, 12.4 - absf(k - 2.0) * 0.8, -3.4), Vector3(-0.6, 0, (2 - k) * 0.2))
	return b


static func _beast_b(root: Node3D, hide: Material, eye: Material) -> Array:
	var b := Kit.node(root, Vector3(27.0, -2, -27))
	Kit.put(b, Kit.ball(6.5, 20), hide, Vector3(0, 5.0, 0), Vector3.ZERO, Vector3(1.2, 0.6, 0.9))
	for k in 6:
		var s := -1 if k % 2 else 1
		var z := (k / 2 - 1) * 2.5
		Kit.put(b, Kit.cyl(0.7, 0.9, 7.0, 8), hide, Vector3(s * 8.5, 5.0, z), Vector3(0, 0, s * 0.9))
		Kit.put(b, Kit.cyl(0.8, 0.2, 7.5, 8), hide, Vector3(s * 11.0, 2.4, z), Vector3(0, 0, -s * 0.12))
	var neck := []
	for k in 9:
		neck.append(Kit.put(b, Kit.ball(2.0 - k * 0.13, 14), hide, Vector3(0, 7.5 + k * 1.6, 1.0)))
	var head := Kit.node(b, Vector3(0, 22, 1.5))
	Kit.put(head, Kit.ball(1.7, 14), hide, Vector3.ZERO, Vector3.ZERO, Vector3(1.5, 0.7, 1.1))
	for s in [-1, 1]:
		Kit.put(head, Kit.ball(0.36, 8), eye, Vector3(-1.2, 0.5, s * 0.9 + 0.6))
		Kit.put(head, Kit.cyl(0.0, 0.3, 3.4, 6), hide, Vector3(0.8, 1.8, s * 0.7), Vector3(0, 0, -0.7))
	return [b, neck, head]


static func _kaiju(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("1a0806")
	env.ambient_light_color = Color("7a5a5a")
	env.ambient_light_energy = 0.5
	env.glow_intensity = 0.6
	Kit.backdrop(root, "kaiju", {}, -70.0)
	Themes._sun(root, Color("ffb890"), 0.9, Vector3(-38, -32, 0))
	var fire := Themes._omni(root, Color("ff6a2a"), 3.0, Vector3(0, -1, 5), 22.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var xfs := []
	var cus := []
	for k in 260:
		var z := -4.5 - rng.randf() * 52.0
		var x := (rng.randf() - 0.5) * (40.0 + absf(z) * 1.6)
		if absf(x) < 7.5 and z > -14.0:
			continue
		if Vector2(x + 25.0, z + 24).length() < 9.0 or Vector2(x - 27.0, z + 27).length() < 9.0:
			continue
		var h := 2.0 + rng.randf() * rng.randf() * 9.0 + (2.0 if z < -30 else 0.0)
		var w := 1.6 + rng.randf() * 2.2
		xfs.append(Transform3D(Basis().scaled(Vector3(w, h, w)), Vector3(x, -2.4 + h * 0.5, z)))
		cus.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	Themes._multi(root, BlockMesh.box(Vector3.ONE), Kit.m("tower"), xfs, cus)
	Themes._mesh(root, Themes._quad(Vector2(160, 100)), Themes._std(Color("14100f"), 0, 0.9), Vector3(0, -2.4, -40), Vector3(-PI / 2, 0, 0))
	var hide := Kit.m("hide", {"col": Color("3a4238"), "glow": Color("3affc8")})
	var hide2 := Kit.m("hide", {"col": Color("4a3440"), "glow": Color("ff5aa0")})
	var eye := Themes._std(Color("0a2018"), 0, 0.4, Color("50ffd0"), 2.2)
	var eye2 := Themes._std(Color("200a10"), 0, 0.4, Color("ff70b0"), 2.2)
	var a := _beast_a(root, hide, eye)
	var b := _beast_b(root, hide2, eye2)
	var copters := []
	for k in 3:
		var c := Kit.node(root)
		Kit.put(c, Kit.ball(0.5, 8), Themes._std(Color("20242a"), 0.3, 0.6), Vector3.ZERO, Vector3.ZERO, Vector3(1.6, 0.8, 0.8))
		Kit.put(c, Kit.cyl(0.08, 0.14, 1.8, 6), Themes._std(Color("20242a")), Vector3(-1.3, 0.1, 0), Vector3(0, 0, PI / 2))
		var r := Kit.put(c, Kit.box(3.0, 0.04, 0.14), Themes._std(Color("101214")), Vector3(0, 0.55, 0))
		r.name = "R"
		Kit.put(c, Themes._quad(Vector2(1.4, 1.4)), Kit.m("glow", {"col": Color("ff3020"), "power": 0.9, "shape": 2}), Vector3(0, -0.3, 0.4))
		copters.append(c)
	var near := [0.0, 0.0, 0.0]            # how near they want to be, are, and how loud they roar
	var beam := Kit.put(root, Themes._quad(Vector2(44, 2.2)), Kit.m("glow", {"col": Color("60ffd8"), "power": 0.0, "shape": 2, "beat_k": 0.3, "heat_k": 0.0}), Vector3(0, 13.0, -19.5), Vector3(0, 0, 0.12))
	Themes._motes(root, 260, {"col": Color("ff8a3a"), "col2": Color("ffd080"), "size": 0.09, "power": 1.2, "drift": Vector3(0.5, 1.6, 0.2), "sway": 1.0})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var st := (time * 0.7 + World.heat_t * 0.5)
		# danger brings them nearer, a step at a time; a blast makes them roar, and what they do shakes the town
		near[0] = lerpf(near[0], World.danger, 1.0 - exp(-World.dt * 1.2))
		var step_ := floorf(near[0] * 5.0) / 5.0
		near[1] = move_toward(near[1], step_, World.dt * 0.7)
		var walk := absf(sin(PI * 5.0 * near[1]))
		var roar := smoothstep(0.0, 0.18, World.boom_t) * smoothstep(2.6, 1.6, World.boom_t)
		near[2] = lerpf(near[2], roar, 1.0 - exp(-World.dt * 13.0))
		var cower := World.over
		a.position.x = -25.0 + 4.5 * near[1]
		a.position.z = -24.0 + 7.0 * near[1]
		(b[0] as Node3D).position = Vector3(27.0 - 5.0 * near[1], -2.0 + walk * 0.4, -27.0 + 7.0 * near[1])
		a.rotation.z = sin(st) * 0.05 + sin(World.boom_t * 47.0) * 0.012 * near[2]
		a.rotation.x = -0.20 * near[2] + 0.10 * cower
		a.position.y = -2.0 - absf(sin(st)) * 0.4 + beat * heat * 0.10 + walk * 0.7
		a.get_node("ArmL").rotation.x = 0.3 + sin(st * 1.3) * 0.5 - 1.7 * near[2]
		a.get_node("ArmR").rotation.x = 0.3 - sin(st * 1.3) * 0.5 - 1.7 * near[2]
		var nk: Array = b[1]
		for i in nk.size():
			nk[i].position.x = sin(st * 0.8 + i * 0.35) * i * 0.32 * (1.0 - near[2] * 0.7) - i * 0.35 * (1.0 - near[2])
		b[2].position = nk[-1].position + Vector3(-0.3, 1.3, 0.5)
		b[2].rotation.z = sin(st * 0.8 + 3.0) * 0.25
		for i in copters.size():
			var u := (time + World.heat_t * 0.4) * (0.25 + 0.06 * i) + i * 2.1
			copters[i].position = Vector3(cos(u) * (14 + i * 3 + 7.0 * near[2]), 13.0 + i * 2.2 + sin(u * 2.3) + 5.0 * near[2], -15.0 + sin(u) * 5.0)      # (they get out of the way)
			copters[i].rotation.z = 0.35 * near[2]
			copters[i].rotation.y = -u - PI / 2
			copters[i].get_node("R").rotation.y = time * 30.0
		var on := smoothstep(0.75, 1.0, sin(time * 0.9)) * smoothstep(1.0, 2.6, heat)
		(beam.material_override as ShaderMaterial).set_shader_parameter("power", on * 1.2 + 2.6 * near[2])
		beam.rotation.z = 0.12 + 0.55 * near[2]
		beam.position.y = 13.0 + 6.0 * near[2]
		eye.emission_energy_multiplier = 0.7 + 3.0 * near[2] + World.danger + 0.5 * heat + 0.4 * beat * heat
		eye2.emission_energy_multiplier = 0.7 + 3.0 * near[2] + World.danger + 0.5 * heat + 0.4 * beat * heat
		fire.light_energy = 2.4 + heat + sin(time * 9.0) * 0.4 + 2.0 * World.danger)
	Act.shaken(root, out, Kit.box(0.7, 0.5, 0.6), 90, [[Vector3(-13, 7, -13), Vector3(4, 3, 4)], [Vector3(13, 7, -14), Vector3(4, 3, 4)], [Vector3(-20, 9, -20), Vector3(5, 3, 4)], [Vector3(20, 9, -21), Vector3(5, 3, 4)]], {"col": Color("3a3230"), "col2": Color("6a4a3a"), "lit": 0.12, "out_": Vector3(5, 7, 4)})
	Act.weather(root, out, 260, {"col": Color("ff6a1a"), "col2": Color("ffc060"), "size": 0.13, "power": 1.6, "drift": Vector3(2.5, 5.0, 0.6), "sway": 1.6}, func() -> float: return maxf(World.danger, Act.blast(3.0) * 0.9))
	out.pass = Kit.m("pass_kaiju")
	out.pass_well = true
	out.take = 4
	out.well = {"base": Color(0.022, 0.018, 0.020, 0.94), "line": Color("4a3a34"), "style": 0, "line_w": 0.028}
	out.frame = {"base": Color("4a4642"), "glow": Color("ff6a2a"), "metal": 0.1, "rough": 0.9, "lit": 0.10}
	out.frame_parts = Kit.sides(7, 0.5, 3.3, Vector3(0.75, 0.35, 1.9), 5.3)
	out.vignette = 0.35


static func _retro(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("12021e")
	env.ambient_light_color = Color("c080d0")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.45
	env.glow_hdr_threshold = 0.95
	Themes._sun(root, Color("ffc0e0"), 0.6, Vector3(-40, 25, 0), false)
	Kit.backdrop(root, "retro", {}, -60.0)
	var posts := []
	for k in 14:                                                     # lamp posts going by
		var s := -1 if k % 2 else 1
		var n := Kit.node(root)
		Kit.put(n, Kit.box(0.12, 5.0, 0.12), Themes._std(Color("120418")), Vector3(0, 2.5, 0))
		Kit.put(n, Kit.box(1.4, 0.12, 0.12), Themes._std(Color("120418")), Vector3(-s * 0.6, 5.0, 0))
		Kit.put(n, Themes._quad(Vector2(2.0, 2.0)), Kit.m("glow", {"col": Color("40e0ff") if k % 4 < 2 else Color("ff60c0"), "power": 1.0, "shape": 2, "beat_k": 0.8}), Vector3(-s * 1.2, 4.9, 0.1))
		n.set_meta("s", s)
		posts.append(n)
	Themes._motes(root, 120, {"col": Color("ff70c0"), "col2": Color("ffd060"), "size": 0.10, "power": 0.7, "drift": Vector3(0, 0.2, 2.4), "sway": 0.3})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in posts.size():
			var n: Node3D = posts[i]
			var u := fposmod(i / 14.0 + (time * 0.05 + World.heat_t * 0.06), 1.0)
			var z := lerpf(-58.0, 8.0, u)
			n.position = Vector3(float(n.get_meta("s")) * (8.6 + (1.0 - u) * 1.0), -4.2, z)
			n.visible = z < 3.0)
	out.dusk = Vector3(0.80, 0.74, 1.05)
	out.fear = Vector4(1.0, 0.42, 0.40, 0.45)
	out.pass = Kit.m("pass_retro")
	out.pass_well = true
	out.take = 6
	out.well = {"base": Color(0.020, 0.004, 0.045, 0.955), "line": Color("6a1a7a"), "style": 2, "line_w": 0.045}
	out.frame = {"base": Color("d8c8e8"), "glow": Color("ff50b0"), "metal": 0.9, "rough": 0.12, "lit": 0.5}
	out.frame_only = [[Vector3(0.34, 21.2, 0.9), Vector3(-5.22, 10.1, 0)], [Vector3(0.34, 21.2, 0.9), Vector3(5.22, 10.1, 0)], [Vector3(10.8, 0.34, 0.9), Vector3(0, -0.2, 0)]]
	out.vignette = 0.35


static func _desk(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("007878"))
	Kit.backdrop(root, "desk", {}, -12.0)
	out.pass = Kit.m("pass_desk")
	out.pass_well = true
	out.take = 7
	out.still = true
	out.ghost = 1.3
	out.well = {"base": Color(0.03, 0.03, 0.035, 0.98), "line": Color("505050"), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("a8a8a8"), "glow": Color("ffffff"), "metal": 0.0, "rough": 1.0, "lit": 0.02}
	out.frame_only = [[Vector3(0.42, 21.0, 0.6), Vector3(-5.23, 10.0, 0.2)], [Vector3(0.42, 21.0, 0.6), Vector3(5.23, 10.0, 0.2)], [Vector3(10.9, 0.42, 0.6), Vector3(0, -0.22, 0.2)], [Vector3(10.9, 0.9, 0.6), Vector3(0, 20.95, 0.0)]]
	out.vignette = 0.0


static func _toon(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("60b0f0"))
	Kit.backdrop(root, "toon", {}, -90.0)
	var T := func(c: String, s: String, ln := 0.30, sw := 0.0) -> ShaderMaterial: return Kit.m("tooned", {"col": Color(c), "shade": Color(s), "line": ln, "sway": sw})
	var grass: ShaderMaterial = T.call("62cc4a", "1f7a5a")
	var rock: ShaderMaterial = T.call("c8a878", "6a4a5a")
	var wood: ShaderMaterial = T.call("a86a3a", "5a2a3a")
	var leaf: ShaderMaterial = T.call("3ab85a", "0f6a5a")
	var red: ShaderMaterial = T.call("e8483a", "8a1a3a")
	var white: ShaderMaterial = T.call("fff8ea", "a8a0c8")
	for d: Array in [[-17, -6.5, -12, 11, 4.0, 8], [18, -6.5, -13, 12, 4.4, 8], [-31, -8, -34, 16, 8, 10], [33, -8, -38, 18, 9, 10], [3, -8.5, -52, 13, 6, 8]]:
		Kit.put(root, Kit.ball(1.0, 26), grass, Vector3(d[0], d[1] + 2.0, d[2]), Vector3.ZERO, Vector3(d[3], d[4], d[5]))
		Kit.put(root, Kit.cyl(0.97, 0.8, 1.0, 22), rock, Vector3(d[0], d[1] - 0.4, d[2]), Vector3.ZERO, Vector3(d[3], d[4] * 1.2, d[5]))
	var mills := []
	for d: Array in [[-17.0, 1.2, -12.0, 1.0], [19.0, 1.6, -14.0, 1.2], [-30.0, 2.4, -34.0, 1.5]]:
		var m := Kit.node(root, Vector3(d[0], d[1] - 1.5, d[2]))
		m.scale = Vector3.ONE * float(d[3])
		Kit.put(m, Kit.cyl(1.2, 1.8, 6.5, 14), white, Vector3(0, 3.2, 0))
		Kit.put(m, Kit.cyl(0.0, 1.7, 2.0, 14), red, Vector3(0, 7.4, 0))
		var hub := Kit.node(m, Vector3(0, 6.2, 1.7))
		Kit.put(hub, Kit.ball(0.4, 10), wood)
		for k in 4:
			var arm := Kit.node(hub)
			arm.rotation.z = k * PI / 2
			Kit.put(arm, Kit.box(0.16, 4.4, 0.12), wood, Vector3(0, 2.2, 0))
			Kit.put(arm, Kit.box(1.0, 3.2, 0.06), white, Vector3(0.55, 2.6, 0))
		mills.append(hub)
	for d: Array in [[-11.5, -2.6, -6.5, 1.0], [-22.5, -2.6, -10, 1.2], [12.2, -2.6, -7, 1.1], [24.5, -2.8, -12, 1.2], [14.8, -2.4, -10, 0.8]]:
		var tr := Kit.node(root, Vector3(d[0], d[1], d[2]))
		tr.scale = Vector3.ONE * float(d[3])
		Kit.put(tr, Kit.cyl(0.28, 0.45, 3.0, 8), wood, Vector3(0, 1.5, 0))
		for q: Array in [[0, 4.0, 1.7], [1.2, 3.3, 1.2], [-1.2, 3.4, 1.25], [0.2, 5.2, 1.1]]:
			Kit.put(tr, Kit.ball(q[2], 14), leaf, Vector3(q[0], q[1], 0))
	var gulls := []
	for k in 7:
		var g := Kit.node(root)
		for s in [-1, 1]:
			var w := Kit.put(g, Kit.box(1.1, 0.06, 0.4), white, Vector3(s * 0.5, 0, 0), Vector3(0, 0, s * 0.3))
			w.set_meta("s", s)
		gulls.append(g)
	var ship := Kit.node(root, Vector3(0, -3.6, -44))
	Kit.put(ship, Kit.ball(1.0, 14), wood, Vector3.ZERO, Vector3.ZERO, Vector3(3.2, 1.1, 1.2))
	Kit.put(ship, Kit.cyl(0.1, 0.12, 6, 6), wood, Vector3(0, 3, 0))
	Kit.put(ship, Kit.ball(1.0, 14), white, Vector3(0.5, 3.6, 0), Vector3.ZERO, Vector3(0.5, 2.0, 1.8))
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in mills.size():
			mills[i].rotation.z = -(time * 0.6 + World.heat_t * 0.9) - i
			mills[i].scale = Vector3.ONE * (1.0 + 0.04 * beat * heat)
		for i in gulls.size():
			var u := (time * 0.25 + World.heat_t * 0.12) + i * 0.9
			gulls[i].position = Vector3(cos(u) * (16 + i * 1.5), 14.0 + (i % 4) * 1.8 + sin(u * 3.0) * 0.6, -18.0 + sin(u) * 6.0)
			gulls[i].rotation.y = -u
			for w in gulls[i].get_children():
				w.rotation.z = float(w.get_meta("s")) * (0.2 + 0.5 * sin((time * 6.0 + World.heat_t * 3.0) + i))
		ship.position.x = sin(time * 0.12) * 22.0
		ship.rotation.z = sin(time * 1.1) * 0.06)
	out.pass = Kit.m("pass_toon")
	out.pass_well = true
	out.take = 5
	out.well = {"base": Color(0.03, 0.05, 0.14, 0.93), "line": Color("2a4a8a"), "style": 0, "line_w": 0.035}
	out.frame = {"base": Color("d89a50"), "glow": Color("ffe070"), "metal": 0.0, "rough": 1.0, "lit": 0.25}
	out.frame_parts = Kit.sides(5, 0.4, 4.9, Vector3(0.75, 0.6, 1.8), 5.28)
	out.vignette = 0.0


static func _squig(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("20a0a0"))
	Kit.backdrop(root, "squig", {}, -14.0)
	out.pass = Kit.m("pass_squig")
	out.pass_well = true
	out.take = 2
	out.still = true
	out.ghost = 1.3
	out.well = {"base": Color(0.06, 0.03, 0.14, 0.95), "line": Color("7a4ac0"), "style": 1, "line_w": 0.07}
	out.frame = {"base": Color("ffd83a"), "glow": Color("ff5aa8"), "metal": 0.0, "rough": 1.0, "lit": 0.12}
	out.frame_only = []
	for k in 21:                                                     # a wonky ladder of two colours
		for s in [-1, 1]:
			out.frame_only.append([Vector3(0.40 + 0.16 * (k % 2), 0.86, 0.8), Vector3(s * (5.25 + 0.06 * (k % 2)), 0.1 + k, 0)])
	out.frame_only.append([Vector3(11.2, 0.45, 0.8), Vector3(0, -0.28, 0)])
	out.vignette = 0.1
