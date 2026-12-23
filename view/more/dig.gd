extends RefCounted
## DINO DIG: blocks of earth with a fossil in each; clears are brushed free, and what is found goes to the skeleton on the right, a bone for a row, till it stands. Then it dances in
## OVERDRIVE. A dog digs too.

const BONES := [  # what, middle, length, thickness, angle: from the feet up
	[6, Vector2(-0.25, 0.42), 1.5, 0.8, 0.0], [6, Vector2(1.85, 0.42), 1.5, 0.8, 0.0], [0, Vector2(0.55, 1.15), 1.6, 0.42, 1.05], [0, Vector2(2.35, 1.15), 1.6, 0.42, 1.2],
	[0, Vector2(0.55, 2.75), 2.4, 0.56, -1.1], [0, Vector2(2.25, 2.65), 2.3, 0.56, -1.25], [0, Vector2(0.55, 4.55), 2.6, 0.78, 1.1], [0, Vector2(1.75, 4.50), 2.6, 0.78, -1.35],
	[5, Vector2(1.30, 5.75), 2.4, 1.5, 0.0],
	[3, Vector2(1.95, 5.75), 0.8, 1.05, 0.3], [3, Vector2(2.50, 5.45), 0.75, 0.95, 0.4], [3, Vector2(3.00, 5.25), 0.7, 0.85, 0.2], [3, Vector2(3.45, 5.22), 0.65, 0.72, 0.0], [3, Vector2(3.85, 5.35), 0.6, 0.6, -0.4], [3, Vector2(4.18, 5.62), 0.5, 0.5, -0.8],
	[3, Vector2(1.10, 6.65), 0.9, 1.15, 0.9], [3, Vector2(0.80, 7.35), 0.9, 1.15, 1.0], [3, Vector2(0.45, 8.05), 0.9, 1.1, 1.0], [3, Vector2(0.05, 8.72), 0.85, 1.05, 0.9],
	[1, Vector2(0.10, 5.95), 1.5, 1.9, 0.0], [1, Vector2(-0.20, 6.60), 1.6, 2.0, 0.0], [1, Vector2(-0.50, 7.30), 1.55, 1.9, 0.0], [1, Vector2(-0.85, 7.95), 1.4, 1.6, 0.0],
	[0, Vector2(-1.05, 7.05), 1.2, 0.36, 0.95], [0, Vector2(-1.75, 6.60), 0.95, 0.30, -0.35], [6, Vector2(-2.35, 6.80), 0.6, 0.5, 0.2],
	[3, Vector2(-0.35, 9.35), 0.85, 1.0, 0.8], [3, Vector2(-0.75, 9.95), 0.8, 0.95, 0.7], [4, Vector2(-2.45, 9.85), 3.3, 0.9, 0.0], [2, Vector2(-2.35, 11.05), 3.9, 2.4, 0.0],
]

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.488, 0.07, 2, 4)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.rock(6, Vector3.ONE * 0.36, 0.7, 6)


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	Kit.flat(env, Color("c88850"))
	Kit.backdrop(root, "dig", {}, -11.0)
	var back := (root.get_child(root.get_child_count() - 1) as MeshInstance3D).material_override as ShaderMaterial
	var k := 1.41
	var put := func(m: ShaderMaterial, x: float, y: float, w: float, h: float, z: float, pr: int) -> void:
		m.render_priority = pr
		Themes._mesh(root, Themes._quad(Vector2(w, h) * k), m, Vector3(x * k, 10.5 + (y + h * 0.5 - 10.5) * k, z))
	var dog := Kit.m("dig_prop", {"kind": 0})
	put.call(dog, -14.3, -0.6, 7.6, 6.08, -10.0, -5)
	put.call(Kit.m("dig_prop", {"kind": 2}), -8.9, -0.9, 3.9, 2.6, -9.9, -5)
	# the skeleton
	var xfs := []
	var cus := []
	var s := 0.88 * k
	var at := Vector3(15.0 * k, 10.5 + (-0.4 - 10.5) * k, -10.0)
	for i in BONES.size():
		var b: Array = BONES[i]
		var basis_ := Basis(Vector3.BACK, b[4]) * Basis().scaled(Vector3(b[2] * s, b[3] * s, 1.0))
		xfs.append(Transform3D(basis_, at + Vector3(b[1].x * s, b[1].y * s, 0.01 * i)))
		cus.append(Color((i + 0.5) / 64.0, (b[0] + 0.5) / 7.0, fposmod(i * 0.618, 1.0), 0.0))
	var bones := Kit.m("dig_bone", {"foot": at})
	bones.render_priority = -4
	Themes._multi(root, Themes._quad(Vector2.ONE), bones, xfs, cus)
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-60, -30, -40), Vector3(120, 80, 60))
	var brush := Kit.m("dig_prop", {"kind": 1})
	brush.render_priority = 6
	var br := Themes._mesh(root, Themes._quad(Vector2(6.4, 4.57)), brush, Vector3(0, -50, 1.4))
	Act.shaken(root, out, BlockMesh.rock(5, Vector3.ONE * 0.34, 0.7, 5), 140, [[Vector3(-13, 13, -7), Vector3(7, 4, 2)], [Vector3(13, 13, -7), Vector3(7, 4, 2)]], {"col": Color("7a4422"), "col2": Color("d09858")}, -2.4, 3.6)
	Themes._motes(root, 70, {"col": Color("ffdca0"), "col2": Color("fff0d0"), "size": 0.06, "power": 0.5, "drift": Vector3(0.7, 0.05, 0.0), "sway": 0.4})
	var st := {"have": -1.0, "up": 0.0, "roar": 0.0, "was": 99.0}
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		var n := float(BONES.size())
		var to := minf(float(World.lines), n)
		if st.have < 0.0 or to < st.have - 0.5:          # come to in the middle of a game, or a new one
			st.have = to
		st.have = minf(to, st.have + World.dt * 2.4)
		bones.set_shader_parameter("have", st.have)
		bones.set_shader_parameter("alive", World.drive)
		st.roar = Act.ease_to(st.roar, 1.0 if World.boom_t < 1.8 or (World.drive > 0.5 and World.clear > 0.1) else 0.0, 6.0, 2.0)
		bones.set_shader_parameter("roar", st.roar)
		st.up = Act.ease_to(st.up, 1.0 if World.clear_t < 2.2 or World.boom_t < 4.0 or World.drive > 0.5 else 0.0, 4.0, 2.5)
		dog.set_shader_parameter("up", smoothstep(0.0, 1.0, st.up))
		back.set_shader_parameter("boom_t", World.boom_t)
		back.set_shader_parameter("drive", World.drive)
		var f := World.clear_t / 0.60
		br.visible = f < 1.2 and World.clear_n > 0
		if br.visible:
			br.position = Vector3(-6.4 + 13.4 * f + 0.2, World.clear_y + 0.35, 1.4)
			brush.set_shader_parameter("on_", smoothstep(1.2, 1.0, f)))
	out.frame_parts = Kit.sides(1, 10.0, 1.0, Vector3(0.42, 21.0, 0.8), 5.23)
	out.frame_only = [[Vector3(10.9, 0.42, 0.8), Vector3(0, -0.23, 0)]]
	out.no_shadow = true
	out.grade = Vector4(0.05, 0.98, 0.20, 1.0)
	out.haze = Color("c89058")
	out.haze_k = 0.0
	out.dusk = Vector3(1.0, 0.95, 0.88)
	out.well = {"base": Color(0.055, 0.034, 0.022, 0.96), "line": Color("6a4a2c"), "style": 1, "line_w": 0.03}
	out.frame = {"base": Color("8a5a30"), "glow": Color("ffc060"), "metal": 0.0, "rough": 0.9, "lit": 0.16}
	out.vignette = 0.18
