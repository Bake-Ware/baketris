extends SceneTree
## Renders the layers of the Steam library art from the game's own blocks (needs a display);
## tools/compose_art.py puts them together.
##   godot --path . -s tests/art.gd -- --fresh --nofocus OUTDIR

const FIRE := Color("ff8a1e")
var out := ""
var rng := RandomNumberGenerator.new()

func frames(n: int) -> void:
	for k in n:
		await process_frame

## One picture's world: a burning piece coming down through the stack.
## o: size, cam, look, fov, at (the impact's place in the backdrop), hit (its x), spread, near.
func scene(o: Dictionary) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = o.size
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.positional_shadow_atlas_size = 4096
	root.add_child(vp)
	var r := Node3D.new()
	vp.add_child(r)
	rng.seed = o.get("seed", 3)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("04030c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("3c2f78")
	env.ambient_light_energy = 0.5
	var sky := Sky.new()
	sky.sky_material = Themes.shader_mat("sky_flat", {"top": Color("3a2a7a"), "mid": Color("a0402a"), "low": Color("ff8a2a")})
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.0
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_intensity = 0.75
	env.glow_hdr_threshold = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	r.add_child(we)
	var cam := Camera3D.new()
	cam.fov = o.fov
	r.add_child(cam)
	cam.look_at_from_position(o.cam, o.look)
	cam.make_current()
	var hit := Vector3(o.get("hit", 0.0), 0.6, 0)
	# backdrop, facing the camera
	var fwd: Vector3 = (o.look - o.cam).normalized()
	var dist := 75.0
	var hgt: float = 2.0 * dist * tan(deg_to_rad(o.fov) * 0.5) * 1.06
	var asp: float = float(o.size.x) / o.size.y
	var bq := QuadMesh.new()
	bq.size = Vector2(hgt * asp, hgt)
	var bg := MeshInstance3D.new()
	bg.mesh = bq
	var uv := cam.unproject_position(hit) / Vector2(o.size)
	bg.material_override = Themes.shader_mat("art_bg", {"at": (uv - Vector2(0.5, 0.5)) / 1.06 + Vector2(0.5, 0.5), "aspect": asp, "seed_": float(o.get("seed", 3))})
	r.add_child(bg)
	bg.position = o.cam + fwd * dist
	bg.basis = cam.basis
	# light: the fire at the impact, a cold rim from behind, a soft key
	Themes._omni(r, Color("ff7a24"), 7.5, hit + Vector3(0, 0.6, 2.2), 11.0)
	Themes._omni(r, Color("ff5a1a"), 4.5, hit + Vector3(0, 6, -2.5), 16.0)
	Themes._sun(r, Color("6a7aff"), 1.6, Vector3(-24, 150, 0), false)
	Themes._sun(r, Color("ffd8c0"), 0.55, Vector3(-40, -24, 0), true)
	# blocks: each theme's own mesh and material
	var by := {}
	var ts: Array = o.get("themes", [0, 1, 3, 8, 10, 12, 2, 5, 11])
	for t: int in ts:
		by[t] = []
	var put := func(x: Transform3D) -> void:
		by[ts[rng.randi() % ts.size()]].append(x)
	var w: int = o.get("half", 6)
	for c in range(-w, w + 1):                              # what still stands, split down the middle
		var d := absf(c - hit.x)
		var pit := d < 1.2
		var top := int(o.get("rows", 3) - 0.5 + minf(d * 0.35, 2.0) + rng.randf() * 1.6)
		for row in range(-9, top):
			if (pit and row >= -2) or (not pit and row > -2 and rng.randf() < 0.07):
				continue
			var push := clampf(1.0 - (d - 1.0) / 4.5, 0.0, 1.0)
			var tilt := -signf(c - hit.x) * push * (0.10 + 0.05 * row)
			var b := Basis(Vector3.BACK, tilt + (rng.randf() - 0.5) * 0.16 * push) * Basis(Vector3.UP, (rng.randf() - 0.5) * 0.5 * push)
			put.call(Transform3D(b, Vector3(c + signf(c - hit.x) * push * (0.35 + 0.10 * maxf(row, 0)), row + 0.5 - 0.9 + push * 0.12 * maxf(row, 0), (rng.randf() - 0.3) * push * 0.9)))
	var n: int = o.get("fly", 46)
	for k in n:                                             # what has been thrown
		var a: float = lerpf(0.12, PI - 0.12, (k + rng.randf()) / n)
		if absf(a - PI / 2) < 0.20:
			continue
		var rr: float = 3.6 + rng.randf() * o.get("spread", 8.0)
		var p := hit + Vector3(cos(a) * rr * o.get("sx", 1.0), 0.8 + sin(a) * rr * o.get("sy", 1.1), (rng.randf() - 0.45) * 7.0)
		var b := Basis(Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized(), rng.randf() * TAU)
		put.call(Transform3D(b, p))
	for q: Array in o.get("near", []):                     # a few big ones, close, at the edges
		var b := Basis(Vector3(q[3], q[4], 0.4).normalized(), q[5]).scaled(Vector3.ONE * q[6])
		by[ts[int(q[7]) % ts.size()]].append(Transform3D(b, Vector3(q[0], q[1], q[2])))
	for t: int in ts:
		var pal := Themes.palette(t)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Themes.block_mesh(t)
		mm.instance_count = by[t].size()
		for i in by[t].size():
			mm.set_instance_transform(i, by[t][i])
			var c := pal[(i * 3 + t) % 7].srgb_to_linear()
			mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, rng.randf()))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Themes.block_material(t, 0.0)
		mi.custom_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 90, 120))
		r.add_child(mi)
	# the piece: an S, on fire, driven to the floor
	if o.get("piece", true):
		var pm := MultiMesh.new()
		pm.transform_format = MultiMesh.TRANSFORM_3D
		pm.use_custom_data = true
		pm.mesh = Themes.block_mesh(0)
		pm.instance_count = 4
		var pb := Basis(Vector3.UP, 0.42) * Basis(Vector3.BACK, 0.05)
		var cells := [Vector3(-0.5, 2.6, 0), Vector3(-0.5, 1.6, 0), Vector3(0.5, 1.6, 0), Vector3(0.5, 0.6, 0)]
		var ps: float = o.get("pscale", 1.25)
		for i in 4:
			pm.set_instance_transform(i, Transform3D(pb.scaled(Vector3.ONE * ps), hit + Vector3(0, -0.5, 1.2) + pb * cells[i] * ps))
			pm.set_instance_custom_data(i, Color(1.0, 0.35, 0.05, i * 0.23))
		var pi_ := MultiMeshInstance3D.new()
		pi_.multimesh = pm
		pi_.material_override = Themes.shader_mat("art_fire")
		r.add_child(pi_)
		for d: Array in [[2.9, 30.0, 1.1], [1.4, 30.0, 1.5]]:
			var tq := QuadMesh.new()
			tq.size = Vector2(d[0], d[1])
			var tr := MeshInstance3D.new()
			tr.mesh = tq
			tr.material_override = Themes.shader_mat("glow", {"col": Color("ff7a1e"), "power": d[2] * 0.5, "shape": 1, "beat_k": 0.0, "heat_k": 0.0})
			tr.position = hit + Vector3(0, 3.0 + d[1] * 0.5, 0.2)
			r.add_child(tr)
	# the shock: rings on the floor and round the hit
	for d: Array in [[2.6, 1.1, 2.2], [4.4, 1.5, 1.0]]:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.955
		tm.outer_radius = 1.0
		tm.rings = 120
		tm.ring_segments = 4
		var ring := MeshInstance3D.new()
		ring.mesh = tm
		ring.scale = Vector3(d[0], 0.5, d[0])
		ring.position = hit + Vector3(0, 0.1 + d[1], 0)
		ring.rotation = Vector3(0.30, 0, 0.08)
		ring.material_override = Themes.shader_mat("glow", {"col": Color("ffa040"), "power": d[2] * 0.6, "beat_k": 0.0, "heat_k": 0.0})
		r.add_child(ring)
	# sparks streaming out, and crumbs
	var sm := MultiMesh.new()
	sm.transform_format = MultiMesh.TRANSFORM_3D
	sm.use_colors = true
	sm.mesh = QuadMesh.new()
	sm.instance_count = o.get("sparks", 420)
	for i in sm.instance_count:
		var a := rng.randf() * PI * 1.1 - 0.15
		var rr := 1.0 + pow(rng.randf(), 0.7) * 15.0
		var dir := Vector3(cos(a), sin(a) * 1.05 + 0.1, (rng.randf() - 0.4) * 0.8).normalized()
		var p := hit + dir * rr
		var y := dir
		var x := y.cross((o.cam - p).normalized()).normalized()
		var ln := 0.25 + rng.randf() * 1.0
		var th := 0.03 + rng.randf() * 0.07
		sm.set_instance_transform(i, Transform3D(Basis(x * th, y * ln, x.cross(y) * th), p))
		sm.set_instance_color(i, Color("ff5a14").lerp(Color("ffe0a0"), rng.randf()).srgb_to_linear())
	var si := MultiMeshInstance3D.new()
	si.multimesh = sm
	si.material_override = Themes.shader_mat("spark", {"power": 2.4})
	si.custom_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 90, 120))
	r.add_child(si)
	var cm := MultiMesh.new()
	cm.transform_format = MultiMesh.TRANSFORM_3D
	cm.use_colors = true
	cm.mesh = BlockMesh.rock(4, Vector3.ONE, 0.7, 5)
	cm.instance_count = 150
	for i in 150:
		var a := rng.randf() * PI
		var rr := 1.5 + rng.randf() * 11.0
		var b := Basis(Vector3(rng.randf(), rng.randf(), 1).normalized(), rng.randf() * TAU).scaled(Vector3.ONE * (0.05 + pow(rng.randf(), 3.0) * 0.22))
		cm.set_instance_transform(i, Transform3D(b, hit + Vector3(cos(a) * rr, sin(a) * rr * 1.1, (rng.randf() - 0.35) * 8.0)))
		cm.set_instance_color(i, Themes.palette(0)[i % 7].darkened(0.25))
	var ci := MultiMeshInstance3D.new()
	ci.multimesh = cm
	ci.material_override = Themes.shader_mat("chunk", {"emis": 0.06, "metal": 0.2, "rough": 0.6})
	ci.custom_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 90, 120))
	r.add_child(ci)
	return vp

func save(vp: SubViewport, name: String) -> void:
	RenderingServer.global_shader_parameter_set("armed", 1.0)
	RenderingServer.global_shader_parameter_set("heat", 1.6)
	RenderingServer.global_shader_parameter_set("beat", 0.4)
	await frames(3)
	RenderingServer.global_shader_parameter_set("armed", 1.0)
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	vp.queue_free()
	await frames(1)

## The logotype, extruded, on nothing. lines: the words, one under the other.
func logo(lines: Array, size: Vector2i, name: String, h: float, yaw: float, letters_seed := 1) -> void:
	var vp := SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a6a6a")
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 24
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(yaw, -1.2, h), Vector3(0, 0, 0))
	cam.make_current()
	var f: Font = GameUI.HEAVY
	var px := 0.01
	var fs := 160
	var total := (lines.size() - 1) * 1.22
	for li in lines.size():
		var word: String = lines[li]
		var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * px
		var x := -w * 0.5
		for i in word.length():
			var ch := word[i]
			var adv := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * px
			var tm := TextMesh.new()
			tm.text = ch
			tm.font = f
			tm.font_size = fs
			tm.pixel_size = px
			tm.depth = 0.42
			tm.curve_step = 0.25
			tm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			tm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var mi := MeshInstance3D.new()
			mi.mesh = tm
			mi.material_override = Themes.shader_mat("art_logo", {"y0": -0.56, "y1": 0.56})
			mi.position = Vector3(x, total * 0.5 - li * 1.22 + [0.0, 0.03, -0.02, 0.025][(i + li) % 4], 0.02 * (i % 2))
			mi.rotation.z = [0.0, -0.02, 0.018, -0.012][(i + li) % 4]
			vp.add_child(mi)
			x += adv - 0.015
	await frames(3)
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	vp.queue_free()
	await frames(1)

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[2]
	# near blocks: x, y, z, axis x, axis y, turn, size, which theme of the list
	await frames(2)
	var vp := scene({"size": Vector2i(1200, 1800), "cam": Vector3(0, 4.2, 24), "look": Vector3(0, 4.4, 0), "fov": 44.0, "seed": 4, "half": 6, "rows": 3, "fly": 52,
		"spread": 6.5, "sx": 0.8, "sy": 1.0, "pscale": 1.5,
		"near": [[-4.3, -1.6, 10, 1, 0.6, 0.8, 1.35, 8], [4.5, -0.6, 9.5, 0.4, 1, 1.1, 1.5, 2], [-4.9, 4.4, 8, 0.8, -0.5, 2.0, 1.15, 5], [5.2, 4.6, 7.0, 1, 1, 0.6, 1.1, 3]]})
	await save(vp, "portrait_bg")
	vp = scene({"size": Vector2i(1840, 860), "cam": Vector3(-5.2, 3.4, 19), "look": Vector3(-4.4, 3.3, 0), "fov": 34.0, "seed": 6, "hit": 1.0, "half": 14, "rows": 2, "fly": 46,
		"spread": 7.0, "sx": 1.1, "sy": 0.8, "pscale": 1.3,
		"near": [[4.4, 0.2, 7, 1, 0.6, 0.8, 1.2, 2], [4.2, 6.2, 6, 0.4, 1, 1.1, 0.9, 5], [-12.6, 0.4, 5, 0.6, 1, 0.7, 1.2, 8]]})
	await save(vp, "wide_bg")
	vp = scene({"size": Vector2i(3840, 1240), "cam": Vector3(-3, 4.6, 24), "look": Vector3(-3, 4.4, 0), "fov": 30.0, "seed": 9, "hit": 4.0, "half": 22, "rows": 2, "fly": 90,
		"spread": 10.0, "sx": 1.6, "sy": 0.72, "pscale": 1.35, "sparks": 700,
		"near": [[10.4, 2.2, 8, 1, 0.6, 0.8, 1.3, 2], [12.2, 6.4, 5, 0.4, 1, 1.1, 1.1, 5], [-13.0, 1.2, 6, 0.6, 1, 0.7, 1.3, 8], [-3.5, 1.0, 9, 1, 0.3, 0.9, 1.0, 1]]})
	await save(vp, "hero_bg")
	vp = scene({"size": Vector2i(1024, 1024), "cam": Vector3(0, 2.6, 15), "look": Vector3(0, 2.4, 0), "fov": 40.0, "seed": 12, "half": 5, "rows": 1, "fly": 26, "spread": 3.4,
		"sx": 1.0, "sy": 0.9, "pscale": 1.2, "piece": false, "themes": [0, 1, 12, 8, 10]})
	await save(vp, "icon_bg")
	await logo(["BAKETRIS"], Vector2i(2560, 900), "logo_line", 13.6, 0.5)
	await logo(["BAKE", "TRIS"], Vector2i(1700, 1500), "logo_two", 8.4, 0.35)
	await logo(["B"], Vector2i(1100, 1200), "logo_b", 4.6, 0.25)
	quit()
