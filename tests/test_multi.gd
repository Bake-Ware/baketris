extends SceneTree
## Players at a table, through the engine's own pad events: joining and leaving, each pad to
## its own well, pause and its menu, a pad that goes and one that takes its place, rounds and
## the match, a 4-line blast that reaches the next well, and CPUs left to play for a long time.
##   godot --headless --fixed-fps 60 --path . -s tests/test_multi.gd

var main: Node
var m: Multi

func frames(n: int) -> void:
	for k in n:
		await process_frame

func btn(dev: int, b: int, n := 2) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = dev
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await frames(n if down else 1)

func axis(dev: int, a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = dev
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	await frames(2)

func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await frames(2)

func until(f: Callable, secs := 10.0) -> bool:
	var n := int(secs * 60)
	while n > 0 and not f.call():
		await frames(1)
		n -= 1
	return f.call()

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	await frames(3)
	main.settings.path = "user://test_multi.json"
	main.settings.song = Settings.MUSIC_OFF
	m = main.multi
	await lobby()
	await routing()
	await theme_change()
	await pause_and_pads()
	await rounds()
	await blast()
	await four()
	await eight()
	await score_attack()
	await soak()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.settings.path))
	quit(TestLib.done("multi"))

func lobby() -> void:
	main.sel = main.MENU_ITEMS.find("VERSUS")
	await btn(0, JOY_BUTTON_DPAD_DOWN)                  # the cursor's move takes the mode
	await btn(0, JOY_BUTTON_DPAD_UP)
	TestLib.eq(main.mode, Multi.M_VERSUS, "VERSUS picked")
	await btn(0, JOY_BUTTON_A)
	TestLib.eq(main.step, main.STEP_PLAYERS, "VERSUS: the join screen comes next")
	TestLib.eq([m.slots[0].kind, m.slots[0].device], [Multi.HUMAN, 0], "the pad that got there is P1")
	TestLib.eq(m.slots[1].kind, Multi.CPU, "and a CPU, so one can play at once")
	await btn(1, JOY_BUTTON_A)
	TestLib.eq([m.slots[1].kind, m.slots[1].device], [Multi.HUMAN, 1], "a second pad's A: it is P2")
	await btn(1, JOY_BUTTON_DPAD_RIGHT)
	await btn(1, JOY_BUTTON_DPAD_RIGHT)
	TestLib.eq([m.slots[1].level, m.slots[0].level], [3, 1], "P2's right: its own level")
	await btn(1, JOY_BUTTON_DPAD_DOWN)
	TestLib.eq(m.cursor, 0, "P2 does not move the cursor")
	await btn(1, JOY_BUTTON_B)
	TestLib.eq(m.slots[1].kind, Multi.OFF, "P2's B: it leaves")
	TestLib.eq(main.step, main.STEP_PLAYERS, "and the screen stays")
	await btn(0, JOY_BUTTON_A)
	TestLib.eq(main.step, main.STEP_PLAYERS, "one player alone cannot go on")
	await btn(0, JOY_BUTTON_DPAD_DOWN)
	await btn(0, JOY_BUTTON_DPAD_RIGHT)
	TestLib.eq([m.slots[1].kind, m.slots[1].cpu], [Multi.CPU, 0], "P1 makes the place a CPU, EASY")
	for k in 4:
		await btn(0, JOY_BUTTON_DPAD_RIGHT)
	TestLib.eq(m.slots[1].kind, Multi.OFF, "round the levels to nobody")
	await btn(0, JOY_BUTTON_DPAD_LEFT)
	TestLib.eq([m.slots[1].kind, m.slots[1].cpu], [Multi.CPU, 3], "left: BRUTAL")
	await key(KEY_ENTER)
	var kb := m.slot_of(Multi.KEYBOARD)
	TestLib.ok(kb >= 1, "the keyboard joins")
	if Multi.MAX_P == 2:
		TestLib.eq(kb, 1, "in the CPU's place, the only one")
	await key(KEY_BACKSPACE)
	TestLib.eq(m.slot_of(Multi.KEYBOARD), -1, "and leaves")
	await btn(5, JOY_BUTTON_A)
	TestLib.eq(m.slot_of(5), kb, "pad 5 joins in its place")
	await btn(0, JOY_BUTTON_B)
	TestLib.eq(main.step, main.STEP_MODE, "P1's B: back to MODE")
	await btn(0, JOY_BUTTON_A)
	TestLib.eq(m.slot_of(5), kb, "the join screen keeps who joined")
	m._on_joy(5, false)
	TestLib.eq(m.slots[kb].kind, Multi.OFF, "a pad that goes leaves its place")
	if m.slots[1].kind == Multi.CPU:
		await btn(0, JOY_BUTTON_DPAD_DOWN)
		await btn(0, JOY_BUTTON_DPAD_RIGHT)              # BRUTAL, then nobody
	TestLib.eq(m.players(), 1, "P1 alone")
	await btn(1, JOY_BUTTON_A)
	await btn(0, JOY_BUTTON_A)
	TestLib.eq(main.step, main.STEP_MUSIC, "P1's A with two: MUSIC")
	await btn(0, JOY_BUTTON_B)
	await btn(0, JOY_BUTTON_START)
	TestLib.eq(main.state, main.MULTI, "START on the join screen: play now")
	m.leave()
	main.go_menu()
	await frames(2)
	main.sel = main.MENU_MODE.find(Multi.M_VERSUS)
	await btn(0, JOY_BUTTON_A)
	await btn(0, JOY_BUTTON_A)
	await btn(0, JOY_BUTTON_A)
	TestLib.eq(main.step, main.STEP_THEME, "THEME")
	await btn(0, JOY_BUTTON_A)
	TestLib.eq(main.state, main.MULTI, "and play")
	TestLib.eq(m.seats.size(), 2, "two seats")
	TestLib.eq([m.seats[0].device, m.seats[1].device, m.seats[1].game.start_level], [0, 1, 1], "on their pads")
	TestLib.ok(main.view.table_draw != null, "two wells drawn")

func routing() -> void:
	TestLib.ok(await until(func() -> bool: return m.state == Multi.PLAY), "READY, then play")
	var a := m.seats[0].game
	var b := m.seats[1].game
	await frames(2)
	var ax := a.px
	var bx := b.px
	await btn(1, JOY_BUTTON_DPAD_LEFT)
	TestLib.eq([a.px, b.px], [ax, bx - 1], "pad 1's left moves P2's piece only")
	await btn(0, JOY_BUTTON_DPAD_RIGHT)
	TestLib.eq([a.px, b.px], [ax + 1, bx - 1], "pad 0's right moves P1's only")
	await axis(1, JOY_AXIS_LEFT_X, 0.9)
	await axis(1, JOY_AXIS_LEFT_X, 0.0)
	TestLib.eq([a.px, b.px], [ax + 1, bx], "pad 1's stick: P2's")
	var an := a.pieces
	var bn := b.pieces
	await axis(0, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await axis(0, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await frames(10)
	TestLib.eq([a.pieces, b.pieces], [an + 1, bn], "pad 0's R2 drops P1's")
	await btn(1, JOY_BUTTON_DPAD_UP)
	await frames(10)
	TestLib.eq([a.pieces, b.pieces], [an + 1, bn + 1], "pad 1's up drops P2's")
	var h := b.hold
	await btn(1, JOY_BUTTON_LEFT_SHOULDER)
	TestLib.ok(b.hold != h and a.hold == -1, "pad 1's L1 holds P2's")
	ax = a.px
	bx = b.px
	await btn(7, JOY_BUTTON_DPAD_LEFT)
	await btn(7, JOY_BUTTON_A)
	TestLib.eq([a.px, b.px], [ax, bx], "a pad not at the table does nothing")

func theme_change() -> void:
	var to: int = (main.theme_now + 7) % Themes.COUNT
	await btn(0, JOY_BUTTON_START)                   # loading takes the quiet moments: a pause is one
	main.ask_theme(to)
	TestLib.ok(await until(func() -> bool: return main.theme_now == to and not main.view.morphing(), 30.0), "a theme change at the table")
	await btn(0, JOY_BUTTON_A)
	await until(func() -> bool: return m.state == Multi.PLAY)
	var b: Dictionary = main.view.built[to]
	TestLib.eq(b.get("mp_wells", []).size(), 2, "the new theme's well for each")
	TestLib.ok(not b.well.visible and b.mp_wells.all(func(w: Node3D) -> bool: return w.visible), "and not the one-player one")

func pause_and_pads() -> void:
	await btn(1, JOY_BUTTON_START)
	TestLib.eq([m.state, m.by], [Multi.PAUSE, 1], "P2's START pauses; P2 has the menu")
	TestLib.ok(not m.seats[0].running and not m.seats[1].running, "nobody plays")
	await btn(0, JOY_BUTTON_DPAD_DOWN)
	TestLib.eq(m.sel, 0, "P1's pad does not move P2's menu")
	await btn(1, JOY_BUTTON_DPAD_DOWN)
	TestLib.eq(m.sel, 1, "P2's does")
	await btn(1, JOY_BUTTON_DPAD_UP)
	await btn(1, JOY_BUTTON_A)
	TestLib.ok(await until(func() -> bool: return m.state == Multi.PLAY), "RESUME: play again")
	m._on_joy(1, false)
	TestLib.eq(m.state, Multi.LOST, "P2's pad goes: the game stops and asks")
	await btn(0, JOY_BUTTON_A)
	TestLib.eq(m.state, Multi.LOST, "a pad already playing cannot take it")
	await btn(3, JOY_BUTTON_A)
	TestLib.eq([m.state, m.seats[1].device], [Multi.PAUSE, 3], "another pad's A: it is P2's now")
	await btn(3, JOY_BUTTON_A)
	TestLib.ok(await until(func() -> bool: return m.state == Multi.PLAY), "and play goes on")
	var bx := m.seats[1].game.px
	await btn(3, JOY_BUTTON_DPAD_LEFT)
	TestLib.eq(m.seats[1].game.px, bx - 1, "on the new pad")
	m._on_joy(3, false)
	await btn(3, JOY_BUTTON_Y)
	TestLib.ok(m.state == Multi.PAUSE and m.seats[1].cpu >= 0 and m.bots.has(m.seats[1]), "Y: a CPU plays P2 on")
	m.by = 0
	await btn(0, JOY_BUTTON_A)
	TestLib.ok(await until(func() -> bool: return m.state == Multi.PLAY), "play")
	var n := m.seats[1].game.pieces
	await frames(300)
	TestLib.ok(m.seats[1].game.pieces > n, "the CPU plays")

func top_out(s: Seat) -> void:
	for i in Rules.W * 22:
		s.game.grid[i] = 1 + i % 7 if i % Rules.W != 0 else 0
	s.game.cur = -1
	s.stash = []
	s.game.next_piece()

func rounds() -> void:
	main.settings.mp_rounds = 2
	var p1 := m.seats[0]
	var p2 := m.seats[1]
	top_out(p1)
	TestLib.ok(await until(func() -> bool: return m.state == Multi.ROUND_OVER), "P1 tops out: the round is over")
	TestLib.eq([p1.out, m.round_winner, p2.rounds, p1.rounds], [true, p2, 1, 0], "P2 wins it")
	TestLib.ok(main.audio.log_.has("say:round_2"), "\"Player two takes the round!\"")
	TestLib.ok(await until(func() -> bool: return m.state == Multi.PLAY), "the next round")
	TestLib.eq([p1.out, p1.game.blocks(), m.round_n], [false, 0, 2], "everyone back, the wells empty")
	TestLib.eq(p1.game.queue.slice(0, 5), p2.game.queue.slice(0, 5), "the same pieces for both")
	top_out(p2)
	TestLib.ok(await until(func() -> bool: return m.state == Multi.ROUND_OVER), "P2 tops out")
	TestLib.eq([p1.rounds, p2.rounds], [1, 1], "one each")
	await until(func() -> bool: return m.state == Multi.PLAY)
	top_out(p2)
	TestLib.ok(await until(func() -> bool: return m.state == Multi.OVER, 12.0), "two rounds: the match is over")
	TestLib.eq(m.winner(), p1, "P1 has it")
	TestLib.ok(main.audio.log_.has("say:match_1"), "\"Player one wins the match!\"")
	await frames(50)
	await btn(1, JOY_BUTTON_A)
	TestLib.eq(m.state, Multi.OVER, "a CPU's old pad cannot pick")
	await btn(0, JOY_BUTTON_A)
	TestLib.ok(m.state == Multi.READY and p1.rounds == 0 and p2.rounds == 0 and m.round_n == 1, "REMATCH")

## P1 clears four; the shock throws P2's stack, some of P1's go over; everything comes down.
func blast() -> void:
	await until(func() -> bool: return m.state == Multi.PLAY)
	m.bots.clear()
	main.audio.hush()                      # (the match's call from before is still being said)
	var p1 := m.seats[0]
	var p2 := m.seats[1]
	await frames(5)
	for s in [p1, p2]:
		s.game.grid.fill(0)
	for r in 4:
		for c in range(1, 10):
			p1.game.grid[r * 10 + c] = 1 + (r + c) % 7
	for r in range(4, 8):
		for c in 10:
			if c != r and c != 0:
				p1.game.grid[r * 10 + c] = 2
	for r in 6:
		for c in 10:
			if c != 9 - r:
				p2.game.grid[r * 10 + c] = 3
	var cl: PackedInt32Array = Rules.CELLS[Rules.I][1]
	p1.game.cur = Rules.I
	p1.game.rot = 1
	p1.game.px = -cl[0]
	p1.game.py = 18
	var total := p1.game.blocks() + p2.game.blocks() + 4        # (VERSUS: the four rows it clears fly over too)
	var hits := []
	var sent := []
	m.table.blasted.connect(func(o: Seat, _k: int, h: Array, s: Dictionary, _c: int) -> void:
		hits.append_array(h.map(func(x: Array) -> Seat: return x[0]))
		sent.append(s), CONNECT_ONE_SHOT)
	var fits: bool = p1.game.fits(Rules.I, 1, p1.game.px, p1.game.py)
	TestLib.ok(fits, "the I fits, standing in the gap")
	await btn(0, JOY_BUTTON_DPAD_UP)
	TestLib.ok(await until(func() -> bool: return not m.table.blast.done, 3.0), "four lines: the table's blast")
	TestLib.ok(hits.has(p2), "P2's well is hit")
	TestLib.ok(p2.waiting, "P2's piece waits while blocks are in the air")
	var buses: Array = main.audio.players.map(func(p: AudioStreamPlayer) -> String: return p.bus)
	TestLib.ok(buses.has("Pan0") or buses.has("Pan1"), "P1's sounds from the left")
	TestLib.ok(buses.has("Pan2") or buses.has("Pan3"), "P2's from the right")
	TestLib.ok(not sent.is_empty() and sent[0].get(1, 0) >= 40, "and the four rows it cleared go over to P2, and some more (%s)" % [sent])
	var most := 0
	while not m.table.blast.done:
		if most % 30 == 0:
			TestLib.ok(m.table.blocks() <= total, "no block made on the way")
		most += 1
		await frames(1)
		if most > 60 * 6:
			break
	TestLib.ok(most < 60 * 4, "down within four seconds (%.2f s)" % (most / 60.0))
	var quiet := func() -> bool: return m.table.blast.done and m.table.queue.is_empty() and p1.pending.is_empty() and p2.pending.is_empty()
	TestLib.ok(await until(quiet, 8.0), "and any blast its landing set off")
	var left: int = m.table.blocks()
	TestLib.ok(left <= total and (total - left) % Rules.W == 0, "every block kept but whole rows cleared (%d of %d)" % [left, total])
	TestLib.ok(not p2.waiting and (p2.game.cur >= 0 or p2.out), "P2 plays on")
	TestLib.ok(main.audio.said_at.has("baketris") and m.called.has("from_1"), "BAKETRIS!, then the call says who set it off")

## Four at a table: three pads and the keyboard, each to its own well; a blast from the second
## well hits the first and third hard and the fourth lightly.
func four() -> void:
	m.leave()
	main.go_menu()
	await frames(3)
	for i in m.slots.size():
		m.slots[i] = {"kind": Multi.OFF, "device": -1, "cpu": 1, "level": 1}
	main.sel = main.MENU_MODE.find(Multi.M_VERSUS)
	await btn(0, JOY_BUTTON_A)
	TestLib.eq(m.slots.size(), Multi.MAX_P, "%d places on the join screen" % Multi.MAX_P)
	m.slots[1] = {"kind": Multi.OFF, "device": -1, "cpu": 1, "level": 1}
	await btn(2, JOY_BUTTON_A)
	await key(KEY_ENTER)
	await btn(4, JOY_BUTTON_A)
	TestLib.eq(m.slots.map(func(x: Dictionary) -> int: return x.device).slice(0, 4), [0, 2, Multi.KEYBOARD, 4], "three join in turn")
	await btn(6, JOY_BUTTON_A)
	TestLib.eq(m.players(), mini(5, Multi.MAX_P), "a fifth pad: P5" if Multi.MAX_P > 4 else "a fifth pad finds no place")
	if Multi.MAX_P > 4:
		await btn(6, JOY_BUTTON_B)
	await btn(0, JOY_BUTTON_START)
	TestLib.ok(await until(func() -> bool: return m.state == Multi.PLAY), "four play")
	var xs := m.seats.map(func(s: Seat) -> int: return s.game.px)
	await btn(4, JOY_BUTTON_DPAD_LEFT)
	await key(KEY_RIGHT)
	await btn(2, JOY_BUTTON_DPAD_RIGHT)
	await btn(2, JOY_BUTTON_DPAD_RIGHT)
	TestLib.eq(m.seats.map(func(s: Seat) -> int: return s.game.px), [xs[0], xs[1] + 2, xs[2] + 1, xs[3] - 1], "each to its own well")
	var got := []
	m.table.blasted.connect(func(_o: Seat, _k: int, h: Array, _s: Dictionary, _c: int) -> void:
		got.append_array(h.map(func(x: Array) -> Array: return [x[0].index, x[1]])), CONNECT_ONE_SHOT)
	var b := m.seats[1]
	for r in 6:
		for c in 9:
			b.game.grid[r * 10 + c] = 3
	b.hold_piece()
	m.table.blast_from(b, Blast.BAKETRIS, Vector2(0, 2), PackedInt32Array(), 1)
	await frames(3)
	got.sort()
	TestLib.eq(got, [[0, Table.STRONG], [2, Table.STRONG], [3, Table.LIGHT]], "P2's blast: P1 and P3 hard, P4 lightly")
	await until(func() -> bool: return m.table.blast.done)

## Eight: seven pads and the keyboard, two rows of wells, the throws' physics at 60 a second.
func eight() -> void:
	m.leave()
	main.go_menu()
	await frames(3)
	main.sel = main.MENU_MODE.find(Multi.M_VERSUS)
	await btn(0, JOY_BUTTON_A)
	for i in range(1, m.slots.size()):
		m.slots[i] = {"kind": Multi.OFF, "device": -1, "cpu": 1, "level": 1}
	for d in [1, 2, 3, 4, 5, 6]:
		await btn(d, JOY_BUTTON_A)
	await key(KEY_ENTER)
	TestLib.eq(m.players(), 8, "eight join")
	await btn(9, JOY_BUTTON_A)
	TestLib.eq(m.players(), 8, "a ninth finds no place")
	await btn(0, JOY_BUTTON_START)
	TestLib.ok(await until(func() -> bool: return m.state == Multi.PLAY), "eight play")
	TestLib.eq(Engine.physics_ticks_per_second, Multi.PHYSICS_BIG, "the throws at 60 a second")
	TestLib.eq(m.table.layout, [[0, 0], [1, 0], [2, 0], [3, 0], [0, 1], [1, 1], [2, 1], [3, 1]], "two rows of four")
	var xs := m.seats.map(func(s: Seat) -> int: return s.game.px)
	for d in [0, 1, 2, 3, 4, 5, 6]:
		await btn(d, JOY_BUTTON_DPAD_LEFT)
	await key(KEY_LEFT)
	TestLib.eq(m.seats.map(func(s: Seat) -> int: return s.game.px), xs.map(func(x: int) -> int: return x - 1), "each pad moves its own")
	var o: Vector2 = main.view.on_screen(main.view.table_draw.origins[7] + Vector3(0, 10, 0))
	var vs: Vector2 = main.view.get_viewport().get_visible_rect().size
	TestLib.ok(o.x > 0 and o.x < vs.x and o.y > 0 and o.y < vs.y, "P8's well on the screen")
	m.leave()
	TestLib.eq(Engine.physics_ticks_per_second, Multi.PHYSICS_HZ, "and back to 120 after")

## SCORE ATTACK: the options on the join screen, a timed game, a top-out that costs points
## and goes on, the highest score first.
func score_attack() -> void:
	m.leave()
	main.go_menu()
	await frames(3)
	main.sel = main.MENU_MODE.find(Multi.M_SCORE)
	await btn(0, JOY_BUTTON_DPAD_DOWN)
	await btn(0, JOY_BUTTON_DPAD_UP)
	TestLib.eq(main.mode, Multi.M_SCORE, "SCORE ATTACK on the menu")
	await btn(0, JOY_BUTTON_A)
	TestLib.eq(main.step, main.STEP_PLAYERS, "its join screen")
	for i in range(1, m.slots.size()):
		m.slots[i] = {"kind": Multi.OFF, "device": -1, "cpu": 1, "level": 1}
	m.slots[1] = {"kind": Multi.CPU, "device": -1, "cpu": Cpu.HARD, "level": 1}
	TestLib.eq(m.options().map(func(o: Array) -> String: return o[0]), ["TIME", "BLAST REACH"], "its options: time and reach")
	m.cursor = m.slots.size()
	main.settings.mp_minutes = 3
	await btn(0, JOY_BUTTON_DPAD_LEFT)
	await btn(0, JOY_BUTTON_DPAD_LEFT)
	TestLib.eq(main.settings.mp_minutes, 1, "P1's left: a minute less")
	await btn(0, JOY_BUTTON_DPAD_DOWN)
	await btn(0, JOY_BUTTON_DPAD_RIGHT)
	TestLib.eq(main.settings.mp_reach, Table.EVERYONE, "BLAST REACH: EVERYONE")
	await btn(0, JOY_BUTTON_DPAD_LEFT)
	await btn(1, JOY_BUTTON_DPAD_LEFT)
	TestLib.eq(main.settings.mp_reach, Table.NEIGHBOURS, "back; nobody else's pad changes it")
	await btn(0, JOY_BUTTON_START)
	TestLib.ok(await until(func() -> bool: return m.state == Multi.PLAY), "SCORE ATTACK plays")
	TestLib.eq([m.table.kind, m.seats[0].game.endless], [Table.SCORE_ATTACK, true], "nobody is knocked out")
	var p1 := m.seats[0]
	p1.game.score = 20000
	top_out(p1)
	await frames(30)
	TestLib.ok(not p1.out and p1.penalties == 1 and p1.game.score == 16000, "a top-out costs a fifth (%d) and play goes on" % p1.game.score)
	TestLib.ok(await until(func() -> bool: return p1.game.cur >= 0 and p1.game.blocks() < 30, 5.0), "with the stack cleared away")
	TestLib.ok(await until(func() -> bool: return m.state == Multi.OVER, 70.0), "a minute, and it is over")
	TestLib.ok(m.seats.all(func(s: Seat) -> bool: return not s.out), "nobody out")
	var r := m.ranking()
	TestLib.ok(r[0].game.score >= r[1].game.score, "the highest score first (%d, %d)" % [r[0].game.score, r[1].game.score])
	main.settings.mp_minutes = 3

## Two CPUs, left to play matches, as fast as they go.
func soak() -> void:
	m.leave()
	main.go_menu()
	await frames(3)
	m.slots = [{"kind": Multi.CPU, "device": -1, "cpu": 2, "level": 10}, {"kind": Multi.CPU, "device": -1, "cpu": 1, "level": 10}]
	main.settings.mp_rounds = 2
	main.start_multi(Multi.M_VERSUS)
	var matches := 0
	var rounds_ := 0
	var last_round := 0
	var t := 0
	var stuck := 0
	var pieces := 0
	while t < 60 * 60 * 6 and matches < 2:
		await frames(1)
		t += 1
		if m.round_n != last_round:
			print("  round %d at %.0f s" % [m.round_n, t / 60.0])
			last_round = m.round_n
			rounds_ += 1
		if m.state == Multi.OVER and m.t > 1.0:
			matches += 1
			m.sel = 0
			m._menu("a")
		var p := 0
		for s in m.seats:
			p += s.game.pieces
		if p == pieces and m.state == Multi.PLAY and m.table.blast.done:
			stuck += 1
		else:
			stuck = 0
		pieces = p
		if stuck > 60 * 8:
			break
	TestLib.ok(stuck <= 60 * 8, "never stuck (8 s without a piece)")
	TestLib.ok(rounds_ >= 2, "CPUs finish rounds (%d matches, %d rounds in %.0f s)" % [matches, rounds_, t / 60.0])
	TestLib.ok(m.table.longest_hold < TableBlast.T_MAX + 0.8, "nobody held off long (%.2f s)" % m.table.longest_hold)
	m._menu("b")
	m.state = Multi.PAUSE
	m.sel = 2
	m._menu("a")
	TestLib.eq([main.state, main.view.table_draw], [main.MENU, null], "MENU: one well again")
