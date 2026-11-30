extends SceneTree
## Renders the Steam library art and the icon from the game itself (needs a display):
##   godot --path . -s tests/art.gd -- --fresh --nofocus OUTDIR

var main: Node
var out := ""

class Title extends Control:
	var pal: Array[Color]
	var sz := 100
	var at := Vector2.ZERO
	var word := "BAKETRIS"
	var sub := ""
	func _draw() -> void:
		var f: Font = GameUI.HEAVY
		var w := 0.0
		for c in word:
			w += f.get_string_size(c, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x - sz * 0.015
		var x := at.x - w * 0.5
		var depth := int(sz * 0.075)
		for i in word.length():
			var c: Color = pal[(i * 3 + 2) % 7].lightened(0.15)
			var y := at.y + sin(i * 0.9) * sz * 0.03
			draw_string_outline(f, Vector2(x + depth, y + depth), word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, int(sz * 0.16), Color(0, 0, 0, 0.9))
			x += f.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x - sz * 0.015
		x = at.x - w * 0.5
		for i in word.length():
			var c: Color = pal[(i * 3 + 2) % 7].lightened(0.15)
			var y := at.y + sin(i * 0.9) * sz * 0.03
			for k in range(depth, 0, -1):
				draw_string(f, Vector2(x + k, y + k), word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c.darkened(0.6))
			draw_string(f, Vector2(x, y), word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
			x += f.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x - sz * 0.015
		if sub != "":
			var sw := f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz * 0.3)).x
			draw_string_outline(f, Vector2(at.x - sw * 0.5, at.y + sz * 0.42), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz * 0.3), int(sz * 0.1), Color(0, 0, 0, 0.9))
			draw_string(f, Vector2(at.x - sw * 0.5, at.y + sz * 0.42), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, int(sz * 0.3), Color("ffd070"))

func frames(n: int) -> void:
	for k in n:
		await process_frame

func setup(theme: int, smash: bool, wait: int) -> void:
	main.settings.theme = theme
	main.set_theme_now(theme)
	main.start_game(Rules.ZEN if smash else Rules.BAKETRIS)
	main.ready_t = 0
	main.view.menu_k = 0.0
	main.ui.visible = false
	await frames(3)
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var g: Rules = main.ses.game
	g.grid.fill(0)
	for row in 13:
		for c in 10:
			if c != 9 and (row < 10 or r.randf() < 0.6):
				g.grid[row * 10 + c] = 1 + r.randi() % 7
	g.cur = Rules.I
	g.rot = 1
	g.px = 7 if not smash else 3
	g.py = 18
	main.ses.energy.e = 1.0 if smash else 0.6
	main.view.heat_s = 2.0
	await frames(2)
	main.ses.press("hard")
	while main.ses.blast.used == 0:
		await frames(1)
	await frames(wait)
	main.view.flash = 0.0
	main.view.show_piece = false
	for p in main.view.panels:
		p.visible = false

func render(size: Vector2i, pos: Vector3, look: Vector3, fov: float, title: Title, name: String, transparent := false) -> void:
	var vp := SubViewport.new()
	vp.size = size
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = transparent
	if transparent:
		vp.own_world_3d = true
	root.add_child(vp)
	if not transparent:
		var cam := Camera3D.new()
		cam.fov = fov
		vp.add_child(cam)
		cam.look_at_from_position(pos, look)
		cam.make_current()
	if title:
		title.set_anchors_preset(Control.PRESET_FULL_RECT)
		title.pal = Themes.palette(1)
		vp.add_child(title)
	await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	vp.queue_free()

func title(sz: int, at: Vector2, word := "BAKETRIS", sub := "") -> Title:
	var t := Title.new()
	t.sz = sz
	t.at = at
	t.word = word
	t.sub = sub
	return t

func _initialize() -> void:
	out = OS.get_cmdline_user_args()[2]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	await frames(5)
	main.settings.path = "user://art.json"
	await setup(1, false, 9)
	await render(Vector2i(600, 900), Vector3(-5, 4.5, 21), Vector3(0, 10.6, 0), 56, title(140, Vector2(296, 210)), "capsule_600x900")
	await setup(1, false, 8)
	await render(Vector2i(920, 430), Vector3(-9, 6, 14), Vector3(-3.4, 9.5, 0), 52, title(118, Vector2(300, 235)), "header_920x430")
	await setup(2, true, 10)
	await render(Vector2i(1920, 620), Vector3(0, 9, 16.5), Vector3(0, 9.6, 0), 44, null, "hero_1920x620")
	await render(Vector2i(1280, 480), Vector3.ZERO, Vector3.ZERO, 50, title(250, Vector2(630, 300)), "logo_1280x480", true)
	# the icon: a letter over blocks in the air
	await setup(1, false, 7)
	main.view.show_piece = false
	await render(Vector2i(512, 512), Vector3(-2, 8, 12.5), Vector3(0.0, 11.0, 0), 42, title(430, Vector2(238, 400), "B"), "icon_512")
	quit()
