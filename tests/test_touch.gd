extends SceneTree
## Touch, through the engine's own touch events: in play the piece follows the finger, a tap
## turns it, a quick swipe down drops and up holds, a slow drag down lets it down (the soft drop),
## a flick straight after a sideways move does not drop; a tap over the well pauses; the on-screen pad;
## the piece grabbed (held, or dragged from it) and taken sideways and down, never up nor through
## anything, let go where it is; at a table two fingers on two wells;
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
	await grabbing()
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
	var y := g.py
	await stroke(c, c + Vector2(0, 220 * t.dp), 6, 1400)
	TestLib.ok(g.pieces == n and (g.py <= y - mini(int(220 * t.dp / cell()) - 1, 5) or g.py == g.ghost_y()), "a slow drag down lets it down with the finger, no drop (%d rows)" % [y - g.py])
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
	await tap(Vector2(c.x - cell() * 4.0, t._top_y() - 20))       # (over the well, beside where a piece comes in)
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
	await frames(20)                                         # (the wall comes along)
	p = hit_of("item", main.sel + 1)
	TestLib.ok(p != null, "the next card is there to tap")
	await tap(p)
	var picked: int = main.tab_list(main.tab)[main.sel]
	TestLib.eq(main.settings.theme, picked, "a tap on a theme picks it")
	p = hit_of("fav", main.tab_list(main.tab)[main.sel])
	TestLib.ok(p != null, "a finger has a star on every card")
	if p != null:
		var was: int = main.sel
		await tap(p)
		TestLib.eq([main.settings.favs.has(picked), main.sel, main.step], [true, was, main.STEP_THEME], "a tap on it: a favourite, and nothing else")
		await tap(p)
		TestLib.ok(not main.settings.favs.has(picked), "and off again")
	await frames(1)
	p = hit_of("crumb", main.STEP_MODE)
	await tap(p)
	TestLib.eq(main.step, main.STEP_MODE, "a tap on MODE in the steps goes back there")
	await frames(1)
	p = hit_of("key", "Y")
	await tap(p)
	TestLib.eq(main.state, main.SETTINGS, "Y on the screen: the settings")
	await frames(2)
	var more: Variant = hit_of("key", "MORE")
	await tap(more)
	await frames(2)
	TestLib.ok(hit_of("item", main.rows.find("BENCHMARK")) != null, "MORE SETTINGS: BENCHMARK is in sight after one tap")
	more = hit_of("key", "MORE")
	await tap(more)
	await frames(1)
	TestLib.eq(main.sel, 0, "then TO THE TOP")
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
	main.auto.scale = 0.8
	for k in 40:
		if main.auto.frame(0.04, 30.0, 16.67):
			main._apply_graphics()
	await frames(2)
	TestLib.ok(main.auto.scale < 0.8 and is_equal_approx(v.render_scale, main.auto.scale), "AUTO: a GPU over its budget, a size down (%.2f; AutoScale's own tests: test_scale)" % main.auto.scale)
	main.auto.scale = 0.8
	main._apply_graphics()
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
	var top := Vector2(c.x - t._cell() * 4.0, t._top_y() - 10)
	await tap(top)
	TestLib.eq(m.state, Multi.PAUSE, "a tap at the top pauses")
	p = hit_of("item", 0)
	await tap(p)
	TestLib.eq(m.state, Multi.READY, "RESUME by touch")
	m.leave()
	main.go_menu()
	await frames(3)


# -- grabbing the piece ------------------------------------------------------------------------
## The middle of the piece's blocks on the screen.
func piece_pt(s: Variant) -> Vector2:
	var g: Rules = s.game
	var cl: PackedInt32Array = Rules.CELLS[g.cur][g.rot]
	var o: Vector3 = t._origin(s)
	var a := Vector2.ZERO
	for k in range(0, 8, 2):
		a += main.view.on_screen(o + Vector3(g.px + cl[k] - 4.5, g.py - cl[k + 1] + 0.5, 0)) / 4.0
	return a

## A finger put down and kept still past the hold time (real time: the timer is in it).
func hold_at(i: int, p: Vector2) -> void:
	await touch(i, p, true)
	OS.delay_msec(int(Touch.HOLD_MS) + 40)
	await frames(2)

func fresh() -> Rules:
	var g: Rules = main.ses.game
	for k in 120:
		if main.ses.can_play() and g.cur >= 0 and g.cur != Rules.O and g.py >= 17:
			break
		if g.cur == Rules.O and main.ses.can_play():
			main.ses.drop()                              # (an O does not turn: the next one)
		await frames(1)
	return g

## A phone's screen (1080x2400 at 440 dpi): the grab, the follow, the soft drop, the flick, a table's two fingers.
func grabbing() -> void:
	var w := root.get_window()
	var was := w.size
	w.size = Vector2i(1080, 2400)
	await frames(3)
	main._orient()
	await frames(2)
	t._measure()
	t.dp = 440.0 / 160.0 * root.get_visible_rect().size.x / float(w.size.x)     # (headless says 96 dpi)
	main.settings.touch_pad = false
	main.settings.mode = Rules.MARATHON
	main.settings.start_level = 1
	main.settings.energy = true
	main.start_game(Rules.MARATHON)
	main.ready_t = 0
	main.view.menu_k = 0.0
	main.view.menu_to = 0.0
	await frames(4)
	var ses: Session = main.ses
	var g := await fresh()
	var c := cell()
	var px_per_ui := float(w.size.x) / root.get_visible_rect().size.x
	var mm := c * px_per_ui / 440.0 * 25.4
	var reach := c * 0.5 + maxf(Touch.GRAB_DP * t.dp, Touch.GRAB_CELL * c)
	print("touch: at 1080x2400, 440 dpi: a block %.0f px = %.1f dp = %.1f mm; the grab reaches %.1f mm from a block's middle (a block's own half: %.1f mm)"
		% [c * px_per_ui, c / t.dp, mm, reach * px_per_ui / 440.0 * 25.4, mm * 0.5])
	TestLib.ok(main.view.portrait, "(upright, 1080x2400)")
	# a tap on the piece still turns it
	var r := g.rot
	var n_log := t.log_.size()
	await tap(piece_pt(ses))
	TestLib.ok(g.rot == (r + 1) % 4 and not t.log_.slice(n_log).has("grab"), "a tap on the piece turns it, no grab")
	# a piece up in the strip over the well (turned as it came in): a finger on its blocks takes it
	g.cur = Rules.I; g.rot = 0; g.px = 3; g.py = 22      # (its blocks a row over the top: as one turned as it comes in)
	await frames(1)
	var ip := piece_pt(ses)
	TestLib.ok(ip.y < t._top_y(), "(the I up over the well's top)")
	await touch(0, ip, true)
	TestLib.ok(t.ptrs.has(0) and main.state == main.PLAY, "a finger on a piece up over the well: the piece, not the pause")
	await touch(0, ip, false)
	await frames(2)
	for rr in 4:
		g.cur = Rules.T; g.rot = 0; g.px = 3; g.py = 20
		for k in rr:
			g.rotate(1)
		await frames(1)
		ip = piece_pt(ses)
		await touch(0, ip, true)
		TestLib.ok(t.ptrs.has(0) and main.state == main.PLAY, "a T turned %d times as it comes in (py %d): a finger on its middle takes it (%.0f, the top %.0f)" % [rr, g.py, ip.y, t._top_y()])
		await touch(0, ip, false)
		if main.state == main.PAUSE:
			main.resume_game()
			main.ready_t = 0
		await frames(2)
	# held still: grabbed, then sideways and down with the finger, never up
	g = await fresh()
	var p := piece_pt(ses)
	var x := g.px
	var y := g.py
	await hold_at(0, p)
	TestLib.ok(ses.grabbed and t.log_[-1] == "grab", "a finger kept on the piece grabs it")
	TestLib.eq([g.px, g.py, g.rot], [x, g.py, g.rot], "(and moves nothing yet)")
	for k in 4:
		await drag(0, p + Vector2(c * 2.0 * (k + 1) / 4.0, 0))
	TestLib.eq(g.px, x + 2, "held: two blocks to the right, two columns")
	var y1 := g.py
	for k in 5:
		await drag(0, p + Vector2(c * 2.0, c * 5.0 * (k + 1) / 5.0))
	TestLib.ok(g.py <= y - 5 and g.py <= y1, "and five blocks down: five rows down at least (%d to %d)" % [y, g.py])
	var y2 := g.py
	for k in 3:
		await drag(0, p + Vector2(c * 2.0, c * (5.0 - k - 1)))
	TestLib.ok(g.py <= y2, "back up: it never goes up (%d, %d)" % [y2, g.py])
	TestLib.ok(g.active() and g.fits(g.cur, g.rot, g.px, g.py), "(in play, in a place it fits)")
	# far to the left: the wall stops it
	for k in 6:
		await drag(0, p + Vector2(-c * 9.0 * (k + 1) / 6.0, c * 2.0))
	var lo := 10
	var cl: PackedInt32Array = Rules.CELLS[g.cur][g.rot]
	for k in range(0, 8, 2):
		lo = mini(lo, g.px + cl[k])
	TestLib.ok(lo == 0 and g.fits(g.cur, g.rot, g.px, g.py), "past the wall: against it, not through (%d)" % lo)
	var n := g.pieces
	var at_y := g.py
	var smashes := ses.smashes
	await touch(0, p + Vector2(-c * 9.0, c * 2.0), false)
	await frames(2)
	TestLib.ok(not ses.grabbed and g.pieces == n and g.py >= at_y - 1, "let go: it stays where it is, no drop")
	await frames(90)
	TestLib.ok(g.pieces > n or g.py < at_y, "and falls on from there (%d to %d)" % [at_y, g.py])
	TestLib.eq(ses.smashes, smashes, "(no smash)")
	# the stack stops it: a wall of blocks to the right
	g = await fresh()
	for row in 12:
		for col in [7, 8, 9]:
			g.grid[row * Rules.W + col] = 1
	main.view.dirty = true
	await frames(2)
	p = piece_pt(ses)
	x = g.px
	await hold_at(0, p)
	for k in 8:
		await drag(0, p + Vector2(c * 7.0 * (k + 1) / 8.0, c * 3.0 * (k + 1) / 8.0))
	TestLib.ok(g.px > x and g.fits(g.cur, g.rot, g.px, g.py), "into the stack's side: as far as it fits, not through (%d to %d)" % [x, g.px])
	for k in 10:
		await drag(0, p + Vector2(c * 7.0, c * (3.0 + 2.0 * (k + 1))))
	TestLib.ok(g.fits(g.cur, g.rot, g.px, g.py) and (g.py == g.ghost_y() or g.pieces != n), "down onto the stack: on it, not through")
	# on the ground, wiggled: the lock delay's resets run out, it locks (not stallable)
	n = g.pieces
	var frames_n := 0
	for k in 240:
		if g.pieces != n:
			break
		await drag(0, p + Vector2(c * (6.0 if k % 2 == 0 else 5.0), c * 23.0))
		frames_n += 1
	TestLib.ok(g.pieces != n and frames_n < 150, "held on the ground and wiggled: it still locks (after %d frames)" % frames_n)
	var nx := g.px
	await drag(0, p + Vector2(-c * 2.0, c * 20.0))
	await frames(2)
	TestLib.eq(g.px, nx, "the finger that held the locked piece does not take the next one")
	await touch(0, p, false)
	g.reset(Rules.MARATHON, 7)
	g.next_piece()
	main.view.dirty = true
	await frames(2)
	# dragged from the piece: grabbed at once, sideways
	g = await fresh()
	p = piece_pt(ses)
	x = g.px
	await touch(0, p, true)
	for k in 3:
		await drag(0, p + Vector2(c * 1.0 * (k + 1) / 3.0, 0))
	TestLib.ok(ses.grabbed and g.px == x + 1, "a drag from the piece grabs it at once (no wait)")
	await touch(0, p + Vector2(c, 0), false)
	# a drag down from the piece, at a walk: grabbed, down with the finger, no drop
	g = await fresh()
	p = piece_pt(ses)
	n = g.pieces
	y = g.py
	await touch(0, p, true)
	for k in 8:
		OS.delay_msec(40)
		await drag(0, p + Vector2(0, c * 4.0 * (k + 1) / 8.0))
	TestLib.ok(ses.grabbed and g.pieces == n and g.py <= y - 3, "dragged down from the piece: grabbed, down 4 (%d to %d), not dropped" % [y, g.py])
	await touch(0, p + Vector2(0, c * 4.0), false)
	# a flick down from the piece: still the hard drop
	g = await fresh()
	p = piece_pt(ses)
	n = g.pieces
	await stroke(p, p + Vector2(0, 110 * t.dp), 3, 45)
	await frames(3)
	TestLib.ok(g.pieces == n + 1 and t.log_.has("hard") and not ses.grabbed, "a flick down from the piece: the hard drop")
	# an armed piece taken down to the floor: no smash
	g = await fresh()
	ses.energy.e = 0.99
	ses.energy.gain(0.5)
	await frames(2)
	main.settings.smash_all = true                       # (MARATHON: the smash on all the same)
	TestLib.ok(ses.armed(), "(armed)")
	smashes = ses.smashes
	n = g.pieces
	p = piece_pt(ses)
	await hold_at(0, p)
	for k in 10:
		await drag(0, p + Vector2(0, c * 2.5 * (k + 1)))
	await touch(0, p + Vector2(0, c * 25.0), false)
	await frames(60)
	TestLib.ok(ses.smashes == smashes and g.pieces == n + 1, "an armed piece dragged to the floor: it locks, no smash (%d)" % (ses.smashes - smashes))
	main.settings.smash_all = false
	# a slow drag down away from the piece: the soft drop
	g = await fresh()
	y = g.py
	var side := Vector2(main.view.on_screen(Vector3(-4.0, 8, 0)).x, main.view.on_screen(Vector3(0, 10, 0)).y)
	await touch(0, side, true)
	for k in 10:
		OS.delay_msec(60)
		await drag(0, side + Vector2(0, c * 4.0 * (k + 1) / 10.0))
	TestLib.ok(not ses.grabbed and g.py <= y - 3, "a slow drag down anywhere: the soft drop (%d to %d)" % [y, g.py])
	await touch(0, side + Vector2(0, c * 4.0), false)
	main.go_menu()
	await frames(3)
	await two_wells()
	w.size = was
	await frames(3)
	main._orient()
	await frames(2)
	t._measure()

## A table of two on one screen: P1 the finger, P2 TOUCH too; a finger on each well, each its own piece.
func two_wells() -> void:
	var m: Multi = main.multi
	var p: Variant = hit_of("item", main.MENU_ITEMS.find("VERSUS"))
	await tap(p)
	TestLib.eq(main.step, main.STEP_PLAYERS, "(the join screen)")
	await frames(1)
	var k := 0
	while not (m.slots[1].kind == Multi.HUMAN and Touch.is_touch(m.slots[1].device)) and k < 8:
		p = hit_of("ladj", [1, -1])
		await tap(p)
		k += 1
	TestLib.ok(m.slots[1].kind == Multi.HUMAN and m.slots[1].device != Touch.DEVICE and Touch.is_touch(m.slots[1].device), "◂ on P2: TOUCH, someone else on this screen (%s)" % Multi.device_name(m.slots[1].device))
	p = hit_of("key", "START")
	await tap(p)
	m.ready_t = 0
	main.view.menu_k = 0.0
	main.view.menu_to = 0.0
	await frames(5)
	TestLib.eq(m.state, Multi.PLAY, "two by touch: in play")
	var a: Seat = m.seats[0]
	var b: Seat = m.seats[1]
	for j in 60:
		if a.can_play() and b.can_play() and a.game.cur >= 0 and b.game.cur >= 0 and a.game.cur != Rules.O and b.game.cur != Rules.O:
			break
		if a.can_play() and a.game.cur == Rules.O:
			a.drop()
		if b.can_play() and b.game.cur == Rules.O:
			b.drop()
		await frames(1)
	var pa := piece_pt(a)
	var pb := piece_pt(b)
	var xa := a.game.px
	var xb := b.game.px
	TestLib.ok(t._seat_at(pa) == a and t._seat_at(pb) == b, "each well takes the fingers on it")
	await touch(0, pa, true)
	await touch(1, pb, true)
	OS.delay_msec(int(Touch.HOLD_MS) + 40)
	await frames(2)
	TestLib.ok(a.grabbed and b.grabbed, "two fingers held on two wells' pieces: both grabbed")
	var c := cell()
	for j in 4:
		await drag(0, pa + Vector2(c * 2.0 * (j + 1) / 4.0, 0))
		await drag(1, pb - Vector2(c * 3.0 * (j + 1) / 4.0, 0))
	TestLib.eq([a.game.px, b.game.px], [xa + 2, xb - 3], "at once: P1's two to the right, P2's three to the left")
	await touch(0, pa + Vector2(c * 2.0, 0), false)
	await touch(1, pb - Vector2(c * 3.0, 0), false)
	TestLib.ok(not a.grabbed and not b.grabbed, "both let go")
	var r := b.game.rot
	await tap(piece_pt(b))
	TestLib.ok(b.game.rot == (r + 1) % 4, "a tap on P2's piece turns P2's")
	m.leave()
	main.go_menu()
	m.slots[1] = {"kind": Multi.CPU, "device": -1, "cpu": 1, "level": 1}
	await frames(3)
