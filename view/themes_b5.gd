extends RefCounted
## OILS, FRACTAL, PLANCK, AMOEBA, JEWELS.

static func block_mesh(t: int) -> ArrayMesh:
	match t:
		40: return BlockMesh.rounded(0.492, 0.05, 2)
		41: return BlockMesh.rounded(0.492, 0.012, 1)
		42: return BlockMesh.rounded(0.485, 0.03, 1)
		43: return BlockMesh.rounded(0.495, 0.14, 3)
	return BlockMesh.profiled(0.488, 0.06, [[0.04, 0.03], [0.04, -0.02]])


static func chunk_mesh(t: int) -> Mesh:
	match t:
		40: return BlockMesh.rock(7, Vector3(0.7, 0.25, 0.4), 0.8, 4)
		41: return BlockMesh.gem(0.45, 0.1)
		42: return Kit.ring(0.35, 0.5, 10)
		43: return Kit.ball(0.5, 10)
	return BlockMesh.gem(0.42, 0.35)


static func build(t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	match t:
		40: _oils(root, env, out)
		41: _fractal(root, env, out)
		42: _planck(root, env, out)
		43: _amoeba(root, env, out)
		44: _jewel(root, env, out)


static func _oils(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("203060"))
	Kit.backdrop(root, "oils", {}, -20.0)
	out.pass = Kit.m("pass_oils")
	out.pass_well = true
	out.take = 5
	out.still = true
	out.well = {"base": Color(0.035, 0.030, 0.075, 0.95), "line": Color("3a3a6a"), "style": 2, "line_w": 0.035}
	out.frame = {"base": Color("a8783a"), "glow": Color("ffd070"), "metal": 0.2, "rough": 0.6, "lit": 0.18}          # a gilt frame
	out.frame_only = [[Vector3(0.50, 21.4, 1.0), Vector3(-5.3, 10.2, 0)], [Vector3(0.50, 21.4, 1.0), Vector3(5.3, 10.2, 0)], [Vector3(11.1, 0.5, 1.0), Vector3(0, -0.3, 0)],
		[Vector3(0.18, 21.8, 1.5), Vector3(-5.60, 10.2, 0)], [Vector3(0.18, 21.8, 1.5), Vector3(5.60, 10.2, 0)], [Vector3(11.4, 0.18, 1.5), Vector3(0, -0.6, 0)]]
	out.vignette = 0.2


static func _fractal(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("080414"))
	Kit.backdrop(root, "fractal", {}, -24.0)
	out.pass = Kit.m("pass_fractal")
	out.pass_well = true
	out.take = 1
	out.still = true
	out.well = {"base": Color(0.006, 0.004, 0.018, 0.95), "line": Color("3a2a7a"), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("2a1a5a"), "glow": Color("8a60ff"), "metal": 0.0, "rough": 1.0, "lit": 0.7}
	var fp := []
	for s in [-1, 1]:                                              # thirds of thirds of thirds
		fp.append([Vector3(0.18, 21.2, 0.8), Vector3(s * 5.15, 10.1, 0)])
		for k in 3:
			fp.append([Vector3(0.18, 5.0, 0.6), Vector3(s * 5.36, 3.0 + k * 7.0, 0)])
			for j in 3:
				fp.append([Vector3(0.14, 1.2, 0.5), Vector3(s * 5.54, 1.3 + k * 7.0 + j * 1.7, 0)])
	fp.append([Vector3(10.5, 0.2, 0.8), Vector3(0, -0.12, 0)])
	out.frame_only = fp
	out.vignette = 0.3


static func _planck(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("04020c")
	env.ambient_light_color = Color("8070b0")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 0.85
	Kit.backdrop(root, "planck", {}, -30.0)
	var loops := []
	var cols := [Color("ffc860"), Color("ff7ab0"), Color("80c8ff"), Color("c890ff"), Color("80ffc0")]
	for k in 12:
		var s := -1 if k % 2 else 1
		var r := 1.2 + (k % 4) * 0.7
		var tm := Kit.ring(r, r + 0.10, 72)
		tm.ring_segments = 5
		var n := Kit.put(root, tm, Kit.m("string", {"col": cols[k % 5], "id": float(k), "power": 0.75 - 0.03 * k}), Vector3(s * (9.5 + (k / 2) * 1.9), 2.0 + fposmod(k * 5.3, 17.0), -4.0 - (k / 3) * 2.5))
		n.custom_aabb = AABB(Vector3.ONE * -5, Vector3.ONE * 10)
		loops.append(n)
	Themes._motes(root, 240, {"col": Color("ffd890"), "col2": Color("c090ff"), "size": 0.07, "power": 0.9, "drift": Vector3(0, 0, 0.6), "sway": 1.6})
	out.tick.append(func(time: float, heat: float, _beat: float) -> void:
		for i in loops.size():
			loops[i].rotation = Vector3((time + World.heat_t * 0.4) * (0.21 + 0.03 * i) + i, time * 0.17 + i * 2.0, time * (0.13 + 0.02 * i)))
	out.pass = Kit.m("pass_planck")
	out.pass_well = true
	out.take = 0
	out.well = {"base": Color(0.010, 0.006, 0.024, 0.92), "line": Color("4a3080"), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("1a1030"), "glow": Color("ffb850"), "metal": 0.2, "rough": 0.4, "lit": 1.1}
	out.frame_only = [[Vector3(0.10, 21.0, 0.10), Vector3(-5.12, 10.1, 0.4)], [Vector3(0.10, 21.0, 0.10), Vector3(5.12, 10.1, 0.4)], [Vector3(10.34, 0.10, 0.10), Vector3(0, -0.1, 0.4)],
		[Vector3(0.06, 21.0, 0.06), Vector3(-5.30, 10.1, -0.2)], [Vector3(0.06, 21.0, 0.06), Vector3(5.30, 10.1, -0.2)]]
	out.vignette = 0.35


static func _amoeba(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("c8d0b0"))
	Kit.backdrop(root, "amoeba", {}, -10.0)
	out.pass = Kit.m("pass_amoeba")
	out.pass_well = true
	out.take = 0
	out.still = true
	out.soft_frame = true
	out.ghost = 1.2
	out.ghost_ink = Vector4(0.02, 0.10, 0.08, 0.8)
	out.well = {"base": Color(0.72, 0.80, 0.70, 0.94), "line": Color(-1.6, -1.2, -1.4), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("3a6a5a"), "glow": Color("80e0b0"), "metal": 0.0, "rough": 0.6, "lit": 0.12}
	out.frame_only = Kit.sides(15, 0.3, 1.42, Vector3(0.5, 1.36, 0.8), 5.3)
	for k in 8:
		out.frame_only.append([Vector3(1.36, 0.5, 0.8), Vector3((k - 3.5) * 1.42, -0.3, 0)])
	out.vignette = 0.05


static func _jewel(root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("18020e"))
	Kit.backdrop(root, "jewel", {}, -10.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var xfs := []
	var cus := []
	for s in [-1, 1]:                                               # gold in heaps
		for k in 190:
			var u := rng.randf()
			var x: float = s * (6.6 + u * u * 15.0)
			var hgt := maxf(0.0, 4.2 - absf(absf(x) - 14.5) * 0.45) * rng.randf()
			xfs.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.8, 0.8), rng.randf() * TAU, rng.randf_range(-0.8, 0.8))), Vector3(x, -2.6 + hgt, -4.5 + rng.randf() * 2.5 - hgt * 0.4)))
			cus.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	Themes._multi(root, Kit.cyl(0.46, 0.46, 0.10, 16), Kit.m("coin"), xfs, cus)
	var pal := Themes.palette(44)
	var stones := []
	for k in 9:
		var s := -1 if k % 2 else 1
		stones.append(Kit.put(root, BlockMesh.gem(0.55 + 0.35 * rng.randf(), 0.35), Kit.m("soft64", {"top": pal[k % 7].lightened(0.4), "low": pal[k % 7].darkened(0.5), "near_": 900.0, "far_": 1000.0, "tex": 0.0}),
			Vector3(s * (9.0 + (k / 2) * 2.3), -1.0 + rng.randf() * 1.8, -2.6 - rng.randf()), Vector3(rng.randf() * 3, rng.randf() * 3, 0)))
	Themes._motes(root, 160, {"col": Color("ffe8b0"), "col2": Color("ffb0d8"), "size": 0.07, "power": 0.9, "drift": Vector3(0.05, 0.2, 0), "sway": 0.8})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for i in stones.size():
			stones[i].rotation.y = (time * 0.25 + World.heat_t * 0.2) + i
			stones[i].scale = Vector3.ONE * (1.0 + 0.05 * beat * heat))
	out.pass = Kit.m("pass_jewel")
	out.pass_well = true
	out.take = 7
	out.well = {"base": Color(0.020, 0.004, 0.018, 0.95), "line": Color("5a1838"), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("d8a040"), "glow": Color("ffd880"), "metal": 0.2, "rough": 0.3, "lit": 0.25}
	out.frame_parts = Kit.sides(11, 0.2, 2.0, Vector3(0.62, 0.62, 1.9), 5.28)
	out.vignette = 0.4
