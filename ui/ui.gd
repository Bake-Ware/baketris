class_name GameUI
extends Control
## Everything flat: the HUD, the pop-ups, the OVERDRIVE banner and the menus, drawn each frame.

const HEAVY := preload("res://assets/fonts/FiraSansCompressed-HeavyItalic.ttf")
const SEMI := preload("res://assets/fonts/FiraSansCondensed-SemiBold.ttf")
const U := 35.15                    # pixels a block, at the well's plane
const DESC := {
	"BAKETRIS": "A 4-line clear blows the stack apart. No line limit.",
	"ZEN": "The same blasts, endless, and it never speeds up.",
	"MARATHON": "150 lines, faster every ten.",
	"SPRINT": "40 lines against the clock.",
	"ULTRA": "Two minutes, as many points as you can.",
	"SETTINGS": "", "CONTROLS": "", "QUIT": ""}
const CONTROLS := [["D-PAD / LEFT STICK", "move (hold: DAS, then ARR)"], ["DOWN", "soft drop"], ["UP, R2", "hard drop"],
	["A", "rotate clockwise"], ["B", "rotate counter-clockwise"], ["Y", "rotate half a turn"], ["X, L1, R1, L2", "hold"],
	["START, VIEW", "pause"], ["", ""], ["OVERDRIVE SMASH", "play fast to reach OVERDRIVE: the next hard drop"],
	["", "goes through everything to the floor"], ["IN MENUS", "A picks, B goes back, left / right change"]]

var main: Node
var t := 0.0
var fade := 0.0
var pops := []                      # [lines, t, dur, big]
var toast_s := ""
var toast_t := 0.0
var ban := ""
var ban_sub := ""
var ban_t := 9.0
var score_v := 0.0
var cx := 640.0


func clear() -> void:
	pops.clear()
	ban_t = 9.0
	score_v = 0.0


func pop(lines: Array, dur: float, big: bool) -> void:
	pops = [[lines, 0.0, dur, big]]


func toast(s: String) -> void:
	toast_s = s
	toast_t = 2.2


func banner(s: String, sub: String) -> void:
	ban = s
	ban_sub = sub
	ban_t = 0.0


func tick(dt: float) -> void:
	t += dt
	fade = maxf(0.0, fade - dt * 1.6)
	toast_t = maxf(0.0, toast_t - dt)
	ban_t += dt
	for p: Array in pops:
		p[1] += dt
	pops = pops.filter(func(p: Array) -> bool: return p[1] < p[2])
	score_v = lerpf(score_v, main.ses.game.score, 1.0 - exp(-dt * 14.0))
	queue_redraw()


func col(k: String, a := 1.0) -> Color:
	var c := Themes.ui(main.theme_now, k)
	c.a *= a
	return c


func light() -> bool:
	return Themes.light(main.theme_now)


func hud_text() -> Color:
	return Color(1, 0.98, 0.93) if light() else col("text")


func hud_dim() -> Color:
	return Color(1, 0.9, 0.76) if light() else col("text", 0.72)


func hud_out() -> Color:
	return Color(0.28, 0.15, 0.10, 0.95) if light() else Color(0, 0, 0, 0.9)


func txt(s: String, x: float, y: float, size_: int, c: Color, align := 0, f: Font = SEMI, outline := 0, oc := Color.BLACK) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	var p := Vector2(x - (w * 0.5 if align == 1 else w if align == 2 else 0.0), y)
	if outline > 0:
		oc.a *= c.a
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, outline, oc)
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)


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


func _draw() -> void:
	cx = size.x * 0.5
	var st: int = main.state
	var M := main
	if st == M.BOOT:
		_boot()
	elif st == M.MENU:
		_menu()
	elif st == M.SETTINGS:
		_settings()
	elif st == M.CONTROLS:
		_controls()
	else:
		_hud()
		_pops()
		_banner()
		if st == M.READY:
			_ready_txt()
		elif st == M.PAUSE:
			_list_screen("PAUSED", M.PAUSE_ITEMS, 330)
		elif st == M.OVER:
			_over()
	if fade > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, fade))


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
	var lx := cx - 8.75 * U
	var rx := cx + 8.75 * U
	var hr: Rect2 = main.view.panel_rect(0)
	var nr: Rect2 = main.view.panel_rect(1)
	panel(hr, 1.0, false)
	txt("HOLD", hr.position.x + 12, hr.position.y + 28, 24, col("text"), 0, HEAVY, 6)
	panel(nr, 1.0, false)
	txt("NEXT", nr.position.x + 12, nr.position.y + 28, 24, col("text"), 0, HEAVY, 6)
	var y := 250.0
	txt(Rules.MODE_NAMES[g.mode], lx, y, 34, col("accent") if not light() else Color("ffd089"), 1, HEAVY, 8, hud_out())
	y += 44
	var rows := [["SCORE", num(roundi(score_v))], ["LINES", str(g.lines) + ("/40" if g.mode == Rules.SPRINT else "/150" if g.mode == Rules.MARATHON else "")]]
	if g.mode == Rules.MARATHON or g.mode == Rules.BAKETRIS:
		rows.append(["LEVEL", str(g.level)])
	if g.mode == Rules.ULTRA:
		rows.append(["TIME", ftime(Rules.ULTRA_MS - g.time_ms)])
	elif g.mode != Rules.ZEN:
		rows.append(["TIME", ftime(g.time_ms)])
	rows.append(["PIECES / S", "%.2f" % (g.pieces / (g.time_ms / 1000.0)) if g.time_ms > 1000 else "0.00"])
	for r: Array in rows:
		txt(r[0], lx, y, 19, hud_dim(), 1, SEMI, 7, hud_out())
		txt(r[1], lx, y + 34, 36 if r[0] == "SCORE" else 30, hud_text(), 1, SEMI, 8, hud_out())
		y += 66
	# the energy
	if s.energy:
		var h: int = main.ses.heat
		var name_: String = Energy.NAMES[h]
		var hc: Color = BoardView.HEAT_COL[h]
		if name_ != "":
			var pulse: float = 1.0 + 0.06 * main.view.beat * h
			txt(name_, lx, 700, int((26 + 4 * h) * pulse), hc, 1, HEAVY, 8)
		if main.ses.smash.armed and main.ses.smash_allowed():
			var k := 0.5 + 0.5 * sin(t * 11.0)
			var r := Rect2(lx - 104, 716, 208, 46).grow(2.0 * k)
			draw_rect(r, Color(1.0, 0.25 + 0.2 * k, 0.04, 0.92))
			draw_rect(r, Color(1, 0.85, 0.4), false, 3)
			txt("SMASH ARMED", lx, 749, 30, Color(1, 1, 0.92), 1, HEAVY, 6)
	var b: int = s.bests[g.mode]
	if b:
		txt("BEST", rx, 596, 19, hud_dim(), 1, SEMI, 7, hud_out())
		txt(ftime(b) if g.mode == Rules.SPRINT else num(b), rx, 628, 28, hud_text(), 1, SEMI, 8, hud_out())
	if main.ses.chain >= 2:
		txt("CHAIN x%d" % main.ses.chain, rx, 720, 36, col("hot"), 1, HEAVY, 8)
	if toast_t > 0:
		txt(toast_s, cx, 786, 22, col("text", minf(1.0, toast_t)), 1, SEMI, 6)


func _pops() -> void:
	for p: Array in pops:
		var k: float = p[1] / p[2]
		var a := clampf((1.0 - k) * 3.5, 0, 1)
		var s := 1.0 + 1.1 * exp(-p[1] * 13.0)
		var y := 250.0 - 34.0 * k
		var i := 0
		for l: Array in p[0]:
			var sz: int = int((74 if p[3] and i == 0 else 50 if i == 0 else 38) * s)
			while HEAVY.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > 470 * s and sz > 20:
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
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, a) if not light() else Color(0.18, 0.11, 0.08, a * 0.8))


func _items(list: Array, x: float, y: float, step: float, sz: int, align := 0) -> void:
	for i in list.size():
		var on: bool = i == main.sel
		var s: String = list[i]
		if on:
			var w := HEAVY.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz + 8).x
			var x0 := x - 22 if align == 0 else x - w * 0.5 - 22
			var sk := 12.0
			var yy := y + i * step
			draw_colored_polygon(PackedVector2Array([Vector2(x0 + sk, yy - sz * 0.95), Vector2(x0 + w + 48 + sk, yy - sz * 0.95),
				Vector2(x0 + w + 48 - sk, yy + sz * 0.32), Vector2(x0 - sk, yy + sz * 0.32)]), col("accent", 0.95))
			var dark := Color(0.06, 0.04, 0.04) if not light() else Color(1, 0.97, 0.9)
			txt(s, x, yy, sz + 8, dark, align, HEAVY)
		else:
			var lc := Color(1, 0.97, 0.9) if light() else col("text")
			txt(s, x, y + i * step, sz, lc, align, HEAVY, 8, Color(0, 0, 0, 0.75) if not light() else Color(0.25, 0.14, 0.1, 0.9))


func _title(x: float, y: float, sz: int) -> void:
	var word := "BAKETRIS"
	var px := x
	for i in word.length():
		var c: Color = main.view.pal_ui[(i * 3 + 2) % 7].lightened(0.15)
		var bob := sin(t * 2.2 + i * 0.6) * 4.0
		var d := c.darkened(0.6)
		for k in range(8, 0, -1):
			if k == 8:
				draw_string_outline(HEAVY, Vector2(px + k, y + bob + k), word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 14, Color(0, 0, 0, 0.8))
			draw_string(HEAVY, Vector2(px + k, y + bob + k), word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, d)
		draw_string(HEAVY, Vector2(px, y + bob), word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
		px += HEAVY.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x - 2


func _boot() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03))
	_title(cx - 235, 400, 128)
	var k: float = clampf(main.boot_i / (Themes.COUNT * 3.0), 0, 1)
	draw_rect(Rect2(cx - 220, 470, 440, 8), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(cx - 220, 470, 440 * k, 8), Color("ffb84a"))


func _menu() -> void:
	_title(70, 165, 128)
	_items(main.MENU_ITEMS, 92, 262, 60, 40)
	var it: String = main.MENU_ITEMS[main.sel]
	var d: String = DESC[it]
	if d != "":
		var m: int = main.MENU_MODE[main.sel]
		var b: int = main.settings.bests[m]
		var lc := Color(1, 0.97, 0.9) if light() else col("text")
		var oc := Color(0, 0, 0, 0.85) if not light() else Color(0.25, 0.14, 0.1, 0.95)
		txt(d, 92, 742, 25, lc, 0, SEMI, 8, oc)
		if b:
			txt("BEST  " + (ftime(b) if m == Rules.SPRINT else num(b)), 92, 774, 22, col("accent"), 0, SEMI, 8, oc)
	txt("A  PICK     THEME: " + Themes.NAMES[main.theme_now], size.x - 40, 776, 20, Color(1, 1, 1, 0.75), 2, SEMI, 6)


func _settings() -> void:
	panel(Rect2(48, 30, 640, 744))
	txt("SETTINGS", 80, 84, 46, col("accent"), 0, HEAVY)
	var y := 122.0
	for i in main.ROWS.size():
		var on: bool = i == main.sel
		var row: String = main.ROWS[i]
		if on:
			draw_rect(Rect2(60, y - 23, 616, 31), col("accent", 0.28))
			draw_rect(Rect2(60, y - 23, 6, 31), col("accent"))
		txt(row, 84, y, 23, col("text") if on else col("text", 0.8), 0)
		var v: String = main.value(row)
		if v != "":
			txt(("◂  %s  ▸" % v) if on and row != "TEST VOICE" else v, 656, y, 23, col("accent") if on else col("dim"), 2)
		y += 33
	txt("B  BACK", size.x - 40, 776, 20, Color(1, 1, 1, 0.75), 2, SEMI, 6)


func _controls() -> void:
	panel(Rect2(48, 60, 760, 640))
	txt("CONTROLS", 84, 124, 50, col("accent"), 0, HEAVY)
	var y := 186.0
	for c: Array in CONTROLS:
		txt(c[0], 84, y, 24, col("accent"))
		txt(c[1], 330, y, 24, col("text"))
		y += 41
	txt("B  BACK", size.x - 40, 776, 20, Color(1, 1, 1, 0.75), 2, SEMI, 6)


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
