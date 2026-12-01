class_name Blast
extends Node3D
## The blast: every block of the stack becomes a rigid body (Jolt), is thrown off the stack,
## tumbles in 3D and comes down. One that has come to rest is in its cell for good, a solid
## thing the others pile on; a row that is full goes at once, one after another, and what is
## above it drops, while the rest are still in the air. Colours and count are kept and
## everything ends in a cell of the well. Bodies live straight on the PhysicsServer (no nodes);
## the view reads their transforms.
##
## In a cascade some fly out of the well at the player, hit the glass and drop back in; those
## are moved along a path (no physics) until they fall in at the top.
##
## World: cell (col, row) is centred at (col + 0.5 - 5, row + 0.5, 0); the floor is y = 0.

signal glass_hit(at: Vector3)       # a block hit the player's glass there

enum { BAKETRIS, SMASH, SOFT }
enum { FLY, LANDED, GONE, OUT }     # what a body is doing (OUT: at the player)
const GRAV := 120.0                # cells/s^2: heavy, so it comes down decisively
const HALF := 0.485                # half a block's collider
const T_MAX := 1.45                # everything has landed by this, whatever it is doing
const T_CASCADE := 1.60            # in a cascade (the ones at the glass need the time)
const T_PLANE := 0.40              # by this they are back in the well's plane
const T_SOFT := 1.1                # ZEN's soft blast: drifts off and fades
const TOUCH := 0.34                # this near its cell, coming down...
const FAST_X := 11.0               # ...and not going faster than this across: it is in it
const ROW_GAP := 0.085             # s between two rows going
const ROWS_LAST := 0.55            # s at most for the rows still to go once all have landed
const REST := 0.13                 # s of quiet at the end
const CEIL := 34.0
const GLASS_Z := 24.4              # where the player's eye is
const OUT_HIT := 0.30              # s to the glass
const OUT_STICK := 0.44            # s until it comes off it
const OUT_BACK := 0.78             # s until it is back over the well

var game: Rules
var pool: Array[RID] = []
var stat: Array[RID] = []          # the solid cell of each landed one
var used := 0                      # bodies of this blast
var colors := PackedByteArray()
var state := PackedByteArray()
var cell := PackedInt32Array()     # where a landed one is
var out := {}                      # k -> {t0, from, hit, back, spin, struck, x}
var kind := BAKETRIS
var t := 0.0
var t_max := T_MAX
var flying := 0
var row_t := -1.0                  # when the last row went
var quiet_t := 0.0
var done := true
var _n := 0
var _planar := false
var _space: RID
var _box: RID
var _cellbox: RID
var _shapes: Array[RID] = []
var _walls: Array[RID] = []


static func cell_pos(i: int) -> Vector3:
	return Vector3(i % Rules.W + 0.5 - Rules.W * 0.5, i / Rules.W + 0.5, 0.0)


func _ready() -> void:
	var ps := PhysicsServer3D
	_space = get_world_3d().space
	ps.area_set_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY, GRAV)
	ps.area_set_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR, Vector3.DOWN)
	_box = ps.box_shape_create()
	ps.shape_set_data(_box, Vector3.ONE * HALF)
	_shapes.append(_box)
	_cellbox = ps.box_shape_create()
	ps.shape_set_data(_cellbox, Vector3(0.5, 0.5, 3.0))
	_shapes.append(_cellbox)
	var th := 10.0                                    # thick: nothing tunnels through
	_wall(Vector3(40, th, 20), Vector3(0, -th, 0))
	_wall(Vector3(th, 80, 20), Vector3(-5 - th, 40, 0))
	_wall(Vector3(th, 80, 20), Vector3(5 + th, 40, 0))
	_wall(Vector3(40, th, 20), Vector3(0, CEIL + th, 0))
	for k in 220:
		pool.append(_make_body())


func _wall(half: Vector3, at: Vector3) -> void:
	var ps := PhysicsServer3D
	var sh := ps.box_shape_create()
	ps.shape_set_data(sh, half)
	_shapes.append(sh)
	var b := ps.body_create()
	ps.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	ps.body_add_shape(b, sh)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(), at))
	ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, 0.3)
	ps.body_set_collision_layer(b, 1)
	ps.body_set_collision_mask(b, 0)
	_walls.append(b)


func _make_body() -> RID:
	var ps := PhysicsServer3D
	var b := ps.body_create()
	ps.body_set_mode(b, PhysicsServer3D.BODY_MODE_RIGID)
	ps.body_add_shape(b, _box)
	ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_MASS, 1.0)
	ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_BOUNCE, 0.16)
	ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, 0.25)
	ps.body_set_collision_layer(b, 2)
	ps.body_set_collision_mask(b, 3)
	return b


func _solid(k: int) -> RID:
	while stat.size() <= k:
		var b := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_add_shape(b, _cellbox)
		PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, 0.3)
		PhysicsServer3D.body_set_collision_layer(b, 1)
		PhysicsServer3D.body_set_collision_mask(b, 0)
		stat.append(b)
	return stat[k]


## Takes every block out of the grid and throws it, but the fixed cells (the smash's own
## piece), which have landed already. centre: where it blew from. force: how hard (1 the
## first; more in a cascade). outs: how many fly at the player.
func start(g: Rules, centre: Vector2, seed_: int, kind_: int, max_t: float, fixed := PackedInt32Array(), force := 1.0, outs := 0) -> void:
	var ps := PhysicsServer3D
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	game = g
	kind = kind_
	t = 0.0
	t_max = max_t
	_planar = false
	row_t = -1.0
	quiet_t = 0.0
	used = 0
	flying = 0
	out = {}
	colors = PackedByteArray()
	state = PackedByteArray()
	cell = PackedInt32Array()
	for i in g.grid.size():
		var v := g.grid[i]
		if v == 0:
			continue
		if used >= pool.size():
			pool.append(_make_body())
		var k := used
		used += 1
		colors.append(v)
		cell.append(i)
		if fixed.has(i):
			state.append(LANDED)
			ps.body_set_state(_solid(k), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(), cell_pos(i)))
			ps.body_set_space(stat[k], _space)
			continue
		state.append(FLY)
		flying += 1
		g.grid[i] = 0
		var p := cell_pos(i)
		var d := Vector2(p.x, p.y) - centre
		var dl := maxf(d.length(), 0.5)
		var vel: Vector3
		var spin: Vector3
		var r3 := Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5)
		if kind == SOFT:
			vel = Vector3(d.x / dl * (2 + rng.randf() * 6), 4 + rng.randf() * 10, (rng.randf() - 0.35) * 14)
			spin = r3 * 8
		else:
			var power := ((20.0 if kind == BAKETRIS else 23.0) + rng.randf() * 18.0) * force
			vel = Vector3(d.x / dl * power + (rng.randf() - 0.5) * 14,
				absf(d.y) / dl * power * 0.35 + 18 + pow(rng.randf(), 1.2) * 40, (rng.randf() - 0.35) * 32)
			vel.y = minf(vel.y * lerpf(1.0, force, 0.4), 64.0)
			spin = r3 * 62 * force
		_throw(k, Transform3D(Basis(), p), vel, spin)
	if kind != SOFT and outs > 0:
		var ks := []
		for k in used:
			if state[k] == FLY:
				ks.append(k)
		for j in mini(outs, ks.size() / 3):
			var k: int = ks.pop_at(rng.randi() % ks.size())
			ps.body_set_space(pool[k], RID())
			state[k] = OUT
			flying -= 1
			var dist := 5.2 + 1.5 * j
			var a := rng.randf() * TAU
			var hit := Vector3(cos(a) * dist * 0.42 * (0.3 + rng.randf() * 0.7), 10.9 + sin(a) * dist * 0.26 * (0.4 + rng.randf() * 0.6), GLASS_Z - dist)
			out[k] = {"t0": 0.03 + 0.07 * j, "from": cell_pos(cell[k]), "hit": hit, "back": Vector3(cell[k] % Rules.W - 4.5, 21.5, 0.0),
				"spin": Vector3(rng.randf() - 0.5, rng.randf() - 0.5, rng.randf() - 0.5).normalized(), "struck": false, "x": Transform3D(Basis(), cell_pos(cell[k]))}
	for w in _walls:
		ps.body_set_space(w, RID() if kind == SOFT else _space)
	done = used == 0


func _throw(k: int, x: Transform3D, vel: Vector3, spin: Vector3) -> void:
	var ps := PhysicsServer3D
	var b := pool[k]
	ps.body_set_axis_lock(b, PhysicsServer3D.BODY_AXIS_LINEAR_Z, false)
	ps.body_set_space(b, _space)
	ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_GRAVITY_SCALE, 0.16 if kind == SOFT else 1.0)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, x)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_SLEEPING, false)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, vel)
	ps.body_set_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, spin)


## One physics tick (from _physics_process). row_full(row) is called for each row as it goes;
## it takes the row out of the game's grid.
func tick(dt: float, row_full := Callable()) -> void:
	if done:
		return
	t += dt
	if kind == SOFT:
		done = t >= t_max
		return
	_n += 1
	var ps := PhysicsServer3D
	var lim := lerpf(2.6, 0.0, smoothstep(0.14, T_PLANE, t))
	var plane := t >= T_PLANE and not _planar      # back in the plane for good: two can't share a cell any more
	_planar = _planar or plane
	var square := smoothstep(0.35, 0.7, t)           # how hard it is turned square to the grid
	var steer := square > 0.0 and _n % 2 == 0
	for k: int in out.keys():
		_tick_out(k, dt)
	for k in used:
		if state[k] != FLY:
			continue
		var b := pool[k]
		var v: Vector3 = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
		var x: Transform3D = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM)
		var p := x.origin
		var set_v := false
		if plane or (_planar and p.z != 0.0 and absf(p.z) > 0.01):
			x.origin.z = 0.0
			v.z = 0.0
			ps.body_set_axis_lock(b, PhysicsServer3D.BODY_AXIS_LINEAR_Z, true)
			ps.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, x)
			set_v = true
		elif not _planar and absf(p.z) > lim:
			v.z = clampf((signf(p.z) * lim - p.z) * 20.0, -20, 20)
			set_v = true
		if steer:
			var err := Vector3.ZERO
			for a in 3:
				var c := x.basis[a]
				var m := c.abs().max_axis_index()
				var n := Vector3.ZERO
				n[m] = signf(c[m])
				err += c.cross(n)
			var w: Vector3 = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY)
			ps.body_set_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, w.lerp(err * 9.0, 0.45 * square))
			v.x = lerpf(v.x, clampf((clampf(floorf(p.x) + 0.5, -4.5, 4.5) - p.x) * 14.0, -6, 6), 0.4 * square)
			set_v = true
		if set_v:
			ps.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, v)
		if _planar:
			var i := _cell_under(p)
			if v.y < 3.0 and absf(v.x) < FAST_X and p.y - (i / Rules.W + 0.5) < TOUCH:
				_land(k, i)
	if t >= t_max and flying + out.size() > 0:
		_land_all()
	_rows(row_full)
	if flying + out.size() == 0:
		quiet_t += dt
		if quiet_t >= REST:
			done = true
	else:
		quiet_t = 0.0


## The cell a body at p would rest in: up if that is taken, down if there is nothing under it.
func _cell_under(p: Vector3) -> int:
	var col := clampi(floori(p.x + Rules.W * 0.5), 0, Rules.W - 1)
	var row := clampi(floori(p.y), 0, Rules.H - 1)
	var g := game.grid
	while row < Rules.H - 1 and g[row * Rules.W + col] != 0:
		row += 1
	if g[row * Rules.W + col] != 0:            # that column is full to the top: the nearest free cell
		var best := -1
		for i in g.size():
			if g[i] == 0 and (best < 0 or absi(i % Rules.W - col) < absi(best % Rules.W - col)):
				best = i
		col = best % Rules.W
		row = best / Rules.W
	while row > 0 and g[(row - 1) * Rules.W + col] == 0:
		row -= 1
	return row * Rules.W + col


func _land(k: int, i: int) -> void:
	game.grid[i] = colors[k]
	cell[k] = i
	state[k] = LANDED
	flying -= 1
	PhysicsServer3D.body_set_space(pool[k], RID())
	PhysicsServer3D.body_set_state(_solid(k), PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(), cell_pos(i)))
	PhysicsServer3D.body_set_space(stat[k], _space)


## Time is up: everything still about goes to its cell, the lowest first.
func _land_all() -> void:
	var order := []
	for k: int in out.keys():
		state[k] = FLY
		flying += 1
		order.append([out[k].back.y, out[k].back.x, k])
	out = {}
	for k in used:
		if state[k] == FLY and not order.any(func(o: Array) -> bool: return o[2] == k):
			var p := xf(k).origin
			if not p.is_finite():
				p = Vector3(0, 20, 0)
			order.append([p.y, p.x, k])
	order.sort()
	for o: Array in order:
		_land(o[2], _cell_under(Vector3(o[1], o[0], 0)))


## Full rows go, the lowest first, a little apart.
func _rows(row_full: Callable) -> void:
	var full := []
	for r in Rules.H:
		if game.row_full(r):
			full.append(r)
	if full.is_empty():
		return
	quiet_t = 0.0
	var gap := ROW_GAP if flying > 0 else minf(ROW_GAP, ROWS_LAST / full.size())
	if t - row_t < gap:
		return
	row_t = t
	var r: int = full[0]
	if row_full.is_valid():
		row_full.call(r)
	for k in used:
		if state[k] != LANDED:
			continue
		var kr := cell[k] / Rules.W
		if kr == r:
			state[k] = GONE
			PhysicsServer3D.body_set_space(stat[k], RID())
		elif kr > r:
			cell[k] -= Rules.W
			PhysicsServer3D.body_set_state(stat[k], PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(), cell_pos(cell[k])))


## One at the player: to the glass, a moment on it, down and back over the well.
func _tick_out(k: int, _dt: float) -> void:
	var o: Dictionary = out[k]
	var u: float = t - o.t0
	if u < 0:
		return
	var pos: Vector3
	var turn := 0.0
	if u < OUT_HIT:
		var f := u / OUT_HIT
		pos = (o.from as Vector3).lerp(o.hit, f * f) + Vector3(0, sin(f * PI) * 2.5, 0)
		turn = f * 9.0
	elif u < OUT_STICK:
		if not o.struck:
			o.struck = true
			glass_hit.emit(o.hit)
		var f: float = (u - OUT_HIT) / (OUT_STICK - OUT_HIT)
		pos = o.hit + Vector3(0, -0.30 * f * f, 0)
		turn = 9.0
	else:
		var f := minf(1.0, (u - OUT_STICK) / (OUT_BACK - OUT_STICK))
		pos = (o.hit + Vector3(0, -0.30, 0)).lerp(o.back, smoothstep(0.0, 1.0, f)) + Vector3(0, sin(f * PI) * 3.0, 0)
		turn = 9.0 + f * 5.0
	o.x = Transform3D(Basis(o.spin, turn), pos)
	if u >= OUT_BACK:
		out.erase(k)
		state[k] = FLY
		flying += 1
		_throw(k, Transform3D(o.x.basis, o.back), Vector3(0, -30, 0), Vector3.ZERO)


func xf(k: int) -> Transform3D:
	if state[k] == LANDED:
		return Transform3D(Basis(), cell_pos(cell[k]))
	if state[k] == OUT:
		return out[k].x
	return PhysicsServer3D.body_get_state(pool[k], PhysicsServer3D.BODY_STATE_TRANSFORM)


## Puts the bodies away.
func clear() -> void:
	var ps := PhysicsServer3D
	for k in used:
		ps.body_set_space(pool[k], RID())
		if k < stat.size():
			ps.body_set_space(stat[k], RID())
	used = 0
	flying = 0
	out = {}
	done = true


func _exit_tree() -> void:
	clear()
	for b in pool + stat:
		PhysicsServer3D.free_rid(b)
	for b in _walls:
		PhysicsServer3D.free_rid(b)
	for s in _shapes:
		PhysicsServer3D.free_rid(s)
	pool.clear()
	stat.clear()
	_walls.clear()
	_shapes.clear()
