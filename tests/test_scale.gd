extends SceneTree
## RENDER SCALE AUTO against made-up GPUs: it keeps out of missed frames, uses what there is, settles.
var bad := 0
var n := 0

func ok(c: bool, s: String) -> void:
	n += 1
	if not c:
		bad += 1
		print("FAIL  ", s)

## s seconds on a GPU that takes full ms at full size; what it did.
func run(a: AutoScale, full: Callable, s: float, budget := 16.67, known := true) -> Dictionary:
	var t := 0.0
	var late := 0
	var moves := []
	while t < s:
		var g: float = full.call(t) * (0.15 + 0.85 * a.scale * a.scale)
		var dt := budget * maxf(1.0, ceilf(g / budget)) / 1000.0
		late += int(g > budget)
		if a.frame(dt, g if known else 0.0, budget):
			moves.append([t, a.scale])
		t += dt
	return {"late": late, "moves": moves}

func _initialize() -> void:
	var a := AutoScale.new(0.8)
	var r := run(a, func(_t: float) -> float: return 6.0, 40.0)
	ok(is_equal_approx(a.scale, 1.0), "a fast one ends at full size: %.2f" % a.scale)
	ok(r.late == 0, "a fast one misses nothing")
	a = AutoScale.new(1.0)
	r = run(a, func(_t: float) -> float: return 30.0, 40.0)
	ok(a.scale < 0.75 and a.scale >= 0.5, "a slow one goes down: %.2f" % a.scale)
	ok(r.moves[0][0] < 1.2, "at once")
	ok(r.moves.size() <= 6, "and stays: %d moves" % r.moves.size())
	a = AutoScale.new(1.0)
	r = run(a, func(t: float) -> float: return 12.0 + 8.0 * minf(t / 20.0, 1.0), 40.0)
	ok(r.late <= 3, "one that grows dearer slowly never misses many: %d" % r.late)
	a = AutoScale.new(0.8)
	r = run(a, func(_t: float) -> float: return 15.0, 120.0)
	ok(r.moves.size() <= 6, "one on the edge does not pump: %d moves in two minutes" % r.moves.size())
	for m in range(1, r.moves.size()):
		ok(absf(r.moves[m][1] - r.moves[m - 1][1]) < 0.16, "small steps")
	a = AutoScale.new(0.8)
	run(a, func(_t: float) -> float: return 6.0, 40.0, 16.67, false)
	ok(is_equal_approx(a.scale, 1.0), "with no GPU times, by the frames alone: %.2f" % a.scale)
	a = AutoScale.new(1.0)
	run(a, func(_t: float) -> float: return 60.0, 20.0, 16.67, false)
	ok(a.scale < 0.6, "down too: %.2f" % a.scale)
	a = AutoScale.new(1.0, false)
	run(a, func(_t: float) -> float: return 60.0, 20.0, 16.67, false)
	ok(is_equal_approx(a.scale, 1.0), "a desktop whose GPU is not known stays as it is")
	a = AutoScale.new(1.0)
	run(a, func(_t: float) -> float: return 200.0, 30.0)
	ok(is_equal_approx(a.scale, 0.5), "never under half: %.2f" % a.scale)
	print("scale: %d checks, %d failed" % [n, bad])
	quit(1 if bad else 0)
