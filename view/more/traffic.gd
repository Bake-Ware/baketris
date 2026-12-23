extends RefCounted
## TRAFFIC JAM: every piece a bus, a camper, taxis or two lorries bumper to bumper, seen from above; under them a city that one looks straight down on, its
## jam in the streets, a park with ducks, a helicopter that follows the piece, and traffic lights that tell how the game goes.

const YELLOW := 0
const DARK := 1
const GLASS := 2
const RED := 3
const WHITE := 4
const ORANGE := 5
const LEAF := 6
const TRUNK := 7
const STEEL := 8
const CELL := Vector2(15.0, 13.0)
const GROUND := -20.0


static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.sheet(14)


static func chunk_mesh(_t: int) -> Mesh:
	return Kit.cyl(0.42, 0.42, 0.26, 12)                       # tyres


static func _p(mesh: Mesh, at: Vector3, k: int, rot := Vector3.ZERO, s := Vector3.ONE, rough := 0.5) -> Array:
	return [mesh, Transform3D(Basis.from_euler(rot).scaled_local(s), at), Color(k * 0.05, rough, 0)]


static func _tints() -> PackedVector4Array:
	var a := PackedVector4Array()
	for c: Array in [["f0b020", 0.05], ["1c1e24", 0.0], ["1c4a6c", 0.05], ["d83020", 0.05], ["f4f0e6", 0.03], ["f07a18", 0.06], ["3a7a28", 0.0], ["7a4a28", 0.0], ["8a929a", 0.0], ["5a9a30", 0.0]]:
		var q := Color(c[0])
		a.append(Vector4(q.r, q.g, q.b, c[1]))
	while a.size() < 16:
		a.append(Vector4.ZERO)
	return a


## A duck from above, its beak to +x.
static func _duck(root: Node3D, mat: Material, big: bool) -> Node3D:
	var k := WHITE if big else YELLOW
	var n := Kit.node(root)
	var b := Kit.ball(1.0, 14)
	Kit.put(n, BlockMesh.merge([_p(b, Vector3.ZERO, k, Vector3.ZERO, Vector3(0.62, 0.42, 0.36)), _p(b, Vector3(-0.58, 0, 0.12), k, Vector3.ZERO, Vector3(0.24, 0.20, 0.14)), _p(b, Vector3(-0.08, 0.26, 0.16), k, Vector3(0, 0, 0.12), Vector3(0.42, 0.17, 0.24)),
		_p(b, Vector3(-0.08, -0.26, 0.16), k, Vector3(0, 0, -0.12), Vector3(0.42, 0.17, 0.24)), _p(b, Vector3(0.50, 0, 0.46), k, Vector3.ZERO, Vector3(0.27, 0.25, 0.26)), _p(b, Vector3(0.80, 0, 0.42), ORANGE, Vector3.ZERO, Vector3(0.18, 0.13, 0.07)),
		_p(b, Vector3(0.60, 0.15, 0.62), DARK, Vector3.ZERO, Vector3(0.05, 0.05, 0.05)), _p(b, Vector3(0.60, -0.15, 0.62), DARK, Vector3.ZERO, Vector3(0.05, 0.05, 0.05))]), mat)
	return n


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("10131a")
	env.ambient_light_color = Color("a8b4c8")
	env.ambient_light_energy = 0.50
	env.glow_intensity = 0.5
	var sun := Themes._sun(root, Color("ffedd0"), 1.45, Vector3(-38, -38, 0))
	sun.directional_shadow_max_distance = 80.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 85
	var back := Kit.backdrop(root, "traffic", {"span": Vector2(41.0, 25.6) * (24.4 - GROUND) / 24.4}, GROUND).material_override as ShaderMaterial
	var toy := Kit.m("parts", {"tints": _tints(), "grain": 0.08})
	# houses: one to four to a block
	var xf := []
	var cu := []
	var trees := []
	for i in range(-3, 4):
		for j in range(-2, 3):
			var mid := Vector2(i * CELL.x, j * CELL.y + 10.5)
			var park: bool = [i, j] in [[-2, 0], [2, 1], [1, -1]]
			if park:
				for k in 26:
					var a := rng.randf() * TAU
					var q := Vector2(cos(a) * rng.randf_range(3.5, 4.7), sin(a) * rng.randf_range(2.75, 3.6))
					trees.append(Transform3D(Basis(Vector3.BACK, a).scaled(Vector3.ONE * rng.randf_range(0.6, 1.15)), Vector3(mid.x + q.x, mid.y + q.y, GROUND)))
				continue
			if i == 0 and j == 0:
				continue
			var cut: Array = [[[0, 0, 1, 1]], [[-0.25, 0, 0.5, 1], [0.25, 0, 0.5, 1]], [[-0.25, 0.25, 0.5, 0.5], [-0.25, -0.25, 0.5, 0.5], [0.25, 0, 0.5, 1]], [[-0.22, 0.25, 0.56, 0.5], [0.28, 0.25, 0.44, 0.5], [-0.28, -0.25, 0.44, 0.5], [0.22, -0.25, 0.56, 0.5]]][rng.randi() % 4]
			for c: Array in cut:
				var h := rng.randf_range(2.6, 6.6) * (1.25 if absi(i) == 1 else 1.0)
				var sz := Vector2(c[2] * 8.3 - 0.35, c[3] * 6.3 - 0.35)
				xf.append(Transform3D(Basis().scaled(Vector3(sz.x, sz.y, h)), Vector3(mid.x + c[0] * 8.3, mid.y + c[1] * 6.3, GROUND + h * 0.5)))
				var roof := rng.randi() % 7
				if roof == 5 and minf(sz.x, sz.y) < 3.5:
					roof = 1
				cu.append(Color((roof + 0.5) / 7.0, rng.randf(), rng.randf(), 0))
	var house := Kit.m("traffic_house")
	var bm := BoxMesh.new()
	Themes._multi(root, bm, house, xf, cu)
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for x: float in [-26.0, -34.0, 26.0, 34.0]:                # and along the pavements
		for k in 9:
			trees.append(Transform3D(Basis(Vector3.BACK, k * 1.7).scaled(Vector3.ONE * 0.62), Vector3(x + (0.5 if x > 0 else -0.5), -10.0 + k * 5.2, GROUND)))
	var tree := BlockMesh.merge([_p(Kit.ball(1.0, 10), Vector3(0, 0, 1.3), LEAF, Vector3.ZERO, Vector3(0.85, 0.85, 0.7), 0.95), _p(Kit.ball(1.0, 8), Vector3(0.35, 0.3, 1.7), 9, Vector3.ZERO, Vector3(0.5, 0.5, 0.45), 0.95), _p(Kit.ball(1.0, 8), Vector3(-0.35, 0.1, 1.8), 9, Vector3.ZERO, Vector3(0.42, 0.42, 0.4), 0.95)])
	Themes._multi(root, tree, toy, trees)
	(root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# the avenues stand on stilts over the streets
	var deck := Kit.m("back_traffic", {"deck": 1.0, "span": Vector2(4.7, 60.0)})
	var kerb := []
	for x: float in [-22.5, -7.5, 7.5, 22.5]:
		Kit.put(root, Themes._quad(Vector2(4.7, 60.0)), deck, Vector3(x, 10.5, GROUND + 1.6))
		for s in [-1, 1]:
			kerb.append(_p(Kit.box(0.20, 60.0, 0.75), Vector3(x + s * 2.35, 10.5, GROUND + 1.5), WHITE))
	Kit.put(root, BlockMesh.merge(kerb), toy).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# the jam
	var fx := []
	var fc := []
	for x: float in [-22.5, -7.5, 7.5, 22.5]:
		for l: float in [-1.75, -0.62, 0.62, 1.75]:
			var n := 19 if absf(x) > 10.0 else 12
			for k in n:
				var big := rng.randf() < 0.18
				fx.append(Transform3D(Basis(Vector3.BACK, PI / 2 if l > 0.0 else -PI / 2).scaled_local(Vector3(0.92, 0.92, 0.70 if big else 0.45)), Vector3(x + l, 10.5, GROUND + 1.95)))
				fc.append(Color(rng.randf(), (k + rng.randf_range(-0.12, 0.12)) / n, rng.randf(), 0.55 if big else 0.0))
	for y: float in [-9.0, 4.0, 17.0, 30.0]:
		for l: float in [-1.2, 1.2]:
			for k in 11:
				var big := rng.randf() < 0.15
				fx.append(Transform3D(Basis(Vector3.BACK, 0.0 if l < 0.0 else PI).scaled_local(Vector3(0.92, 0.92, 0.70 if big else 0.45)), Vector3(0, y + l, GROUND + 0.35)))
				fc.append(Color(rng.randf(), (k + rng.randf_range(-0.2, 0.2)) / 11.0, rng.randf(), 0.55 if big else 0.0))
	var car := BlockMesh.merge([[BlockMesh.rounded(0.5, 0.12, 1), Transform3D(Basis().scaled(Vector3(1.86, 0.84, 0.9)), Vector3(0, 0, 0)), Color()], [BlockMesh.rounded(0.5, 0.16, 1), Transform3D(Basis().scaled(Vector3(1.0, 0.74, 0.9)), Vector3(-0.08, 0, 0.45)), Color()]])
	var flow := Kit.m("traffic_flow", {"lane": 78.0})
	Themes._multi(root, car, flow, fx, fc)
	var mm := root.get_child(root.get_child_count() - 1) as MultiMeshInstance3D
	mm.custom_aabb = AABB(Vector3(-60, -50, -30), Vector3(120, 120, 20))
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# what their lamps draw at night
	var trails := []
	var wm := Kit.m("traffic_beam", {"col": Vector3(1.0, 0.72, 0.36)})
	var rm := Kit.m("traffic_beam", {"col": Vector3(1.0, 0.07, 0.03)})
	for m: ShaderMaterial in [wm, rm]:
		m.render_priority = -8
	for x: float in [-22.5, 22.5]:
		for s in [-1, 1]:
			trails.append(Kit.put(root, Themes._quad(Vector2(60, 2.2)), wm if s > 0 else rm, Vector3(x + s * 1.2, 10.5, GROUND + 3.1), Vector3(0, 0, PI / 2 * s)))
	for y: float in [4.0, 17.0]:
		for s in [-1, 1]:
			trails.append(Kit.put(root, Themes._quad(Vector2(80, 1.8)), wm if s > 0 else rm, Vector3(0, y + s * 1.2, GROUND + 1.3), Vector3(0, 0, 0.0 if s < 0 else PI)))
	# ducks on the pond
	var ducks := []
	for k in 6:
		var d := _duck(root, toy, k == 0)
		d.scale = Vector3.ONE * (0.92 if k == 0 else 0.50)
		ducks.append(d)
	# clouds between them and us
	var clouds := []
	for k in 4:
		var m := Kit.m("traffic_cloud", {"seed_": k * 3.7})
		m.render_priority = -7
		clouds.append([Kit.put(root, Themes._quad(Vector2(17, 8.5)), m, Vector3(0, [20.5, 6.5, 14.0, -1.0][k], -10.5 - k * 0.6)), m, k * 17.0])
	# the helicopter
	var heli := Kit.node(root)
	var b := Kit.ball(1.0, 22)
	Kit.put(heli, BlockMesh.merge([_p(b, Vector3(0.3, 0, 0), YELLOW, Vector3.ZERO, Vector3(1.55, 0.95, 0.85), 0.25), _p(b, Vector3(0.95, 0, 0.12), GLASS, Vector3.ZERO, Vector3(0.98, 0.80, 0.76), 0.1), _p(Kit.box(0.07, 1.5, 0.1), Vector3(1.02, 0, 0.80), YELLOW), _p(Kit.box(1.3, 0.10, 0.1), Vector3(1.0, 0, 0.84), YELLOW),
		_p(Kit.cyl(0.13, 0.32, 2.9, 12), Vector3(-2.3, 0, 0.1), YELLOW, Vector3(0, 0, PI / 2)), _p(Kit.box(0.60, 0.18, 0.9), Vector3(-3.7, 0, 0.35), RED), _p(Kit.box(0.34, 1.5, 0.10), Vector3(-3.25, 0, 0.12), RED), _p(Kit.box(0.40, 1.92, 0.7), Vector3(-0.32, 0, 0.04), RED, Vector3.ZERO, Vector3.ONE, 0.3),
		_p(Kit.box(2.7, 0.13, 0.13), Vector3(0.3, 1.12, -0.85), DARK), _p(Kit.box(2.7, 0.13, 0.13), Vector3(0.3, -1.12, -0.85), DARK), _p(Kit.cyl(0.2, 0.26, 0.5, 12), Vector3(0, 0, 1.05), DARK, Vector3(PI / 2, 0, 0))]), toy)
	var rotor := Kit.m("traffic_rotor")
	rotor.render_priority = -4
	Kit.put(heli, Themes._quad(Vector2(6.6, 6.6)), rotor, Vector3(0, 0, 1.4))
	var tail := Kit.put(heli, Themes._quad(Vector2(1.5, 1.5)), rotor, Vector3(-3.75, 0.2, 0.95))
	tail.rotation = Vector3(0.5, 0, 0)
	var spot := Kit.m("glow", {"col": Color("fff0b8"), "power": 0.0, "shape": 2})
	spot.render_priority = -6
	var light := Kit.put(root, Themes._quad(Vector2(15, 11)), spot, Vector3(0, 0, -11.5))
	# the traffic light
	var post := Kit.node(root, Vector3(-16.9, 3.0, -4.0))
	var pa := [_p(BlockMesh.rounded(0.5, 0.12, 3), Vector3.ZERO, DARK, Vector3.ZERO, Vector3(3.0, 8.2, 1.5), 0.4), _p(BlockMesh.rounded(0.5, 0.10, 2), Vector3(0, 0, -0.35), YELLOW, Vector3.ZERO, Vector3(3.5, 8.7, 0.9), 0.4), _p(Kit.cyl(0.30, 0.30, 9.0, 12), Vector3(0, -8.3, -0.4), STEEL)]
	var la := []
	for k in 3:
		var y := 2.55 - k * 2.55
		la.append([Themes._quad(Vector2(2.15, 2.15)), Transform3D(Basis(), Vector3(0, y, 0.78)), Color(k * 0.05, 0, 0)])
		for q in 9:                                            # its hood
			var a := PI * (q + 0.5) / 9.0
			pa.append(_p(Kit.box(0.43, 0.10, 1.0), Vector3(cos(a) * 1.18, y + sin(a) * 1.18, 1.15), DARK, Vector3(0, 0, a + PI / 2)))
	Kit.put(post, BlockMesh.merge(pa), toy)
	var lamp := Kit.m("traffic_lamp")
	Kit.put(post, BlockMesh.merge(la), lamp)
	var halo := Kit.m("glow", {"col": Color.WHITE, "power": 0.0, "shape": 2})
	halo.render_priority = -5
	var hq := Kit.put(post, Themes._quad(Vector2(8, 8)), halo, Vector3(0, 0, 1.4))
	# the well stands in roadworks
	var bar := Kit.m("candy_twist", {"pitch": 0.55, "ca": Color("f08a10"), "cb": Color("f4f0e8")})
	out.on_well = []
	for s in [-1, 1]:
		var mi := MeshInstance3D.new()
		mi.mesh = Kit.cyl(0.20, 0.20, 20.6, 14)
		mi.material_override = bar
		mi.position = Vector3(s * 5.42, 10.1, 0.42)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.on_well.append(mi)
	Themes._motes(root, 60, {"col": Color("fff0d0"), "col2": Color("d0e4ff"), "size": 0.05, "power": 0.4, "drift": Vector3(0.3, 0.1, 0.0), "sway": 0.6})
	Act.weather(root, out, 260, {"col": Color("ffb040"), "col2": Color("60d0ff"), "size": 0.12, "power": 1.6, "drift": Vector3(0.6, 3.4, 0.5), "sway": 1.2}, func() -> float: return World.drive)
	var cone := BlockMesh.merge([_p(Kit.cyl(0.07, 0.42, 1.1, 14), Vector3(0, 0.1, 0), 0), _p(Kit.box(1.05, 0.12, 1.05), Vector3(0, -0.46, 0), 0)])
	Act.shaken(root, out, cone, 70, [[Vector3(-14, 1.0, -3.0), Vector3(6, 1.5, 1)], [Vector3(14, 1.0, -3.0), Vector3(6, 1.5, 1)]], {"col": Color("f04400"), "col2": Color("ff7a08"), "lit": 0.10, "grav": 24.0, "out_": Vector3(8, 27, 7)}, -30.0, 3.0)
	var pass_ := Kit.m("pass_traffic")
	var st := {"go": 0.0, "night": -1.0, "hx": 17.0, "hy": 14.0, "jump": 0.0, "on": Vector3(1, 0, 0), "sw": 0.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var dt := World.dt
		var boom := Act.blast(1.8)
		pass_.set_shader_parameter("rush", Act.blast(1.5))
		st.go += dt * (0.16 + 0.22 * heat + 5.5 * World.drive + 13.0 * boom + 1.6 * World.clear) * (1.0 - 0.95 * World.over)
		flow.set_shader_parameter("go", st.go)
		flow.set_shader_parameter("brake", clampf(1.0 - World.drive - boom - World.clear, 0.0, 1.0) * (0.55 + 0.45 * sin(time * 0.6)))
		for m: ShaderMaterial in [wm, rm]:
			m.set_shader_parameter("go", st.go)
		var night := clampf(maxf(World.drive, World.level * 0.55), 0.0, 1.0)
		if absf(night - st.night) > 0.002:
			st.night = night
			for m: ShaderMaterial in [back, deck, house, flow, wm, rm]:
				m.set_shader_parameter("night", night)
			for c: Array in clouds:
				(c[1] as ShaderMaterial).set_shader_parameter("night", night)
			toy.set_shader_parameter("dim", night * 0.45)
			sun.light_energy = lerpf(1.45, 0.55, night)
			sun.light_color = Color("ffedd0").lerp(Color("7088ff"), night)
			pass_.set_shader_parameter("drive", World.drive)
		house.set_shader_parameter("shock", boom)
		for t: Node3D in trails:
			t.visible = night > 0.02
		for i in clouds.size():
			var c: Array = clouds[i]
			(c[0] as Node3D).position.x = fposmod(float(c[2]) + time * (0.42 + 0.07 * i) + World.heat_t * 0.05, 70.0) - 35.0
		for i in ducks.size():                                  # round the pond, all after her
			var a := time * 0.16 + World.heat_t * 0.05 - (0.0 if i == 0 else 0.40 + i * 0.36) + 0.05 * sin(time * 2.0 + i)
			var d: Node3D = ducks[i]
			var r := 1.0 + 0.10 * sin(a * 3.0)
			d.position = Vector3(-29.8 + cos(a) * 1.55 * r, 10.5 + sin(a) * 0.98 * r, GROUND + 0.45 + 2.2 * boom * absf(sin(World.boom_t * 6.0 + i)))
			d.rotation = Vector3(0.10 * sin(time * 4.0 + i), 0, atan2(cos(a) * 0.98, -sin(a) * 1.55))
		# the helicopter keeps level with the piece and looks at it
		st.hx = lerpf(st.hx, 16.9 + 0.08 * World.piece_x + 1.2 * World.drive * sin(time * 0.9), 1.0 - exp(-dt * 1.5))
		st.hy = lerpf(st.hy, clampf(World.piece_y, 4.0, 17.5), 1.0 - exp(-dt * 1.5))
		heli.position = Vector3(float(st.hx) + 0.5 * sin(time * 0.7) + 3.0 * boom * sin(World.boom_t * 3.0), float(st.hy) + 0.4 * sin(time * 1.1), -4.6)
		heli.rotation = Vector3(0.10 * sin(time * 0.8), -0.12, PI - 0.25 + 0.16 * sin(time * 0.5) + TAU * smoothstep(0.0, 1.5, World.boom_t) * (1.0 if World.boom_t < 1.5 else 0.0))
		light.position = Vector3(heli.position.x * 1.22 - 2.5 + 3.5 * sin(time * 0.8), (heli.position.y - 10.5) * 1.22 + 10.5 + 2.5 * cos(time * 0.6), -11.5)
		light.visible = night > 0.3
		spot.set_shader_parameter("power", 0.30 * night)
		# red when it is near the top, green when rows go, amber as it gets hot
		var to := Vector3(1, 0, 0) if World.danger > 0.4 else Vector3(0, 0, 1) if World.clear_t < 1.3 or World.boom_t < 2.5 else Vector3(0, 1, 0) if heat > 1.1 else Vector3(1, 0, 0)
		if World.drive > 0.5 and World.clear_t > 1.3 and World.boom_t > 2.5:
			var q := int(World.heat_t * 1.4) % 3
			to = Vector3(float(q == 0), float(q == 1), float(q == 2))
		if World.danger > 0.4 and fmod(time * 1.6, 1.0) > 0.6:
			to = Vector3.ZERO
		st.on = (st.on as Vector3).lerp(to, 1.0 - exp(-dt * 14.0))
		lamp.set_shader_parameter("on_", st.on)
		var o: Vector3 = st.on
		halo.set_shader_parameter("col", Color(o.x + o.y, o.y * 0.5 + o.z, o.z * 0.35))
		halo.set_shader_parameter("power", 0.22 + 0.25 * night)
		hq.position.y = 2.55 * (o.x - o.z)
		st.sw = lerpf(st.sw, boom * World.boom_side, 1.0 - exp(-dt * 8.0))
		post.rotation = Vector3(-0.05, 0.22, 0.02 * sin(time * 0.9) + 0.28 * float(st.sw) * sin(World.boom_t * 7.0)))
	Kit.behind(root)
	out.pass = pass_
	out.pass_well = true
	out.take = 3
	out.dusk = Vector3(0.70, 0.66, 0.95)
	out.haze = Color("0c1018")
	out.haze_k = 0.14
	out.grade = Vector4(0.12, 0.90, 0.32, 1.0)
	out.dust = Color("d8dce0")
	out.well = {"base": Color(0.014, 0.016, 0.021, 0.95), "line": Color("3c4450"), "style": 0, "line_w": 0.022}
	out.frame = {"base": Color("3a3e46"), "glow": Color("ffb020"), "metal": 0.1, "rough": 0.7, "lit": 0.08}
	out.vignette = 0.32
