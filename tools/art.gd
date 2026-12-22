extends SceneTree
## Renders the layers of the Steam library art from the game's own blocks (needs a display);
## tools/compose_art.py puts them together.
##   godot --path . -s tools/art.gd -- --fresh --nofocus OUTDIR [portrait,wide,hero,icon,logo]

const FIRE := Color("ff8a1e")
var out := ""
var rng := RandomNumberGenerator.new()

func frames(n: int) -> void:
	for k in n:
		await process_frame

## Pieces let fall into a well w wide till it is h high, as a careful player would: [[kind, rot, x, y], ...]
func pack(w: int, h: int, slot := -1) -> Array:
	var g := {}
	var top := PackedInt32Array()
	top.resize(w)
	if slot >= 0:
		top[slot] = 999
	var out_ := []
	var last := -1
	for n in w * h:
		var best := []
		var bs := 1e9
		var kinds := [rng.randi() % 7, rng.randi() % 7, rng.randi() % 7]
		for t: int in kinds:
			for r in 4:
				var cl: PackedInt32Array = Rules.CELLS[t][r]
				for x in range(-3, w):
					var y := -99
					var ok := true
					for q in range(0, 8, 2):
						var c := x + cl[q]
						if c < 0 or c >= w or top[c] == 999:
							ok = false
							break
						y = maxi(y, top[c] + cl[q + 1])
					if not ok:
						continue
					var holes := 0
					var hi := 0
					for q in range(0, 8, 2):
						var under := true
						for q2 in range(0, 8, 2):
							under = under and not (cl[q2] == cl[q] and cl[q2 + 1] > cl[q + 1])
						if under:
							holes += y - cl[q + 1] - top[x + cl[q]]
						hi += y - cl[q + 1]
					var s := holes * 30.0 + hi + rng.randf() * 1.5 + (6.0 if t == last else 0.0)
					if s < bs:
						bs = s
						best = [t, r, x, y]
		if best.is_empty() or best[3] >= h:
			break
		last = best[0]
		out_.append(best)
		var cl: PackedInt32Array = Rules.CELLS[best[0]][best[1]]
		for q in range(0, 8, 2):
			top[best[2] + cl[q]] = maxi(top[best[2] + cl[q]], best[3] - cl[q + 1] + 1)
	return out_


## What a theme's blocks are made of here: mesh, material, and what draws them.
func stuff(r: Node3D, t: int, n: int, fire := false) -> BlockBuf:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = Themes.block_mesh(t)
	m.instance_count = n
	var mat := Themes.shader_mat("art_fire") if fire else Themes.block_material(t, 0.0)
	if t == 2 and not fire:                                    # glowing metal: only the fire's colours
		var warm := PackedVector3Array()
		for h: String in ["ff5208", "ff8a10", "ff3c08", "ffa41c", "ff6a0c", "ff2e0a", "ff7a10"]:
			var c := Color(h).srgb_to_linear()
			warm.append(Vector3(c.r, c.g, c.b))
		mat.set_shader_parameter("pals", warm)
	mat.set_shader_parameter("join", m.mesh.get_meta("join"))
	mat.set_shader_parameter("way", Joins.PIECE)
	mat.set_shader_parameter("bk_who", 0)
	mat.set_shader_parameter("sink", Vector4(0.02, 0.005, 0.03, 0.5))
	mat.set_shader_parameter("hot_col", Vector4(1.0, 0.30, 0.04, 1.0))
	mat.set_shader_parameter("crev", 0.75)
	mat.set_shader_parameter("lights", 1.5 if t == 0 else 0.4)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.material_override = mat
	r.add_child(mi)
	return BlockBuf.new(m)


## One whole piece, its middle at at.
func piece(bb: BlockBuf, t: int, r: int, at: Vector3, b := Basis(), dim := 1.0, hot := 0.0, nbs := PackedInt32Array()) -> void:
	var cl: PackedInt32Array = Rules.CELLS[t][r]
	var w: Array = BoardView.WELD[t][r]
	var mid := middle(t, r)
	for k in range(0, 8, 2):
		var nb: int = w[0][k >> 1]
		if not nbs.is_empty():
			nb |= nbs[k >> 1]
		bb.add(Transform3D(b, at + b * (Vector3(cl[k], -cl[k + 1], 0) - mid)), t, dim, fmod(t * 0.31 + at.x * 0.177 + 9.0, 1.0), nb, hot, w[1][k >> 1])


func middle(t: int, r: int) -> Vector3:
	var cl: PackedInt32Array = Rules.CELLS[t][r]
	var m := Vector3.ZERO
	for k in range(0, 8, 2):
		m += Vector3(cl[k], -cl[k + 1], 0) * 0.25
	return m


func glow(r: Node3D, size: Vector2, at: Vector3, col: Color, power: float, shape := 2) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = Themes.shader_mat("glow", {"col": col, "power": power, "shape": shape, "beat_k": 0.0, "heat_k": 0.0})
	m.position = at
	r.add_child(m)
	return m


func pillar(r: Node3D, size: Vector2, at: Vector3, power: float, wide: float, sd: float) -> void:
	var q := QuadMesh.new()
	q.size = size
	var m := MeshInstance3D.new()
	m.mesh = q
	m.material_override = Themes.shader_mat("art_pillar", {"power": power, "wide": wide, "seed_": sd, "tile": Vector2(size.x * 0.42, size.y * 0.30)})
	m.position = at + Vector3(0, size.y * 0.5, 0)
	r.add_child(m)


## The world of a picture: camera, backdrop, light. o: size, cam, look, fov, hit (where it strikes), night (how dark it is round it).
func world(o: Dictionary) -> Array:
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
	env.ambient_light_color = Color("5a4a9a")
	env.ambient_light_energy = 0.55
	var sky := Sky.new()
	sky.sky_material = Themes.shader_mat("sky_flat", {"top": Color("4a38a0"), "mid": Color("7a3a5a"), "low": Color("ff8a2a")})
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new()
	we.environment = env
	r.add_child(we)
	var cam := Camera3D.new()
	cam.fov = o.fov
	r.add_child(cam)
	cam.look_at_from_position(o.cam, o.look)
	cam.make_current()
	var hit: Vector3 = o.hit
	var fwd: Vector3 = (o.look - o.cam).normalized()
	var dist := 75.0
	var hgt: float = 2.0 * dist * tan(deg_to_rad(o.fov) * 0.5) * 1.06
	var asp: float = float(o.size.x) / o.size.y
	var bq := QuadMesh.new()
	bq.size = Vector2(hgt * asp, hgt)
	var bg := MeshInstance3D.new()
	bg.mesh = bq
	var uv := cam.unproject_position(hit) / Vector2(o.size)
	bg.material_override = Themes.shader_mat("art_bg", {"at": (uv - Vector2(0.5, 0.5)) / 1.06 + Vector2(0.5, 0.5), "aspect": asp, "seed_": float(o.get("seed", 3)), "night": o.get("night", 1.0)})
	r.add_child(bg)
	bg.position = o.cam + fwd * dist
	bg.basis = cam.basis
	Themes._omni(r, Color("ff7a24"), 4.0, hit + Vector3(0, 0.4, 2.4), 10.0)
	Themes._omni(r, Color("ff5a1a"), 3.0, hit + Vector3(0, 6, -2.0), 18.0)
	Themes._sun(r, Color("7a86ff"), 1.5, Vector3(-20, 150, 0), false)
	Themes._sun(r, Color("ffe6d4"), 0.9, Vector3(-46, -26, 0), true)
	return [vp, r, cam]


## Four lines going up at once: a white hot bar driven into the slot of a stack of whole pieces, those beside
## it already molten, those above thrown.
## o: also w, h (the stack), lean, fly, spread, near, bar (its size)
func scene(o: Dictionary) -> SubViewport:
	var wo := world(o)
	var vp: SubViewport = wo[0]
	var r: Node3D = wo[1]
	var hit: Vector3 = o.hit
	var cool := stuff(r, 0, 1600)
	var molten := stuff(r, 2, 800)
	var fire := stuff(r, 2, 16, true)
	var w: int = o.w
	var slot: int = o.slot
	var ps := pack(w, o.h, slot)
	var full := {}
	for p: Array in ps:
		var cl: PackedInt32Array = Rules.CELLS[p[0]][p[1]]
		for q in range(0, 8, 2):
			full[Vector2i(p[2] + cl[q], p[3] - cl[q + 1])] = true
	var taken: Array[Vector2] = []                             # where one hangs in the air already
	for p: Array in ps:
		var cl: PackedInt32Array = Rules.CELLS[p[0]][p[1]]
		var at := Vector3(p[2] - slot + hit.x, p[3] + 0.5 - o.h, 0) + middle(p[0], p[1])
		var near := 99.0
		var nbs := PackedInt32Array()
		for q in range(0, 8, 2):
			var c := Vector2i(p[2] + cl[q], p[3] - cl[q + 1])
			near = minf(near, Vector2(absf(c.x - slot) - 0.5, maxf(0.0, (hit.y - 2.0 - (c.y + 0.5 - o.h)) * 0.8)).length())
			nbs.append((1 if full.has(c + Vector2i(0, 1)) else 0) + (2 if full.has(c + Vector2i(0, -1)) else 0) + (4 if full.has(c + Vector2i(-1, 0)) else 0) + (8 if full.has(c + Vector2i(1, 0)) else 0))
		var side := signf(at.x - hit.x)
		var up := clampf((at.y - hit.y + 2.5) / 5.0, 0.0, 1.0)              # those above are thrown
		var push: float = clampf(1.0 - (absf(at.x - hit.x) - 1.0) / float(o.get("reach", 5.0)), 0.0, 1.0) * up * float(o.get("lean", 1.0))
		var b := Basis(Vector3.BACK, -side * push * (0.35 + rng.randf() * 0.35)) * Basis(Vector3(0.6, 1, 0).normalized(), (rng.randf() - 0.5) * 1.1 * push)
		at += Vector3(side * push * (0.7 + 1.1 * up), push * (0.5 + 1.8 * rng.randf()), push * (rng.randf() * 1.6 - 0.2))
		if push > 0.02:
			nbs = PackedInt32Array()
			taken.append(Vector2(at.x, at.y))
		var deep := clampf(-at.y - 1.0, 0.0, 7.0) * 0.5
		if near < 1.6 + rng.randf() * 0.7:
			piece(molten, p[0], p[1], at, b, 0.95, floorf(deep * 0.5) + clampf(0.12 - near * 0.06, 0.0, 0.12), nbs)
		else:
			piece(cool, p[0], p[1], at, b, 1.15, floorf(deep) + clampf(0.34 - near * 0.10, 0.0, 0.3), nbs)
	var n: int = o.get("fly", 12)
	for k in n:                                                # whole ones in the air
		var at := Vector3.ZERO
		var rr := 0.0
		var free := false
		for tries in 30:
			var a: float = lerpf(0.25, PI - 0.25, (k + 0.15 + 0.7 * rng.randf()) / n)
			rr = 5.0 + rng.randf() * o.get("spread", 6.0)
			at = hit + Vector3(cos(a) * rr * o.get("sx", 1.0), 1.0 + sin(a) * rr * o.get("sy", 1.0), (rng.randf() - 0.5) * 6.0)
			free = absf(a - PI / 2) > 0.30 and not taken.any(func(q: Vector2) -> bool: return q.distance_to(Vector2(at.x, at.y)) < 3.3)
			if free:
				break
		if not free:
			continue
		taken.append(Vector2(at.x, at.y))
		var b := Basis(Vector3.BACK, rng.randf() * TAU) * Basis(Vector3(rng.randf() - 0.5, rng.randf() - 0.5, 0.0).normalized(), (rng.randf() - 0.5) * 1.8)
		var hot := rr < 7.0
		piece(molten if hot else cool, k % 7, 0, at, b, 0.9 if hot else 1.0, 0.04 if hot else 0.02)
	for q: Array in o.get("near", []):                         # and a few close by: x, y, z, kind, turn, yaw, pitch, molten
		var b := Basis(Vector3.BACK, q[4]) * Basis(Vector3.UP, q[5]) * Basis(Vector3.RIGHT, q[6])
		piece(molten if q[7] else cool, q[3], 0, Vector3(q[0], q[1], q[2]), b, 1.0, 0.2 if q[7] else 0.0)
	var s: float = o.get("bar", 1.0)
	var bb := Basis(Vector3.UP, o.get("bar_yaw", 0.0)).scaled(Vector3.ONE * s)
	piece(fire, 0, 1, hit + Vector3(0, 1.5 * s - 1.7, 0.30), bb)
	cool.flush()
	molten.flush()
	fire.flush()
	# the fire over it, and its light
	var ph: float = o.get("pillar", 22.0)
	pillar(r, Vector2(ph * 0.52, ph), hit + Vector3(0, -2.0, -1.3), 0.55, 0.36, 3.0 + rng.randf())
	pillar(r, Vector2(ph * 0.30, ph * 0.8), hit + Vector3(0, -1.2, 1.0), 0.16, 0.36, 8.0 + rng.randf())
	glow(r, Vector2(15, 15), hit + Vector3(0, 0.4, 1.4), Color("ff7a24"), 0.14)
	glow(r, Vector2(26, 2.6), hit + Vector3(0, -0.4, 1.6), Color("ffb060"), 0.16)
	bits(r, o, hit)
	return vp


## Sparks streaming out, and crumbs.
func bits(r: Node3D, o: Dictionary, hit: Vector3) -> void:
	var sm := MultiMesh.new()
	sm.transform_format = MultiMesh.TRANSFORM_3D
	sm.use_colors = true
	sm.mesh = QuadMesh.new()
	sm.instance_count = o.get("sparks", 420)
	for i in sm.instance_count:
		var a := rng.randf() * PI * 1.1 - 0.15
		var rr := 1.6 + pow(rng.randf(), 0.7) * 15.0
		var dir := Vector3(cos(a), sin(a) * 1.05 + 0.1, (rng.randf() - 0.4) * 0.8).normalized()
		var p := hit + dir * rr
		var x := dir.cross((o.cam - p).normalized()).normalized()
		var ln := 0.2 + pow(rng.randf(), 2.0) * 1.2
		var th := 0.025 + rng.randf() * 0.06
		sm.set_instance_transform(i, Transform3D(Basis(x * th, dir * ln, x.cross(dir) * th), p))
		sm.set_instance_color(i, Color("ff5a14").lerp(Color("ffe0a0"), rng.randf()).srgb_to_linear())
	var si := MultiMeshInstance3D.new()
	si.multimesh = sm
	si.material_override = Themes.shader_mat("art_spark", {"power": 1.5})
	si.custom_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 90, 120))
	r.add_child(si)
	var cm := MultiMesh.new()
	cm.transform_format = MultiMesh.TRANSFORM_3D
	cm.use_colors = true
	cm.mesh = BlockMesh.rock(4, Vector3.ONE, 0.7, 5)
	cm.instance_count = o.get("crumbs", 110)
	for i in cm.instance_count:
		var a := rng.randf() * PI
		var rr := 2.2 + rng.randf() * 11.0
		var b := Basis(Vector3(rng.randf(), rng.randf(), 1).normalized(), rng.randf() * TAU).scaled(Vector3.ONE * (0.04 + pow(rng.randf(), 3.0) * 0.20))
		cm.set_instance_transform(i, Transform3D(b, hit + Vector3(cos(a) * rr, sin(a) * rr * 1.1, (rng.randf() - 0.35) * 8.0)))
		cm.set_instance_color(i, Themes.palette(0)[i % 7].darkened(0.35))
	var ci := MultiMeshInstance3D.new()
	ci.multimesh = cm
	ci.material_override = Themes.shader_mat("chunk", {"emis": 0.05, "metal": 0.2, "rough": 0.6})
	ci.custom_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 90, 120))
	r.add_child(ci)


## The icon: the name's B standing in the fire, and dark whole pieces at its foot.
func icon(o: Dictionary) -> SubViewport:
	var wo := world(o)
	var r: Node3D = wo[1]
	var bb := stuff(r, 0, 80)
	for q: Array in o.pieces:                                  # x, y, z, kind, rot, turn, yaw, hot
		piece(bb, q[3], q[4], Vector3(q[0], q[1], q[2]), Basis(Vector3.UP, q[6]) * Basis(Vector3.BACK, q[5]), 1.0, q[7])
	bb.flush()
	pillar(r, Vector2(13, 16), Vector3(0, -7.0, -3.0), 0.6, 0.42, 4.2)
	glow(r, Vector2(17, 17), Vector3(0, -0.5, -2.0), Color("ff5a1a"), 0.30)
	return wo[0]


func save(vp: SubViewport, name: String, boom: Vector3) -> void:
	RenderingServer.global_shader_parameter_set("boom_at", Vector4(boom.x, boom.y, boom.z, 0.22))
	RenderingServer.global_shader_parameter_set("boom_col", Vector4(1.0, 0.42, 0.10, 1.0))
	RenderingServer.global_shader_parameter_set("armed", 0.0)
	RenderingServer.global_shader_parameter_set("heat", 1.6)
	RenderingServer.global_shader_parameter_set("beat", 0.4)
	await frames(3)
	RenderingServer.global_shader_parameter_set("armed", 0.0)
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
	var args := OS.get_cmdline_user_args()
	out = args[2]
	var only: PackedStringArray = args[3].split(",") if args.size() > 3 else PackedStringArray()
	var want := func(n: String) -> bool: return only.is_empty() or only.has(n)
	await frames(2)
	if want.call("portrait"):
		await save(scene({"size": Vector2i(1200, 1800), "cam": Vector3(0.6, 3.2, 24), "look": Vector3(0, 3.6, 0), "fov": 42.0, "seed": 4, "hit": Vector3(0, -0.4, 0),
			"w": 15, "slot": 7, "h": 9, "fly": 13, "spread": 4.5, "sx": 0.72, "sy": 1.0, "bar": 1.15,
			"near": [[-4.0, -4.4, 9, 5, 0.5, 0.5, -0.3, false], [4.3, -3.6, 9.5, 2, -0.7, -0.6, 0.3, false]]}), "portrait_bg", Vector3(0, -0.4, 1.5))
	if want.call("wide"):
		await save(scene({"size": Vector2i(1840, 860), "cam": Vector3(-5.2, 2.4, 19), "look": Vector3(-4.4, 2.6, 0), "fov": 34.0, "seed": 6, "night": 0.8, "hit": Vector3(1.6, 0.2, 0),
			"w": 32, "slot": 19, "h": 7, "fly": 13, "spread": 4.0, "sx": 1.1, "sy": 0.8, "bar": 1.1, "pillar": 18.0,
			"near": [[4.6, -0.6, 7, 2, 0.8, 0.5, 0.3, false], [-12.0, -0.6, 5, 5, 0.6, 0.5, 0.7, false]]}), "wide_bg", Vector3(1.6, 0.2, 1.5))
	if want.call("hero"):
		await save(scene({"size": Vector2i(3840, 1240), "cam": Vector3(-3, 3.4, 24), "look": Vector3(-3, 3.8, 0), "fov": 30.0, "seed": 9, "night": 0.62, "hit": Vector3(7.5, -0.2, 0),
			"w": 60, "slot": 40, "h": 8, "fly": 16, "spread": 5.0, "sx": 1.2, "sy": 0.8, "bar": 1.15, "sparks": 600, "pillar": 22.0,
			"near": [[11.4, -1.2, 8, 2, 0.8, 0.6, 0.3, false], [-14.0, 0.0, 6, 5, 0.6, 0.6, 0.7, false]]}), "hero_bg", Vector3(7.5, -0.2, 1.5))
	if want.call("icon"):
		await save(icon({"size": Vector2i(1536, 1536), "cam": Vector3(0, 0.6, 22), "look": Vector3(0, 0, 0), "fov": 38.2, "seed": 12, "hit": Vector3(0, -1.0, 0), "night": 1.35,
			"pieces": [[-3.1, -3.75, 0.8, 5, 0, 0.16, 0.34, 0.1], [3.1, -3.7, 0.8, 4, 0, -0.14, -0.34, 0.1], [-0.2, -6.4, 0.6, 0, 0, 0.0, 0.0, 0.0],
				[-6.4, 1.6, -1.0, 6, 0, 0.9, 0.5, 0.0], [6.4, 2.2, -1.0, 2, 0, -0.6, -0.5, 0.0], [-5.8, -6.2, 0.0, 3, 0, 0.0, 0.2, 0.0], [5.4, -6.4, 0.0, 1, 0, 0.0, -0.2, 0.0]]}), "icon_bg", Vector3(0, 0, 4))
	if want.call("logo"):
		await logo(["BAKETRIS"], Vector2i(2560, 900), "logo_line", 13.6, 0.5)
		await logo(["BAKE", "TRIS"], Vector2i(1700, 1500), "logo_two", 8.4, 0.35)
		await logo(["B"], Vector2i(1100, 1200), "logo_b", 4.6, 0.25)
	quit()
