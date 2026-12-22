extends SceneTree
## A phone's layout, every way it can be: real phone shapes (20:9, 19.5:9, 16:9), upright and on
## its side, with and without a notch and gesture bar, TOUCH PAD off and on (switched in a session,
## and saved on from a fresh start). The well, its hold and next, the meter, the score and the
## pad all inside the safe part of the screen, none over another; a table's wells the same; the
## menus inside it too.
##   godot --headless --fixed-fps 60 --path . -s tests/test_layout.gd -- --touch

var main: Node

func frames(n: int) -> void:
	for k in n:
		await process_frame

const SHAPES := [[1080, 2400], [1080, 2340], [1080, 1920], [720, 1600]]

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	await frames(3)
	main.settings.path = "user://test_layout.json"
	main.settings.song = Settings.MUSIC_OFF
	for sh: Array in SHAPES:
		for tall in [true, false]:
			for notch in [false, true]:
				for pad in [false, true]:
					await one(sh, tall, notch, pad)
	await fresh_with_pad()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.settings.path))
	quit(TestLib.done("layout"))

func inside(r: Rect2, safe: Rect2) -> bool:
	return safe.grow(1.0).encloses(r)

func circle(c: Vector2, r: float) -> Rect2:
	return Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)

func rect_of(a: Vector2, b: Vector2) -> Rect2:
	return Rect2(a.min(b), (a - b).abs())

## The window that shape (scaled down: a headless window), and the safe part: a notch and a
## gesture bar at the top and bottom upright, at the sides on its side.
func setup(sh: Array, tall: bool, notch: bool, pad: bool) -> String:
	var w := root.get_window()
	var sz := Vector2i(sh[0] / 2, sh[1] / 2) if tall else Vector2i(sh[1] / 2, sh[0] / 2)
	w.size = sz
	main.settings.touch_pad = pad
	main.safe_override = Rect2(0, 0, 1, 1)
	if notch:
		main.safe_override = Rect2(0, 0.057, 1, 1.0 - 0.057 - 0.026) if tall else Rect2(0.057, 0, 1.0 - 0.057 - 0.026, 1)
	await frames(2)
	main._orient()
	await frames(2)
	return "%dx%d %s%s%s" % [sh[0], sh[1], "upright" if tall else "on its side", " notched" if notch else "", " pad" if pad else ""]

func one(sh: Array, tall: bool, notch: bool, pad: bool) -> void:
	var what := await setup(sh, tall, notch, pad)
	# the menu
	main.go_menu()
	await frames(4)
	var safe: Rect2 = main.safe_rect()
	var out: Array = main.ui.hits.filter(func(h: Array) -> bool: return not inside(h[0], safe))
	TestLib.ok(out.is_empty(), "%s: the menu inside the safe part %s" % [what, out.slice(0, 2)])
	# the first run's preparation: its SKIP inside too, and over none of the menu's own buttons
	var cold: Array = main.cold.duplicate()
	main.cold = [1, 2, 3]
	await frames(2)
	var skip: Array = main.ui.hits.filter(func(h: Array) -> bool: return h[1] == "skip")
	TestLib.ok(skip.size() == 1 and inside(skip[0][0], safe), "%s: SKIP inside the safe part" % what)
	out = main.ui.hits.filter(func(h: Array) -> bool: return h[1] != "skip" and skip.size() == 1 and h[0].intersects(skip[0][0]))
	TestLib.ok(out.is_empty(), "%s: SKIP over no button %s" % [what, out.slice(0, 2)])
	main.cold = cold
	await frames(1)
	main.mode = Rules.MARATHON
	main.go_step(main.STEP_LEVEL)
	await frames(3)
	out = main.ui.hits.filter(func(h: Array) -> bool: return not inside(h[0], safe))
	TestLib.ok(out.is_empty(), "%s: the wizard inside it %s" % [what, out.slice(0, 2)])
	# play
	main.start_game(Rules.BAKETRIS)
	main.ready_t = 0
	main.view.menu_k = 0.0
	main.view.menu_to = 0.0
	await frames(4)
	var v: BoardView = main.view
	var parts := {}
	parts.well = rect_of(v.on_screen(Vector3(-5.6, 21.0, 0.5)), v.on_screen(Vector3(5.6, -0.7, 0.5)))
	parts.meter = rect_of(v.on_screen(Vector3(-6.0, 19.0, 0.2)), v.on_screen(Vector3(-5.7, 1.0, 0.2)))
	parts.hold = v.panel_rect(0)
	parts.next = v.panel_rect(1)
	if tall:
		var hr: Rect2 = parts.hold
		parts.score = Rect2(hr.position.x, hr.position.y - 70, parts.next.end.x - hr.position.x, 66)
	else:
		parts.score = v.panel_rect(2)                       # (the score's own plate, and the standings' under it)
		parts.stand = v.panel_rect(3)
	for k: String in parts:
		TestLib.ok(inside(parts[k], safe), "%s: the %s inside the safe part (%s in %s)" % [what, k, parts[k], safe])
	for a: String in parts:
		for b: String in parts:
			if a != "meter" and b != "meter" and a < b and not (a == "hold" and b == "well") and not (a == "next" and b == "well"):
				TestLib.ok(not (parts[a] as Rect2).grow(-1.0).intersects(parts[b]), "%s: %s clear of %s" % [what, a, b])
	if tall:
		for k: String in ["hold", "next"]:
			TestLib.ok(not (parts[k] as Rect2).intersects(parts.well), "%s: %s over the well, not on it" % [what, k])
	if pad:
		var L: Dictionary = main.touch.pad_layout()
		var pr := [circle(L.dpad[0], L.dpad[1])]
		for b: Array in L.buttons:
			pr.append(circle(b[1], b[2]))
		for r: Rect2 in pr:
			TestLib.ok(inside(r, safe), "%s: the pad inside the safe part (%s in %s)" % [what, r, safe])
			for k: String in parts:
				TestLib.ok(not r.intersects(parts[k]), "%s: the pad clear of the %s (%s, %s)" % [what, k, r, parts[k]])
		TestLib.ok(L.dpad[1] > 40.0, "%s: a pad big enough to use (radius %.0f)" % [what, L.dpad[1]])
	# a table: VS CPU
	main.multi.slots = [{"kind": Multi.HUMAN, "device": Touch.DEVICE, "cpu": 1, "level": 1}, {"kind": Multi.CPU, "device": -1, "cpu": 1, "level": 1}]
	main.start_multi(Multi.M_VERSUS)
	main.multi.ready_t = 0
	await frames(4)
	var td: TableDraw = v.table_draw
	var wells := []
	for o: Vector3 in td.origins:
		wells.append(rect_of(v.on_screen(o + Vector3(-6.0, 21.3, 0.5)), v.on_screen(o + Vector3(10.5, -1.5, 0.5))))
	for r: Rect2 in wells:
		TestLib.ok(inside(r, safe), "%s: a table's well inside the safe part (%s in %s)" % [what, r, safe])
	if pad:
		var L: Dictionary = main.touch.pad_layout()
		for r: Rect2 in [circle(L.dpad[0], L.dpad[1])] + L.buttons.map(func(b: Array) -> Rect2: return circle(b[1], b[2])):
			for wr: Rect2 in wells:
				TestLib.ok(not r.intersects(wr), "%s: the pad clear of a table's well" % what)
	main.multi.leave()
	main.go_menu()
	await frames(2)

## TOUCH PAD saved on, the game started afresh upright: laid out for it from the first frame.
func fresh_with_pad() -> void:
	main.settings.touch_pad = true
	main.settings.save()
	var w := root.get_window()
	w.size = Vector2i(540, 1200)
	main.safe_override = Rect2(0, 0.057, 1, 0.917)
	main.queue_free()
	await frames(2)
	main = load("res://main.tscn").instantiate()
	main.safe_override = Rect2(0, 0.057, 1, 0.917)
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	main.settings.path = "user://test_layout.json"
	main.settings.load_file()
	main._orient()
	await frames(2)
	TestLib.ok(main.settings.touch_pad, "a fresh start, TOUCH PAD saved on")
	main.start_game(Rules.BAKETRIS)
	main.ready_t = 0
	main.view.menu_k = 0.0
	main.view.menu_to = 0.0
	await frames(4)
	var v: BoardView = main.view
	var well := rect_of(v.on_screen(Vector3(-5.6, 21.0, 0.5)), v.on_screen(Vector3(5.6, -0.7, 0.5)))
	var L: Dictionary = main.touch.pad_layout()
	TestLib.ok(well.end.y < (L.dpad[0] as Vector2).y - L.dpad[1], "from a fresh start, the well over the pad (well to %.0f, pad from %.0f)" % [well.end.y, (L.dpad[0] as Vector2).y - L.dpad[1]])
