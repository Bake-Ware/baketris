class_name TableDraw
extends RefCounted
## A table's wells in the BoardView: each player's well (the theme's, copied), stack, piece,
## ghost, hold and next, the blocks in the air between them, and the streak a blast sends from
## one well to the next. The view's own theme, camera, effects and passes do the rest.

const SPACING := 18.0              # wells apart
const ROW_H := 26.0                # rows of wells apart
const COLORS := ["ff4a5a", "3aa0ff", "ffd23a", "3ae07a", "c070ff", "ff8a2a", "3ae0e0", "ff6ad0"]
const NEXT := 3                    # pieces shown coming

const PLATES := [[Vector3(8.15, 18.4, -1.0), Vector2(4.4, 4.0), 2.0], [Vector3(8.15, 9.7, -1.0), Vector2(4.4, 10.6), 2.0], [Vector3(0, -2.05, 0.9), Vector2(10.6, 2.1), 1.0], [], []]

var v: BoardView
var table: Table
var origins: Array[Vector3] = []   # each seat's well, in the view
var pvis: Array[Vector2] = []
var plast: Array[int] = []
var streaks: Array = []            # [node, t, dur]
var mp_shake := 0.45
var fields: Array[WellField] = []  # each stack, as the wall behind it sees it
var joins: Array[Joins] = []       # each stack's pieces
static var NO_FALL := PackedFloat32Array()


static func color(i: int) -> Color:
	return Color(COLORS[i % COLORS.size()])


## Where each seat's well goes: one row up to four, two rows (the first the longer) past that.
static func places(n: int, tall := false) -> Array:
	var per := n if n <= 4 else ceili(n / 2.0)
	if tall:                                     # upright: one above the other, or two a row
		per = 1 if n <= 2 else 2
	var out := []
	for i in n:
		out.append([i % per, i / per])
	return out


## Each seat's well in the world (a row shorter than the first is centred under it).
static func origins_of(n: int, tall := false) -> Array[Vector3]:
	var pl := places(n, tall)
	var per := {}
	for p: Array in pl:
		per[p[1]] = per.get(p[1], 0) + 1
	var out: Array[Vector3] = []
	for p: Array in pl:
		var k: int = per[p[1]]
		out.append(Vector3((p[0] - (k - 1) * 0.5) * SPACING - 2.6, -p[1] * ROW_H, 0))
	return out


func _init(view: BoardView, t: Table) -> void:
	v = view
	table = t
	origins = origins_of(t.seats.size(), v.portrait)
	for o in origins:
		pvis.append(Vector2.ZERO)
		plast.append(-2)
		fields.append(WellField.new())
		joins.append(Joins.new())
	for k in 8:
		var q := QuadMesh.new()
		q.size = Vector2(1, 0.7)
		var n := MeshInstance3D.new()
		n.mesh = q
		n.material_override = Themes.shader_mat("glow", {"shape": 0, "beat_k": 0.0, "heat_k": 0.0})
		n.visible = false
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		v.add_child(n)
		streaks.append([n, 9.0, 1.0])
	# the camera sees them all, the surroundings as big as the camera is far
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for o in origins:
		lo = lo.min(Vector2(o.x - 6.6, o.y - 3.2))
		hi = hi.max(Vector2(o.x + 11.2, o.y + 23.2))
	var c := (lo + hi) * 0.5
	var size := hi - lo
	var vs := v.get_viewport().get_visible_rect().size
	var aspect := vs.x / vs.y
	var fit := 2.0 * tan(deg_to_rad(BoardView.FOV * 0.5))
	# inside the screen's safe part (a phone: the notch, the gesture bar, the on-screen pad's room)
	var sp := Rect2(v.safe_px.position, v.safe_px.size.max(Vector2(0.05, 0.05))) if v.safe_px.size.x > 0 else Rect2(0, 0, 1, 1)
	var d := maxf(size.y / (fit * sp.size.y), size.x / (fit * aspect * sp.size.x))
	var up := (0.5 - (sp.position.y + sp.size.y * 0.5)) * d * fit
	var right := ((sp.position.x + sp.size.x * 0.5) - 0.5) * d * fit * aspect
	v.frame_c = Vector3(c.x - right, c.y - up, 0)
	v.frame_d = d
	v.scene_k = d / BoardView.CAM_D
	for k in [v.stack_mm, v.piece_mm, v.mini_mm, v.ghost_mm]:
		var m: MultiMeshInstance3D = k
		var want: int = {v.stack_mm: 3600, v.piece_mm: 64, v.mini_mm: 32 * (NEXT + 1) * 4, v.ghost_mm: 64}[m]
		_buf(m).size(want)
		m.custom_aabb = AABB(Vector3(-200, -200, -50), Vector3(400, 400, 100))
		if v.twins.has(m.multimesh):
			v.twins[m.multimesh].custom_aabb = m.custom_aabb
	if v.built.has(v.theme):
		v.built[v.theme].well.visible = false
		wear(v.built[v.theme])
	for s in t.seats:
		_listen(s)
	t.blasted.connect(_on_table_blast)


func _buf(m: MultiMeshInstance3D) -> BlockBuf:
	return {v.stack_mm: v.stack_b, v.piece_mm: v.piece_b, v.mini_mm: v.mini_b, v.ghost_mm: v.ghost_b}[m]


## Back to one well.
func leave() -> void:
	for b: Dictionary in v.built.values():
		hide(b)
		for w: Node3D in b.get("mp_wells", []):
			if is_instance_valid(w):
				w.queue_free()
		b.erase("mp_wells")
	for s: Array in streaks:
		s[0].queue_free()
	v.frame_c = Vector3(0, BoardView.CAM_Y, 0)
	v.frame_d = BoardView.CAM_D
	v.scene_k = 1.0
	v.at_off = Vector3.ZERO
	for k in [[v.stack_mm, BoardView.MAX_BLOCKS], [v.piece_mm, 16], [v.mini_mm, 40], [v.ghost_mm, 12]]:
		var m: MultiMeshInstance3D = k[0]
		_buf(m).size(k[1])
		m.custom_aabb = AABB(Vector3(-25, -8, -12), Vector3(50, 60, 40))
	if v.built.has(v.theme):
		v.built[v.theme].well.visible = true
	v.dirty = true


## A theme's well for every seat: copies, the hold and next panels moved to the right of each,
## a meter of its own for each.
func wear(b: Dictionary) -> void:
	if not b.has("mp_wells"):
		var ws := []
		for i in origins.size():
			var w: Node3D = b.well.duplicate()
			w.position = origins[i]
			var meter: MeshInstance3D = null
			for c in w.get_children():
				if c is MeshInstance3D and c.material_override == b.meter:
					meter = c
					c.material_override = (b.meter as ShaderMaterial).duplicate()
				elif c is MeshInstance3D and c.material_override == b.back:
					c.material_override = (b.back as ShaderMaterial).duplicate()
					(c.material_override as ShaderMaterial).set_shader_parameter("field", fields[i].tex)
				elif c is MeshInstance3D and c.has_meta("plate"):            # what the hold, the next and the score stand on
					var d: Array = PLATES[c.get_meta("plate")]
					c.visible = not d.is_empty()
					if c.visible:
						c.position = d[0]
						c.scale = Vector3(d[1].x + Plates.EDGE * 2.0, d[1].y + Plates.EDGE * 2.0, d[2])
			w.set_meta("meter", meter)
			(b.well.get_parent() as Node).add_child(w)
			ws.append(w)
		b.mp_wells = ws
	for w: Node3D in b.mp_wells:
		w.visible = true


func hide(b: Dictionary) -> void:
	for w: Node3D in b.get("mp_wells", []):
		if is_instance_valid(w):
			w.visible = false


## The wells on the screen (for the passes and the morph: they leave them be).
func rects() -> PackedVector4Array:
	var out := PackedVector4Array()
	var vs := v.get_viewport().get_visible_rect().size
	for o in origins:
		var a := v.on_screen(o + Vector3(-5.1, 20.7, 0.5)) / vs
		var b := v.on_screen(o + Vector3(10.5, -0.1, 0.5)) / vs
		out.append(Vector4(a.x, a.y, b.x, b.y))
	while out.size() < 8:
		out.append(Vector4(-1, -1, -1, -1))
	return out


func count() -> int:
	return origins.size()


# -- each frame -------------------------------------------------------------------------------
static var us := 0                 # time spent drawing, all along (for the perf test)


func draw(dt: float, _playing: bool) -> void:
	var t0 := Time.get_ticks_usec()
	_draw(dt)
	us += Time.get_ticks_usec() - t0


var parts: Array[BlockBuf] = []       # each well's stack, worked out only when it has changed
var lasts: Array = []                 # ... from what: [grid, out, thrown about]
var thrown := PackedByteArray()       # wells a blast is in: what lands there is single blocks
var throw_t := 99.0
var air := PackedFloat32Array()        # what flies, as it is handed over: what each is, but not where
var aired := PackedByteArray()         # which of them were drawn
var air_t := 0.0
var air_hot := false
var air_odd := 0
var last_theme := -1


## The wells the blast that is on has blocks from, or for.
func _thrown() -> void:
	var bl := table.blast
	if bl.used == 0 or bl.done:
		if thrown.has(1):
			thrown.fill(0)
	elif bl.t < throw_t:
		thrown.fill(0)
		for k in bl.used:
			thrown[bl.from[k]] = 1
			thrown[bl.dest[k]] = 1
	throw_t = bl.t if bl.used > 0 and not bl.done else 99.0


func _draw(dt: float) -> void:
	var bb := v.stack_b
	if parts.size() != table.seats.size():
		parts = []
		lasts = []
		for s in table.seats:
			parts.append(BlockBuf.new(null))
			lasts.append([PackedByteArray(), false, 0])
		thrown.resize(parts.size())
		thrown.fill(0)
	_thrown()
	var all := v.morph_from >= 0 or last_theme != v.theme
	if last_theme != v.theme:
		for f in fields:
			f.colors(v.pal_ui)
	last_theme = v.theme
	var same := true
	for s in table.seats:
		var i := s.index
		var j := joins[i]
		var g := s.game.grid
		var was: Array = lasts[i]
		j.ember = v.tdata.get("ember", 0.0)
		j.placed = v.joins.placed
		var moves := j.step(dt, v.way) and not thrown[i]
		if moves and not (all or g != was[0] or s.out != was[1] or thrown[i] != was[2]) and parts[i].again(j):
			same = false
			continue
		if not (all or moves or g != was[0] or s.out != was[1] or thrown[i] != was[2]):
			continue
		same = false
		var way := v.way
		if thrown[i]:                                      # (whose piece each was does not matter now: no need to work it out till it is over)
			way = Joins.FUSE if way == Joins.FUSE else Joins.CELLS
			j.fuse_t = 9.0                                 # (and nothing melts together meanwhile)
		else:
			j.sync(g, [], [], was[2] == 1)
		parts[i].n = 0
		parts[i].grid(g, origins[i], 0.35 if s.out else 1.0, NO_FALL, {}, fields[i], j, way)
		lasts[i] = [g.duplicate(), s.out, thrown[i]]
	var bl := table.blast
	var n_air := bl.used if not bl.done else 0
	var hot := 0.9 * exp(-bl.t * 8.5)
	if n_air * BlockBuf.S != air.size() or (n_air > 0 and (bl.t < air_t or (air_hot and hot < 0.01))):
		_air_ready(bl, n_air, hot if hot >= 0.01 else 0.0)
		same = false
	air_t = bl.t
	if not same or all:
		bb.put(air, parts)
		bb.flush(v.morph_from >= 0)
	if n_air > 0:
		_air(bb, bl, not same or all, hot)
	for s in table.seats:
		var w := _well_of(s.index)
		var meter: MeshInstance3D = w.get_meta("meter") if w else null
		if meter:
			(meter.material_override as ShaderMaterial).set_shader_parameter("fill", s.energy.e if s.settings.energy else 0.0)
	_pieces(dt)
	for st: Array in streaks:
		if st[1] < st[2]:
			st[1] += dt
			var f: float = st[1] / st[2]
			st[0].visible = f < 1.0
			(st[0].material_override as ShaderMaterial).set_shader_parameter("power", 2.2 * pow(1.0 - f, 1.6))


## The blocks of a throw come first in the array, each in its place till the throw is over: what they are is
## written once, and then only where they are, which is a call a block, a frame (there are over a thousand of
## them, eight wells at once). One that has landed is no size at all: its well draws it now.
func _air_ready(bl: TableBlast, n: int, hot: float) -> void:
	air = PackedFloat32Array()
	air.resize(n * BlockBuf.S)
	aired.resize(n)
	aired.fill(0)
	air_hot = hot > 0.0
	for k in n:
		var o := k * BlockBuf.S + 12
		air[o] = bl.colors[k] * 4.0 - 3.0             # (its kind * 4 + 1)
		air[o + 2] = hot
		air[o + 3] = fmod(k * 0.377, 1.0) * 0.98


const NOWHERE := Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)

## fresh: the array has just been handed over whole.
func _air(bb: BlockBuf, bl: TableBlast, fresh: bool, hot: float) -> void:
	var ps := PhysicsServer3D
	var rs := RenderingServer
	var ms: Array[RID] = [bb.mm.get_rid()]
	if bb.twin and v.morph_from >= 0:
		ms.append(bb.twin.get_rid())
	air_odd = 1 - air_odd
	for m in ms:
		for k in air.size() / BlockBuf.S:
			if bl.state[k] == TableBlast.FLY:
				var x: Transform3D = ps.body_get_state(bl.pool[k], PhysicsServer3D.BODY_STATE_TRANSFORM)
				var row := roundi(x.origin.z / TableBlast.ROW_Z)     # the physics world: rows of wells far apart in z
				if row:
					x.origin -= Vector3(0, row * ROW_H, row * TableBlast.ROW_Z)
				rs.multimesh_instance_set_transform(m, k, x)
				if air_hot and (fresh or k & 1 == air_odd):          # (they cool, half of them a frame)
					rs.multimesh_instance_set_custom_data(m, k, Color(bl.colors[k] * 4.0 - 3.0, 0.0, hot, fmod(k * 0.377, 1.0) * 0.98))
				aired[k] = 1
			elif aired[k]:
				if not fresh:
					rs.multimesh_instance_set_transform(m, k, NOWHERE)
				if m == ms[-1]:
					aired[k] = 0


func _well_of(i: int) -> Node3D:
	if not v.built.has(v.theme):
		return null
	var ws: Array = v.built[v.theme].get("mp_wells", [])
	return ws[i] if i < ws.size() else null


func _pieces(dt: float) -> void:
	var pm := v.piece_b
	var gm := v.ghost_b
	var mm := v.mini_b
	pm.n = 0
	gm.n = 0
	mm.n = 0
	for s in table.seats:
		var o := origins[s.index]
		var g := s.game
		if not s.out and g.cur >= 0 and not g.over and not g.topped and not s.waiting:
			var want := Vector2(g.px, g.py)
			var id := g.pieces * 8 + g.cur
			if plast[s.index] != id:
				plast[s.index] = id
				pvis[s.index] = want
			pvis[s.index] = pvis[s.index].lerp(want, 1.0 - exp(-dt * 45.0))
			if pvis[s.index].distance_to(want) > 3.0:
				pvis[s.index] = want
			var pv := pvis[s.index]
			var lift := BoardView.LIFT if s.grabbed else 0.0          # a finger holds it
			v._cells(pm, g.cur, g.rot, o + Vector3(pv.x + 0.5 - 5.0, pv.y + 0.5, lift), 1.0, 1.3 if s.grabbed else 1.0, Basis(), joins[s.index].serial + 1)
			if v.show_ghost:
				var gy := g.floor_y() if s.armed() else g.ghost_y()
				if gy != g.py:
					v._cells(gm, g.cur, g.rot, o + Vector3(g.px + 0.5 - 5.0, gy + 0.5, 0), 1.0)
			if s.grabbed:
				v.halo(gm, g.cur, g.rot, o + Vector3(pv.x + 0.5 - 5.0, pv.y + 0.5, 0.05), 1.0)
		if not s.out:
			if g.hold >= 0:
				v._mini(mm, g.hold, o + Vector3(8.15, 18.1, 0), 0.62, 0.35 if g.hold_used else 1.0, s.bank)
			for k in mini(NEXT, g.queue.size()):
				v._mini(mm, g.queue[k], o + Vector3(8.15, 13.4 - k * 3.1, 0), 0.62 if k == 0 else 0.5)
	pm.flush(v.morph_from >= 0)
	gm.flush()
	mm.flush(v.morph_from >= 0)


# -- what happens at each well ------------------------------------------------------------------
func _at(s: Seat, f: Callable) -> void:
	v.at_off = origins[s.index]
	var sm := v.shake_m
	v.shake_m *= mp_shake
	f.call()
	v.shake_m = sm
	v.at_off = Vector3.ZERO


func _listen(s: Seat) -> void:
	s.hard_dropped.connect(func(t: int, r: int, x: int, a: int, b: int) -> void: _at(s, func() -> void: v._on_hard(t, r, x, a, b)))
	s.locked.connect(func(i: Dictionary) -> void:
		if i.cleared > 0 and not i.landing:
			joins[s.index].sync(s.game.grid, i.rows, i.colors)
		_at(s, func() -> void: v._on_locked(i)))
	s.blast_started.connect(func(k: int, ch: int, c: Vector2) -> void: _at(s, func() -> void: v._on_blast(k, ch, c)))
	s.landing_row.connect(func(i: Dictionary) -> void:
		joins[s.index].sync(s.game.grid, [i.row], [i.colors], true)
		_at(s, func() -> void: v._on_landing_row(i)))
	s.blast_landed.connect(func(c: int, r: int) -> void: _at(s, func() -> void: v._on_landed(c, r)))
	s.smashed.connect(func(i: Dictionary) -> void: _at(s, func() -> void: _smash(s, i)))
	s.overdrive_entered.connect(func(_a: bool) -> void: _at(s, func() -> void: v._ring(Vector3(0, 10, 0), 11.0, 0.7, Color("ff5c3c"))))
	s.knocked_out.connect(func() -> void: _at(s, func() -> void:
		v._ring(Vector3(0, 10, 0), 13.0, 1.0, color(s.index))
		for k in 60:
			v._emit(v.sparks, Vector3(v.rng.randf_range(-5, 5), v.rng.randf_range(0, 20), 0), Vector3((v.rng.randf() - 0.5) * 8, 4 + v.rng.randf() * 10, v.rng.randf() * 6), 0.15, 0.9, color(s.index))))


func _smash(s: Seat, i: Dictionary) -> void:
	var was := v.dive
	v.dive = {"x": i.x, "type": i.type, "rot": i.rot}
	v._smash_impact()
	v.dive = was
	for h: Array in i.hit:
		v._go(Blast.cell_pos(h[0]), h[1] - 1, 0.3, 0.0, 6)
		v._shatter(Blast.cell_pos(h[0]), h[1] - 1, 3, 2, 16.0, Vector3(0, 4, 6))


## A streak from the well that blew to each it hit, in its player's colour.
func _on_table_blast(origin: Seat, _kind: int, hits: Array, _sent: Dictionary, _chain: int) -> void:
	var a := origins[origin.index] + Vector3(0, 10, 0.8)
	var c := color(origin.index)
	for h: Array in hits:
		var s: Seat = h[0]
		var b := origins[s.index] + Vector3(0, 10, 0.8)
		for st: Array in streaks:
			if st[1] >= st[2]:
				var n: MeshInstance3D = st[0]
				var d := b - a
				n.position = (a + b) * 0.5
				n.rotation = Vector3(0, 0, atan2(d.y, d.x))
				n.scale = Vector3(d.length(), 1.6 if h[1] >= Table.STRONG else 0.8, 1)
				(n.material_override as ShaderMaterial).set_shader_parameter("col", c)
				n.visible = true
				st[1] = 0.0
				st[2] = 0.7
				break
		v.at_off = origins[s.index]
		v._ring(Vector3(0, 10, 0), 11.0 if h[1] >= Table.STRONG else 7.0, 0.7, c)
		v.at_off = Vector3.ZERO
