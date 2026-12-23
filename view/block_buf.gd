class_name BlockBuf
extends RefCounted
## The blocks of one kind (the stack, the piece, the ghost...) as the renderer wants them: one array of
## 16 numbers a block, handed over once a frame instead of two calls a block. What the numbers are:
## view/shaders/block.gdshaderinc.

const S := 16

var mm: MultiMesh
var twin: MultiMesh               # draws the same as the old theme's blocks while one turns into another
var buf := PackedFloat32Array()
var n := 0
var cap := 0
var falls_at := PackedInt32Array()  # ... and of a stack that comes down after a clear, which row each block is in
var falls_y := 0.0
var live := PackedInt32Array()     # of the last grid, what still moves: block, cell, how (1 melts, 2 cools, 3 glows), depth


## Without a multimesh: a part, put into another (put).
func _init(m: MultiMesh, tw: MultiMesh = null) -> void:
	mm = m
	twin = tw
	size(m.instance_count if m else Rules.W * Rules.H)


func size(c: int) -> void:
	cap = c
	n = 0
	buf.resize(c * S)
	buf.fill(0.0)
	for m: MultiMesh in [mm, twin]:
		if m:
			m.visible_instance_count = 0
			m.instance_count = c
			m.custom_aabb = AABB(Vector3(-300, -300, -60), Vector3(600, 600, 120))      # (or the engine works it out every time)


## A block anywhere, any way round. nb: its neighbours + 16 * those it is welded to; deep 0..7 + hot 0..0.99.
func add(x: Transform3D, kind: int, dim: float, sd: float, nb := 0, deep := 0.0, corners := 0) -> void:
	if n >= cap:
		return
	var o := n * S
	var b := x.basis
	var c := b.x
	buf[o] = c.x
	buf[o + 4] = c.y
	buf[o + 8] = c.z
	c = b.y
	buf[o + 1] = c.x
	buf[o + 5] = c.y
	buf[o + 9] = c.z
	c = b.z
	buf[o + 2] = c.x
	buf[o + 6] = c.y
	buf[o + 10] = c.z
	c = x.origin
	buf[o + 3] = c.x
	buf[o + 7] = c.y
	buf[o + 11] = c.z
	buf[o + 12] = kind * 4.0 + dim
	buf[o + 13] = nb
	buf[o + 14] = deep
	buf[o + 15] = corners + sd * 0.98
	n += 1


## A stack: every block knows what is beside it, what it is one with (j, way: Joins), and how deep it
## lies. fall: how far down each row has still to come (after a clear), or empty. field: 12 x 24 cells of
## colour and cover for the wall behind (WellField), or null.
func grid(g: PackedByteArray, at: Vector3, dim: float, fall: PackedFloat32Array, hide: Dictionary, field: WellField, j: Joins, way: int) -> void:
	var w := Rules.W
	var size_ := g.size()
	var top := PackedFloat32Array()
	top.resize(w + 2)
	var hi := 0
	for i in size_:
		if g[i]:
			hi = i / w + 1
			top[i % w + 1] = hi
	top[0] = top[1]
	top[w + 1] = top[w]
	var falls := not fall.is_empty()
	var hides := not hide.is_empty()
	var last := mini(hi * w, size_)
	var o := n * S
	var ax := at.x + 0.5 - w * 0.5
	var ay := at.y + 0.5
	# what makes two of them one: their piece, or their colour
	var key := j.ids
	if way == Joins.FUSE:
		key = PackedInt32Array(Array(g))
	var joins := way != Joins.CELLS and key.size() == size_
	var melt := way == Joins.FUSE and j.fuse_t < Joins.FUSE_T
	var melt_k := clampf(j.fuse_t / Joins.FUSE_T, 0.0, 0.985)
	var cuts := way == Joins.PIECE or (way == Joins.FUSE and falls)
	var ember := j.ember if way == Joins.FUSE else 0.0
	var cool := 0.0
	if cuts:
		cool = 0.9 * exp(-j.cut_t * 4.0) if way == Joins.PIECE and j.cut_t < Joins.COOL_T else 0.0
	live.clear()
	falls_at.clear()
	for i in last:
		var v := g[i]
		if v == 0:
			continue
		if n >= cap:
			return
		if hides and hide.has(i):
			continue
		var c := i % w
		var r := i / w
		var up := g[i + w] if i + w < size_ else 0
		var dn := g[i - w] if r > 0 else 9
		var lf := g[i - 1] if c > 0 else 9
		var rt := g[i + 1] if c < w - 1 else 9
		var torn := 0.0
		if falls:                                          # (the row above, or below, is still on its way)
			if up and r + 1 < fall.size() and fall[r + 1] != fall[r]:
				up = 0
				torn = fall[r + 1] - fall[r]
			if r > 0 and dn and fall[r - 1] != fall[r]:
				dn = 0
				torn = fall[r] - fall[r - 1]
		var nb := 0
		var cn := 0
		if up:
			nb = 1
		if dn:
			nb += 2
		if lf:
			nb += 4
		if rt:
			nb += 8
		if joins:
			var k := key[i]
			var u := up != 0 and key[i + w] == k
			var d := r > 0 and dn != 0 and key[i - w] == k
			var l := c > 0 and lf != 0 and key[i - 1] == k
			var t := c < w - 1 and rt != 0 and key[i + 1] == k
			if u:
				nb += 16
				if l and key[i + w - 1] == k:
					cn = 1
				if t and key[i + w + 1] == k:
					cn += 2
			if d:
				nb += 32
				if l and key[i - w - 1] == k:
					cn += 4
				if t and key[i - w + 1] == k:
					cn += 8
			if l:
				nb += 64
			if t:
				nb += 128
		var deep := clampi(int((top[c] + 2.0 * top[c + 1] + top[c + 2]) * 0.25 - r - 0.6), 0, 7)
		if top[c + 1] - r - 1 < deep and up == 0:
			deep = mini(deep, 2)                          # it has the open air over it
		var z := float(deep)
		if melt and j.met[i]:
			z += j.met[i] * 8
			live.append_array([n, i, 1, int(z)])
			z += melt_k
		elif cuts and j.cut[i]:
			if way == Joins.PIECE:
				var q := j.cut[i] & 3
				nb += q * 256
				if q and cool > 0.0:
					live.append_array([n, i, 2, deep])
					z += cool
			elif torn > 0.0:                               # it is being pulled apart: a neck, till it lets go
				nb += (j.cut[i] >> 2) * 256
				z += clampf(torn * 0.7, 0.0, 0.98) if torn < 1.0 else 0.98 * clampf(torn, 0.0, 1.0)
		elif ember > 0.0 and j.now - j.born[i] < ember:
			var e := 1.0 - (j.now - j.born[i]) / ember
			live.append_array([n, i, 3, deep])
			z += 0.95 * e * e
		buf[o] = 1.0
		buf[o + 1] = 0.0
		buf[o + 2] = 0.0
		buf[o + 3] = ax + c
		buf[o + 4] = 0.0
		buf[o + 5] = 1.0
		buf[o + 6] = 0.0
		buf[o + 7] = ay + r + (fall[r] if falls else 0.0)
		buf[o + 8] = 0.0
		buf[o + 9] = 0.0
		buf[o + 10] = 1.0
		buf[o + 11] = at.z
		buf[o + 12] = (v - 1) * 4.0 + dim
		buf[o + 13] = nb
		buf[o + 14] = z
		buf[o + 15] = cn + (((j.place[i] & 63) + 0.5) / 64.0 if j.placed else fmod(i * 0.377, 1.0)) * 0.98
		if falls:
			falls_at.append(r)
		o += S
		n += 1
	falls_y = ay
	if field:
		field.fill(g)


## The rows above a clear on their way down: only how far each has still to come has changed. (Not for blocks
## that melt together: they are pulled apart as they fall.)
func fall(f: PackedFloat32Array) -> bool:
	if falls_at.is_empty() or falls_at.size() != n:
		return false
	var o := 7
	for r in falls_at:
		buf[o] = falls_y + r + f[r]
		o += S
	return true


## The stack is as it was, but something in it still melts, cools or glows: only that. False when it has come
## to its end and the stack is to be written anew.
func again(j: Joins) -> bool:
	var melt_k := clampf(j.fuse_t / Joins.FUSE_T, 0.0, 0.985)
	var cool := 0.9 * exp(-j.cut_t * 4.0)
	for k in range(0, live.size(), 4):
		var z := float(live[k + 3])
		match live[k + 2]:
			1:
				if j.fuse_t >= Joins.FUSE_T:
					return false
				z += melt_k
			2:
				if j.cut_t >= Joins.COOL_T:
					return false
				z += cool
			3:
				var e := maxf(0.0, 1.0 - (j.now - j.born[live[k + 1]]) / j.ember) if j.ember > 0.0 else 0.0
				z += 0.95 * e * e
		buf[live[k] * S + 14] = z
	return true


## first (whole blocks' numbers), then all of what these hold, one after the other.
func put(first: PackedFloat32Array, parts: Array[BlockBuf]) -> void:
	var b := first.duplicate()
	n = first.size() / S
	for p in parts:
		if p.n > 0:
			b.append_array(p.buf.slice(0, p.n * S))
			n += p.n
	n = mini(n, cap)
	b.resize(cap * S)
	buf = b


## Hands them over.
func flush(both := false) -> void:
	if n > 0:
		mm.buffer = buf
	mm.visible_instance_count = n
	if twin:
		if both and n > 0:
			twin.buffer = buf
		twin.visible_instance_count = n if both else 0
