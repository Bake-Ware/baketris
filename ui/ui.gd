class_name GameUI
extends Control
## Everything flat: the HUD, the pop-ups, the OVERDRIVE banner and the menus, drawn each frame.

const HEAVY := preload("res://assets/fonts/FiraSansCompressed-HeavyItalic.ttf")
const SEMI := preload("res://assets/fonts/FiraSansCondensed-SemiBold.ttf")
const LOGO := preload("res://assets/logo.png")
const U := 35.15                    # pixels a block, at the well's plane
const DESC := {
	"BAKETRIS": "A 4-line clear blows the stack apart. No line limit.",
	"ZEN": "The same blasts, endless, and it never speeds up.",
	"MARATHON": "150 lines, faster every ten.",
	"SPRINT": "40 lines against the clock.",
	"ULTRA": "Two minutes, as many points as you can.",
	"VERSUS": "2 players, or you and a CPU. Blasts hit your neighbours.",
	"SCORE ATTACK": "Side by side against the clock. Highest score wins.",
	"SETTINGS": "", "CONTROLS": "", "QUIT": ""}
const CONTROLS := [["D-PAD / LEFT STICK", "move (hold: DAS, then ARR)"], ["DOWN", "soft drop"], ["UP, R2", "hard drop"],
	["A", "rotate clockwise"], ["B", "rotate counter-clockwise"], ["Y", "rotate half a turn"], ["X, L1, R1, L2", "hold"],
	["START, VIEW", "pause"], ["", ""], ["OVERDRIVE SMASH", "play fast: at OVERDRIVE the next"],
	["", "hard drop goes through to the floor"], ["IN MENUS", "A picks, B back, left / right"]]
## A desktop's: what, on a pad, on the keyboard (main.KEYS, main.PAD).
const CONTROLS_DESK := [["move", "D-PAD / LEFT STICK", "LEFT / RIGHT"], ["soft drop", "DOWN", "DOWN, S"],
	["hard drop", "UP, R2", "UP, SPACE"], ["rotate clockwise", "A", "X, ENTER"], ["rotate anticlockwise", "B", "Z, CTRL"],
	["rotate half a turn", "Y", "A"], ["hold", "X, L1, R1, L2", "C, SHIFT"], ["pause", "START, VIEW", "ESC, P"],
	["in the menus", "A picks, B back", "ENTER, ESC, the mouse"], ["fullscreen", "", "ALT+ENTER, F11"]]
## A touch screen's (touch.gd): what to do, what it does.
const CONTROLS_TOUCH := [["HOLD THE PIECE", "grab it: it goes with you"], ["  and drag", "sideways, and down: fast fall"],
	["  let go", "it falls on from there"], ["DRAG", "move it sideways"], ["DRAG DOWN SLOWLY", "soft drop"],
	["SWIPE DOWN", "hard drop"], ["SWIPE UP", "hold"], ["TAP", "rotate"], ["TAP OVER THE WELL", "pause"],
	["OVERDRIVE", "the next hard drop smashes"], ["", "(dragged down, it only falls)"]]
const CONTROLS_NOTE := ["OVERDRIVE (play fast): the next hard drop smashes through to the floor.",
	"HOLD at OVERDRIVE banks it with the piece: swap it back in to smash."]

var main: Node
var t := 0.0
var fade := 0.0
var pops := []                      # [lines, t, dur, big]
var toast_s := ""
var toast_t := 0.0
var tip_s := ""                      # a longer line (the touch tip), over the toast's place
var tip_t := 0.0
var ban := ""
var ban_sub := ""
var ban_t := 9.0
var score_v := 0.0
var numbers := {}                    # what each number on a plate says, and when its digits last changed
var cx := 640.0
var cracks := []                    # [where, polylines, t]
var air_n := 0
var air_chain := 1
var air_t := 9.0
var hits: Array = []                # what a finger can tap, as drawn this frame: [rect (on the screen), kind, arg]


func clear() -> void:
	pops.clear()
	ban_t = 9.0
	score_v = 0.0


func pop(lines: Array, dur: float, big: bool, scale_ := 1.0) -> void:
	pops = [[lines, 0.0, dur, big, scale_]]


## The landing's rows as they go: a count that jumps.
func rows_in_air(n: int, chain: int) -> void:
	air_n = n
	air_chain = chain
	air_t = 0.0


## A crack in the glass, fading.
func crack(at: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var lines := []
	var n := 9 + rng.randi() % 4
	for k in n:
		var a := TAU * (k + rng.randf() * 0.7) / n
		var len_ := 70.0 + rng.randf() * 190.0
		var pts := PackedVector2Array([Vector2.ZERO])
		var p := Vector2.ZERO
		for j in 5:
			a += (rng.randf() - 0.5) * 0.5
			p += Vector2(cos(a), sin(a)) * len_ / 5.0
			pts.append(p)
			if j == 2 and rng.randf() < 0.6:
				var b := a + (0.6 if rng.randf() < 0.5 else -0.6)
				lines.append(PackedVector2Array([p, p + Vector2(cos(b), sin(b)) * len_ * 0.3]))
		lines.append(pts)
	for r in [26.0, 58.0]:                                   # and round the hit
		var ring := PackedVector2Array()
		for k in n + 1:
			var a := TAU * k / n
			ring.append(Vector2(cos(a), sin(a)) * r * (0.8 + rng.randf() * 0.4))
		lines.append(ring)
	var seg := PackedVector2Array()                          # all of it as one list of pieces: one draw
	for l: PackedVector2Array in lines:
		for k in l.size() - 1:
			seg.append(l[k])
			seg.append(l[k + 1])
	cracks.append([at * size, seg, 0.0])
	if cracks.size() > 8:
		cracks.pop_front()


func toast(s: String) -> void:
	toast_s = s
	toast_t = 2.2


func tip(s: String) -> void:
	tip_s = s
	tip_t = 7.0


func banner(s: String, sub: String) -> void:
	ban = s
	ban_sub = sub
	ban_t = 0.0


func tick(dt: float) -> void:
	t += dt
	fade = maxf(0.0, fade - dt * 1.6)
	toast_t = maxf(0.0, toast_t - dt)
	tip_t = maxf(0.0, tip_t - dt)
	ban_t += dt
	air_t += dt
	for c: Array in cracks:
		c[2] += dt
	cracks = cracks.filter(func(c: Array) -> bool: return c[2] < 1.6)
	for p: Array in pops:
		p[1] += dt
	pops = pops.filter(func(p: Array) -> bool: return p[1] < p[2])
	score_v = lerpf(score_v, main.ses.game.score, 1.0 - exp(-dt * 14.0))
	var gm: Rules = main.ses.game
	World.best = main.settings.bests[gm.mode] if gm.mode < main.settings.bests.size() else 0
	World.best_text = ftime(World.best) if gm.mode == Rules.SPRINT else num(World.best)
	main.view.best_shown = main.settings.bests[main.ses.game.mode] > 0 if main.ses.game.mode < main.settings.bests.size() else false
	queue_redraw()


func col(k: String, a := 1.0) -> Color:
	var c := Themes.ui(main.theme_now, k)
	c.a *= a
	return c


func light() -> bool:
	return Themes.light(main.theme_now)


## A theme with dark text on a light picture has its own HUD colours.
func inked() -> bool:
	return Themes.UI[main.theme_now].has("hud")


func on_accent() -> Color:
	return col("out") if inked() else Color(0.06, 0.04, 0.04)


func hud_text() -> Color:
	if inked():
		return col("hud")
	return Color(1, 0.98, 0.93) if light() else col("text")


func hud_dim() -> Color:
	if inked():
		return col("hud", 0.85)
	return Color(1, 0.9, 0.76) if light() else col("text", 0.72)


func hud_out() -> Color:
	if inked():
		return col("out")
	return Color(0.28, 0.15, 0.10, 0.95) if light() else Color(0, 0, 0, 0.9)


func txt(s: String, x: float, y: float, size_: int, c: Color, align := 0, f: Font = SEMI, outline := 0, oc := Color.BLACK) -> void:
	if f == HEAVY and size_ > 40:
		f = big()
	var q := size_ if f == big_font else ladder(size_)
	var k := float(size_) / q
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, q).x * k
	var p := Vector2(x - (w * 0.5 if align == 1 else w if align == 2 else 0.0), y)
	if q != size_:                                   # drawn at a size on the ladder, scaled to this one
		draw_set_transform_matrix(xf * Transform2D(0.0, Vector2(k, k), 0.0, p))
		p = Vector2.ZERO
	if outline > 0:
		if inked() and oc.r + oc.g + oc.b < 0.1:
			oc = Color(Themes.UI[main.theme_now].out, oc.a)
		oc.a *= c.a
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, q, maxi(1, roundi(outline / k)), oc)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, q, c)
	if q != size_:
		draw_set_transform_matrix(xf)


## HEAVY as a distance field, for its large sizes (titles, banners, pops): one set of its letters
## draws every size, where the font itself would draw them again at each size and keep them all.
var big_font: FontFile                       # (not static: it must go before the text server does, at the end)
func big() -> FontFile:
	if big_font == null:
		big_font = HEAVY.duplicate()
		big_font.multichannel_signed_distance_field = true
		big_font.msdf_size = 64
		big_font.msdf_pixel_range = 32               # outlines up to a quarter of the size
	return big_font


## The sizes text is drawn at: each one up to 40, then steps 6% apart. A size that grows or shrinks
## (a banner, a pop) would otherwise make the font draw its letters again at every one of them, and
## keep them all (in a browser that memory is never given back).
static func ladder(sz: int) -> int:
	if sz <= 40:
		return maxi(sz, 1)
	return roundi(40.0 * pow(1.06, roundf(log(sz / 40.0) / log(1.06))))


func panel(r: Rect2, a := 1.0, fill := true) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col("panel", a)
	sb.draw_center = fill
	sb.border_color = col("line", a * 0.9)
	sb.set_border_width_all(2)
	var th: int = main.theme_now
	sb.set_corner_radius_all(Themes.UI[th].rad)
	sb.corner_detail = 1 if th == 0 else 6
	draw_style_box(sb, r)


## A tappable place, in the drawing's own coordinates (the current draw transform applied).
func hit(r: Rect2, kind: String, arg: Variant = null) -> void:
	hits.append([xf * r, kind, arg])


var xf := Transform2D()                # the transform drawing is done with (a portrait screen moves menus)
var portrait := false
var m_ox := 0.0


## The menus are over a game playing: a shade under them, fading out towards the game, so they read
## over any theme at any energy without covering the play (on its side the left, upright the bottom).
func _scrim(m_oy: float) -> void:
	var c := col("out", 0.62) if inked() else Color(0.16, 0.10, 0.07, 0.55) if light() else Color(0.0, 0.0, 0.0, 0.58)
	var clear := Color(c.r, c.g, c.b, 0.0)
	if portrait:
		var y0 := m_oy + 40.0
		draw_rect(Rect2(0, y0, size.x, size.y - y0), c)
		draw_polygon(PackedVector2Array([Vector2(0, y0 - 90), Vector2(size.x, y0 - 90), Vector2(size.x, y0), Vector2(0, y0)]), PackedColorArray([clear, clear, c, c]))
	else:
		var x0: float = main.MENU_W + m_ox - 40.0
		draw_rect(Rect2(0, 0, x0, size.y), c)
		draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x0 + 110, 0), Vector2(x0 + 110, size.y), Vector2(x0, size.y)]), PackedColorArray([c, clear, clear, c]))


## Drawing from here on moved down by oy (and across by the menus' ox: a notch at the side).
func _at(oy: float, menu := false) -> void:
	xf = Transform2D(0.0, Vector2(m_ox if menu else 0.0, oy))
	draw_set_transform_matrix(xf)


func _draw() -> void:
	hits.clear()
	cx = size.x * 0.5
	var st: int = main.state
	var M := main
	# upright: the menus (made for 800 high) sit low, in reach of a thumb; what is over the play
	# sits over the well's middle
	var m_oy := 0.0
	var p_oy := 0.0
	m_ox = 0.0
	if not portrait:                                     # on its side, a notch at the left: the menus clear it
		m_ox = maxf(0.0, main.safe_rect().position.x - 24.0)
	if portrait:
		var sr: Rect2 = main.safe_rect()
		m_oy = maxf(0.0, sr.end.y - 800.0 - 6.0)
		p_oy = main.view.on_screen(Vector3(0, 11, 0)).y - 400.0
	if st == M.BOOT:
		_at((size.y - 800.0) * 0.5 if portrait else 0.0)
		_boot()
	elif st == M.MENU:
		_scrim(m_oy)
		_at(m_oy, true)
		_menu()
	elif st == M.SETTINGS:
		_scrim(m_oy)
		_at(m_oy, true)
		_settings()
	elif st == M.CONTROLS:
		_scrim(m_oy)
		_at(m_oy, true)
		_controls()
	elif st == M.BENCH:
		main.bench.draw(self)
	elif st == M.MULTI:
		_at(p_oy)
		_pops()
		_at(0.0)
		main.multi.draw_hud(self)
	else:
		if portrait:
			_hud_tall()
		else:
			_hud()
		_at(p_oy)
		_pops()
		_banner()
		if st == M.READY:
			_ready_txt()
		elif st == M.PAUSE:
			_list_screen("PAUSED", M.PAUSE_ITEMS, 330)
		elif st == M.OVER:
			_over()
	_at(0.0)
	if main.touch and main.settings.touch_pad and main.touch.playing():
		_touch_pad()
	for c: Array in cracks:
		var a := pow(1.0 - c[2] / 1.6, 1.3)
		draw_set_transform(c[0], 0.0, Vector2.ONE * minf(1.0, 0.55 + c[2] * 9.0))
		draw_multiline(c[1], Color(0, 0, 0, a * 0.45), 5.0)
		draw_multiline(c[1], Color(1, 1, 1, a * 0.85), 2.0)
		draw_set_transform(Vector2.ZERO)
	var lt: String = main.loading_text()                 # a browser: a theme's sounds or a song on their way
	if lt != "":
		var sr: Rect2 = main.safe_rect()
		var c := hud_text()
		c.a = 0.55 + 0.35 * sin(t * 5.0)
		txt(lt, sr.end.x - 22.0, sr.position.y + 30.0, 18, c, 2, SEMI, 4, Color(0, 0, 0, 0.7))
	if fade > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, fade))


## The on-screen pad (TOUCH PAD): a d-pad, and A, B, HOLD, DROP.
func _touch_pad() -> void:
	var L: Dictionary = main.touch.pad_layout()
	var dc: Vector2 = L.dpad[0]
	var r: float = L.dpad[1]
	var held: Array = main.touch.pad_dir.values() + main.touch.pad.values()
	draw_circle(dc, r, Color(0, 0, 0, 0.28))
	draw_arc(dc, r, 0, TAU, 48, Color(1, 1, 1, 0.35), 3)
	for d: Array in [["left", Vector2(-1, 0)], ["right", Vector2(1, 0)], ["soft", Vector2(0, 1)], ["hard", Vector2(0, -1)]]:
		var at: Vector2 = dc + d[1] * r * 0.62
		var on: bool = held.has(d[0])
		var tip: Vector2 = d[1] * r * 0.2
		var side := Vector2(-tip.y, tip.x)
		draw_colored_polygon(PackedVector2Array([at + tip, at - tip * 0.6 + side, at - tip * 0.6 - side]), col("accent") if on else Color(1, 1, 1, 0.6))
	for b: Array in L.buttons:
		var on: bool = held.has(b[3])
		draw_circle(b[1], b[2], col("accent", 0.85) if on else Color(0, 0, 0, 0.32))
		draw_arc(b[1], b[2], 0, TAU, 40, Color(1, 1, 1, 0.45), 3)
		var fs := int(b[2] * (0.7 if b[0].length() == 1 else 0.42))
		txt(b[0], b[1].x, b[1].y + fs * 0.36, fs, on_accent() if on else Color(1, 1, 1, 0.85), 1, HEAVY)


func num(v: int) -> String:
	var s := str(v)
	var o := ""
	for i in s.length():
		if i and (s.length() - i) % 3 == 0:
			o += ","
		o += s[i]
	return o


static func ftime(ms: float) -> String:
	var v := int(maxf(0, ms))
	return "%d:%02d.%02d" % [v / 60000, (v / 1000) % 60, (v / 10) % 100]


func _hud() -> void:
	var g: Rules = main.ses.game
	var s: Settings = main.settings
	var v: BoardView = main.view
	var hr: Rect2 = v.panel_rect(0)
	var nr: Rect2 = v.panel_rect(1)
	var sr: Rect2 = v.panel_rect(2)
	var st: Rect2 = v.panel_rect(3)
	var br: Rect2 = v.panel_rect(4)
	_tab("HOLD", hr, 21)
	_tab("NEXT", nr, 21)
	# the score, as big as it goes
	var lx := sr.get_center().x
	txt(Rules.MODE_NAMES[g.mode], lx, sr.position.y + sr.size.y * 0.27, 20, plate_col("accent"), 1, HEAVY)
	var sc := num(roundi(score_v))
	count("score", sc, lx, sr.position.y + sr.size.y * 0.80, fit(sc, sr.size.x * 0.88, int(sr.size.y * 0.56)), plate_col("ink"), 1)
	var rows := _standing(g)
	rows.append(["PIECES / S", "%.2f" % (g.pieces / (g.time_ms / 1000.0)) if g.time_ms > 1000 else "0.00"])
	var x0 := st.position.x + 20.0
	var x1 := st.end.x - 20.0
	var step := (st.size.y - 16.0) / rows.size()
	for i in rows.size():
		var y := st.position.y + 8.0 + step * (i + 0.5)
		if i:
			draw_line(Vector2(x0, y - step * 0.5), Vector2(x1, y - step * 0.5), plate_col("ink", 0.16), 2.0)
		_label(rows[i][0], x0, y + 7, 17)
		count(rows[i][0], rows[i][1], x1, y + 11, fit(rows[i][1], 104.0, 32), plate_col("ink"), 2, rows[i][0] == "TIME")
	# the energy
	if s.energy:
		var h: int = main.ses.heat
		var name_: String = Energy.NAMES[h]
		var ey := st.end.y + 44.0
		if name_ != "" and not main.ses.armed():
			var pulse: float = 1.0 + 0.06 * v.beat * h
			txt(name_, st.get_center().x, ey, int((26 + 4 * h) * pulse), BoardView.HEAT_COL[h], 1, HEAVY, 8)
		if main.ses.armed():
			_armed(st.get_center().x, ey - 8.0, 208.0)
	var b: int = s.bests[g.mode]
	if b and br.size.x > 0:
		_label("BEST", br.get_center().x, br.position.y + br.size.y * 0.36, 17, 1)
		var bs := ftime(b) if g.mode == Rules.SPRINT else num(b)
		plate_txt(bs, br.get_center().x, br.position.y + br.size.y * 0.78, fit(bs, br.size.x * 0.8, 32), plate_col("ink"), 1)
	if main.ses.chain >= 2:
		txt("CHAIN x%d" % main.ses.chain, nr.get_center().x, 760, 36, col("hot"), 1, HEAVY, 8)
	if toast_t > 0:
		txt(toast_s, cx, 786, 22, col("text", minf(1.0, toast_t)), 1, SEMI, 6)
	if tip_t > 0:
		txt(tip_s, cx, 752, 22, col("accent", minf(1.0, tip_t)), 1, SEMI, 6)


## Upright: the score over everything, as big as it goes, how the game stands beside it; under them the
## hold and the next, then the well.
func _hud_tall() -> void:
	var g: Rules = main.ses.game
	var s: Settings = main.settings
	var v: BoardView = main.view
	var hr: Rect2 = v.panel_rect(0)
	var nr: Rect2 = v.panel_rect(1)
	var sr: Rect2 = v.panel_rect(2)
	_tab("HOLD", hr, 17)
	_tab("NEXT", nr, 17)
	var h := sr.size.y
	var x0 := sr.position.x + h * 0.22
	var x2 := sr.end.x - h * 0.22
	var split := sr.position.x + sr.size.x * 0.635
	var sc := num(roundi(score_v))
	var rows := _standing(g)
	txt(Rules.MODE_NAMES[g.mode], x0, sr.position.y + h * 0.255, int(h * 0.165), plate_col("accent"), 0, HEAVY)
	if s.energy and Energy.NAMES[main.ses.heat] != "":        # how hot it runs, beside the name
		var e: int = main.ses.heat
		var hc: Color = BoardView.HEAT_COL[e]
		var nw := HEAVY.get_string_size(Energy.NAMES[e], HORIZONTAL_ALIGNMENT_LEFT, -1, int(h * 0.15)).x
		slab(Rect2(split - nw - h * 0.24, sr.position.y + h * 0.105, nw + h * 0.12, h * 0.19), hc, 4)
		txt(Energy.NAMES[e], split - h * 0.18, sr.position.y + h * 0.253, int(h * 0.15), Color(0.05, 0.04, 0.04), 2, HEAVY)
	count("score", sc, x0, sr.position.y + h * 0.86, fit(sc, split - x0 - h * 0.16, int(h * 0.68)), plate_col("ink"), 0)
	draw_line(Vector2(split, sr.position.y + h * 0.18), Vector2(split, sr.end.y - h * 0.18), plate_col("ink", 0.22), 2.0)
	var x1 := split + h * 0.13
	var step := h * 0.74 / rows.size()
	for i in rows.size():
		var y := sr.position.y + h * 0.13 + step * (i + 0.5)
		_label(rows[i][0], x1, y + h * 0.055, int(h * 0.145))
		count(rows[i][0], rows[i][1], x2, y + h * 0.085, fit(rows[i][1], x2 - x1 - h * 0.44, int(h * 0.25)), plate_col("ink"), 2, rows[i][0] == "TIME")
	if s.energy and main.ses.armed():
		var at := v.on_screen(Vector3(0, 2.2, 0))
		_armed(at.x, at.y - 6.0, 220.0)
	if main.ses.chain >= 2:
		txt("CHAIN x%d" % main.ses.chain, cx, v.on_screen(Vector3(0, 17, 0)).y, 32, col("hot"), 1, HEAVY, 8)
	if toast_t > 0:
		txt(toast_s, cx, main.safe_rect().end.y - 14, 20, col("text", minf(1.0, toast_t)), 1, SEMI, 6)
	if tip_t > 0:
		txt(tip_s, cx, main.safe_rect().end.y - 44, 19, col("accent", minf(1.0, tip_t)), 1, SEMI, 6)


func _pops() -> void:
	if air_t < 0.6:
		var a := clampf((0.6 - air_t) * 4.0, 0, 1)
		var c := col("accent", a)
		_extrude("%d" % air_n, cx, 420, int((90 + 16 * mini(air_n, 8)) * (1.0 + 0.8 * exp(-air_t * 16.0))), c, 5)
	for p: Array in pops:
		var k: float = p[1] / p[2]
		var a := clampf((1.0 - k) * 3.5, 0, 1)
		var s := 1.0 + 1.1 * exp(-p[1] * 13.0)
		var y := 250.0 - 34.0 * k
		var i := 0
		for l: Array in p[0]:
			var sz: int = int((74 if p[3] and i == 0 else 50 if i == 0 else 38) * s * p[4])
			while HEAVY.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 470 * s * p[4] and sz > 20:
				sz -= 2
			var c: Color = l[1]
			c.a = a
			_extrude(l[0], cx, y, sz, c, 5 if p[3] else 3)
			y += 62 if p[3] and i == 0 else 46
			i += 1


## Text with depth: a stack of darker copies behind it.
func _extrude(s: String, x: float, y: float, sz: int, c: Color, depth: int) -> void:
	var d := c.darkened(0.65)
	d.a = c.a
	for k in range(depth, 0, -1):
		txt(s, x + k, y + k, sz, d, 1, HEAVY, 10 if k == depth else 0, Color(0, 0, 0, 0.85))
	txt(s, x, y, sz, c, 1, HEAVY)


func _banner() -> void:
	if ban_t > 1.6:
		return
	var k := ban_t
	var a := clampf((1.6 - k) * 3.5, 0, 1)
	var up := smoothstep(0.34, 0.62, k)                  # then up, out of the way of the play
	var y := lerpf(330.0, 112.0, up)
	var sc := lerpf(1.0, 0.56, up)
	var h := 150.0 * sc * clampf(k * 12.0, 0, 1)
	draw_rect(Rect2(0, y - h * 0.62, size.x, h), Color(0.06, 0.0, 0.0, 0.62 * a * (1.0 - 0.6 * up)))
	for s in [-1, 1]:
		var ey: float = y - h * 0.12 + s * h * 0.5
		draw_rect(Rect2(0, ey - 3, size.x, 6), Color(1.0, 0.32, 0.08, a))
		var off := fmod(k * 900.0, 60.0)
		for n in int(size.x / 60) + 3:
			var x: float = n * 60 - off * s
			draw_colored_polygon(PackedVector2Array([Vector2(x, ey - 3 + s * 6), Vector2(x + 30, ey - 3 + s * 6),
				Vector2(x + 18, ey + 3 + s * 14), Vector2(x - 12, ey + 3 + s * 14)]), Color(1, 0.65, 0.1, a * 0.8 * (1.0 - up)))
	var sz := int(150 * sc * (1.0 + exp(-k * 11.0) * 1.6))
	var jig := Vector2(sin(k * 90.0), cos(k * 77.0)) * 7.0 * exp(-k * 4.0)
	var c := Color(1, 0.9, 0.55, a).lerp(Color(1, 0.35, 0.1, a), 0.5 + 0.5 * sin(k * 22.0))
	_extrude(ban, cx + jig.x, y + 26 * sc + jig.y, sz, c, int(9 * sc))
	if ban_sub != "" and k > 0.3:
		txt(ban_sub, cx, y + 66 * sc + 16, int(34 * lerpf(1.0, 0.75, up)), Color(1, 1, 1, a), 1, HEAVY, 10, Color(0.4, 0.05, 0))


func _ready_txt() -> void:
	var g: float = main.ready_t
	var s := "READY" if g > 500 else "GO!"
	var k := fmod(g, 500.0) / 500.0
	_extrude(s, cx, 380, int(90 + 26 * k), col("accent"), 6)


func _dim(a: float) -> void:
	var r := Rect2(-xf.origin, size)                     # the whole screen, wherever drawing has been moved
	if inked():
		draw_rect(r, col("out", a))
		return
	draw_rect(r, Color(0.0, 0.0, 0.0, a) if not light() else Color(0.18, 0.11, 0.08, a * 0.8))


func _items(list: Array, x: float, y: float, step: float, sz: int, align := 0) -> void:
	for i in list.size():
		var on: bool = i == main.sel
		var s: String = list[i]
		var tw := HEAVY.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz + 8).x
		hit(Rect2((x - 30) if align == 0 else (x - tw * 0.5 - 40), y + i * step - sz * 1.1, tw + 80, step), "item", i)
		if on:
			var w := HEAVY.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz + 8).x
			var x0 := x - 22 if align == 0 else x - w * 0.5 - 22
			var sk := 12.0
			var yy := y + i * step
			draw_colored_polygon(PackedVector2Array([Vector2(x0 + sk, yy - sz * 0.95), Vector2(x0 + w + 48 + sk, yy - sz * 0.95),
				Vector2(x0 + w + 48 - sk, yy + sz * 0.32), Vector2(x0 - sk, yy + sz * 0.32)]), col("accent", 0.95))
			var dark := on_accent()
			txt(s, x, yy, sz + 8, dark, align, HEAVY)
		else:
			var lc := Color(1, 0.97, 0.9) if light() else col("text")
			txt(s, x, y + i * step, sz, lc, align, HEAVY, 8, Color(0, 0, 0, 0.75) if not light() else Color(0.25, 0.14, 0.1, 0.9))


## The logotype, the same as the box art's.
func _title(x: float, y: float, w: float) -> void:
	var h := w * LOGO.get_height() / LOGO.get_width()
	var bob := sin(t * 1.6) * 4.0
	draw_texture_rect(LOGO, Rect2(x, y - h * 0.5 + bob, w, h), false)


func _boot() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03))
	_title(cx - 340, 360, 680)
	var k: float = clampf(main.boot_i / 9.0, 0, 1)
	draw_rect(Rect2(cx - 220, 470, 440, 8), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(cx - 220, 470, 440 * k, 8), Color("ffb84a"))


func _menu() -> void:
	var M := main
	if M.step == M.STEP_MODE:
		_title(10, 112, 600)
	_crumbs(34.0 if M.step != M.STEP_MODE else 196.0)
	match M.step:
		M.STEP_MODE: _step_mode()
		M.STEP_LEVEL: _step_level()
		M.STEP_MUSIC: _step_music()
		M.STEP_THEME: _step_theme()
		M.STEP_PLAYERS: main.multi.draw_lobby(self)
	if not M.cold.is_empty() and M.cold.size() < Themes.COUNT:
		if Touch.available():                            # a phone: a bar, and SKIP (they are prepared when first used)
			var done: int = Themes.COUNT - M.cold.size()
			var r := Rect2(size.x - 330, 742, 200, 6)
			draw_rect(r, Color(1, 1, 1, 0.15))
			draw_rect(Rect2(r.position, Vector2(r.size.x * done / Themes.COUNT, r.size.y)), col("accent"))
			txt("preparing themes %d / %d" % [done, Themes.COUNT], r.position.x, 736, 17, menu_col(), 0, SEMI, 6, menu_out())
			slab(Rect2(size.x - 112, 720, 84, 32), col("accent", 0.9), 6)
			txt("SKIP", size.x - 70, 743, 20, on_accent(), 1, HEAVY)
			hit(Rect2(size.x - 130, 712, 120, 46), "skip")
		else:
			txt("preparing themes: %d of %d" % [Themes.COUNT - M.cold.size(), Themes.COUNT], size.x - 40, 776, 18, menu_col(), 2, SEMI, 6, menu_out())
	var last: bool = M.steps()[-1] == M.step
	if M.step == M.STEP_PLAYERS:
		_hints([["A", "NEXT"], ["B", "BACK"], ["START", "PLAY NOW"]])
		return
	_hints([["A", "CHANGE" if M.step == M.STEP_THEME and M.on_cycle() else "PLAY" if last else "NEXT"]] + ([] if M.step == M.STEP_MODE else [["B", "BACK"]]) + ([["X", "FAVOURITE"]] if M.step == M.STEP_THEME and not M.on_cycle() else []) + [["START", "PLAY NOW"], ["Y", "SETTINGS"]])


func menu_col() -> Color:
	if inked():
		return col("hud")
	return Color(1, 0.97, 0.9) if light() else col("text")


func menu_out() -> Color:
	if inked():
		return col("out")
	return Color(0, 0, 0, 0.85) if not light() else Color(0.25, 0.14, 0.1, 0.95)


## A slanted slab, the menus' shape.
func slab(r: Rect2, c: Color, sk := 12.0) -> void:
	draw_colored_polygon(PackedVector2Array([r.position + Vector2(sk, 0), Vector2(r.end.x + sk, r.position.y),
		Vector2(r.end.x - sk, r.end.y), Vector2(r.position.x - sk, r.end.y)]), c)


## Where the wizard is, and what has been picked so far.
func _crumbs(y: float) -> void:
	var M := main
	var x := 60.0
	var all: Array = M.steps()
	var at := all.find(M.step)
	for i in all.size():
		var v := ""
		match all[i]:
			M.STEP_MODE: v = M.mode_name(M.mode)
			M.STEP_PLAYERS: v = "%d PLAYERS" % maxi(2, M.multi.players())       # (the join screen makes it two at least)
			M.STEP_LEVEL: v = "LEVEL %d" % M.settings.start_level
			M.STEP_MUSIC: v = Settings.song_label(M.settings.song) if M.settings.song != Settings.MUSIC_OFF else "NO MUSIC"
			M.STEP_THEME: v = Themes.NAMES[M.rest_on if M.rest_on >= 0 else M.theme_to] + (" +" if M.settings.theme_cycle else "")
		var w := (640.0 - 8.0 * (all.size() - 1)) / all.size()
		var on := i == at
		hit(Rect2(x, y, w - 6, 46), "crumb", all[i])
		slab(Rect2(x, y, w - 14, 46), col("accent", 0.95) if on else col("out", 0.75) if inked() else Color(0.02, 0.02, 0.03, 0.62), 8)
		var dark := on_accent()
		txt(M.STEP_NAMES[all[i]], x + w * 0.5 - 7, y + 18, 15, dark if on else col("text", 0.6), 1)
		var sz := 21
		while SEMI.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w - 34 and sz > 11:
			sz -= 1
		txt(v, x + w * 0.5 - 7, y + 39, sz, dark if on else col("text", 0.95 if i < at else 0.6), 1)
		x += w + 8.0


func _hints(list: Array) -> void:
	var x := 60.0
	for h: Array in list:
		var k: String = main.hint_name(h[0])
		var w := SEMI.get_string_size(k, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 18
		slab(Rect2(x, 758, w, 27), col("accent", 0.9), 4)
		hit(Rect2(x - 10, 748, w + 24 + SEMI.get_string_size(h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x, 46), "key", h[0])
		txt(k, x + w * 0.5, 778, 19, on_accent(), 1)
		txt(h[1], x + w + 12, 778, 20, menu_col(), 0, SEMI, 7, menu_out())
		x += w + 30 + SEMI.get_string_size(h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x


func _step_mode() -> void:
	var y := 290.0
	for i in main.MENU_ITEMS.size():
		var on: bool = i == main.sel
		var it: String = main.MENU_ITEMS[i]
		var big: bool = i < main.MENU_MODE.size()
		if i == main.MENU_MODE.size():
			y += 12
		hit(Rect2(74, y - (36 if big else 28), 560 if big else 300, 48 if big else 36), "item", i)
		if on:
			var w := 240.0
			if big:
				w = HEAVY.get_string_size(it, HORIZONTAL_ALIGNMENT_LEFT, -1, 37).x + SEMI.get_string_size(DESC[it], HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 70
			slab(Rect2(74, y - (34 if big else 26), w, 44 if big else 35), col("accent", 0.95))
		var c := on_accent() if on else menu_col()
		txt(it, 92, y, 37 if big else 27, c, 0, HEAVY, 0 if on else 8, menu_out())
		if big and on:
			txt(DESC[it], 92 + HEAVY.get_string_size(it, HORIZONTAL_ALIGNMENT_LEFT, -1, 37).x + 22, y - 3, 18, c, 0, SEMI)
		y += 48 if big else 36
	if main.sel < main.MENU_MODE.size():
		var m: int = main.MENU_MODE[main.sel]
		var b: int = main.settings.bests[m] if m < main.settings.bests.size() else 0
		if b:
			txt("BEST", 480, y - 60, 18, menu_col(), 0, SEMI, 7, menu_out())
			txt(ftime(b) if m == Rules.SPRINT else num(b), 480, y - 26, 32, col("accent"), 0, HEAVY, 8, menu_out())


func _step_level() -> void:
	panel(Rect2(48, 104, 640, 560))
	txt("START LEVEL", 84, 168, 40, col("accent"), 0, HEAVY)
	var lv: int = main.sel + 1
	_extrude(str(lv), 368, 372, 190, col("accent"), 7)
	for i in 20:                                          # a climb of bars
		var h := 24.0 + i * 5.6
		var r := Rect2(84 + i * 28.6, 566 - h, 21, h)
		var on: bool = i == main.sel
		hit(Rect2(r.position.x - 4, 420, 28.6, 190), "item", i)
		draw_rect(r, col("hot") if on else col("accent", 0.85) if i < main.sel else col("line", 0.45))
		txt(str(i + 1), r.position.x + 10.5, 590, 15, col("text") if on else col("dim"), 1)
	var ms := 1000.0 * pow(0.8 - (lv - 1) * 0.007, lv - 1)
	txt("a row every %s      left / right one, up / down five" % ("%.0f ms" % ms if ms >= 10 else "%.1f ms" % ms), 368, 640, 22, col("text", 0.85), 1)


func _step_music() -> void:
	panel(Rect2(48, 104, 640, 632))
	txt("MUSIC", 84, 162, 40, col("accent"), 0, HEAVY)
	var list: Array = main.items()
	var rows := mini(list.size(), 13)
	var top: int = clampi(main.sel - rows / 2, 0, list.size() - rows)
	var step_ := minf(42.0, 540.0 / rows)
	for k in rows:
		var i: int = top + k
		var y := 212.0 + k * step_
		var on: bool = i == main.sel
		hit(Rect2(74, y - 30, 580, step_), "item", i)
		if on:
			slab(Rect2(74, y - 28, 580, 37), col("accent", 0.95))
		var c := on_accent() if on else col("text")
		txt(list[i], 92, y, 28, c, 0, HEAVY)
		if on and main.audio.playing() and main.settings.song != Settings.MUSIC_OFF:
			for b in 5:                                     # it is playing
				var h: float = 6.0 + 18.0 * absf(sin(t * (5.0 + b) + b * 1.7)) * (0.4 + 0.6 * main.audio.beat)
				draw_rect(Rect2(606 + b * 9, y - 1 - h, 6, h), c)
	if top > 0:
		txt("▲", 664, 206, 18, col("dim"), 1)
	if top + rows < list.size():
		txt("▼", 664, 722, 18, col("dim"), 1)


func star(at: Vector2, r: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := TAU * k / 10.0 - PI * 0.5
		pts.append(at + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, c)


## The themes: tabs along the top (L1 and R1), two columns read across, a star on a favourite.
func _step_theme() -> void:
	var M := main
	var pr := Rect2(48, 104, 640, 632)
	panel(pr)
	var dark := on_accent()
	var tabs: Array = M.tabs()
	# the tab that is on, its neighbours to the sides
	var tx := pr.get_center().x
	slab(Rect2(tx - 130, 118, 260, 42), col("accent", 0.95), 8)
	if M.tab == 0:
		star(Vector2(tx - 84, 139), 12, dark)
	var nm: String = "FAVOURITES" if M.tab == 0 else tabs[M.tab]
	txt(nm, tx + (12 if M.tab == 0 else 0), 149, 27, dark, 1, HEAVY)
	for s in [-1, 1]:
		var k: int = posmod(M.tab + s, tabs.size())
		txt("FAVOURITES" if k == 0 else tabs[k], tx + s * 204, 147, 18, col("text", 0.75), 1)
		slab(Rect2(tx + s * 290 - 20, 124, 40, 30), col("text", 0.22), 5)
		hit(Rect2(tx + s * 250 - (110 if s < 0 else 0), 110, 150, 60), "tab", s)
		txt("L1" if s < 0 else "R1", tx + s * 290, 146, 19, col("text"), 1, HEAVY)
	for k in tabs.size():                                    # where it is among them
		var dx := tx + (k - (tabs.size() - 1) * 0.5) * 20.0
		draw_circle(Vector2(dx, 173), 4.5 if k == M.tab else 2.5, col("accent") if k == M.tab else col("text", 0.5))
	if M.on_cycle():
		_tab_cycle()
		return
	var list: Array = M.tab_list(M.tab)
	if list.is_empty():
		txt("No favourites yet.", tx, 360, 30, col("text"), 1, HEAVY)
		txt("X marks the theme under the cursor as one.", tx, 400, 22, col("text", 0.8), 1)
		return
	var step_ := 38.0
	var rows := (list.size() + 1) / 2
	var show_ := mini(rows, 14)
	var top: int = clampi(M.sel / 2 - show_ / 2, 0, rows - show_)
	for r in show_:
		for c in 2:
			var i: int = (top + r) * 2 + c
			if i >= list.size():
				break
			var t: int = list[i]
			var x := 74.0 + c * 308.0
			var y := 216.0 + r * step_
			var on: bool = i == M.sel
			hit(Rect2(x - 4, y - 28, 300, step_), "item", i)
			if on:
				slab(Rect2(x - 4, y - 26, 292, 34), col("accent", 0.95), 8)
			var pal := Themes.PALETTES[t] as Array
			for k in 7:                                       # its seven colours
				draw_rect(Rect2(x + 6 + k * 5, y - 19, 5, 20), Color(pal[k]))
			var tc := dark if on else col("text", 1.0 if t == M.theme_now else 0.9)
			var sz := 25
			while HEAVY.get_string_size(Themes.NAMES[t], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 206:
				sz -= 1
			txt(Themes.NAMES[t], x + 50, y, sz, tc, 0, HEAVY)
			if M.settings.favs.has(t):
				star(Vector2(x + 272, y - 9), 10, dark if on else col("hot"))
	if top > 0:
		txt("▲", 674, 214, 16, col("text", 0.7), 1)
	if top + show_ < rows:
		txt("▼", 674, 726, 16, col("text", 0.7), 1)
	if M.settings.theme_cycle:
		txt("CYCLE: " + ThemeCycle.LABELS[M.settings.theme_cycle] + ", " + M.cycle_from_name(), size.x - 40, 40, 20, menu_col(), 2, SEMI, 7, menu_out())


func _tab_cycle() -> void:
	var M := main
	var s: Settings = M.settings
	var off: bool = s.theme_cycle == ThemeCycle.OFF
	var vals := [ThemeCycle.LABELS[s.theme_cycle], M.cycle_from_name(), ThemeCycle.ORDERS[int(s.theme_shuffle)]]
	for i in 3:
		var y := 276.0 + i * 84.0
		var on: bool = i == M.sel
		hit(Rect2(74, y - 48, 380, 70), "item", i)
		hit(Rect2(454, y - 48, 104, 70), "adj", [i, -1])
		hit(Rect2(558, y - 48, 104, 70), "adj", [i, 1])
		if on:
			slab(Rect2(74, y - 46, 588, 66), col("accent", 0.28), 8)
		txt(M.CYCLE_ROWS[i], 96, y, 30, col("text") if on else col("text", 0.8), 0, HEAVY)
		var v: String = vals[i]
		txt(("◂  %s  ▸" % v) if on else v, 640, y, 26, col("accent") if on else col("text", 0.5 if off and i else 0.85), 2, SEMI)
	var n: int = s.pool().size()
	txt("One theme, the one that is picked." if off else "%d themes, another %s." % [n, "each game" if s.theme_cycle == ThemeCycle.EACH_GAME else "every ten lines"], 368, 560, 22, col("text", 0.85), 1)
	if not off:
		txt("The theme picked in the lists is where it starts.", 368, 592, 20, col("text", 0.7), 1)


func _settings() -> void:
	panel(Rect2(48, 30, 640, 744))
	txt("SETTINGS", 80, 84, 46, col("accent"), 0, HEAVY)
	var y := 118.0
	var all: Array = main.rows
	var show_ := mini(all.size(), 22)
	var top: int = clampi(main.sel - show_ / 2, 0, all.size() - show_)
	for k in show_:
		var i := top + k
		var on: bool = i == main.sel
		var row: String = all[i]
		hit(Rect2(60, y - 25, 400, 29.6), "item", i)
		if row != "BACK" and row != "TEST VOICE":
			hit(Rect2(460, y - 25, 108, 29.6), "adj", [i, -1])
			hit(Rect2(568, y - 25, 108, 29.6), "adj", [i, 1])
		if on:
			draw_rect(Rect2(60, y - 23, 616, 31), col("accent", 0.28))
			draw_rect(Rect2(60, y - 23, 6, 31), col("accent"))
		txt(row, 84, y, 23, col("text") if on else col("text", 0.8), 0)
		var v: String = main.value(row)
		if v != "":
			txt(("◂  %s  ▸" % v) if on and row != "TEST VOICE" else v, 656, y, 23, col("accent") if on else col("dim"), 2)
		y += 29.6
	if top > 0:
		txt("▲", 668, 100, 16, col("dim"), 1)
	if top + show_ < all.size():
		txt("▼", 668, 770, 16, col("dim"), 1)
	txt("B  BACK", size.x - 40, 776, 20, menu_col(), 2, SEMI, 6)
	hit(Rect2(size.x - 160, 750, 150, 40), "key", "B")


func _controls() -> void:
	var cw := minf(760.0, size.x - 72.0)                   # (upright: the UI is 720 wide)
	var vx := 330.0 if cw >= 760.0 else 300.0
	var fs := 24 if cw >= 760.0 else 21
	panel(Rect2(48, 60, cw, 640))
	txt("CONTROLS", 84, 124, 50, col("accent"), 0, HEAVY)
	var y := 186.0
	if not main.phone():
		txt("PAD", 300, 170, 20, col("dim"), 0, HEAVY)
		txt("KEYBOARD", 540, 170, 20, col("dim"), 0, HEAVY)
		y = 210.0
		for c: Array in CONTROLS_DESK:
			txt(c[0].to_upper(), 84, y, 21, col("accent"))
			txt(c[1], 300, y, 21, col("text"))
			txt(c[2], 540, y, 21, col("text"))
			y += 37
		y += 10
		for l: String in CONTROLS_NOTE:
			txt(l, 84, y, 19, col("dim"))
			y += 30
	elif Touch.available() and (Input.get_connected_joypads().is_empty() or main.last_dev == Touch.DEVICE) and not main.settings.touch_pad:
		for c: Array in CONTROLS_TOUCH:                   # by finger (played on a controller: its buttons)
			txt(c[0], 84, y, fs - 1, col("accent"))
			txt(c[1], vx, y, fs - 1, col("text"))
			y += 41
	else:
		for c: Array in CONTROLS:
			txt(c[0], 84, y, fs, col("accent"))
			txt(c[1], vx, y, fs, col("text"))
			y += 41
	txt("B  BACK", size.x - 40, 776, 20, menu_col(), 2, SEMI, 6)
	hit(Rect2(0, 0, size.x, size.y), "key", "B")


func _list_screen(title: String, list: Array, y: float) -> void:
	_dim(0.6)
	_extrude(title, cx, 230, 92, col("accent") if not light() else Color("ffd089"), 6)
	_items(list, cx, y, 66, 44, 1)


func _over() -> void:
	var a := clampf(main.over_t * 1.6, 0, 1)
	_dim(0.62 * a)
	var g: Rules = main.ses.game
	var light := Color(1, 0.97, 0.9) if light() else col("text")
	_extrude("FINISHED" if g.won else "GAME OVER", cx, 190, 96, col("accent") if not light() else Color("ffd089"), 6)
	var big := ftime(g.time_ms) if g.mode == Rules.SPRINT and g.won else num(g.score)
	txt(big, cx, 290, 76, light, 1, HEAVY, 10)
	if main.new_best:
		txt("NEW BEST", cx, 336, int(32 + 3 * sin(t * 8.0)), col("hot"), 1, HEAVY, 8)
	txt("%d LINES    LEVEL %d    %d PIECES    %s" % [g.lines, g.level, g.pieces, ftime(g.time_ms)], cx, 390, 26, light, 1, SEMI, 6)
	if main.ses.smashes or main.ses.blasts:
		txt("%d SMASHES    %d BLASTS" % [main.ses.smashes, main.ses.blasts], cx, 426, 24, col("hot"), 1, SEMI, 6)
	if main.over_t > 0.6:
		_items(main.OVER_ITEMS, cx, 510, 66, 44, 1)


## What is written on a plate (Plates): dark under it, light over it, or a glow, as it was made.
func plate_txt(s: String, x: float, y: float, sz: int, c: Color, align := 0, f: Font = SEMI) -> void:
	var how: int = Plates.OF[main.theme_now]
	var e := maxf(1.0, sz * 0.035)
	match how:
		Plates.STAMPED:
			txt(s, x + e, y + e * 1.4, sz, Color(0, 0, 0, 0.75 * c.a), align, f)
			txt(s, x - e * 0.5, y - e * 0.7, sz, Color(1, 1, 1, 0.22 * c.a), align, f)
		Plates.TUBES:
			var g := col("accent", 0.20 * c.a)
			txt(s, x, y, sz, Color(g, 0.0), align, f)
			for w: int in [int(sz * 0.42), int(sz * 0.2)]:
				glow_txt(s, x, y, sz, g, align, f, w)
		Plates.STONE:
			txt(s, x + e * 0.8, y + e * 1.2, sz, Color(1, 1, 1, 0.42 * c.a), align, f)
		Plates.SOFT, Plates.BULBS, Plates.FLIP:
			if not inked():
				txt(s, x, y + e * 1.8, sz, Color(0, 0, 0, 0.45 * c.a), align, f)
		Plates.GLASS:
			glow_txt(s, x, y, sz, col("line", 0.25 * c.a), align, f, int(sz * 0.2))
	txt(s, x, y, sz, c, align, f)


func glow_txt(s: String, x: float, y: float, sz: int, c: Color, align: int, f: Font, w: int) -> void:
	var q := ladder(sz)
	var tw := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, q).x * float(sz) / q
	var p := Vector2(x - (tw * 0.5 if align == 1 else tw if align == 2 else 0.0), y)
	if q != sz:
		draw_set_transform_matrix(xf * Transform2D(0.0, Vector2.ONE * float(sz) / q, 0.0, p))
		p = Vector2.ZERO
	draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, q, maxi(1, w), c)
	if q != sz:
		draw_set_transform_matrix(xf)


## A number on a plate, its digits each in a place of their own, changing as the plate's would: stamped
## in, flickering on, rolled up, turned over, chalked... key: which number (what it was is kept).
func count(key: String, s: String, x: float, y: float, sz: int, c: Color, align := 0, still := false) -> void:
	var how: int = Plates.OF[main.theme_now]
	var st: Array = numbers.get(key, [])
	if st.is_empty() or t - float(st[3]) > 0.5:           # [what it says, what each place said, when it changed, when it was drawn]
		st = [s, s, [], t]
		numbers[key] = st
	st[3] = t
	var n := s.length()
	var when: Array = st[2]
	while when.size() < n:
		when.append(-9.0)
	if s != st[0]:
		var was: String = st[0]
		var old := ""
		for i in n:                                         # places are counted from the right
			var j := n - 1 - i
			var a := was[was.length() - 1 - j] if j < was.length() else " "
			if a != s[i]:
				if t - when[j] > 0.14:
					when[j] = t
					old += a
				else:
					old += st[1][st[1].length() - 1 - j] if j < st[1].length() else " "
			else:
				old += st[1][st[1].length() - 1 - j] if j < st[1].length() else a
		st[0] = s
		st[1] = old
	var f := SEMI
	var dw := f.get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, ladder(sz)).x * float(sz) / ladder(sz)
	var ws := PackedFloat32Array()
	var tw := 0.0
	for i in n:
		var w := dw if s[i] >= "0" and s[i] <= "9" else dw * 0.46
		ws.append(w)
		tw += w
	var px := x - (tw * 0.5 if align == 1 else tw if align == 2 else 0.0)
	var ink := c
	for i in n:
		var j := n - 1 - i
		var ch := s[i]
		var mid := px + ws[i] * 0.5
		px += ws[i]
		var digit := ch >= "0" and ch <= "9"
		if how == Plates.FLIP and digit:                  # its flap
			var r := Rect2(mid - dw * 0.5 + 1.0, y - sz * 0.80, dw - 2.0, sz * 0.90)
			draw_rect(r, Color(1, 1, 1, 0.07))
			draw_rect(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.5)), Color(1, 1, 1, 0.05))
		var k: float = clampf((t - when[j]) / 0.24, 0.0, 1.0)
		if k >= 1.0 or not digit or still:
			plate_txt(ch, mid, y, sz, ink, 1)
		else:
			var o := " "
			if j < st[1].length():
				o = st[1][st[1].length() - 1 - j]
			var e := 1.0 - (1.0 - k) * (1.0 - k)
			match how:
				Plates.STAMPED:
					plate_txt(ch, mid, y + sz * 0.10 * (1.0 - e), int(sz * (1.0 + 0.45 * (1.0 - e))), Color(ink, 0.35 + 0.65 * e), 1)
				Plates.TUBES:
					txt(o, mid, y, sz, Color(ink, 0.45 * (1.0 - k)), 1)
					plate_txt(ch, mid, y, sz, Color(ink, 1.0 if fmod(k * 5.0, 1.0) > 0.35 else 0.35), 1)
				Plates.PRINT, Plates.GLASS:
					txt(o, mid, y - sz * 0.35 * e, sz, Color(ink, 0.30 * (1.0 - e) * (1.0 - e)), 1)
					txt(ch, mid, y + sz * 0.22 * (1.0 - e), sz, Color(ink, 0.25 + 0.75 * e), 1)
				Plates.SCREEN:
					txt(str(int(t * 40.0 + i * 7) % 10) if k < 0.7 else ch, mid, y, sz, Color(ink, 0.75), 1)
				Plates.FLIP:
					var h := absf(cos(k * PI))
					draw_set_transform_matrix(xf * Transform2D(0.0, Vector2(1.0, maxf(h, 0.03)), 0.0, Vector2(mid, y - sz * 0.35)))
					draw_string(f, Vector2(-dw * 0.5, sz * 0.35), o if k < 0.5 else ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ink)
					draw_set_transform_matrix(xf)
				Plates.STONE:
					txt(ch, mid, y, sz, Color(ink.lerp(Color.WHITE, 0.6 * (1.0 - k)), k), 1)
				Plates.SOFT:
					var b := 1.0 + 0.38 * exp(-k * 4.0) * cos(k * 11.0)
					draw_set_transform_matrix(xf * Transform2D(0.0, Vector2(2.0 - b, b), 0.0, Vector2(mid, y)))
					draw_string(f, Vector2(-dw * 0.5, 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ink)
					draw_set_transform_matrix(xf)
				Plates.CHALK:
					txt(o, mid + sz * 0.1 * k, y, sz, Color(ink, 0.35 * (1.0 - k)), 1)
					txt(ch, mid, y, sz, Color(ink, k), 1)
				_:
					plate_txt(ch, mid, y, int(sz * (1.0 + 0.30 * (1.0 - e))), col("accent").lerp(ink, k), 1)


func plate_col(k: String, a := 1.0) -> Color:
	var c: Color = Plates.colors(main.theme_now)[k]
	c.a *= a
	return c


## The largest size s fits w at, up to most.
func fit(s: String, w: float, most: int, f: Font = SEMI) -> int:
	return mini(most, int(w / maxf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x, 1.0) * 100.0))


## How the game stands: [name, value], the main ones first.
func _standing(g: Rules) -> Array:
	var rows := []
	if g.mode == Rules.MARATHON or g.mode == Rules.BAKETRIS:
		rows.append(["LEVEL", str(g.level)])
	rows.append(["LINES", str(g.lines) + ("/40" if g.mode == Rules.SPRINT else "/150" if g.mode == Rules.MARATHON else "")])
	if g.mode == Rules.ULTRA:
		rows.append(["TIME", ftime(Rules.ULTRA_MS - g.time_ms)])
	elif g.mode != Rules.ZEN:
		rows.append(["TIME", ftime(g.time_ms)])
	return rows


func _label(s: String, x: float, y: float, sz: int, align := 0) -> void:
	txt(s, x, y, sz, plate_col("dim"), align, HEAVY)


## The name of a plate the pieces lie on, on a tab in its corner.
func _tab(s: String, r: Rect2, sz: int) -> void:
	if r.size.x <= 0.0:
		return
	var w := HEAVY.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var p := r.position + Vector2(sz * 0.55, sz * 0.32)
	slab(Rect2(p.x, p.y, w + sz * 0.7, sz * 1.12), Color(plate_col("base"), 0.92), sz * 0.16)
	txt(s, p.x + sz * 0.35, p.y + sz * 0.92, sz, plate_col("ink"), 0, HEAVY)


func _armed(x: float, y: float, w: float) -> void:
	var k := 0.5 + 0.5 * sin(t * 11.0)
	var r := Rect2(x - w * 0.5, y - 24, w, 44).grow(2.0 * k)
	slab(r.grow(4.0), Color(0.22, 0.03, 0.0, 0.85), 10)
	slab(r, Color(1.0, 0.25 + 0.2 * k, 0.04, 0.95), 10)
	txt("SMASH ARMED", x, y + 9, fit("SMASH ARMED", w * 0.86, 30, HEAVY), Color(1, 1, 0.92), 1, HEAVY, 6, Color(0.36, 0.06, 0.0))
