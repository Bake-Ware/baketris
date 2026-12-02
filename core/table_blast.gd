class_name TableBlast
extends Node3D
## The blast across a table of wells: the blast's physics (blast.gd), with every well in one
## space side by side. A thrown block has a well it is to land in: its own, or (thrown over the
## walls by a neighbour's blast) another's. Under the wall tops the wells are closed; above them
## the air is open from one end of a row to the other. Colours and count are kept across the
## table and everything ends in a cell of a well; rows that fill as it comes down go at once.
##
## A well's settled cells are, for the bodies, a box a column (as high as the column's top).
## Rows of wells (five players and more) are each in a z plane of their own, far apart: they
## never touch. In the world, well w's cell (col, row) is at its origin + (col + 0.5 - 5, row + 0.5, 0).

enum { FLY, LANDED, GONE }
const GRAV := 120.0
const HALF := 0.485
const T_MAX := 1.7                 # everything has landed by this (a block over the walls needs the time)
const T_PLANE := 0.40
const TOUCH := 0.34
const FAST_X := 11.0
const ROW_GAP := 0.085
const ROWS_LAST := 0.55
const REST := 0.13
const WALL_TOP := 20.6             # the walls between wells end here: over them, the way across
const CEIL := 42.0
const ROW_Z := 400.0               # rows of wells apart in the physics world
const LAYER := 4                   # bodies; statics on 8 (nothing of the one-player blast's)
const STATIC := 8
const POOL_A_WELL := 150                 # bodies made ready for each well

var wells: Array = []              # {ox, row, game: Rules, cols: [RID], heights: PackedInt32Array}
var pool: Array[RID] = []
var used := 0
var colors := PackedByteArray()
var state := PackedByteArray()
var dest := PackedInt32Array()     # the well a body lands in
var from := PackedInt32Array()     # the well it came from
var cell := PackedInt32Array()     # where it landed (in dest's grid)
var t := 0.0
var t_max := T_MAX
var flying := 0
var row_t := {}                    # well -> when its last row went
var quiet_t := 0.0
var done := true
var rethrown := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0])   # colours of cleared rows thrown again (VERSUS), all along
var _n := 0
var _planar := false
var _space: RID
var _box: RID
var _shapes: Array[RID] = []
var _statics: Array[RID] = []


func _ready() -> void:
	_space = get_world_3d().space
	PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY, GRAV)
	PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR, Vector3.DOWN)
	_box = PhysicsServer3D.box_shape_create()
	PhysicsServer3D.shape_set_data(_box, Vector3.ONE * HALF)
	_shapes.append(_box)


## The wells: their x in the world and their row; the games whose grids they are.
func configure(origins: Array, games: Array) -> void:
	_free_statics()
	wells = []
	var rows := {}
	for w in origins.size():
		var o: Vector2 = origins[w]
		var cols: Array[RID] = []
		for c in Rules.W:                        # a column: one tall box, its top moved to the column's top
			cols.append(_static(_col_shape(), Transform3D(Basis(), Vector3(o.x + c + 0.5 - Rules.W * 0.5, -Rules.H * 0.5, o.y * ROW_Z))))
		var hs := PackedInt32Array()
		hs.resize(Rules.W)
		hs.fill(-1)
		wells.append({"ox": o.x, "row": int(o.y), "game": games[w], "cols": cols, "heights": hs})
		rows.get_or_add(int(o.y), []).append(o.x)
	while pool.size() < origins.size() * POOL_A_WELL:          # made now, not in the middle of a throw
		pool.append(_make_body())
	for r: int in rows:                          # each row of wells: floor, ceiling, outer walls, the blocks between
		var xs: Array = rows[r]
		xs.sort()
		var z := r * ROW_Z
		var lo: float = xs[0] - 5.0
		var hi: float = xs[-1] + 5.0
		var mid := (lo + hi) * 0.5
		var half := (hi - lo) * 0.5 + 20.0
		_static(_shape(Vector3(half, 10, 30)), Transform3D(Basis(), Vector3(mid, -10, z)))
		_static(_shape(Vector3(half, 10, 30)), Transform3D(Basis(), Vector3(mid, CEIL + 10, z)))
		_static(_shape(Vector3(10, 60, 30)), Transform3D(Basis(), Vector3(lo - 10, 40, z)))
		_static(_shape(Vector3(10, 60, 30)), Transform3D(Basis(), Vector3(hi + 10, 40, z)))
		for k in xs.size() - 1:
			var a: float = xs[k] + 5.0
			var b: float = xs[k + 1] - 5.0
			_static(_shape(Vector3((b - a) * 0.5, WALL_TOP * 0.5, 30)), Transform3D(Basis(), Vector3((a + b) * 0.5, WALL_TOP * 0.5, z)))


var _col := RID()
func _col_shape() -> RID:
	if not _col.is_valid():
		_col = _shape(Vector3(0.5, Rules.H * 0.5, 3.0))
	return _col


func _shape(half: Vector3) -> RID:
	var sh := PhysicsServer3D.box_shape_create()
	PhysicsServer3D.shape_set_data(sh, half)
	_shapes.append(sh)
	return sh


func _static(sh: RID, x: Transform3D, on := true) -> RID:
	var ps := PhysicsServer3D
	var b := ps.body_create()
	ps.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	ps.body_add_shape(b, sh)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, x)
	ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, 0.3)
	ps.body_set_collision_layer(b, STATIC)
	ps.body_set_collision_mask(b, 0)
	if on:
		ps.body_set_space(b, _space)
	_statics.append(b)
	return b


func _make_body() -> RID:
	var ps := PhysicsServer3D
	var b := ps.body_create()
	ps.body_set_mode(b, PhysicsServer3D.BODY_MODE_RIGID)
	ps.body_add_shape(b, _box)
	ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_MASS, 1.0)
	ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_BOUNCE, 0.16)
	ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, 0.25)
	ps.body_set_space(b, _space)                 # in the space for good: parked when it is not flying
	_park_body(b, pool.size())
	return b


## Out of the way (under the table, not far: the engine's tree of places stays tight), touching nothing, still.
func _park_body(b: RID, k: int) -> void:
	var ps := PhysicsServer3D
	ps.body_set_collision_layer(b, 0)
	ps.body_set_collision_mask(b, 0)
	ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_GRAVITY_SCALE, 0.0)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, Vector3.ZERO)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, Vector3.ZERO)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(), Vector3(-120.0 + (k % 120) * 2.0, -60.0 - (k / 120) * 2.0, 0)))
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_SLEEPING, true)


func origin(w: int) -> Vector3:
	return Vector3(wells[w].ox, 0, wells[w].row * ROW_Z)


## In the physics world.
func cell_at(w: int, i: int) -> Vector3:
	return origin(w) + Blast.cell_pos(i)


## A new blast (with others that start with it): throws is [{well, kind, centre, fixed, force,
## rows (how many rows from the top of its stack are thrown; 0 all), over: {well: n}}].
## A body over the walls is thrown at the other well; everything else lands at home.
func start(throws: Array, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	t = 0.0
	t_max = T_MAX
	_planar = false
	row_t = {}
	quiet_t = 0.0
	used = 0
	flying = 0
	colors = PackedByteArray()
	state = PackedByteArray()
	dest = PackedInt32Array()
	from = PackedInt32Array()
	cell = PackedInt32Array()
	for th: Dictionary in throws:
		var w: int = th.well
		var g: Rules = wells[w].game
		var fixed: PackedInt32Array = th.get("fixed", PackedInt32Array())
		var top := 0
		for i in g.grid.size():
			if g.grid[i]:
				top = i / Rules.W
		var lowest: int = 0 if th.get("rows", 0) <= 0 else maxi(0, top + 1 - th.rows)
		var ks := []
		for i in g.grid.size():
			if g.grid[i] == 0 or fixed.has(i) or i / Rules.W < lowest:
				continue
			ks.append(i)
		# which go over: the highest first (they are thrown up and out)
		var over: Dictionary = th.get("over", {})
		var sends := []
		for to: int in over:
			for n in int(over[to]):
				sends.append(to)
		var force: float = th.get("force", 1.0)
		var centre: Vector2 = th.get("centre", Vector2(0, 8))
		var side: float = th.get("side", 0.0)          # pushed from this side (-1 from the left, 1 from the right)
		ks.sort_custom(func(a: int, b: int) -> bool: return a > b)
		var extra: Array = th.get("extra", [])            # blocks of rows it cleared: they rise from the top of its stack
		for e in extra.size():
			ks.push_front(-1 - e)
			rethrown[int(extra[e])] += 1
		for i: int in ks:
			var v := g.grid[i] if i >= 0 else int(extra[-1 - i])
			var at := Transform3D(Basis(), cell_at(w, i)) if i >= 0 else Transform3D(Basis(), origin(w) + Vector3(rng.randf_range(-4.4, 4.4), top + 1.6 + rng.randf() * 3.0, rng.randf_range(-0.4, 0.4)))
			if i >= 0:
				g.grid[i] = 0
			if used >= pool.size():
				pool.append(_make_body())
			var k := used
			used += 1
			colors.append(v)
			state.append(FLY)
			from.append(w)
			cell.append(-1)
			flying += 1
			var to := w
			if not sends.is_empty() and (i < 0 or rng.randf() < 0.8):
				to = sends.pop_back()
			dest.append(to)
			var p := Blast.cell_pos(i) if i >= 0 else at.origin - origin(w)
			var vel: Vector3
			if to != w:
				# over the wall: high, and so as to come down over the other well
				var tx: float = wells[to].ox + rng.randf_range(-3.5, 3.5)
				var vy := 74.0 + rng.randf() * 10.0
				var apex := p.y + vy * vy / (2.0 * GRAV)
				var tf := vy / GRAV + sqrt(2.0 * maxf(apex - 12.0, 1.0) / GRAV)
				vel = Vector3((tx - (wells[w].ox + p.x)) / tf, vy, (rng.randf() - 0.5) * 6.0)
			else:
				var d := Vector2(p.x, p.y) - centre
				var dl := maxf(d.length(), 0.5)
				var power := (20.0 + rng.randf() * 18.0) * force
				vel = Vector3(d.x / dl * power * (1.0 - absf(side) * 0.5) + side * power * 0.5 + (rng.randf() - 0.5) * 14,
					absf(d.y) / dl * power * 0.35 + (18 + pow(rng.randf(), 1.2) * 40) * minf(1.0, force + 0.2), (rng.randf() - 0.35) * 32 * force)
				vel.y = minf(vel.y, 60.0)
			_throw(k, at, vel, Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5) * 62 * force)
	for w in wells.size():
		_columns(w)
	done = used == 0


func _throw(k: int, x: Transform3D, vel: Vector3, spin: Vector3) -> void:
	var ps := PhysicsServer3D
	var b := pool[k]
	ps.body_set_axis_lock(b, PhysicsServer3D.BODY_AXIS_LINEAR_Z, false)
	ps.body_set_collision_layer(b, LAYER)
	ps.body_set_collision_mask(b, LAYER | STATIC)
	ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_GRAVITY_SCALE, 1.0)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, x)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_SLEEPING, false)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, vel)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, spin)


## The settled cells of a well, for the bodies: a box a column, as high as its top.
func _columns(w: int) -> void:
	var W: Dictionary = wells[w]
	var g: Rules = W.game
	var hs: PackedInt32Array = W.heights
	for c in Rules.W:
		var h := 0
		for r in range(Rules.H - 1, -1, -1):
			if g.grid[r * Rules.W + c]:
				h = r + 1
				break
		if h == hs[c]:
			continue
		hs[c] = h
		var b: RID = W.cols[c]                  # (moved, not reshaped or taken out: cheap for the engine)
		PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(), origin(w) + Vector3(c + 0.5 - Rules.W * 0.5, h - Rules.H * 0.5, 0)))


## One physics tick. row_full(well, row) takes a full row out of that well's grid.
static var us := 0                       # time spent in tick, all along (for the perf test)


func tick(dt: float, row_full := Callable()) -> void:
	if done:
		return
	var t0 := Time.get_ticks_usec()
	_tick(dt, row_full)
	us += Time.get_ticks_usec() - t0


func _tick(dt: float, row_full: Callable) -> void:
	t += dt
	_n += 1
	var ps := PhysicsServer3D
	var lim := lerpf(2.6, 0.0, smoothstep(0.14, T_PLANE, t))
	var plane := t >= T_PLANE and not _planar
	_planar = _planar or plane
	var square := smoothstep(0.35, 0.7, t)
	var steer := square > 0.0 and _n % 2 == 0
	var changed := {}
	for k in used:
		if state[k] != FLY:
			continue
		var b := pool[k]
		var w := dest[k]
		var o := origin(w)
		var v: Vector3 = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
		var x: Transform3D = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM)
		var p := x.origin - Vector3(0, 0, o.z)
		var lx := p.x - o.x                           # across its well
		var set_v := false
		if plane or (_planar and absf(p.z) > 0.01):
			x.origin.z = o.z
			v.z = 0.0
			ps.body_set_axis_lock(b, PhysicsServer3D.BODY_AXIS_LINEAR_Z, true)
			ps.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, x)
			set_v = true
		elif not _planar and absf(p.z) > lim:
			v.z = clampf((signf(p.z) * lim - p.z) * 20.0, -20, 20)
			set_v = true
		var inside := absf(lx) < 5.3
		if not inside and t > 0.5 and (p.y < WALL_TOP + 3.0 or absf(v.x) < 4.0):
			# not over its well yet: on its way there, over the walls
			v.x = signf(-lx) * maxf(absf(v.x), 9.0)
			if p.y < WALL_TOP + 1.5:
				v.y = maxf(v.y, 14.0)
			set_v = true
		if steer:
			var err := Vector3.ZERO
			for a in 3:
				var c := x.basis[a]
				var m := c.abs().max_axis_index()
				var n := Vector3.ZERO
				n[m] = signf(c[m])
				err += c.cross(n)
			var wv: Vector3 = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY)
			ps.body_set_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, wv.lerp(err * 9.0, 0.45 * square))
			if inside:
				v.x = lerpf(v.x, clampf((clampf(floorf(lx) + 0.5, -4.5, 4.5) - lx) * 14.0, -6, 6), 0.4 * square)
				set_v = true
		if set_v:
			ps.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, v)
		if _planar and inside:
			var i := _cell_under(w, Vector3(lx, p.y, 0))
			if v.y < 3.0 and absf(v.x) < FAST_X and p.y - (i / Rules.W + 0.5) < TOUCH:
				_land(k, i)
				changed[w] = true
	if t >= t_max and flying > 0:
		changed.merge(_land_all())
	for w in wells.size():
		if _rows(w, row_full):
			changed[w] = true
	for w: int in changed:
		_columns(w)
	if flying == 0:
		quiet_t += dt
		if quiet_t >= REST:
			done = true
	else:
		quiet_t = 0.0


func _cell_under(w: int, p: Vector3) -> int:
	var col := clampi(floori(p.x + Rules.W * 0.5), 0, Rules.W - 1)
	var row := clampi(floori(p.y), 0, Rules.H - 1)
	var g: PackedByteArray = (wells[w].game as Rules).grid
	while row < Rules.H - 1 and g[row * Rules.W + col] != 0:
		row += 1
	if g[row * Rules.W + col] != 0:
		var best := -1
		for i in g.size():
			if g[i] == 0 and (best < 0 or absi(i % Rules.W - col) < absi(best % Rules.W - col)):
				best = i
		if best < 0:
			return -1                              # nowhere: the well is full
		col = best % Rules.W
		row = best / Rules.W
	while row > 0 and g[(row - 1) * Rules.W + col] == 0:
		row -= 1
	return row * Rules.W + col


func _land(k: int, i: int) -> void:
	var w := dest[k]
	if i < 0:                                     # its well is full: the next one along that has room
		for d in range(1, wells.size()):
			for s in [-1, 1]:
				var o: int = w + d * s
				if o >= 0 and o < wells.size():
					var j := _cell_under(o, Vector3(0, 0, 0))
					if j >= 0:
						dest[k] = o
						_land(k, j)
						return
		state[k] = GONE                            # (no room on the whole table: cannot happen with 8 x 400 cells)
		flying -= 1
		_park_body(pool[k], k)
		return
	(wells[w].game as Rules).grid[i] = colors[k]
	cell[k] = i
	state[k] = LANDED
	flying -= 1
	_park_body(pool[k], k)


func _land_all() -> Dictionary:
	var order := []
	for k in used:
		if state[k] == FLY:
			var p := PhysicsServer3D.body_get_state(pool[k], PhysicsServer3D.BODY_STATE_TRANSFORM).origin as Vector3
			if not p.is_finite():
				p = Vector3(0, 20, 0)
			order.append([p.y, p.x - origin(dest[k]).x, k])
	order.sort()
	var ch := {}
	for o: Array in order:
		var k: int = o[2]
		_land(k, _cell_under(dest[k], Vector3(clampf(o[1], -4.9, 4.9), o[0], 0)))
		ch[dest[k]] = true
	return ch


func _rows(w: int, row_full: Callable) -> bool:
	var g: Rules = wells[w].game
	var full := -1
	var n := 0
	for r in Rules.H:
		if g.row_full(r):
			if full < 0:
				full = r
			n += 1
	if full < 0:
		return false
	quiet_t = 0.0
	var gap := ROW_GAP if flying > 0 else minf(ROW_GAP, ROWS_LAST / n)
	if t - row_t.get(w, -1.0) < gap:
		return false
	row_t[w] = t
	if row_full.is_valid():
		row_full.call(w, full)
	else:
		g.landing_row(full, 1)
	for k in used:
		if state[k] != LANDED or dest[k] != w:
			continue
		var kr := cell[k] / Rules.W
		if kr == full:
			state[k] = GONE
		elif kr > full:
			cell[k] -= Rules.W
	return true


## Where a body is, in the physics world.
func xf(k: int) -> Transform3D:
	if state[k] == LANDED:
		return Transform3D(Basis(), cell_at(dest[k], cell[k]))
	return PhysicsServer3D.body_get_state(pool[k], PhysicsServer3D.BODY_STATE_TRANSFORM)


func clear() -> void:
	for k in used:
		_park_body(pool[k], k)
	used = 0
	flying = 0
	done = true


func _free_statics() -> void:
	for b in _statics:
		PhysicsServer3D.free_rid(b)
	_statics.clear()
	for s in _shapes:
		if s != _box:
			PhysicsServer3D.free_rid(s)
	_shapes.clear()
	_col = RID()
	if _box.is_valid():
		_shapes.append(_box)


func _exit_tree() -> void:
	clear()
	for b in pool:
		PhysicsServer3D.free_rid(b)
	pool.clear()
	_free_statics()
	if _box.is_valid():
		PhysicsServer3D.free_rid(_box)
	_shapes.clear()
