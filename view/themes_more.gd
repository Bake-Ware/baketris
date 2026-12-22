class_name ThemesMore
extends RefCounted
## The other seven themes: ABYSS, PAPER, CLOCKWORK, CIRCUIT, TEMPLE, BAKERY, COSMOS.

const ABYSS := 6
const PAPER := 7
const CLOCKWORK := 8
const CIRCUIT := 9
const TEMPLE := 10
const BAKERY := 11
const COSMOS := 12


static func block_mesh(t: int) -> ArrayMesh:
	match t:
		ABYSS:                                                      # a coral shell with a glowing bell on each side
			var parts := [[BlockMesh.rounded(0.47, 0.13, 2), Transform3D(), Color(0, 0, 0)]]
			var dome := BlockMesh.cap(0.33, 14, 4)
			for f: Array in BlockMesh.AX:
				var b := Basis(f[0] * 1.0, f[1] * 1.0, f[2] * 0.55)
				parts.append([dome, Transform3D(b, f[2] * 0.36), Color(1, 0, 0)])
			return BlockMesh.merge(parts)
		PAPER:
			return BlockMesh.origami(0.475)
		CLOCKWORK:                                                  # an enamelled brass case, a wheel on its faces
			var parts := [[BlockMesh.profiled(0.485, 0.055, [[0.085, 0.0], [0.02, -0.045]]), Transform3D(), Color(0, 0, 0)]]
			var g := BlockMesh.gear(0.22, 8, 0.06, 0.07, true)
			for f: Array in BlockMesh.AX:
				parts.append([g, Transform3D(Basis(f[0], f[1], f[2]), f[2] * 0.465), Color(1, 0, 0)])
			return BlockMesh.merge(parts)
		CIRCUIT:                                                    # a chip and its legs
			var parts := [[BlockMesh.profiled(0.43, 0.05, [[0.03, 0.0], [0.015, -0.02]]), Transform3D(), Color(0, 0, 0)]]
			var leg := BlockMesh.box(Vector3.ONE)
			for k in 3:
				var o := -0.26 + k * 0.26
				for s in [-1, 1]:
					parts.append([leg, Transform3D(Basis().scaled(Vector3(0.08, 0.10, 0.62)), Vector3(s * 0.452, o, 0)), Color(1, 0, 0)])
					parts.append([leg, Transform3D(Basis().scaled(Vector3(0.10, 0.08, 0.62)), Vector3(o, s * 0.452, 0)), Color(1, 0, 0)])
			return BlockMesh.merge(parts)
		TEMPLE:                                                     # carved: two steps in
			return BlockMesh.profiled(0.485, 0.035, [[0.10, 0.0], [0.012, -0.045], [0.07, -0.045], [0.012, -0.085]])
		BAKERY:
			return BlockMesh.rounded(0.486, 0.115, 3)
	return BlockMesh.rounded(0.482, 0.075, 2)


static func build(t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	match t:
		ABYSS: _abyss(root, env, out)
		PAPER: _paper(root, env, out)
		CLOCKWORK: _clockwork(root, env, out)
		CIRCUIT: _circuit(root, env, out)
		TEMPLE: _temple(root, env, out)
		BAKERY: _bakery(root, env, out)
		COSMOS: _cosmos(root, env, out)


static func _m(s: String, p := {}) -> ShaderMaterial:
	return Themes.shader_mat(s, p)


## Something for metal to mirror, with the background still a plain colour.
static func _reflect(env: Environment, top: Color, mid: Color, low: Color) -> void:
	var sky := Sky.new()
	sky.sky_material = _m("sky_flat", {"top": top, "mid": mid, "low": low})
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY


static func _abyss(root: Node3D, env: Environment, out: Dictionary) -> void:
	Themes._sky(env, "sky_abyss", {}, 0.55)
	env.glow_intensity = 0.75
	env.fog_enabled = true
	env.fog_light_color = Color("04303a")
	env.fog_density = 0.014
	env.fog_sky_affect = 0.0
	Themes._sun(root, Color("e4f6f0"), 1.05, Vector3(-62, 18, 0))
	var glow := Themes._omni(root, Color("2fe0d0"), 2.0, Vector3(0, 6, 6), 20.0)
	Themes._mesh(root, Themes._quad(Vector2(110, 70)), _m("bg_seabed"), Vector3(0, -2.0, -22), Vector3(-PI / 2, 0, 0))
	var rock := Themes._std(Color("0c2226"), 0.0, 0.95)
	for d: Array in [[-14, -6, 4.2, 3.0], [15, -7, 4.8, 3.6], [-21, -12, 6, 6], [22, -13, 6.5, 7], [-11, -13, 3, 2.4], [11.5, -14, 3, 2.2], [0, -1.0, 8.6, 1.3]]:
		Themes._mesh(root, BlockMesh.rock(int(d[0] * 3) + 70, Vector3(d[2], d[3], d[2] * 0.7), 0.6, 9), rock, Vector3(d[0], -2.4, d[1]))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var xfs := []
	for k in 60:
		var s := -1 if k % 2 else 1
		var h := 7.0 + rng.randf() * 11.0
		xfs.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(0.9 + rng.randf(), h, 1)), Vector3(s * (9.8 + rng.randf() * 14), -2.2 + h * 0.5, -2.0 - rng.randf() * 18)))
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 1)
	q.subdivide_depth = 14
	Themes._multi(root, q, _m("kelp"), xfs)
	var corals := []
	for k in 16:
		var sp := SphereMesh.new()
		sp.radius = 0.35 + rng.randf() * 0.7
		sp.height = sp.radius * 1.5
		sp.radial_segments = 14
		sp.rings = 7
		var c := Color.from_hsv(0.82 + rng.randf() * 0.25, 0.75, 0.55) if k % 3 else Color("2a8a80")
		Themes._mesh(root, sp, Themes._std(c, 0, 0.7, c, 0.25), Vector3((-1 if k % 2 else 1) * (8.2 + rng.randf() * 7), -1.7 + rng.randf() * 0.8, -1.5 - rng.randf() * 5))
	var jellies := []
	for k in 6:
		var j := Node3D.new()
		root.add_child(j)
		var c2 := Color.from_hsv([0.5, 0.86, 0.6, 0.45, 0.92, 0.55][k], 0.6, 1.0)
		var dome := SphereMesh.new()
		dome.is_hemisphere = true
		dome.radius = 1.0
		dome.height = 0.95
		dome.radial_segments = 20
		dome.rings = 8
		Themes._mesh(j, dome, _m("jelly", {"col": c2}))
		var tq := QuadMesh.new()
		tq.size = Vector2(0.4, 3.2)
		tq.subdivide_depth = 10
		for a in 4:
			Themes._mesh(j, tq, _m("jelly", {"col": c2, "tail": 1.0}), Vector3(cos(a * 1.57) * 0.45, -1.6, sin(a * 1.57) * 0.45), Vector3(0, a * 0.8, 0))
		j.position = Vector3([-11.5, 12.5, -16, 17, -9.5, 10.5][k], [13, 6, 4, 15, 19, 18.5][k], [-5, -6, -10, -11, -14, -15][k])
		j.scale = Vector3.ONE * [1.1, 1.3, 1.8, 1.6, 1.3, 1.2][k]
		j.set_meta("p", j.position)
		jellies.append(j)
	Themes._motes(root, 260, {"col": Color("a8fff4"), "col2": Color("4fc8d8"), "size": 0.10, "power": 0.5, "drift": Vector3(0.05, 1.0, 0.0), "sway": 0.5})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		glow.light_energy = 1.6 + 0.7 * heat + 0.5 * beat * heat
		glow.light_color = Color("2fe0d0").lerp(Color("ff4fc0"), heat / 4.0)
		var i := 0
		for j: Node3D in jellies:
			var p: Vector3 = j.get_meta("p")
			j.position = p + Vector3(sin(time * 0.3 + i) * 1.0, sin((time * 0.55 + World.heat_t * 0.15) + i * 2.0) * (1.2 + heat * 0.4), 0)
			j.rotation.z = sin(time * 0.4 + i) * 0.2
			i += 1)
	out.well = {"base": Color(0.002, 0.026, 0.034, 0.86), "line": Color("12586a"), "style": 1, "line_w": 0.05}
	out.frame = {"base": Color("16383a"), "glow": Color("2fffd8"), "metal": 0.1, "rough": 0.7, "lit": 0.30}
	out.vignette = 0.35


static func _paper(root: Node3D, env: Environment, out: Dictionary) -> void:
	Themes._sky(env, "sky_paper", {}, 0.55)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.12
	env.glow_hdr_threshold = 1.2
	var sun := Themes._sun(root, Color("fff2dc"), 0.85, Vector3(-44, 30, 0))
	var hills := []
	var cols := ["b8c4b4", "94aca4", "6f9490", "4f7c80", "38646e"]
	for k in 5:
		var z := -34.0 + k * 6.5
		var w := 108.0 - k * 14
		var h := 25.0 - k * 2.6
		var m := Themes._mesh(root, Themes._quad(Vector2(w, h)), _m("paper_hill", {"col": Color(cols[k]), "seed_": 3.1 * k + 1.0, "amp": 0.55 - 0.03 * k, "freq": 2.0 + k * 0.4}), Vector3(0, 0.6 + (4 - k) * 1.4 - k * 0.6, z))
		m.set_meta("y", m.position.y)
		hills.append(m)
	Themes._mesh(root, Themes._quad(Vector2(120, 34)), Themes._std(Color("c9b48c"), 0, 1.0), Vector3(0, -2.0, -2), Vector3(-PI / 2, 0, 0))
	# cut-out clouds on threads, and folded birds
	var clouds := []
	for k in 6:
		var n := Node3D.new()
		n.position = Vector3([-13, 12.5, -20, 21, -8.5, 16][k], [18.5, 20, 14, 15.5, 22.4, 11.5][k], [-5, -6, -13, -14, -16, -4][k])
		root.add_child(n)
		for d: Array in [[0, 0, 1.0], [1.05, -0.15, 0.75], [-1.1, -0.2, 0.7], [0.45, 0.35, 0.7]]:
			var cy := CylinderMesh.new()
			cy.top_radius = d[2]
			cy.bottom_radius = d[2]
			cy.height = 0.07
			cy.radial_segments = 22
			Themes._mesh(n, cy, Themes._std(Color("f4ead6"), 0, 1.0), Vector3(d[0], d[1], 0.02 * d[2]), Vector3(PI / 2, 0, 0))
		Themes._mesh(n, BlockMesh.box(Vector3(0.03, 12, 0.03)), Themes._std(Color("7a6a58"), 0, 1.0), Vector3(0, 6.5, 0))
		n.set_meta("x", n.position.x)
		clouds.append(n)
	var birds := []
	for k in 7:
		var b := Node3D.new()
		root.add_child(b)
		var c := Themes.palette(7)[k]
		var body := PrismMesh.new()
		body.size = Vector3(0.5, 1.2, 0.35)
		Themes._mesh(b, body, Themes._std(c, 0, 1.0), Vector3.ZERO, Vector3(0, 0, -1.3))
		for s in [-1, 1]:
			var wing := PrismMesh.new()
			wing.size = Vector3(0.9, 1.5, 0.04)
			var w2 := Themes._mesh(b, wing, Themes._std(c.lightened(0.25), 0, 1.0), Vector3(0, 0.1, s * 0.6), Vector3(s * 1.2, 0, 0))
			w2.set_meta("s", s)
		b.set_meta("k", k)
		birds.append(b)
	Themes._motes(root, 110, {"col": Color("f0a0a0"), "col2": Color("f4e0c0"), "size": 0.16, "power": 0.35, "drift": Vector3(0.8, -0.7, 0.1), "sway": 1.0, "square": true})
	out.fear = Vector4(1.0, 0.72, 0.48, 0.35)                                               # (it burns instead: pass_paper)
	out.dusk = Vector3(1.0, 0.72, 0.62)
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		sun.light_color = Color("fff2dc").lerp(Color("ffc49a"), heat / 3.5)
		for i in hills.size():                                                              # a book that pops up: a blast claps it shut, and it stands up again
			var t: float = World.boom_t - 0.04 * i
			var fold := 0.0
			if t < 3.0:
				fold = 1.45 * smoothstep(0.0, 0.16, t) if t < 0.5 else 1.45 * exp(-(t - 0.5) * 2.6) * cos((t - 0.5) * 7.0)
			hills[i].rotation.x = -fold
			var half := (hills[i].mesh as QuadMesh).size.y * 0.5
			hills[i].position.y = float(hills[i].get_meta("y")) + beat * heat * 0.06 * (i - 2) - half * (1.0 - cos(fold))
			hills[i].position.z = -34.0 + i * 6.5 - half * sin(fold)
		for i in clouds.size():
			clouds[i].position.x = float(clouds[i].get_meta("x")) + sin(time * 0.22 + i) * 0.7
			clouds[i].rotation.z = sin(time * 0.6 + i * 2.0) * (0.04 + heat * 0.03 + 0.10 * World.danger) + sin(World.boom_t * 5.0 + i) * 0.8 * Act.blast(3.0) * Act.blast(3.0)
		for b: Node3D in birds:
			var k: int = b.get_meta("k")
			var ph := (time * 0.10 + World.heat_t * 0.05) + k * 0.9
			b.position = Vector3(sin(ph) * (19 + k), 13.5 + sin(ph * 2.0 + k) * 5.0, -9.0 - 3.0 * cos(ph))
			b.rotation.y = 0.0 if cos(ph) > 0 else PI
			for w: Node3D in b.get_children():
				if w.has_meta("s"):
					w.rotation.x = float(w.get_meta("s")) * (1.15 + 0.5 * sin((time * 4.0 + World.heat_t * 2.0) + k)))
	out.well = {"base": Color(0.17, 0.135, 0.125, 0.96), "line": Color("5c4a40"), "style": 0, "line_w": 0.022}
	out.frame = {"base": Color("d8c6a2"), "glow": Color("e8502c"), "metal": 0.0, "rough": 1.0, "lit": 0.0}
	out.vignette = 0.16


static func _clockwork(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("120b05")
	env.ambient_light_color = Color("8a683c")
	env.ambient_light_energy = 0.75
	_reflect(env, Color("ffd8a0"), Color("8a5a2a"), Color("2a1608"))
	env.glow_intensity = 0.5
	env.fog_enabled = true
	env.fog_light_color = Color("3a2510")
	env.fog_density = 0.010
	Themes._sun(root, Color("ffdca8"), 1.25, Vector3(-40, -26, 0))
	var warm := Themes._omni(root, Color("ff9a3a"), 4.0, Vector3(-10, 4, 4), 24.0)
	var hot := Themes._omni(root, Color("ff4a1a"), 0.0, Vector3(9, 12, 2), 24.0)
	Themes._mesh(root, Themes._quad(Vector2(80, 50)), Themes._std(Color("2a1a0e"), 0.4, 0.7), Vector3(0, 10, -11)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Themes._mesh(root, Themes._quad(Vector2(80, 30)), Themes._std(Color("20140b"), 0.5, 0.5), Vector3(0, -2.0, 2), Vector3(-PI / 2, 0, 0))
	var mats := [Themes._std(Color("a8782c"), 0.95, 0.32), Themes._std(Color("7a3f1e"), 0.9, 0.4), Themes._std(Color("5f5a52"), 0.95, 0.38)]
	var gears := []
	# meshing pairs: x, y, z, radius, teeth, dir
	for d: Array in [[-15.5, 14.5, -7.5, 5.4, 30, 1], [-9.0, 19.6, -8.2, 3.0, 17, -1], [-18.6, 5.4, -8.0, 4.4, 24, -1], [-11.0, 4.6, -6.5, 2.6, 14, 1], [-13.2, -0.2, -5.5, 2.2, 12, -1],
			[15.4, 6.0, -7.5, 5.8, 32, -1], [10.4, 13.2, -8.4, 3.1, 17, 1], [17.6, 15.6, -8.0, 4.0, 22, 1], [12.2, 20.4, -6.8, 2.6, 14, -1], [20.5, 0.2, -6.5, 2.8, 15, 1],
			[-3.4, 22.8, -9.4, 4.2, 24, 1], [4.8, 23.0, -9.2, 3.8, 22, -1]]:
		var n := Themes._mesh(root, BlockMesh.gear(d[3], d[4], 0.55, d[3] * 0.62), mats[gears.size() % 3], Vector3(d[0], d[1], d[2]))
		for sp in 5:
			Themes._mesh(n, BlockMesh.box(Vector3(d[3] * 1.3, d[3] * 0.11, 0.3)), mats[gears.size() % 3], Vector3.ZERO, Vector3(0, 0, sp * PI / 5)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var hub := CylinderMesh.new()
		hub.top_radius = d[3] * 0.17
		hub.bottom_radius = d[3] * 0.2
		hub.height = 0.9
		Themes._mesh(n, hub, mats[(gears.size() + 1) % 3], Vector3.ZERO, Vector3(PI / 2, 0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.set_meta("w", d[5] * 18.0 / d[4])
		gears.append(n)
	var pend := Node3D.new()
	pend.position = Vector3(-10.4, 20, -3.4)
	root.add_child(pend)
	Themes._mesh(pend, BlockMesh.box(Vector3(0.16, 13, 0.1)), mats[0], Vector3(0, -6.5, 0))
	var bob := CylinderMesh.new()
	bob.top_radius = 1.25
	bob.bottom_radius = 1.25
	bob.height = 0.35
	Themes._mesh(pend, bob, mats[0], Vector3(0, -13.4, 0), Vector3(PI / 2, 0, 0))
	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.4
	pipe.bottom_radius = 0.4
	pipe.height = 34
	Themes._mesh(root, pipe, mats[1], Vector3(19.2, 10, -4.5))
	Themes._mesh(root, pipe, mats[1], Vector3(-20.4, 10, -4.5))
	# a pressure dial, its hand at the energy
	var dial := Node3D.new()
	dial.position = Vector3(13.6, 1.6, -2.2)
	root.add_child(dial)
	var face := CylinderMesh.new()
	face.top_radius = 1.9
	face.bottom_radius = 1.9
	face.height = 0.2
	Themes._mesh(dial, face, Themes._std(Color("e8dcc0"), 0, 0.6), Vector3.ZERO, Vector3(PI / 2, 0, 0))
	var bez := TorusMesh.new()
	bez.inner_radius = 1.8
	bez.outer_radius = 2.2
	Themes._mesh(dial, bez, mats[0], Vector3(0, 0, 0.1), Vector3(PI / 2, 0, 0))
	for k in 9:
		var a := -2.1 + k * 4.2 / 8
		Themes._mesh(dial, BlockMesh.box(Vector3(0.1, 0.4, 0.04)), Themes._std(Color("c0281a") if k > 5 else Color("201810"), 0, 0.8), Vector3(sin(a) * 1.45, cos(a) * 1.45, 0.13), Vector3(0, 0, -a))
	var hand := Node3D.new()
	dial.add_child(hand)
	Themes._mesh(hand, BlockMesh.box(Vector3(0.12, 1.4, 0.06)), Themes._std(Color("8a1a10"), 0, 0.5), Vector3(0, 0.5, 0.2))
	Themes._motes(root, 170, {"col": Color("ffcf90"), "col2": Color("c8b8a8"), "size": 0.16, "power": 0.20, "drift": Vector3(0.1, 0.9, 0.0), "sway": 0.8})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		for g: Node3D in gears:
			g.rotation.z = float(g.get_meta("w")) * (time * 0.36 + World.heat_t * 0.70)
		pend.rotation.z = sin((time * 2.0 + World.heat_t * 0.8)) * (0.16 + heat * 0.05)
		hand.rotation.z = 2.1 - 4.2 * heat / 3.0 + sin(time * 23.0) * 0.03 * heat
		warm.light_energy = 3.6 + 0.8 * heat + 0.5 * beat * heat
		hot.light_energy = maxf(0.0, heat - 0.6) * 4.0 * (0.7 + 0.5 * beat))
	out.well = {"base": Color(0.045, 0.028, 0.014, 0.94), "line": Color("5a4020"), "style": 2, "line_w": 0.03}
	out.frame = {"base": Color("9a6c26"), "glow": Color("ff8a2a"), "metal": 0.9, "rough": 0.3, "lit": 0.03}
	var fp := []
	for k in 6:
		for s in [-1, 1]:
			fp.append([Vector3(0.62, 0.35, 1.8), Vector3(s * 5.26, 0.4 + k * 4.0, 0)])
	out.frame_parts = fp
	out.vignette = 0.35


static func _circuit(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("010503")
	env.ambient_light_color = Color("6a9a80")
	env.ambient_light_energy = 0.8
	_reflect(env, Color("c8ffe0"), Color("3a6a50"), Color("06140c"))
	env.glow_intensity = 0.7
	Themes._sun(root, Color("e8fff0"), 1.15, Vector3(-48, -24, 0))
	var fill := Themes._omni(root, Color("3fff8a"), 1.4, Vector3(0, 8, 6), 20.0)
	Themes._mesh(root, Themes._quad(Vector2(72, 46)), _m("bg_pcb"), Vector3(0, 10, -7))
	var black := Themes._std(Color("1c1e22"), 0.1, 0.4)
	var alu := Themes._std(Color("9aa0a6"), 0.35, 0.4)
	var gold := Themes._std(Color("b88a30"), 0.9, 0.3)
	for d: Array in [[-12.6, 15.5, 3.6, 3.6], [13.6, 4.0, 4.4, 3.0], [-14.5, 3.2, 3.0, 4.6], [14.4, 19.5, 3.4, 2.0]]:          # packages and their legs
		Themes._mesh(root, BlockMesh.profiled(0.5, 0.06, [[0.04, 0.0], [0.01, -0.02]]), black, Vector3(d[0], d[1], -6.3), Vector3.ZERO, Vector3(d[2], d[3], 1.2))
		var legs := []
		for k in int(d[3] / 0.42):
			for s in [-1, 1]:
				legs.append(Transform3D(Basis().scaled(Vector3(0.5, 0.18, 0.25)), Vector3(d[0] + s * (d[2] * 0.5 + 0.18), d[1] - d[3] * 0.5 + 0.3 + k * 0.42, -6.75)))
		Themes._multi(root, BlockMesh.box(Vector3.ONE), alu, legs)
	var fins := []                                                  # a heat sink
	for k in 9:
		fins.append(Transform3D(Basis().scaled(Vector3(0.18, 5.2, 2.2)), Vector3(-19.5 + k * 0.62, 10, -5.8)))
	for k in 9:
		fins.append(Transform3D(Basis().scaled(Vector3(0.18, 4.2, 2.2)), Vector3(17.0 + k * 0.62, 11.5, -5.8)))
	Themes._multi(root, BlockMesh.box(Vector3.ONE), alu, fins)
	var can := CylinderMesh.new()
	can.top_radius = 0.75
	can.bottom_radius = 0.75
	can.height = 2.4
	var tops := CylinderMesh.new()
	tops.top_radius = 0.62
	tops.bottom_radius = 0.62
	tops.height = 2.46
	for d: Array in [[-9.6, 8.6, 0], [-9.6, 6.6, 1], [-11.6, 7.6, 2], [10.4, 8.2, 1], [12.4, 8.6, 0], [10.8, 15.4, 2], [9.8, 17.2, 0], [-9.8, 20.4, 1], [10.2, -0.4, 2], [-10.4, -0.2, 0]]:
		Themes._mesh(root, can, Themes._std([Color("1a3a8a"), Color("2a1a4a"), Color("0f4a4a")][d[2]], 0.2, 0.35), Vector3(d[0], d[1], -5.9), Vector3(PI / 2, 0, 0))
		Themes._mesh(root, tops, alu, Vector3(d[0], d[1], -5.88), Vector3(PI / 2, 0, 0))
	for k in 12:                                                    # the edge connector
		Themes._mesh(root, BlockMesh.box(Vector3(0.7, 2.0, 0.1)), gold, Vector3(-22 + k * 1.1, -2.2, -6.8))
		Themes._mesh(root, BlockMesh.box(Vector3(0.7, 2.0, 0.1)), gold, Vector3(10 + k * 1.1, -2.2, -6.8))
	var leds := []
	for k in 10:
		var sm := SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.44
		var l := Themes._mesh(root, sm, Themes._std(Color("101010"), 0, 0.3, Color("3fff8a"), 1.0), Vector3((-1 if k % 2 else 1) * (8.0 + 0.0 * k), 1.0 + (k / 2) * 4.3, -6.4))
		leds.append(l)
	Themes._motes(root, 200, {"col": Color("7dffb0"), "col2": Color("ffe07a"), "size": 0.06, "power": 1.1, "drift": Vector3(1.6, 0.0, 0.0), "sway": 0.0, "square": true, "centre": Vector3(0, 10, -4), "box": Vector3(40, 26, 5)})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		fill.light_energy = 1.1 + 0.5 * heat + 0.4 * beat * heat
		fill.light_color = Color("3fff8a").lerp(Color("ff6a2a"), clampf(heat / 3.0 - 0.15, 0, 1))
		for i in leds.size():
			var m: StandardMaterial3D = leds[i].material_override
			var lit := heat / 3.0 * 5.0 >= i / 2 + 0.2
			m.emission = Color("ff4a1a") if i / 2 >= 3 else Color("3fff8a")
			m.emission_energy_multiplier = (2.0 + beat) if lit else (0.5 if fmod(time * 1.7 + i * 0.37, 2.0) < 0.1 else 0.06))
	out.well = {"base": Color(0.004, 0.022, 0.012, 0.95), "line": Color("12663a"), "style": 1, "line_w": 0.045}
	out.frame = {"base": Color("14161a"), "glow": Color("3fff8a"), "metal": 0.5, "rough": 0.4, "lit": 0.25}
	var fp := []
	for k in 28:
		for s in [-1, 1]:
			fp.append([Vector3(0.36, 0.28, 0.5), Vector3(s * 5.6, -0.2 + k * 0.76, -0.4)])
	out.frame_parts = fp
	out.vignette = 0.35


static func _temple(root: Node3D, env: Environment, out: Dictionary) -> void:
	Themes._sky(env, "sky_jungle", {}, 0.7)
	env.glow_intensity = 0.45
	env.fog_enabled = true
	env.fog_light_color = Color("3c4626")
	env.fog_density = 0.009
	env.fog_sky_affect = 0.1
	var sun := Themes._sun(root, Color("ffeab0"), 1.35, Vector3(-46, 34, 0))
	var stone := _m("bg_stone")
	var carved := _m("bg_stone", {"carve": 1.0})
	var steps := []
	for k in 8:                                                     # the stepped pyramid far back
		steps.append(Transform3D(Basis().scaled(Vector3(46 - k * 5.4, 3.2, 20 - k * 2.0)), Vector3(0, -1 + k * 3.0, -38)))
	Themes._multi(root, BlockMesh.box(Vector3.ONE), stone, steps)
	Themes._mesh(root, BlockMesh.box(Vector3(5, 26, 6)), stone, Vector3(0, 9, -30), Vector3(-0.35, 0, 0))
	Themes._mesh(root, BlockMesh.box(Vector3(120, 2, 60)), stone, Vector3(0, -2.6, -18))
	for s in [-1, 1]:                                               # pillars, one broken
		for k in 3:
			var h: float = [24.0, 17.0, 26.0][k] if s < 0 else [15.0, 25.0, 20.0][k]
			var x: float = s * (12.2 + k * 5.0)
			var z := -4.0 - k * 5.5
			Themes._mesh(root, BlockMesh.box(Vector3(2.6, h, 2.6)), carved, Vector3(x, -2 + h * 0.5, z), Vector3(0, 0.1 * s, 0))
			Themes._mesh(root, BlockMesh.box(Vector3(3.6, 1.4, 3.6)), stone, Vector3(x, -1.0, z))
			if h > 18:
				Themes._mesh(root, BlockMesh.box(Vector3(3.6, 1.2, 3.6)), stone, Vector3(x, -2 + h, z))
	for k in 12:
		Themes._mesh(root, BlockMesh.rock(k + 9, Vector3(0.9 + k % 3 * 0.5, 0.7, 0.9), 0.6, 7), stone, Vector3((-1 if k % 2 else 1) * (7.6 + k * 0.9), -1.6, -1.2 - (k % 4)))
	var vines := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for k in 34:
		var h := 4.0 + rng.randf() * 9
		vines.append(Transform3D(Basis(Vector3.RIGHT, PI).rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, 1, 1)) * Basis().scaled(Vector3(0.8, h, 1)), Vector3((-1 if k % 2 else 1) * (7.5 + rng.randf() * 15), 25 - h * 0.5, -3 - rng.randf() * 10)))
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 1)
	q.subdivide_depth = 12
	Themes._multi(root, q, _m("kelp"), vines)
	for k in 5:
		Themes._mesh(root, Themes._quad(Vector2(4.5, 38)), _m("sunbeam"), Vector3(-16 + k * 6.4, 13, -6.0 - k), Vector3(0, 0, -0.42))
	var fires := []
	for s in [-1, 1]:
		var bowl := CylinderMesh.new()
		bowl.top_radius = 1.1
		bowl.bottom_radius = 0.5
		bowl.height = 0.9
		Themes._mesh(root, bowl, Themes._std(Color("3a2c18"), 0.6, 0.6), Vector3(s * 9.2, 1.2, -2.0))
		Themes._mesh(root, BlockMesh.box(Vector3(0.5, 2.8, 0.5)), Themes._std(Color("2a2014"), 0.4, 0.7), Vector3(s * 9.2, -0.6, -2.0))
		var fl := Themes._mesh(root, Themes._quad(Vector2(2.6, 3.6)), _m("glow", {"col": Color("ff8a2a"), "power": 0.9, "shape": 2, "beat_k": 0.4, "heat_k": 0.35}), Vector3(s * 9.2, 2.6, -1.9))
		fires.append([fl, Themes._omni(root, Color("ff8a3a"), 1.5, Vector3(s * 9.0, 3.0, 1.0), 16.0)])
	Themes._motes(root, 200, {"col": Color("e8ff8a"), "col2": Color("ffd870"), "size": 0.10, "power": 0.9, "drift": Vector3(0.1, 0.15, 0.0), "sway": 1.4})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		sun.light_color = Color("ffeab0").lerp(Color("ff9a4a"), heat / 3.2)
		for i in 2:
			var fk := 0.85 + 0.15 * sin(time * 11.0 + i * 3.0) * sin(time * 7.3)
			fires[i][1].light_energy = (1.2 + 1.3 * heat) * fk + 0.5 * beat * heat
			fires[i][0].scale = Vector3(1, (0.8 + 0.28 * heat) * fk, 1))
	out.well = {"base": Color(0.028, 0.030, 0.020, 0.94), "line": Color("4a4c30"), "style": 0, "line_w": 0.026}
	out.frame = {"base": Color("5a5240"), "glow": Color("ffb03a"), "metal": 0.0, "rough": 0.95, "lit": 0.02}
	var fp := []
	for k in 11:
		for s in [-1, 1]:
			fp.append([Vector3(0.66, 0.9 + 0.08 * (k % 2), 1.9), Vector3(s * 5.30, 0.3 + k * 2.0, -0.1)])
	out.frame_parts = fp
	out.vignette = 0.3


static func _bakery(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("c8a880")
	env.ambient_light_color = Color("fff0dc")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.glow_intensity = 0.22
	env.glow_hdr_threshold = 1.1
	Themes._sun(root, Color("fff0d8"), 1.1, Vector3(-44, 30, 0))
	Themes._mesh(root, Themes._quad(Vector2(74, 44)), _m("bg_tiles"), Vector3(0, 12, -8))
	Themes._mesh(root, BlockMesh.box(Vector3(74, 1.4, 16)), _m("bg_tiles", {"floor_": 1}), Vector3(0, -1.9, -2))
	# the oven, its window lit
	var steel := Themes._std(Color("5a5652"), 0.6, 0.4)
	Themes._mesh(root, BlockMesh.rounded(0.5, 0.06, 2), steel, Vector3(-15.0, 4.2, -5.0), Vector3.ZERO, Vector3(9.0, 11.0, 5.0))
	Themes._mesh(root, Themes._quad(Vector2(6.4, 4.2)), _m("oven"), Vector3(-15.0, 4.0, -2.45))
	var bar := CylinderMesh.new()
	bar.top_radius = 0.18
	bar.bottom_radius = 0.18
	bar.height = 7.0
	Themes._mesh(root, bar, Themes._std(Color("c8c4be"), 0.9, 0.25), Vector3(-15.0, 7.0, -2.0), Vector3(0, 0, PI / 2))
	for k in 4:
		var kn := CylinderMesh.new()
		kn.top_radius = 0.42
		kn.bottom_radius = 0.42
		kn.height = 0.4
		Themes._mesh(root, kn, Themes._std(Color("2a2624"), 0.2, 0.5), Vector3(-17.4 + k * 1.6, 8.5, -2.4), Vector3(PI / 2, 0, 0))
	var glow := Themes._omni(root, Color("ff8a3a"), 2.0, Vector3(-10.5, 4, 1.5), 18.0)
	# shelves with loaves and jars
	var wood := Themes._std(Color("8a5a30"), 0, 0.7)
	var pal := Themes.palette(11)
	for y in [6.0, 11.5, 17.0]:
		Themes._mesh(root, BlockMesh.box(Vector3(12, 0.5, 3.2)), wood, Vector3(16.0, y, -6.0))
	for y in [15.5]:
		Themes._mesh(root, BlockMesh.box(Vector3(11, 0.5, 3.2)), wood, Vector3(-15.5, y, -6.0))
	var loaf := SphereMesh.new()
	loaf.radius = 1.0
	loaf.height = 2.0
	var crust := Themes._std(Color("b8742e"), 0, 0.8)
	var loose := []                                            # what jumps on its shelf when there is a blast
	for d: Array in [[12.2, 6.9, 1.6, 0.75], [15.6, 7.0, 1.4, 0.85], [19.0, 6.9, 1.6, 0.75], [13.0, 17.9, 1.5, 0.8], [17.0, 18.0, 1.9, 0.9], [-13.0, 16.4, 1.6, 0.8], [-17.4, 16.4, 1.5, 0.8]]:
		loose.append(Themes._mesh(root, loaf, crust, Vector3(d[0], d[1], -5.4), Vector3.ZERO, Vector3(d[2], d[3], 0.9)))
		for k in 3:
			Themes._mesh(loose[-1], loaf, Themes._std(Color("e8c48a"), 0, 0.9), Vector3((-0.6 + k * 0.6) / d[2], 0.72, 0.45), Vector3(0, 0, 0.5), Vector3(0.12 / d[2], 0.36 / d[3], 0.45))
	var jar := CylinderMesh.new()
	jar.top_radius = 0.8
	jar.bottom_radius = 0.8
	jar.height = 2.0
	for k in 5:
		Themes._mesh(root, jar, Themes._std(pal[k].lerp(Color("fff0e0"), 0.25), 0, 0.15), Vector3(11.8 + k * 2.1, 12.8, -5.6))
		var lid := CylinderMesh.new()
		lid.top_radius = 0.86
		lid.bottom_radius = 0.86
		lid.height = 0.4
		Themes._mesh(root, lid, Themes._std(Color("d8c8a8"), 0.3, 0.4), Vector3(11.8 + k * 2.1, 14.0, -5.6))
	# on the counter: a rolling pin, a tiered cake, a bowl
	var pin := CylinderMesh.new()
	pin.top_radius = 0.6
	pin.bottom_radius = 0.6
	pin.height = 5.0
	Themes._mesh(root, pin, Themes._std(Color("d8a868"), 0, 0.5), Vector3(-9.6, -0.6, 1.2), Vector3(0, 0.5, PI / 2))
	var cake := Node3D.new()
	cake.position = Vector3(12.2, -1.2, -1.0)
	root.add_child(cake)
	for k in 3:
		var tier := CylinderMesh.new()
		tier.top_radius = 2.4 - k * 0.65
		tier.bottom_radius = 2.4 - k * 0.65
		tier.height = 1.5
		Themes._mesh(cake, tier, Themes._std([pal[0], Color("fff0dc"), pal[3]][k].lerp(Color.WHITE, 0.35), 0, 0.5), Vector3(0, 0.75 + k * 1.5, 0))
		var pipe_ := TorusMesh.new()
		pipe_.inner_radius = 2.2 - k * 0.65
		pipe_.outer_radius = 2.6 - k * 0.65
		Themes._mesh(cake, pipe_, Themes._std(Color("fff6ea"), 0, 0.4), Vector3(0, 1.5 + k * 1.5, 0))
	loose.append(cake)
	var cherry := SphereMesh.new()
	cherry.radius = 0.45
	cherry.height = 0.9
	Themes._mesh(cake, cherry, Themes._std(Color("c81a2a"), 0, 0.15), Vector3(0, 5.0, 0))
	Act.hop(out, loose, 1.6, 0.35)
	# danger: something is burning; a blast fills the place with flour
	Act.weather(root, out, 90, {"col": Color("3a2a20"), "col2": Color("6a4a34"), "size": 2.6, "power": 0.30, "drift": Vector3(0.8, 3.2, 0.2), "sway": 1.6, "centre": Vector3(-14, 10, -1.5), "box": Vector3(12, 24, 3)}, func() -> float: return smoothstep(0.15, 0.95, World.danger))
	Act.weather(root, out, 260, {"col": Color("fff4e4"), "col2": Color("ffe8cc"), "size": 0.55, "power": 0.34, "drift": Vector3(0.2, -1.6, 0.1), "sway": 1.6, "centre": Vector3(0, 9, -3), "box": Vector3(44, 26, 8)}, func() -> float: return Act.blast(5.0) * minf(1.0, World.boom_t * 4.0))
	out.fear = Vector4(1.0, 0.55, 0.28, 0.75)
	out.dusk = Vector3(1.0, 0.80, 0.66)
	Themes._motes(root, 140, {"col": Color("fff6e8"), "col2": Color("ffe0b0"), "size": 0.12, "power": 0.22, "drift": Vector3(0.1, 0.35, 0.05), "sway": 1.1})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		glow.light_energy = 1.2 + 1.6 * heat + 0.8 * beat * heat + 3.0 * World.danger
		glow.omni_range = 16.0 + heat * 2.0
		cake.rotation.y = (time * 0.15 + World.heat_t * 0.3)
		cake.scale = Vector3(1 + 0.03 * beat * heat, 1 - 0.04 * beat * heat, 1 + 0.03 * beat * heat)
		env.ambient_light_color = Color("fff0dc").lerp(Color("ff9a50"), heat / 3.6))
	out.well = {"base": Color(0.20, 0.115, 0.07, 0.96), "line": Color("6a4228"), "style": 2, "line_w": 0.03}
	out.frame = {"base": Color("f0dcc0"), "glow": Color("ff8a4a"), "metal": 0.0, "rough": 0.4, "lit": 0.0}
	out.vignette = 0.15


static func _cosmos(root: Node3D, env: Environment, out: Dictionary) -> void:
	Themes._sky(env, "sky_nebula", {}, 0.75)
	env.glow_intensity = 0.75
	Themes._sun(root, Color("fff0e8"), 1.35, Vector3(-40, 34, 0))
	var rim := Themes._omni(root, Color("8a5aff"), 1.8, Vector3(-8, 14, 5), 20.0)
	Themes._omni(root, Color("3fa8ff"), 1.4, Vector3(8, 3, 5), 18.0)
	var planet := Node3D.new()
	planet.position = Vector3(25, 22, -42)
	planet.rotation = Vector3(0.35, 0, -0.3)
	root.add_child(planet)
	var sp := SphereMesh.new()
	sp.radius = 10.5
	sp.height = 21
	Themes._mesh(planet, sp, _m("planet"))
	var rg := TorusMesh.new()
	rg.inner_radius = 13.5
	rg.outer_radius = 20.5
	rg.rings = 72
	rg.ring_segments = 4
	Themes._mesh(planet, rg, _m("planet", {"ring": 1}), Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.01, 1))
	var moon := SphereMesh.new()
	moon.radius = 2.6
	moon.height = 5.2
	Themes._mesh(root, moon, Themes._std(Color("5a6a9a"), 0, 0.95), Vector3(-25, 5, -32))
	var rocks := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for k in 26:
		var s := -1 if k % 2 else 1
		var r := 0.4 + rng.randf() * rng.randf() * 2.4
		var n := Themes._mesh(root, BlockMesh.rock(k * 3 + 1, Vector3(r, r * 0.8, r), 0.75, 7), Themes._std(Color("4a4358"), 0.1, 0.9), Vector3(s * (9.5 + rng.randf() * 17), -3 + rng.randf() * 27, -4 - rng.randf() * 18))
		n.set_meta("v", Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5))
		n.set_meta("p", n.position)
		rocks.append(n)
	var crystals := []
	for k in 10:                                                    # gems adrift among them
		var s := -1 if k % 2 else 1
		var c := Themes.palette(12)[k % 7]
		var n := Themes._mesh(root, BlockMesh.gem(0.6, 0.3), Themes._std(c.darkened(0.4), 0.2, 0.1, c, 0.7), Vector3(s * (10 + (k * 2.3)), 2 + (k * 5) % 19, -5.0 - k), Vector3(k, k * 2, 0), Vector3(0.7, 1.5, 0.7))
		n.set_meta("v", Vector3(0.3, 0.5, 0.2))
		n.set_meta("p", n.position)
		rocks.append(n)
	Themes._motes(root, 300, {"col": Color("e8e0ff"), "col2": Color("8ac8ff"), "size": 0.07, "power": 1.0, "drift": Vector3(0, -0.2, 2.2), "sway": 0.0, "box": Vector3(44, 30, 34), "centre": Vector3(0, 10, -14)})
	# the hole: it feeds on the stack's height. What drifts here falls towards it, and a blast throws it all out
	var hole := _m("hole")
	var hm := Themes._mesh(root, Themes._quad(Vector2(16, 16)), hole, Vector3(-17.5, 14.5, -16))
	var st := {"k": 0.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		planet.rotation.y = time * 0.03
		rim.light_energy = 1.4 + 0.7 * heat + 0.5 * beat * heat
		rim.light_color = Color("8a5aff").lerp(Color("ff5a7a"), heat / 3.5)
		var q := Act.blast(4.0)
		var out_ := q * q * (1.0 - exp(-World.boom_t * 5.0))
		st.k = Act.ease_to(st.k, World.danger, 0.35, 0.8)
		var far: float = 0.55 + 0.75 * st.k + 0.10 * World.drive - 0.35 * out_
		hm.scale = Vector3.ONE * maxf(far, 0.05)
		hm.position = Vector3(lerpf(-22.5, -19.0, st.k), 4.0 + sin(time * 0.13) * 1.2, -16)
		hole.set_shader_parameter("flare", out_)
		var c := hm.position
		var i := 0
		for n: Node3D in rocks:
			var v: Vector3 = n.get_meta("v")
			n.rotation = v * (time * 0.6 + World.heat_t * 0.5 + World.danger_t * 1.5)
			var p := (n.get_meta("p") as Vector3) + Vector3(0, sin(time * 0.4 + i) * (0.5 + 0.35 * heat), beat * heat * 0.25)
			var d := p - c
			var in_: float = fposmod(i * 0.137 + World.danger_t * 0.16 + time * 0.004, 1.0) * st.k          # (round and in)
			var a: float = in_ * 5.0
			p = c + Vector3(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a), d.z) * (1.0 - in_)
			n.scale = Vector3.ONE * (1.0 - in_ * in_)
			n.position = p + (p - Vector3(0, 9, 0)).normalized() * out_ * 9.0
			i += 1)
	Act.shaken(root, out, BlockMesh.gem(0.22, 0.2), 150, [[Vector3(0, 9, -3), Vector3(5, 8, 1)]],
		{"col": Color("8a5aff"), "col2": Color("ffd2a0"), "lit": 1.6, "grav": 0.0, "drag": 1.2, "out_": Vector3(22, 16, 4)}, -40.0, 3.2)
	out.dusk = Vector3(0.62, 0.70, 1.05)
	out.fear = Vector4(1.0, 0.52, 0.30, 0.7)
	out.grade = Vector4(0.42, 0.46, 0.34, 1.0)
	out.haze_k = 0.34
	out.well = {"base": Color(0.012, 0.008, 0.035, 0.95), "line": Color("3a3488"), "style": 1, "line_w": 0.045}
	out.frame = {"base": Color("2c2848"), "glow": Color("a06aff"), "metal": 0.8, "rough": 0.2, "lit": 0.35}
	out.vignette = 0.3
