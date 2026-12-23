class_name BoardView
extends Node3D
## The game in 3D: the well, the blocks, the falling piece, the blasts, the effects and
## the camera. Follows a Session; holds no rules.

const MAX_BLOCKS := 440
const FOV := 50.0
const CAM_D := 24.4
const CAM_Y := 10.5
const MORPH_T := 1.3                # s: one theme into the next, in play
const CLOCK_MAX := 3600.0          # s: how old the scenery's clock gets before the next theme starts it anew
const MORPH_QUICK := 0.45           # ... under the wizard's cursor
const TAKES := [4, 6, 4, 7, 1, 7, 0, 5, 7, 1, 4, 0, 0, 3, 2, 1, 5, 2, 7, 4]      # how each of the first twenty comes (morph.gdshader's kinds)
const DIVE := 0.12                  # s the smash takes to the floor
const PORTRAIT_FRAME := Rect2(-6.25, -0.9, 12.5, 28.6)
const MENU_FRAME := Rect2(-6.4, -1.0, 18.4, 23.0)          # on its side, in the menus: the well and its next panel
## The full-screen passes LIGHT turns off: each 0.9 ms or more at a phone's 1080x2400 on this PC's
## GPU (tests/perf_phone.gd); the rest cost a quarter of a millisecond or less.
const LIGHT_PASSES := ["OILS", "WITCHCRAFT", "CHRISTMAS", "ALIEN WORLD", "KAIJU", "CATHEDRAL", "BAKERY", "HALLOWEEN", "TOYBOX"]
const TABLE_FRONT := 7.0            # how far in front of the well the surroundings come (a table pushes them behind)
const CHARGE_SHAKE := 0.085          # how far a charged hold's piece shakes (cells, at its size)
const BREATH := 0.16                # s the world holds still, the four rows white hot, before they go (inside the hit's 0.23)
const GONE_MAX := 340               # cleared blocks on their way out at once
static var WELD := _welds()
static var PLATE := QuadMesh.new()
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
const GL_A_FRAME := 1                   # drawn there a frame (each new program compiles as it is drawn)
var gl_vp: SubViewport                  # Compatibility: a theme drawn once for real while it warms, small and unseen,
var gl_cam: Camera3D                    # so its programs are compiled then and not as it first shows
var time := 0.0
var clock := 0.0                    # the scenery's and the blocks' own time (the shaders' "clock"): it holds its
                                    # breath before a blast, and starts again with a theme when it is an hour old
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
var gone_mm: MultiMeshInstance3D
var stack_b: BlockBuf               # what each of them draws
var piece_b: BlockBuf
var ghost_b: BlockBuf
var mini_b: BlockBuf
var gone_b: BlockBuf
var field := WellField.new()        # the stack, as the wall behind it sees it
var back_mat: ShaderMaterial        # that wall
var chunks: Bits
var sparks: Bits
var dust: Bits
var flares: Bits
var meter_mat: ShaderMaterial
var beams: Array[MeshInstance3D] = []
var shocks := []                    # [node, t, dur, size]
var panels: Array[MeshInstance3D] = []

var trauma := 0.0
var kick := Vector3.ZERO            # camera offset on a spring
var kick_v := Vector3.ZERO
var punch := 0.0
var wave_t := -1.0
var wave_k := 1.0
var wave_at := Vector2(0.5, 0.5)
var flash := 0.0
var flash_m := 1.0                  # REDUCE FLASHES: how much of a flash is shown
var tilt_on := false                # CAMERA TILT: a phone leaned a little leans the picture
var tilt_mid := Vector3.ZERO        # how it is usually held
var orbit := Vector2.ZERO           # how far round the well the camera has gone
var closer := 0.0                   # what stands round the well has come nearer (danger)
var flash_at := -9.0                # when the last one was
var flash_col := Color.WHITE
var aberr := 0.0
var heats := PackedFloat32Array()   # how hot each block of a blast starts
var gone: Array = []                # cleared blocks going: [where, kind, seed, when it starts, how hot till then, when it was cleared]
var gone_now := 0.0
var spark_c := Color.WHITE          # the theme's, linear
var dust_c := Color.WHITE
var boom_in := 0.0                  # s until the blast that is held goes off
var boom_c := Vector3.ZERO
var boom_p := 1.0
var boom_off := Vector3.ZERO
var big_rows := 4
signal detonated                    # ... and it does
var boom_e := 0.0                   # its light on the blocks
var boom_w := Vector3.ZERO
var boom_c4 := Color.WHITE
var boom_room := 0.0                # and on the place
var boom_r := 0.0
var gust := 0.0
var gust_at := Vector3.ZERO
var boom_last := -9.0
var scorch_k := 0.0                 # what it burnt into the wall: how black, going to
var scorch_to := 0.0
var scorch_hot := 0.0
var scorch_kind := 0                # 0 a ball (four lines), 1 a column (a smash)
var scorch_c := Vector3.ZERO
var stack_top := 0
var piece_glow := 0.0
var fresh_t := 0.0
var post_rect: Control
var best_shown := false             # there is a best score to show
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
var joins := Joins.new()           # which piece each block came with, what has just met what
var cracked := false
var way := Joins.PIECE             # how this theme joins them (Themes.JOIN)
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
	ghost_mm = _mm(12)
	var gq := QuadMesh.new()
	ghost_mm.multimesh.mesh = gq
	ghost_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gone_mm = _mm(GONE_MAX)
	gone_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stack_b = BlockBuf.new(stack_mm.multimesh, twins[stack_mm.multimesh].multimesh)
	piece_b = BlockBuf.new(piece_mm.multimesh, twins[piece_mm.multimesh].multimesh)
	mini_b = BlockBuf.new(mini_mm.multimesh, twins[mini_mm.multimesh].multimesh)
	ghost_b = BlockBuf.new(ghost_mm.multimesh)
	gone_b = BlockBuf.new(gone_mm.multimesh)
	chunks = _bits(900, "chunk")
	sparks = _bits(900, "spark")
	dust = _bits(110, "dust", {"grav": -0.5, "drag": 2.2})
	flares = _bits(48, "flare", {"grav": 0.0})
	for b: Bits in [sparks, dust, flares]:
		b.multimesh.mesh = QuadMesh.new()
	for k in 4:
		var b := MeshInstance3D.new()
		var q := QuadMesh.new()
		b.mesh = q
		b.material_override = Themes.shader_mat("beam")
		b.visible = false
		add_child(b)
		beams.append(b)
	for k in 6:
		var n := _glow_node(QuadMesh.new(), 0)
		n.material_override = Themes.shader_mat("shock")
		shocks.append([n, 9.0, 1.0, 1.0])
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
const QUIET := 10                   # frames without a new pipeline: they are all asked for
## They are only asked for, though: the engine compiles them beside the game and does not say when it is done,
## and a picture with one that is not ready waits for it, up to two seconds in the middle of a game. Once the
## driver has kept them that takes no time; the first time a theme is ever drawn it is given this long.
const COLD_WAIT := 3000             # ms
var cold: Array = []                # themes never drawn on this install (from main.cold)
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
		if tasks.size() < 2 and not built.has(t) and not tasks.has(t) and _shaders_in(t) and _pictures_in(t):
			tasks[t] = WorkerThreadPool.add_task(_assemble_task.bind(t))


## (a browser) A theme with painted pictures waits for its pack, or goes without them if it cannot be fetched.
func _pictures_in(t: int) -> bool:
	return More.pictures(t).is_empty() or Packs.want(Packs.theme_pack(t)) or Packs.failed(Packs.theme_pack(t))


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
	var wb: Color = b.data.well.base
	var pale := smoothstep(0.35, 0.6, wb.get_luminance())
	b.pale = pale
	var sink := wb.srgb_to_linear() * (0.35 if pale < 0.5 else 0.5)
	var par := {"sink": Vector4(sink.r, sink.g, sink.b, 0.30 if pale < 0.5 else 0.16)}
	if b.mesh.has_meta("join") and Themes.JOIN[t] != Joins.CELLS:
		par["join"] = b.mesh.get_meta("join")
	par["way"] = Themes.JOIN[t]
	var inside := Color(Clears.of(t)["in"]).srgb_to_linear()
	par["die_in"] = Vector3(inside.r, inside.g, inside.b)
	par.merge(b.data.get("block_params", {}), true)
	for k: String in par:
		for m: ShaderMaterial in [b.stack, b.piece, b.mini]:
			m.set_shader_parameter(k, par[k])
	var heat_c := Themes.ui(t, "hot").lerp(Color("ff6a1a"), 0.35).srgb_to_linear()
	for m: ShaderMaterial in [b.stack, b.piece, b.mini]:
		m.set_shader_parameter("hot_col", b.data.get("hot_col", Vector4(heat_c.r, heat_c.g, heat_c.b, 1.0)))
	if not par.has("join"):
		b.stack.set_shader_parameter("crev", b.data.get("crev", 0.22))
	b.piece.set_shader_parameter("bk_who", 1)
	b.mini.set_shader_parameter("bk_who", 2)
	b.piece.set_shader_parameter("crev", 0.0)
	b.mini.set_shader_parameter("crev", 0.0)
	b.mini.set_shader_parameter("lights", 0.3)
	b.ghost = Themes.shader_mat("ghost", {"light": pale, "ink": b.data.get("ghost_ink", Vector4.ZERO), "pals": b.stack.get_shader_parameter("pals")})
	# the cleared blocks: the same, going
	var goes: Dictionary = Clears.of(t)
	b.gone = b.stack.duplicate()
	for q: Array in [["dying", 1.0], ["die_how", goes.how], ["die_a", goes.a], ["die_b", goes.b], ["join", Vector3.ZERO], ["crev", 0.0], ["top_lip", 0.0]]:
		b.gone.set_shader_parameter(q[0], q[1])
	b.gone_mesh = Clears.mesh(t, b.mesh)
	var fx: Dictionary = Themes.fx(t)
	b.fx = fx
	b.chunk_mesh = Themes.chunk_mesh(t)
	b.chunk_mesh.get_rid()
	b.chunk_m = Themes.shader_mat("chunk", {"emis": fx.emis, "metal": fx.metal, "rough": 0.45, "grav": fx.grav, "drag": 0.5})
	b.spark_m = Themes.shader_mat("spark", {"power": fx.spower, "grav": fx.sgrav, "drag": 2.0})
	b.plain = Themes.shader_mat("pass_plain")
	# what stands round the well fades to its wall's colour beside it
	var hz: Color = b.data.get("haze", wb.lightened(0.03) if pale < 0.5 else wb.lerp(Color.WHITE, 0.25))
	for m: ShaderMaterial in [b.plain, b.data.get("pass")]:
		if m:
			m.set_shader_parameter("haze", Vector4(hz.r, hz.g, hz.b, b.data.get("haze_k", 0.20 if pale < 0.5 else 0.22)))
			m.set_shader_parameter("grade", b.data.get("grade", Vector4(0.24, 0.72 if pale < 0.5 else 0.95, b.data.vignette, 1.0)))
			for q: String in ["dusk", "fear"]:
				if b.data.has(q):
					m.set_shader_parameter(q, b.data[q])
				elif q == "fear" and pale >= 0.5:                # (a light place goes dark and warm; red over it would be a wash)
					m.set_shader_parameter(q, Vector4(0.80, 0.44, 0.36, 0.55))
	_build_well(t, b)
	_place_last(b.root)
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


## The place's solid things are drawn after the well and the stack, which hide a good part of them.
func _place_last(root_: Node3D) -> void:
	for n: GeometryInstance3D in root_.find_children("*", "GeometryInstance3D", true, false):
		var ms: Array = [n.material_override]
		var mesh: Mesh = n.mesh if n is MeshInstance3D else (n.multimesh.mesh if n is MultiMeshInstance3D and n.multimesh else null)
		if n.material_override == null and mesh:
			for k in mesh.get_surface_count():
				ms.append(mesh.surface_get_material(k))
		for m: Material in ms:
			if m == null or m.render_priority != 0:
				continue
			if (m is BaseMaterial3D and m.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and m.blend_mode == BaseMaterial3D.BLEND_MODE_MIX) \
					or (m is ShaderMaterial and m.shader and _solid(m.shader)):
				m.render_priority = 10


static var solids := {}            # shader: whether what it draws is solid
static var solids_m := Mutex.new()

static func _solid(s: Shader) -> bool:
	solids_m.lock()
	var k := s.resource_path
	if not solids.has(k):
		var c := s.code
		solids[k] = not (c.contains("ALPHA") or c.contains("blend_add") or c.contains("blend_mul") or c.contains("depth_test_disabled") or c.contains("screen_tex"))
	var r: bool = solids[k]
	solids_m.unlock()
	return r


## Into the scene, out of sight.
func _admit(t: int, b: Dictionary) -> void:
	for n: Node3D in [b.root, b.well]:
		n.position = Vector3(0, -5000, 0)
	theme_root.add_child(b.root)
	well_root.add_child(b.well)
	for m: ShaderMaterial in [b.stack, b.piece, b.mini, b.gone]:
		var mi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = b.gone_mesh if m == b.gone else b.mesh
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
	if not Kit.late.is_empty():
		Kit.paint_late()
	for t: int in built:
		var b: Dictionary = built[t]
		match b.state:
			SEEDING:
				if not b.waiting.is_empty():
					_add_some(b, 1 if paced else ADD_A_FRAME)
					b.quiet = 0
					continue
				if not b.has("cold_till"):
					var c := _pipelines()
					b.quiet = b.quiet + 1 if c == b.count else 0
					b.count = c
					b.frames += 1
					if b.quiet < QUIET:
						break                        # one at a time
					b.cold_till = Time.get_ticks_msec() + (COLD_WAIT if cold.has(t) else 0)
				if Time.get_ticks_msec() < b.cold_till:
					continue
				b.state = WARMING
				b.frames = 0
				_warm_up(b)
				break
			WARMING:
				b.frames += 1
				if not warm_pass.visible:                  # (a browser: the sky in one frame, its pass in the next, then thing by thing)
					warm_pass.visible = true
					break
				if gl_vp and _gl_more(b):
					b.frames = 0
				if b.frames >= 4:
					_admitted(t, b)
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
	warm_vp.msaa_3d = vp.msaa_3d                 # (its pipelines are made for these)
	warm_we.environment = b.data.env
	warm_pass.material = b.data.pass if b.data.get("pass") else b.plain
	warm_pass.visible = not paced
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


func _admitted(t: int, b: Dictionary) -> void:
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
	cold.erase(t)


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
			RenderingServer.force_sync()                      # (it may be waiting on the renderer, too)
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
		_admitted(t, b)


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
	if warm:
		_warm()


func _wear(t: int) -> void:
	theme = t
	if clock > CLOCK_MAX:                          # nobody sees it jump: everything is another theme's now
		clock = fmod(clock, 60.0) + 60.0
		World.heat_t = fmod(World.heat_t, 60.0)
		World.danger_t = 0.0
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
	way = Themes.JOIN[t]
	joins.placed = t >= More.FIRST and way == Joins.PIECE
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
	gone_mm.multimesh.mesh = b.gone_mesh
	gone_mm.material_override = b.gone
	chunks.multimesh.mesh = b.chunk_mesh
	chunks.material_override = b.chunk_m
	sparks.material_override = b.spark_m
	(dust.material_override as ShaderMaterial).set_shader_parameter("flat_", tdata.get("dust_flat", 0.0))
	spark_c = Color(fx_now.spark).srgb_to_linear()
	var dc := Themes.ui(t, "dim").lerp(Color(0.75, 0.72, 0.68), 0.55)
	dust_c = Color(tdata.get("dust", dc)).srgb_to_linear()
	back_mat = b.back
	back_mat.set_shader_parameter("field", field.tex)
	field.colors(pal_ui)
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


## Draws one of everything that only shows in a bang, unseen, so its pipelines are built
## with the theme and not in the middle of the first one.
func _warm() -> void:
	for p: Bits in [chunks, sparks, dust, flares]:
		p.throw(Vector3(0, 10, -0.4), Vector3.ZERO, Color(0, 0, 0, 0), 0.002, 0.1, 0.0)
	gone.append([Vector3(0, 10, -1.5), 0, 0.0, gone_now, 0, gone_now])
	shocks[0][0].visible = true
	(shocks[0][0].material_override as ShaderMaterial).set_shader_parameter("power", 0.0)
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
	# a wall in nearly every theme: what stands behind it is then not drawn (upright on a phone that is two thirds
	# of the picture); glass where the place is meant to be seen through it
	var glass: bool = w.base.a < 0.9
	built_.back = Themes.shader_mat("well_glass" if glass else "well_back", w)
	if not glass:
		var hz: Color = tdata.get("haze", (w.base as Color).lightened(0.10)).srgb_to_linear() * (1.0 - w.base.a)
		built_.back.set_shader_parameter("thru", Vector3(hz.r, hz.g, hz.b))
		built_.back.render_priority = -10
	built_.back.set_shader_parameter("pale", built_.pale)
	built_.back.set_shader_parameter("ember", Themes.ui(theme, "hot"))
	back.material_override = built_.back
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
	# what the hold, the next, the score stand on
	var pm := Plates.material(theme)
	for k in Plates.WIDE.size():
		var pn := MeshInstance3D.new()
		pn.mesh = PLATE
		pn.material_override = pm
		pn.set_meta("plate", k)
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
	for n: Node3D in tdata.get("on_well", []):
		well_root.add_child(n)
	var m := MeshInstance3D.new()
	m.mesh = cy
	m.position = Vector3(-5.85, 10, 0.2)
	m.material_override = meter_mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	well_root.add_child(m)


# -- the frame ------------------------------------------------------------------------------
var fill_was := -1.0
var fill_mat: ShaderMaterial

func update(dt: float, playing: bool) -> void:
	time += dt
	_pump(dt)
	heat_s = lerpf(heat_s, float(ses.heat if heat_over < 0 else heat_over), 1.0 - exp(-dt * 4.0))
	var arm := ses.armed() if heat_over < 0 else armed_over
	armed_s = move_toward(armed_s, 1.0 if arm else 0.0, dt * 4.0)
	var cdt := dt * (1.0 - 0.94 * World.hush)
	clock += cdt
	World.dt = cdt
	World.heat_t += heat_s * cdt
	World.danger_t += World.danger * cdt
	RenderingServer.global_shader_parameter_set("clock", clock)
	RenderingServer.global_shader_parameter_set("heat_t", World.heat_t)
	RenderingServer.global_shader_parameter_set("heat", heat_s)
	RenderingServer.global_shader_parameter_set("beat", beat)
	RenderingServer.global_shader_parameter_set("armed", armed_s)
	for f: Callable in tdata.tick:
		f.call(clock, heat_s, beat)
	var fill := ses.energy.e if ses.settings.energy else 0.0
	if table_draw == null and (fill != fill_was or meter_mat != fill_mat):
		fill_was = fill
		fill_mat = meter_mat
		meter_mat.set_shader_parameter("fill", fill)
	for k in panels.size():                 # (on its side what is left of the well is under the menus; the score's is a person's game's)
		panels[k].visible = table_draw == null and not panels[k].get_meta("no", false) and (k == 1 or (menu_k < 0.5 if not portrait or k > 1 else true)) and (k != 4 or best_shown)
	if tdata.get("hist", 0.0) > 0.0:
		hist_t -= dt
		if hist_t <= 0.0:
			hist_t = tdata.hist
			hist.render_target_update_mode = SubViewport.UPDATE_ONCE
	_wells_to(screen.material as ShaderMaterial)
	if morph_from >= 0 and old_clip.visible and old_pass.material is ShaderMaterial:
		_wells_to(old_pass.material)
	_mood(dt)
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


var seen: ShaderMaterial

## The full-screen pass is told where the wells and the panels are.
func _wells_to(m: ShaderMaterial) -> void:
	if m == null:
		return
	if table_draw != null:
		m.set_shader_parameter("wells", table_draw.call("rects"))
		for k in ["hold_r", "next_r", "score_r", "stand_r", "best_r"]:
			m.set_shader_parameter(k, Vector4.ZERO)
		m.set_shader_parameter("nwells", table_draw.call("count"))
		return
	# the camera only breathes, most of the time: then every other frame is enough
	if m == seen and trauma < 0.01 and kick.length_squared() < 0.0001 and menu_k == menu_to and Engine.get_process_frames() % 2:
		return
	seen = m
	if m.get_shader_parameter("nwells"):
		m.set_shader_parameter("nwells", 0)
	if cam.is_position_behind(Vector3(0, 10, 0)):      # (the first frame, before the camera has its place)
		return
	var u := Vector2.ONE / Vector2(vp.size)
	var p0 := cam.unproject_position(Vector3(-5.05, 20.6, 0.5)) * u
	var p1 := cam.unproject_position(Vector3(5.05, 0.0, 0.5)) * u
	m.set_shader_parameter("well", Vector4(p0.x, p0.y, p1.x, p1.y))
	var m0 := cam.unproject_position(Vector3(-5.85, 1.0, 0.2)) * u
	var m1 := cam.unproject_position(Vector3(-5.85, 19.0, 0.2)) * u
	m.set_shader_parameter("meter", Vector4(m0.x, m0.y, m1.x, m1.y))
	m.set_shader_parameter("meter_w", absf(cam.unproject_position(Vector3(-5.70, 1.0, 0.2)).x * u.x - m0.x))
	for k in 5:
		var pn := panels[k]
		if not pn.visible or pn.get_meta("no", false):
			m.set_shader_parameter(RECTS[k], Vector4.ZERO)
			continue
		var h: Vector2 = pn.get_meta("half")
		var a := cam.unproject_position(pn.position + Vector3(-h.x, h.y, 0)) * u
		var b := cam.unproject_position(pn.position + Vector3(h.x, -h.y, 0)) * u
		m.set_shader_parameter(RECTS[k], Vector4(a.x, a.y, b.x, b.y) if b.x > a.x else Vector4.ZERO)


const RECTS: Array[StringName] = [&"hold_r", &"next_r", &"score_r", &"stand_r", &"best_r"]


func _effects(dt: float) -> void:
	for b: Bits in [chunks, sparks, dust, flares]:
		b.tick(dt)
	_gone_draw(dt)
	if warm_n > 0:
		warm_n -= 1
		if warm_n == 0:
			shocks[0][0].visible = false
		return
	for r: Array in shocks:
		if r[1] < r[2]:
			r[1] += dt
			var k: float = minf(1.0, r[1] / r[2])
			r[0].visible = k < 1.0
			r[0].scale = Vector3.ONE * lerpf(0.25, r[3], 1.0 - pow(1.0 - k, 2.6)) * 2.5
			(r[0].material_override as ShaderMaterial).set_shader_parameter("k", k)
	flash = maxf(0.0, flash - dt * 4.2)
	aberr = maxf(0.0, aberr - dt * 2.2)
	if wave_t >= 0.0:
		wave_t += dt * 1.5
		if wave_t > 1.0:
			wave_t = -1.0
	if boom_in > 0.0:                                 # the breath is held: then it goes
		boom_in -= dt
		if boom_in <= 0.0:
			var was := at_off
			at_off = boom_off
			kaboom(boom_c, boom_p)
			at_off = was
			detonated.emit()
	_lights(dt)
	_morph_step(dt)
	_post_step()


func _stack(dt: float) -> void:
	var g := ses.game.grid
	var bl := ses.blast
	var flying := bl.used > 0
	if not dive.is_empty():
		_dive(dt)
	if row_t > 0:
		row_t = maxf(0.0, row_t - dt)
		dirty = true
	joins.ember = tdata.get("ember", 0.0)
	var moving := joins.step(dt, way)
	var crack: bool = not flying and not ses.pending.is_empty() and ses.pending.kind != Blast.SOFT      # in the breath before a blast all there is cracks into its single blocks
	if crack != cracked:
		cracked = crack
		dirty = true
	if flying != flew:
		flew = flying
		dirty = true
	if moving and not (dirty or flying or not dive.is_empty() or morph_from >= 0) and g == last_grid and stack_b.again(joins):
		stack_b.flush()
		return
	var changed := dirty or moving or g != last_grid
	if not (changed or flying or not dive.is_empty() or morph_from >= 0):
		return
	var first := dirty
	dirty = row_t > 0 or not dive.is_empty()
	var bb := stack_b
	var was_n := bb.n
	bb.n = 0
	var hide := {}
	if not dive.is_empty():
		for i: int in dive.cells:
			hide[i] = true
		for h: Array in dive.hit:
			if h.size() < 3:
				bb.add(Transform3D(Basis(), Blast.cell_pos(h[0])), h[1] - 1, 1.0, fmod(h[0] * 0.377, 1.0))
	if flying:
		if g != last_grid:
			field.fill(g)
			last_grid = g.duplicate()
		_flying(bb, bl, dt, first)
		return
	else:
		# rows above a clear hang for a moment, then fall
		var fall := PackedFloat32Array()
		if row_t > 0:
			var f := 1.0 - pow(clampf((0.26 - row_t - 0.09) / 0.15, 0.0, 1.0), 2.0)
			fall = row_off.duplicate()
			for r in fall.size():
				fall[r] *= f
		if row_t > 0 and way != Joins.FUSE and fell and g == last_grid and dive.is_empty() and morph_from < 0 and was_n > 0:
			bb.n = was_n
			if bb.fall(fall):
				if moving:
					bb.again(joins)
				bb.flush()
				return
			bb.n = 0
		fell = row_t > 0 and dive.is_empty()
		joins.sync(g)
		bb.grid(g, Vector3.ZERO, 1.0, fall, hide, field, joins, Joins.CELLS if cracked else way)
		if changed:
			last_grid = g.duplicate()
			_heights(g)
	bb.flush(morph_from >= 0)


const NOWHERE := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
var fell := false                   # ... had rows coming down
var flew := false                   # the last frame's stack was a blast's
var air_n := -1                     # blocks of the throw that have their place in the array

## A blast's blocks, each in its own place in the array till it is over: what they are is written once (and
## while they are hot), where they are every frame, a call a block.
func _flying(bb: BlockBuf, bl: Blast, dt: float, first: bool) -> void:
	var soft := bl.kind == Blast.SOFT
	var sc := sqrt(clampf(1.0 - bl.t / bl.t_max, 0.0, 1.0)) if soft else 1.0
	if vis.size() < bl.used:
		vis.resize(bl.used)
	var ease_ := 1.0 - exp(-dt * 24.0)
	var cool := 0.0 if soft else exp(-bl.t * 8.5) * lerpf(0.4, 1.0, flash_m)          # white hot, and soon their own colours again
	var from := bb.n                                       # (those a smash is on its way to come first)
	var both := morph_from >= 0
	first = first or both or from > 0 or air_n != bl.used
	if first:
		for b in bl.used:
			bb.add(NOWHERE, bl.colors[b] - 1, 1.0, fmod(b * 0.377, 1.0))
		air_n = bl.used if from == 0 and not both else -1
		bb.flush(both)
	var hot := cool > 0.004 or first or air_hot
	air_hot = cool > 0.004
	var rs := RenderingServer
	var m := bb.mm.get_rid()
	var tw := bb.twin.get_rid() if both else RID()
	for b in bl.used:
		if from + b >= bb.cap:
			break
		var x := NOWHERE
		if bl.state[b] != Blast.GONE:
			x = bl.xf(b)
			if soft:
				x.basis = x.basis.scaled(Vector3.ONE * maxf(sc, 0.01))
			elif bl.state[b] == Blast.LANDED and vis[b] is Transform3D:
				# from where it touched down into its cell; and down as rows under it go
				var was: Transform3D = vis[b]
				x = Transform3D(Basis(was.basis.orthonormalized().get_rotation_quaternion().slerp(_square(was.basis), ease_)), was.origin.lerp(x.origin, ease_))
			vis[b] = x
		rs.multimesh_instance_set_transform(m, from + b, x)
		if both:
			rs.multimesh_instance_set_transform(tw, from + b, x)
		if hot:
			var c := Color((bl.colors[b] - 1) * 4.0 + 1.0, 0.0, minf(0.985, cool * (heats[b] if b < heats.size() else 0.0)), fmod(b * 0.377, 1.0) * 0.98)
			rs.multimesh_instance_set_custom_data(m, from + b, c)
			if both:
				rs.multimesh_instance_set_custom_data(tw, from + b, c)


var air_hot := false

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


## num: the piece's number (Joins: the next to land gets serial + 1).
func _cells(bb: BlockBuf, t: int, r: int, at: Vector3, scl: float, dim := 1.0, basis := Basis(), num := -1) -> void:
	var cl: PackedInt32Array = Rules.CELLS[t][r]
	var w: Array = WELD[t][r]
	var bits := 15 if way == Joins.CELLS else 255
	var b := basis if scl == 1.0 else basis.scaled(Vector3.ONE * scl)
	var own := (num if num >= 0 else joins.serial + 1) & 3
	for k in range(0, 8, 2):
		bb.add(Transform3D(b, at + b * Vector3(cl[k], -cl[k + 1], 0)), t, dim, ((PATHS[t][r][k >> 1] + own * 16 + 0.5) / 64.0) if joins.placed else fmod(t * 0.31 + k * 0.17, 1.0), w[0][k >> 1] & bits, 0.0, w[1][k >> 1])


## A held piece's outline: the ghost's (the theme's own), the whole piece a size bigger, behind the
## lifted blocks.
func halo(bb: BlockBuf, t: int, r: int, at: Vector3, k: float) -> void:
	var cl: PackedInt32Array = Rules.CELLS[t][r]
	var mid := Vector3.ZERO
	for j in range(0, 8, 2):
		mid += Vector3(cl[j], -cl[j + 1], 0) / 4.0
	var s := lerpf(1.0, HALO, k)
	_cells(bb, t, r, at + mid * (1.0 - s), s, 1.6 + 0.3 * sin(time * 9.0))


## A piece shown beside the well, centred on at. charged: a banked OVERDRIVE is on it (the hold slot's):
## it shakes, flickers bright, and the arcs crackle over it.
func _mini(bb: BlockBuf, t: int, at: Vector3, scl: float, dim := 1.0, charged := false) -> void:
	var cl: PackedInt32Array = Rules.CELLS[t][0]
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
	_cells(bb, t, 0, at - b * (Vector3(mid.x, mid.y, 0) * scl), scl, dim, b, t)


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
			sparks.throw(at + Vector3(cos(a), sin(a), 0) * 0.5 * scl, Vector3(cos(a) * sp, sin(a) * sp, rng.randf() * 6.0),
				hot.lerp(Color.WHITE, rng.randf() * 0.6).srgb_to_linear(), 0.12, 0.26 + rng.randf() * 0.19, 0.0, -99.0)
	if rng.randf() < charge_spark:                   # now and then one spits off
		var a := rng.randf() * TAU
		var p := at + Vector3(cos(a) * size.x * 0.36, sin(a) * size.y * 0.36, 0.3)
		sparks.throw(p, Vector3(cos(a), sin(a), 0.3) * (2.5 + rng.randf() * 5.0),
			hot.lerp(Color.WHITE, 0.3 + rng.randf() * 0.5).srgb_to_linear(), 0.07 + rng.randf() * 0.05, 0.14 + rng.randf() * 0.15, 0.0, -99.0)


## The charged hold slots not shown this frame lose their arcs.
func _charge_end(dt: float) -> void:
	for i in range(charge_n, charges.size()):
		charges[i].visible = false
	charge_keys = charge_keys_now
	charge_spark = clampf(dt * (9.0 if light else 18.0), 0.0, 1.0)
	charge_on = charge_on + dt if charge_n > 0 else 0.0


var minis_were := []
var guide_was := Vector4.ZERO
var guide_theme := -1

func _piece(dt: float, playing: bool) -> void:
	var g := ses.game
	piece_b.n = 0
	ghost_b.n = 0
	for b in beams:
		b.visible = false
	squash = maxf(0.0, squash - dt * 5.0)
	var guide := Vector4.ZERO
	piece_glow = 0.0
	if not show_piece:
		piece_b.flush()
		mini_b.n = 0
		mini_b.flush()
		ghost_b.flush()
		return
	if g.cur >= 0 and not g.over and not g.topped and dive.is_empty() and ses.blast.used == 0:
		var want := Vector2(g.px, g.py)
		if plast != g.pieces * 8 + g.cur:
			plast = g.pieces * 8 + g.cur
			pvis = want
			fresh_t = 0.0
		fresh_t += dt
		pvis = pvis.lerp(want, 1.0 - exp(-dt * 45.0))
		if pvis.distance_to(want) > 3.0:
			pvis = want
		grab_k = move_toward(grab_k, 1.0 if ses.grabbed else 0.0, dt * 9.0)
		_cells(piece_b, g.cur, g.rot, Vector3(pvis.x + 0.5 - 5.0, pvis.y + 0.5, LIFT * grab_k), 1.0, 1.0 + 0.3 * grab_k)
		var cl: PackedInt32Array = Rules.CELLS[g.cur][g.rot]
		var lo := 9
		var hi := -9
		for k in range(0, 8, 2):
			lo = mini(lo, cl[k])
			hi = maxi(hi, cl[k])
		World.piece_x = pvis.x + (lo + hi) * 0.5 - 4.5
		World.piece_y = pvis.y
		piece_glow = 1.0
		if playing:
			var fy := g.floor_y() if ses.armed() else g.ghost_y()
			guide = Vector4(g.px + lo, g.px + hi + 1, fy, 1.0)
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
			if show_ghost and fy != g.py and row_t <= 0.0:                 # (not while the rows above a clear still hang)
				_cells(ghost_b, g.cur, g.rot, Vector3(g.px + 0.5 - 5.0, fy + 0.5, 0), 1.0)
			if grab_k > 0.05:
				halo(ghost_b, g.cur, g.rot, Vector3(pvis.x + 0.5 - 5.0, pvis.y + 0.5, 0.05), grab_k)
	if back_mat and (guide != guide_was or theme != guide_theme):
		guide_was = guide
		guide_theme = theme
		back_mat.set_shader_parameter("guide", guide)
	if not dive.is_empty():
		_cells(piece_b, dive.type, dive.rot, Vector3(dive.x + 0.5 - 5.0, dive.y + 0.5, 0), 1.0)
	piece_b.flush(morph_from >= 0)
	ghost_b.flush()
	var bb := mini_b
	# they only sway a little: every other frame will do, but when they change
	var minis := [g.hold, g.hold_used, ses.bank, g.pieces, g.cur, portrait, menu_k, theme, morph_from]
	if minis == minis_were and not ses.bank and Engine.get_process_frames() % 2 and bb.n > 0:
		return
	minis_were = minis
	bb.n = 0
	if portrait:
		var hp: Vector3 = Plates.TALL[0][0]
		var np: Vector3 = Plates.TALL[1][0]
		if g.hold >= 0:
			_mini(bb, g.hold, Vector3(hp.x, hp.y - 0.28, 0), 0.62, 0.35 if g.hold_used else 1.0, ses.bank)
		for k in mini(3, g.queue.size()):
			_mini(bb, g.queue[k], Vector3(np.x + (-2.3 if k == 0 else 0.4 if k == 1 else 2.5), np.y - 0.22, 0), 0.64 if k == 0 else 0.48)
	else:
		if g.hold >= 0 and menu_k < 0.5:
			_mini(bb, g.hold, Vector3(-8.75, 18.2, 0), 0.74, 0.35 if g.hold_used else 1.0, ses.bank)
		for k in mini(5, g.queue.size()):
			_mini(bb, g.queue[k], Vector3(8.75, 18.2 - k * 2.45 - (0.2 if k else 0.0), 0), 0.78 if k == 0 else 0.6)
	bb.flush(morph_from >= 0)


func _dive(dt: float) -> void:
	dive.t += dt
	var k := clampf(dive.t / DIVE, 0.0, 1.0)
	dive.y = lerpf(dive.from, dive.to, k * k * 0.6 + k * 0.4)
	var bottom: float = dive.y - 2.0
	for h: Array in dive.hit:
		if h.size() < 3 and (h[0] / Rules.W >= bottom or k >= 1.0):
			h.append(true)
			var at := Blast.cell_pos(h[0])
			_go(at, h[1] - 1, fmod(h[0] * 0.377, 1.0), 0.0, 6)
			_shatter(at, h[1] - 1, 3, 3, 15.0, Vector3(0, 9, 6))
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
	chunks.set_amount(450 if light else 900)
	sparks.set_amount(450 if light else 900)
	dust.set_amount(50 if light else 110)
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
func _pass() -> ShaderMaterial:
	if tdata.get("pass") and not (light and light_passes.has(theme)):
		return tdata.pass
	return built[theme].plain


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
	var k: int = pn.get_meta("plate")
	var d: Array = (Plates.TALL if portrait else Plates.WIDE)[k]
	pn.set_meta("no", d.is_empty())
	if d.is_empty():
		pn.visible = false
		return
	pn.position = d[0]
	pn.set_meta("half", d[1] * 0.5)
	pn.scale = Vector3(d[1].x + Plates.EDGE * 2.0, d[1].y + Plates.EDGE * 2.0, 2.0 if k < 2 else 1.0)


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
	pos += _lean(dt, mk)
	cam.position = pos + sh + kick
	cam.fov = FOV * (1.0 - punch)
	cam.look_at(look + sh * 0.6 + kick * 0.5 * Vector3(1, 1, 0), Vector3.UP)
	cam.rotate_object_local(Vector3.BACK, _noise(4.0) * m * 0.035 + sway_a.z)
	cam.rotate_object_local(Vector3.RIGHT, sway_a.x)
	cam.rotate_object_local(Vector3.UP, sway_a.y)
	theme_root.scale = Vector3.ONE * sk
	theme_root.position = lurch + Vector3(0, 0, closer)
	var moved := absf(sk - 1.0) > 0.001 or fc.distance_to(Vector3(0, CAM_Y, 0)) > 0.001
	if moved:
		# framed otherwise than the one well as it always was (a table, upright, the menus): the
		# surroundings as big round the middle as the camera is far; then, so that what stood beside
		# the one well does not stand in front of what is framed, all of it pushed away from the
		# camera and made bigger as it goes: it looks the same
		var p0 := lurch + Vector3(0, 0, closer) + fc - Vector3(0, CAM_Y, 0) * sk
		var eye := fc + Vector3(0, 0.35, fd)
		var away := fd / maxf(fd - TABLE_FRONT * sk, 1.0) if sk > 1.0001 else 1.0
		theme_root.scale = Vector3.ONE * sk * away
		theme_root.position = eye + (p0 - eye) * away
	cam.far = 150.0 * sk * (fd / maxf(fd - TABLE_FRONT * sk, 1.0) if sk > 1.0001 else 1.0)
	if backs_moved:                                    # (the menus' camera once turned the pictures behind: no more)
		backs_moved = false
		for n: Node3D in built[theme].backs if built.has(theme) else []:
			n.transform = n.get_meta("at")


## The camera leans round the well's middle: a little towards the falling piece, down to look up at a stack
## that towers, with the phone as it is leaned. It looks at the well's middle all the while, so the well
## itself stays where it is (the board is read, and aimed at); what is behind it moves. And the place
## closes in as the stack nears the top.
func _lean(dt: float, menu: float) -> Vector3:
	var to := Vector2.ZERO
	var quiet: bool = tdata.get("still", false) or table_draw != null
	if not quiet:
		to = Vector2(World.piece_x * 0.16, (World.piece_y - 10.0) * 0.045 - World.danger * 1.5 + 0.4 * World.height)
		if tilt_on:
			var g := Input.get_gravity()
			if g.length_squared() > 1.0:
				g = g.normalized()
				tilt_mid = g if tilt_mid == Vector3.ZERO else tilt_mid.lerp(g, 1.0 - exp(-dt * 0.25))
				var d := g - tilt_mid
				to += Vector2(d.x, d.y).limit_length(0.30) * 7.0
	orbit = orbit.lerp(to * (1.0 - 0.7 * menu), 1.0 - exp(-dt * (2.2 if not tilt_on else 4.5)))
	var near := 0.0 if quiet else 2.4 * smoothstep(0.0, 1.0, World.danger) + 0.5 * World.drive
	closer = lerpf(closer, near * (1.0 - menu), 1.0 - exp(-dt * 1.3))
	return Vector3(orbit.x, orbit.y, 0.0)


func _noise(k: float) -> float:
	return sin(time * 41.0 + k * 17.0) * 0.6 + sin(time * 67.0 + k * 31.0) * 0.4


func add_trauma(t: float) -> void:
	trauma = minf(1.0, trauma + t * (1 + 0.25 * (ses.heat if heat_over < 0 else heat_over)) * (1.0 if shake_m > 0 else 0.0))


# -- effects ---------------------------------------------------------------------------------
func _emit(p: Bits, at: Vector3, vel: Vector3, size: float, life: float, c: Color) -> void:
	p.throw(at + at_off, vel, c.srgb_to_linear(), size, life * (1.15 if p == chunks else 0.75), rng.randf(), at_off.y - 1.4 if p == chunks else -99.0)


func _shatter(at: Vector3, kind: int, n: int, sp: int, speed: float, bias: Vector3) -> void:
	var fx: Dictionary = fx_now
	var c := pal[kind]
	var hi := c.lerp(Color.WHITE, 0.5)
	var p := at + at_off
	var fl := at_off.y - 1.4
	for k in n:
		var d := Vector3(rng.randf() - 0.5, rng.randf() - 0.35, rng.randf() - 0.3)
		chunks.throw(p + d * 0.7, d * speed * (0.6 + rng.randf()) + bias, c if k else hi, fx.size * (0.6 + rng.randf() * 0.9), 0.7 + rng.randf() * 0.5, rng.randf(), fl)
	for k in sp:
		var d := Vector3(rng.randf() - 0.5, rng.randf() - 0.4, rng.randf() - 0.3).normalized()
		sparks.throw(p, d * speed * (0.8 + rng.randf() * 1.2) + bias * 0.5, spark_c.lerp(c, rng.randf() * 0.6), 0.10 + rng.randf() * 0.12, 0.3 + rng.randf() * 0.45, 0.0, -99.0)


func _ring(at: Vector3, size: float, dur: float, c: Color, flat := false) -> void:
	for r: Array in shocks:
		if r[1] >= r[2]:
			r[1] = 0.0
			r[2] = dur
			r[3] = size
			r[0].position = at + at_off
			r[0].rotation = Vector3(-PI / 2 if flat else 0.0, 0, 0)
			var m := r[0].material_override as ShaderMaterial
			m.set_shader_parameter("col", c)
			m.set_shader_parameter("sd", rng.randf())
			m.set_shader_parameter("power", 0.8)
			r[0].visible = true
			return


func _bar(row: float, c: Color, dur: float) -> void:
	_flare(1, Vector3(0, row + 0.5, 0.62), Vector2(5.0, 0.5), dur, c.srgb_to_linear() * 2.0)


## Where the hold (0) or next (1) panel is on the screen now.
func panel_rect(i: int) -> Rect2:
	if i >= panels.size() or not is_instance_valid(panels[i]):
		return Rect2()
	var p := panels[i].position
	if panels[i].get_meta("no", false):
		return Rect2()
	var h: Vector2 = panels[i].get_meta("half")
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
	World.land = 1.0
	_gust(Vector3(x + 0.5 - 4.0, to, 0), 1.0)
	var cl: PackedInt32Array = Rules.CELLS[t][r]
	var low := {}
	var high := {}
	for k in range(0, 8, 2):
		low[cl[k]] = maxi(low.get(cl[k], -9), cl[k + 1])
		high[cl[k]] = mini(high.get(cl[k], 9), cl[k + 1])
	_contacts(t, r, x, to, clampf(0.6 + dist * 0.05, 0.6, 1.2))
	for c: int in low:
		var wx := x + c + 0.5 - 5.0
		var fy: float = to - low[c]
		for k in 3:
			var s := -1.0 if rng.randf() < 0.5 else 1.0
			chunks.throw(Vector3(wx + s * 0.3, fy + 0.08, rng.randf() * 0.8 - 0.2) + at_off, Vector3(s * (2 + rng.randf() * 6), 2 + rng.randf() * 6, rng.randf() * 7),
				pal[t] if k % 2 else dust_c, fx_now.size * (0.3 + rng.randf() * 0.4), 0.4 + rng.randf() * 0.3, rng.randf(), at_off.y - 1.4)
		for k in 2 + ses.heat:
			sparks.throw(Vector3(wx, fy + 0.05, 0.4) + at_off, Vector3((rng.randf() - 0.5) * 26, 3 + rng.randf() * 8, rng.randf() * 8), spark_c, 0.09, 0.25 + rng.randf() * 0.2, 0.0, -99.0)
		if dist > 1:
			var top: float = from - high[c] + 1
			var bot: float = to - high[c] + 1
			_flare(2, Vector3(wx, (top + bot) * 0.5, 0.1), Vector2(0.48, maxf(0.1, top - bot) * 0.5), 0.26, pal[t] * 1.5)


## Something came down here: what grows and hangs in a theme's blocks feels it (the shaders' gust).
func _gust(at: Vector3, k: float) -> void:
	if k >= gust:
		gust = k
		gust_at = at + at_off


func _on_locked(i: Dictionary) -> void:
	var rows: Array = i.rows
	var cleared: int = i.cleared
	scorch_to = maxf(0.0, scorch_to - 0.14)
	if cleared == 0:
		if not i.hard:
			add_trauma(0.08)
			kick_v += Vector3(0, -2.0, 0) * shake_m
			_gust(Vector3(World.piece_x, World.piece_y, 0), 0.45)
		return
	if i.landing:                       # its rows have gone one by one already
		if i.pc:
			_all_clear()
		return
	if table_draw == null:
		joins.sync(ses.game.grid, rows, i.colors)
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
	var goes := Clears.of(theme)
	var per := maxi(1, roundi((3 + mini(cleared, 4)) * float(goes.extra)))
	if rows.size() > 6:
		per = 1
	var mid := 0.0
	for r: int in rows:
		mid += (r + 0.5) / rows.size()
	var from := clampf(World.piece_x + 4.5, 0.0, 9.0) if table_draw == null else 4.5
	var hold_ := BREATH if big else 0.0
	for k in rows.size():
		var r: int = rows[k]
		var cols: PackedByteArray = i.colors[k]
		for c in Rules.W:
			var at := Vector3(c + 0.5 - 5.0, r + 0.5, 0)
			_go(at, cols[c] - 1, ((joins.went[k * Rules.W + c] + 0.5) / 64.0) if joins.placed and joins.went.size() > k * Rules.W + c else fmod((r * 10 + c) * 0.377, 1.0), hold_ + absf(c - from) * 0.010, 7 if big else 0)
			if not big:
				_shatter(at, cols[c] - 1, per, 1, 11.0, Vector3((c - 4.5) * 1.2, (r + 0.5 - mid) * 3.0 + 3.5, 3.0))
				if goes.dust > 0.0 and c % 2 == k % 2:
					_puff(at + Vector3(0, 0, 0.4), Vector3((c - 4.5) * 0.4, 0.8, 1.5), 1.3 + rng.randf() * 0.8, 0.5 + rng.randf() * 0.35, 0.28 * float(goes.dust))
		if k < 8 and not big:
			_bar(r, Color.WHITE.lerp(Color(fx_now.spark), 0.4), 0.25)
	var at := Vector3(0, mid, 0)
	World.clear = minf(1.0, World.clear + 0.25 * cleared)
	World.clear_t = 0.0
	World.clear_y = mid
	World.clear_n = cleared if table_draw == null else 0
	if big:
		# everything holds its breath, the rows white hot; and then
		boom_in = BREATH
		boom_c = at
		boom_p = 1.0
		boom_off = at_off
		add_trauma(0.22)
		big_rows = i.colors.size()
	else:
		add_trauma(0.2 * cleared + (0.35 if i.spin == 2 else 0.0))
		kick_v += Vector3(0, -3.0 * cleared, -2.0 * cleared) * shake_m
		_boom(at, 0.30 * cleared, Color(fx_now.spark))
		if i.spin == 2:
			_ring(at, 9.0, 0.5, pal_ui[Rules.T])
			_flash(0.22, pal_ui[Rules.T])
	if i.pc:
		_all_clear()


func _all_clear() -> void:
	add_trauma(0.6)
	_ring(Vector3(0, 2, 0), 18.0, 1.0, Color(fx_now.spark))
	_flash(0.5, Color.WHITE)
	_boom(Vector3(0, 1, 0), 1.6, Color(fx_now.spark))
	for k in 80:
		_emit(sparks, Vector3(rng.randf_range(-5, 5), 0.2, 0), Vector3((rng.randf() - 0.5) * 6, 10 + rng.randf() * 25, rng.randf() * 6), 0.16, 0.8 + rng.randf() * 0.5, pal_ui[k % 7])


## Four lines, and each blast of a cascade (power 1, 1.2, 1.4...): the big one.
func kaboom(at: Vector3, power := 1.0) -> void:
	trauma = maxf(trauma, shake_m if shake_m > 0 else 0.0)
	var side := -1.0 if rng.randf() < 0.5 else 1.0
	World.boom_side = side
	World.boom_t = 0.0
	kick_v += Vector3(side * 8.0, -34, 40) * shake_m * power
	sway_v += Vector3(0.34, side * 0.22, side * 0.46) * shake_m * power
	lurch_v += Vector3(side * 5.0, -6.0, -30.0) * shake_m * power
	punch = minf(0.22, 0.13 * maxf(0.35, shake_m) * power)
	var c := Color(fx_now.spark)
	_flash(minf(0.55, 0.40 * power), c.lerp(Color.WHITE, 0.6))
	aberr = minf(1.6, 1.1 * power)
	wave(at, 1.1 * power)
	_boom(at, 1.35 * power, c.lerp(Color.WHITE, 0.1))
	_ring(at + Vector3(0, 0, 0.8), 22.0 * power, 0.75, c.lerp(Color.WHITE, 0.5))
	_ring(at, 13.0 * power, 1.0, Themes.ui(theme, "hot"))
	_ring(Vector3(0, -0.6, 0), 24.0 * power, 0.9, c, true)
	scorch_kind = 0
	scorch_c = Vector3(at.x, at.y + 0.6, 5.2 * minf(power, 1.4))
	scorch_to = 1.0
	scorch_k = maxf(scorch_k, 0.7)
	scorch_hot = 1.0
	var few := 0.5 if light else 1.0
	for k in int(90 * power * few):
		var a := rng.randf() * TAU
		var s := (20 + rng.randf() * 40) * power
		sparks.throw(at + at_off, Vector3(cos(a) * s, sin(a) * s, (rng.randf() - 0.2) * 26), spark_c.lerp(Color.WHITE, rng.randf() * 0.5), 0.16 + rng.randf() * 0.14, 0.45 + rng.randf() * 0.4, 0.0, -99.0)
	for k in int(40 * few):                            # embers, that hang about
		var a := rng.randf() * TAU
		sparks.throw(at + Vector3(cos(a) * 3.0, rng.randf() * 3.0, 0.5) + at_off, Vector3(cos(a) * (4 + rng.randf() * 9), 4 + rng.randf() * 12, rng.randf() * 7), Themes.ui(theme, "hot").srgb_to_linear().lerp(spark_c, rng.randf()), 0.07 + rng.randf() * 0.07, 0.9 + rng.randf() * 0.9, 0.0, -99.0)
	# what is knocked off the surroundings: up from the floor on both sides, some past the eye
	for k in int(44 * power * few):
		var sd := -1.0 if k % 2 else 1.0
		chunks.throw(Vector3(sd * (6.0 + rng.randf() * 7.0), -1.0 + rng.randf() * 2.0, -3.0 + rng.randf() * 4.0) + at_off, Vector3(sd * rng.randf() * 7.0, 12 + rng.randf() * 24, 2 + rng.randf() * 18) * power,
			dust_c.lerp(pal[k % 7], 0.35), fx_now.size * (0.5 + rng.randf() * 1.2), 1.0 + rng.randf() * 0.6, rng.randf(), at_off.y - 1.4)
	# and the dust: out along the floor, up the walls, and it hangs there
	for k in int(26 * few):
		var sd := -1.0 if k % 2 else 1.0
		_puff(Vector3(sd * (5.5 + rng.randf() * 4.0), -0.6 + rng.randf() * 9.0, -2.5 + rng.randf() * 3.0), Vector3(sd * (3.0 + rng.randf() * 9.0), 1.0 + rng.randf() * 3.0, 0.4), 4.5 + rng.randf() * 4.5, 1.8 + rng.randf() * 1.8, 0.46)
	for k in int(9 * few):
		_puff(at + Vector3(rng.randf_range(-4, 4), rng.randf_range(-2, 3), 0.6), Vector3(rng.randf_range(-6, 6), 2.0 + rng.randf() * 5.0, 2.0), 3.0 + rng.randf() * 2.0, 0.6 + rng.randf() * 0.5, 0.26)


func _on_smash(i: Dictionary) -> void:
	var hit := []
	for h: Array in i.hit:
		hit.append([h[0], h[1]])
	var cells := []
	var cl: PackedInt32Array = Rules.CELLS[i.type][i.rot]
	for k in range(0, 8, 2):
		cells.append((i.to - cl[k + 1]) * Rules.W + i.x + cl[k])
	dive = {"type": i.type, "rot": i.rot, "x": i.x, "from": i.from, "to": i.to, "y": float(i.from), "t": 0.0, "hit": hit, "cells": cells, "hit_floor": false}
	_flash(0.18, Color("ff7a2a"))
	kick_v += Vector3(0, -6, 0) * shake_m
	dirty = true


## The smash gets to the floor: not a ball of light like the four lines' but a pillar of fire, from the
## floor to over the top, that leaves the wall behind it burnt in its own width.
func _smash_impact() -> void:
	var cl: PackedInt32Array = Rules.CELLS[dive.type][dive.get("rot", 0)]
	var lo := 9
	var hi := -9
	for k in range(0, 8, 2):
		lo = mini(lo, cl[k])
		hi = maxi(hi, cl[k])
	var x0: float = dive.x + lo - 5.0
	var x1: float = dive.x + hi - 4.0
	var at := Vector3((x0 + x1) * 0.5, 0.5, 0)
	World.smash_t = 0.0
	World.boom_t = 0.0
	World.boom_side = signf(at.x + 0.01)
	trauma = 1.0 if shake_m > 0 else 0.0
	kick_v += Vector3(0, -62, 14) * shake_m
	sway_v += Vector3(0.46, 0, 0.12 if rng.randf() < 0.5 else -0.12) * shake_m
	lurch_v += Vector3(0, -16, -12) * shake_m
	punch = 0.13 * maxf(0.35, shake_m)
	_flash(0.34, Color("ffb060"))
	aberr = 1.0
	wave(at, 1.3)
	_boom(at + Vector3(0, 5, 0), 1.7, Color("ff7a2a"))
	_flare(3, Vector3(at.x, 13.0, 0.75), Vector2((x1 - x0) * 0.5 + 0.9, 13.5), 0.95, Color(1.0, 0.24, 0.04) * 1.5)
	_flare(3, Vector3(at.x, 13.0, 0.85), Vector2((x1 - x0) * 0.5 + 0.1, 13.5), 0.6, Color(1.0, 0.55, 0.16) * 1.6)
	_ring(at + Vector3(0, -0.3, 0), 18.0, 0.7, Color("ff8a30"), true)
	_ring(at + Vector3(0, 0, 0.8), 9.0, 0.5, Color("ffb050"))
	scorch_kind = 1
	scorch_c = Vector3(x0, x1, 0)
	scorch_to = 1.0
	scorch_k = maxf(scorch_k, 0.8)
	scorch_hot = 1.4
	var few := 0.5 if light else 1.0
	for k in int(120 * few):                           # straight up, the lot of it
		var y := rng.randf()
		sparks.throw(Vector3(rng.randf_range(x0, x1), y * y * 14.0, 0.6) + at_off, Vector3((rng.randf() - 0.5) * 7.0, 18 + rng.randf() * 42, rng.randf() * 8.0), Color(1.0, 0.13, 0.01).lerp(Color(1.0, 0.72, 0.24), rng.randf()), 0.12 + rng.randf() * 0.12, 0.5 + rng.randf() * 0.7, 0.0, -99.0)
	for k in int(34 * few):
		chunks.throw(at + at_off, Vector3((rng.randf() - 0.5) * 26, 8 + rng.randf() * 26, rng.randf() * 16), pal[dive.type].lerp(dust_c, rng.randf() * 0.7), fx_now.size * (0.5 + rng.randf()), 1.1, rng.randf(), at_off.y - 1.4)
	for k in int(16 * few):
		var sd := -1.0 if k % 2 else 1.0
		_puff(Vector3(at.x + sd * (0.5 + rng.randf() * 2.0), 0.2 + rng.randf() * 1.5, 0.6 if k < 6 else -1.5), Vector3(sd * (6 + rng.randf() * 14), 1 + rng.randf() * 3, 1.0), 2.6 + rng.randf() * 3.0, 0.9 + rng.randf() * 1.3, 0.28)


func _on_blast(kind: int, chain: int, centre: Vector2) -> void:
	dirty = true
	var at := Vector3(centre.x, centre.y, 0)
	if kind == Blast.SOFT:
		_ring(at, 20.0, 1.3, Themes.ui(theme, "accent"))
		add_trauma(0.2)
		_boom(at, 0.7, Themes.ui(theme, "accent"))
		for k in 70:
			_emit(sparks, Vector3(rng.randf_range(-5, 5), rng.randf_range(0, 20), 0), Vector3((rng.randf() - 0.5) * 5, 2 + rng.randf() * 6, rng.randf() * 4), 0.16, 1.0, Themes.ui(theme, "accent"))
		return
	if table_draw == null:
		joins.scatter()
	vis = []
	air_n = -1
	heats = PackedFloat32Array()                      # the nearer the blast, the hotter it starts
	if table_draw == null:
		for b in ses.blast.used:
			var p := Blast.cell_pos(ses.blast.cell[b])
			var d := absf(p.x - at.x) * 1.5 if kind == Blast.SMASH else Vector2(p.x - at.x, p.y - at.y).length()
			heats.append(clampf(1.25 - d / 11.0, 0.0, 1.0) * (1.0 if ses.blast.state[b] == Blast.FLY else 0.5))
	if kind == Blast.BAKETRIS and chain <= 1:
		World.blasts += 1
	if chain >= 2:
		kaboom(at, 1.0 + 0.2 * (chain - 1))
		for k in 60:
			_emit(sparks, Vector3(rng.randf_range(-5, 5), 0.3, 0.4), Vector3((rng.randf() - 0.5) * 10, 22 + rng.randf() * 34, rng.randf() * 14), 0.2, 0.9, Themes.ui(theme, "hot").lerp(Color.WHITE, rng.randf() * 0.4))
		return
	add_trauma(0.7)
	kick_v += Vector3(0, 16, 24) * shake_m
	sway_v += Vector3(-0.24, 0.0, 0.16 if rng.randf() < 0.5 else -0.16) * shake_m
	lurch_v += Vector3(0, 3.0, -14.0) * shake_m
	boom_e = maxf(boom_e, 2.0)


## A row the landing has filled goes, with the rest still in the air.
func _on_landing_row(i: Dictionary) -> void:
	var r: int = i.row
	var goes := Clears.of(theme)
	for c in Rules.W:
		var at := Vector3(c - 4.5, r + 0.5, 0)
		_go(at, i.colors[c] - 1, fmod((r * 10 + c) * 0.377, 1.0))
		_shatter(at, i.colors[c] - 1, 1, 1, 12.0 * float(goes.extra), Vector3((c - 4.5) * 1.4, 3.5, 5.0))
	_bar(r, Color.WHITE.lerp(Color(fx_now.spark), 0.5), 0.28)
	add_trauma(0.16)
	kick_v += Vector3(0, -5.0, -3.0) * shake_m
	_boom(Vector3(0, r + 0.5, 0), 0.5 + 0.12 * minf(i.n, 6), Color(fx_now.spark), false)
	World.clear = minf(1.0, World.clear + 0.2)
	World.clear_t = 0.0
	World.clear_y = r + 0.5
	World.clear_n = 1


## A block hit the glass.
func _on_glass(at: Vector3) -> void:
	add_trauma(0.45)
	kick_v += Vector3(0, 0, 16) * shake_m
	sway_v += Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5) * 0.5 * shake_m
	_flash(0.12, Color.WHITE)
	for k in 10:
		_emit(chunks, at, Vector3((rng.randf() - 0.5) * 8, (rng.randf() - 0.5) * 8, -2 - rng.randf() * 8), 0.10, 0.5, Color.WHITE)
	if cracks_cb.is_valid():
		cracks_cb.call(_screen(at))


func _on_landed(count: int, _rows: int) -> void:
	dirty = true
	if count:
		add_trauma(0.22)
		kick_v += Vector3(0, -9, 0) * shake_m
		World.land = 1.0
		_gust(Vector3(0, 6, 0), 1.4)
		for k in 10:                                  # it all settles: dust out of the bottom of it
			_puff(Vector3(rng.randf_range(-5, 5), rng.randf() * 1.0, 0.6), Vector3(rng.randf_range(-3, 3), 0.6, 1.0), 1.6 + rng.randf(), 0.5 + rng.randf() * 0.3, 0.2)


func _on_zen_top() -> void:
	_flash(0.28, Themes.ui(theme, "accent"))


func _on_step(step: int, up: bool) -> void:
	if up:
		_flash(0.10 + 0.04 * step, HEAT_COL[step])
		_boom(Vector3(-5.8, 10, 0), 0.25 * step, HEAT_COL[step])
		kick_v += Vector3(0, 0, 4.0 * step) * shake_m


func _on_overdrive(_armed: bool) -> void:
	_flash(0.32, Color("ff5c3c"))
	aberr = 0.9
	punch = maxf(punch, 0.07)
	add_trauma(0.45)
	wave(Vector3(0, 10, 0), 0.9)
	_boom(Vector3(0, 10, 0), 1.4, Color("ff5c3c"))
	_ring(Vector3(0, 10, 0), 20.0, 0.8, Color("ff5c3c"))
	for s in [-1, 1]:
		for k in 40:
			_emit(sparks, Vector3(s * 5.3, rng.randf() * 20, 0.5), Vector3(s * (4 + rng.randf() * 16), 4 + rng.randf() * 12, rng.randf() * 8), 0.16, 0.7 + rng.randf() * 0.5, Color("ff6a2a").lerp(Color("ffd070"), rng.randf()))


func _on_end(win: bool) -> void:
	if win:
		_flash(0.5, Color.WHITE)
		for k in 160:
			_emit(sparks, Vector3(rng.randf_range(-5, 5), rng.randf_range(0, 4), 0), Vector3((rng.randf() - 0.5) * 12, 12 + rng.randf() * 24, rng.randf() * 8), 0.2, 1.0, pal_ui[k % 7])
	else:
		add_trauma(0.7)


func reset_fx() -> void:
	dive = {}
	vis = []
	air_n = -1
	gone = []
	sway_a = Vector3.ZERO
	sway_v = Vector3.ZERO
	lurch = Vector3.ZERO
	lurch_v = Vector3.ZERO
	row_t = 0.0
	joins.reset()
	trauma = 0.0
	boom_in = 0.0
	boom_e = 0.0
	boom_room = 0.0
	scorch_to = 0.0
	scorch_k = 0.0
	plast = -2
	dirty = true
	stack_top = 0
	World.reset()


func _exit_tree() -> void:
	Themes.giving_up = true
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


func _bits(n: int, shader: String, params := {}) -> Bits:
	var b := Bits.new(n)
	b.material_override = Themes.shader_mat(shader, params)
	add_child(b)
	return b


## How high the stack is, for the world and the camera.
func _heights(g: PackedByteArray) -> void:
	var hi := 0
	for i in range(g.size() - 1, -1, -1):
		if g[i]:
			hi = i / Rules.W + 1
			break
	stack_top = hi


## Which sides of a piece's cells touch another of its own (block.gdshaderinc's bits, welded), and
## which corners between them are filled. By piece and turn, four of each.
static var PATHS := _paths()        # [kind][turn]: Joins.path of its four

static func _paths() -> Array:
	return range(7).map(func(t: int) -> Array:
		return range(4).map(func(r: int) -> PackedInt32Array:
			var cl: PackedInt32Array = Rules.CELLS[t][r]
			var at: Array[Vector2i] = []
			for k in range(0, 8, 2):
				at.append(Vector2i(cl[k], -cl[k + 1]))
			return Joins.path(at)))


static func _welds() -> Array:
	var out := []
	for t in 7:
		var rs := []
		for r in 4:
			var cl: PackedInt32Array = Rules.CELLS[t][r]
			var has := {}
			for k in range(0, 8, 2):
				has[Vector2i(cl[k], -cl[k + 1])] = true
			var nb := PackedInt32Array()
			var cn := PackedInt32Array()
			for k in range(0, 8, 2):
				var c := Vector2i(cl[k], -cl[k + 1])
				var b := 0
				for d: Array in [[Vector2i(0, 1), 17], [Vector2i(0, -1), 34], [Vector2i(-1, 0), 68], [Vector2i(1, 0), 136]]:
					if has.has(c + d[0]):
						b += d[1]
				var q := 0
				for d: Array in [[Vector2i(-1, 1), 1], [Vector2i(1, 1), 2], [Vector2i(-1, -1), 4], [Vector2i(1, -1), 8]]:
					if has.has(c + d[0]):
						q += d[1]
				nb.append(b)
				cn.append(q)
			rs.append([nb, cn])
		out.append(rs)
	return out


## A block of a cleared row goes, the theme's own way (Clears), after wait s, glowing (heat 0..7) till then.
func _go(at: Vector3, kind: int, sd: float, wait := 0.0, heat := 0) -> void:
	if gone.size() < GONE_MAX:
		gone.append([at + at_off, kind, sd, gone_now + wait, heat, gone_now])


func _gone_draw(dt: float) -> void:
	gone_now += dt
	if gone.is_empty():
		if gone_b.n > 0 or gone_b.mm.visible_instance_count > 0:
			gone_b.n = 0
			gone_b.flush()
		return
	var T: float = (tdata.get("die_t", Clears.of(theme).b.z))
	var left := 0
	for q: Array in gone:
		if gone_now - q[3] < T:
			gone[left] = q
			left += 1
	var same: bool = left == gone.size() and left > 0 and gone_b.n == left and is_same(gone_kept, gone[0])
	gone.resize(left)
	if left == 0:
		gone_now = 0.0
		gone_b.n = 0
		gone_b.flush()
		return
	gone_kept = gone[0]
	if not same:
		gone_b.n = 0
		for q: Array in gone:
			gone_b.add(Transform3D(Basis(), q[0]), q[1], 1.0, q[2])
	var o := 14
	for q: Array in gone:                      # (while they are the same ones only how far each has come is written)
		if o >= gone_b.cap * BlockBuf.S:
			break
		var k: float = (gone_now - q[3]) / T
		var h := 0
		if q[4] > 0:
			h = int(q[4] * (clampf((gone_now - q[5]) / maxf(q[3] - q[5], 0.01), 0.0, 1.0) if k <= 0.0 else exp(-k * 3.0)) + 0.5)
		gone_b.buf[o] = h + clampf(k, 0.0, 0.985)
		o += BlockBuf.S
	gone_b.flush()


var gone_kept: Variant = null

## The pass over everything (the shock wave, the flash, the split colours): only while there is one of them.
func _post_step() -> void:
	if post == null:
		return
	var ab := aberr + 0.15 * maxf(0.0, heat_s - 2.0) * beat
	var on: bool = flash > 0.002 or wave_t >= 0.0 or ab > 0.02 or tdata.get("post", 0.0) > 0.0 or morph_from >= 0
	if post_rect:
		post_rect.visible = on
	if on:
		post.set_shader_parameter("flash", flash * flash_m)
		post.set_shader_parameter("flash_col", flash_col)
		post.set_shader_parameter("aberr", ab)
		post.set_shader_parameter("wave", wave_t)
		post.set_shader_parameter("wave_at", wave_at)
		post.set_shader_parameter("wave_k", wave_k)


## A flash of the whole screen: never more than three in a second, whatever goes off.
func _flash(k: float, c: Color) -> void:
	if time - flash_at < 0.36:
		k = minf(k, flash)
	elif k > 0.1:
		flash_at = time
	if k > flash:
		flash = k
		flash_col = c


## A blast's light, on the blocks, the wall behind them and the place round them. k: how bright.
func _boom(at: Vector3, k: float, c: Color, room := true) -> void:
	boom_e = maxf(boom_e, k)
	boom_w = at + at_off
	boom_c4 = c.srgb_to_linear()
	if room and time - boom_last > 0.36:
		boom_last = time
		boom_room = k
		boom_r = 0.0


var globals := {}
var burnt := []

## A number for every shader, handed over when it is another one.
func _global(n: StringName, v: Vector4) -> void:
	if globals.get(n) != v:
		globals[n] = v
		RenderingServer.global_shader_parameter_set(n, v)


func _lights(dt: float) -> void:
	boom_e *= exp(-dt * 3.4)
	boom_room *= exp(-dt * 2.7)
	boom_r += dt * 3.2
	World.boom = boom_room
	World.boom_t += dt
	World.clear_t += dt
	World.smash_t += dt
	World.clear *= exp(-dt * 5.0)
	World.land *= exp(-dt * 9.0)
	if gust > 0.0:
		gust = gust * exp(-dt * 3.4) if gust > 0.01 else 0.0
		RenderingServer.global_shader_parameter_set("gust", Vector4(gust, gust_at.x, gust_at.y, 0.0))
	World.hush = move_toward(World.hush, 1.0 if boom_in > 0.0 else 0.0, dt * (22.0 if boom_in > 0.0 else 9.0))
	var e := boom_e if boom_e > 0.004 else 0.0
	_global("boom_at", Vector4(boom_w.x, boom_w.y, boom_w.z + 4.5, e))
	# its first light is the fire's colour; then it is only light, so that what it falls on has its own colours
	var bw := boom_c4.get_luminance() * 1.15 + 0.10
	var bc := boom_c4.lerp(Color(bw * 1.04, bw, bw * 0.94), smoothstep(0.04, 0.26, World.boom_t))
	_global("boom_col", Vector4(bc.r, bc.g, bc.b, 1.0))
	var s := _screen(boom_w) if boom_room > 0.004 else Vector2.ZERO
	_global("boom_uv", Vector4.ZERO if boom_room <= 0.004 else Vector4(s.x, s.y, boom_r, (boom_room if boom_room > 0.004 else 0.0) * lerpf(0.35, 1.0, flash_m)))
	var c := pal[clampi(ses.game.cur, 0, 6)] if ses.game.cur >= 0 else Color.BLACK
	var glow := piece_glow if table_draw == null else 0.0
	glow *= 1.0 + 0.8 * squash
	_global("piece_at", Vector4(World.piece_x, World.piece_y - 0.2, glow * tdata.get("piece_light", 0.55), World.piece_y - 0.5))
	_global("piece_col", Vector4(c.r, c.g, c.b, 1.0))
	World.piece_col = c
	_global("mood", Vector4(World.danger, World.level, World.hush, World.clear))
	# the burn on the wall goes as the pieces come
	scorch_k = lerpf(scorch_k, scorch_to, 1.0 - exp(-dt * 2.0))
	scorch_hot *= exp(-dt * 1.3)
	if back_mat and table_draw == null:
		var burn := [back_mat, scorch_c, scorch_k, scorch_kind, scorch_hot]
		if scorch_k < 0.002 and scorch_to == 0.0:
			burn[1] = Vector3.ZERO
			burn[2] = 0.0
			burn[4] = 0.0
		if burn == burnt:
			return
		burnt = burn
		back_mat.set_shader_parameter("scorch", Vector4(scorch_c.x + 5.0, scorch_c.y, scorch_c.z, scorch_k if scorch_kind == 0 else 0.0))
		back_mat.set_shader_parameter("scorch2", Vector4(scorch_c.x + 5.0, scorch_c.y + 5.0, 0.0, scorch_k if scorch_kind == 1 else 0.0))
		back_mat.set_shader_parameter("glow_hot", scorch_hot)


## What the place round the well feels: smoothed, so that nothing jumps.
func _mood(dt: float) -> void:
	var g := ses.game
	var ease_ := 1.0 - exp(-dt * 1.6)
	World.time = time
	World.flash = flash_m
	World.playing = menu_to < 0.5
	World.height = lerpf(World.height, clampf(stack_top / 20.0, 0.0, 1.0), ease_)
	World.danger = lerpf(World.danger, smoothstep(12.0, 18.0, float(stack_top)) if table_draw == null and ses.blast.used == 0 else 0.0, ease_)
	World.level = lerpf(World.level, clampf((g.level - 1) / 14.0, 0.0, 1.0) if g.mode == Rules.BAKETRIS or g.mode == Rules.MARATHON else 0.0, ease_)
	World.energy = ses.energy.e
	World.drive = clampf(heat_s - 2.0, 0.0, 1.0)
	World.over = move_toward(World.over, 1.0 if g.over and not g.won and World.playing else 0.0, dt * 0.8)
	World.score = g.score
	World.lines = g.lines
	World.tall = portrait


## A puff of what the place is made of. a: how thick.
func _puff(at: Vector3, vel: Vector3, size: float, life: float, a: float) -> void:
	dust.throw(at + at_off, vel, Color(dust_c.r, dust_c.g, dust_c.b, a * (0.6 if light else 1.0)), size, life, rng.randf(), -99.0)


## A light laid flat in the well's plane (flare.gdshader): how, half its size.
func _flare(kind: int, at: Vector3, half: Vector2, life: float, c: Color) -> void:
	flares.throw(at + at_off, Vector3(half.x, half.y, 0), c, 1.0, life, float(kind))


## Along every face of a piece just landed that touches something: a line of light, there and nowhere else.
func _contacts(t: int, r: int, x: int, y: int, k: float) -> void:
	var g := ses.game.grid if table_draw == null else PackedByteArray()
	var cl: PackedInt32Array = Rules.CELLS[t][r]
	var mine := {}
	for j in range(0, 8, 2):
		mine[Vector2i(x + cl[j], y - cl[j + 1])] = true
	var c := pal[t].lerp(Color.WHITE, 0.45) * (1.9 * k)
	for q: Vector2i in mine:
		var dn := q + Vector2i(0, -1)
		if not mine.has(dn) and (q.y == 0 or (not g.is_empty() and dn.y * Rules.W + dn.x < g.size() and g[dn.y * Rules.W + dn.x])):
			_flare(0, Vector3(q.x - 4.5, q.y, 0.53), Vector2(0.5, 0.13), 0.22, c)
			if k > 0.8:
				for s in [-1.0, 1.0]:
					_puff(Vector3(q.x - 4.5 + s * 0.3, q.y + 0.1, 0.5), Vector3(s * (1.2 + rng.randf() * 2.0), 0.6 + rng.randf(), 1.0), 0.7 + rng.randf() * 0.5, 0.4 + rng.randf() * 0.25, 0.22)
