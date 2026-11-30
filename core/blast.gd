class_name Blast
extends Node3D
## The blast: every block of the stack becomes a rigid body (Jolt), is thrown off the
## stack, tumbles in 3D and comes to rest, then is snapped into a cell of the new stack.
## Colours and count are kept and everything ends inside the well. Bodies live straight
## on the PhysicsServer (no nodes); the view reads their transforms.
##
## World: cell (col, row) is centred at (col + 0.5 - 5, row + 0.5, 0); the floor is y = 0.

enum { BAKETRIS, SMASH, SOFT }
const GRAV := 120.0                # cells/s^2: heavy, so it comes down decisively
const HALF := 0.485                 # half a block's collider
const T_MAX := 1.25                # everything lands by this, whatever it is doing
const T_CHAIN := 1.0
const T_MIN := 0.55
const T_PLANE := 0.40               # by this they are back in the well's plane
const T_SOFT := 1.1                # ZEN's soft blast: drifts off and fades
const SLOW := 2.2                  # a body slower than this has landed...
const STILL := 8                   # ...after this many physics steps
const CEIL := 34.0

var pool: Array[RID] = []
var used := 0                      # bodies flying now
var colors := PackedByteArray()
var still := PackedInt32Array()
var kind := BAKETRIS
var t := 0.0
var t_max := T_MAX
var _n := 0
var _planar := false
var done := true
var _space: RID
var _box: RID
var _cellbox: RID
var _shapes: Array[RID] = []
var _walls: Array[RID] = []
var _fixed: Array[RID] = []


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


## Takes every block out of grid but the fixed cells (the smash's own piece, which stays
## as a solid thing to land on) and throws it. centre: where it blew from.
func start(grid: PackedByteArray, centre: Vector2, seed_: int, kind_: int, max_t: float,
		fixed := PackedInt32Array()) -> PackedByteArray:
	var ps := PhysicsServer3D
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	kind = kind_
	t = 0.0
	t_max = max_t
	_planar = false
	used = 0
	colors = PackedByteArray()
	for i in grid.size():
		var v := grid[i]
		if v == 0 or fixed.has(i):
			continue
		grid[i] = 0
		if used >= pool.size():
			pool.append(_make_body())
		var b := pool[used]
		used += 1
		colors.append(v)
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
			var power := (14.0 if kind == BAKETRIS else 17.0) + rng.randf() * 12.0
			vel = Vector3(d.x / dl * power + (rng.randf() - 0.5) * 8,
				absf(d.y) / dl * power * 0.6 + 17 + rng.randf() * 19, (rng.randf() - 0.35) * 22)
			spin = r3 * 30
		ps.body_set_axis_lock(b, PhysicsServer3D.BODY_AXIS_LINEAR_Z, false)
		ps.body_set_space(b, _space)
		ps.body_set_param(b, PhysicsServer3D.BODY_PARAM_GRAVITY_SCALE, 0.16 if kind == SOFT else 1.0)
		ps.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(), p))
		ps.body_set_state(b, PhysicsServer3D.BODY_STATE_SLEEPING, false)
		ps.body_set_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, vel)
		ps.body_set_state(b, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, spin)
	still = PackedInt32Array()
	still.resize(used)
	for w in _walls:
		ps.body_set_space(w, RID() if kind == SOFT else _space)
	for i in fixed:
		var b := ps.body_create()
		ps.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
		ps.body_add_shape(b, _cellbox)
		ps.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(), cell_pos(i)))
		ps.body_set_collision_layer(b, 1)
		ps.body_set_collision_mask(b, 0)
		ps.body_set_space(b, _space)
		_fixed.append(b)
	done = used == 0
	return grid


## One physics tick (call from _physics_process): closes the well's depth as it goes
## (the bodies are free in z at first and are back in the plane as they land) and
## decides when it is over.
func tick(dt: float) -> void:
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
	var moving := 0
	for k in used:
		var b := pool[k]
		var v: Vector3 = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
		var x: Transform3D = ps.body_get_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM)
		var p := x.origin
		var set_v := false
		if plane:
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
		if absf(v.x) + absf(v.y) < SLOW:
			still[k] += 1
		else:
			still[k] = 0
		if still[k] < STILL:
			moving += 1
	if t >= t_max or (moving <= used / 20 and t >= T_MIN):
		done = true


func xf(k: int) -> Transform3D:
	return PhysicsServer3D.body_get_state(pool[k], PhysicsServer3D.BODY_STATE_TRANSFORM)


## Lands everything in grid, where it is: each body (lowest first) takes the cell it is
## in, up if that is taken, down if there is nothing under it. Answers [k, cell index].
func land(grid: PackedByteArray) -> Array:
	var order := []
	for k in used:
		var p := xf(k).origin
		if not p.is_finite():
			p = Vector3.ZERO
		order.append([p.y, p.x, k])
	order.sort()
	var out := []
	for o: Array in order:
		var col := clampi(floori(o[1] + Rules.W * 0.5), 0, Rules.W - 1)
		var row := clampi(floori(o[0]), 0, Rules.H - 1)
		while row < Rules.H - 1 and grid[row * Rules.W + col] != 0:
			row += 1
		if grid[row * Rules.W + col] != 0:            # that column is full to the top: the nearest free one
			var best := -1
			for i in grid.size():
				if grid[i] == 0 and (best < 0 or absi(i % Rules.W - col) < absi(best % Rules.W - col)):
					best = i
			col = best % Rules.W
			row = best / Rules.W
		while row > 0 and grid[(row - 1) * Rules.W + col] == 0:
			row -= 1
		var i := row * Rules.W + col
		grid[i] = colors[o[2]]
		out.append([o[2], i])
	return out


## Puts the bodies away.
func clear() -> void:
	var ps := PhysicsServer3D
	for k in used:
		ps.body_set_space(pool[k], RID())
	for b in _fixed:
		ps.free_rid(b)
	_fixed.clear()
	used = 0
	done = true


func _exit_tree() -> void:
	clear()
	for b in pool:
		PhysicsServer3D.free_rid(b)
	for b in _walls:
		PhysicsServer3D.free_rid(b)
	for s in _shapes:
		PhysicsServer3D.free_rid(s)
	pool.clear()
	_walls.clear()
	_shapes.clear()
