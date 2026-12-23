class_name Joins
extends RefCounted
## What is one thing with what in a stack. The rules only keep colours; this keeps, beside each stack
## drawn, which piece each block came with, where a clear cut one, and which neighbours have just met.
## Every theme joins its blocks one of three ways (Themes.JOIN):
##   FUSE   neighbours of a colour melt into one body, whichever piece they came with
##   PIECE  a piece is one solid thing, and stays apart from the next, whatever its colour
##   CELLS  four blocks are four blocks
## Whatever breaks them up (a blast, a smash) breaks them into single blocks, one a cell.

enum {FUSE, PIECE, CELLS}

const FUSE_T := 0.34               # s: two bodies of a colour melt into one
const COOL_T := 1.1                # s: a cut face cools
const UP := 1
const DOWN := 2

var grid := PackedByteArray()      # as last seen
var place := PackedByteArray()     # where in its piece each block is (path below) + 16 * the piece's own number, 0..3
var went := PackedByteArray()      # ... of the blocks of the rows that have just gone, row by row
var placed := false                # this theme's blocks want to know (BlockBuf writes it in the seed's stead)
var ids := PackedInt32Array()      # which piece each block came with; 0: none there
var cut := PackedByteArray()       # 1: cut off above, 2: below (of its piece); 4, 8: of its colour
var met := PackedByteArray()       # the sides (1 up, 2 down, 4 left, 8 right) where two of a colour have just met
var fuse_t := 9.0                  # s since they met
var cut_t := 9.0                   # s since the last cut
var serial := 0
var ember := 0.0                  # s a piece that has landed goes on glowing (0: it does not), and what it touched
var born := PackedFloat32Array()   # when each did
var now := 0.0
var fresh_at := -99.0
var loose := false                 # what comes next is single blocks (a blast has thrown them)


func _init() -> void:
	var n := Rules.W * Rules.H
	grid.resize(n)
	ids.resize(n)
	place.resize(n)
	cut.resize(n)
	met.resize(n)
	born.resize(n)
	born.fill(-99.0)


func reset() -> void:
	grid.fill(0)
	ids.fill(0)
	place.fill(0)
	cut.fill(0)
	met.fill(0)
	born.fill(-99.0)
	fuse_t = 9.0
	cut_t = 9.0


## A blast has gone through: what stands now is single blocks.
func scatter() -> void:
	loose = true


## The stack has changed. rows: the rows that went (their numbers before they did), from the bottom up,
## and their colours; what else is new came as a piece, or (singles) block by block.
func sync(g: PackedByteArray, rows: Array = [], cols: Array = [], singles := false) -> void:
	if g == grid and rows.is_empty():
		return
	var w := Rules.W
	var n := g.size()
	if grid.size() != n:
		grid.resize(n)
		ids.resize(n)
		place.resize(n)
		cut.resize(n)
		met.resize(n)
		born.resize(n)
	# as it stood before the rows went
	var full := g
	if not rows.is_empty():
		full = PackedByteArray()
		full.resize(n)
		var src := 0
		for r in n / w:
			var k := rows.find(r)
			if k >= 0 and k < cols.size():
				for c in w:
					full[r * w + c] = cols[k][c]
			else:
				for c in w:
					full[r * w + c] = g[src * w + c] if src * w + c < n else 0
				src += 1
	var fresh := PackedInt32Array()
	for i in n:
		if full[i] == grid[i]:
			continue
		if full[i]:
			fresh.append(i)
			ids[i] = -1
		else:
			_lost(i, w, n)
			ids[i] = 0
		cut[i] = 0
	met.fill(0)
	var one := fresh.size() > 0 and fresh.size() <= 4 and not loose and not singles
	if one:
		for i in fresh:
			one = one and full[i] == full[fresh[0]]
	if one:
		serial += 1
	for i in fresh:
		if not one:
			serial += 1
		ids[i] = serial
		place[i] = (serial & 3) * 16
	if one:
		_place(fresh, w)
	if loose:                                                # after a blast nothing is a whole piece any more
		for i in n:
			if full[i]:
				serial += 1
				ids[i] = serial
				place[i] = (serial & 3) * 16
		cut.fill(0)
	# who has just met one of its colour
	for i: int in range(n) if loose else fresh:
		var v := full[i]
		if v == 0:
			continue
		var c := i % w
		if i + w < n and full[i + w] == v and ids[i + w] != ids[i]:
			met[i] |= 1
			met[i + w] |= 2
		if i >= w and full[i - w] == v and ids[i - w] != ids[i]:
			met[i] |= 2
			met[i - w] |= 1
		if c > 0 and full[i - 1] == v and ids[i - 1] != ids[i]:
			met[i] |= 4
			met[i - 1] |= 8
		if c < w - 1 and full[i + 1] == v and ids[i + 1] != ids[i]:
			met[i] |= 8
			met[i + 1] |= 4
	if ember > 0.0:
		for i in fresh:
			born[i] = now
			for q: int in [i - w, i + w, i - 1 if i % w > 0 else -1, i + 1 if i % w < w - 1 else -1]:       # (what it lies against takes some of its heat)
				if q >= 0 and q < n and full[q] and now - born[q] > ember * 0.35:
					born[q] = now - ember * 0.35
	if not fresh.is_empty():
		fuse_t = 0.0
		fresh_at = now
	loose = false
	went = PackedByteArray()
	for r: int in rows:
		went.append_array(place.slice(r * w, (r + 1) * w))
	if not rows.is_empty():
		_close_up(full, g, rows, w, n)
		cut_t = 0.0
	grid = g.duplicate()


## One of a piece is gone (a neighbour's blast took it): the rest of it is cut there.
func _lost(i: int, w: int, n: int) -> void:
	if i + w < n and ids[i + w] == ids[i]:
		cut[i + w] |= DOWN
	if i >= w and ids[i - w] == ids[i]:
		cut[i - w] |= UP


func _close_up(full: PackedByteArray, g: PackedByteArray, rows: Array, w: int, n: int) -> void:
	# pieces with a row out of their middle are two now
	for r: int in rows:
		if rows.has(r + 1):
			continue
		var lo := r
		while rows.has(lo - 1):
			lo -= 1
		var new := {}
		for c in w:
			var up := (r + 1) * w + c
			var dn := (lo - 1) * w + c
			if up < n and full[up]:
				if full[r * w + c] == full[up]:
					cut[up] |= 8
				if ids[r * w + c] == ids[up]:
					cut[up] |= DOWN
					new[ids[up]] = 0
			if lo > 0 and full[dn]:
				if full[lo * w + c] == full[dn]:
					cut[dn] |= 4
				if ids[lo * w + c] == ids[dn]:
					cut[dn] |= UP
		for i in range((r + 1) * w, mini((r + 5) * w, n)):
			if new.has(ids[i]):
				if new[ids[i]] == 0:
					serial += 1
					new[ids[i]] = serial
				ids[i] = new[ids[i]]
	var to := 0
	for r in n / w:
		if rows.has(r):
			continue
		if to != r:
			for c in w:
				ids[to * w + c] = ids[r * w + c]
				place[to * w + c] = place[r * w + c]
				cut[to * w + c] = cut[r * w + c]
				met[to * w + c] = met[r * w + c]
				born[to * w + c] = born[r * w + c]
		to += 1
	for i in range(to * w, n):
		ids[i] = 0
		place[i] = 0
		cut[i] = 0
		met[i] = 0
		born[i] = -99.0
	# where the two sides of the gap meet, and are of a colour
	for r: int in rows:
		var at := r - rows.filter(func(q: int) -> bool: return q < r).size()
		if at <= 0 or at * w >= n:
			continue
		for c in w:
			var up := g[at * w + c]
			if up and g[(at - 1) * w + c] == up:
				met[at * w + c] |= 2
				met[(at - 1) * w + c] |= 1
	fuse_t = -0.18                                           # (when it has come down)


## A stack put there whole (the tests): what is one piece with what is given.
func put(g: PackedByteArray, ids_: PackedInt32Array) -> void:
	reset()
	grid = g.duplicate()
	ids = ids_.duplicate()
	var of := {}
	for i in ids.size():
		serial = maxi(serial, ids[i])
		if ids[i]:
			if not of.has(ids[i]):
				of[ids[i]] = PackedInt32Array()
			of[ids[i]].append(i)
	for k: int in of:
		_place(of[k], Rules.W)


## These blocks are one piece: from its head on, what comes after what.
func _place(cells: PackedInt32Array, w: int) -> void:
	var at: Array[Vector2i] = []
	for i in cells:
		at.append(Vector2i(i % w, i / w))
	var p := path(at)
	for k in cells.size():
		place[cells[k]] = p[k] + (ids[cells[k]] & 3) * 16


## Four blocks as a way through them: for each its number, 0 the head's, + 4 * the side the one before it is on (the head's: the one
## after it): 0 up, 1 down, 2 left, 3 right. The head is the end that is highest, of two as high the left one; of a T the stub (its
## arms both come after the middle); of a square the way goes round.
static func path(at: Array[Vector2i]) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(at.size())
	const D: Array[Vector2i] = [Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]
	var head := -1
	var mid := -1
	var ends := 0
	for k in at.size():
		var n := 0
		for d in D:
			n += int(at.has(at[k] + d))
		if n == 3:
			mid = k
		ends += int(n < 2)
		if (n < 2 or at.size() == 4 and ends == 0) and (head < 0 or at[k].y > at[head].y or (at[k].y == at[head].y and at[k].x < at[head].x) or (n < 2 and ends == 1)):
			head = k
	if mid >= 0:                                             # the stub: the arm with none on the side across from it
		for d in D:
			if at.has(at[mid] + d) and not at.has(at[mid] - d):
				head = at.find(at[mid] + d)
	if head < 0:
		return out
	var seen := {head: true}
	var line := [head]
	var no := 0
	while not line.is_empty():
		var k: int = line.pop_front()
		for s in 4:
			var q := at.find(at[k] + D[s])
			if q < 0 or seen.has(q) or (mid < 0 and not line.is_empty()):
				continue
			seen[q] = true
			no += 1
			if k == head:
				out[head] = s * 4
			out[q] = no + (s ^ 1) * 4
			line.append(q)
	return out


## Time goes by. True while something still moves in a stack joined that way: then only how far it has come is
## to be written again (BlockBuf.again).
func step(dt: float, way: int) -> bool:
	var was := (way == FUSE and fuse_t < FUSE_T) or (way == PIECE and cut_t < COOL_T)
	now += dt
	fuse_t += dt
	cut_t += dt
	return was or (way == FUSE and ember > 0.0 and fresh_at + ember > now)
