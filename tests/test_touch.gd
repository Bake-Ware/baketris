extends SceneTree
## Touch, through the engine's own touch events: in play the piece follows the finger, a tap
## turns it, a quick swipe down drops and up holds, a slow drag down does nothing, a flick
## straight after a sideways move does not drop; a tap over the well pauses; the on-screen pad;
## the menus by tapping what is drawn, swiping the theme tabs, dragging a list; the back gesture.
##   godot --headless --fixed-fps 60 --path . -s tests/test_touch.gd -- --touch

var main: Node
var t: Touch

func frames(n: int) -> void:
	for k in n:
		await process_frame

## (The engine takes a touch's place on the window to the UI's units: given here in UI units.)
func win(p: Vector2) -> Vector2:
	return p * Vector2(root.get_window().size) / root.get_visible_rect().size

func touch(i: int, p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = win(p)
	e.pressed = down
	Input.parse_input_event(e)
	await frames(1)

func drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = win(p)
	Input.parse_input_event(e)
	await frames(1)

## A finger from a to b in n steps, taking ms (real time: the swipe's speed is measured in it).
func stroke(a: Vector2, b: Vector2, n: int, ms: int, lift := true) -> void:
	await touch(0, a, true)
	for k in n:
		OS.delay_msec(ms / n)
		await drag(0, a.lerp(b, (k + 1.0) / n))
	if lift:
		await touch(0, b, false)

func tap(p: Vector2) -> void:
	await touch(0, p, true)
	await touch(0, p, false)

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	await frames(3)
	main.settings.path = "user://test_touch.json"
	main.settings.song = Settings.MUSIC_OFF
	t = main.touch
	TestLib.ok(Touch.available(), "a touch screen (--touch)")
	TestLib.ok(main.rows.has("TOUCH PAD") and main.rows.has("DRAG SPEED"), "its settings")
	await play()
	await pad()
	await menus()
	await versus()
	await upright()
	if main.phone():
		await graphics()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.settings.path))
	quit(TestLib.done("touch"))

func centre() -> Vector2:
	return main.view.on_screen(Vector3(0, 8, 0))

func cell() -> float:
	return t._cell()

func play() -> void:
	main.start_game(Rules.BAKETRIS)
	main.ready_t = 0
	main.view.menu_k = 0.0
	main.view.menu_to = 0.0
	await frames(4)
	TestLib.eq(main.state, main.PLAY, "in play")
	var g: Rules = main.ses.game
	await frames(2)
	var x := g.px
	var c := centre()
	await stroke(c, c + Vector2(cell() * 3.0 + t.DEAD_DP * t.dp, 0), 6, 120)
	TestLib.eq(g.px, x + 3, "three blocks to the right: three columns")
	x = g.px
	await stroke(c, c - Vector2(cell() * 2.0 + t.DEAD_DP * t.dp, 0), 6, 120)
	TestLib.eq(g.px, x - 2, "two to the left")
	x = g.px
	await stroke(c, c + Vector2(cell() * 0.3, 0), 2, 20)
	TestLib.eq(g.px, x, "a little wobble moves nothing")
	var r := g.rot
	await tap(c)
	TestLib.ok(g.rot == (r + 1) % 4 or (g.cur == Rules.O and t.log_[-1] == "cw"), "a tap turns it")
	var n := g.pieces
	await stroke(c, c + Vector2(0, 220 * t.dp), 6, 1400)
	TestLib.eq(g.pieces, n, "a slow drag down drops nothing")
	await frames(4)
	n = g.pieces
	await stroke(c, c + Vector2(0, 90 * t.dp), 3, 60)
	await frames(4)
	TestLib.eq(g.pieces, n + 1, "a quick swipe down drops it")
	await frames(12)
	var h := g.hold
	await stroke(c, c - Vector2(0, 90 * t.dp), 3, 60)
	TestLib.ok(g.hold != h, "a swipe up holds")
	await frames(12)
	n = g.pieces
	await touch(0, c, true)
	for k in 4:
		OS.delay_msec(20)
		await drag(0, c + Vector2((cell() * 1.2 + t.DEAD_DP * t.dp) * (k + 1) / 4.0, 0))
	await drag(0, c + Vector2(cell() * 1.2 + t.DEAD_DP * t.dp, 80 * t.dp))
	await touch(0, c + Vector2(cell() * 1.2, 80 * t.dp), false)
	await frames(4)
	TestLib.eq(g.pieces, n, "a flick down straight after moving it sideways does not drop")
	await stroke(c, c + Vector2(0, 90 * t.dp), 3, 60)        # dropped: a new piece, its hold free
	await frames(12)
	var ses: Session = main.ses
	ses.energy.e = 0.99
	ses.energy.gain(0.5)
	await frames(2)
	TestLib.ok(ses.energy.full, "(the meter full)")
	await stroke(c, c - Vector2(0, 90 * t.dp), 3, 60)
	TestLib.ok(ses.bank and not ses.energy.full, "a swipe up at a full meter banks the OVERDRIVE in the hold slot")
	await frames(12)
	await tap(Vector2(c.x, t._top_y() - 20))
	TestLib.eq(main.state, main.PAUSE, "a tap over the well pauses")
	var hits: Array = main.ui.hits.filter(func(h: Array) -> bool: return h[1] == "item" and h[2] == 0)
	TestLib.ok(not hits.is_empty(), "RESUME can be tapped")
	if hits:
		await tap((hits[0][0] as Rect2).get_center())
		TestLib.eq(main.state, main.READY, "RESUME")
	main.ready_t = 0
	await frames(3)
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(1)
	TestLib.eq(main.state, main.PAUSE, "the back gesture pauses")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(1)
	TestLib.eq(main.state, main.READY, "and again goes back to play")
	main.ready_t = 0
	await frames(3)

func pad() -> void:
	main.settings.touch_pad = true
	await frames(2)
	var g: Rules = main.ses.game
	var L := t.pad_layout()
	var x := g.px
	await tap(L.dpad[0] - Vector2(L.dpad[1] * 0.7, 0))
	TestLib.eq(g.px, x - 1, "the pad: left %s %s" % [L, t.log_.slice(-3)])
	var r := g.rot
	await tap(L.buttons[0][1])
	TestLib.ok(g.rot == (r + 1) % 4 or (g.cur == Rules.O and t.log_[-1] == "cw"), "A turns (%s)" % [t.log_.slice(-2)])
	await tap(L.buttons[1][1])
	TestLib.ok(g.rot == r or g.cur == Rules.O, "B turns back")
	var n := g.pieces
	await tap(L.buttons[3][1])
	await frames(4)
	TestLib.eq(g.pieces, n + 1, "DROP")
	main.settings.touch_pad = false
	main.go_menu()
	await frames(5)

func hit_of(kind: String, arg: Variant) -> Variant:
	for h: Array in main.ui.hits:
		if h[1] == kind and h[2] == arg:
			return (h[0] as Rect2).get_center()
	return null

func menus() -> void:
	main.go_menu()
	await frames(3)
	var p: Variant = hit_of("item", main.MENU_ITEMS.find("MARATHON"))
	TestLib.ok(p != null, "MARATHON is there to tap")
	await tap(p)
	TestLib.eq([main.mode, main.step], [Rules.MARATHON, main.STEP_LEVEL], "a tap on MARATHON: picked, on to its level")
	await frames(1)
	p = hit_of("item", 6)
	await tap(p)
	TestLib.eq([main.settings.start_level, main.step], [7, main.STEP_LEVEL], "a tap on a level picks it")
	p = hit_of("key", "A")
	await tap(p)
	TestLib.eq(main.step, main.STEP_MUSIC, "the A button on the screen: on")
	await frames(1)
	p = hit_of("key", "A")
	await tap(p)
	TestLib.eq(main.step, main.STEP_THEME, "THEME")
	await frames(1)
	var tab: int = main.tab
	var c := Vector2(360, 450)
	await stroke(c, c - Vector2(140 * t.dp, 0), 4, 60)
	TestLib.eq(main.tab, tab + 1, "a swipe to the left: the next tab")
	await stroke(c, c + Vector2(140 * t.dp, 0), 4, 60)
	TestLib.eq(main.tab, tab, "and back")
	await frames(1)
	var sel: int = main.sel
	await stroke(c, c - Vector2(0, 100 * t.dp), 6, 80)
	TestLib.ok(main.sel > sel, "a drag up goes down the list (%d to %d)" % [sel, main.sel])
	await frames(1)
	p = hit_of("item", main.sel + 1)
	await tap(p)
	var picked: int = main.tab_list(main.tab)[main.sel]
	TestLib.eq(main.settings.theme, picked, "a tap on a theme picks it")
	p = hit_of("crumb", main.STEP_MODE)
	await tap(p)
	TestLib.eq(main.step, main.STEP_MODE, "a tap on MODE in the steps goes back there")
	await frames(1)
	p = hit_of("key", "Y")
	await tap(p)
	TestLib.eq(main.state, main.SETTINGS, "Y on the screen: the settings")
	await frames(1)
	var k: int = main.rows.find("TOUCH PAD")
	main.sel = k
	await frames(1)
	p = hit_of("adj", [k, 1])
	TestLib.ok(p != null, "TOUCH PAD's ▸ can be tapped (the list scrolls to it)")
	if p != null:
		await tap(p)
		TestLib.ok(main.settings.touch_pad, "and turns it on")
		await tap(p)
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await frames(1)
	TestLib.eq(main.state, main.MENU, "back: out of the settings")

## A tall window: the UI 720 wide, the well framed to the height, hold and next over it, the menus low.
func upright() -> void:
	var w := root.get_window()
	var was := w.size
	w.size = Vector2i(540, 1200)
	await frames(3)
	main._orient()
	await frames(2)
	TestLib.ok(main.view.portrait and w.content_scale_size == Vector2i(720, 1280), "upright: portrait, 720 wide")
	main.start_game(Rules.BAKETRIS)
	main.view.menu_k = 0.0
	main.view.menu_to = 0.0
	await frames(3)
	var vs: Vector2 = root.get_visible_rect().size
	var top: Vector2 = main.view.on_screen(Vector3(0, 27.0, 0))
	var bottom: Vector2 = main.view.on_screen(Vector3(0, -0.6, 0))
	TestLib.ok(top.y > 0 and bottom.y < vs.y and bottom.y - top.y > vs.y * 0.85, "the well, hold and next fill the height (%.0f to %.0f of %.0f)" % [top.y, bottom.y, vs.y])
	var hr: Rect2 = main.view.panel_rect(0)
	var nr: Rect2 = main.view.panel_rect(1)
	TestLib.ok(hr.end.y < main.view.on_screen(Vector3(0, 20.8, 0)).y and hr.end.x < nr.position.x, "hold and next over the well, side by side")
	main.go_menu()
	await frames(4)
	var ys: Array = main.ui.hits.map(func(h: Array) -> float: return (h[0] as Rect2).position.y)
	TestLib.ok(ys.min() > vs.y * 0.3, "the menu low on the screen, in reach of a thumb")
	TestLib.eq(TableDraw.places(2, true), [[0, 0], [0, 1]], "upright, two wells one above the other")
	TestLib.eq(TableDraw.places(4, true), [[0, 0], [1, 0], [0, 1], [1, 1]], "four: two by two")
	w.size = was
	await frames(3)
	main._orient()
	await frames(2)
	TestLib.ok(not main.view.portrait and w.content_scale_size == Vector2i(1280, 800), "on its side again: as it always was")

## (--phone) GRAPHICS, RENDER SCALE, FRAME RATE; AUTO's steps.
func graphics() -> void:
	TestLib.ok(main.rows.has("GRAPHICS") and main.rows.has("RENDER SCALE"), "a phone's graphics settings")
	var v: BoardView = main.view
	main.settings.render_scale = Settings.SCALES.size()  # 100%
	main._apply_graphics()
	await frames(2)
	var full: Vector2i = v.vp.size
	main.settings.render_scale = 1                      # 50%
	main._apply_graphics()
	await frames(2)
	TestLib.ok(absf(v.vp.size.x - full.x * 0.5) <= 1, "RENDER SCALE 50%: the 3D drawn half the size (%s of %s)" % [v.vp.size, full])
	main.settings.graphics = 1
	main._apply_graphics()
	var oils := Themes.NAMES.find("OILS")
	main.set_theme_now(oils)
	await frames(2)
	TestLib.ok(v.light and v.vp.msaa_3d == Viewport.MSAA_DISABLED and v.screen.material == null, "LIGHT: no MSAA, OILS's heavy pass off")
	TestLib.ok(v.chunks.amount < 1400, "and fewer particles")
	main.settings.graphics = 0
	main.settings.render_scale = 0
	main._apply_graphics()
	await frames(2)
	TestLib.ok(not v.light and v.screen.material != null and v.vp.msaa_3d == v.msaa_full, "FULL again")
	main.start_game(Rules.ZEN)
	main.ready_t = 0
	await frames(3)
	var was: float = main.auto_scale
	main.perf_t = 3.0
	main.perf_dt = [40.0, 40.0, 40.0]
	main.perf_gpu = [30.0, 30.0, 30.0]
	main._auto_scale(0.0)
	TestLib.ok(main.auto_scale < was, "AUTO: missed frames, a step down (%.1f to %.1f)" % [was, main.auto_scale])
	for k in 2:
		main.perf_t = 3.0
		main.perf_dt = [16.6, 16.6, 16.6]
		main.perf_gpu = [4.0, 4.0, 4.0]
		main._auto_scale(0.0)
	TestLib.eq(main.auto_scale, was, "two easy windows: back up a step")
	main.go_menu()
	await frames(2)
	main.cold = [1, 2, 3]
	await frames(2)
	var p: Variant = hit_of("skip", null)
	TestLib.ok(p != null, "the first run's preparation: SKIP")
	if p != null:
		await tap(p)
		TestLib.ok(main.cold.is_empty(), "skipped")

## VS CPU by touch: VERSUS, the join screen (the finger is P1, a CPU P2), play, a pause, on again.
func versus() -> void:
	main.go_menu()
	await frames(3)
	TestLib.eq(Multi.max_players(), 4, "a phone: four at most")
	TestLib.eq(main.multi.slots.size(), 4, "four places")
	var p: Variant = hit_of("item", main.MENU_ITEMS.find("VERSUS"))
	await tap(p)
	TestLib.eq(main.step, main.STEP_PLAYERS, "VERSUS: the join screen")
	var m: Multi = main.multi
	TestLib.eq([m.slots[0].device, m.slots[1].kind], [Touch.DEVICE, Multi.CPU], "the finger is P1, a CPU P2")
	await frames(1)
	p = hit_of("ladj", [1, 1])
	await tap(p)
	TestLib.eq([m.cursor, m.slots[1].cpu], [1, 2], "▸ on P2: the CPU a level up (HARD)")
	p = hit_of("key", "START")
	await tap(p)
	TestLib.eq(main.state, main.MULTI, "START: play")
	m.ready_t = 0
	main.view.menu_k = 0.0
	main.view.menu_to = 0.0
	await frames(5)
	TestLib.eq(m.state, Multi.PLAY, "in play")
	var me: Seat = m.seat_of(Touch.DEVICE)
	TestLib.ok(me != null and me.index == 0, "the finger plays P1")
	var g: Rules = me.game
	var x := g.px
	var c: Vector2 = main.view.on_screen(main.view.table_draw.origins[0] + Vector3(0, 8, 0))
	await stroke(c, c + Vector2(t._cell() * 2.0 + t.DEAD_DP * t.dp, 0), 5, 100)
	TestLib.eq(g.px, x + 2, "dragging moves P1's piece %s %s %s" % [t.log_.slice(-4), t.ptrs, [me.running, me.busy(), g.active(), g.cur, m.state, main.state]])
	await tap(Vector2(c.x, t._top_y() - 10))
	TestLib.eq(m.state, Multi.PAUSE, "a tap at the top pauses")
	p = hit_of("item", 0)
	await tap(p)
	TestLib.eq(m.state, Multi.READY, "RESUME by touch")
	m.leave()
	main.go_menu()
	await frames(3)
