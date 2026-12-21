extends RefCounted
## GLITCH, E-INK, CARDS, QUANTUM, CHAT.

static func block_mesh(t: int) -> ArrayMesh:
	match t:
		50: return BlockMesh.rounded(0.496, 0.01, 1)
		51: return BlockMesh.rounded(0.498, 0.006, 1)
		52: return BlockMesh.rounded(0.488, 0.075, 2)
		53: return BlockMesh.rounded(0.480, 0.02, 1)
	return BlockMesh.rounded(0.495, 0.16, 3)


static func chunk_mesh(t: int) -> Mesh:
	match t:
		50: return BlockMesh.box(Vector3(1.2, 0.35, 0.1))
		51: return BlockMesh.box(Vector3(0.6, 0.6, 0.6))
		52: return BlockMesh.box(Vector3(0.75, 1.0, 0.03))
		53: return Kit.ball(0.4, 8)
	return BlockMesh.rounded(0.5, 0.4, 2)


static func build(t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	match t:
		50: _glitch(root, env, out)
		51: _eink(root, env, out)
		52: _card(root, env, out)
		53: _quant(root, env, out)
		54: _chat(root, env, out)


static func _glitch(root: Node3D, env: Environment, out: Dictionary) -> void:
	var font: Texture2D = load("res://assets/font5x7.png")
	Kit.flat(env)
	Kit.backdrop(root, "glitch", {"font": font}, -14.0)
	Themes._motes(root, 120, {"col": Color("ff2a6a"), "col2": Color("20ffe0"), "size": 0.16, "power": 0.8, "drift": Vector3(0, 0, 0.0), "sway": 0.0, "square": true})
	out.block_params = {"font": font}
	out.pass = Kit.m("pass_glitch")
	out.pass_well = true
	out.take = 3
	out.still = true
	out.ghost = 1.2
	out.well = {"base": Color(0.008, 0.008, 0.014, 0.97), "line": Color("3a3a5a"), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("e0e0f0"), "glow": Color("ff2a6a"), "metal": 0.0, "rough": 1.0, "lit": 0.5}
	out.frame_only = []
	for k in 30:                                                     # it will not stay straight
		for s in [-1, 1]:
			var o := 0.0 if (k * 7 + s) % 5 else 0.22
			out.frame_only.append([Vector3(0.14 + 0.1 * ((k * 3) % 3), 0.72 if (k * 5) % 4 else 0.4, 0.5), Vector3(s * (5.16 + o), 0.1 + k * 0.72, 0.2)])
	out.frame_only.append([Vector3(10.5, 0.14, 0.5), Vector3(0, -0.14, 0.2)])
	out.vignette = 0.15


static func _eink(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color.WHITE)
	Kit.backdrop(root, "eink", {}, -14.0)
	out.pass = Kit.m("pass_eink")
	out.pass_well = true
	out.hist = 0.45
	out.take = 2
	out.still = true
	out.ghost = 1.5
	out.ghost_ink = Vector4(0.06, 0.06, 0.06, 0.9)
	out.well = {"base": Color(0.97, 0.97, 0.97, 0.99), "line": Color(-7.0, -7.0, -7.0), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("050505"), "glow": Color("050505"), "metal": 0.0, "rough": 1.0, "lit": 0.0}
	out.frame_only = [[Vector3(0.16, 21.0, 0.4), Vector3(-5.12, 10.0, 0.3)], [Vector3(0.16, 21.0, 0.4), Vector3(5.12, 10.0, 0.3)], [Vector3(10.4, 0.16, 0.4), Vector3(0, -0.12, 0.3)],
		[Vector3(0.05, 21.4, 0.4), Vector3(-5.32, 10.0, 0.3)], [Vector3(0.05, 21.4, 0.4), Vector3(5.32, 10.0, 0.3)], [Vector3(10.7, 0.05, 0.4), Vector3(0, -0.32, 0.3)]]
	out.vignette = 0.0


static func _card(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("06180e")
	env.ambient_light_color = Color("d8d0b8")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.glow_enabled = false
	Kit.backdrop(root, "card", {}, -12.0)
	Themes._sun(root, Color("fff0d0"), 1.1, Vector3(-52, 20, 0))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Themes._quad(Vector2(1.7, 2.4))
	mm.instance_count = 46
	var rng := RandomNumberGenerator.new()
	rng.seed = 52
	for i in 46:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Kit.m("cardback")
	mi.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 60, 80))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var cols := ["c8283a", "2858a8", "e8b030", "1a8a5a", "20202a"]
	var stacks := []
	for d: Array in [[-10.6, -1.2, 9], [-12.6, -2.4, 6], [-15.0, -1.6, 12], [-17.4, -2.8, 7], [10.8, -1.4, 8], [13.0, -2.2, 13], [15.6, -1.4, 5], [18.0, -2.6, 10]]:          # chips
		var n := Kit.node(root, Vector3(d[0], -2.2, d[1]))
		for k in int(d[2]):
			Kit.put(n, Kit.cyl(0.85, 0.85, 0.22, 22), Themes._std(Color(cols[(k / 3 + int(absf(d[0]))) % 5]), 0, 0.5), Vector3(rng.randf_range(-0.05, 0.05), k * 0.25, rng.randf_range(-0.05, 0.05)))
			Kit.put(n, Kit.cyl(0.88, 0.88, 0.07, 22), Themes._std(Color("f0ead8"), 0, 0.6), Vector3(0, k * 0.25, 0))
		stacks.append(n)
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in stacks.size():
			stacks[i].scale.y = 1.0 + 0.05 * heat * beat * (0.5 + 0.5 * sin(i * 2.0))
			stacks[i].rotation.y = sin(time * 0.6 + i) * 0.1 * heat)
	out.pass = Kit.m("pass_card")
	out.pass_well = true
	out.take = 7
	out.well = {"base": Color(0.020, 0.045, 0.032, 0.95), "line": Color("2c6a48"), "style": 0, "line_w": 0.025}
	out.frame = {"base": Color("5a2a16"), "glow": Color("ffc860"), "metal": 0.1, "rough": 0.35, "lit": 0.02}
	out.soft_frame = true
	out.vignette = 0.35


static func _quant(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("02030c")
	env.ambient_light_color = Color("80a0ff")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 0.85
	Kit.backdrop(root, "quant", {}, -20.0)
	Themes._motes(root, 260, {"col": Color("80c0ff"), "col2": Color("ff80d0"), "size": 0.08, "power": 1.0, "drift": Vector3(0, 0, 0), "sway": 2.4})
	var pairs := []
	for k in 6:                                                      # pairs that turn together, whatever is between them
		for s in [-1, 1]:
			var n := Kit.node(root, Vector3(s * (9.4 + (k % 3) * 3.6), 2.0 + k * 3.2, -5.0 - (k % 3) * 1.5))
			Kit.put(n, Kit.ball(0.34, 12), Kit.m("glow", {"col": Color("a0d8ff") if s < 0 else Color("ffa0e0"), "power": 1.0}))
			Kit.put(n, Kit.ring(0.9, 0.96, 40), Kit.m("glow", {"col": Color("4080ff") if s < 0 else Color("ff40b0"), "power": 0.8, "beat_k": 0.8}))
			Kit.put(n, Kit.ring(0.9, 0.94, 40), Kit.m("glow", {"col": Color("60a0ff") if s < 0 else Color("ff60c0"), "power": 0.5, "beat_k": 0.8}), Vector3.ZERO, Vector3(1.2, 0, 0.6))
			n.set_meta("k", [k, s])
			pairs.append(n)
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for n: Node3D in pairs:
			var m: Array = n.get_meta("k")
			var a := (time * 0.8 + World.heat_t * 0.4) + float(m[0]) * 1.4
			n.rotation = Vector3(a, a * 0.7, 0) if m[1] < 0 else Vector3(-a, a * 0.7, PI)
			n.scale = Vector3.ONE * (1.0 + 0.15 * sin(a * 2.0) + 0.1 * beat * heat))
	out.pass = Kit.m("pass_quant")
	out.pass_well = true
	out.take = 6
	out.well = {"base": Color(0.006, 0.010, 0.030, 0.93), "line": Color("2a4a9a"), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("101838"), "glow": Color("70b0ff"), "metal": 0.0, "rough": 0.4, "lit": 1.0}
	out.frame_only = []
	for k in 28:                                                     # dashes: only probably there
		for s in [-1, 1]:
			out.frame_only.append([Vector3(0.10, 0.46, 0.3), Vector3(s * (5.12 + 0.12 * (k % 2)), 0.1 + k * 0.76, 0.2)])
	for k in 14:
		out.frame_only.append([Vector3(0.46, 0.10, 0.3), Vector3((k - 6.5) * 0.76, -0.12 - 0.1 * (k % 2), 0.2)])
	out.vignette = 0.35


static func _chat(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("c8b8f0"))
	Kit.backdrop(root, "chat", {}, -12.0)
	out.pass = Kit.m("pass_chat")
	out.pass_well = true
	out.take = 0
	out.still = true
	out.soft_frame = true
	out.ghost = 1.2
	out.well = {"base": Color(0.085, 0.085, 0.15, 0.96), "line": Color("4a4a78"), "style": 1, "line_w": 0.06}
	out.frame = {"base": Color("f4f4fc"), "glow": Color("ff80b0"), "metal": 0.0, "rough": 0.5, "lit": 0.0}
	out.frame_only = [[Vector3(0.36, 21.2, 0.8), Vector3(-5.22, 10.1, 0)], [Vector3(0.36, 21.2, 0.8), Vector3(5.22, 10.1, 0)], [Vector3(10.8, 0.36, 0.8), Vector3(0, -0.22, 0)]]
	out.vignette = 0.0
