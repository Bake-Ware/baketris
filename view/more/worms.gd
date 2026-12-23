extends RefCounted
## EARTHWORMS: seven fat worms with a face each, in a cut through a garden: tunnels, roots, a mole with a lamp, a beetle; when it rains they all come out.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.sheet(14)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rock(9, Vector3.ONE * 0.36, 0.6, 5)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("140a06"))
	Kit.backdrop(root, "worms", {}, -10.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var k := 1.35                                             # (how much bigger things are there than at the well)
	var who := func(kind: int, x: float, y: float, s: float, p := {}) -> Array:
		var m := Kit.m("worms_who", {"kind": kind})
		for q: String in p:
			m.set_shader_parameter(q, p[q])
		m.render_priority = -5
		return [Themes._mesh(root, Themes._quad(Vector2(s, s) * k), m, Vector3(x * k, 10.5 + (y - 10.5) * k, -8.5)), m]
	for d: Array in [[-17.2, 19.3, 3.6, 0.0], [-13.6, 19.7, 2.7, 0.0], [17.0, 19.4, 3.4, 1.0], [13.4, 19.6, 3.0, 0.0], [-7.4, 19.8, 2.6, 1.0]]:
		who.call(2, d[0], d[1], d[2], {"seed_": d[3]})
	var mole: Array = who.call(0, -16.9, 7.2, 5.4)
	var mole2: Array = who.call(0, 17.3, 1.6, 4.6)
	var bug: Array = who.call(1, 16.0, 12.0, 2.1)
	Act.shaken(root, out, BlockMesh.rock(4, Vector3.ONE * 0.30, 0.6, 4), 120, [[Vector3(-14, 15, -6), Vector3(6, 6, 2)], [Vector3(14, 15, -6), Vector3(6, 6, 2)]], {"col": Color("4a2814"), "col2": Color("8a5a34")}, -2.4, 3.4)
	Themes._motes(root, 70, {"col": Color("c89060"), "col2": Color("ffd8a0"), "size": 0.06, "power": 0.4, "drift": Vector3(0.1, -0.6, 0.0), "sway": 0.4})
	var st := {"m": 0.0, "n": 0.0, "x": 0.0}
	out.tick.append(func(time: float, heat: float, _beat: float) -> void:
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("drive", World.drive)
		# the moles: now and then they look out by themselves; at a blast, and when it gets dangerous, both do
		var see := maxf(Act.blast(4.0) * 3.0, maxf(World.danger, World.drive))
		var a := maxf(see, smoothstep(0.35, 0.6, sin(time * 0.31 + World.heat_t * 0.1)))
		var b := maxf(see, smoothstep(0.55, 0.8, sin(time * 0.23 + 2.0 + World.heat_t * 0.12)))
		st.m = Act.ease_to(st.m, clampf(a, 0.0, 1.0), 2.2, 1.0)
		st.n = Act.ease_to(st.n, clampf(b, 0.0, 1.0), 2.0, 1.0)
		mole[1].set_shader_parameter("up", smoothstep(0.0, 1.0, st.m))
		mole2[1].set_shader_parameter("up", smoothstep(0.0, 1.0, st.n))
		# the beetle goes along the second tunnel, there and back
		st.x += World.dt * (0.7 + 0.3 * heat + 3.0 * World.clear)
		var w := pingpong(st.x, 12.0)
		var x := 9.5 + w
		var dir := 1.0 if fposmod(st.x, 24.0) < 12.0 else -1.0
		var y := 10.2 + 1.15 * sin(x * 0.26 + 2.3) + 0.45 * sin(x * 0.63 + 4.0) - 0.30
		(bug[0] as Node3D).position = Vector3(x * k, 10.5 + (y - 10.5) * k, -8.3)
		(bug[0] as Node3D).scale = Vector3(dir, 1, 1)
		bug[1].set_shader_parameter("walk", st.x))
	out.frame_parts = Kit.sides(1, 10.0, 1.0, Vector3(0.36, 21.0, 0.9), 5.20)
	out.frame_only = [[Vector3(10.8, 0.36, 0.9), Vector3(0, -0.20, 0)]]
	out.no_shadow = true
	out.haze = Color("180c06")
	out.haze_k = 0.20
	out.grade = Vector4(0.08, 0.88, 0.24, 1.0)
	out.dusk = Vector3(0.98, 0.84, 0.80)
	out.well = {"base": Color(0.030, 0.017, 0.012, 0.97), "line": Color("4a2c1a"), "style": 1, "line_w": 0.035}
	out.frame = {"base": Color("4a2a16"), "glow": Color("ff9a5a"), "metal": 0.0, "rough": 0.9, "lit": 0.10}
	out.vignette = 0.22
