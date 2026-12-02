class_name Bot
extends RefCounted
## A small player: plays behind the menu and drives the soak tests. Picks the placement
## with the best (lines, holes, height, bumps) and walks there with ordinary presses.

const PACE := [900.0, 520.0, 260.0, 120.0]     # ms a piece: EASY, NORMAL, HARD, BRUTAL

var plan := {}
var planned_for := -1
var wait := 0.0

## A table's CPU: how long it takes over a piece.
static func pace(level: int, _game_level: int) -> float:
	return PACE[clampi(level, 0, PACE.size() - 1)]


func tick(s: Session, dt: float, pace_ms: float, allow_drop := true) -> void:
	if not s.can_play():
		return
	var g := s.game
	var id := g.pieces * 8 + g.cur
	if id != planned_for:
		planned_for = id
		plan = choose(g)
		wait = pace_ms
	wait -= dt
	if wait > 0:
		return
	if g.rot != plan.rot:
		s.press("cw" if posmod(plan.rot - g.rot, 4) != 3 else "ccw")
		wait = pace_ms * 0.25
		if posmod(plan.rot - g.rot, 4) == 2 and g.rot != plan.rot:
			return
		if g.rot != plan.rot and not plan.get("tried", false):
			plan.tried = true
		return
	if g.px != plan.x:
		var before := g.px
		var d := "left" if plan.x < g.px else "right"
		s.press(d)
		s.release(d)
		wait = pace_ms * 0.2
		if g.px != before:
			return
	if allow_drop:
		s.press("hard")
		wait = pace_ms

func choose(g: Rules) -> Dictionary:
	var best := {"rot": 0, "x": g.px, "score": -1e18}
	for r in (1 if g.cur == Rules.O else 4):
		for x in range(-2, Rules.W):
			if not g.fits(g.cur, r, x, g.py):
				continue
			var y := g.py
			while g.fits(g.cur, r, x, y - 1):
				y -= 1
			var sc := _eval(g, r, x, y)
			if sc > best.score:
				best = {"rot": r, "x": x, "score": sc}
	return best

func _eval(g: Rules, r: int, x: int, y: int) -> float:
	var t := g.grid.duplicate()
	var cl: PackedInt32Array = Rules.CELLS[g.cur][r]
	for k in range(0, 8, 2):
		var row := y - cl[k + 1]
		if row < Rules.H:
			t[row * Rules.W + x + cl[k]] = 1
	var lines := 0
	var heights := PackedInt32Array()
	heights.resize(Rules.W)
	var holes := 0
	for c in Rules.W:
		var top := 0
		for row in range(24, -1, -1):
			if t[row * Rules.W + c]:
				if top == 0:
					top = row + 1
			elif top > 0:
				holes += 1
		heights[c] = top
	for row in 22:
		var full := true
		for c in Rules.W:
			if not t[row * Rules.W + c]:
				full = false
				break
		lines += int(full)
	var agg := 0.0
	var bump := 0.0
	for c in Rules.W:
		agg += heights[c]
		if c:
			bump += absf(heights[c] - heights[c - 1])
	return lines * 7.6 - agg * 5.1 - holes * 36.0 - bump * 1.84
