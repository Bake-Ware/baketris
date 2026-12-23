extends RefCounted
## CAMPFIRE: firewood, each of the seven another tree; a clearing by a lake under a big sky, a fire that grows with the energy, a fox, somebody long-eared in the tent. A clear burns.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.488, 0.02, 1, 9)


static func chunk_mesh(_t: int) -> Mesh:
	return Kit.cyl(0.24, 0.24, 0.7, 12)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("04060e"))
	Kit.backdrop(root, "camp", {}, -11.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var k := 1.41
	var put := func(m: ShaderMaterial, x: float, y: float, w: float, h: float, z: float, pr: int) -> MeshInstance3D:
		m.render_priority = pr
		return Themes._mesh(root, Themes._quad(Vector2(w, h) * k), m, Vector3(x * k, 10.5 + (y + h * 0.5 - 10.5) * k, z))
	var fire := Kit.m("camp_fire", {"kind": 0})
	put.call(fire, -14.6, -1.2, 9.0, 15.0, -10.0, -6)
	var fox := Kit.m("camp_fire", {"kind": 2})
	put.call(fox, -8.9, -0.9, 5.4, 3.24, -9.9, -5)
	var row := Kit.m("camp_fire", {"kind": 1})
	row.render_priority = 5
	var flames := Themes._mesh(root, Themes._quad(Vector2(11.0, 6.0)), row, Vector3(0, -50, 0.9))
	Themes._motes(root, 46, {"col": Color("d8ff70"), "col2": Color("fff0a0"), "size": 0.13, "power": 0.8, "drift": Vector3(0.10, 0.06, 0.0), "sway": 1.3, "centre": Vector3(0, 5, -5)})
	Act.weather(root, out, 170, {"col": Color("ff9a30"), "col2": Color("ff4a10"), "size": 0.085, "power": 1.5, "drift": Vector3(0.7, 3.6, 0.0), "sway": 0.8}, func() -> float: return clampf(0.12 + 0.75 * World.energy + 0.5 * World.drive + Act.blast(3.0), 0.0, 1.0))
	Act.shaken(root, out, Kit.cyl(0.10, 0.02, 0.5, 6), 110, [[Vector3(-14, 14, -7), Vector3(6, 6, 2)], [Vector3(14, 14, -7), Vector3(6, 6, 2)]], {"col": Color("1c3a20"), "col2": Color("5a3a1c")}, -2.4, 3.4)
	var st := {"tall": 1.0, "wake": 0.0}
	out.tick.append(func(_time: float, heat: float, beat: float) -> void:
		st.tall = lerpf(st.tall, 0.45 + 0.62 * minf(heat, 2.0) + 1.1 * World.drive, 1.0 - exp(-World.dt * 2.0))
		var t: float = st.tall + 0.9 * Act.blast(1.6) + 0.35 * World.clear + 0.06 * beat
		fire.set_shader_parameter("tall", t)
		back.set_shader_parameter("fire", 0.55 + 0.45 * t + 0.05 * sin(_time * 9.0))
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("drive", World.drive)
		st.wake = Act.ease_to(st.wake, 1.0 if World.boom_t < 5.0 or World.danger > 0.3 or World.drive > 0.5 or (World.clear_t < 2.5 and World.clear_n > 1) else 0.0, 3.0, 0.6)
		fox.set_shader_parameter("wake", st.wake)
		var f := World.clear_t / 0.95
		flames.visible = f < 1.0 and World.clear_n > 0
		if flames.visible:
			flames.position = Vector3(0, World.clear_y - 0.5 * World.clear_n + 3.0, 0.9)
			row.set_shader_parameter("on_", smoothstep(0.0, 0.22, f) * (1.0 - smoothstep(0.35, 1.0, f)) * (0.7 + 0.12 * World.clear_n)))
	out.frame_parts = Kit.sides(1, 10.0, 1.0, Vector3(0.44, 21.0, 0.7), 5.24)
	out.frame_only = [[Vector3(10.9, 0.44, 0.7), Vector3(0, -0.24, 0)]]
	out.no_shadow = true
	out.haze = Color("0a0a14")
	out.haze_k = 0.12
	out.grade = Vector4(0.05, 0.95, 0.28, 1.0)
	out.dusk = Vector3(1.0, 0.84, 0.72)
	out.well = {"base": Color(0.018, 0.013, 0.018, 0.95), "line": Color("3a2a24"), "style": 1, "line_w": 0.03}
	out.frame = {"base": Color("3a2214"), "glow": Color("ff8a30"), "metal": 0.0, "rough": 0.9, "lit": 0.12}
	out.vignette = 0.25
