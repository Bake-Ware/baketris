extends RefCounted
## STREET ART: what touches of a colour is one fat throw-up on a wall at night; a squid with a can in every arm, a word nobody knows; a clear is gone over with a can.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.sheet(8)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rounded(0.30, 0.26, 3)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("08060c"))
	Kit.backdrop(root, "street", {}, -9.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var k := 1.32
	var box := Kit.m("street_prop", {"kind": 0})
	box.render_priority = -5
	Themes._mesh(root, Themes._quad(Vector2(8.0, 5.0) * 0.86 * k), box, Vector3(14.4 * k, 10.5 + (2.1 - 10.5) * k, -7.8))
	var spray := Kit.m("street_prop", {"kind": 1, "col": Color("ff3a88")})
	spray.render_priority = 6
	var can := Themes._mesh(root, Themes._quad(Vector2(5.2, 5.2)), spray, Vector3(0, -50, 1.6))
	Act.shaken(root, out, BlockMesh.rounded(0.16, 0.15, 3), 160, [[Vector3(-13, 14, -5), Vector3(6, 6, 2)], [Vector3(13, 14, -5), Vector3(6, 6, 2)]], {"col": Color("ff2a78"), "col2": Color("18c8e8")}, -2.4, 3.4)
	Themes._motes(root, 60, {"col": Color("ffd8a0"), "col2": Color("9ab8ff"), "size": 0.05, "power": 0.5, "drift": Vector3(0.25, -0.15, 0.0), "sway": 0.4})
	var inks := [Color("ff3a88"), Color("18c8e8"), Color("ffc81e"), Color("94e428")]
	var st := {"n": 0, "was": 99.0, "boom": 99.0, "booms": 0}
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		if World.boom_t < st.boom:                       # (each blast's paint lands somewhere else, a smash's too)
			st.booms = (st.booms + 1) % 64
		st.boom = World.boom_t
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("boom_n", float(st.booms))
		back.set_shader_parameter("drive", World.drive)
		if World.clear_t < st.was:
			st.n += 1
			spray.set_shader_parameter("col", inks[st.n % 4])
		st.was = World.clear_t
		var f := World.clear_t / 0.46
		var on := f < 1.15 and World.clear_n > 0
		can.visible = on
		if on:
			can.position = Vector3(-6.0 + 12.6 * f + 1.2, World.clear_y + 0.2, 1.6)
			spray.set_shader_parameter("on_", smoothstep(1.15, 1.0, f)))
	out.frame_parts = Kit.sides(1, 10.0, 1.0, Vector3(0.30, 21.0, 0.6), 5.18)
	out.frame_only = [[Vector3(10.7, 0.30, 0.6), Vector3(0, -0.17, 0)]]
	out.no_shadow = true
	out.haze = Color("0c0a14")
	out.haze_k = 0.15
	out.grade = Vector4(0.06, 0.94, 0.34, 1.0)
	out.dusk = Vector3(0.95, 0.85, 1.0)
	out.well = {"base": Color(0.022, 0.020, 0.032, 0.95), "line": Color("3a3448"), "style": 1, "line_w": 0.03}
	out.frame = {"base": Color("2a2632"), "glow": Color("ff3a88"), "metal": 0.0, "rough": 0.8, "lit": 0.12}
	out.vignette = 0.28
