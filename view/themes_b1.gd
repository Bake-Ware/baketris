extends RefCounted
## The consoles: 8-BIT, 16-BIT, 32-BIT, 64-BIT, DOT LCD.

static func block_mesh(t: int) -> ArrayMesh:
	match t:
		20: return BlockMesh.rounded(0.495, 0.01, 1)
		21: return BlockMesh.profiled(0.485, 0.10, [[0.06, 0.03], [0.03, 0.02]])
		22: return BlockMesh.paneled(0.49, 0.07, 0.05, 0.05, 0.0, 0.13)
		23: return BlockMesh.rounded(0.49, 0.19, 4)
	return BlockMesh.rounded(0.5, 0.005, 1)


static func chunk_mesh(t: int) -> Mesh:
	match t:
		20: return BlockMesh.box(Vector3(1.0, 1.0, 0.4))
		21: return BlockMesh.gem(0.5, 0.2)
		22: return BlockMesh.rock(3, Vector3.ONE * 0.6, 0.6, 3)
		23: return BlockMesh.rounded(0.5, 0.35, 2)
	return BlockMesh.box(Vector3(0.8, 0.8, 0.8))


static func build(t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	match t:
		20: _bit8(root, env, out)
		21: _bit16(root, env, out)
		22: _bit32(root, env, out)
		23: _bit64(root, env, out)
		24: _lcd(root, env, out)


static func _bit8(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env)
	Kit.backdrop(root, "bit8")
	Themes._motes(root, 90, {"col": Color("ffffff"), "col2": Color("7080ff"), "size": 0.16, "power": 0.8, "drift": Vector3(-1.6, 0, 0), "sway": 0.0, "square": true})
	out.pass = Kit.m("pass_bit8")
	out.take = 1
	out.still = true
	out.ghost = 1.7
	out.well = {"base": Color(0.0, 0.0, 0.0, 0.96), "line": Color("3a2a7a"), "style": 1, "line_w": 0.09}
	out.frame = {"base": Color("c83a5a"), "glow": Color("ff5a7a"), "metal": 0.0, "rough": 1.0, "lit": 0.5}
	out.frame_only = Kit.sides(22, -0.4, 1.0, Vector3(0.6, 0.9, 1.0), 5.36)
	for k in 12:
		out.frame_only.append([Vector3(0.9, 0.6, 1.0), Vector3(k - 5.5, -0.36, 0)])
	out.vignette = 0.0


static func _bit16(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env)
	Kit.backdrop(root, "bit16")
	# gems turning in the air either side
	var gems := []
	var pal := Themes.palette(21)
	for k in 6:
		var g := Kit.put(root, BlockMesh.gem(0.8, 0.3), Kit.m("soft64", {"top": pal[k], "low": pal[k].darkened(0.35), "near_": 900.0, "far_": 1000.0, "tex": 0.0}), Vector3((-1 if k % 2 else 1) * (12.0 + (k / 2) * 2.6), 4.0 + (k / 2) * 5.0, -5.0 - k))
		gems.append(g)
	Themes._motes(root, 140, {"col": Color("ffd890"), "col2": Color("ff80b0"), "size": 0.12, "power": 0.9, "drift": Vector3(0.5, 0.7, 0), "sway": 0.6, "square": true})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in gems.size():
			gems[i].rotation.y = (time * 1.2 + World.heat_t * 0.8) + i
			gems[i].position.y = 4.0 + (i / 2) * 5.0 + sin(time * 1.4 + i * 1.7) * 0.5
			gems[i].scale = Vector3.ONE * (1.0 + 0.06 * beat * heat))
	out.pass = Kit.m("pass_bit16")
	out.take = 6
	out.still = true
	out.ghost = 1.4
	out.well = {"base": Color(0.035, 0.015, 0.09, 0.93), "line": Color("5a3a9a"), "style": 2, "line_w": 0.05}
	out.frame = {"base": Color("8a6a2a"), "glow": Color("ffc040"), "metal": 0.0, "rough": 0.5, "lit": 0.7}
	out.frame_parts = Kit.sides(6, 0.2, 4.0, Vector3(0.9, 0.5, 1.7), 5.3)
	out.vignette = 0.1


static func _bit32(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("1a1420"))
	Kit.backdrop(root, "bit32", {}, -60.0)
	var fog := Color("33213a")
	var stone := Kit.m("lowpoly", {"a": Color("8a7058"), "b": Color("4a3a34"), "fog_col": fog})
	var moss := Kit.m("lowpoly", {"a": Color("5a7a5a"), "b": Color("2a3a34"), "fog_col": fog})
	var lava := Kit.m("lowpoly", {"a": Color("ff8a2a"), "b": Color("c03010"), "fog_col": fog, "emis": 0.7})
	var rng := RandomNumberGenerator.new()
	rng.seed = 32
	Kit.put(root, BlockMesh.rock(4, Vector3(70, 3, 60), 0.3, 10), moss, Vector3(0, -5.0, -28))
	for k in 9:                                                    # a colonnade going off into the fog
		for s in [-1, 1]:
			var z := -3.0 - k * 6.5
			var x: float = s * (11.5 + k * 0.7)
			Kit.put(root, Kit.cyl(1.1, 1.4, 17, 6), stone, Vector3(x, 5.5, z), Vector3(0, rng.randf(), 0.02 * s))
			Kit.put(root, Kit.box(3.4, 1.2, 3.4), stone, Vector3(x, 14.4, z))
			Kit.put(root, Kit.box(3.6, 1.4, 3.6), stone, Vector3(x, -2.6, z))
			if k % 2 == 0:
				Kit.put(root, Kit.box(1.2, 1.2, 1.2), lava, Vector3(x, 16.0, z))
	for k in 5:
		Kit.put(root, Kit.box(25.0 + k * 3, 1.6, 2.4), stone, Vector3(0, 20.5, -16.0 - k * 13))
	var spin := []
	for k in 5:                                                    # shapes adrift
		var m := Kit.put(root, BlockMesh.rock(20 + k, Vector3.ONE * (1.2 + rng.randf()), 0.8, 3), lava if k % 2 else moss, Vector3((-1 if k % 2 else 1) * (8.0 + k * 1.6), 5 + k * 3.2, -11.0 - k * 2.0))
		spin.append(m)
	Themes._motes(root, 150, {"col": Color("ff9a4a"), "col2": Color("ffd080"), "size": 0.11, "power": 0.8, "drift": Vector3(0.2, 1.4, 0.3), "sway": 0.8, "square": true})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in spin.size():
			spin[i].rotation = Vector3(time * (0.3 + 0.1 * i), (time * 0.4 + World.heat_t * 0.4), 0.3 * i)
			spin[i].position.y = 5 + i * 3.2 + sin(time * 0.8 + i * 2.0) * (0.6 + 0.3 * heat) + beat * heat * 0.1)
	out.pass = Kit.m("pass_bit32")
	out.take = 1
	out.ghost = 1.3
	out.well = {"base": Color(0.03, 0.022, 0.035, 0.94), "line": Color("5a4a4a"), "style": 0, "line_w": 0.04}
	out.frame = {"base": Color("5a4838"), "glow": Color("ff7a2a"), "metal": 0.0, "rough": 1.0, "lit": 0.15}
	out.frame_parts = Kit.sides(5, 0.6, 4.9, Vector3(1.0, 1.1, 2.0), 5.3)
	out.vignette = 0.25


static func _bit64(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("a0d0ff"))
	env.ambient_light_energy = 0.9
	Kit.backdrop(root, "bit64", {}, -100.0)
	Themes._sun(root, Color("fff4e0"), 0.8, Vector3(-48, 28, 0), false)
	var grass := Kit.m("soft64", {"top": Color("6ae04a"), "low": Color("1f8a3a"), "check": 1.0, "tex": 0.35})
	var earth := Kit.m("soft64", {"top": Color("e0a050"), "low": Color("8a4a24"), "tex": 0.7})
	var leaf := Kit.m("soft64", {"top": Color("4ad05a"), "low": Color("187a3a"), "tex": 1.2})
	var red := Kit.m("soft64", {"top": Color("ff5a5a"), "low": Color("a81830"), "tex": 0.3})
	var sand := Kit.m("soft64", {"top": Color("fff0b0"), "low": Color("e0a860"), "tex": 0.5})
	for d: Array in [[0, -26, -30, 34, 20], [-34, -22, -46, 30, 24], [36, -24, -50, 34, 28], [-16, -19.5, -14, 18, 16], [20, -20, -16, 20, 17], [-58, -26, -70, 40, 40], [60, -24, -74, 40, 42], [6, -30, -80, 50, 44]]:
		Kit.put(root, Kit.ball(1.0, 28), grass, Vector3(d[0], d[1], d[2]), Vector3.ZERO, Vector3(d[3], d[4], d[3] * 0.7))
	for d: Array in [[-14.5, -1.2, -10, 1.3], [-19, 1.0, -17, 1.7], [15.5, -0.5, -11, 1.2], [21, 2.0, -19, 1.9], [-10, 0.0, -26, 1.5], [12, 0.5, -30, 1.6]]:            # round trees
		Kit.put(root, Kit.cyl(0.35, 0.5, 3.0, 8), earth, Vector3(d[0], d[1], d[2]), Vector3.ZERO, Vector3.ONE * d[3])
		Kit.put(root, Kit.ball(1.7, 14), leaf, Vector3(d[0], d[1] + 2.6 * d[3], d[2]), Vector3.ZERO, Vector3.ONE * d[3])
		Kit.put(root, Kit.ball(1.1, 12), leaf, Vector3(d[0], d[1] + 4.2 * d[3], d[2]), Vector3.ZERO, Vector3.ONE * d[3])
	var fl := []
	for d: Array in [[-13.5, 9.5, -8, 1.0], [14.0, 12.5, -9, 1.1], [-21, 15.5, -20, 1.6], [23, 7.5, -22, 1.5]]:                              # islands in the air
		var n := Kit.node(root, Vector3(d[0], d[1], d[2]))
		Kit.put(n, Kit.cyl(2.6, 2.6, 0.7, 18), grass, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * d[3])
		Kit.put(n, Kit.cyl(2.5, 0.5, 2.6, 18), earth, Vector3(0, -1.6 * d[3], 0), Vector3.ZERO, Vector3.ONE * d[3])
		Kit.put(n, Kit.ring(0.65, 1.0, 20), sand if fl.size() % 2 else red, Vector3(0, 1.9 * d[3], 0), Vector3(PI / 2, 0, 0), Vector3.ONE * d[3])
		fl.append(n)
	Themes._motes(root, 90, {"col": Color("ffffff"), "col2": Color("fff0a0"), "size": 0.22, "power": 0.35, "drift": Vector3(0.6, 0.4, 0), "sway": 1.2})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in fl.size():
			var n: Node3D = fl[i]
			n.position.y = [9.5, 12.5, 15.5, 7.5][i] + sin((time * 0.8 + World.heat_t * 0.3) + i * 1.9) * (0.5 + 0.35 * heat)
			n.rotation.y = time * 0.3
			(n.get_child(2) as Node3D).rotation.z = (time * 1.5 + World.heat_t * 1.5)
			n.scale = Vector3.ONE * (1.0 + 0.05 * beat * heat))
	out.pass = Kit.m("pass_bit64")
	out.take = 0
	out.soft_frame = true
	out.ghost = 1.2
	out.well = {"base": Color(0.02, 0.05, 0.16, 0.90), "line": Color("3a6ac0"), "style": 0, "line_w": 0.04}
	out.frame = {"base": Color("e0402a"), "glow": Color("ffb040"), "metal": 0.0, "rough": 0.5, "lit": 0.12}
	out.vignette = 0.05


static func _lcd(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color.WHITE)
	Kit.backdrop(root, "dotlcd")
	out.pass = Kit.m("pass_dotlcd")
	out.take = 2
	out.still = true
	out.ghost = 2.4
	out.ghost_ink = Vector4(0.02, 0.02, 0.02, 1.0)
	out.well = {"base": Color(1.0, 1.0, 1.0, 0.94), "line": Color(-7.0, -7.0, -7.0), "style": 1, "line_w": 0.07}
	out.frame = {"base": Color("0a0a0a"), "glow": Color("101010"), "metal": 0.0, "rough": 1.0, "lit": 0.0}
	out.frame_only = [[Vector3(0.34, 21.0, 1.0), Vector3(-5.2, 10.0, 0)], [Vector3(0.34, 21.0, 1.0), Vector3(5.2, 10.0, 0)], [Vector3(10.74, 0.34, 1.0), Vector3(0, -0.2, 0)],
		[Vector3(0.12, 21.4, 1.0), Vector3(-5.55, 10.0, 0)], [Vector3(0.12, 21.4, 1.0), Vector3(5.55, 10.0, 0)]]
	out.vignette = 0.12
