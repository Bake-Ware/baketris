extends SceneTree
## Energy, the smash's arming, the path it clears, the 3D blast (real physics), chains and ZEN.
##   godot --headless --path . -s tests/test_modes.gd

func board(seed_: int, rows: int, fill: float) -> PackedByteArray:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var g := PackedByteArray()
	g.resize(Rules.W * Rules.H)
	for i in rows * Rules.W:
		if rng.randf() < fill:
			g[i] = 1 + rng.randi() % 7
	return g

func colours(g: PackedByteArray) -> Array:
	var a := []
	for v in g:
		if v:
			a.append(v)
	a.sort()
	return a

func holes(g: PackedByteArray) -> int:
	var n := 0
	for i in range(Rules.W, g.size()):
		if g[i] and not g[i - Rules.W]:
			n += 1
	return n

func session(mode: int) -> Session:
	var s := Session.new(Settings.new())
	s.settings.path = "user://test.json"
	root.add_child(s)
	s.start(mode, 5)
	s.go()
	return s

func run_until(s: Session, cond: Callable, max_s := 6.0) -> float:
	var t := 0.0
	while t < max_s:
		await physics_frame
		s.tick(1000.0 / 120)
		t += 1.0 / 120
		if cond.call():
			return t
	return -1.0

func _initialize() -> void:
	test_energy()
	test_arming()
	test_path()
	await process_frame
	await test_blast()
	await test_smash_session()
	await test_baketris_mode()
	await test_zen()
	await test_allowed()
	test_settings()
	test_cycle()
	quit(TestLib.done("modes"))

func test_energy() -> void:
	# one piece a second holds CHARGED, 1.5 SURGING, 2 OVERDRIVE; nothing for 6 s is 0
	for c: Array in [[1.0, 1], [1.5, 2], [2.1, 3]]:
		var e := Energy.new()
		var next := 0.0
		var seen := {}
		for f in 60 * 30:
			if f / 60.0 >= next:
				next += 1.0 / c[0]
				e.piece()
			e.update(1000.0 / 60)
			if f > 60 * 15:
				seen[e.step()] = true
		TestLib.ok(seen.has(c[1]), "%s pieces a second reaches step %d (saw %s)" % [c[0], c[1], seen.keys()])
	var e := Energy.new()
	e.boost(2.0)
	TestLib.eq(e.e, 1.0, "energy tops at 1")
	for f in 60 * 7:
		e.update(1000.0 / 60)
	TestLib.eq(e.step(), 0, "and falls back")
	e.clear(4, 0, true, 3, true)
	TestLib.ok(absf(e.e - (0.22 + 0.06 + 0.075 + 0.25)) < 0.001 + 0.0, "a clear lifts it at once (%s)" % e.e)

func test_arming() -> void:
	var s := Smash.new()
	TestLib.ok(not s.update(0.74, true) and not s.armed, "not below OVERDRIVE")
	TestLib.ok(s.update(0.76, true) and s.armed, "entering arms it")
	TestLib.ok(not s.update(0.9, true), "staying in is not another entry")
	TestLib.ok(s.consume() and not s.armed, "one smash")
	TestLib.ok(not s.consume(), "and only one")
	s.update(1.0, true)
	TestLib.ok(not s.armed, "no re-arm while still in OVERDRIVE")
	s.update(0.70, true)
	s.update(0.80, true)
	TestLib.ok(not s.armed, "a wobble on the line is not a new entry")
	s.update(0.60, true)
	TestLib.ok(not s.armed, "falling out does not arm")
	TestLib.ok(s.update(0.75, true) and s.armed, "climbing back does")
	s.update(0.3, true)
	TestLib.ok(s.armed, "an unused smash is kept")
	s.reset()
	s.update(0.9, false)
	TestLib.ok(not s.armed and s.entries == 1, "a mode that does not allow it: entered, not armed")

func test_path() -> void:
	for t in 7:
		for rot in 4:
			var g := Rules.new()
			g.reset(Rules.BAKETRIS, 1)
			g.next_piece()
			g.grid = board(t * 4 + rot, 12, 0.7)
			var before := g.grid.duplicate()
			g.cur = t
			g.rot = rot
			g.px = 3
			g.py = 20
			var score := g.score
			var cells_cols := {}
			for k in range(0, 8, 2):
				cells_cols[g.px + Rules.CELLS[t][rot][k]] = true
			var res: Dictionary = g.smash_drop()
			var lowest := 99
			for i: int in res.cells:
				lowest = mini(lowest, i / Rules.W)
				TestLib.eq(g.grid[i], t + 1, "the piece is on its cells")
			TestLib.eq(lowest, 0, "piece %d rot %d lands on row zero" % [t, rot])
			var gone := 0
			for i in before.size():
				var col := i % Rules.W
				if res.cells.has(i):
					gone += 1 if before[i] else 0
					continue
				if not cells_cols.has(col):
					TestLib.ok(g.grid[i] == before[i], "other columns untouched")
				elif g.grid[i] != before[i]:
					gone += 1
					TestLib.eq(g.grid[i], 0, "destroyed")
				else:
					# what survives in its columns can only be under the piece's own overhang
					if g.grid[i]:
						var above := false
						for j in range(i + Rules.W, g.grid.size(), Rules.W):
							if res.cells.has(j):
								above = true
						TestLib.ok(above, "nothing left above the piece in its path")
			TestLib.eq(res.hit.size(), gone, "everything destroyed is counted")
			TestLib.eq(g.score - score, 2 * (20 - g.floor_y_of(t, rot)) + 50 * gone, "points: 50 a block, 2 a row")
			TestLib.eq(g.blocks(), before.size() - before.count(0) - gone + 4, "the rest conserved")

func test_blast() -> void:
	var b := Blast.new()
	root.add_child(b)
	await physics_frame
	for kind in [Blast.BAKETRIS, Blast.SMASH]:
		for c: Array in [[6, 0.8], [10, 0.8], [14, 0.8], [18, 0.95], [39, 1.0]]:
			for sd in 3:
				var g := board(sd, c[0], c[1])
				var want := colours(g)
				g = b.start(g, Vector2(0, 2), sd + 1, kind, Blast.T_MAX)
				TestLib.eq(colours(g), [], "everything is in the air")
				var t := 0.0
				var moved_z := 0.0
				var worst := 0.0
				while not b.done and t < 5:
					await physics_frame
					b.tick(1.0 / 120)
					t += 1.0 / 120
					for k in b.used:
						var p := b.xf(k).origin
						moved_z = maxf(moved_z, absf(p.z))
						worst = maxf(worst, maxf(absf(p.x) - 5.0, -p.y))
				var lands := b.land(g)
				TestLib.eq(colours(g), want, "count and colours conserved (%s rows, seed %d)" % [c[0], sd])
				TestLib.eq(lands.size(), want.size(), "every body landed")
				if c[0] < 39:
					TestLib.eq(holes(g), 0, "a pile, nothing floats")
					TestLib.ok(moved_z > 0.8, "it tumbled in depth (%.2f)" % moved_z)
					TestLib.ok(worst < 0.1, "inside the well all the way (%.2f)" % worst)
				var full := 0
				for r in Rules.H:
					var ok := true
					for cc in Rules.W:
						ok = ok and g[r * Rules.W + cc] != 0
					full += int(ok)
				print("blast kind %d rows %d: %d blocks, %.2f s, z %.2f, full rows after %d" % [kind, c[0], want.size(), t, moved_z, full])
				TestLib.ok(t <= Blast.T_MAX + 0.02 and t >= 0.5, "about a second (%.2f)" % t)
				b.clear()
	b.queue_free()

func test_smash_session() -> void:
	var s := session(Rules.BAKETRIS)
	var heard := []
	s.overdrive_entered.connect(func(a: bool) -> void: heard.append(["over", a]))
	s.smashed.connect(func(i: Dictionary) -> void: heard.append(["smash", i.hit.size()]))
	s.blast_started.connect(func(k: int, _c: int, _v: Vector2) -> void: heard.append(["blast", k]))
	s.game.grid = board(3, 8, 0.6)
	for r in 8:
		s.game.grid[r * Rules.W] = 0              # no full row
	var n := s.game.blocks()
	s.energy.boost(0.9)
	s.tick(8)
	TestLib.eq(heard, [["over", true]], "entering OVERDRIVE is announced, armed")
	s.press("hard")
	TestLib.ok(not s.smash.armed and s.smashes == 1, "the drop spends it")
	var hit: int = heard[1][1]
	TestLib.ok(hit > 0, "it destroyed something")
	TestLib.eq(s.game.blocks(), n - hit + 4, "the stack less the path, plus the piece")
	TestLib.ok(s.busy() and s.game.cur < 0, "the next piece waits")
	var landed := []
	s.blast_landed.connect(func(m: Array) -> void: landed.append([m.size(), s.game.blocks()]))
	var t: float = await run_until(s, func() -> bool: return not s.busy() and s.game.cur >= 0)
	TestLib.ok(t > 0.5 and t < 4.2, "then it comes back (%.2f s)" % t)
	TestLib.eq(heard[2], ["blast", Blast.SMASH], "through the blast")
	TestLib.eq(landed[0], [n - hit, n - hit + 4], "the rest of the stack flew and landed, all of it")
	s.press("hard")
	TestLib.eq(s.smashes, 1, "the next drop is an ordinary one")
	s.energy.e = 0.1
	s.tick(8)
	s.energy.e = 0.9
	s.tick(8)
	TestLib.ok(s.smash.armed, "out and back in: armed again")
	s.queue_free()

func test_baketris_mode() -> void:
	for mode in [Rules.BAKETRIS, Rules.ZEN]:
		await quad_blast(mode)
	await zen_blast_top()
	await zen_chain()
	var m := session(Rules.MARATHON)
	m.game.grid = board(4, 9, 0.5)
	for r in 4:
		for c in 10:
			m.game.grid[r * 10 + c] = 0 if c == 9 else 3
	for r in range(4, 9):
		m.game.grid[r * 10 + 9] = 0
	m.game.cur = Rules.I
	m.game.rot = 1
	m.game.px = 7
	m.game.py = 18
	m.press("hard")
	TestLib.ok(not m.busy() and m.game.lines == 4, "Marathon's 4-line clear does not blast")
	m.queue_free()

func quad_blast(mode: int) -> void:
	var s := session(mode)
	var g0 := s.game.gravity_ms()
	s.game.grid = board(4, 9, 0.5)
	for r in 4:
		for c in 10:
			s.game.grid[r * 10 + c] = 0 if c == 9 else 3
	for r in range(4, 9):
		s.game.grid[r * 10 + 9] = 0
	s.game.cur = Rules.I
	s.game.rot = 1
	s.game.px = 7
	s.game.py = 18
	var above := s.game.blocks() - 36
	var landed := []
	s.blast_landed.connect(func(m: Array) -> void: landed.append(m.size()))
	s.press("hard")
	TestLib.ok(s.busy(), "a 4-line clear: the blast is coming")
	TestLib.ok(s.game.cur >= 0, "(the next piece is dealt...)")
	var t: float = await run_until(s, func() -> bool: return s.blast.used > 0)
	TestLib.ok(t > 0.15 and s.game.cur < 0 and s.stash.size() == 4, "...and held off while it flies")
	var t2: float = await run_until(s, func() -> bool: return not s.busy())
	TestLib.ok(t2 > 0 and t2 < 3.5 and s.game.cur >= 0, "and is back after (%.2f s)" % t2)
	TestLib.eq(landed[0], above, "every block above landed")
	TestLib.ok(s.blasts <= Session.CHAIN_MAX, "chains are bounded")
	TestLib.ok(s.game.level == 1 and s.game.gravity_ms() == g0 or mode != Rules.ZEN, "ZEN: the speed is the same after it")
	s.queue_free()

## ZEN: a landing that buries the spawn is a top-out (a soft blast), not the end.
func zen_blast_top() -> void:
	var s := session(Rules.ZEN)
	var topped := [0]
	s.zen_topped.connect(func() -> void: topped[0] += 1)
	s.game.grid.fill(0)
	for r in 24:
		for c in 10:
			if c != (r % 10) and (r >= 4 or c != 9):
				s.game.grid[r * 10 + c] = 3
	for r in 4:
		for c in 9:
			s.game.grid[r * 10 + c] = 3
		s.game.grid[r * 10 + 9] = 0
	for r in range(4, 24):
		s.game.grid[r * 10 + 9] = 0
	s.game.cur = Rules.I
	s.game.rot = 1
	s.game.px = 7
	s.game.py = 26
	s.press("hard")
	TestLib.ok(s.busy(), "ZEN: a 4-line clear on a tall stack blasts")
	var t: float = await run_until(s, func() -> bool: return s.can_play(), 12.0)
	TestLib.ok(t > 0 and not s.game.over, "ZEN always comes back (%.2f s, topped %d)" % [t, topped[0]])
	s.game.grid.fill(0)                                # and straight: the stash's place is taken
	for i in range(17 * 10, 23 * 10):
		s.game.grid[i] = 2 if i % 10 else 0
	s.stash = [Rules.T, 0, 3, 20]
	s.game.cur = -1
	var before: int = topped[0]
	s._settled()
	TestLib.ok(topped[0] == before + 1 and not s.game.over and s.busy(), "ZEN: buried by the landing is a soft blast")
	t = await run_until(s, func() -> bool: return s.can_play(), 6.0)
	TestLib.ok(t > 0 and s.game.blocks() == 0, "and play goes on")
	s.queue_free()

## ZEN chains as BAKETRIS does, two blasts at most.
func zen_chain() -> void:
	for mode in [Rules.ZEN, Rules.BAKETRIS]:
		var most := 0
		for sd in 4:
			var s := session(mode)
			s.start(mode, 50 + sd)
			s.go()
			s.game.grid = board(20 + sd, 14, 0.85)
			for r in 14:
				s.game.grid[r * 10 + 9] = 0
				if r < 4:
					for c in 9:
						s.game.grid[r * 10 + c] = 1
			s.game.cur = Rules.I
			s.game.rot = 1
			s.game.px = 7
			s.game.py = 20
			s.press("hard")
			await run_until(s, func() -> bool: return not s.busy(), 8.0)
			TestLib.ok(s.blasts >= 1 and s.blasts <= Session.CHAIN_MAX, "chains bounded (%d)" % s.blasts)
			most = maxi(most, s.blasts)
			s.queue_free()
		TestLib.eq(most, Session.CHAIN_MAX, "%s chains" % Rules.MODE_NAMES[mode])

func test_zen() -> void:
	var s := session(Rules.ZEN)
	var g0 := s.game.gravity_ms()
	s.game.lines = 500
	s.game.grid[0] = 0
	for c in 9:
		s.game.grid[c] = 1
	s.game.cur = Rules.I
	s.game.rot = 1
	s.game.px = 7
	s.game.py = 18
	s.press("hard")
	TestLib.ok(s.game.lines == 501 and s.game.level == 1 and s.game.gravity_ms() == g0, "lines count, the speed does not change")
	TestLib.ok(not s.game.over, "no line goal")
	TestLib.ok(s.game.score > 0, "score counts")
	var score := s.game.score
	var topped := [0]
	s.zen_topped.connect(func() -> void: topped[0] += 1)
	for i in 40:                                       # drop in place until it tops out
		if topped[0]:
			break
		s.clock += 200
		s.press("hard")
		await run_until(s, func() -> bool: return s.can_play() or topped[0] > 0, 1.0)
	TestLib.eq(topped[0], 1, "topped out")
	TestLib.ok(not s.game.over, "which is not the end")
	var t: float = await run_until(s, func() -> bool: return s.can_play())
	TestLib.ok(t > 0.5 and t < 2.5, "play goes on (%.2f s)" % t)
	TestLib.eq(s.game.blocks(), 0, "on a cleared well")
	TestLib.ok(s.game.score >= score and s.game.lines == 501 and s.game.cur >= 0, "score and lines kept")
	for i in 30:
		s.clock += 200
		s.press("hard")
		await run_until(s, func() -> bool: return s.can_play(), 3.0)
	TestLib.ok(not s.game.over and topped[0] >= 2, "again and again")
	TestLib.eq(s.game.time_ms < Rules.ULTRA_MS, true, "no timer ends it")
	s.queue_free()

func test_allowed() -> void:
	for mode in 5:
		for all in [false, true]:
			var s := session(mode)
			s.settings.smash_all = all
			s.energy.boost(0.9)
			s.tick(8)
			var want: bool = all or mode >= Rules.BAKETRIS
			TestLib.eq(s.smash.armed, want, "%s, setting %s" % [Rules.MODE_NAMES[mode], all])
			s.settings.energy = false
			s.press("hard")
			TestLib.eq(s.smashes, 0, "ENERGY off: never")
			s.free()
	# Sprint with the smash on: a landing that makes the 40 lines wins
	var s := session(Rules.SPRINT)
	s.settings.smash_all = true
	s.game.lines = 39
	for c in 10:
		s.game.grid[c] = 0 if c in [3, 4, 5, 6] else 2
		s.game.grid[10 + c] = 2 if c < 3 else 0
	var ends := []
	s.ended.connect(func(w: bool) -> void: ends.append(w))
	s.energy.boost(0.9)
	s.tick(8)
	var t0 := s.game.time_ms
	s.game.cur = Rules.I
	s.game.rot = 0
	s.game.px = 3
	s.game.py = 20
	s.press("hard")
	await run_until(s, func() -> bool: return not s.busy() or ends.size() > 0, 4.0)
	TestLib.ok(s.game.time_ms - t0 > 400, "the clock runs through the blast")
	if s.game.lines >= 40:
		TestLib.eq(ends, [true], "and a landing can win it")
	s.queue_free()

func test_settings() -> void:
	var a := Settings.new()
	a.path = "user://test_settings.json"
	a.das = 90
	a.theme = 3
	a.theme_cycle = 2
	a.theme_shuffle = true
	a.theme_at = 11
	a.smash_all = true
	TestLib.ok(a.take(Rules.SPRINT, 0, 61000, true) and not a.take(Rules.SPRINT, 0, 62000, true), "Sprint best: the shorter")
	TestLib.ok(not a.take(Rules.SPRINT, 0, 100, false), "only a finished Sprint")
	TestLib.ok(a.take(Rules.ZEN, 900, 0, false) and not a.take(Rules.ZEN, 800, 0, false), "score best")
	a.save()
	var b := Settings.new()
	b.path = a.path
	b.load_file()
	TestLib.ok(b.das == 90 and b.theme == 3 and b.theme_cycle == 2 and b.theme_shuffle and b.theme_at == 11 and b.smash_all and b.bests[1] == 61000 and b.bests[4] == 900, "saved and read back")
	var f := FileAccess.open(a.path, FileAccess.WRITE)
	f.store_string('{"das": 99999, "theme": "x", "bests": [1, "y"], "ghost": 3}')
	f.close()
	var c := Settings.new()
	c.path = a.path
	c.load_file()
	TestLib.ok(c.das == 300 and c.theme == 0 and c.ghost and c.bests[0] == 1, "a bad file is held to the ranges")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(a.path))

func test_cycle() -> void:
	var c := ThemeCycle.new(13)
	TestLib.eq(c.start(ThemeCycle.OFF, 4, 9, false), 4, "OFF: the picked theme")
	TestLib.eq(c.start(ThemeCycle.OFF, 4, 9, true), 4, "OFF: whatever the order")
	var seq := []
	var t := 11
	for k in 5:
		t = c.start(ThemeCycle.EACH_GAME, 4, t, false)
		seq.append(t)
	TestLib.eq(seq, [12, 0, 1, 2, 3], "EACH GAME: the next one every game, round the end")
	TestLib.eq(c.start(ThemeCycle.EVERY_10, 4, 7, false), 7, "EVERY 10 LINES: a game starts in the one that is on")
	var hits := []
	for n in [0, 4, 9, 10, 11, 14, 19, 20, 39, 41, 41, 100]:
		if c.lines(ThemeCycle.EVERY_10, n):
			hits.append(n)
	TestLib.eq(hits, [10, 20, 39, 41, 100], "once for each ten lines passed, and once when a blast passes several")
	c.start(ThemeCycle.EVERY_10, 0, 0, false)
	TestLib.ok(not c.lines(ThemeCycle.EVERY_10, 9) and c.lines(ThemeCycle.EVERY_10, 10), "a new game counts from nothing")
	c.start(ThemeCycle.EACH_GAME, 0, 0, false)
	TestLib.ok(not c.lines(ThemeCycle.EACH_GAME, 10) and not c.lines(ThemeCycle.OFF, 20), "the others do not change in play")
	for sd in 20:
		c = ThemeCycle.new(13)
		c.rng.seed = sd
		t = 5
		var first := {}
		for k in 120:
			var was := t
			t = c.next(t, true)
			TestLib.ok(t != was and t >= 0 and t < 13, "SHUFFLE: never the same twice running")
			if k < 12:
				first[t] = true
		TestLib.eq(first.size(), 12, "SHUFFLE: all the others before any again")
	var one := ThemeCycle.new(1)
	TestLib.eq(one.next(0, true), 0, "one theme: that one")
