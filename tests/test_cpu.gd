extends SceneTree
## The CPU players: each level alone (its pace, its lines, its 4-line clears, holds, smashes), then
## rounds of VERSUS between levels next to each other, which the higher one should mostly win.
## And eight CPUs at one table for a long while: nothing stuck, nothing lost.
##   godot --headless --fixed-fps 60 --path . -s tests/test_cpu.gd [-- quick]

var table: Table
var cpus := {}
var settings := Settings.new()
var quick := false

func frames(n: int) -> void:
	for k in n:
		await process_frame

func _initialize() -> void:
	quick = OS.get_cmdline_user_args().has("quick")
	var only := OS.get_cmdline_user_args().has("versus")
	var w := Node3D.new()
	root.add_child(w)
	table = Table.new()
	w.add_child(table)
	await frames(2)
	if not only:
		await alone()
	await versus()
	if not only:
		await eight()
	quit(TestLib.done("cpu"))

func sit(levels: Array, seed_: int, start_level := 1) -> void:
	var seats: Array[Seat] = []
	cpus = {}
	for i in levels.size():
		var s := Seat.new(settings)
		s.game.own_level = true
		s.base_level = start_level
		s.cpu = levels[i]
		seats.append(s)
		cpus[s] = Cpu.new(levels[i], seed_ * 31 + i)
	var xs := []
	for o in TableDraw.origins_of(seats.size()):
		xs.append(o.x)
	table.seat(seats, TableDraw.places(seats.size()), TableDraw.SPACING, xs)
	table.kind = Table.VERSUS
	table.start_round(Rules.BAKETRIS, seed_)
	for s in seats:
		s.go()

## Plays until one is left (or secs of game time). Returns the seconds it took.
func play(secs: float, stop_at_one := true) -> float:
	var t := 0.0
	var dt := 1.0 / 60.0
	while t < secs:
		table.advance(dt)
		for s in table.seats:
			if s.out:
				continue
			(cpus[s] as Cpu).tick(s, dt * 1000.0)
			s.tick(dt * 1000.0)
		await process_frame
		t += dt
		if stop_at_one and table.alive().size() <= 1 and table.blast.done:
			break
	return t

## Each level on its own, one well beside an empty one, two minutes at level 1.
func alone() -> void:
	var pps := []
	for lv in 4:
		sit([lv, Cpu.EASY], 100 + lv)
		var s := table.seats[0]
		var other := table.seats[1]
		other.running = false                    # only the one plays
		var n := {"smash": 0, "hold": 0, "four": 0}         # (a lambda's ints are copies: these are counted in here)
		s.smashed.connect(func(_i: Dictionary) -> void: n.smash += 1)
		s.held.connect(func() -> void: n.hold += 1)
		s.locked.connect(func(i: Dictionary) -> void: n.four += int(i.cleared >= 4 and not i.landing))
		var t := await play(60.0 if quick else 90.0, false)       # (before overtime)
		var smashes: int = n.smash
		var holds: int = n.hold
		var fours: int = n.four
		var p := s.game.pieces / t
		pps.append(p)
		print("  %-6s  %.2f pieces/s  %3d lines  %2d four-line clears  %2d holds  %d smashes  %s" % [Cpu.NAMES[lv], p, s.game.lines, fours, holds, smashes, "OUT" if s.out else "level %d" % s.game.level])
		TestLib.ok(not s.out, Cpu.NAMES[lv] + " lives through it at level 1")
		match lv:
			Cpu.EASY:
				TestLib.ok(p < 0.8, "EASY is slow (%.2f/s)" % p)
				TestLib.eq([holds, smashes], [0, 0], "EASY never holds, never smashes")
			Cpu.NORMAL:
				TestLib.ok(p > 0.7 and p < 1.6, "NORMAL is steady (%.2f/s)" % p)
			Cpu.HARD:
				TestLib.ok(fours >= 2, "HARD builds for four (%d)" % fours)
			Cpu.BRUTAL:
				TestLib.ok(p > 1.6 and p < 4.5, "BRUTAL is fast but a person's pace (%.2f/s)" % p)
				TestLib.ok(fours >= (2 if quick else 3), "BRUTAL builds for four (%d)" % fours)
	TestLib.ok(pps[0] < pps[1] and pps[1] < pps[2] and pps[2] < pps[3], "each level quicker than the one before")

## Neighbouring levels, rounds of VERSUS from level 1.
func versus() -> void:
	var rounds := 3 if quick else 8
	for a in OS.get_cmdline_user_args():
		if a.begins_with("rounds="):
			rounds = int(a.substr(7))
	var pairs := [0, 1, 2]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("pair="):
			pairs = [int(a.substr(5))]
	for lv: int in pairs:
		var wins := 0
		var long := 0.0
		for r in rounds:
			var a := lv if r % 2 else lv + 1         # sides swapped every round
			sit([a, lv + 1 - a + lv], 500 + lv * 10 + r)
			var t := await play(600.0)
			long = maxf(long, t)
			var alive := table.alive()
			if alive.size() == 1 and alive[0].cpu == lv + 1:
				wins += 1
		print("  %s beats %s in %d of %d rounds (the longest %.0f s)" % [Cpu.NAMES[lv + 1], Cpu.NAMES[lv], wins, rounds, long])
		TestLib.ok(wins * 8 >= rounds * 5, "%s beats %s mostly (%d of %d)" % [Cpu.NAMES[lv + 1], Cpu.NAMES[lv], wins, rounds])
		TestLib.ok(long < 400.0, "rounds end (overtime): the longest %.0f s" % long)

## Eight CPUs, all levels, a long while; blocks kept across the table, nobody held off long.
func eight() -> void:
	if quick:
		return
	sit([0, 1, 2, 3, 3, 2, 1, 0], 900, 5)
	var t := 0.0
	var dt := 1.0 / 60.0
	var stuck := 0
	var last := 0
	var worst := 0
	var rounds := 0
	while t < 600.0:
		table.advance(dt)
		for s in table.seats:
			if not s.out:
				(cpus[s] as Cpu).tick(s, dt * 1000.0)
				s.tick(dt * 1000.0)
		await process_frame
		t += dt
		var p := 0
		for s in table.seats:
			p += s.game.pieces
		stuck = stuck + 1 if p == last and table.alive().size() > 1 else 0
		worst = maxi(worst, stuck)
		last = p
		if table.alive().size() <= 1 and table.blast.done:
			rounds += 1
			table.start_round(Rules.BAKETRIS, 900 + rounds)
			for s in table.seats:
				s.go()
	print("  eight CPUs, 10 minutes: %d rounds, %d blasts across the table, the longest anyone was held %.2f s, the longest without a piece %.1f s" % [rounds, table.episodes, table.longest_hold, worst / 60.0])
	TestLib.ok(worst < 60 * 6, "always someone placing a piece")
	TestLib.ok(table.longest_hold < TableBlast.T_MAX + 0.9, "nobody held off long")
	TestLib.ok(rounds >= 1, "rounds end")
