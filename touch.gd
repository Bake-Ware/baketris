class_name Touch
extends Node
## A touch screen, as the original Android Baketris played it: in play the piece follows the
## finger column for column, a tap anywhere turns it, a swipe up holds and a swipe down drops it,
## a tap above the well pauses. Or (TOUCH PAD) an on-screen pad: a d-pad and A, B, HOLD, DROP.
## In the menus a tap picks what it is on (what the UI drew there), a swipe sideways changes the
## theme tabs, a drag up or down moves through a list; the system's back is B.
##
## Lengths are in dp (a phone's density-free pixel), turned into the UI's own units.

const TAP_SLOP := 12.0           # dp a finger may wander and still tap
const TAP_MS := 320.0            # and for this long at most
const SWIPE_DP := 30.0           # a swipe: this far up or down ...
const SWIPE_DOM := 1.4           # ... this much more up or down than sideways ...
const SWIPE_DPS := 280.0         # ... and this fast (dp a second): a slow drag down never drops
const SHIFT_LOCK_MS := 130.0     # no drop this soon after the piece was moved sideways
const DEAD_DP := 5.0             # the first column takes this much more
const MENU_SWIPE_DP := 70.0
const MENU_STEP_DP := 44.0       # a drag of this much moves a list one row
const HUD_X := 12.2             # on its side, the HUD's column and the next panel reach this far from the well's middle
const DEVICE := -3               # a table's seat played by touch

var main: Node
var ptrs := {}                   # finger index -> state
var pad := {}                    # finger index -> the pad action it holds
var pad_dir := {}                # finger index -> the d-pad direction it holds
var dp := 1.0                    # UI units in a dp
var last_rot := ""               # (tests) what the last tap did
var log_: Array = []


func _ready() -> void:
	_measure()
	get_viewport().size_changed.connect(_measure)


func _measure() -> void:
	var dpi := float(DisplayServer.screen_get_dpi())
	if dpi <= 0:
		dpi = 160.0
	var win := Vector2(get_window().size)
	var vis := get_viewport().get_visible_rect().size
	dp = dpi / 160.0 * (vis.x / maxf(win.x, 1.0))


static func available() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.get_cmdline_user_args().has("--touch")


## What plays: the session, or at a table the seat played by touch. null: nothing to play now.
func target() -> Variant:
	if main.state == main.MULTI:
		return main.multi.seat_of(DEVICE) if main.multi.state == Multi.PLAY or main.multi.state == Multi.READY else null
	return main.ses if main.in_game() else null


func playing() -> bool:
	return target() != null


func event(e: InputEvent) -> bool:
	if e is InputEventScreenTouch:
		if e.pressed:
			_down(e.index, e.position)
		else:
			_up(e.index, e.position)
		return true
	if e is InputEventScreenDrag:
		_drag(e.index, e.position)
		return true
	return false


# -- in play -----------------------------------------------------------------------------------
## Where the on-screen pad's controls are (on the screen), when it is on: d-pad centre and radius,
## and the four buttons [name, centre, radius, action].
func pad_layout() -> Dictionary:
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var safe: Rect2 = main.safe_rect()
	var tall := vs.y > vs.x * 1.2
	var r: float
	if tall:                                        # in the room kept for it under the well
		r = minf(safe.size.x * 0.17, main.pad_room() * vs.y / 2.6)
	else:                                           # at the sides: beside the well and the HUD, or a table's wells
		var side := _side_room(safe)
		r = minf(minf(side.x / 2.7, side.y / 2.48), safe.size.y * 0.2)
	r = clampf(r, minf(safe.size.x, safe.size.y) * 0.08, 170.0 * dp)      # never too small to use (it may then cover the edge of the play)
	var y := safe.end.y - r * 1.15
	var dc := Vector2(safe.position.x + r * 1.35, y)
	var bx := safe.end.x - r * 1.35
	var br := r * 0.42
	return {"dpad": [dc, r], "buttons": [
		["A", Vector2(bx + br * 0.6, y - br * 0.2), br, "cw"], ["B", Vector2(bx - br * 1.7, y + br * 0.9), br, "ccw"],
		["HOLD", Vector2(bx + br * 0.6, y - br * 2.6), br * 0.72, "hold"], ["DROP", Vector2(bx - br * 1.7, y - br * 1.7), br * 0.72, "hard"]]}


## On its side: the free width left of the HUD's column and right of the next panel (a table:
## the room the camera keeps clear at the sides).
func _side_room(safe: Rect2) -> Vector2:
	var v: BoardView = main.view
	if v.table_draw != null:
		var sp: Rect2 = v.safe_px
		var vs: Vector2 = get_viewport().get_visible_rect().size
		return Vector2(sp.position.x * vs.x - safe.position.x, safe.end.x - sp.end.x * vs.x)
	var c := Vector3(0, BoardView.CAM_Y, 0)
	return Vector2(v.on_screen(c + Vector3(-HUD_X, 0, 0)).x - safe.position.x, safe.end.x - v.on_screen(c + Vector3(HUD_X, 0, 0)).x)


## Above this the screen is the pause bar: over the top of the well (the HUD's strip).
func _top_y() -> float:
	var v: BoardView = main.view
	if v.table_draw != null:                           # a table: over the top of the finger's own well
		var me: Variant = target()
		var o: Vector3 = v.table_draw.origins[me.index if me != null else 0]
		return maxf(v.on_screen(o + Vector3(0, 21.6, 0)).y, main.safe_rect().position.y + 24.0)
	return maxf(v.on_screen(Vector3(0, 20.6, 0)).y, main.safe_rect().position.y + 48.0 * dp)


func _press(s: Variant, a: String) -> void:
	log_.append(a)
	s.press(a)
	if a in ["cw", "ccw", "hold"]:
		main.buzz(0)


func _down(i: int, p: Vector2) -> void:
	var s: Variant = target()
	if s == null:
		ptrs[i] = {"x0": p.x, "y0": p.y, "ax": p.x, "ay": p.y, "t0": Time.get_ticks_msec(), "menu": true, "rows": 0, "moved": false}
		return
	if main.settings.touch_pad:
		var L := pad_layout()
		if p.distance_to(L.dpad[0]) < L.dpad[1] * 1.3:
			pad_dir[i] = ""
			_dpad(i, p, s)
			return
		for b: Array in L.buttons:
			if p.distance_to(b[1]) < b[2] * 1.45:
				pad[i] = b[3]
				_press(s, b[3])
				return
	if p.y < _top_y():
		main.touch_pause()
		return
	var primary := true
	for q: Dictionary in ptrs.values():
		if q.get("primary", false):
			primary = false
	ptrs[i] = {"x0": p.x, "y0": p.y, "ax": p.x, "ay": p.y, "t0": Time.get_ticks_msec(), "ta": Time.get_ticks_msec(), "cols": 0, "tap": true,
		"swiped": false, "primary": primary, "shift_t": -10000.0}


func _drag(i: int, p: Vector2) -> void:
	if pad_dir.has(i):
		var s: Variant = target()
		if s != null:
			_dpad(i, p, s)
		return
	if pad.has(i) or not ptrs.has(i):
		return
	var q: Dictionary = ptrs[i]
	if q.get("menu", false):
		_menu_drag(q, p)
		return
	var s: Variant = target()
	if s == null:
		return
	if Vector2(p.x - q.x0, p.y - q.y0).length() > TAP_SLOP * dp:
		q.tap = false
	if not q.primary or q.swiped:
		return
	var now := float(Time.get_ticks_msec())
	var vdx: float = p.x - q.ax
	var vdy: float = p.y - q.ay
	var speed := absf(vdy) / dp / maxf((now - q.ta) / 1000.0, 0.016)
	if absf(vdy) > SWIPE_DP * dp and absf(vdy) > absf(vdx) * SWIPE_DOM and speed > SWIPE_DPS:
		if vdy < 0:
			q.swiped = true
			_press(s, "hold")
		elif now - q.shift_t > SHIFT_LOCK_MS:
			q.swiped = true
			_press(s, "hard")
		return
	if absf(vdy) > 12.0 * dp and absf(vdy) > absf(vdx) * SWIPE_DOM:
		return                                            # going up or down: not sideways
	var step: float = _cell() * 10.0 / main.settings.drag_speed
	var off: float = p.x - q.x0
	var want := int(signf(off) * floorf(maxf(0.0, absf(off) - DEAD_DP * dp) / step + 0.5))
	var g: Rules = s.game
	var moved := false
	while q.cols != want:
		var d := 1 if want > q.cols else -1
		var was := g.px
		s.press("left" if d < 0 else "right")
		s.release("left" if d < 0 else "right")
		if g.px == was:
			q.cols = want                                # against something: where it is
			break
		q.cols += d
		moved = true
	if moved:
		q.ax = p.x
		q.ay = p.y
		q.ta = now
		q.tap = false
		q.shift_t = now


## A block's width on the screen (in UI units): how far a column is.
func _cell() -> float:
	var v: BoardView = main.view
	var c: Vector3 = v.frame_c if v.table_draw == null else v.table_draw.origins[0] + Vector3(0, 10, 0)
	return maxf(absf(v.on_screen(c + Vector3(0.5, 0, 0)).x - v.on_screen(c - Vector3(0.5, 0, 0)).x), 4.0)


func _up(i: int, p: Vector2) -> void:
	var s: Variant = target()
	if pad_dir.has(i):
		if s != null and pad_dir[i] != "":
			s.release(pad_dir[i])
		pad_dir.erase(i)
		return
	if pad.has(i):
		if s != null:
			s.release(pad[i])
		pad.erase(i)
		return
	if not ptrs.has(i):
		return
	var q: Dictionary = ptrs[i]
	ptrs.erase(i)
	if q.get("menu", false):
		_menu_up(q, p)
		return
	if s == null:
		return
	_drag_end(q, p, s)


func _drag_end(q: Dictionary, p: Vector2, s: Variant) -> void:
	if q.tap and not q.swiped and Time.get_ticks_msec() - q.t0 < TAP_MS and Vector2(p.x - q.x0, p.y - q.y0).length() <= TAP_SLOP * dp:
		last_rot = "cw"
		_press(s, "cw")


func _dpad(i: int, p: Vector2, s: Variant) -> void:
	var L := pad_layout()
	var d: Vector2 = p - L.dpad[0]
	var r: float = L.dpad[1]
	var dir := ""
	if d.length() > r * 0.22:
		if absf(d.x) > absf(d.y):
			dir = "left" if d.x < 0 else "right"
		elif d.y < 0:
			dir = "hard" if main.settings.up_drop and absf(d.y) > absf(d.x) * 1.5 and d.length() > r * 0.45 else ""
		else:
			dir = "soft"
	if dir == pad_dir[i]:
		return
	if pad_dir[i] != "":
		s.release(pad_dir[i])
	pad_dir[i] = dir
	if dir != "":
		_press(s, dir)


## A call, the app put away, a pad gone: nothing held down any more.
func clear() -> void:
	var s: Variant = target()
	if s != null:
		for a: String in pad.values() + pad_dir.values():
			if a != "":
				s.release(a)
	ptrs.clear()
	pad.clear()
	pad_dir.clear()


# -- in the menus ------------------------------------------------------------------------------
func _menu_drag(q: Dictionary, p: Vector2) -> void:
	var dy: float = p.y - q.ay
	if absf(p.x - q.x0) > TAP_SLOP * dp or absf(p.y - q.y0) > TAP_SLOP * dp:
		q.moved = true
	var step := MENU_STEP_DP * dp
	while absf(dy) >= step and absf(p.y - q.y0) > absf(p.x - q.x0):
		main.touch_scroll(-1 if dy > 0 else 1)              # the list follows the finger
		q.ay += step * signf(dy)
		dy = p.y - q.ay
		q.rows += 1


func _menu_up(q: Dictionary, p: Vector2) -> void:
	var dx: float = p.x - q.x0
	var dy: float = p.y - q.y0
	if q.rows == 0 and absf(dx) > MENU_SWIPE_DP * dp and absf(dx) > absf(dy) * 1.5:
		main.touch_swipe(1 if dx < 0 else -1)              # a swipe to the left: the next tab
		return
	if q.moved:
		return
	var ui: GameUI = main.ui
	for k in range(ui.hits.size() - 1, -1, -1):
		var h: Array = ui.hits[k]
		if (h[0] as Rect2).has_point(p) and (h[0] as Rect2).has_point(Vector2(q.x0, q.y0)):
			log_.append("tap:%s:%s" % [h[1], str(h[2])])
			main.touch_hit(h[1], h[2], p)
			return
