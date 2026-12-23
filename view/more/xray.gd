extends RefCounted
## X-RAY: films before the light. Bones that fit together; a chest that breathes and a cat, both with something inside that does not belong there.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.492, 0.03, 1, 3)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rounded(0.34, 0.10, 2)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("02060a"))
	Kit.backdrop(root, "xray", {}, -11.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	Themes._motes(root, 60, {"col": Color("90d8ff"), "col2": Color("e0f8ff"), "size": 0.045, "power": 0.6, "drift": Vector3(0.15, 0.12, 0.0), "sway": 0.4})
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("clear_t", World.clear_t)
		back.set_shader_parameter("drive", World.drive)
		back.set_shader_parameter("energy", World.energy))
	out.frame_parts = Kit.sides(1, 10.0, 1.0, Vector3(0.24, 21.0, 0.7), 5.16)
	out.frame_only = [[Vector3(10.6, 0.24, 0.7), Vector3(0, -0.15, 0)]]
	out.no_shadow = true
	out.grade = Vector4(0.0, 1.0, 0.25, 1.0)
	out.haze = Color("02060a")
	out.haze_k = 0.06
	out.dusk = Vector3(0.95, 0.88, 1.0)
	out.well = {"base": Color(0.004, 0.012, 0.022, 0.96), "line": Color("16405a"), "style": 1, "line_w": 0.03}
	out.frame = {"base": Color("28343c"), "glow": Color("a0e8ff"), "metal": 0.6, "rough": 0.4, "lit": 0.35}
	out.vignette = 0.28
