extends RefCounted
## Stacks of real pieces for pictures and films (tests/look.gd, tools/record_gameplay.gd): a small greedy
## packer from a fixed seed, so the same stack every time.

var pack := {}
var ids := {}                      # which piece each block came with (Joins.put)

## Pieces dropped where they fit best into nine columns until the stack is so high; column hole stays open.
func packed(rows: int, seed_: int, hole := 9) -> PackedByteArray:
	var key := [rows, seed_, hole]
	if pack.has(key):
		return pack[key].duplicate()
	var g := PackedByteArray()
	g.resize(Rules.W * Rules.H)
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var bag := []
	var who := PackedInt32Array()
	who.resize(g.size())
	for n in rows * 3:
		if bag.is_empty():
			bag = range(7)
		var t: int = bag.pop_at(r.randi() % bag.size())
		var best := []
		for rot in 4:
			var cl: PackedInt32Array = Rules.CELLS[t][rot]
			for x in range(-2, 9):
				var y := 25
				if not fits(g, cl, x, y, hole):
					continue
				while fits(g, cl, x, y - 1, hole):
					y -= 1
				var s := 0.0
				for k in range(0, 8, 2):
					var c := x + cl[k]
					var ry := y - cl[k + 1]
					s += ry * 1.0
					var b := ry - 1
					while b >= 0 and g[b * 10 + c] == 0:
						if not mine(cl, x, y, c, b):
							s += 9.0
						b -= 1
				if best.is_empty() or s < best[0]:
					best = [s, rot, x, y]
		if best.is_empty():
			break
		var cl: PackedInt32Array = Rules.CELLS[t][best[1]]
		var hi := 0
		for k in range(0, 8, 2):
			hi = maxi(hi, best[3] - cl[k + 1])
		if hi >= rows:
			if n > rows * 9 / 4 - 2:
				break
			continue
		for k in range(0, 8, 2):
			g[(best[3] - cl[k + 1]) * 10 + best[2] + cl[k]] = t + 1
			who[(best[3] - cl[k + 1]) * 10 + best[2] + cl[k]] = n + 1
	pack[key] = g
	ids[key] = who
	return g.duplicate()


func mine(cl: PackedInt32Array, x: int, y: int, c: int, b: int) -> bool:
	for k in range(0, 8, 2):
		if x + cl[k] == c and y - cl[k + 1] == b:
			return true
	return false


func fits(g: PackedByteArray, cl: PackedInt32Array, x: int, y: int, hole: int) -> bool:
	for k in range(0, 8, 2):
		var c := x + cl[k]
		var r := y - cl[k + 1]
		if c < 0 or c > 9 or c == hole or r < 0 or r >= Rules.H or g[r * 10 + c]:
			return false
	return true
