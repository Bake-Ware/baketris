extends SceneTree
## The theme wall's pictures (GameUI's THEME step): every theme as it is, half a game in, without the HUD,
## all on one sheet: assets/themes.webp, 9 across. Needs a display:
##   godot --path . --fixed-fps 60 --resolution 960x600 -s tools/make_thumbs.gd -- --fresh --nofocus [OUT.webp] [themes]
const W := 232
const H := 145
const ACROSS := 9

func frames(n: int) -> void:
	for k in n:
		await process_frame

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[2] if a.size() > 2 else ProjectSettings.globalize_path("res://assets/themes.webp")
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await frames(1)
	main.settings.path = "user://thumbs.json"
	main.settings.song = Settings.MUSIC_OFF
	main.settings.theme_cycle = 0
	var look: Object = load("res://tests/look.gd").new()
	var rows := ceili(Themes.COUNT / float(ACROSS))
	var sheet := Image.create(W * ACROSS, H * rows, false, Image.FORMAT_RGB8)
	var g: PackedByteArray = look.packed(8, 11)
	var ids: PackedInt32Array = look.ids[[8, 11, 9]]
	for t in Themes.COUNT:
		main.settings.theme = t
		main.set_theme_now(t)
		main.start_game(Rules.BAKETRIS)
		main.ready_t = 0
		main.ui.visible = false
		main.view.menu_k = 0.0
		main.view.menu_to = 0.0
		main.ses.settings.energy = false
		await frames(2)
		main.ses.game.grid = g.duplicate()
		main.view.joins.put(g, ids)
		main.view.dirty = true
		main.view.show_ghost = false
		main.view.rng.seed = 1
		for k in 50:
			for p: MeshInstance3D in main.view.panels:       # (after the view has said which show)
				p.position.x = 900.0
			main.view.frame_c = Vector3(0.0, 6.2, 0)
			main.view.frame_d = 17.0
			main.ses.game.cur = Rules.T
			main.ses.game.rot = 0
			main.ses.game.px = 4
			main.ses.game.py = 11
			main.ses.game.grav_acc = 0.0
			main.view.pvis = Vector2(4, 11)
			for m: MultiMeshInstance3D in [main.view.mini_mm]:
				m.visible = false
			await frames(1)
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(W, H, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(t % ACROSS * W, t / ACROSS * H))
	sheet.save_webp(out, true, 0.86)
	print("themes.webp: %d KB" % (FileAccess.get_file_as_bytes(out).size() / 1024))
	look.free()
	quit()
