class_name Cpu
extends RefCounted
## A CPU player at a table, at one of four levels. It plays with the presses a person has:
## a while to think about each piece, then its turns and steps one at a time, then a drop.
##   EASY     slow, makes mistakes, lets pieces fall (so never smashes), never holds
##   NORMAL   steady, now and then a poor place, tries for 4-line clears, holds now and then
##   HARD     quick, keeps a column open for a 4-line clear, holds for the I
##   BRUTAL   fast and exact, the same, and aims its smashes where they go through the most
## A hold at a full meter banks the charge (the rule, for everyone): HARD and BRUTAL then keep it in the
## slot until the stack wants a smash, and bring it out for it. They do not hold just to bank: a charged
## slot is a hold slot lost for the I, and in the tests that cost them their 4-line clears.
## Its pace is how long it thinks and how quick its presses are, not how fast pieces fall:
## when the speed goes up the slow ones are overtaken.

enum { EASY, NORMAL, HARD, BRUTAL }
const NAMES := ["EASY", "NORMAL", "HARD", "BRUTAL"]
const THINK := [850.0, 620.0, 380.0, 140.0]    # ms with a new piece before the first press
const STEP := [150.0, 95.0, 65.0, 30.0]         # ms between presses
const NOISE := [30.0, 8.0, 5.0, 0.0]           # how far off its judgement of a place can be
const MISS := [0.06, 0.02, 0.0, 0.0]            # how often it takes some other place that fits
const WELL := [false, true, true, true]        # builds for 4-line clears...
const WELL_TOP := [0, 9, 11, 15]                # ... while its stack is lower than this
const HOLDS := [false, true, true, true]
const HOLD_GAIN := [0.0, 60.0, 8.0, 0.0]        # how much better the held piece must be
const DROPS := [false, true, true, true]        # hard drops (and so smashes when it is armed)
const AIMS := [false, false, false, true]       # aims its smash where it goes through the most
const PICKS := [false, false, true, true]       # keeps its smash back while a 4-line clear is nearly ready
const BANKS := [false, false, true, true]       # minds a banked charge: out when a smash is wanted, else kept in the slot

var level := NORMAL
var rng := RandomNumberGenerator.new()
var plan := {}
var planned_for := -1
var wait := 0.0
var soft := false


func _init(lv := NORMAL, seed_ := 0) -> void:
	level = clampi(lv, EASY, BRUTAL)
	rng.seed = seed_ if seed_ else randi()


func tick(s: Session, dt: float) -> void:
	if not s.can_play():
		if soft:
			s.release("soft")
			soft = false
		planned_for = -1
		return
	var g := s.game
	var id := g.pieces * 8 + g.cur + (1000000 if g.hold_used else 0)
	if id != planned_for:
		planned_for = id
		if soft:
			s.release("soft")
			soft = false
		plan = _plan(s)
		wait = THINK[level] * rng.randf_range(0.75, 1.3)
	wait -= dt
	if wait > 0.0 or soft:
		return
	wait = STEP[level] * rng.randf_range(0.8, 1.25)
	if plan.hold:
		plan.hold = false
		s.press("hold")
		return
	if g.rot != plan.rot:
		var d := posmod(plan.rot - g.rot, 4)
		var was := g.rot
		s.press("cw" if d == 1 else "ccw" if d == 3 else "180")
		if g.rot == was:                         # it would not turn here: it goes as it is
			plan.rot = g.rot
		return
	if g.px != plan.x:
		var before := g.px
		var dir := "left" if plan.x < g.px else "right"
		s.press(dir)
		s.release(dir)
		if g.px == before:
			plan.x = g.px                        # blocked: it goes where it is
		return
	if DROPS[level] and (plan.smash or not s.armed()):
		s.press("hard")
	else:
		s.press("soft")
		soft = true


## Where this piece goes (and whether the held one would do better).
func _plan(s: Session) -> Dictionary:
	var g := s.game
	var here := _best(g, g.cur)
	here.hold = false
	if HOLDS[level] and not g.hold_used:
		var other: int = g.hold if g.hold >= 0 else (g.queue[0] if g.queue.size() > 0 else -1)
		if other >= 0 and other != g.cur:
			var there := _best(g, other)
			if there.score > here.score + HOLD_GAIN[level]:
				here.hold = true
	var armed := s.armed()
	here.smash = true
	if (armed or s.bank) and PICKS[level]:     # the smash's blast throws the whole stack: not while a 4-line clear is nearly ready
		var st := _stack(g)
		var want: bool = st.ready < 2 or st.top >= 10 or st.holes >= 3
		here.smash = want
		if BANKS[level]:
			if s.bank and not s.live and not want:
				here.hold = false                    # the charged one stays in the slot: no swap brings it out by chance
			if not g.hold_used:
				if s.live and not want and not s.bank:
					here.hold = true                 # armed, and no smash wanted: its charge back into the slot
				elif s.bank and not s.live and want:
					here.hold = true                 # the charged one out: it will smash
	if armed and here.smash and AIMS[level] and not here.hold:
		here = _aim(g, here)
	return here


## How the stack stands: its top, its covered holes, and the rows ready for a 4-line clear.
static func _stack(g: Rules) -> Dictionary:
	var top := 0
	var holes := 0
	for c in Rules.W:
		var h := _height(g.grid, c)
		top = maxi(top, h)
		for r in h:
			holes += int(g.grid[r * Rules.W + c] == 0)
	var ready := 0
	while ready < Rules.VIS and _ready_row(g.grid, ready):
		ready += 1
	return {"top": top, "holes": holes, "ready": ready}


## The smash aimed where it goes through the most.
static func _aim(g: Rules, here: Dictionary) -> Dictionary:
	var most := -1
	for rx: Array in reachable(g, g.cur):
		var cols := {}
		var cl: PackedInt32Array = Rules.CELLS[g.cur][rx[0]]
		for k in range(0, 8, 2):
			cols[rx[1] + cl[k]] = true
		var n := 0
		for c: int in cols:
			n += _height(g.grid, c)
		if n > most:
			most = n
			here.rot = rx[0]
			here.x = rx[1]
	return here


## The places a piece can be walked to from where it is, at its height: [rot, x] pairs.
static func reachable(g: Rules, t: int) -> Array:
	var out := []
	for r in (1 if t == Rules.O else 4):
		if not g.fits(t, r, g.px, g.py):
			continue
		out.append([r, g.px])
		for d in [-1, 1]:
			var x: int = g.px + d
			while g.fits(t, r, x, g.py):
				out.append([r, x])
				x += d
	return out


func _best(g: Rules, t: int) -> Dictionary:
	var best := {"rot": 0, "x": g.px, "score": -1e18}
	var all := []
	var sy := g.py
	for rx: Array in reachable(g, t):
		var r: int = rx[0]
		var x: int = rx[1]
		var y := sy
		while g.fits(t, r, x, y - 1):
			y -= 1
		var sc: float = _eval(g.grid, t, r, x, y) + rng.randf_range(-1.0, 1.0) * NOISE[level]
		all.append({"rot": r, "x": x, "score": sc})
		if sc > best.score:
			best = all[-1]
	if all.size() > 1 and rng.randf() < MISS[level]:
		return all[rng.randi() % all.size()]
	return best


## A row full but for the right-hand column.
static func _ready_row(grid: PackedByteArray, r: int) -> bool:
	if grid[r * Rules.W + Rules.W - 1]:
		return false
	for c in Rules.W - 1:
		if not grid[r * Rules.W + c]:
			return false
	return true


static func _height(grid: PackedByteArray, c: int) -> int:
	for r in range(Rules.VIS + 3, -1, -1):
		if grid[r * Rules.W + c]:
			return r + 1
	return 0


## How good the stack is with the piece there: lower, flatter, no covered holes, and (building)
## the right-hand column kept clear for an I and four lines at once.
func _eval(grid: PackedByteArray, t: int, r: int, x: int, y: int) -> float:
	var g := grid.duplicate()
	var cl: PackedInt32Array = Rules.CELLS[t][r]
	for k in range(0, 8, 2):
		var row := y - cl[k + 1]
		if row < Rules.H:
			g[row * Rules.W + x + cl[k]] = 1
	var lines := 0
	var row := 0
	while row < Rules.VIS + 4:                    # the full rows go, the rest come down
		var full := true
		for c in Rules.W:
			if not g[row * Rules.W + c]:
				full = false
				break
		if full:
			lines += 1
			for i in range(row * Rules.W, g.size() - Rules.W):
				g[i] = g[i + Rules.W]
			for c in Rules.W:
				g[g.size() - Rules.W + c] = 0
		else:
			row += 1
	var hs := PackedInt32Array()
	hs.resize(Rules.W)
	var agg := 0
	var top := 0
	var holes := 0
	for c in Rules.W:
		hs[c] = _height(g, c)
		agg += hs[c]
		top = maxi(top, hs[c])
		for k in hs[c]:
			holes += int(g[k * Rules.W + c] == 0)
	var bump := 0.0
	for c in range(1, Rules.W):
		bump += absf(hs[c] - hs[c - 1])
	var sc := lines * 7.6 - agg * 5.1 - holes * 36.0 - bump * 1.84 - maxf(0, top - 12) * 12.0
	if WELL[level] and top < WELL_TOP[level]:
		var rest := 0
		for c in Rules.W - 1:
			rest = maxi(rest, hs[c])
		sc -= hs[Rules.W - 1] * 14.0             # the column kept open
		if lines >= 4:
			sc += 300.0
		elif lines > 0 and top < WELL_TOP[level] - 2:
			sc -= lines * 75.0                   # not worth the clear (a row's worth of height): saving for four
		bump -= absf(hs[Rules.W - 1] - hs[Rules.W - 2])
		sc += absf(hs[Rules.W - 1] - hs[Rules.W - 2]) * 1.84
	return sc
