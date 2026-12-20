extends SceneTree
## Holding banks the OVERDRIVE (Session.hold): HOLD at a full meter puts its charge into the hold slot
## with the piece and empties the meter; that piece swapped back into play is armed, and its hard drop
## is the smash, the meter not touched. Every rule of it, then a table's seats, the CPUs, and the game
## itself (the keyboard's and a pad's HOLD, a theme change, the hum and the slot's arcs).
##   godot --headless --path . -s tests/test_bank.gd

func session(mode := Rules.BAKETRIS, s_: Settings = null) -> Session:
	var s := Session.new(s_ if s_ else Settings.new())
	s.settings.path = "user://test_bank.json"
	root.add_child(s)
	s.start(mode, 5)
	s.go()
	return s


func fill_meter(s: Session) -> void:
	s.energy.reset()
	s.energy.e = 0.99
	s.energy.gain(0.5)
	s.tick(8)


## A stack with no full row (the blast has something to throw), the right-hand column open.
func stack(s: Session, rows := 6) -> void:
	s.game.grid.fill(0)
	for r in rows:
		for c in Rules.W - 1:
			if (r * 7 + c * 3) % 5:
				s.game.grid[r * Rules.W + c] = 1 + (r + c) % 7


func run_until(s: Session, cond: Callable, max_s := 8.0) -> float:
	var t := 0.0
	while t < max_s:
		await physics_frame
		s.tick(1000.0 / 120)
		t += 1.0 / 120
		if cond.call():
			return t
	return -1.0


## The next piece in play, after a drop (and its blast, if it set one off).
func next(s: Session) -> void:
	await physics_frame
	await run_until(s, func() -> bool: return s.can_play() and s.clock - s.last_drop > Session.DROP_GAP)


## The piece in play locks on its own (a soft drop held): the next one is in play.
func lock_alone(s: Session) -> void:
	var n := s.game.pieces
	s.press("soft")
	await run_until(s, func() -> bool: return s.game.pieces > n and s.can_play())
	s.release("soft")


func _initialize() -> void:
	await bank_and_back()
	await armed_from_bank()
	await held_again()
	await two_charges()
	await survives()
	await not_where_off()
	await seats()
	await cpus()
	await in_game()
	quit(TestLib.done("bank"))


func bank_and_back() -> void:
	var s := session()
	stack(s)
	var heard := []
	s.overdrive_entered.connect(func(_a: bool) -> void: heard.append("overdrive"))
	s.charge_moved.connect(func(i: int, o: bool) -> void: heard.append(["moved", i, o]))
	fill_meter(s)
	TestLib.ok(s.armed() and s.energy.full, "a full meter: armed")
	var t := s.game.cur
	s.press("hold")
	TestLib.eq([s.game.hold, s.bank, s.live], [t, true, false], "HOLD at a full meter: the piece goes into the slot, charged")
	TestLib.ok(s.energy.e == 0.0 and not s.energy.full and not s.armed(), "the meter is empty: nothing armed in play")
	TestLib.eq(s.banks, 1, "one charge banked")
	TestLib.eq(heard, ["overdrive", ["moved", Session.BANK_METER, false]], "the call came when it filled, not again; the bank told")
	s.tick(8)
	TestLib.eq(s.heat, 0, "the meter's step falls to nothing")
	var e0 := s.energy.e
	s.energy.gain(0.1)
	TestLib.ok(s.energy.e > e0, "and it charges again from nothing")
	var cur := s.game.cur
	s.press("hold")
	TestLib.eq([s.game.cur, s.bank], [cur, true], "one hold a piece, as ever: a second does nothing")
	s.press("hard")
	TestLib.eq(s.smashes, 0, "the uncharged piece drops as any piece")
	await next(s)
	TestLib.ok(s.bank and not s.live, "the charge stays in the slot")
	var held := s.game.hold
	s.press("hold")
	TestLib.eq([s.game.cur, s.live, s.bank], [held, true, false], "swapped back into play: it comes out armed")
	TestLib.eq(heard[-1], ["moved", Session.BANK_NONE, true], "the way out told (an uncharged piece went in)")
	TestLib.ok(s.armed() and not s.energy.full, "armed in play, the meter is not full")
	TestLib.eq(heard.count("overdrive"), 1, "no OVERDRIVE call on the swap")
	s.queue_free()


func armed_from_bank() -> void:
	var s := session()
	stack(s)
	fill_meter(s)
	s.press("hold")
	s.press("hard")
	await next(s)
	s.energy.e = 0.4
	s.energy.idle = 0.0
	s.press("hold")
	TestLib.ok(s.live, "the charged one in play")
	var smashed := []
	s.smashed.connect(func(i: Dictionary) -> void: smashed.append(i.hit.size()))
	var blocks := s.game.blocks()
	s.press("hard")
	TestLib.eq([s.smashes, s.live, s.bank], [1, false, false], "its hard drop is the smash, and spends the charge")
	TestLib.ok(smashed.size() == 1 and smashed[0] > 0, "it went through the stack (%s)" % [smashed])
	TestLib.eq(s.game.blocks(), blocks - smashed[0] + 4, "the stack less the path, plus the piece")
	TestLib.ok(is_equal_approx(s.energy.e, 0.4), "the meter is not touched by the smash (%.3f)" % s.energy.e)
	await next(s)
	TestLib.ok(is_equal_approx(s.energy.e, 0.4), "nor by its blast and landing (%.3f)" % s.energy.e)
	s.press("hard")
	TestLib.eq(s.smashes, 1, "the next drop is an ordinary one")
	s.queue_free()


func held_again() -> void:
	var s := session()
	stack(s, 3)
	fill_meter(s)
	s.press("hold")
	s.press("hard")
	await next(s)
	s.press("hold")
	TestLib.ok(s.live, "armed from the bank")
	# it locks on its own (a soft drop, no hard drop): the charge stays in play, on the next piece
	await lock_alone(s)
	TestLib.ok(s.live and s.armed() and s.smashes == 0, "a charge in play outlives a piece that locks on its own")
	var heard := []
	s.charge_moved.connect(func(i: int, o: bool) -> void: heard.append([i, o]))
	s.press("hold")
	TestLib.ok(s.bank and not s.live and not s.armed(), "held: the charge goes back into the slot with it")
	TestLib.eq(heard, [[Session.BANK_BACK, false]], "told as its own charge going back")
	TestLib.eq(s.banks, 1, "(not a new bank)")
	s.queue_free()


func two_charges() -> void:
	var s := session()
	stack(s)
	fill_meter(s)
	s.press("hold")
	s.press("hard")
	await next(s)
	s.press("hold")                              # out, armed
	fill_meter(s)                                # and the meter full again: a second charge
	TestLib.ok(s.live and s.energy.full, "two smashes lined up: the one in play and the meter's")
	s.press("hard")
	TestLib.eq(s.smashes, 1, "one drop, one smash")
	TestLib.ok(not s.live and s.energy.full, "the one in play went first; the meter is still full")
	await next(s)
	TestLib.ok(s.armed() and s.energy.full, "the next piece is armed by the meter")
	s.press("hard")
	TestLib.ok(s.smashes == 2 and not s.energy.full and s.energy.e == 0.0, "and its drop is the meter's smash")
	s.queue_free()
	# a full meter and a charged slot: the swap banks the meter's charge and brings the other out
	s = session()
	stack(s, 3)
	fill_meter(s)
	s.press("hold")
	s.press("hard")
	await next(s)
	fill_meter(s)
	s.press("hold")
	TestLib.ok(s.bank and s.live and not s.energy.full and s.banks == 2, "a full meter as the charged one comes out: both kept")
	s.queue_free()


func survives() -> void:
	var s := session()
	stack(s, 3)
	fill_meter(s)
	s.press("hold")
	# a 4-line clear: four full rows but for the right-hand column, an I dropped in it
	s.game.grid.fill(0)
	for r in 4:
		for c in Rules.W - 1:
			s.game.grid[r * Rules.W + c] = 1 + c % 7
	s.game.cur = Rules.I
	s.game.rot = 1
	s.game.px = Rules.W - 3
	while not s.game.fits(s.game.cur, s.game.rot, s.game.px, s.game.py):
		s.game.px -= 1
	var x := s.game.px
	while s.game.fits(s.game.cur, s.game.rot, x + 1, s.game.py):
		x += 1
	s.game.px = x
	var blasts := s.blasts
	s.press("hard")
	await run_until(s, func() -> bool: return s.blasts > blasts and not s.busy() and s.can_play())
	TestLib.ok(s.blasts > blasts, "a BAKETRIS blast went off")
	TestLib.ok(s.bank, "the banked charge outlives line clears and the blast")
	s.game.over = true
	s.on_end(false)
	TestLib.ok(not s.bank and not s.live, "lost when the game ends")
	s.start(Rules.BAKETRIS, 9)
	TestLib.ok(not s.bank and not s.live and s.banks == 0, "a new game starts with none")
	s.queue_free()
	var z := session(Rules.ZEN)
	stack(z, 3)
	fill_meter(z)
	z.press("hold")
	TestLib.ok(z.bank, "ZEN banks too (its smash is on)")
	z.queue_free()


func not_where_off() -> void:
	var s := session(Rules.MARATHON)
	stack(s, 3)
	fill_meter(s)
	TestLib.ok(s.energy.full and not s.smash_allowed(), "MARATHON: the meter fills, no smash (the setting off)")
	s.press("hold")
	TestLib.ok(not s.bank and s.energy.full and s.game.hold >= 0, "holding a full meter there is an ordinary hold")
	s.queue_free()
	var st := Settings.new()
	st.smash_all = true
	s = session(Rules.MARATHON, st)
	stack(s, 3)
	fill_meter(s)
	s.press("hold")
	TestLib.ok(s.bank and not s.energy.full, "with the smash on in every mode, it banks there too")
	s.queue_free()
	st = Settings.new()
	st.energy = false
	s = session(Rules.BAKETRIS, st)
	stack(s, 3)
	s.energy.e = 1.0
	s.energy.full = true
	s.press("hold")
	TestLib.ok(not s.bank, "no energy (the setting): nothing to bank")
	s.queue_free()


## Each seat's hold slot its own; a seat's banked smash through the table's blast.
func seats() -> void:
	var t := Table.new()
	root.add_child(t)
	var ss: Array[Seat] = []
	var st := Settings.new()
	for i in 3:
		ss.append(Seat.new(st))
	t.seat(ss, [[0, 0], [1, 0], [2, 0]], 16.0)
	t.start_round(Rules.BAKETRIS, 7)
	for s in ss:
		s.go()
		stack(s, 5)
	fill_meter(ss[1])
	ss[1].press("hold")
	ss[0].press("hold")
	TestLib.eq([ss[0].bank, ss[1].bank, ss[2].bank], [false, true, false], "seat 2 banked; seat 1's hold an ordinary one")
	ss[1].press("hard")
	for f in 600:
		await physics_frame
		for s in ss:
			s.tick(1000.0 / 120)
		if ss[1].can_play() and ss[1].game.pieces > 1:
			break
	ss[1].press("hold")
	TestLib.ok(ss[1].live and ss[1].armed(), "seat 2's charged piece out, armed")
	ss[1].press("hard")
	TestLib.eq(ss[1].smashes, 1, "its drop is the smash")
	var f := 0
	while f < 1500 and (not t.blast.done or ss[1].busy()):
		await physics_frame
		for s in ss:
			s.tick(1000.0 / 120)
		f += 1
	TestLib.ok(f < 1500, "the table's blast went and landed (%d frames)" % f)
	TestLib.ok(not ss[1].live and not ss[1].bank, "spent")
	t.queue_free()


## A CPU that holds at a full meter banks it (HARD and BRUTAL hold for the I: with four lines ready, the
## held I comes out for them), and HARD and BRUTAL bring the charge out when the stack wants a smash.
func cpus() -> void:
	for lv in [Cpu.EASY, Cpu.NORMAL, Cpu.HARD, Cpu.BRUTAL]:
		var s := session()
		var c := Cpu.new(lv, 3)
		s.game.grid.fill(0)
		for r in 3:                                       # three rows ready for an I
			for col in Rules.W - 1:
				s.game.grid[r * Rules.W + col] = 1 + col % 7
		s.game.hold = Rules.I                             # the I held for it
		if s.game.cur == Rules.I:
			s.game.cur = Rules.T
		fill_meter(s)
		var banked := false
		for k in 400:
			c.tick(s, 1000.0 / 60)
			s.tick(1000.0 / 60)
			s.energy.idle = 0.0
			if s.bank:
				banked = true
				break
		TestLib.eq(banked, lv >= Cpu.HARD, "%s banks a full meter by holding for the I, four lines ready" % Cpu.NAMES[lv])
		if not banked:
			s.queue_free()
			continue
		TestLib.eq(s.smashes, 0, "%s: no smash spent on that stack" % Cpu.NAMES[lv])
		TestLib.eq(s.game.cur, Rules.I, "%s: the I out for the clear" % Cpu.NAMES[lv])
		# now a high, holed stack: it wants the smash
		s.game.grid.fill(0)
		for r in 11:
			for col in Rules.W:
				if col != (r * 3) % Rules.W:
					s.game.grid[r * Rules.W + col] = 1 + col % 7
		var used := false
		for k in 1200:
			c.tick(s, 1000.0 / 60)
			await physics_frame
			s.tick(1000.0 / 60)
			if s.smashes > 0:
				used = true
				break
		TestLib.ok(used and not s.bank, "%s brings the charged piece out and smashes with it" % Cpu.NAMES[lv])
		s.queue_free()


## The game: the keyboard's HOLD and a pad's banks it; a theme change keeps it; the slot crackles.
func in_game() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	main.settings.path = "user://test_bank.json"
	main.settings.song = Settings.MUSIC_OFF
	main.start_game(Rules.BAKETRIS)
	main.ready_t = 0
	main.view.menu_k = 0.0
	main.view.menu_to = 0.0
	for k in 6:
		await process_frame
	TestLib.eq(main.state, main.PLAY, "in play")
	var s: Session = main.ses
	fill_meter(s)
	var e := InputEventKey.new()
	e.keycode = KEY_C
	e.physical_keycode = KEY_C
	e.pressed = true
	Input.parse_input_event(e)
	for k in 3:
		await process_frame
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	TestLib.ok(s.bank, "the keyboard's HOLD (C) banks it")
	for k in 4:
		await process_frame
	TestLib.ok(main.view.charge_n == 1 and main.view.charges[0].visible, "the hold slot crackles")
	TestLib.ok(main.view.charge_on > 0.0, "(for %.2f s)" % main.view.charge_on)
	TestLib.ok(main.audio.log_.has("bank"), "the bank's sound")
	var other: int = (main.theme_now + 7) % Themes.NAMES.size()
	main.view.set_theme(other, true)
	main.theme_now = other
	for k in 30:
		await process_frame
	TestLib.ok(s.bank and main.view.charge_n == 1, "a theme change keeps it, and its look")
	s.press("hard")
	for k in 90:
		await process_frame
		if s.can_play() and s.game.pieces > 1:
			break
	var j := InputEventJoypadButton.new()
	j.device = 0
	j.button_index = JOY_BUTTON_X
	j.pressed = true
	Input.parse_input_event(j)
	for k in 3:
		await process_frame
	j = j.duplicate()
	j.pressed = false
	Input.parse_input_event(j)
	TestLib.ok(s.live and s.armed(), "a pad's HOLD (X) brings it out, armed")
	for k in 4:
		await process_frame
	TestLib.eq(main.view.charge_n, 0, "the slot is quiet again")
	TestLib.ok(main.audio.log_.has("unbank"), "the way out's sound")
	TestLib.ok(main.tick_t > 0.0, "the tick in the hand runs while it is in play")
	main.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_bank.json"))
