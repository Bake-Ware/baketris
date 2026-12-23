extends RefCounted
## ANCIENT EGYPT: gold with coloured stone let into it, a sign to every place; a painted chamber by torchlight, a black dog on its shrine, a coffin that opens in OVERDRIVE.
## A clear runs through the signs on the walls.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.488, 0.05, 2, 1)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rock(7, Vector3.ONE * 0.36, 0.5, 6)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("120802"))
	Kit.backdrop(root, "egypt", {}, -10.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var k := 1.35
	var put := func(m: ShaderMaterial, x: float, y: float, w: float, h: float, z: float, pr: int) -> void:
		m.render_priority = pr
		Themes._mesh(root, Themes._quad(Vector2(w, h) * k), m, Vector3(x * k, 10.5 + (y + h * 0.5 - 10.5) * k, z))
	var t1 := Kit.m("egypt_prop", {"kind": 2, "seed_": 1.0})
	var t2 := Kit.m("egypt_prop", {"kind": 2, "seed_": 4.0})
	put.call(t1, -13.6, 8.6, 4.4, 7.04, -8.9, -6)
	put.call(t2, 18.2, 8.6, 4.4, 7.04, -8.9, -6)
	var box := Kit.m("egypt_prop", {"kind": 0})
	put.call(box, 14.2, -1.6, 10.4, 13.24, -8.6, -5)
	var dog := Kit.m("egypt_prop", {"kind": 1})
	put.call(dog, -14.0, -1.5, 9.2, 8.28, -8.6, -5)
	Act.shaken(root, out, BlockMesh.rock(5, Vector3.ONE * 0.30, 0.6, 5), 130, [[Vector3(-13, 20, -6), Vector3(7, 3, 2)], [Vector3(13, 20, -6), Vector3(7, 3, 2)]], {"col": Color("8a5a2c"), "col2": Color("d8a860")}, -2.4, 3.6)
	Themes._motes(root, 90, {"col": Color("ffc870"), "col2": Color("ffe8b0"), "size": 0.055, "power": 0.6, "drift": Vector3(0.10, -0.12, 0.0), "sway": 0.4})
	var st := {"open": 0.0, "lit": 0.0, "was": 99.0}
	out.tick.append(func(_time: float, heat: float, _beat: float) -> void:
		if World.clear_t < st.was:
			st.lit = 0.02
		st.was = World.clear_t
		if st.lit > 0.0:                                # down the walls in about a second, then out
			st.lit += World.dt * 1.15
			if st.lit > 1.7:
				st.lit = 0.0
		st.open = Act.ease_to(st.open, 1.0 if World.drive > 0.4 else 0.0, 1.1, 0.8)
		var o := smoothstep(0.0, 1.0, st.open)
		var fire := 0.80 + 0.14 * minf(heat, 2.0) + 0.7 * Act.blast(1.4) + 0.25 * World.land
		for m: ShaderMaterial in [back, t1, t2, dog]:
			m.set_shader_parameter("torch", fire)
		box.set_shader_parameter("open_", o)
		dog.set_shader_parameter("open_", World.drive)
		back.set_shader_parameter("lit", st.lit)
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("drive", World.drive))
	out.frame_parts = Kit.sides(1, 10.0, 1.0, Vector3(0.42, 21.0, 0.9), 5.23)
	out.frame_only = [[Vector3(10.9, 0.42, 0.9), Vector3(0, -0.23, 0)]]
	out.no_shadow = true
	out.haze = Color("201004")
	out.haze_k = 0.14
	out.grade = Vector4(0.05, 0.95, 0.28, 1.0)
	out.dusk = Vector3(1.05, 0.82, 0.66)
	out.well = {"base": Color(0.032, 0.018, 0.010, 0.96), "line": Color("6a4418"), "style": 1, "line_w": 0.03}
	out.frame = {"base": Color("a8741c"), "glow": Color("ffc040"), "metal": 0.5, "rough": 0.35, "lit": 0.14}
	out.vignette = 0.28
