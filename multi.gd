class_name Multi
extends Node
## Players at one table: the join screen (who plays, on which pad, and the CPUs), the match
## (rounds of VERSUS, or a SCORE ATTACK), each pad's buttons to its own well, a pad that goes
## missing, and the HUD over every well. main.gd hands its state over while this runs.

enum { LOBBY, READY, PLAY, ROUND_OVER, PAUSE, OVER, LOST }
enum { OFF, HUMAN, CPU }
const M_VERSUS := 5                     # main's mode ids for these
const M_SCORE := 6
const MAX_P := 8
const KEYBOARD := -2
const CPU_NAMES := Cpu.NAMES
const PAUSE_ITEMS := ["RESUME", "RESTART", "MENU"]
const OVER_ITEMS := ["REMATCH", "MENU"]
const ROUND_SHOW := 2.6                 # s the round's result stays
const PHYSICS_HZ := 120                 # the project's
const PHYSICS_BIG := 60                 # a table of five or more

var ticks := {}                         # seat -> s to the next tick of its banked charge in play
var main: Node
var table: Table
var draw: TableDraw
var slots: Array = []                   # {kind, device, cpu, level}
var seats: Array[Seat] = []
var bots := {}                          # seat -> Cpu
var pens := {}                          # seat -> [t, cost]: SCORE ATTACK, it topped out
var clock := 0.0                        # s since this began (t is the state's)
var called: Array = []                  # what was asked for later (the tests read it: headless, a line never ends)
var says: Array = []                    # [when (s, t of the match), line]: the announcer, a moment later
var pads := {}                          # device -> {x, y, tl, tr}
var state := LOBBY
var mode := M_VERSUS
var cursor := 0                         # the join screen's: the slot the first player is changing
var sel := 0
var t := 0.0
var ready_t := 0.0
var round_n := 0
var round_winner: Seat = null
var by := -1                            # the pad that paused (it has the menu)
var lost: Seat = null                   # the seat whose pad went
var was_state := PLAY
var seed_ := 0
var speed_t := 9.0                      # since the last one (the HUD shows it a while)
var left_ms := 0.0                      # SCORE ATTACK: time left


func _ready() -> void:
	Input.joy_connection_changed.connect(_on_joy)
	slots = []
	for i in max_players():
		slots.append({"kind": OFF, "device": -1, "cpu": 1, "level": 1})


# -- the join screen ---------------------------------------------------------------------------
## The join screen opens: the pad that got here is the first player's.
func open_lobby(owner: int) -> void:
	state = LOBBY
	cursor = 0
	if slots[0].kind != HUMAN or slots[0].device != owner:
		for s: Dictionary in slots:
			if s.kind == HUMAN and s.device == owner:
				s.kind = OFF
		slots[0] = {"kind": HUMAN, "device": owner, "cpu": 1, "level": main.settings.start_level}
	if players() < 2 and slots[1].kind == OFF:              # someone to play at once (a pad that joins takes its place)
		slots[1] = {"kind": CPU, "device": -1, "cpu": 1, "level": slots[0].level, "auto": true}


## A phone: four at most (eight wells on a phone's screen are too small to play), and the people
## past the first on controllers.
static func max_players() -> int:
	return 4 if Touch.available() else MAX_P


func players() -> int:
	return slots.filter(func(s: Dictionary) -> bool: return s.kind != OFF).size()


func slot_of(device: int) -> int:
	for i in slots.size():
		if slots[i].kind == HUMAN and slots[i].device == device:
			return i
	return -1


## The match's options, under the places: [name, value shown].
func options() -> Array:
	var st: Settings = main.settings
	var reach: String = ["NEIGHBOURS", "EVERYONE", "OFF"][st.mp_reach]
	if main.mode == M_SCORE:
		return [["TIME", "%d:00" % st.mp_minutes], ["BLAST REACH", reach]]
	return [["ROUNDS TO WIN", str(st.mp_rounds)], ["BLAST REACH", reach]]


func _option(name: String, d: int) -> void:
	var st: Settings = main.settings
	match name:
		"TIME": st.mp_minutes = clampi(st.mp_minutes + d, 1, 10)
		"ROUNDS TO WIN": st.mp_rounds = clampi(st.mp_rounds + d, 1, 9)
		"BLAST REACH": st.mp_reach = posmod(st.mp_reach + d, 3)
	main.audio.play("tick", 0.5)


## A button on the join screen. True if it was the join screen's.
func lobby_button(device: int, b: String) -> bool:
	var at := slot_of(device)
	if at < 0:
		if b == "a" or b == "start":            # a new pad: into the first free place (a CPU's, if none)
			var to := -1
			for i in slots.size():
				if slots[i].kind == OFF or slots[i].get("auto", false):
					to = i
					break
			if to < 0:
				for i in range(slots.size() - 1, 0, -1):
					if slots[i].kind == CPU:
						to = i
						break
			if to >= 0:
				slots[to] = {"kind": HUMAN, "device": device, "cpu": 1, "level": slots[0].level}
				main.audio.play("level", 0.5)
		return true
	var s: Dictionary = slots[at]
	match b:
		"left", "right":
			var d := 1 if b == "right" else -1
			if at == 0 and cursor >= slots.size():
				_option(options()[cursor - slots.size()][0], d)
			elif at == 0 and cursor > 0:
				_turn(cursor, d)
			else:
				s.level = clampi(s.level + d, 1, 20)
				main.audio.play("move", 0.5)
		"up", "down":
			if at == 0:
				cursor = posmod(cursor + (1 if b == "down" else -1), slots.size() + options().size())
				main.audio.play("move", 0.5)
		"a", "start":
			if at == 0:
				if players() >= 2:
					main.audio.play("tick", 0.6)
					if b == "start":
						main.start_game(main.mode)          # PLAY NOW
					else:
						main.step_on()
				else:
					main.audio.play("tick", 0.3)
		"b":
			if at == 0:
				main.audio.play("tick", 0.4)
				main.step_back()
			else:
				slots[at] = {"kind": OFF, "device": -1, "cpu": 1, "level": 1}
				main.audio.play("tick", 0.4)
	return true


## The first player changes a place that is not a person's on a pad: nobody, a CPU of a level, or
## (a touch screen) TOUCH: someone else playing on the same screen, on that place's well.
func _turn(i: int, d: int) -> void:
	var s: Dictionary = slots[i]
	var shared: bool = s.kind == HUMAN and Touch.is_touch(s.device) and s.device != Touch.DEVICE
	if s.kind == HUMAN and not shared:
		return
	var n := 1 + CPU_NAMES.size() + (1 if Touch.available() and i > 0 else 0)
	var k: int = 0 if s.kind == OFF else (1 + CPU_NAMES.size() if shared else 1 + s.cpu)      # OFF, EASY.. BRUTAL, TOUCH
	k = posmod(k + d, n)
	if k == 1 + CPU_NAMES.size():
		slots[i] = {"kind": HUMAN, "device": Touch.SHARED - i, "cpu": 1, "level": slots[0].level}
	else:
		slots[i] = {"kind": OFF if k == 0 else CPU, "device": -1, "cpu": maxi(0, k - 1), "level": slots[0].level}
	main.audio.play("move", 0.5)


# -- the match ---------------------------------------------------------------------------------
func begin(m: int) -> void:
	mode = m
	leave()
	table = Table.new()
	add_child(table)
	table.kind = Table.VERSUS if m == M_VERSUS else Table.SCORE_ATTACK
	table.reach = main.settings.mp_reach
	seats = []
	bots = {}
	for sl: Dictionary in slots:
		if sl.kind == OFF:
			continue
		var s := Seat.new(main.settings)
		s.device = sl.device if sl.kind == HUMAN else -1
		s.cpu = sl.cpu if sl.kind == CPU else -1
		s.game.own_level = true
		s.base_level = sl.level
		seats.append(s)
		if sl.kind == CPU:
			bots[s] = Cpu.new(sl.cpu)
	# five and more: the throws' physics at 60 a second (two rows of wells all blasting is a
	# thousand bodies; at 120 the Deck would drop frames)
	Engine.physics_ticks_per_second = PHYSICS_BIG if seats.size() >= 5 or main.view.light else PHYSICS_HZ
	var xs := []
	for o in TableDraw.origins_of(seats.size(), main.view.portrait):
		xs.append(o.x)
	table.seat(seats, TableDraw.places(seats.size(), main.view.portrait), TableDraw.SPACING, xs)
	for s in seats:
		_listen(s)
	table.blasted.connect(_on_blasted)
	draw = TableDraw.new(main.view, table)
	main.view.table_draw = draw
	main.view.heat_over = 0
	for s in seats:
		s.rounds = 0
	round_n = 0
	_round()


func _round() -> void:
	round_n += 1
	left_ms = main.settings.mp_minutes * 60000.0
	pens = {}

	round_winner = null
	seed_ = int(Time.get_unix_time_from_system() * 1000.0) + round_n
	table.start_round(Rules.BAKETRIS, seed_)
	for s in seats:
		s.clear_inputs()
	pads.clear()
	main.view.reset_fx()
	_ready_state(1300.0)


func _ready_state(ms: float) -> void:
	state = READY
	ready_t = ms
	t = 0.0
	main.audio.play("tick", 0.6)


## Back to one player: the table goes, the view has one well again.
func leave() -> void:
	_physics(true)
	if draw:
		draw.leave()
		draw = null
	main.view.table_draw = null
	main.view.heat_over = -1
	Engine.physics_ticks_per_second = PHYSICS_HZ
	if table:
		table.queue_free()
		table = null
	seats = []
	bots = {}
	pens = {}


func _physics(on: bool) -> void:
	var w: World3D = main.view.get_world_3d()
	if w:
		PhysicsServer3D.space_set_active(w.space, on)


func active() -> bool:
	return table != null and state != LOBBY


## A line said a little later (after the one that is being said for the same moment).
func say_later(line: String, after: float) -> void:
	says.append([clock + after, line])
	called.append(line)


func tick(dt: float) -> void:
	t += dt
	clock += dt
	for k in range(says.size() - 1, -1, -1):          # (a line still being said: it waits for it, a little)
		if clock >= says[k][0] and (main.audio.say(says[k][1]) or clock > says[k][0] + 3.0):
			says.remove_at(k)
	var ms := dt * 1000.0
	match state:
		READY:
			if main.theme_to == main.theme_now or ready_t > 600.0:      # the game waits for its theme
				ready_t -= ms
			if ready_t <= 500 and ready_t + ms > 500:
				main.audio.play("go", 0.7)
			if ready_t <= 0:
				state = PLAY
				for s in seats:
					if not s.out:
						s.go()
				main.audio.pause_music(false)
				if table.round_t == 0.0:
					if table.kind == Table.VERSUS and main.settings.mp_rounds > 1 and round_n <= 9:
						main.audio.say("round%d" % round_n)
					elif round_n == 1:
						main.audio.say("start")
		PLAY:
			speed_t += dt
			if table.kind == Table.SCORE_ATTACK:
				var was := left_ms
				left_ms -= ms
				for d: Array in [[30000.0, "thirty"], [10000.0, "ten"]]:
					if was > d[0] and left_ms <= d[0]:
						main.audio.say(d[1])
				if left_ms <= 0.0:
					left_ms = 0.0
					_finish()
					return
			_cycle()
			if table.advance(dt):
				speed_t = 0.0
				main.audio.play("level", 0.6)
				main.audio.say("speedup")
			for s in seats:
				if s.out:
					continue
				if bots.has(s):
					(bots[s] as Cpu).tick(s, ms)
				s.tick(ms)
				if s.cpu < 0 and s.live and s.can_play():      # a banked charge in play: the light tick in its hand
					ticks[s] = ticks.get(s, 0.0) - dt
					if ticks[s] <= 0.0:
						ticks[s] = main.TICK_EVERY
						_buzz(s, 6)
				else:
					ticks.erase(s)
			_watch()
		ROUND_OVER:
			for s in seats:                          # the winner stops (once its blocks are down)
				if not s.out and table.blast.done:
					s.running = false
			if t >= ROUND_SHOW:
				if _match_won():
					_finish()
				else:
					_round()
		OVER:
			pass
	var hot := 0
	var armed := false
	for s in seats:
		if not s.out:
			hot = maxi(hot, s.heat)
			armed = armed or (s.cpu < 0 and s.armed())
	main.view.heat_over = hot
	main.view.armed_over = armed
	main.audio.want_layers = hot


## THEME CYCLE every ten lines: the lines of whoever has the most.
func _cycle() -> void:
	var most := 0
	for s in seats:
		most = maxi(most, s.game.lines)
	if main.cycle.lines(main.settings.theme_cycle, most):
		main.next_theme = main.upcoming if main.upcoming >= 0 else main.cycle.next(main.theme_now, main.settings.theme_shuffle)


func _watch() -> void:
	if table.kind == Table.VERSUS:
		var alive := table.alive()
		if alive.size() <= 1 and table.blast.done:
			round_winner = alive[0] if alive.size() == 1 else null
			if round_winner:
				round_winner.rounds += 1
			state = ROUND_OVER
			t = 0.0
			main.audio.play("win", 0.9)
			if round_winner == null:
				main.audio.say("draw")
			elif not _match_won():
				main.audio.say("round_%d" % (round_winner.index + 1))


func _match_won() -> bool:
	for s in seats:
		if s.rounds >= main.settings.mp_rounds:
			return true
	return false


func _finish() -> void:
	state = OVER
	sel = 0
	t = 0.0
	for s in seats:
		s.running = false
	main.audio.stop_music()
	main.audio.play("win", 1.0)
	says.clear()
	main.audio.say("match_%d" % (winner().index + 1) if table.kind == Table.VERSUS else "time")
	if table.kind == Table.SCORE_ATTACK:
		say_later("match_%d" % (winner().index + 1), 1.3)


func ranking() -> Array[Seat]:
	var r := seats.duplicate()
	r.sort_custom(func(a: Seat, b: Seat) -> bool:
		if table.kind == Table.VERSUS and a.rounds != b.rounds:
			return a.rounds > b.rounds
		return a.game.score > b.game.score)
	return r


func winner() -> Seat:
	return ranking()[0] if seats else null


# -- what each well does, heard ----------------------------------------------------------------
func _listen(s: Seat) -> void:
	var a: AudioDirector = main.audio
	s.rotated.connect(func() -> void: a.play("rot", 0.35, 1.0, pan(s)))
	s.held.connect(func() -> void: a.play("hold", 0.45, 1.0, pan(s)))
	s.moved.connect(func() -> void: if s.cpu < 0: a.play("move", 0.3, 1.0, pan(s)))
	s.hard_dropped.connect(func(_t: int, _r: int, _x: int, _f: int, _to: int) -> void:
		a.play("hard", 0.7, 0.95 + randf() * 0.1, pan(s))
		_buzz(s, 1))
	s.locked.connect(func(i: Dictionary) -> void:
		if i.cleared > 0:
			a.play("c%d" % mini(i.cleared, 4), 0.6, 1.0, pan(s)))
	s.blast_started.connect(func(k: int, ch: int, _c: Vector2) -> void:
		if k == Blast.SOFT:
			a.play("zen", 0.8, 1.0, pan(s))
			return
		a.play("blast", 1.0, 1.0 - 0.05 * mini(ch - 1, 4), pan(s))
		a.play("quake", 0.8, 1.0, pan(s))
		a.boom(1.0 + 0.3 * ch)
		_buzz(s, 4)
		if k == Blast.BAKETRIS:
			a.say("baketris"))
	s.smashed.connect(func(_i: Dictionary) -> void:
		a.play("smash", 0.9, 1.0, pan(s))
		a.boom(1.2)
		_buzz(s, 5))
	s.overdrive_entered.connect(func(_armed: bool) -> void:
		a.play("armed", 0.8, 1.0, pan(s))
		_buzz(s, 3))
	s.charge_moved.connect(func(into: int, out: bool) -> void:
		if out:
			a.play("unbank", 0.8, 1.0, pan(s))
			_buzz(s, 3)
		else:
			a.play("bank", 0.8 if into == Session.BANK_METER else 0.5, 1.0 if into == Session.BANK_METER else 0.9, pan(s))
			_buzz(s, 2 if into == Session.BANK_METER else 0))
	s.landing_row.connect(func(i: Dictionary) -> void: a.play("c%d" % mini(i.n, 4), 0.5, 1.0 + 0.06 * mini(i.n, 10), pan(s)))
	s.blast_landed.connect(func(c: int, _r: int) -> void:
		if c:
			a.play("land", 0.7, 1.0, pan(s)))
	s.knocked_out.connect(func() -> void:
		a.play("over", 0.9, 1.0, pan(s))
		_buzz(s, 4)
		var left := table.alive().size()
		if left >= 2:                            # (the last one out: the round's call says it)
			a.say("ko_%d" % (s.index + 1))
			if left == 2 and seats.size() >= 3:
				say_later("lasttwo", 2.2))
	s.soft_cleared.connect(func() -> void:
		pens[s] = [0.0, s.last_cost]
		a.say("toppedout")
		_buzz(s, 2))


func _on_blasted(o: Seat, k: int, hits: Array, _sent: Dictionary, _ch: int) -> void:
	for h: Array in hits:
		_buzz(h[0], 3 if h[1] >= Table.STRONG else 1)
		main.audio.play("quake", 0.55 if h[1] >= Table.STRONG else 0.3, 1.1, pan(h[0]))
	if not hits.is_empty() and k == Blast.BAKETRIS:      # who set it off: after its BAKETRIS call
		say_later("from_%d" % (o.index + 1), 0.95)


## Where a seat's well is, left to right, for its sounds (-0.8 .. 0.8).
func pan(s: Seat) -> float:
	if draw == null or seats.size() < 2:
		return 0.0
	var x: float = main.view.on_screen(draw.origins[s.index] + Vector3(0, 10, 0)).x / main.view.get_viewport().get_visible_rect().size.x
	return clampf((x - 0.5) * 1.8, -0.8, 0.8)


func _buzz(s: Seat, kind: int) -> void:
	if not main.settings.haptics:
		return
	if Touch.is_touch(s.device) and s.cpu < 0:
		main.vibrate(kind)                                   # the ones playing by touch: the phone itself
		return
	if s.device < 0:
		return
	var b: Array = main.BUZZ[kind]
	Input.start_joy_vibration(s.device, b[0], b[1], b[2])


# -- the pads --------------------------------------------------------------------------------
func seat_of(device: int) -> Seat:
	for s in seats:
		if s.device == device and s.cpu < 0:
			return s
	return null


## Any input; true if it was this's.
func event(e: InputEvent) -> bool:
	var dev := KEYBOARD if e is InputEventKey else e.device if (e is InputEventJoypadButton or e is InputEventJoypadMotion) else -9
	if dev == -9:
		return false
	if e is InputEventKey and e.echo:
		return true
	if e is InputEventJoypadMotion:
		_motion(dev, e)
		return true
	var down: bool = e.pressed
	var b := _name(e)
	if state == LOBBY:
		if down and b != "":
			lobby_button(dev, b)
		return true
	match state:
		READY, PLAY, ROUND_OVER:
			var s := seat_of(dev)
			if b == "start":
				if down and s != null and state != ROUND_OVER:
					pause(dev)
				return true
			if s == null:
				return true
			var a := _play_name(e)
			if a == "":
				return true
			if state == READY:
				return true
			if down:
				s.press(a)
			else:
				s.release(a)
		PAUSE, OVER:
			if down and (dev == by or state == OVER) and seat_of(dev) != null:
				_menu(b)
		LOST:
			if down and b == "a" and seat_of(dev) == null:
				lost.device = dev
				lost = null
				main.audio.play("level", 0.6)
				state = PAUSE
				by = dev
				sel = 0
			elif down and b == "y" and lost:
				cpu_takes_over()
	return true


## A menu button's name, for the join screen and the menus.
func _name(e: InputEvent) -> String:
	if e is InputEventKey:
		return {KEY_UP: "up", KEY_DOWN: "down", KEY_LEFT: "left", KEY_RIGHT: "right", KEY_ENTER: "a", KEY_SPACE: "a",
			KEY_ESCAPE: "start" if state != LOBBY else "b", KEY_BACKSPACE: "b", KEY_Y: "y"}.get(e.keycode, "")
	if e is InputEventJoypadButton:
		return {JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down", JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right",
			JOY_BUTTON_A: "a", JOY_BUTTON_B: "b", JOY_BUTTON_Y: "y", JOY_BUTTON_START: "start", JOY_BUTTON_BACK: "start"}.get(e.button_index, "")
	return ""


## In play: what main's mapping makes of it.
func _play_name(e: InputEvent) -> String:
	var a: String = ""
	if e is InputEventKey:
		a = main.KEYS.get(e.keycode, "")
	elif e is InputEventJoypadButton:
		a = main.PAD.get(e.button_index, "")
	if a == "hard_up":
		a = "hard" if main.settings.up_drop else ""
	return "" if a == "pause" else a


func _motion(dev: int, e: InputEventJoypadMotion) -> void:
	var p: Dictionary = pads.get_or_add(dev, {"x": 0, "y": 0, "tl": false, "tr": false})
	var s := seat_of(dev)
	var playing := state == PLAY and s != null
	match e.axis:
		JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT:
			var right: bool = e.axis == JOY_AXIS_TRIGGER_RIGHT
			var was: bool = p.tr if right else p.tl
			var on: bool = e.axis_value > (0.25 if was else 0.4)
			if on and not was and playing:
				s.press("hard" if right else "hold")
			p["tr" if right else "tl"] = on
		JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
			var sx := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X) if e.axis != JOY_AXIS_LEFT_X else e.axis_value
			var sy := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y) if e.axis != JOY_AXIS_LEFT_Y else e.axis_value
			var tx := 0.35 if p.x != 0 else 0.55
			var nx := -1 if sx < -tx else 1 if sx > tx else 0
			var ny := -1 if sy < -0.75 else 1 if sy > (0.35 if p.y == 1 else 0.6) else 0
			if nx and ny:
				if absf(sx) >= absf(sy):
					ny = 0
				else:
					nx = 0
			if nx != p.x:
				if p.x and playing:
					s.release("left" if p.x < 0 else "right")
				p.x = nx
				if nx:
					if playing:
						s.press("left" if nx < 0 else "right")
					elif state == LOBBY:
						lobby_button(dev, "left" if nx < 0 else "right")
					elif (state == PAUSE and dev == by) or state == OVER:
						_menu("left" if nx < 0 else "right")
			if ny != p.y:
				var was_y: int = p.y
				p.y = ny
				if was_y == 1 and playing:
					s.release("soft")
				if ny == 1:
					if playing:
						s.press("soft")
					elif state == LOBBY:
						lobby_button(dev, "down")
					elif (state == PAUSE and dev == by) or state == OVER:
						_menu("down")
				elif ny == -1:
					if playing:
						if main.settings.up_drop:
							s.press("hard")
					elif state == LOBBY:
						lobby_button(dev, "up")
					elif (state == PAUSE and dev == by) or state == OVER:
						_menu("up")


func playing() -> bool:
	return state == PLAY


## Nothing is played this frame (between rounds, paused, or everyone frozen by a hit): the view
## may take a moment to load the next theme.
func calm() -> bool:
	if state != PLAY:
		return true
	for s in seats:
		if s.hitstop > 0.0 and not s.out:
			return true
	return false


## A pad gone: a CPU plays its place on.
func cpu_takes_over() -> void:
	if lost == null:
		return
	lost.cpu = Cpu.NORMAL
	bots[lost] = Cpu.new(Cpu.NORMAL)
	lost = null
	state = PAUSE
	by = first_human()
	sel = 0


func first_human() -> int:
	for s in seats:
		if s.cpu < 0:
			return s.device
	return -1


func pause(dev: int) -> void:
	was_state = state
	state = PAUSE
	by = dev
	sel = 0
	for s in seats:
		s.clear_inputs()
		s.running = false
	_physics(false)
	main.audio.pause_music(true)
	main.audio.play("tick", 0.5)


func resume() -> void:
	_physics(true)
	for s in seats:
		s.clear_inputs()
		s.running = not s.out
	pads.clear()
	if was_state == ROUND_OVER:
		state = ROUND_OVER
	else:
		_ready_state(450.0)
		for s in seats:
			s.running = false
		ready_t = 450.0
	main.audio.pause_music(false)


func _menu(b: String) -> void:
	var list := PAUSE_ITEMS if state == PAUSE else OVER_ITEMS
	match b:
		"up":
			sel = posmod(sel - 1, list.size())
			main.audio.play("move", 0.6)
		"down":
			sel = posmod(sel + 1, list.size())
			main.audio.play("move", 0.6)
		"b", "start":
			if state == PAUSE:
				resume()
		"a":
			main.audio.play("tick", 0.6)
			if state == OVER and t < 0.6:
				return
			match list[sel]:
				"RESUME": resume()
				"RESTART", "REMATCH":
					_physics(true)
					main.audio.stop_music()
					main._start_music()
					for s in seats:
						s.rounds = 0
					round_n = 0
					_round()
				"MENU":
					leave()
					main.go_menu()


## A pad came or went. One playing that goes stops the game until someone takes its place.
func _on_joy(device: int, connected: bool) -> void:
	if connected:
		return
	if state == LOBBY:
		var i := slot_of(device)
		if i > 0:
			slots[i] = {"kind": OFF, "device": -1, "cpu": 1, "level": 1}
		return
	var s := seat_of(device)
	if s == null or not active():
		return
	if state != PAUSE and state != LOST:
		pause(device)
	state = LOST
	lost = s
	s.device = -1


# -- the HUD ---------------------------------------------------------------------------------
func px_per_block() -> float:
	var v: BoardView = main.view
	return absf(v.on_screen(Vector3(0, 11, 0)).y - v.on_screen(Vector3(0, 10, 0)).y)


func label(s: Seat) -> String:
	return "P%d" % (s.index + 1) + ("  CPU %s" % CPU_NAMES[s.cpu] if s.cpu >= 0 else "")


func draw_hud(u: GameUI) -> void:
	if draw == null:
		return
	var v: BoardView = main.view
	var k := px_per_block() / GameUI.U
	for s in seats:
		var o := draw.origins[s.index]
		var top := v.on_screen(o + Vector3(0, 21.0, 0))
		var bot := v.on_screen(o + Vector3(0, -0.6, 0))
		var side := v.on_screen(o + Vector3(8.15, 20.7, 0))
		var c := TableDraw.color(s.index)
		var g := s.game
		# the tag over the well
		var tag := "P%d" % (s.index + 1)
		var fs := int(maxf(15.0, 30.0 * k))
		var w := GameUI.HEAVY.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 16 * k
		var r := Rect2(top.x - w * 0.5 - 4, top.y - fs - 8 * k, w + 8, fs + 6 * k)
		u.slab(r, c, 6 * k)
		u.txt(tag, top.x, r.end.y - 5 * k, fs, Color(0.05, 0.04, 0.04), 1, GameUI.HEAVY)
		if s.cpu >= 0:
			u.txt("CPU " + CPU_NAMES[s.cpu], r.end.x + 12 * k, r.end.y - 6 * k, int(fs * 0.62), u.hud_text(), 0, GameUI.SEMI, 6, u.hud_out())
		if table.kind == Table.VERSUS and main.settings.mp_rounds > 1:
			for i in main.settings.mp_rounds:
				var at := Vector2(r.position.x - 14 * k - i * 18 * k, r.get_center().y)
				u.draw_circle(at, 6.5 * k, Color(0, 0, 0, 0.6))
				u.draw_circle(at, 5.0 * k, c if i < s.rounds else Color(1, 1, 1, 0.18))
		# the score under it, on a plate
		var pa := v.on_screen(o + Vector3(-5.3, -1.0, 0.9))
		var pb := v.on_screen(o + Vector3(5.3, -3.1, 0.9))
		var ph := pb.y - pa.y
		var sc := u.num(roundi(g.score))
		u.count("mp%d" % s.index, sc, pa.x + ph * 0.3, pb.y - ph * 0.22, u.fit(sc, (pb.x - pa.x) * 0.56, int(ph * 0.78)), u.plate_col("ink"), 0)
		var lh := int(ph * 0.36)
		u.txt("LV %d" % g.level, pb.x - ph * 0.3, pa.y + ph * 0.44, lh, u.plate_col("dim"), 2)
		u.txt("%d LINES" % g.lines, pb.x - ph * 0.3, pa.y + ph * 0.82, lh, u.plate_col("dim"), 2)
		var hs := int(maxf(11.0, 17.0 * k))
		u.txt("HOLD", side.x, side.y, hs, u.hud_dim(), 1, GameUI.HEAVY, 5, u.hud_out())
		u.txt("NEXT", side.x, v.on_screen(o + Vector3(8.15, 15.0, 0)).y - 2, hs, u.hud_dim(), 1, GameUI.HEAVY, 5, u.hud_out())
		var mid := v.on_screen(o + Vector3(0, 10, 0))
		if s.out:
			u._extrude("OUT", mid.x, mid.y, int(84 * k), Color(1, 1, 1, 0.9), 4)
		elif s.armed():
			var pk := 0.5 + 0.5 * sin(u.t * 11.0)
			u.txt("SMASH ARMED", mid.x, v.on_screen(o + Vector3(0, 2.0, 0)).y, int(26 * k), Color(1, 0.4 + 0.3 * pk, 0.1), 1, GameUI.HEAVY, 6, Color(0.36, 0.06, 0.0))
		if s.chain >= 2:
			u.txt("CHAIN x%d" % s.chain, mid.x, v.on_screen(o + Vector3(0, 15.0, 0)).y, int(32 * k), u.col("hot"), 1, GameUI.HEAVY, 7)
		if state == ROUND_OVER and s == round_winner:
			u._extrude("WINS", mid.x, mid.y, int(90 * k), c, 5)
	var cx := u.size.x * 0.5
	var oy := (u.size.y - 800.0) * 0.5 if u.portrait else 0.0
	for s: Seat in pens:
		var p: Array = pens[s]
		p[0] += u.get_process_delta_time()
		if p[0] < 2.0:
			var mid := v.on_screen(draw.origins[s.index] + Vector3(0, 12, 0))
			u._extrude("TOPPED OUT", mid.x, mid.y, int(46 * k), u.col("hot", clampf((2.0 - p[0]) * 2.0, 0, 1)), 4)
			u.txt("-" + u.num(p[1]), mid.x, mid.y + 44 * k, int(36 * k), Color(1, 0.4, 0.3, clampf((2.0 - p[0]) * 2.0, 0, 1)), 1, GameUI.HEAVY, 7)
	if table.kind == Table.SCORE_ATTACK and state != OVER:
		var tl := GameUI.ftime(left_ms).substr(0, GameUI.ftime(left_ms).length() - 3)
		var w := GameUI.HEAVY.get_string_size(tl, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 40
		u.slab(Rect2(cx - w * 0.5, 2, w, 46), Color(0, 0, 0, 0.6), 8)
		u.txt(tl, cx, 40, 40, u.col("hot") if left_ms < 10000 else u.hud_text(), 1, GameUI.HEAVY)
	u._at(oy)
	match state:
		PLAY:
			if speed_t < 1.6:
				u._extrude("SPEED UP", cx, 120, int(64 * (1.0 + 0.5 * exp(-speed_t * 10.0))), u.col("hot", clampf((1.6 - speed_t) * 3.0, 0, 1)), 5)
		READY:
			var txt_ := "ROUND %d" % round_n if ready_t > 900 and table.kind == Table.VERSUS else "READY" if ready_t > 500 else "GO!"
			u._extrude(txt_, cx, 400, int(86 + 26 * fmod(ready_t, 500.0) / 500.0), u.col("accent"), 6)
		ROUND_OVER:
			if round_winner == null:
				u._extrude("DRAW", cx, 400, 96, u.col("accent"), 6)
		PAUSE:
			u._dim(0.55)
			u._extrude("PAUSED", cx, 300, 80, u.col("accent"), 6)
			u.txt("P%d has the menu" % ((seat_of(by).index + 1) if seat_of(by) else 1), cx, 344, 22, u.menu_col(), 1, GameUI.SEMI, 6, u.menu_out())
			_list(u, PAUSE_ITEMS, 420)
		LOST:
			u._dim(0.65)
			u._extrude("CONTROLLER LOST", cx, 320, 64, u.col("hot"), 5)
			if lost:
				u.txt("P%d: PRESS A ON A CONTROLLER TO PLAY ON" % (lost.index + 1), cx, 400, 30, u.menu_col(), 1, GameUI.HEAVY, 7, u.menu_out())
				u.txt("Y: A CPU TAKES OVER", cx, 446, 24, u.menu_col(), 1, GameUI.SEMI, 6, u.menu_out())
				u.hit(Rect2(cx - 200, 420, 400, 40), "key", "Y")
		OVER:
			u._dim(0.6)
			var wn := winner()
			u._extrude("P%d WINS" % (wn.index + 1), cx, 250, 96, TableDraw.color(wn.index), 6)
			var y := 330.0
			var place := 1
			for s in ranking():
				var line := "%d.  %s" % [place, label(s)]
				u.txt(line, cx - 220, y, 30, TableDraw.color(s.index), 0, GameUI.HEAVY, 7, u.menu_out())
				var right := ("%d ROUND%s   " % [s.rounds, "" if s.rounds == 1 else "S"] if table.kind == Table.VERSUS else "") + u.num(s.game.score)
				u.txt(right, cx + 260, y, 26, u.menu_col(), 2, GameUI.SEMI, 6, u.menu_out())
				y += 40
				place += 1
			_list(u, OVER_ITEMS, maxf(y + 50, 560))


func _list(u: GameUI, list: Array, y: float) -> void:
	var was: int = main.sel
	main.sel = sel
	u._items(list, u.size.x * 0.5, y, 58, 40, 1)
	main.sel = was


## The join screen, in the wizard.
func draw_lobby(u: GameUI) -> void:
	u.panel(Rect2(48, 104, minf(700, u.size.x - 60), 610))
	u.txt("PLAYERS", 84, 162, 40, u.col("accent"), 0, GameUI.HEAVY)
	u.txt("A on a controller to join  ·  B to leave", 300, 160, 20, u.col("text", 0.85), 0, GameUI.SEMI)
	if Touch.available():
		u.txt("more people: ◂ ▸ on a place for TOUCH (on this screen), or a controller each; up to %d" % max_players(), 84, 196, 18, u.col("hot"), 0, GameUI.SEMI)
	var y := 222.0
	var step := minf(58.0, 420.0 / (slots.size() + options().size()))
	var k := step / 64.0
	for i in slots.size():
		var s: Dictionary = slots[i]
		var on := i == cursor
		var c := TableDraw.color(i)
		u.hit(Rect2(74, y - 40 * k, 420, step), "lobby", i)
		if i > 0 or s.kind == HUMAN:
			u.hit(Rect2(500, y - 40 * k, 110, step), "ladj", [i, -1])
			u.hit(Rect2(610, y - 40 * k, 110, step), "ladj", [i, 1])
		u.slab(Rect2(74, y - 36 * k, 70, 50 * k), c, 8)
		u.txt("P%d" % (i + 1), 109, y, int(30 * k), Color(0.05, 0.04, 0.04), 1, GameUI.HEAVY)
		if on:
			u.slab(Rect2(160, y - 36 * k, 560, 50 * k), u.col("accent", 0.95), 8)
		var tc := u.on_accent() if on else u.col("text")
		var what: String = "—  PRESS A TO JOIN" if s.kind == OFF else device_name(s.device) if s.kind == HUMAN else "CPU  " + CPU_NAMES[s.cpu]
		u.txt(what, 180, y, int(28 * k), tc, 0, GameUI.HEAVY)
		if s.kind != OFF:
			u.txt("LEVEL %d" % s.level, 700, y, int(24 * k), tc, 2, GameUI.SEMI)
		y += step
	var i := slots.size()
	for o: Array in options():
		var on := i == cursor
		u.hit(Rect2(160, y - 40 * k, 340, step), "lobby", i)
		u.hit(Rect2(500, y - 40 * k, 110, step), "ladj", [i, -1])
		u.hit(Rect2(610, y - 40 * k, 110, step), "ladj", [i, 1])
		if on:
			u.slab(Rect2(160, y - 36 * k, 560, 50 * k), u.col("accent", 0.95), 8)
		var tc := u.on_accent() if on else u.col("text")
		u.txt(o[0], 180, y, int(24 * k), tc, 0, GameUI.HEAVY)
		u.txt(("◂  %s  ▸" % o[1]) if on else o[1], 700, y, int(24 * k), tc, 2, GameUI.SEMI)
		y += step
		i += 1
	u.txt("P1: up / down a place, left / right: nobody or a CPU and its level", 84, 660, 19, u.col("text", 0.8), 0, GameUI.SEMI)
	u.txt("each player: left / right on their own place is their start level", 84, 686, 19, u.col("text", 0.8), 0, GameUI.SEMI)


static func device_name(d: int) -> String:
	if d == KEYBOARD:
		return "KEYBOARD"
	if d == Touch.DEVICE:
		return "TOUCH"
	if Touch.is_touch(d):
		return "TOUCH, ON THIS SCREEN"
	var n := Input.get_joy_name(d).to_upper()
	if n.length() > 26:
		n = n.substr(0, 26) + "…"
	return n if n != "" else "CONTROLLER %d" % d
