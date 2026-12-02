extends SceneTree
## The table: blasts across wells, headless. Count and colours kept across the table, every
## block in a cell of a well, time out of play bounded, blocks sent over the walls, the chain cap.
##   godot --headless --path . -s tests/test_table.gd

var rng := RandomNumberGenerator.new()


func layout(n: int) -> Array:
	var per := n if n <= 4 else ceili(n / 2.0)
	var out := []
	for i in n:
		out.append([i % per, i / per])
	return out


func make(n: int, reach := Table.NEIGHBOURS, kind := Table.VERSUS) -> Table:
	var t := Table.new()
	t.reach = reach
	t.kind = kind
	root.add_child(t)
	var ss: Array[Seat] = []
	var st := Settings.new()
	for i in n:
		ss.append(Seat.new(st))
	t.seat(ss, layout(n), 16.0)
	t.start_round(Rules.BAKETRIS, 7)
	for s in ss:
		s.go()
	return t


func fill(s: Seat, rows: int, gaps := 1) -> void:
	s.game.grid.fill(0)
	for r in rows:
		var holes := []
		for k in gaps:
			holes.append(rng.randi() % 10)
		for c in 10:
			if not holes.has(c) and (r < rows - 2 or rng.randf() < 0.7):
				s.game.grid[r * 10 + c] = 1 + rng.randi() % 7


func colours(t: Table) -> Array:
	var c := [0, 0, 0, 0, 0, 0, 0, 0]
	for s in t.seats:
		for v in s.game.grid:
			c[v] += 1
	for k in t.blast.used:
		if t.blast.state[k] == TableBlast.FLY:
			c[t.blast.colors[k]] += 1
	c[0] = 0
	return c


## Runs the table until nothing is in the air, counting the rows that go (and their colours).
func settle(t: Table, rows_gone: Array, limit := 1400) -> int:
	var f := 0
	while f < limit:
		for s in t.seats:
			s.tick(1000.0 / Engine.physics_ticks_per_second)
		await physics_frame
		f += 1
		if t.blast.done and t.queue.is_empty() and t.seats.all(func(s: Seat) -> bool: return not s.busy()):
			break
	return f


func _initialize() -> void:
	rng.seed = 11
	if OS.get_environment("HZ") != "":                 # (a table of five or more runs its physics at 60)
		Engine.physics_ticks_per_second = int(OS.get_environment("HZ"))
	for n in [2, 3, 4, 5, 6, 8]:
		for reach in [Table.NEIGHBOURS, Table.EVERYONE, Table.OFF]:
			var t := make(n, reach)
			var rows_gone := []
			var gone_cols := [0, 0, 0, 0, 0, 0, 0, 0]
			for s in t.seats:
				fill(s, 4 + rng.randi() % 9)
				s.landing_row.connect(func(i: Dictionary) -> void:
					rows_gone.append(i)
					for v: int in i.colors:
						gone_cols[v] += 1)
			var before := colours(t)
			var hit_before := []
			for s in t.seats:
				hit_before.append(s.game.blocks())
			var o: Seat = t.seats[rng.randi() % n]
			var sent_n := [0]
			t.blasted.connect(func(_o: Seat, _k: int, hits: Array, sent: Dictionary, _c: int) -> void:
				for v: int in sent.values():
					sent_n[0] += v)
			var held_at_start := []
			o.hold_piece()
			o.chain = 1
			t.blast_from(o, Blast.BAKETRIS, Vector2(0, 3), PackedInt32Array(), 1)
			await physics_frame
			await physics_frame
			for s in t.seats:
				held_at_start.append(s.waiting)
			var f := await settle(t, rows_gone)
			var after := colours(t)
			for c in 8:
				after[c] += gone_cols[c] - t.blast.rethrown[c]        # (a landing's four rows are thrown at the neighbours)
			TestLib.eq(after, before, "%d players, reach %d: every colour kept across the table (the rows that went counted)" % [n, reach])
			var hz := float(Engine.physics_ticks_per_second)
			TestLib.ok(f < hz * Table.CHAIN_MAX * 2.6, "%d players, reach %d: down and done, chain and all, in %.1f s" % [n, reach, f / hz])
			TestLib.ok(t.longest_hold < TableBlast.T_MAX + 0.7, "%d players: one throw holds play up %.2f s at most" % [n, t.longest_hold])
			TestLib.ok(t.blast.flying == 0 and t.blast.done, "nothing in the air")
			for s in t.seats:
				for r in Rules.H:
					TestLib.ok(not s.game.row_full(r), "no full row left")
				TestLib.ok(not s.waiting and (s.game.cur >= 0 or s.game.over), "P%d has a piece again" % (s.index + 1))
			var hit := 0
			for s in t.seats:
				if held_at_start[s.index] and s != o:
					hit += 1
					TestLib.ok(reach != Table.OFF, "nobody else is hit with the blast's reach OFF")
					TestLib.ok(reach == Table.EVERYONE or t.distance(o, s) <= 2, "only the wells near it are hit")
			if reach == Table.NEIGHBOURS:
				var near := t.seats.filter(func(s: Seat) -> bool: return s != o and t.distance(o, s) <= 2).size()
				TestLib.eq(hit, near, "%d players: the wells within two are hit" % n)
			if reach == Table.EVERYONE:
				TestLib.eq(hit, n - 1, "%d players: EVERYONE: all are hit" % n)
			if reach != Table.OFF and n >= 2:
				var row_mates := t.seats.filter(func(s: Seat) -> bool: return s != o and t.distance(o, s) == 1 and t.layout[s.index][1] == t.layout[o.index][1])
				if not row_mates.is_empty() and hit_before[o.index] >= 10:
					TestLib.ok(sent_n[0] > 0, "%d players: blocks sent over the walls (%d)" % [n, sent_n[0]])
			print("%d players, reach %d: %.1f s, %d sent, %d rows went, longest hold %.2f s" % [n, reach, f / float(Engine.physics_ticks_per_second), sent_n[0], rows_gone.size(), t.longest_hold])
			t.queue_free()
			await process_frame
	# chains: dense wells, so landings fill rows; however it goes, never past the cap
	var most := 0
	var eps := 0
	for trial in 12:
		var t := make(4)
		var rows_gone := []
		for s in t.seats:
			fill(s, 14, 1)
		var top := [0]
		t.blasted.connect(func(_o: Seat, _k: int, _h: Array, _s: Dictionary, c: int) -> void:
			top[0] = maxi(top[0], c))
		var o: Seat = t.seats[trial % 4]
		o.hold_piece()
		o.chain = 1
		t.blast_from(o, Blast.BAKETRIS, Vector2(0, 3), PackedInt32Array(), 1)
		var before := t.episodes
		var f := await settle(t, rows_gone, 4000)
		most = maxi(most, top[0])
		eps = maxi(eps, t.episodes - before)
		TestLib.ok(top[0] <= Table.CHAIN_MAX, "chain at most %d (%d)" % [Table.CHAIN_MAX, top[0]])
		var hz := float(Engine.physics_ticks_per_second)
		TestLib.ok(f < hz * Table.CHAIN_MAX * 2.6, "a whole chain over in bounded time (%.1f s)" % (f / hz))
		TestLib.ok(t.longest_hold < TableBlast.T_MAX + 1.0, "each throw holds play up %.2f s at most" % t.longest_hold)
		t.queue_free()
		await process_frame
	print("dense wells: longest chain %d, most throws %d" % [most, eps])
	quit(TestLib.done("table"))
