class_name Rules
extends RefCounted
## Baketris's rules: rules.py (Game.java) in GDScript. SRS with its kick tables and
## a 180 table, 7-bag from java.util.Random, hold, lock delay with 15 move resets,
## T-spins, back-to-back, combos, all clears. tests/test_rules.gd holds it to the
## traces Game.java made. New here: BAKETRIS (the blast), ZEN (endless at level 1,
## topping out is not the end) and smash_drop (the overdrive smash).

const W := 10
const H := 40
const VIS := 20
enum { I, O, T, S, Z, J, L }
enum { MARATHON, SPRINT, ULTRA, BAKETRIS, ZEN }
const MODE_NAMES := ["MARATHON", "SPRINT", "ULTRA", "BAKETRIS", "ZEN"]
const LOCK_MS := 500.0
const LOCK_RESETS := 15
const SPRINT_LINES := 40
const MARATHON_LINES := 150
const ULTRA_MS := 120000.0
const SMASH_POINTS := 50           # a block the smash destroys, times the level
const BOX := [4, 2, 3, 3, 3, 3, 3]
const BASE := [["....", "IIII", "....", "...."], ["OO", "OO"], [".T.", "TTT", "..."],
	[".SS", "SS.", "..."], ["ZZ.", ".ZZ", "..."], ["J..", "JJJ", "..."], ["..L", "LLL", "..."]]

# SRS kicks, (x, y) with y up, flat. Index: 0R, R0, R2, 2R, 2L, L2, L0, 0L
const KICK_JLSTZ := [
	[0, 0, -1, 0, -1, 1, 0, -2, -1, -2], [0, 0, 1, 0, 1, -1, 0, 2, 1, 2],
	[0, 0, 1, 0, 1, -1, 0, 2, 1, 2], [0, 0, -1, 0, -1, 1, 0, -2, -1, -2],
	[0, 0, 1, 0, 1, 1, 0, -2, 1, -2], [0, 0, -1, 0, -1, -1, 0, 2, -1, 2],
	[0, 0, -1, 0, -1, -1, 0, 2, -1, 2], [0, 0, 1, 0, 1, 1, 0, -2, 1, -2]]
const KICK_I := [
	[0, 0, -2, 0, 1, 0, -2, -1, 1, 2], [0, 0, 2, 0, -1, 0, 2, 1, -1, -2],
	[0, 0, -1, 0, 2, 0, -1, 2, 2, -1], [0, 0, 1, 0, -2, 0, 1, -2, -2, 1],
	[0, 0, 2, 0, -1, 0, 2, 1, -1, -2], [0, 0, -2, 0, 1, 0, -2, -1, 1, 2],
	[0, 0, 1, 0, -2, 0, 1, -2, -2, 1], [0, 0, -1, 0, 2, 0, -1, 2, 2, -1]]
const KICK_180 := [0, 0, 0, 1, 1, 0, -1, 0, 1, 1, -1, 1, 0, -1]

static var CELLS: Array = _make_cells()          # [type][rot] -> [col, row, col, row...] in a y-down box

var listener: Object = null       # on_move, on_rotate, on_hold, on_hard_drop, on_lock, on_smash, on_end, on_topout
var grid := PackedByteArray()      # row * W + col, row 0 the floor; 0 empty, else type + 1
var clear_colors: Array = []       # the colours of the rows the last clear took
var mode := MARATHON
var rng := JavaRandom.new(0)
var bag := [0, 1, 2, 3, 4, 5, 6]
var bag_pos := 7
var queue: Array[int] = []
var cur := -1
var rot := 0
var px := 0
var py := 0
var hold := -1
var hold_used := false
var grav_acc := 0.0
var lock_timer := 0.0
var resets := 0
var lowest_y := 0
var last_rotate := false
var hard_lock := false
var last_kick := -1
var score := 0
var lines := 0
var level := 1
var start_level := 1               # Marathon's: where its levels start
var own_level := false             # a table's player: every mode starts at start_level
var lock_ms := LOCK_MS             # (a table's overtime shortens it, past level 20)
var combo := -1
var pieces := 0
var b2b := false
var time_ms := 0.0
var over := false
var won := false
var topped := false                # ZEN: topped out, waiting for zen_restack()
var endless := false               # topping out is ZEN's in any mode (a table's SCORE ATTACK)


static func _make_cells() -> Array:
	var out := []
	for t in 7:
		var n: int = BOX[t]
		var m := []
		for r in n:
			var row := []
			for c in n:
				row.append(BASE[t][r][c] != ".")
			m.append(row)
		var rots := []
		for _k in 4:
			var cells := PackedInt32Array()
			for r in n:
				for c in n:
					if m[r][c]:
						cells.append(c)
						cells.append(r)
			rots.append(cells)
			if t != O:
				var m2 := []
				for r in n:
					var row := []
					for c in n:
						row.append(m[n - 1 - c][r])
					m2.append(row)
				m = m2
		out.append(rots)
	return out


func _init() -> void:
	grid.resize(W * H)


func reset(mode_: int, seed_: int) -> void:
	mode = mode_
	rng = JavaRandom.new(seed_)
	grid.fill(0)
	bag_pos = 7
	queue = []
	_fill_queue()
	cur = -1
	hold = -1
	hold_used = false
	score = 0
	lines = 0
	level = start_level if mode == MARATHON or own_level else 1
	combo = -1
	pieces = 0
	b2b = false
	time_ms = 0.0
	over = false
	won = false
	topped = false
	grav_acc = 0.0
	lock_timer = 0.0


func fits(t: int, r: int, x: int, y: int) -> bool:
	var cl: PackedInt32Array = CELLS[t][r]
	for k in range(0, 8, 2):
		var col := x + cl[k]
		var row := y - cl[k + 1]
		if col < 0 or col >= W or row < 0:
			return false
		if row < H and grid[row * W + col] != 0:
			return false
	return true


func _from_bag() -> int:
	if bag_pos >= 7:
		bag = [0, 1, 2, 3, 4, 5, 6]
		for i in range(6, 0, -1):
			var j := rng.next_int(i + 1)
			var tmp: int = bag[i]
			bag[i] = bag[j]
			bag[j] = tmp
		bag_pos = 0
	var v: int = bag[bag_pos]
	bag_pos += 1
	return v


func _fill_queue() -> void:
	while queue.size() < 6:
		queue.append(_from_bag())


func _spawn(t: int) -> bool:
	cur = t
	rot = 0
	px = 4 if t == O else 3
	py = 22 if t == I else 21
	grav_acc = 0.0
	lock_timer = 0.0
	resets = 0
	last_rotate = false
	last_kick = -1
	if not fits(cur, rot, px, py):
		_finish(false)
		return false
	if fits(cur, rot, px, py - 1):
		py -= 1
	lowest_y = py
	return true


func next_piece() -> void:
	_fill_queue()
	var t: int = queue.pop_front()
	_fill_queue()
	hold_used = false
	_spawn(t)


func on_ground() -> bool:
	return cur >= 0 and not fits(cur, rot, px, py - 1)


func ghost_y() -> int:
	var y := py
	while fits(cur, rot, px, y - 1):
		y -= 1
	return y


func active() -> bool:
	return cur >= 0 and not over and not topped


func _after_move() -> void:
	if lock_timer > 0 or on_ground():
		if resets < LOCK_RESETS:
			lock_timer = 0.0
			resets += 1


func shift(dx: int) -> bool:
	if not active():
		return false
	if fits(cur, rot, px + dx, py):
		px += dx
		last_rotate = false
		_after_move()
		if listener:
			listener.on_move()
		return true
	return false


## d: 1 clockwise, -1 counter-clockwise, 2 half a turn.
func rotate(d: int) -> bool:
	if not active():
		return false
	if cur == O:
		if listener:
			listener.on_rotate()
		return true
	var to := (rot + d + 4) % 4
	var kicks: Array
	if d == 2:
		kicks = KICK_180
	else:
		var idx := rot * 2 if d == 1 else (7 if rot == 0 else rot * 2 - 1)
		kicks = KICK_I[idx] if cur == I else KICK_JLSTZ[idx]
	for k in kicks.size() / 2:
		var nx: int = px + kicks[k * 2]
		var ny: int = py + kicks[k * 2 + 1]
		if fits(cur, to, nx, ny):
			px = nx
			py = ny
			rot = to
			last_rotate = true
			last_kick = -1 if d == 2 else k
			_after_move()
			if listener:
				listener.on_rotate()
			return true
	return false


func soft_step() -> bool:
	if not active():
		return false
	if fits(cur, rot, px, py - 1):
		py -= 1
		score += 1
		last_rotate = false
		if py < lowest_y:
			lowest_y = py
			resets = 0
		return true
	return false


func hard_drop() -> void:
	if not active():
		return
	var from := py
	while fits(cur, rot, px, py - 1):
		py -= 1
	var d := from - py
	if d > 0:
		last_rotate = false
	score += 2 * d
	if listener:
		listener.on_hard_drop(cur, rot, px, from, py)
	hard_lock = true
	_lock()
	hard_lock = false


## The lowest py the current piece can have in an empty well: its bottom on row 0.
func floor_y() -> int:
	return floor_y_of(cur, rot)


static func floor_y_of(t: int, r: int) -> int:
	var m := 0
	var cl: PackedInt32Array = CELLS[t][r]
	for k in range(1, 8, 2):
		m = maxi(m, cl[k])
	return m


## Every block between the piece and the floor, in the columns and cells it sweeps:
## grid indices, top first.
func smash_path() -> Array[int]:
	var seen := {}
	var out: Array[int] = []
	var cl: PackedInt32Array = CELLS[cur][rot]
	var y := py
	var fy := floor_y()
	while y >= fy:
		for k in range(0, 8, 2):
			var row := y - cl[k + 1]
			if row < H:
				var i := row * W + px + cl[k]
				if grid[i] != 0 and not seen.has(i):
					seen[i] = true
					out.append(i)
		y -= 1
	out.sort()
	out.reverse()
	return out


## The overdrive smash: straight through the stack to row 0, everything in the path
## destroyed (SMASH_POINTS x level each), the piece left on the floor. No line clear
## here and no next piece: the blast comes first (Session). Answers what it destroyed
## as [index, colour] pairs, or null if there is no piece to drop.
func smash_drop() -> Variant:
	if not active():
		return null
	var hit := []
	for i in smash_path():
		hit.append([i, grid[i]])
		grid[i] = 0
	var from := py
	var cells := PackedInt32Array()
	py = floor_y()
	score += 2 * (from - py) + SMASH_POINTS * level * hit.size()
	last_rotate = false
	var cl: PackedInt32Array = CELLS[cur][rot]
	for k in range(0, 8, 2):
		var i := (py - cl[k + 1]) * W + px + cl[k]
		grid[i] = cur + 1
		cells.append(i)
	pieces += 1
	var t := cur
	cur = -1
	if listener:
		listener.on_smash(t, rot, px, from, py, hit)
	return {"hit": hit, "cells": cells, "type": t}


func do_hold() -> void:
	if not active() or hold_used:
		return
	var t := cur
	if hold < 0:
		hold = t
		next_piece()
	else:
		var h := hold
		hold = t
		_spawn(h)
	hold_used = true
	if listener:
		listener.on_hold()


func gravity_ms() -> float:
	var lv := mini(level, 20)
	return 1000.0 * pow(0.8 - (lv - 1) * 0.007, lv - 1)


func update(dt: float, soft: bool, sdf: int) -> void:
	if not active():
		return
	time_ms += dt
	if mode == ULTRA and time_ms >= ULTRA_MS:
		time_ms = ULTRA_MS
		_finish(true)
		return
	if soft and sdf > 40:
		while fits(cur, rot, px, py - 1):
			py -= 1
			score += 1
			last_rotate = false
	else:
		var interval := gravity_ms()
		if soft:
			interval = minf(interval / sdf, interval)
		grav_acc += dt / interval
		while grav_acc >= 1:
			if fits(cur, rot, px, py - 1):
				py -= 1
				grav_acc -= 1
				last_rotate = false
				if soft:
					score += 1
			else:
				grav_acc = 0.0
				break
	if py < lowest_y:
		lowest_y = py
		resets = 0
	if on_ground():
		lock_timer += dt
		if lock_timer >= lock_ms or resets >= LOCK_RESETS:
			_lock()
	else:
		lock_timer = 0.0


func _filled(c: int, r: int) -> bool:
	return c < 0 or c >= W or r < 0 or grid[r * W + c] != 0


func _lock() -> void:
	var all_above := true
	var cl: PackedInt32Array = CELLS[cur][rot]
	for k in range(0, 8, 2):
		var row := py - cl[k + 1]
		if row < H:
			grid[row * W + px + cl[k]] = cur + 1
		if row < VIS:
			all_above = false
	pieces += 1
	var spin := 0
	if cur == T and last_rotate:
		var occ := [_filled(px, py), _filled(px + 2, py), _filled(px, py - 2), _filled(px + 2, py - 2)]
		if int(occ[0]) + int(occ[1]) + int(occ[2]) + int(occ[3]) >= 3:
			var front: Array = [[0, 1], [1, 3], [2, 3], [0, 2]][rot]
			spin = 2 if ((occ[front[0]] and occ[front[1]]) or last_kick == 4) else 1
	var rows: Array[int] = []
	for r in H:
		if rows.size() >= 4:
			break
		if row_full(r):
			rows.append(r)
	var cleared := rows.size()
	_remove_rows(rows)
	var pc := cleared > 0 and is_empty()
	var base: int
	var difficult: bool
	if spin == 2:
		base = [400, 800, 1200, 1600, 1600][cleared]
		difficult = cleared > 0
	elif spin == 1:
		base = [100, 200, 400, 400, 400][cleared]
		difficult = cleared > 0
	else:
		base = [0, 100, 300, 500, 800][cleared]
		difficult = cleared == 4
	_award(cleared, rows, base, difficult, spin, pc, hard_lock)
	if over:
		return
	if all_above:
		cur = -1 if mode == ZEN or endless else cur
		_finish(false)
		return
	next_piece()


## The score for a clear (or a lock without one), shared by locks and blast landings.
func _award(cleared: int, rows: Array[int], base: int, difficult: bool, spin: int, pc: bool, hard: bool) -> void:
	var b2b_bonus := false
	if cleared > 0:
		if difficult:
			if b2b:
				base = base * 3 / 2
				b2b_bonus = true
			b2b = true
		else:
			b2b = false
		combo += 1
		if combo > 0:
			score += 50 * combo * level
	else:
		combo = -1
	score += base * level
	if pc:
		var p: int = [0, 800, 1200, 1800, 2000][mini(cleared, 4)]
		if cleared >= 4 and b2b_bonus:
			p = 3200
		score += p * level
	lines += cleared
	if mode == MARATHON or mode == BAKETRIS:
		level = mini(maxi(lines / 10 + 1, start_level if mode == MARATHON or own_level else 1), 20)
	if listener:
		listener.on_lock(cleared, rows, spin, b2b_bonus, combo, pc, hard)
	if mode == SPRINT and lines >= SPRINT_LINES:
		_finish(true)
	elif mode == MARATHON and lines >= MARATHON_LINES:
		_finish(true)


## A blast's landing has filled a row: it goes now (a line, and 100 x level x mult).
func landing_row(r: int, mult: int) -> void:
	_remove_rows([r] as Array[int])
	lines += 1
	score += 100 * level * mult


## The landing is over: what its n rows are worth together, as a lock with no spin (past 4
## rows, 400 a row more), times mult, less what they had as they went.
func landing_done(n: int, mult: int) -> void:
	if n == 0:
		combo = -1
		return
	lines -= n
	score -= 100 * n * level * mult
	var base: int = [0, 100, 300, 500, 800][mini(n, 4)] + 400 * maxi(0, n - 4)
	_award(n, [] as Array[int], base * mult, n >= 4, 0, is_empty(), true)


func row_full(r: int) -> bool:
	for c in W:
		if grid[r * W + c] == 0:
			return false
	return true


func _remove_rows(rows: Array[int]) -> void:
	if rows.is_empty():
		return
	clear_colors = []
	for r in rows:
		clear_colors.append(grid.slice(r * W, r * W + W))
	var w := 0
	for r in H:
		if rows.has(r):
			continue
		if w != r:
			for c in W:
				grid[w * W + c] = grid[r * W + c]
		w += 1
	for i in range(w * W, H * W):
		grid[i] = 0


func is_empty() -> bool:
	return grid.count(0) == W * H


func blocks() -> int:
	return W * H - grid.count(0)


## The piece a blast kept waiting could not come back: the well is full there.
func buried() -> void:
	_finish(false)


## ZEN: the stack has been cleared away; the piece that did not fit (or the next) comes in.
func zen_restack() -> void:
	if not topped:
		return
	topped = false
	grid.fill(0)
	combo = -1
	if cur >= 0:
		_spawn(cur)
	else:
		next_piece()


func _finish(win: bool) -> void:
	if over or topped:
		return
	if (mode == ZEN or endless) and not win:
		topped = true
		if listener:
			listener.on_topout()
		return
	over = true
	won = win
	if listener:
		listener.on_end(win)
