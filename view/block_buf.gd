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


func _init(m: MultiMesh, tw: MultiMesh = null) -> void:
	mm = m
	twin = tw
	size(m.instance_count)


func size(c: int) -> void:
	cap = c
	n = 0
	buf.resize(c * S)
	buf.fill(0.0)
	for m: MultiMesh in [mm, twin]:
		if m:
			m.visible_instance_count = 0
			m.instance_count = c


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


## A stack: every block knows what is beside it, and how deep it lies. fall: how far down each row has
## still to come (after a clear), or empty. field: 12 x 24 cells of colour and cover for the wall behind
## (WellField), or null.
func grid(g: PackedByteArray, at: Vector3, dim := 1.0, fall := PackedFloat32Array(), hide := {}, field: WellField = null) -> void:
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
		var nb := 0
		var cn := 0
		if up:
			nb = 17 if up == v else 1
		if dn:
			nb += 34 if dn == v else 2
		if lf:
			nb += 68 if lf == v else 4
		if rt:
			nb += 136 if rt == v else 8
		if nb > 48 and i + w < size_:                      # welded round a corner, perhaps: is the corner filled?
			if up == v:
				if lf == v and g[i + w - 1] == v:
					cn = 1
				if rt == v and g[i + w + 1] == v:
					cn += 2
			if dn == v:
				if lf == v and g[i - w - 1] == v:
					cn += 4
				if rt == v and g[i - w + 1] == v:
					cn += 8
		var deep := clampi(int((top[c] + 2.0 * top[c + 1] + top[c + 2]) * 0.25 - r - 0.6), 0, 7)
		if top[c + 1] - r - 1 < deep and up == 0:
			deep = mini(deep, 2)                          # it has the open air over it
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
		buf[o + 14] = deep
		buf[o + 15] = cn + fmod(i * 0.377, 1.0) * 0.98
		o += S
		n += 1
	if field:
		field.fill(g)


## Hands them over.
func flush(both := false) -> void:
	if n > 0:
		mm.buffer = buf
	mm.visible_instance_count = n
	if twin:
		if both and n > 0:
			twin.buffer = buf
		twin.visible_instance_count = n if both else 0
