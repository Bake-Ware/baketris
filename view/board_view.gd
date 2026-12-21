class_name BoardView
extends Node3D
## The game in 3D: the well, the blocks, the falling piece, the blasts, the effects and
## the camera. Follows a Session; holds no rules.

const MAX_BLOCKS := 440
const FOV := 50.0
const CAM_D := 24.4
const CAM_Y := 10.5
const MORPH_T := 1.3                # s: one theme into the next, in play
const MORPH_QUICK := 0.45           # ... under the wizard's cursor
const TAKES := [4, 6, 4, 7, 1, 7, 0, 5, 7, 1, 4, 0, 0, 3, 2, 1, 5, 2, 7, 4]      # how each of the first twenty comes (morph.gdshader's kinds)
const DIVE := 0.12                  # s the smash takes to the floor
## Portrait: the hold and the next above the well, side by side; what is framed (x, y extents).
const PORTRAIT_PANELS := [[Vector3(-3.95, 23.15, -1.0), Vector2(3.3, 2.9)], [Vector3(1.95, 23.15, -1.0), Vector2(7.5, 2.9)]]
const PORTRAIT_FRAME := Rect2(-6.25, -0.9, 12.5, 28.6)
const MENU_FRAME := Rect2(-6.4, -1.0, 18.4, 23.0)          # on its side, in the menus: the well and its next panel
## The full-screen passes LIGHT turns off: each 0.9 ms or more at a phone's 1080x2400 on this PC's
## GPU (tests/perf_phone.gd); the rest cost a quarter of a millisecond or less.
const LIGHT_PASSES := ["OILS", "WITCHCRAFT", "CHRISTMAS", "ALIEN WORLD", "KAIJU", "CATHEDRAL", "BAKERY", "HALLOWEEN", "TOYBOX"]
const TABLE_FRONT := 7.0            # how far in front of the well the surroundings come (a table pushes them behind)
const CHARGE_SHAKE := 0.085          # how far a charged hold's piece shakes (cells, at its size)
const SPARK_FLAGS := GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY | GPUParticles3D.EMIT_FLAG_COLOR | GPUParticles3D.EMIT_FLAG_CUSTOM
const HEAT_COL := [Color("36d6e7"), Color("36d6e7"), Color("f7c948"), Color("ff5c3c")]

var ses: Session
var theme := -1
var pal: Array[Color] = []          # linear
var pal_ui: Array[Color] = []
var tdata := {}
var fx_now := {}
var built := {}                     # theme -> what prepare() made
var we := WorldEnvironment.new()
var vp: SubViewport                 # the 3D is drawn here, and its picture on the screen through the theme's pass
var screen: TextureRect             # ... by this
var old_clip: Control               # while one theme turns into another: the well as the old one's pass shows it
var old_pass: TextureRect
var veil: ColorRect                 # ... and the old picture round it, being eaten
var snap: SubViewport               # ... which is kept here
var snap_pic: TextureRect
var hist: SubViewport               # the picture of a little while ago, for the passes that remember
var hist_t := 0.0
var morph_to := -1                  # the theme that is coming
var morph_k := 1.0                  # 0..1
var morph_dur := MORPH_T
var morph_hold := 0                 # frames until the old picture is kept
var morph_far := 30.0
var morph_mid := Callable()
var twins := {}                     # MultiMesh -> the one that draws the same blocks as the old theme's
var calm := true                    # nothing is being played: loading may hold a frame up
var ask_t := 0.0
var tasks := {}                     # theme -> the worker task putting it together
var done_q: Array = []
var done_m := Mutex.new()
var wanted: Array[int] = []
var trash: Array[Node] = []
var morph_from := -1
var warm_vp: SubViewport
var warm_we: WorldEnvironment
var warm_pass: TextureRect
const WARM_LAYER := 1 << 19             # (Compatibility) what only gl_vp's camera sees
const PARK_LAYER := 1 << 18             # and what nobody sees: waiting its turn to be drawn there
const GL_A_FRAME := 2                   # drawn there a frame (each new program compiles as it is drawn)
var gl_vp: SubViewport                  # Compatibility: a theme drawn once for real while it warms, small and unseen,
var gl_cam: Camera3D                    # so its programs are compiled then and not as it first shows
var time := 0.0
var heat_s := 0.0                   # the energy step, smoothed
var armed_s := 0.0
var beat := 0.0                     # set by main from the music
var menu_k := 1.0                   # 1: the menus' framing (the demo game in the part of the screen they leave), 0: play's
var menu_region := Rect2(0.6, 0, 0.4, 1)    # that part, as shares of the screen
var menu_c := Vector3(0, CAM_Y, 0)
var menu_d := CAM_D
var menu_sk := 1.0
var menu_to := 1.0
var backs_moved := false
var at_off := Vector3.ZERO             # effects: where the well they are for is (a table's)
var table_draw: RefCounted = null      # a table's wells, when there is one (TableDraw)
var frame_c := Vector3(0, CAM_Y, 0)    # what the game's camera looks at, and from how far
var frame_d := CAM_D
var scene_k := 1.0                     # the surroundings, made bigger with a camera farther back
var render_scale := 1.0                # the 3D drawn at this much of the screen's size (a phone's RENDER SCALE)
var light := false                     # GRAPHICS LIGHT: no shadows, no MSAA, half the particles, the heaviest passes off
var light_passes: Array = LIGHT_PASSES.map(func(n: String) -> int: return Themes.NAMES.find(n))
var msaa_full := Viewport.MSAA_2X
var portrait := false                  # a tall screen (a phone held upright): the well fills the height
var safe_px := Rect2()                 # the part of the screen out of the notch and the gesture bar (0..1)
var heat_over := -1                    # a table's: the hottest player's step (not ses's)
var armed_over := false
var show_ghost := true
var grab_k := 0.0                     # a finger holds the piece (touch): it lifts, its outline glows behind it
const LIFT := 0.5
const HALO := 1.26
var show_piece := true
var shake_m := 1.0
var post: ShaderMaterial

var cam := Camera3D.new()
var theme_root := Node3D.new()
var well_root := Node3D.new()
var stack_mm: MultiMeshInstance3D
var piece_mm: MultiMeshInstance3D
var ghost_mm: MultiMeshInstance3D
var mini_mm: MultiMeshInstance3D
var chunks: GeometryInstance3D          # GPUParticles3D, or Sprays where the Compatibility renderer draws
var sparks: GeometryInstance3D
var meter_mat: ShaderMaterial
var beams: Array[MeshInstance3D] = []
var rings := []                     # [node, t, dur, size]
var bars := []                      # [node, t, dur]
var trail := []                     # [node, t]
var light_pop: OmniLight3D
var panels: Array[MeshInstance3D] = []

var trauma := 0.0
var kick := Vector3.ZERO            # camera offset on a spring
var kick_v := Vector3.ZERO
var punch := 0.0
var wave_t := -1.0
var wave_k := 1.0
var wave_at := Vector2(0.5, 0.5)
var flash := 0.0
var flash_col := Color.WHITE
var aberr := 0.0
var row_off := PackedFloat32Array()
var row_t := 0.0
var vis: Array = []                 # where the blast's blocks are drawn
var sway_v := Vector3.ZERO          # the heavy sway: pitch, yaw, roll, on a slow spring
var sway_a := Vector3.ZERO
var lurch := Vector3.ZERO           # what stands round the well, thrown back
var lurch_v := Vector3.ZERO
var cracks_cb := Callable()         # (screen place) a block hit the glass
var dive := {}
var last_grid := PackedByteArray()
var dirty := true
var pvis := Vector2.ZERO            # where the piece is drawn
var plast := -2
var squash := 0.0
var warm_n := 0
var rng := RandomNumberGenerator.new()
var charges: Array[MeshInstance3D] = []   # a banked OVERDRIVE's arcs, one a charged hold slot shown (a table: one a seat)
var charge_n := 0                    # ... used this frame
var charge_keys := {}                # where they were last frame (a new one bursts)
var charge_keys_now := {}
var charge_spark := 0.0
var charge_on := 0.0                 # s a charged hold has been shown (the hum and the tick follow it)


func setup(s: Session, theme_: int) -> void:
	if paced and FileAccess.file_exists("res://web/theme_shaders.json"):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://web/theme_shaders.json"))
		theme_shaders = d if d is Dictionary else {}
	ses = s
	add_child(we)
	add_child(theme_root)
	add_child(well_root)
	cam.fov = FOV
	cam.near = 0.5
	cam.far = 150.0
	_screen_setup()
	cam.make_current()
	row_off.resize(Rules.H)
	stack_mm = _mm(MAX_BLOCKS)
	piece_mm = _mm(16)
	mini_mm = _mm(40)
	for m: MultiMeshInstance3D in [stack_mm, piece_mm, mini_mm]:
		var tw := _mm(m.multimesh.instance_count)
		tw.visible = false
		twins[m.multimesh] = tw
	ghost_mm = _mm(8)
	ghost_mm.multimesh.mesh = BlockMesh.rounded(0.47, 0.03, 1)
	ghost_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunks = _particles(1400, 1.15)
	sparks = _particles(1400, 0.75)
	sparks.set("draw_pass_1", QuadMesh.new())
	light_pop = OmniLight3D.new()
	light_pop.omni_range = 26
	light_pop.light_energy = 0
	light_pop.position = Vector3(0, 5, 5)
	add_child(light_pop)
	for k in 4:
		var b := MeshInstance3D.new()
		var q := QuadMesh.new()
		b.mesh = q
		b.material_override = Themes.shader_mat("beam")
		b.visible = false
		add_child(b)
		beams.append(b)
	for k in 5:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.982
		tm.outer_radius = 1.0
		tm.rings = 72
		tm.ring_segments = 4
		rings.append([_glow_node(tm, 0), 9.0, 1.0, 1.0])
	for k in 8:
		bars.append([_glow_node(QuadMesh.new(), 0), 9.0, 1.0])
	for k in 4:
		trail.append([_glow_node(QuadMesh.new(), 1), 9.0])
	ses.hard_dropped.connect(_on_hard)
	ses.locked.connect(_on_locked)
	ses.smashed.connect(_on_smash)
	ses.blast_started.connect(_on_blast)
	ses.blast_landed.connect(_on_landed)
	ses.landing_row.connect(_on_landing_row)
	ses.blast.glass_hit.connect(_on_glass)
	ses.zen_topped.connect(_on_zen_top)
	ses.energy_step.connect(_on_step)
	ses.overdrive_entered.connect(_on_overdrive)
	ses.ended.connect(_on_end)
	warm_vp = SubViewport.new()
	warm_vp.size = Vector2i(96, 60)
	warm_vp.own_world_3d = true
	warm_vp.msaa_3d = vp.msaa_3d
	warm_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var wc := Camera3D.new()
	warm_vp.add_child(wc)
	warm_we = WorldEnvironment.new()
	warm_vp.add_child(warm_we)
	add_child(warm_vp)
	set_theme(theme_)


## The 3D goes to a viewport of its own, and that onto the screen under the flat things, so a
## theme's full-screen pass never touches the HUD.
func _screen_setup() -> void:
	var main_vp := get_viewport()
	vp = SubViewport.new()
	vp.msaa_3d = main_vp.msaa_3d
	msaa_full = main_vp.msaa_3d
	vp.positional_shadow_atlas_size = main_vp.positional_shadow_atlas_size
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.gui_disable_input = true
	vp.handle_input_locally = false
	add_child(vp)
	vp.add_child(cam)
	main_vp.disable_3d = true
	snap = SubViewport.new()
	snap.disable_3d = true
	snap.gui_disable_input = true
	snap.render_target_update_mode = SubViewport.UPDATE_DISABLED
	snap_pic = _picture()
	snap.add_child(snap_pic)
	add_child(snap)
	hist = SubViewport.new()
	hist.disable_3d = true
	hist.gui_disable_input = true
	hist.render_target_update_mode = SubViewport.UPDATE_DISABLED
	hist.size = Vector2i(640, 400)
	var hp := _picture()
	hp.size = Vector2(640, 400)
	hist.add_child(hp)
	add_child(hist)
	var cl := CanvasLayer.new()
	cl.layer = 0
	add_child(cl)
	warm_pass = _picture()
	warm_pass.visible = false
	screen = _picture()
	old_clip = Control.new()
	old_clip.clip_contents = true
	old_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	old_clip.visible = false
	old_pass = _picture()
	old_clip.add_child(old_pass)
	veil = ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.visible = false
	veil.material = Themes.shader_mat("morph")
	for c: Control in [warm_pass, screen, old_clip, veil]:
		cl.add_child(c)
	main_vp.size_changed.connect(_resize)
	_resize()


func _picture() -> TextureRect:
	var t := TextureRect.new()
	t.texture = vp.get_texture()
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _resize() -> void:
	var px: Vector2i = (get_viewport() as Window).size if get_viewport() is Window else Vector2i(get_viewport().get_visible_rect().size)
	var ui := get_viewport().get_visible_rect().size
	if px.x < 16 or px.y < 16:
		px = Vector2i(ui)
	var k := minf(px.x / ui.x, px.y / ui.y)            # the picture's part of the window (all of it, but for a 32:9 screen's bars)
	px = Vector2i(roundi(ui.x * k), roundi(ui.y * k))
	var full := px
	px = Vector2i(maxi(16, roundi(px.x * render_scale)), maxi(16, roundi(px.y * render_scale)))
	vp.size = px
	px = full
	snap.size = px
	snap_pic.size = px
	for c: Control in [screen, old_pass, veil]:
		c.size = ui
	warm_pass.size = Vector2(2, 2)


## Where a place in the world is on the screen, in the flat things' coordinates.
func on_screen(at: Vector3) -> Vector2:
	if cam.is_position_behind(at):                  # (the first frame, before the camera has its place)
		return Vector2.ZERO
	return cam.unproject_position(at) / Vector2(vp.size) * get_viewport().get_visible_rect().size


func _glow_node(mesh: Mesh, shape: int) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = Themes.shader_mat("glow", {"shape": shape, "beat_k": 0.0, "heat_k": 0.0})
	n.visible = false
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _mm(n: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-25, -8, -12), Vector3(50, 60, 40))
	add_child(mi)
	return mi


func _particles(n: int, life: float) -> GeometryInstance3D:
	var p: Variant = Sprays.new() if RenderingServer.get_current_rendering_method() == "gl_compatibility" else GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.emitting = false
	p.one_shot = false
	p.explosiveness = 0.0
	p.fixed_fps = 0
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-40, -20, -30), Vector3(80, 70, 60))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


# -- the themes, loaded as they are wanted ------------------------------------------------------
## A few themes are in memory: the one that is on, the one it is turning into, the one wanted
## next. One is put together on a worker thread, goes into the scene a few nodes a frame, far
## outside the view, where the renderer compiles what it is drawn with in the background; when
## that has gone quiet it is drawn once into a tiny viewport (its sky, its lights), and is READY.
enum { SEEDING, WARMING, READY }
const RESIDENT := 4                 # themes kept; past that the longest unused goes
const SHADERS_KEPT := 40            # read shaders kept, used or not
const ADD_A_FRAME := 6              # nodes into the tree a frame
const FREE_A_FRAME := 5             # and out of memory
const ASK_MAX := 25.0               # s a shader may wait for a good moment
const QUIET := 10                   # frames without a new pipeline: they are compiled
## A browser (one thread): a theme's shaders are read one a frame before it is put together (read
## all at once they hold a frame up for a quarter of a second), and its nodes go in one a frame.
static var paced := OS.has_feature("web") and not OS.has_feature("threads")
static var theme_shaders := {}      # web/theme_shaders.json (tools/theme_shaders.gd): theme -> the shaders it reads


## Asks for a theme ahead of time. ready(t) tells when it can be shown without a hitch.
func want(t: int) -> void:
	wanted.erase(t)
	wanted.append(t)
	if wanted.size() > 2:
		wanted.pop_front()
	if built.has(t):
		built[t].used = Engine.get_process_frames()
	else:
		_begin()


## Two at a time are put together, the last asked for first.
func _begin() -> void:
	for k in range(wanted.size() - 1, -1, -1):
		var t := wanted[k]
		if tasks.size() < 2 and not built.has(t) and not tasks.has(t) and _shaders_in(t):
			tasks[t] = WorkerThreadPool.add_task(_assemble_task.bind(t))


func _shaders_in(t: int) -> bool:
	if not paced:
		return true
	if not Themes.has_batch(t):
		return false
	for p: String in theme_shaders.get(str(t), []):
		if not Themes.has_shader(p):
			return false
	return true


## (paced) One shader read for the theme wanted next.
func _read_a_shader() -> void:
	for k in range(wanted.size() - 1, -1, -1):
		var t := wanted[k]
		if built.has(t) or tasks.has(t):
			continue
		if not Themes.has_batch(t):
			Themes.batch(t)
			return
		for p: String in theme_shaders.get(str(t), []):
			if not Themes.has_shader(p):
				Themes.give(p)
				return


func _shaders_wanted() -> Array:
	var a := []
	if paced:
		for t: int in wanted:
			a.append_array(theme_shaders.get(str(t), []))
	return a


## Something is on its way in.
func loading() -> bool:
	for t: int in built:
		if built[t].state != READY:
			return true
	return not tasks.is_empty()


func ready_to_show(t: int) -> bool:
	return built.has(t) and built[t].state == READY


func _assemble_task(t: int) -> void:
	var b := _assemble(t)
	done_m.lock()
	done_q.append([t, b])
	done_m.unlock()


## Everything a theme is, made but not in the scene (any thread).
func _assemble(t: int) -> Dictionary:
	var b := {"root": Node3D.new(), "well": Node3D.new(), "used": 0, "state": SEEDING, "frames": 0, "quiet": 0, "count": -1, "seeds": []}
	b.data = Themes.build(t, b.root)
	b.mesh = Themes.block_mesh(t)
	b.stack = Themes.block_material(t, 0.0)
	b.piece = Themes.block_material(t, 1.0)
	b.mini = Themes.block_material(t, 0.35)
	b.ghost = Themes.shader_mat("ghost", {"light": 1.0 if Themes.light(t) else 0.0, "thick": b.data.get("ghost", 1.0), "ink": b.data.get("ghost_ink", Vector4.ZERO)})
	for k: String in b.data.get("block_params", {}):
		for m: ShaderMaterial in [b.stack, b.piece, b.mini]:
			m.set_shader_parameter(k, b.data.block_params[k])
	var fx: Dictionary = Themes.fx(t)
	b.fx = fx
	b.chunk_p = Themes.shader_mat("particle", {"grav": fx.grav, "drag": 0.5, "floor_y": -1.4, "spin": 10.0, "stretch": false})
	b.chunk_mesh = Themes.chunk_mesh(t)
	b.chunk_mesh.get_rid()
	b.chunk_m = Themes.shader_mat("chunk", {"emis": fx.emis, "metal": fx.metal, "rough": 0.45})
	b.spark_p = Themes.shader_mat("particle", {"grav": fx.sgrav, "drag": 2.0, "floor_y": -3.0, "stretch": true})
	b.spark_m = Themes.shader_mat("spark", {"power": fx.spower})
	_build_well(t, b)
	b.backs = b.root.get_children().filter(func(n: Node) -> bool: return n.has_meta("back"))
	for n: Node3D in b.backs:
		n.set_meta("at", n.transform)
	b.mats = [b.stack, b.piece, b.mini] + b.well_mats
	b.waiting = []                       # [parent, child]: to be put in, a few a frame
	for p: Node3D in [b.root, b.well]:
		for c in p.get_children():
			p.remove_child(c)
			b.waiting.append([p, c])
	return b


## Into the scene, out of sight.
func _admit(t: int, b: Dictionary) -> void:
	for n: Node3D in [b.root, b.well]:
		n.position = Vector3(0, -5000, 0)
	theme_root.add_child(b.root)
	well_root.add_child(b.well)
	for m: ShaderMaterial in [b.stack, b.piece, b.mini]:
		var mi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = b.mesh
		mm.instance_count = 1
		mi.multimesh = mm
		mi.material_override = m
		mi.position = Vector3(0, -5000, 0)
		add_child(mi)
		b.seeds.append(mi)
	b.used = Engine.get_process_frames()
	built[t] = b


func _add_some(b: Dictionary, n: int) -> void:
	while n > 0 and not b.waiting.is_empty():
		var w: Array = b.waiting.pop_front()
		(w[0] as Node3D).add_child(w[1])
		if w[1] is Light3D:
			w[1].set_meta("on", true)
			w[1].visible = false
		else:
			for l in w[1].find_children("*", "Light3D", true, false):
				l.set_meta("on", true)
				l.visible = false
		n -= 1


func _pipelines() -> int:
	var n := 0
	for m in [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += int(Performance.get_monitor(m))
	return n


## A frame's worth of loading and unloading.
func _pump(dt: float) -> void:
	var ask := Themes.next_asked()
	if ask != "":
		# when a held frame is not seen: no game on, or it is frozen for a hit anyway
		ask_t += dt
		if calm or ses.hitstop > 0.0 or ask_t > ASK_MAX:
			ask_t = 0.0
			Themes.give(ask)
	done_m.lock()
	var d: Array = done_q.pop_front() if not done_q.is_empty() else []
	done_m.unlock()
	if d:
		WorkerThreadPool.wait_for_task_completion(tasks[d[0]])
		tasks.erase(d[0])
		if built.has(d[0]):
			_discard(d[1])
		else:
			_admit(d[0], d[1])
	if paced:
		_read_a_shader()
	_begin()
	for t: int in built:
		var b: Dictionary = built[t]
		match b.state:
			SEEDING:
				if not b.waiting.is_empty():
					_add_some(b, 1 if paced else ADD_A_FRAME)
					b.quiet = 0
					continue
				var c := _pipelines()
				b.quiet = b.quiet + 1 if c == b.count else 0
				b.count = c
				b.frames += 1
				if b.quiet >= QUIET:
					b.state = WARMING
					b.frames = 0
					_warm_up(b)
				break                            # one at a time
			WARMING:
				b.frames += 1
				if gl_vp and _gl_more(b):
					b.frames = 0
				if b.frames >= 4:
					_admitted(b)
				break
	for k in FREE_A_FRAME:
		if trash.is_empty():
			break
		var n: Node = trash.pop_back()
		if is_instance_valid(n):
			n.queue_free()
	if tasks.is_empty():
		Themes.trim(SHADERS_KEPT, _shaders_wanted())
	if tasks.is_empty() and built.size() > RESIDENT:
		var old := -1
		for t: int in built:
			if t != theme and t != morph_from and t != morph_to and not wanted.has(t) and built[t].state == READY and (old < 0 or built[t].used < built[old].used):
				old = t
		if old >= 0:
			_discard(built[old])
			built.erase(old)


## Drawn once, small, in a world of its own: the sky and the passes only its environment has.
func _warm_up(b: Dictionary) -> void:
	if warm_vp == null:
		return
	warm_we.environment = b.data.env
	if b.data.get("pass"):
		warm_pass.material = b.data.pass
		warm_pass.visible = true
	warm_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_gl_warm(b, true)


## (Compatibility) The theme where it will be, its lights on, all of it on WARM_LAYER, which only
## gl_cam sees; drawn once. on = false puts it all back.
func _gl_warm(b: Dictionary, on: bool) -> void:
	if gl_vp == null:
		gl_vp = SubViewport.new()
		gl_vp.size = Vector2i(160, 100)
		gl_vp.world_3d = vp.world_3d
		gl_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		gl_cam = Camera3D.new()
		gl_cam.cull_mask = WARM_LAYER
		gl_vp.add_child(gl_cam)
		add_child(gl_vp)
		cam.cull_mask &= ~WARM_LAYER
	var all: Array = []
	for n: Node3D in [b.root, b.well]:
		all.append_array(n.find_children("*", "VisualInstance3D", true, false))
	all.append_array(b.seeds)
	b.gl_list = []
	b.gl_i = 0
	for v: VisualInstance3D in all:
		if on:
			v.set_meta("layers0", v.layers)
			v.layers = WARM_LAYER if v is Light3D else PARK_LAYER
			if not v is Light3D:
				b.gl_list.append(v)
			if v is Light3D:
				v.set_meta("mask0", v.light_cull_mask)
				v.light_cull_mask = WARM_LAYER
				if v.has_meta("on"):
					v.visible = true
		elif v.has_meta("layers0"):
			v.layers = v.get_meta("layers0")
			v.remove_meta("layers0")
			if v is Light3D:
				v.light_cull_mask = v.get_meta("mask0")
				v.remove_meta("mask0")
				if v.has_meta("on"):
					v.visible = false
	if on:
		for n: Node3D in [b.root, b.well]:
			n.position = Vector3.ZERO
		for s: Node3D in b.seeds:
			s.position = Vector3.ZERO
		gl_cam.global_transform = cam.global_transform
		gl_cam.fov = cam.fov
		gl_cam.near = cam.near
		gl_cam.far = cam.far
		gl_cam.environment = b.data.env              # its own fog and sky: the programs it will use
		_gl_more(b)
	elif gl_cam:
		gl_cam.environment = null


## (Compatibility) The next few of a warming theme drawn in gl_vp. False when all have been.
func _gl_more(b: Dictionary) -> bool:
	if not b.has("gl_list") or b.gl_i >= (b.gl_list as Array).size():
		return false
	for k in GL_A_FRAME:
		if b.gl_i < (b.gl_list as Array).size():
			var v: VisualInstance3D = b.gl_list[b.gl_i]
			if is_instance_valid(v):
				v.layers = WARM_LAYER
			b.gl_i += 1
	gl_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	return true


func _admitted(b: Dictionary) -> void:
	if gl_vp:
		_gl_warm(b, false)
	if warm_we:
		warm_we.environment = null
	if warm_pass:
		warm_pass.visible = false
	for s: Node in b.seeds:
		s.queue_free()
	b.seeds = []
	for n: Node3D in [b.root, b.well]:
		n.visible = false
		n.position = Vector3.ZERO
		for l in n.find_children("*", "Light3D", true, false):
			if l.has_meta("on"):
				l.visible = true
	b.state = READY


func _discard(b: Dictionary) -> void:
	for s: Node in b.seeds:
		trash.append(s)
	for w: Array in b.waiting:
		trash.append(w[1])
	b.waiting = []
	for n: Node3D in [b.root, b.well]:
		trash.append(n)
		if n.is_inside_tree():
			n.visible = false
		for c in n.get_children():
			trash.append(c)
	b.data.tick = []


## A theme at once, whatever it costs (the first one; the tests).
func prepare(t: int) -> void:
	if tasks.has(t):
		while not WorkerThreadPool.is_task_completed(tasks[t]):
			var ask := Themes.next_asked()
			if ask != "":
				Themes.give(ask)
			OS.delay_msec(1)
		WorkerThreadPool.wait_for_task_completion(tasks[t])
		tasks.erase(t)
		done_m.lock()
		for d: Array in done_q:
			if d[0] == t:
				done_q.erase(d)
				_admit(t, d[1])
				break
		done_m.unlock()
	elif not built.has(t):
		_admit(t, _assemble(t))
	var b: Dictionary = built[t]
	if b.state != READY:
		_add_some(b, 1 << 20)
		_admitted(b)


## A theme on, at once.
func set_theme(t: int, warm := false) -> void:
	_morph_end()
	prepare(t)
	if built.has(theme):
		built[theme].root.visible = false
		built[theme].well.visible = false
		if table_draw != null:
			table_draw.call("hide", built[theme])
	_wear(t)
	screen.material = _pass()
	if post:
		post.set_shader_parameter("crt", tdata.post)
		post.set_shader_parameter("vignette", tdata.vignette)
	if warm:
		_warm()


func _wear(t: int) -> void:
	theme = t
	var b: Dictionary = built[t]
	b.used = Engine.get_process_frames()
	fx_now = b.fx
	b.root.visible = true
	b.well.visible = table_draw == null
	if table_draw != null:
		table_draw.call("wear", b)
	pal.clear()
	pal_ui = Themes.palette(t)
	for c in pal_ui:
		pal.append(c.srgb_to_linear())
	tdata = b.data
	if tdata.get("hist", 0.0) > 0.0:
		(tdata.pass as ShaderMaterial).set_shader_parameter("hist", hist.get_texture())
	we.environment = tdata.env
	for m: MultiMeshInstance3D in [stack_mm, piece_mm, mini_mm]:
		m.multimesh.mesh = b.mesh
	stack_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if tdata.get("no_shadow", false) else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	stack_mm.material_override = b.stack
	piece_mm.material_override = b.piece
	mini_mm.material_override = b.mini
	ghost_mm.material_override = b.ghost
	chunks.set("process_material", b.chunk_p)
	chunks.set("draw_pass_1", b.chunk_mesh)
	chunks.material_override = b.chunk_m
	sparks.set("process_material", b.spark_p)
	sparks.material_override = b.spark_m
	panels = b.panels
	meter_mat = b.meter
	_light_theme(b)
	dirty = true


# -- one theme into another ------------------------------------------------------------------
## The picture as it is is kept (a frame), then everything is the new theme's: the old picture
## lies over what stands round the well and is eaten from the piece outwards; in the well, which
## stays as live as ever, each block goes through a ball into the other theme's block as the
## front comes past it, and the well's own parts change along it.
func morph(t: int, dur := MORPH_T) -> void:
	if t == theme and morph_to < 0:
		return
	if morph_k < 1.0:
		_morph_end()
	morph_to = t
	morph_dur = dur
	morph_hold = 2
	snap_pic.material = screen.material
	snap.render_target_update_mode = SubViewport.UPDATE_ONCE


func morphing() -> bool:
	return morph_to >= 0 or morph_k < 1.0


func _morph_begin() -> void:
	var t := morph_to
	morph_to = -1
	if t == theme or not ready_to_show(t):
		return
	morph_from = theme
	morph_k = 0.0
	var old: Dictionary = built[theme]
	old.root.visible = false
	var g := ses.game
	var c := Vector3(0, 10, 0) if table_draw == null else frame_c
	if table_draw == null and g.cur >= 0 and show_piece and menu_k < 0.5:
		c = Vector3(pvis.x + 2.0 - 5.0, pvis.y - 0.5, 0)
	var at := on_screen(c) / get_viewport().get_visible_rect().size
	RenderingServer.global_shader_parameter_set("morph_c", Vector4(c.x, c.y, at.x, at.y))
	for m: MultiMeshInstance3D in [stack_mm, piece_mm, mini_mm]:
		var tw: MultiMeshInstance3D = twins[m.multimesh]
		tw.multimesh.mesh = old.mesh
		tw.material_override = m.material_override
		tw.visible = true
	old_pass.material = screen.material
	_wear(t)
	screen.material = _pass()
	for b: Array in [[old, -1.0], [built[t], 1.0]]:
		for m: ShaderMaterial in b[0].mats:
			m.set_shader_parameter("role", b[1])
	var vm := veil.material as ShaderMaterial
	vm.set_shader_parameter("snap", snap.get_texture())
	vm.set_shader_parameter("kind", tdata.get("take", TAKES[t] if t < TAKES.size() else 0))
	vm.set_shader_parameter("col", Themes.ui(t, "accent"))
	var vs := get_viewport().get_visible_rect().size
	var unit := absf(on_screen(Vector3(0, 11, 0)).y - on_screen(Vector3(0, 10, 0)).y) / vs.y
	vm.set_shader_parameter("unit", unit)
	vm.set_shader_parameter("aspect", vs.x / vs.y)
	var far := 0.0
	for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		far = maxf(far, ((q - at) * Vector2(vs.x / vs.y, 1.0)).length())
	morph_far = far / unit + 5.0
	if vm.get_shader_parameter("kind") == 6:
		morph_far = maxf(morph_far, 1.5 / unit)
	veil.visible = true
	old_clip.visible = old_pass.material != screen.material
	if warm_n == 0:
		_ring(c + Vector3(0, 0, -0.8), 20.0, 0.8, Themes.ui(t, "accent"))
	_morph_step(0.0)


func _morph_step(dt: float) -> void:
	if morph_hold > 0:
		morph_hold -= 1
		if morph_hold == 0:
			_morph_begin()
		return
	if morph_k >= 1.0:
		return
	morph_k = minf(1.0, morph_k + minf(dt, 0.033) / morph_dur)
	RenderingServer.global_shader_parameter_set("morph_r", morph_far * pow(morph_k, 1.35))
	var vs := get_viewport().get_visible_rect().size
	var p0 := on_screen(Vector3(-5.6, 20.9, 0.6))
	var p1 := on_screen(Vector3(5.5, -0.6, 0.6))
	if table_draw != null:
		p0 = Vector2.ZERO
		p1 = Vector2.ZERO
		old_clip.visible = false
	(veil.material as ShaderMaterial).set_shader_parameter("wells", table_draw.call("rects") if table_draw != null else [])
	(veil.material as ShaderMaterial).set_shader_parameter("nwells", table_draw.call("count") if table_draw != null else 0)
	(veil.material as ShaderMaterial).set_shader_parameter("well_rect", Vector4(p0.x / vs.x, p0.y / vs.y, p1.x / vs.x, p1.y / vs.y))
	var r := Rect2(p0, p1 - p0)
	if old_clip.visible:                       # the old theme's pass over the well, shrinking away from the piece
		var keep := r.size.y * clampf(1.0 - morph_k * 2.4, 0.0, 1.0)
		old_clip.visible = keep > 1.0
		old_clip.position = r.position
		old_clip.size = Vector2(r.size.x, keep)
		old_pass.position = -r.position
	if post and built.has(morph_from):
		var od: Dictionary = built[morph_from].data
		post.set_shader_parameter("crt", lerpf(od.post, tdata.post, morph_k))
		post.set_shader_parameter("vignette", lerpf(od.vignette, tdata.vignette, morph_k))
	if morph_k >= 1.0:
		_morph_end()


func _morph_end() -> void:
	morph_hold = 0
	morph_to = -1
	morph_k = 1.0
	if morph_from < 0:
		return
	for t: int in [morph_from, theme]:
		if built.has(t):
			for m: ShaderMaterial in built[t].mats:
				m.set_shader_parameter("role", 0.0)
	if built.has(morph_from) and morph_from != theme:
		built[morph_from].well.visible = false
		built[morph_from].root.visible = false
		if table_draw != null:
			table_draw.call("hide", built[morph_from])
	for m: MultiMesh in twins:
		twins[m].visible = false
	RenderingServer.global_shader_parameter_set("morph_r", 1000.0)
	veil.visible = false
	old_clip.visible = false
	morph_from = -1
	if post:
		post.set_shader_parameter("crt", tdata.post)
		post.set_shader_parameter("vignette", tdata.vignette)


## Draws one of everything that only shows in a bang, unseen, so its pipelines are built
## with the theme and not in the middle of the first one.
func _warm() -> void:
	for p: GeometryInstance3D in [chunks, sparks]:
		_emit(p, Vector3(0, 10, -0.4), Vector3.ZERO, 0.002, 0.1, Color.BLACK)
	for n: Array in [rings[0], bars[0], trail[0]]:
		n[0].visible = true
		(n[0].material_override as ShaderMaterial).set_shader_parameter("power", 0.0)
	warm_n = 4


func _build_well(theme: int, built_: Dictionary) -> void:
	var well_root: Node3D = built_.well
	var tdata: Dictionary = built_.data
	var panels: Array[MeshInstance3D] = []
	built_.panels = panels
	var w: Dictionary = tdata.well
	var f: Dictionary = tdata.frame
	var q := QuadMesh.new()
	q.size = Vector2(10, 20)
	var back := MeshInstance3D.new()
	back.mesh = q
	back.material_override = Themes.shader_mat("well_back", w)
	back.position = Vector3(0, 10, -0.56)
	well_root.add_child(back)
	# something for the blocks' shadows to fall on, drawn under the lines
	var mat := Themes.shader_mat("frame", f)
	built_.well_mats = [back.material_override, mat]
	var parts := [[Vector3(0.42, 21.2, 1.5), Vector3(-5.24, 10.1, 0)], [Vector3(0.42, 21.2, 1.5), Vector3(5.24, 10.1, 0)],
		[Vector3(11.4, 0.5, 1.9), Vector3(0, -0.28, 0)]]
	match theme:
		0:
			parts += [[Vector3(0.7, 0.5, 1.9), Vector3(-5.3, 20.7, 0)], [Vector3(0.7, 0.5, 1.9), Vector3(5.3, 20.7, 0)], [Vector3(12.4, 0.35, 2.4), Vector3(0, -0.7, 0)]]
		1:
			parts = [[Vector3(0.12, 21.2, 0.12), Vector3(-5.12, 10.1, 0.5)], [Vector3(0.12, 21.2, 0.12), Vector3(5.12, 10.1, 0.5)],
				[Vector3(0.12, 21.2, 0.12), Vector3(-5.12, 10.1, -0.5)], [Vector3(0.12, 21.2, 0.12), Vector3(5.12, 10.1, -0.5)],
				[Vector3(10.36, 0.12, 0.12), Vector3(0, -0.1, 0.5)], [Vector3(10.36, 0.12, 0.12), Vector3(0, -0.1, -0.5)]]
		4:
			parts = []
			for k in 22:
				for s in [-1, 1]:
					parts.append([Vector3(0.44, 0.88, 1.2), Vector3(s * 5.26, -0.3 + k, 0)])
			for k in 11:
				parts.append([Vector3(0.88, 0.44, 1.2), Vector3(k - 5.0, -0.26, 0)])
	if tdata.has("frame_only"):
		parts = tdata.frame_only
	parts += tdata.get("frame_parts", [])
	for p: Array in parts:
		var mi := MeshInstance3D.new()
		mi.mesh = BlockMesh.rounded(0.5, 0.12, 2) if theme in [3, 5, 6, 11] or tdata.get("soft_frame", false) else BlockMesh.box(Vector3.ONE)
		mi.scale = p[0]
		mi.position = p[1]
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		well_root.add_child(mi)
	# the hold and next panels, behind their pieces
	for d: Array in [[Vector3(-9.12, 19.0, -1.0), Vector2(5.28, 4.08)], [Vector3(9.12, 13.95, -1.0), Vector2(5.28, 14.17)]]:
		var pq := QuadMesh.new()
		pq.size = d[1]
		var pm := StandardMaterial3D.new()
		pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pm.albedo_color = Themes.ui(theme, "panel")
		pm.albedo_color.a = 0.86
		var pn := MeshInstance3D.new()
		pn.mesh = pq
		pn.material_override = pm
		pn.position = d[0]
		pn.set_meta("wide", [d[0], d[1]])
		pn.set_meta("tall", PORTRAIT_PANELS[panels.size()])
		pn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		well_root.add_child(pn)
		panels.append(pn)
		_place_panel(pn)
	# the energy meter, a tube up the left of the well
	var cy := CylinderMesh.new()
	cy.top_radius = 0.15
	cy.bottom_radius = 0.15
	cy.height = 18.0
	cy.radial_segments = 10
	var meter_mat := Themes.shader_mat("meter")
	built_.meter = meter_mat
	var m := MeshInstance3D.new()
	m.mesh = cy
	m.position = Vector3(-5.85, 10, 0.2)
	m.material_override = meter_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	well_root.add_child(m)


# -- the frame ------------------------------------------------------------------------------
func update(dt: float, playing: bool) -> void:
	time += dt
	_pump(dt)
	heat_s = lerpf(heat_s, float(ses.heat if heat_over < 0 else heat_over), 1.0 - exp(-dt * 4.0))
	var arm := ses.armed() if heat_over < 0 else armed_over
	armed_s = move_toward(armed_s, 1.0 if arm else 0.0, dt * 4.0)
	RenderingServer.global_shader_parameter_set("heat", heat_s)
	RenderingServer.global_shader_parameter_set("beat", beat)
	RenderingServer.global_shader_parameter_set("armed", armed_s)
	for f: Callable in tdata.tick:
		f.call(time, heat_s, beat)
	if table_draw == null:
		meter_mat.set_shader_parameter("fill", ses.energy.e if ses.settings.energy else 0.0)
	for pn in panels:
		pn.visible = table_draw == null and (portrait or menu_k < 0.5 or pn != panels[0])     # (on its side the hold panel is under the menus)
	if tdata.get("hist", 0.0) > 0.0:
		hist_t -= dt
		if hist_t <= 0.0:
			hist_t = tdata.hist
			hist.render_target_update_mode = SubViewport.UPDATE_ONCE
	if table_draw != null and tdata.get("pass"):
		(tdata.pass as ShaderMaterial).set_shader_parameter("wells", table_draw.call("rects"))
		(tdata.pass as ShaderMaterial).set_shader_parameter("hold_r", Vector4.ZERO)
		(tdata.pass as ShaderMaterial).set_shader_parameter("next_r", Vector4.ZERO)
		(tdata.pass as ShaderMaterial).set_shader_parameter("nwells", table_draw.call("count"))
	elif tdata.get("pass") and (tdata.pass as ShaderMaterial).get_shader_parameter("nwells"):
		(tdata.pass as ShaderMaterial).set_shader_parameter("nwells", 0)
	if tdata.get("pass_well", false) and table_draw == null:           # the pass wants to know where the well is
		var vs := get_viewport().get_visible_rect().size
		var p0 := on_screen(Vector3(-5.05, 20.6, 0.5)) / vs
		var p1 := on_screen(Vector3(5.05, 0.0, 0.5)) / vs
		(tdata.pass as ShaderMaterial).set_shader_parameter("well", Vector4(p0.x, p0.y, p1.x, p1.y))
		for k in 2:
			var pr := panel_rect(k)
			(tdata.pass as ShaderMaterial).set_shader_parameter(["hold_r", "next_r"][k], Vector4(pr.position.x / vs.x, pr.position.y / vs.y, pr.end.x / vs.x, pr.end.y / vs.y))
	_effects(dt)
	charge_n = 0
	charge_keys_now = {}
	if table_draw != null:
		table_draw.call("draw", dt, playing)
	else:
		_stack(dt)
		_piece(dt, playing)
	_charge_end(dt)
	_camera(dt)


func _effects(dt: float) -> void:
	if warm_n > 0:
		warm_n -= 1
		if warm_n == 0:
			for n: Array in [rings[0], bars[0], trail[0]]:
				n[0].visible = false
		return
	for r: Array in rings:
		if r[1] < r[2]:
			r[1] += dt
			var k: float = minf(1.0, r[1] / r[2])
			r[0].visible = k < 1.0
			r[0].scale = Vector3.ONE * lerpf(0.3, r[3], 1.0 - pow(1.0 - k, 3.0))
			(r[0].material_override as ShaderMaterial).set_shader_parameter("power", 1.5 * pow(1.0 - k, 2.4))
	for b: Array in bars:
		if b[1] < b[2]:
			b[1] += dt
			var k: float = clampf(b[1] / b[2], 0.0, 1.0)
			b[0].visible = k < 1.0
			b[0].scale = Vector3(10.0 + 6.0 * k, 1.0 * (1.0 - k) + 0.02, 1)
			(b[0].material_override as ShaderMaterial).set_shader_parameter("power", 2.6 * (1.0 - k))
	for t: Array in trail:
		if t[1] < 0.2:
			t[1] += dt
			t[0].visible = t[1] < 0.2
			(t[0].material_override as ShaderMaterial).set_shader_parameter("power", 1.1 * (1.0 - t[1] / 0.2))
	light_pop.light_energy = maxf(0.0, light_pop.light_energy - dt * 26.0)
	flash = maxf(0.0, flash - dt * 4.2)
	aberr = maxf(0.0, aberr - dt * 2.2)
	if wave_t >= 0.0:
		wave_t += dt * 1.5
		if wave_t > 1.0:
			wave_t = -1.0
	_morph_step(dt)
	if post:
		post.set_shader_parameter("flash", flash)
		post.set_shader_parameter("flash_col", flash_col)
		post.set_shader_parameter("aberr", aberr + 0.15 * maxf(0.0, heat_s - 2.0) * beat)
		post.set_shader_parameter("wave", wave_t)
		post.set_shader_parameter("wave_at", wave_at)
		post.set_shader_parameter("wave_k", wave_k)


func _put(mm: MultiMesh, n: int, xf: Transform3D, c: Color, seed_: float) -> void:
	var d := Color(c.r, c.g, c.b, seed_)
	mm.set_instance_transform(n, xf)
	mm.set_instance_custom_data(n, d)
	if morph_from >= 0 and twins.has(mm):
		var tw: MultiMesh = twins[mm].multimesh
		tw.set_instance_transform(n, xf)
		tw.set_instance_custom_data(n, d)


func _stack(dt: float) -> void:
	var g := ses.game.grid
	var flying := ses.blast.used > 0
	if not dive.is_empty():
		_dive(dt)
	if row_t > 0:
		row_t = maxf(0.0, row_t - dt)
		dirty = true
	if not (dirty or flying or not dive.is_empty() or g != last_grid):
		return
	last_grid = g.duplicate()
	dirty = flying or row_t > 0 or not dive.is_empty()
	var mm := stack_mm.multimesh
	var n := 0
	var hide := {}
	if not dive.is_empty():
		for i: int in dive.cells:
			hide[i] = true
		for h: Array in dive.hit:
			if h.size() < 3 and n < MAX_BLOCKS:
				_put(mm, n, Transform3D(Basis(), Blast.cell_pos(h[0])), pal[h[1] - 1], fmod(h[0] * 0.377, 1.0))
				n += 1
	# rows above a clear hang for a moment, then fall
	var fall := 0.0
	if row_t > 0:
		fall = 1.0 - pow(clampf((0.26 - row_t - 0.09) / 0.15, 0.0, 1.0), 2.0)
	for i in (0 if flying else g.size()):
		var v := g[i]
		if v == 0 or hide.has(i):
			continue
		if n >= MAX_BLOCKS:
			break
		var p := Blast.cell_pos(i)
		if fall > 0:
			p.y += row_off[i / Rules.W] * fall
		_put(mm, n, Transform3D(Basis(), p), pal[v - 1], fmod(i * 0.377, 1.0))
		n += 1
	if flying:
		var bl := ses.blast
		var soft := bl.kind == Blast.SOFT
		var sc := sqrt(clampf(1.0 - bl.t / bl.t_max, 0.0, 1.0)) if soft else 1.0
		if vis.size() < bl.used:
			vis.resize(bl.used)
		var ease_ := 1.0 - exp(-dt * 24.0)
		for b in bl.used:
			if n >= MAX_BLOCKS:
				break
			if bl.state[b] == Blast.GONE:
				continue
			var x := bl.xf(b)
			if soft:
				x.basis = x.basis.scaled(Vector3.ONE * maxf(sc, 0.01))
			elif bl.state[b] == Blast.LANDED and vis[b] is Transform3D:
				# from where it touched down into its cell; and down as rows under it go
				var was: Transform3D = vis[b]
				x = Transform3D(Basis(was.basis.orthonormalized().get_rotation_quaternion().slerp(_square(was.basis), ease_)), was.origin.lerp(x.origin, ease_))
			vis[b] = x
			_put(mm, n, x, pal[bl.colors[b] - 1], fmod(b * 0.377, 1.0))
			n += 1
	_count(mm, n)


func _count(mm: MultiMesh, n: int) -> void:
	mm.visible_instance_count = n
	if morph_from >= 0:
		twins[mm].multimesh.visible_instance_count = n


static func _square(b: Basis) -> Quaternion:
	# the nearest orientation square to the axes (a cube looks the same in all of them)
	var q := b.orthonormalized()
	var xm := q.x.abs().max_axis_index()
	var nx := Vector3.ZERO
	nx[xm] = signf(q.x[xm])
	var ya := q.y.abs()
	ya[xm] = -1.0
	var ym := ya.max_axis_index()
	var ny := Vector3.ZERO
	ny[ym] = signf(q.y[ym]) if q.y[ym] != 0 else 1.0
	return Basis(nx, ny, nx.cross(ny)).get_rotation_quaternion()


func _cells(mm: MultiMesh, n: int, t: int, r: int, at: Vector3, scl: float, dim := 1.0, basis := Basis()) -> int:
	var cl: PackedInt32Array = Rules.CELLS[t][r]
	var c := pal[t] * dim
	for k in range(0, 8, 2):
		var off := basis * (Vector3(cl[k], -cl[k + 1], 0) * scl)
		_put(mm, n, Transform3D(basis.scaled(Vector3.ONE * scl), at + off), c, fmod(t * 0.31 + k * 0.17, 1.0))
		n += 1
	return n


## A held piece's outline: the ghost's (the theme's own) a size bigger, behind the lifted blocks.
func halo(mm: MultiMesh, n: int, t: int, r: int, at: Vector3, k: float) -> int:
	var cl: PackedInt32Array = Rules.CELLS[t][r]
	var c := pal[t] * (1.6 + 0.3 * sin(time * 9.0))
	for j in range(0, 8, 2):
		_put(mm, n, Transform3D(Basis().scaled(Vector3.ONE * lerpf(1.0, HALO, k)), at + Vector3(cl[j], -cl[j + 1], 0)), c, 0.37 + j * 0.11)
		n += 1
	return n


## A piece shown beside the well, centred on at. charged: a banked OVERDRIVE is on it (the hold slot's):
## it shakes, flickers bright, and the arcs crackle over it.
func _mini(mm: MultiMesh, n: int, t: int, at: Vector3, scl: float, dim := 1.0, charged := false) -> int:
	var cl: PackedInt32Array = Rules.CELLS[t][0]
	var c := Vector3.ZERO
	for k in range(0, 8, 2):
		c += Vector3(cl[k], -cl[k + 1], 0) / 4.0
	var b := Basis(Vector3.UP, sin(time * 0.9 + at.y) * 0.22 + 0.0) * Basis(Vector3.RIGHT, 0.12)
	if charged:
		_charge(at, scl)
		at += Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.5)) * CHARGE_SHAKE * scl
		b = Basis(Vector3.BACK, rng.randf_range(-0.06, 0.06)) * b
		dim *= 1.0 + 0.55 * maxf(0.0, rng.randf() * 1.6 - 0.6)          # now and then a flash
	# centre on the bounding box, not the mean
	var lo := Vector2(9, 9)
	var hi := Vector2(-9, -9)
	for k in range(0, 8, 2):
		lo = lo.min(Vector2(cl[k], -cl[k + 1]))
		hi = hi.max(Vector2(cl[k], -cl[k + 1]))
	var mid := (lo + hi) * 0.5
	return _cells(mm, n, t, 0, at - b * (Vector3(mid.x, mid.y, 0) * scl), scl, dim, b)


## The arcs over a charged hold slot's piece (at its centre), and sparks off it.
func _charge(at: Vector3, scl: float) -> void:
	if charge_n >= charges.size():
		var q := MeshInstance3D.new()
		q.mesh = QuadMesh.new()
		q.material_override = Themes.shader_mat("charge", {"seed": float(charges.size()) * 0.37 + 0.11})
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q)
		charges.append(q)
	var q := charges[charge_n]
	charge_n += 1
	var size := Vector2(4.6, 3.4) * scl
	(q.mesh as QuadMesh).size = size
	q.position = at + Vector3(0, 0, 1.2 * scl)
	q.visible = true
	var m := q.material_override as ShaderMaterial
	var hot := Themes.ui(theme, "hot")
	m.set_shader_parameter("col", hot)
	m.set_shader_parameter("core_k", 0.0 if Themes.UI[theme].has("hud") else 1.0)
	m.set_shader_parameter("half_size", size * 0.5)
	var key := Vector3i(roundi(at.x * 4.0), roundi(at.y * 4.0), 0)
	charge_keys_now[key] = true
	if not charge_keys.has(key):                     # charged just now: a burst
		for i in (14 if light else 28):
			var a := rng.randf() * TAU
			var sp := 6.0 + rng.randf() * 10.0
			sparks.call("emit_particle", Transform3D(Basis(), at + Vector3(cos(a), sin(a), 0) * 0.5 * scl), Vector3(cos(a) * sp, sin(a) * sp, rng.randf() * 6.0),
				hot.lerp(Color.WHITE, rng.randf() * 0.6).srgb_to_linear(), Color(0.12, 0.0, 0.35 + rng.randf() * 0.25, rng.randf()), SPARK_FLAGS)
	if rng.randf() < charge_spark:                   # now and then one spits off
		var a := rng.randf() * TAU
		var p := at + Vector3(cos(a) * size.x * 0.36, sin(a) * size.y * 0.36, 0.3)
		sparks.call("emit_particle", Transform3D(Basis(), p), Vector3(cos(a), sin(a), 0.3) * (2.5 + rng.randf() * 5.0),
			hot.lerp(Color.WHITE, 0.3 + rng.randf() * 0.5).srgb_to_linear(), Color(0.07 + rng.randf() * 0.05, 0.0, 0.18 + rng.randf() * 0.2, rng.randf()), SPARK_FLAGS)


## The charged hold slots not shown this frame lose their arcs.
func _charge_end(dt: float) -> void:
	for i in range(charge_n, charges.size()):
		charges[i].visible = false
	charge_keys = charge_keys_now
	charge_spark = clampf(dt * (9.0 if light else 18.0), 0.0, 1.0)
	charge_on = charge_on + dt if charge_n > 0 else 0.0


func _piece(dt: float, playing: bool) -> void:
	var g := ses.game
	var mm := piece_mm.multimesh
	var n := 0
	var gm := ghost_mm.multimesh
	gm.visible_instance_count = 0
	for b in beams:
		b.visible = false
	squash = maxf(0.0, squash - dt * 9.0)
	if not show_piece:
		_count(mm, 0)
		_count(mini_mm.multimesh, 0)
		return
	if g.cur >= 0 and not g.over and not g.topped and dive.is_empty() and ses.blast.used == 0:
		var want := Vector2(g.px, g.py)
		if plast != g.pieces * 8 + g.cur:
			plast = g.pieces * 8 + g.cur
			pvis = want
		pvis = pvis.lerp(want, 1.0 - exp(-dt * 45.0))
		if pvis.distance_to(want) > 3.0:
			pvis = want
		grab_k = move_toward(grab_k, 1.0 if ses.grabbed else 0.0, dt * 9.0)
		n = _cells(mm, n, g.cur, g.rot, Vector3(pvis.x + 0.5 - 5.0, pvis.y + 0.5, LIFT * grab_k), 1.0, 1.0 + 0.3 * grab_k)
		if playing:
			var cl: PackedInt32Array = Rules.CELLS[g.cur][g.rot]
			if ses.armed():
				# where it will go through
				var done := {}
				var bi := 0
				for k in range(0, 8, 2):
					var col := g.px + cl[k]
					if done.has(col):
						continue
					done[col] = true
					var top := 0.0
					for j in range(0, 8, 2):
						if cl[j] == cl[k]:
							top = maxf(top, g.py - cl[j + 1])
					var b := beams[bi]
					bi += 1
					b.visible = true
					(b.mesh as QuadMesh).size = Vector2(1, maxf(0.1, top))
					b.position = Vector3(col + 0.5 - 5.0, top * 0.5, 0.56)
				var fy := g.floor_y()
				if show_ghost:
					_cells(gm, 0, g.cur, g.rot, Vector3(g.px + 0.5 - 5.0, fy + 0.5, 0), 1.0)
					gm.visible_instance_count = 4
			elif show_ghost:
				var gy := g.ghost_y()
				if gy != g.py:
					_cells(gm, 0, g.cur, g.rot, Vector3(g.px + 0.5 - 5.0, gy + 0.5, 0), 1.0)
					gm.visible_instance_count = 4
			if grab_k > 0.05:
				var ng := gm.visible_instance_count
				gm.visible_instance_count = halo(gm, ng, g.cur, g.rot, Vector3(pvis.x + 0.5 - 5.0, pvis.y + 0.5, 0.05), grab_k)
	if not dive.is_empty():
		n = _cells(mm, n, dive.type, dive.rot, Vector3(dive.x + 0.5 - 5.0, dive.y + 0.5, 0), 1.0)
	_count(mm, n)
	mm = mini_mm.multimesh
	n = 0
	if portrait:
		if g.hold >= 0:
			n = _mini(mm, n, g.hold, Vector3(-3.95, 22.85, 0), 0.6, 0.35 if g.hold_used else 1.0, ses.bank)
		for k in mini(3, g.queue.size()):
			n = _mini(mm, n, g.queue[k], Vector3(-0.45 + k * 2.45, 22.85, 0), 0.6 if k == 0 else 0.5)
	else:
		if g.hold >= 0 and menu_k < 0.5:
			n = _mini(mm, n, g.hold, Vector3(-8.75, 18.2, 0), 0.74, 0.35 if g.hold_used else 1.0, ses.bank)
		for k in mini(5, g.queue.size()):
			n = _mini(mm, n, g.queue[k], Vector3(8.75, 18.3 - k * 2.45 - (0.15 if k else 0.0), 0), 0.74 if k == 0 else 0.6)
	_count(mm, n)


func _dive(dt: float) -> void:
	dive.t += dt
	var k := clampf(dive.t / DIVE, 0.0, 1.0)
	dive.y = lerpf(dive.from, dive.to, k * k * 0.6 + k * 0.4)
	var bottom: float = dive.y - 2.0
	for h: Array in dive.hit:
		if h.size() < 3 and (h[0] / Rules.W >= bottom or k >= 1.0):
			h.append(true)
			_shatter(Blast.cell_pos(h[0]), pal_ui[h[1] - 1], 6, 4, 16.0, Vector3(0, 4, 6))
	if k >= 1.0 and not dive.hit_floor:
		dive.hit_floor = true
		_smash_impact()
	if dive.t > DIVE + 0.06:
		dive = {}
		dirty = true


# -- the camera ------------------------------------------------------------------------------
## RENDER SCALE and GRAPHICS (a phone's): how big the 3D is drawn, and FULL or LIGHT.
func set_graphics(scale: float, light_: bool) -> void:
	render_scale = clampf(scale, 0.3, 1.0)
	_resize()
	if light_ == light:
		return
	light = light_
	vp.msaa_3d = Viewport.MSAA_DISABLED if light else msaa_full
	for p: GeometryInstance3D in [chunks, sparks]:
		p.set("amount", 600 if light else 1400)
	for b: Dictionary in built.values():
		_light_theme(b)
	if built.has(theme):
		screen.material = _pass()


## A theme's lights: their shadows off in LIGHT.
func _light_theme(b: Dictionary) -> void:
	if not b.has("lights"):
		var ls: Array = []
		for root_: Node in [b.root, b.well]:
			for n: Node in root_.find_children("*", "Light3D", true, false):
				n.set_meta("shadow", (n as Light3D).shadow_enabled)
				ls.append(n)
		b.lights = ls
	for l: Light3D in b.lights:
		if is_instance_valid(l):
			l.shadow_enabled = l.get_meta("shadow", false) and not light


## The full-screen pass that is on: the theme's, unless LIGHT has it off.
func _pass() -> Material:
	if light and light_passes.has(theme):
		return null
	return tdata.get("pass")


## Upright or on its side: where the well's parts go and what the camera frames.
func set_portrait(on: bool, safe := Rect2(0, 0, 1, 1)) -> void:
	portrait = on
	safe_px = safe
	for b: Dictionary in built.values():
		for pn: MeshInstance3D in b.get("panels", []):
			_place_panel(pn)
	if table_draw == null:
		frame()
	dirty = true


func _place_panel(pn: MeshInstance3D) -> void:
	var d: Array = pn.get_meta("tall" if portrait else "wide")
	pn.position = d[0]
	(pn.mesh as QuadMesh).size = d[1]


## The menus are drawn over a game playing (the demo): it is framed straight on, as in play, in
## the part of the screen the menus leave (on its side the right, upright the top).
func set_menu_region(r: Rect2) -> void:
	menu_region = r
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / vs.y
	var fit := 2.0 * tan(deg_to_rad(FOV * 0.5))
	var f := PORTRAIT_FRAME if portrait else MENU_FRAME
	var sp := Rect2(r.position, r.size.max(Vector2(0.05, 0.05)))
	var d := maxf(f.size.y / 0.95 / (fit * sp.size.y), f.size.x / 0.95 / (fit * aspect * sp.size.x))
	var up := (0.5 - (sp.position.y + sp.size.y * 0.5)) * d * fit
	var right := ((sp.position.x + sp.size.x * 0.5) - 0.5) * d * fit * aspect
	menu_c = Vector3(f.get_center().x - right, f.get_center().y - up, 0)
	menu_d = d
	menu_sk = d / CAM_D


## The one well framed: as it always was, or (portrait) so that the well, the hold and next over
## it and the score's row over them fill the screen inside its safe part.
func frame() -> void:
	if not portrait:
		frame_c = Vector3(0, CAM_Y, 0)
		frame_d = CAM_D
		scene_k = 1.0
		return
	var vs := get_viewport().get_visible_rect().size
	var aspect := vs.x / vs.y                                # the whole screen's: the camera's angle is over all of it
	var fit := 2.0 * tan(deg_to_rad(FOV * 0.5))
	var r := PORTRAIT_FRAME
	var sp := Rect2(safe_px.position, safe_px.size.max(Vector2(0.05, 0.05)))
	# far enough that the frame, with a margin, fits in the safe part (a share of the screen's height and width)
	var d := maxf(r.size.y / 0.97 / (fit * sp.size.y), r.size.x / 0.97 / (fit * aspect * sp.size.x))
	# the frame's middle where the safe part's middle is: higher on the screen is higher in the world
	var full_h := d * fit
	var up := (0.5 - (sp.position.y + sp.size.y * 0.5)) * full_h
	frame_c = Vector3(r.get_center().x, r.get_center().y - up, 0)
	frame_d = d
	scene_k = d / CAM_D


func _camera(dt: float) -> void:
	menu_k = lerpf(menu_k, menu_to, 1.0 - exp(-dt * 3.5))
	if absf(menu_k - menu_to) < 0.002:
		menu_k = menu_to
	trauma = maxf(0.0, trauma - dt * 1.35)
	punch = lerpf(punch, 0.0, 1.0 - exp(-dt * 6.5))
	# the kick: a stiff spring
	var steps := maxi(1, ceili(dt / 0.008))
	for k in steps:
		var h := dt / steps
		kick_v += (-kick * 420.0 - kick_v * 24.0) * h
		kick += kick_v * h
		sway_v += (-sway_a * 95.0 - sway_v * 7.5) * h          # slow and heavy: about one and a half swings a second
		sway_a += sway_v * h
		lurch_v += (-lurch * 60.0 - lurch_v * 7.0) * h
		lurch += lurch_v * h
	var m := trauma * trauma * shake_m
	var sh := Vector3(_noise(1.0), _noise(2.0), _noise(3.0) * 0.6) * m * 0.75
	var sway := Vector3(sin(time * 0.37) * 0.35, sin(time * 0.29) * 0.15, 0) * (1.0 + heat_s * 0.35) * (0.0 if tdata.get("still", false) else 1.0)
	# play's framing, or the menus' (a table has only its own)
	var mk := smoothstep(0.0, 1.0, menu_k) if table_draw == null else 0.0
	var fc := frame_c.lerp(menu_c, mk)
	var fd := lerpf(frame_d, menu_d, mk)
	var sk := lerpf(scene_k, menu_sk, mk)
	var pos := fc + Vector3(0, 0.35, fd - heat_s * 0.14 - beat * heat_s * 0.05) + sway
	var look := fc
	cam.position = pos + sh + kick
	cam.fov = FOV * (1.0 - punch)
	cam.look_at(look + sh * 0.6 + kick * 0.5 * Vector3(1, 1, 0), Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, _noise(4.0) * m * 0.035 + sway_a.z)
	cam.rotate_object_local(Vector3.RIGHT, sway_a.x)
	cam.rotate_object_local(Vector3.UP, sway_a.y)
	theme_root.scale = Vector3.ONE * sk
	theme_root.position = lurch
	var moved := absf(sk - 1.0) > 0.001 or fc.distance_to(Vector3(0, CAM_Y, 0)) > 0.001
	if moved:
		# framed otherwise than the one well as it always was (a table, upright, the menus): the
		# surroundings as big round the middle as the camera is far; then, so that what stood beside
		# the one well does not stand in front of what is framed, all of it pushed away from the
		# camera and made bigger as it goes: it looks the same
		var p0 := lurch + fc - Vector3(0, CAM_Y, 0) * sk
		var eye := fc + Vector3(0, 0.35, fd)
		var away := fd / maxf(fd - TABLE_FRONT * sk, 1.0) if sk > 1.0001 else 1.0
		theme_root.scale = Vector3.ONE * sk * away
		theme_root.position = eye + (p0 - eye) * away
	cam.far = 150.0 * sk * (fd / maxf(fd - TABLE_FRONT * sk, 1.0) if sk > 1.0001 else 1.0)
	if backs_moved:                                    # (the menus' camera once turned the pictures behind: no more)
		backs_moved = false
		for n: Node3D in built[theme].backs if built.has(theme) else []:
			n.transform = n.get_meta("at")


func _noise(k: float) -> float:
	return sin(time * 41.0 + k * 17.0) * 0.6 + sin(time * 67.0 + k * 31.0) * 0.4


func add_trauma(t: float) -> void:
	trauma = minf(1.0, trauma + t * (1 + 0.25 * (ses.heat if heat_over < 0 else heat_over)) * (1.0 if shake_m > 0 else 0.0))


# -- effects ---------------------------------------------------------------------------------
func _emit(p: GeometryInstance3D, at: Vector3, vel: Vector3, size: float, life: float, c: Color) -> void:
	var f := GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY | GPUParticles3D.EMIT_FLAG_COLOR | GPUParticles3D.EMIT_FLAG_CUSTOM
	p.call("emit_particle", Transform3D(Basis(), at + at_off), vel, c.srgb_to_linear(), Color(size, 0.0, life, rng.randf()), f)


func _shatter(at: Vector3, c: Color, n: int, sp: int, speed: float, bias: Vector3) -> void:
	var fx: Dictionary = fx_now
	for k in n:
		var d := Vector3(rng.randf() - 0.5, rng.randf() - 0.35, rng.randf() - 0.3)
		_emit(chunks, at + d * 0.7, d * speed * (0.6 + rng.randf()) + bias, fx.size * (0.6 + rng.randf() * 0.9), 0.6 + rng.randf() * 0.4,
			c if k else c.lightened(0.5))
	for k in sp:
		var d := Vector3(rng.randf() - 0.5, rng.randf() - 0.4, rng.randf() - 0.3).normalized()
		_emit(sparks, at, d * speed * (0.8 + rng.randf() * 1.2) + bias * 0.5, 0.10 + rng.randf() * 0.12, 0.4 + rng.randf() * 0.6,
			Color(fx.spark).lerp(c, rng.randf() * 0.6))


func _ring(at: Vector3, size: float, dur: float, c: Color, flat := false) -> void:
	for r: Array in rings:
		if r[1] >= r[2]:
			r[1] = 0.0
			r[2] = dur
			r[3] = size
			r[0].position = at + at_off
			r[0].rotation = Vector3(0 if flat else PI / 2, 0, 0)
			(r[0].material_override as ShaderMaterial).set_shader_parameter("col", c)
			r[0].visible = true
			return


func _bar(row: float, c: Color, dur: float) -> void:
	for b: Array in bars:
		if b[1] >= b[2]:
			b[1] = 0.0
			b[2] = dur
			b[0].position = Vector3(0, row + 0.5, 0.62) + at_off
			(b[0].material_override as ShaderMaterial).set_shader_parameter("col", c)
			return


## Where the hold (0) or next (1) panel is on the screen now.
func panel_rect(i: int) -> Rect2:
	if i >= panels.size() or not is_instance_valid(panels[i]):
		return Rect2()
	var p := panels[i].position
	var h: Vector2 = (panels[i].mesh as QuadMesh).size * 0.5
	var a := on_screen(p + Vector3(-h.x, h.y, 0))
	var b := on_screen(p + Vector3(h.x, -h.y, 0))
	return Rect2(a, b - a)


func _screen(at: Vector3) -> Vector2:
	if cam.is_position_behind(at):
		return Vector2.ZERO
	return cam.unproject_position(at) / Vector2(vp.size)


func wave(at: Vector3, k: float) -> void:
	wave_t = 0.0
	wave_k = k
	wave_at = _screen(at + at_off)


func _on_hard(t: int, r: int, x: int, from: int, to: int) -> void:
	var dist := from - to
	add_trauma(0.26 + minf(dist, 20) * 0.013)
	kick_v += Vector3(0, -(9.0 + minf(dist, 20) * 0.55), -4.0) * shake_m
	squash = 1.0
	var cl: PackedInt32Array = Rules.CELLS[t][r]
	var low := {}
	var high := {}
	for k in range(0, 8, 2):
		low[cl[k]] = maxi(low.get(cl[k], -9), cl[k + 1])
		high[cl[k]] = mini(high.get(cl[k], 9), cl[k + 1])
	var ti := 0
	for c: int in low:
		var wx := x + c + 0.5 - 5.0
		var fy: float = to - low[c]
		for k in 5:
			var s := -1.0 if rng.randf() < 0.5 else 1.0
			_emit(chunks, Vector3(wx + s * 0.3, fy + 0.08, rng.randf() * 0.8 - 0.2), Vector3(s * (2 + rng.randf() * 6), 2 + rng.randf() * 6, rng.randf() * 7),
				fx_now.size * (0.3 + rng.randf() * 0.4), 0.3 + rng.randf() * 0.25, pal_ui[t] if k % 2 else Color("a8acb4"))
		for k in 3 + ses.heat:
			_emit(sparks, Vector3(wx, fy + 0.05, 0.4), Vector3((rng.randf() - 0.5) * 26, 3 + rng.randf() * 8, rng.randf() * 8), 0.09, 0.35 + rng.randf() * 0.3, Color(fx_now.spark))
		if dist > 1 and ti < trail.size():
			var top: float = from - high[c] + 1
			var bot: float = to - high[c] + 1
			var tr: Array = trail[ti]
			ti += 1
			tr[1] = 0.0
			var node: MeshInstance3D = tr[0]
			(node.mesh as QuadMesh).size = Vector2(0.96, maxf(0.1, top - bot))
			node.position = Vector3(wx, (top + bot) * 0.5, 0.1) + at_off
			(node.material_override as ShaderMaterial).set_shader_parameter("col", pal_ui[t])
			node.visible = true


func _on_locked(i: Dictionary) -> void:
	var rows: Array = i.rows
	var cleared: int = i.cleared
	if cleared == 0:
		if not i.hard:
			add_trauma(0.08)
			kick_v += Vector3(0, -2.0, 0) * shake_m
		return
	if i.landing:                       # its rows have gone one by one already
		if i.pc:
			_all_clear()
		return
	# what is above hangs, then drops
	var old := 0
	var w := 0
	for r in Rules.H:
		if rows.has(r):
			old += 1
			continue
		row_off[w] = old
		w += 1
	while w < Rules.H:
		row_off[w] = 0
		w += 1
	row_t = 0.26
	dirty = true
	var big := cleared >= 4
	var per := 6 if big else (4 if i.spin == 2 else 3) + ses.heat
	if rows.size() > 6:
		per = 3
	var mid := 0.0
	for r: int in rows:
		mid += (r + 0.5) / rows.size()
	for k in rows.size():
		var r: int = rows[k]
		var cols: PackedByteArray = i.colors[k]
		for c in Rules.W:
			var at := Vector3(c + 0.5 - 5.0, r + 0.5, 0)
			var out := Vector3((c - 4.5) * (2.2 if big else 1.2), (r + 0.5 - mid) * 3.0 + (7.0 if big else 3.5), 7.0 if big else 3.0)
			_shatter(at, pal_ui[cols[c] - 1], per, 3 if big else 2, 20.0 if big else 11.0, out)
		if k < 8:
			_bar(r, Color.WHITE.lerp(Color(fx_now.spark), 0.4), 0.34 if big else 0.25)
	var at := Vector3(0, mid, 0)
	if big:
		kaboom(at)
	else:
		add_trauma(0.2 * cleared + (0.35 if i.spin == 2 else 0.0))
		kick_v += Vector3(0, -3.0 * cleared, -2.0 * cleared) * shake_m
		light_pop.position = at + Vector3(0, 0, 4) + at_off
		light_pop.light_color = Color(fx_now.spark)
		light_pop.light_energy = 2.0 * cleared
		if i.spin == 2:
			_ring(at, 9.0, 0.5, pal_ui[Rules.T])
			flash = maxf(flash, 0.25)
			flash_col = pal_ui[Rules.T]
	if i.pc:
		_all_clear()


func _all_clear() -> void:
	add_trauma(0.6)
	_ring(Vector3(0, 2, 0), 18.0, 1.0, Color(fx_now.spark))
	flash = maxf(flash, 0.5)
	flash_col = Color.WHITE
	for k in 80:
		_emit(sparks, Vector3(rng.randf_range(-5, 5), 0.2, 0), Vector3((rng.randf() - 0.5) * 6, 10 + rng.randf() * 25, rng.randf() * 6), 0.16, 0.8 + rng.randf() * 0.5, pal_ui[k % 7])


## Four lines, and each blast of a cascade (power 1, 1.2, 1.4...): the big one.
func kaboom(at: Vector3, power := 1.0) -> void:
	trauma = maxf(trauma, shake_m if shake_m > 0 else 0.0)
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	kick_v += Vector3(side * 8.0, -34, 40) * shake_m * power
	sway_v += Vector3(0.34, side * 0.22, side * 0.46) * shake_m * power
	lurch_v += Vector3(side * 5.0, -6.0, -30.0) * shake_m * power
	punch = minf(0.22, 0.13 * maxf(0.35, shake_m) * power)
	flash = minf(0.75, 0.52 * power)
	flash_col = Color(fx_now.spark).lerp(Color.WHITE, 0.6)
	aberr = minf(1.6, 1.1 * power)
	wave(at, 1.1 * power)
	var c := Color(fx_now.spark)
	_ring(at, 24.0 * power, 0.7, Color.WHITE)
	_ring(at, 17.0 * power, 0.9, c)
	_ring(at + Vector3(0, 0, 0.6), 12.0 * power, 1.1, Themes.ui(theme, "hot"))
	_ring(Vector3(0, -0.6, 0), 26.0 * power, 1.0, c, true)
	light_pop.position = at + Vector3(0, 1, 5) + at_off
	light_pop.light_color = c
	light_pop.light_energy = 16.0 * power
	for k in int(110 * power):
		var a := rng.randf() * TAU
		var s := (20 + rng.randf() * 40) * power
		_emit(sparks, at, Vector3(cos(a) * s, sin(a) * s, (rng.randf() - 0.2) * 26), 0.16 + rng.randf() * 0.14, 0.6 + rng.randf() * 0.5, c.lerp(Color.WHITE, rng.randf() * 0.5))
	# what is knocked off the surroundings: up from the floor on both sides, some past the eye
	for k in int(60 * power):
		var sd := -1.0 if k % 2 else 1.0
		_emit(chunks, Vector3(sd * (6.0 + rng.randf() * 7.0), -1.0 + rng.randf() * 2.0, -3.0 + rng.randf() * 4.0), Vector3(sd * rng.randf() * 7.0, 12 + rng.randf() * 24, 2 + rng.randf() * 18) * power,
			fx_now.size * (0.5 + rng.randf() * 1.2), 0.8 + rng.randf() * 0.5, pal_ui[k % 7].darkened(0.35))


func _on_smash(i: Dictionary) -> void:
	var hit := []
	for h: Array in i.hit:
		hit.append([h[0], h[1]])
	var cells := []
	var cl: PackedInt32Array = Rules.CELLS[i.type][i.rot]
	for k in range(0, 8, 2):
		cells.append((i.to - cl[k + 1]) * Rules.W + i.x + cl[k])
	dive = {"type": i.type, "rot": i.rot, "x": i.x, "from": i.from, "to": i.to, "y": float(i.from), "t": 0.0, "hit": hit, "cells": cells, "hit_floor": false}
	flash = 0.22
	flash_col = Color("ff7a2a")
	kick_v += Vector3(0, -6, 0) * shake_m
	dirty = true


func _smash_impact() -> void:
	var cx: float = dive.x + 0.5 - 5.0 + (0.5 if dive.type == Rules.O else 1.5 if dive.type == Rules.I else 1.0)
	var at := Vector3(clampf(cx, -4.5, 4.5), 0.5, 0)
	trauma = 1.0 if shake_m > 0 else 0.0
	kick_v += Vector3(0, -46, 24) * shake_m
	sway_v += Vector3(0.40, 0, 0.30 if rng.randf() < 0.5 else -0.30) * shake_m
	lurch_v += Vector3(0, -8, -22) * shake_m
	punch = 0.13 * maxf(0.35, shake_m)
	flash = 0.5
	flash_col = Color("ffb060")
	aberr = 1.0
	wave(at, 1.3)
	_ring(at, 20.0, 0.6, Color("ffb050"))
	_ring(at, 13.0, 0.9, Color("ff4a18"))
	_ring(at + Vector3(0, -0.3, 0), 16.0, 0.7, Color("ff8a30"), true)
	light_pop.position = at + Vector3(0, 2, 5) + at_off
	light_pop.light_color = Color("ff7a30")
	light_pop.light_energy = 18.0
	for k in 130:
		var a := rng.randf() * PI
		var s := 14 + rng.randf() * 36
		_emit(sparks, at, Vector3(cos(a) * s, sin(a) * s, (rng.randf() - 0.3) * 24), 0.18, 0.6 + rng.randf() * 0.6, Color("ff5a1a").lerp(Color("ffe08a"), rng.randf()))
	for k in 40:
		_emit(chunks, at, Vector3((rng.randf() - 0.5) * 26, 5 + rng.randf() * 22, rng.randf() * 16), fx_now.size * (0.5 + rng.randf()), 1.0, pal_ui[dive.type])


func _on_blast(kind: int, chain: int, centre: Vector2) -> void:
	dirty = true
	var at := Vector3(centre.x, centre.y, 0)
	if kind == Blast.SOFT:
		_ring(at, 20.0, 1.3, Themes.ui(theme, "accent"))
		add_trauma(0.2)
		for k in 70:
			_emit(sparks, Vector3(rng.randf_range(-5, 5), rng.randf_range(0, 20), 0), Vector3((rng.randf() - 0.5) * 5, 2 + rng.randf() * 6, rng.randf() * 4), 0.16, 1.0, Themes.ui(theme, "accent"))
		return
	vis = []
	if chain >= 2:
		kaboom(at, 1.0 + 0.2 * (chain - 1))
		for k in 60:
			_emit(sparks, Vector3(rng.randf_range(-5, 5), 0.3, 0.4), Vector3((rng.randf() - 0.5) * 10, 22 + rng.randf() * 34, rng.randf() * 14), 0.2, 0.9, Themes.ui(theme, "hot").lerp(Color.WHITE, rng.randf() * 0.4))
		return
	add_trauma(0.7)
	kick_v += Vector3(0, 16, 24) * shake_m
	sway_v += Vector3(-0.24, 0.0, 0.16 if rng.randf() < 0.5 else -0.16) * shake_m
	lurch_v += Vector3(0, 3.0, -14.0) * shake_m
	wave(at, 1.0)
	_ring(at, 17.0, 0.6, Color(fx_now.spark))


## A row the landing has filled goes, with the rest still in the air.
func _on_landing_row(i: Dictionary) -> void:
	var r: int = i.row
	for c in Rules.W:
		_shatter(Vector3(c - 4.5, r + 0.5, 0), pal_ui[i.colors[c] - 1], 2, 1, 12.0, Vector3((c - 4.5) * 1.4, 3.5, 5.0))
	_bar(r, Color.WHITE.lerp(Color(fx_now.spark), 0.5), 0.28)
	add_trauma(0.16)
	kick_v += Vector3(0, -5.0, -3.0) * shake_m
	light_pop.position = Vector3(0, r + 0.5, 4) + at_off
	light_pop.light_color = Color(fx_now.spark)
	light_pop.light_energy = maxf(light_pop.light_energy, 3.0 + i.n)


## A block hit the glass.
func _on_glass(at: Vector3) -> void:
	add_trauma(0.45)
	kick_v += Vector3(0, 0, 16) * shake_m
	sway_v += Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5) * 0.5 * shake_m
	flash = maxf(flash, 0.12)
	flash_col = Color.WHITE
	for k in 10:
		_emit(chunks, at, Vector3((rng.randf() - 0.5) * 8, (rng.randf() - 0.5) * 8, -2 - rng.randf() * 8), 0.10, 0.5, Color.WHITE)
	if cracks_cb.is_valid():
		cracks_cb.call(_screen(at))


func _on_landed(count: int, _rows: int) -> void:
	dirty = true
	if count:
		add_trauma(0.22)
		kick_v += Vector3(0, -9, 0) * shake_m


func _on_zen_top() -> void:
	flash = 0.3
	flash_col = Themes.ui(theme, "accent")


func _on_step(step: int, up: bool) -> void:
	if up:
		flash = maxf(flash, 0.12 + 0.05 * step)
		flash_col = HEAT_COL[step]
		kick_v += Vector3(0, 0, 4.0 * step) * shake_m


func _on_overdrive(_armed: bool) -> void:
	flash = 0.35
	flash_col = Color("ff5c3c")
	aberr = 0.9
	punch = maxf(punch, 0.07)
	add_trauma(0.45)
	wave(Vector3(0, 10, 0), 0.9)
	_ring(Vector3(0, 10, 0), 22.0, 0.8, Color("ff5c3c"))
	for s in [-1, 1]:
		for k in 40:
			_emit(sparks, Vector3(s * 5.3, rng.randf() * 20, 0.5), Vector3(s * (4 + rng.randf() * 16), 4 + rng.randf() * 12, rng.randf() * 8), 0.16, 0.7 + rng.randf() * 0.5, Color("ff6a2a").lerp(Color("ffd070"), rng.randf()))


func _on_end(win: bool) -> void:
	if win:
		flash = 0.6
		flash_col = Color.WHITE
		for k in 160:
			_emit(sparks, Vector3(rng.randf_range(-5, 5), rng.randf_range(0, 4), 0), Vector3((rng.randf() - 0.5) * 12, 12 + rng.randf() * 24, rng.randf() * 8), 0.2, 1.0, pal_ui[k % 7])
	else:
		add_trauma(0.7)


func reset_fx() -> void:
	dive = {}
	vis = []
	sway_a = Vector3.ZERO
	sway_v = Vector3.ZERO
	lurch = Vector3.ZERO
	lurch_v = Vector3.ZERO
	row_t = 0.0
	trauma = 0.0
	plast = -2
	dirty = true


func _exit_tree() -> void:
	Themes.giving_up = true
	for k in 32:
		Themes.answered.post()
	for t: int in tasks:
		# a theme still being put together may be waiting on the renderer, which only the main thread
		# serves: keep serving it while waiting (blocking outright here could hang the quit for good)
		var until := Time.get_ticks_msec() + 5000
		while not WorkerThreadPool.is_task_completed(tasks[t]) and Time.get_ticks_msec() < until:
			RenderingServer.force_sync()
			OS.delay_msec(1)
		WorkerThreadPool.wait_for_task_completion(tasks[t])
	Themes.shaders.clear()
	Themes.giving_up = false
	tasks.clear()
	for d: Array in done_q:
		_discard(d[1])
		d[1].root.free()
		d[1].well.free()
	for t: int in built:
		for w: Array in built[t].waiting:
			w[1].free()
	for n in trash:
		if is_instance_valid(n) and not n.is_inside_tree():
			n.free()
	built.clear()
	tdata = {}
	we.environment = null
	if warm_we:
		warm_we.environment = null
