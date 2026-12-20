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
	await test_cascade()
	await test_smash_session()
	await test_baketris_mode()
	await test_zen()
	await test_allowed()
	test_settings()
	test_cycle()
	quit(TestLib.done("modes"))

## Plays the meter alone: a piece every 1/rate s; answers the time it fills at (-1 never) and
## the range it keeps to over the second half.
func drops(rate: float, hard: bool, lines_a_piece := 0.0, secs := 150.0) -> Dictionary:
	var e := Energy.new()
	var next := 0.0
	var lines := 0.0
	var lo := 9.0
	var hi := -1.0
	for f in int(secs * 60):
		var t := f / 60.0
		if t >= next - 1e-6:
			next += 1.0 / rate
			e.piece(hard)
			lines += lines_a_piece
			while lines >= 1.0:
				lines -= 1.0
				e.clear(1, 0, false, 0, false)
		if e.full:
			return {"fills": t, "lo": lo, "hi": hi}
		e.update(1000.0 / 60)
		if t > secs / 2:
			lo = minf(lo, e.e)
			hi = maxf(hi, e.e)
	return {"fills": -1.0, "lo": lo, "hi": hi}

func test_energy() -> void:
	for lines: float in [0.0, 0.35]:                # bare drops, and with the clears ordinary play brings
		var one := drops(1.0, true, lines)
		TestLib.ok(one.fills >= 25.0 and one.fills <= 35.0, "1 a second fills it in 25-35 s (%.1f, %.2f lines a piece)" % [one.fills, lines])
		var brisk := drops(1.5, true, lines)
		TestLib.ok(brisk.fills >= 12.0 and brisk.fills <= 18.0, "1.5 a second in 12-18 s (%.1f)" % brisk.fills)
		var slow := drops(0.5, true, lines, 400.0)
		TestLib.ok(slow.fills < 0, "0.5 a second never fills it")
		TestLib.ok(slow.hi > 0.22 and slow.hi < 0.55, "and settles round CHARGED (%.2f-%.2f)" % [slow.lo, slow.hi])
		print("energy: 1/s fills in %.1f s, 1.5/s in %.1f s, 0.5/s keeps to %.2f-%.2f (%.2f lines a piece)" % [one.fills, brisk.fills, slow.lo, slow.hi, lines])
	TestLib.ok(drops(1.0, true).fills < drops(1.0, false).fills, "forced drops are worth more than pieces that lock")
	var a := Energy.new()
	var b := Energy.new()
	a.piece(true)
	b.piece(false)
	TestLib.ok(a.e > b.e and a.e < b.e * 1.5, "a little more")
	# gains shrink toward the top
	a.reset()
	a.gain(0.1)
	var low := a.e
	a.e = 0.9
	a.gain(0.1)
	TestLib.ok(a.e - 0.9 < low * 0.55 and a.e < 1.0, "a gain near the top is under half of one at the bottom")
	# the hold, then the drain, slow at first
	a.reset()
	a.e = 0.8
	a.gain(0.001)
	var at := a.e
	for f in int(60 * (Energy.HOLD - 0.05)):
		a.update(1000.0 / 60)
	TestLib.eq(a.e, at, "nothing drains during the hold")
	for f in 30:
		a.update(1000.0 / 60)
	var first := at - a.e
	TestLib.ok(first > 0.0 and first < 0.05, "then it starts, slowly (%.3f)" % first)
	var mid := a.e
	for f in 60 * 2:
		a.update(1000.0 / 60)
	TestLib.ok(mid - a.e > first * 4, "and quickens")
	a.gain(0.001)
	at = a.e
	for f in 60:
		a.update(1000.0 / 60)
	TestLib.eq(a.e, at, "any gain holds it again")
	for f in 60 * 12:
		a.update(1000.0 / 60)
	TestLib.eq(a.e, 0.0, "left alone it empties")
	# clears lift it at once, by their kind
	var was := 0.0
	for c: Array in [[1, 0, false, 0, false], [2, 0, false, 0, false], [3, 0, false, 0, false], [4, 0, false, 0, false], [4, 0, true, 0, false], [4, 0, true, 3, false], [4, 0, true, 3, true]]:
		a.reset()
		a.clear(c[0], c[1], c[2], c[3], c[4])
		TestLib.ok(a.e > was, "clear %s lifts it more than the one before" % [c])
		was = a.e
	# full latches
	a.reset()
	a.e = 0.99
	a.gain(0.2)
	TestLib.ok(a.full and a.e == 1.0 and a.step() == 3, "full is OVERDRIVE")
	for f in 60 * 60:
		a.update(1000.0 / 60)
	TestLib.ok(a.full and a.e == 1.0, "and stays full a minute later")
	a.piece(false)
	TestLib.ok(a.full, "a piece that locks on its own does not let it go")
	a.spend()
	TestLib.ok(a.e == 0.0 and not a.full and a.step() == 0, "the smash spends it all")
	# let go without a smash: the hold, the drain, and no way back until it has drained some
	a.e = 1.0
	a.full = true
	a.release()
	TestLib.ok(not a.full and a.e == 1.0 and a.step() == 2, "let go: SURGING, from the top")
	for f in 60:
		a.update(1000.0 / 60)
	TestLib.eq(a.e, 1.0, "after the hold")
	var n := 0
	while a.released and n < 60 * 20:
		n += 1
		if n % 20 == 0:
			a.piece(true)
		a.update(1000.0 / 60)
	TestLib.ok(a.e < Energy.RELEASED_UNDER and a.e > 0.7 and n < 60 * 6, "it drains whatever is dropped meanwhile (%.1f s)" % (n / 60.0))
	a.piece(true)
	TestLib.ok(a.e > 0.7, "then takes gains again")
	for st: Array in [[0.0, 0], [0.24, 0], [0.25, 1], [0.54, 1], [0.55, 2], [0.999, 2]]:
		a.reset()
		a.e = st[0]
		TestLib.eq(a.step(), st[1], "step at %s" % st[0])
	a.reset()
	a.e = 0.5
	for f in 60 * 20:
		a.update(1000.0 / 60, true)
	TestLib.eq(a.e, 0.5, "no time passes while a blast holds the piece off")

func test_arming() -> void:
	var s := Smash.new()
	TestLib.ok(not s.update(false, true) and not s.armed, "not armed below full")
	TestLib.ok(s.update(true, true) and s.armed, "full arms it")
	TestLib.ok(not s.update(true, true) and s.armed, "staying full is not another entry")
	TestLib.ok(s.consume() and not s.armed, "one smash")
	TestLib.ok(not s.consume(), "and only one")
	s.update(false, true)
	TestLib.ok(not s.armed, "spent: not armed")
	TestLib.ok(s.update(true, true) and s.armed, "full again: armed again")
	s.reset()
	s.update(true, false)
	TestLib.ok(not s.armed and s.entries == 1, "a mode that does not allow it: entered, not armed")
	s.update(true, true)
	TestLib.ok(s.armed, "the setting switched on while it is full arms it")

func fill_meter(s: Session) -> void:
	s.energy.reset()
	s.energy.e = 0.99
	s.energy.gain(0.5)
	s.tick(8)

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
	var g := Rules.new()
	for kind in [Blast.BAKETRIS, Blast.SMASH]:
		for c: Array in [[6, 0.8, 1], [10, 0.8, 1], [14, 0.8, 2], [18, 0.95, 5], [39, 1.0, 1]]:
			for sd in 3:
				g.reset(Rules.BAKETRIS, 1)
				g.grid = board(sd, c[0], c[1])
				var want := colours(g.grid)
				var t_max := Blast.T_MAX if c[2] == 1 else Blast.T_CASCADE
				b.start(g, Vector2(0, 2), sd + 1, kind, t_max, PackedInt32Array(), 1.0 + 0.16 * (c[2] - 1), 0 if c[2] < 2 else c[2])
				TestLib.eq(g.blocks(), 0, "everything is in the air")
				var t := 0.0
				var z := 0.0
				var worst := 0.0
				var gone := []
				var in_air := 0
				var glass := [0]
				var hit_cb := func(_p: Vector3) -> void: glass[0] += 1
				b.glass_hit.connect(hit_cb)
				var cb := func(r: int) -> void:
					gone.append_array(Array(g.grid.slice(r * 10, r * 10 + 10)))
					TestLib.ok(g.row_full(r), "only full rows go")
					g.landing_row(r, 1)
				while not b.done and t < 6:
					await physics_frame
					var before := gone.size()
					b.tick(1.0 / 120, cb)
					t += 1.0 / 120
					if gone.size() > before and b.flying > 0:
						in_air += 1
					TestLib.ok(gone.size() - before <= 10, "one row at a time")
					# every step: on the grid, in the air, at the glass, or cleared
					var now := g.blocks() + b.flying + b.out.size() + gone.size()
					if now != want.size():
						TestLib.ok(false, "conserved at every step (%d of %d)" % [now, want.size()])
						break
					for k in b.used:
						if b.state[k] == Blast.FLY:
							var p := b.xf(k).origin
							z = maxf(z, absf(p.z))
							worst = maxf(worst, maxf(absf(p.x) - 5.0, -p.y))
				var all := gone.duplicate()
				all.append_array(colours(g.grid))
				all.sort()
				TestLib.eq(all, want, "count and colours conserved, cleared and landed (%s rows, seed %d)" % [c[0], sd])
				TestLib.eq(holes(g.grid), 0, "a pile, nothing floats")
				TestLib.ok(g.lines == gone.size() / 10, "each row counted")
				if c[0] < 39:
					TestLib.ok(z > 0.8, "it tumbled in depth (%.2f)" % z)
					TestLib.ok(worst < 0.1, "inside the well all the way (%.2f)" % worst)
				TestLib.ok(t <= t_max + Blast.ROWS_LAST + 0.4 + (1.2 if c[0] == 39 else 0.0) and t >= 0.5, "bounded (%.2f)" % t)
				TestLib.eq(glass[0], 0 if c[2] < 2 else c[2], "those meant for the glass hit it")
				print("blast kind %d rows %d force %d: %d blocks, %.2f s, z %.2f, %d rows went, %d of them with blocks in the air" % [kind, c[0], c[2], want.size(), t, z, gone.size() / 10, in_air])
				b.glass_hit.disconnect(hit_cb)
				b.clear()
	b.queue_free()

## Landings that clear: what each is worth, and cascades of each length, stopped by the cap.
func test_cascade() -> void:
	var g := Rules.new()
	g.reset(Rules.BAKETRIS, 1)
	for n in [1, 2, 3, 4, 7]:
		for mult in [1, 3]:
			g.reset(Rules.BAKETRIS, 1)
			for i in n * 10:
				g.grid[i] = 2
			g.grid[n * 10 + 3] = 5
			for k in n:
				g.landing_row(0, mult)
			g.landing_done(n, mult)
			var base: int = [0, 100, 300, 500, 800][mini(n, 4)] + 400 * maxi(0, n - 4)
			TestLib.eq([g.lines, g.score, g.combo, g.blocks()], [n, base * mult, 0, 1], "%d rows at x%d score as a clear of them does" % [n, mult])
	var lens := {}
	for sd in 14:
		var s := session(Rules.BAKETRIS if sd % 2 else Rules.ZEN)
		s.start(s.game.mode, 200 + sd)
		s.go()
		var rows := 8 + sd * 2 if sd < 7 else 22 - sd
		s.game.grid = board(40 + sd, mini(rows, 19), 0.62 + 0.03 * (sd % 7))
		for r in 4:
			for c in 10:
				s.game.grid[r * 10 + c] = 0 if c == 9 else 1
		for r in range(4, 20):
			s.game.grid[r * 10 + 9] = 0
		s.game.cur = Rules.I
		s.game.rot = 1
		s.game.px = 7
		s.game.py = 21
		var ev := []
		var bl := {"n": s.game.blocks() + 4 - 40}
		s.blast_started.connect(func(_k: int, ch: int, _c: Vector2) -> void:
			ev.append(["blast", ch])
			TestLib.ok(s.game.cur < 0, "the piece is held"))
		s.landing_row.connect(func(i: Dictionary) -> void:
			bl.n -= 10
			ev.append(["row", i.n, i.chain]))
		s.blast_landed.connect(func(_c: int, r: int) -> void:
			TestLib.eq(s.game.blocks(), bl.n, "conserved through the step")
			ev.append(["landed", r]))
		s.press("hard")
		var t: float = await run_until(s, func() -> bool: return not s.busy(), 20.0)
		var chain := 0
		for k in ev.size():
			if ev[k][0] == "blast":
				chain += 1
				TestLib.eq(ev[k][1], chain, "each one more")
			if ev[k][0] == "landed" and k + 1 < ev.size():
				TestLib.ok(ev[k][1] >= 4, "only a landing that cleared four or more goes on")
		TestLib.ok(chain <= Session.CHAIN_MAX, "capped")
		if chain < Session.CHAIN_MAX:
			TestLib.ok(ev[-1][0] == "landed" and ev[-1][1] < 4, "and one that did not ends it")
		TestLib.ok(t > 0 and t < 0.4 + 2.6 * chain, "a cascade of %d is over in %.2f s" % [chain, t])
		TestLib.ok(s.chain == 0 and (s.game.over or s.game.cur >= 0 or s.game.topped), "and the piece is back")
		lens[chain] = lens.get(chain, 0) + 1
		s.queue_free()
	print("cascade lengths: ", lens)
	# cascades of every length (each landing made to have cleared four, until it is long enough)
	for want in range(1, Session.CHAIN_MAX + 2):
		var q := session(Rules.ZEN)
		q.game.grid = board(5, 9, 0.5)
		for r in 4:
			for c in 10:
				q.game.grid[r * 10 + c] = 0 if c == 9 else 3
		for r in range(4, 9):
			q.game.grid[r * 10 + 9] = 0
		q.game.cur = Rules.I
		q.game.rot = 1
		q.game.px = 7
		q.game.py = 18
		var chains := []
		var forces := []
		q.blast_started.connect(func(_k: int, ch: int, _c: Vector2) -> void:
			chains.append(ch)
			forces.append(q.blast.out.size()))
		q.blast_landed.connect(func(_c: int, _r: int) -> void:
			q.game.grid = board(chains.size(), 8, 0.55)
			for r in 8:
				q.game.grid[r * 10] = 0
			q.landing_n = 4 if chains.size() < want else 0)
		var before := q.game.score
		q.press("hard")
		var t: float = await run_until(q, func() -> bool: return not q.busy(), 25.0)
		var n := mini(want, Session.CHAIN_MAX)
		TestLib.eq(chains, range(1, n + 1), "a cascade of %d" % n)
		TestLib.eq(forces, range(1, n + 1).map(func(k: int) -> int: return 0 if k == 1 else k), "each throws more at the glass")
		TestLib.ok(t > 0 and t < 3.0 * n and q.game.cur >= 0, "over in %.1f s, and the piece is back" % t)
		TestLib.ok(q.game.score > before, "scored")
		q.queue_free()
	var s := session(Rules.BAKETRIS)
	s.chain = Session.CHAIN_MAX
	s.on_lock(5, [] as Array[int], 0, false, 0, false, true)
	TestLib.ok(s.pending.is_empty(), "the last of a full cascade sets off no more")
	s.chain = Session.CHAIN_MAX - 1
	s.on_lock(5, [] as Array[int], 0, false, 0, false, true)
	TestLib.ok(not s.pending.is_empty(), "the one before does")
	s.queue_free()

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
	fill_meter(s)
	TestLib.eq(heard, [["over", true]], "entering OVERDRIVE is announced, armed")
	s.press("hard")
	TestLib.ok(not s.smash.armed and s.smashes == 1 and s.energy.e == 0.0 and not s.energy.full, "the drop spends it, to empty")
	var hit: int = heard[1][1]
	TestLib.ok(hit > 0, "it destroyed something")
	TestLib.eq(s.game.blocks(), n - hit + 4, "the stack less the path, plus the piece")
	TestLib.ok(s.busy() and s.game.cur < 0, "the next piece waits")
	var landed := []
	var cleared := [0]
	s.landing_row.connect(func(_i: Dictionary) -> void: cleared[0] += 10)
	s.blast_landed.connect(func(m: int, _r: int) -> void: landed.append([m, s.game.blocks() + cleared[0]]))
	var t: float = await run_until(s, func() -> bool: return not s.busy() and s.game.cur >= 0)
	TestLib.ok(t > 0.5 and t < 9.0, "then it comes back (%.2f s)" % t)
	TestLib.eq(heard[2], ["blast", Blast.SMASH], "through the blast")
	TestLib.ok(s.energy.e == 0.0 and s.heat == 0, "and the meter is empty when the piece is back, whatever the landing cleared")
	TestLib.eq(landed[0], [n - hit, n - hit + 4], "the rest of the stack flew and landed, all of it")
	s.press("hard")
	TestLib.eq(s.smashes, 1, "the next drop is an ordinary one")
	fill_meter(s)
	TestLib.ok(s.smash.armed, "filled again: armed again")
	s.queue_free()

func test_baketris_mode() -> void:
	for mode in [Rules.BAKETRIS, Rules.ZEN]:
		await quad_blast(mode)
	await zen_blast_top()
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
	s.blast_landed.connect(func(m: int, _r: int) -> void: landed.append(m))
	s.press("hard")
	TestLib.ok(s.busy(), "a 4-line clear: the blast is coming")
	TestLib.ok(s.game.cur >= 0, "(the next piece is dealt...)")
	var t: float = await run_until(s, func() -> bool: return s.blast.used > 0)
	TestLib.ok(t > 0.15 and s.game.cur < 0 and s.stash.size() == 4, "...and held off while it flies")
	var t2: float = await run_until(s, func() -> bool: return not s.busy())
	TestLib.ok(t2 > 0 and t2 < 9.0 and s.game.cur >= 0, "and is back after (%.2f s)" % t2)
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
	var t: float = await run_until(s, func() -> bool: return s.can_play(), 25.0)
	TestLib.ok(t > 0 and not s.game.over, "ZEN always comes back (%.2f s, topped %d)" % [t, topped[0]])
	s.game.grid.fill(0)                                # and straight: the stash's place is taken
	for i in range(17 * 10, 23 * 10):
		s.game.grid[i] = 2 if i % 10 else 0
	s.stash = [Rules.T, 0, 3, 20]
	s.game.cur = -1
	var before: int = topped[0]
	s.landing_n = 0
	s._blast_over()
	TestLib.ok(topped[0] == before + 1 and not s.game.over and s.busy(), "ZEN: buried by the landing is a soft blast")
	t = await run_until(s, func() -> bool: return s.can_play(), 6.0)
	TestLib.ok(t > 0 and s.game.blocks() == 0, "and play goes on")
	s.queue_free()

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
			fill_meter(s)
			var want: bool = all or mode >= Rules.BAKETRIS
			TestLib.eq(s.smash.armed, want, "%s, setting %s" % [Rules.MODE_NAMES[mode], all])
			s.settings.energy = false
			s.press("hard")
			TestLib.eq(s.smashes, 0, "ENERGY off: never")
			s.settings.energy = true
			if not want:
				s.clock += 500
				fill_meter(s)
				var p := s.game.pieces
				for f in 60 * 4:
					s.tick(1000.0 / 60)
				TestLib.ok(s.energy.full, "latched while nothing is dropped")
				s.press("hard")
				TestLib.ok(s.smashes == 0 and s.game.pieces == p + 1 and not s.energy.full and s.energy.released, "a drop at full without the smash lets it go")
				s.tick(8)
				TestLib.eq(s.heat, 2, "down to SURGING")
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
	fill_meter(s)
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
	a.theme_at = 19
	a.smash_all = true
	a.cycle_from = 3
	a.favs = [1, 5]
	a.favourite(4)
	a.favourite(1)
	TestLib.ok(a.take(Rules.SPRINT, 0, 61000, true) and not a.take(Rules.SPRINT, 0, 62000, true), "Sprint best: the shorter")
	TestLib.ok(not a.take(Rules.SPRINT, 0, 100, false), "only a finished Sprint")
	TestLib.ok(a.take(Rules.ZEN, 900, 0, false) and not a.take(Rules.ZEN, 800, 0, false), "score best")
	a.save()
	var b := Settings.new()
	b.path = a.path
	b.load_file()
	TestLib.ok(b.das == 90 and b.theme == 3 and b.theme_cycle == 2 and b.theme_shuffle and b.theme_at == 19 and b.smash_all and b.cycle_from == 3 and b.favs == [4, 5] and b.bests[1] == 61000 and b.bests[4] == 900, "saved and read back")
	var fresh := Settings.new()
	TestLib.eq([fresh.theme_cycle, fresh.theme_shuffle], [ThemeCycle.EVERY_10, true], "the themes cycle every ten lines, shuffled, by default")
	for old: Array in [[4, 0, false, ThemeCycle.EVERY_10, true], [3, 1, false, ThemeCycle.EVERY_10, true], [5, 0, false, ThemeCycle.OFF, false], [5, 1, true, ThemeCycle.EACH_GAME, true]]:
		var of := FileAccess.open(a.path, FileAccess.WRITE)
		of.store_string('{"ver": %d, "theme_cycle": %d, "theme_shuffle": %s}' % [old[0], old[1], "true" if old[2] else "false"])
		of.close()
		var o := Settings.new()
		o.path = a.path
		o.load_file()
		TestLib.eq([o.theme_cycle, o.theme_shuffle], [old[3], old[4]], "a version %d file with %s: %s (1.6.1 sets the cycle once; after that it is kept)" % [old[0], old.slice(1, 3), old.slice(3)])
	for old: Array in [[2, 0], [4, Settings.CYCLE], [5, Settings.CYCLE], [6, Settings.MUSIC_OFF]]:
		var of := FileAccess.open(a.path, FileAccess.WRITE)
		of.store_string('{"song": %d}' % old[0])
		of.close()
		var o := Settings.new()
		o.path = a.path
		o.load_file()
		TestLib.eq(o.song, old[1], "a 1.1 file's song")
	for old: Array in [[11, 0], [1, 0], [2, 0], [Settings.SHUFFLE, Settings.CYCLE], [Settings.CYCLE, Settings.CYCLE], [Settings.MUSIC_OFF, Settings.MUSIC_OFF]]:
		var of := FileAccess.open(a.path, FileAccess.WRITE)
		of.store_string('{"ver": 3, "song": %d}' % old[0])
		of.close()
		var o := Settings.new()
		o.path = a.path
		o.load_file()
		TestLib.eq(o.song, old[1], "a 1.4 file's song %d: a song that has gone is KOROBEINIKI, SHUFFLE is CYCLE" % old[0])
	for k in Songs.count():                              # a 1.5 file's songs stay what they are
		var nf := FileAccess.open(a.path, FileAccess.WRITE)
		nf.store_string('{"ver": 4, "song": %d}' % k)
		nf.close()
		var o := Settings.new()
		o.path = a.path
		o.load_file()
		TestLib.eq(o.song, k, "a 1.5 file's song " + Songs.title(k))
	var f := FileAccess.open(a.path, FileAccess.WRITE)
	f.store_string('{"das": 99999, "theme": "x", "bests": [1, "y"], "ghost": 3, "favs": [2, 2, -1, "q", 9999, 7]}')
	f.close()
	var c := Settings.new()
	c.path = a.path
	c.load_file()
	TestLib.ok(c.das == 300 and c.theme == 0 and c.ghost and c.bests[0] == 1 and c.favs == [2, 7] and c.cycle_from == 0, "a bad file is held to the ranges")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(a.path))

func test_cycle() -> void:
	var c := ThemeCycle.new(Themes.COUNT)
	TestLib.eq(c.start(ThemeCycle.OFF, 4, 9, false), 4, "OFF: the picked theme")
	TestLib.eq(c.start(ThemeCycle.OFF, 4, 9, true), 4, "OFF: whatever the order")
	var seq := []
	var t := Themes.COUNT - 2
	for k in 5:
		t = c.start(ThemeCycle.EACH_GAME, 4, t, false)
		seq.append(t)
	TestLib.eq(seq, [Themes.COUNT - 1, 0, 1, 2, 3], "EACH GAME: the next one every game, round the end")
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
		c = ThemeCycle.new(Themes.COUNT)
		c.rng.seed = sd
		t = 5
		var first := {}
		for k in 160:
			var was := t
			t = c.next(t, true)
			TestLib.ok(t != was and t >= 0 and t < Themes.COUNT, "SHUFFLE: never the same twice running")
			if k < Themes.COUNT - 1:
				first[t] = true
		TestLib.eq(first.size(), Themes.COUNT - 1, "SHUFFLE: all the others before any again")
	c = ThemeCycle.new(Themes.COUNT)
	c.use([3, 8, 12])
	seq = []
	t = 5
	for k in 5:
		t = c.next(t, false)
		seq.append(t)
	TestLib.eq(seq, [8, 12, 3, 8, 12], "a pool in order, from outside it too")
	for k in 60:
		var was2 := t
		t = c.next(t, true)
		TestLib.ok(t != was2 and t in [3, 8, 12], "a pool, shuffled")
	c.use([6])
	TestLib.eq([c.next(2, true), c.next(6, false), c.start(ThemeCycle.EACH_GAME, 4, 2, true, true)], [6, 6, 4], "a pool of one; picked by hand first")
	var one := ThemeCycle.new(1)
	TestLib.eq(one.next(0, true), 0, "one theme: that one")
