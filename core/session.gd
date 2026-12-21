class_name Session
extends Node
## A game being played: the rules, the energy, the smash and the blasts in order, with
## no drawing and no sound. The view and the audio listen to its signals.

signal moved
signal rotated
signal held
signal hard_dropped(type: int, rot: int, x: int, from_y: int, to_y: int)
signal locked(info: Dictionary)          # cleared, rows, colors, spin, b2b, combo, pc, hard, level_up, landing
signal ended(win: bool)
signal energy_step(step: int, up: bool)
signal overdrive_entered(armed: bool)
signal smashed(info: Dictionary)         # type, rot, x, from, to, hit [[i, colour]], points
signal blast_started(kind: int, chain: int, centre: Vector2)
signal landing_row(info: Dictionary)      # row, colors, n (of this landing), chain
signal blast_landed(count: int, rows: int)
signal zen_topped
signal resumed_play                      # the piece is back after a blast
signal charge_moved(into: int, out: bool)  # a hold moved a banked OVERDRIVE: into the slot (BANK_METER: the meter's, BANK_BACK: the piece's own), out with the piece that came into play

const CHAIN_MAX := 5                     # blasts in a row at most: a landing that clears four or more sets off the next
const FORCE_UP := 0.16                   # how much harder each is than the one before
const CASCADE_STOP := 150.0              # the freeze before the next one
const SMASH_STOP := 190.0                # the hit's freeze: the piece dives through in this
const DROP_GAP := 120.0
enum { BANK_NONE, BANK_METER, BANK_BACK }

var game := Rules.new()
var energy := Energy.new()
var smash := Smash.new()
var blast := Blast.new()
var settings: Settings
var seed_ := 0
var running := false                     # false: paused, ready or over
var heat := 0
var hitstop := 0.0
var pending := {}                        # a blast waiting for the hitstop: kind, centre, fixed
var chain := 0
var stash := []                          # the next piece, held off while a blast flies
var soft_held := false
var grabbed := false                     # a finger holds the piece (touch): the view lifts it
var left_held := false
var right_held := false
var last_dir := 0
var charged := false
var das_t := 0.0
var arr_t := 0.0
var last_drop := -1000.0
var clock := 0.0
var last_level := 1
var smash_fixed := PackedInt32Array()
var flown := 0                           # blocks in the air
var landing_n := 0                       # rows this landing has cleared
var spent := false                       # a smash's blast is on: the meter it spent stays empty
var smashes := 0
var blasts := 0
var chain_max := CHAIN_MAX
## The banked OVERDRIVE. HOLD at a full meter puts its charge into the hold slot with the piece (the
## meter empties and charges again from nothing); that piece, swapped back into play, arrives armed:
## its next hard drop is the smash, which spends that charge and leaves the meter as it is. Held
## again, the charge goes back with it. Like a latched meter, a charge in play stays in play until a
## hard drop spends it (a piece that locks on its own hands it to the next). With the meter full too,
## two smashes are lined up: the one in play first. Lost when the game ends; only where the smash is on.
var bank := false                        # the piece in the hold slot carries a charge
var live := false                        # the piece in play does (from the slot)
var banks := 0                           # charges banked from the meter, this game


func _init(s: Settings = null) -> void:
	settings = s if s else Settings.new()
	game.listener = self


func _ready() -> void:
	add_child(blast)


func start(mode: int, seed_value: int) -> void:
	seed_ = seed_value
	blast.clear()
	game.reset(mode, seed_)
	energy.reset()
	smash.reset()
	pending = {}
	chain = 0
	stash = []
	heat = 0
	hitstop = 0.0
	landing_n = 0
	last_level = 1
	smashes = 0
	blasts = 0
	bank = false
	live = false
	banks = 0
	spent = false
	last_drop = -1000.0
	smash_fixed = PackedInt32Array()
	clear_inputs()
	running = false


func go() -> void:
	running = true
	if game.cur < 0 and stash.is_empty() and not busy():
		game.next_piece()


func clear_inputs() -> void:
	soft_held = false
	grabbed = false
	left_held = false
	right_held = false
	last_dir = 0
	charged = false


## Touch: the piece a column over, or a row down, as a finger takes it (the moves' own rules: a
## move that does not fit does not happen; a row down is a soft drop's, scored as one). Never a smash.
func nudge(dx: int) -> bool:
	return can_play() and game.shift(dx)


func step_down() -> bool:
	return can_play() and game.soft_step()


## A blast is on, or about to be: the piece is held off.
func busy() -> bool:
	return blast.used > 0 or not pending.is_empty()


func smash_allowed() -> bool:
	return settings.energy and (game.mode == Rules.BAKETRIS or game.mode == Rules.ZEN or settings.smash_all)


## The next hard drop is the smash: the piece in play carries a banked charge, or the meter is full.
func armed() -> bool:
	return smash_allowed() and (live or energy.full)


func can_play() -> bool:
	return running and not busy() and game.active()


# -- the frame --------------------------------------------------------------------------
func tick(dt: float) -> void:
	if not running or game.over:
		return
	clock += dt
	if busy():
		if game.mode == Rules.ULTRA or game.mode == Rules.SPRINT:
			game.time_ms += dt                    # a smash is no time out
		if hitstop > 0:
			hitstop -= dt
		elif not pending.is_empty():
			_start_blast()
	elif hitstop > 0:
		hitstop -= dt
	else:
		_das(dt)
		game.update(dt, soft_held, settings.sdf())
	if game.over:
		return
	_tick_energy(dt)


func _tick_energy(dt: float) -> void:
	if not settings.energy:
		if heat != 0:
			heat = 0
			energy_step.emit(0, false)
		return
	energy.update(dt, busy() or hitstop > 0)
	var entered := smash.update(energy.full, smash_allowed())
	var st := energy.step()
	if st != heat:
		var up := st > heat
		heat = st
		energy_step.emit(st, up)
	if entered:
		overdrive_entered.emit(smash.armed)


func _physics_process(dt: float) -> void:
	if not running or blast.used == 0:
		return
	blast.tick(dt, _row_full)
	if blast.done:
		_blast_over()


func _das(dt: float) -> void:
	var d := last_dir
	if (d == -1 and not left_held) or (d == 1 and not right_held):
		d = 0
	if d == 0:
		return
	das_t += dt
	if das_t < settings.das:
		return
	var arr := settings.arr()
	if not charged:
		charged = true
		arr_t = 0.0
		if arr == 0:
			while game.shift(d):
				pass
		else:
			game.shift(d)
		return
	if arr == 0:
		while game.shift(d):
			pass
		return
	arr_t += dt
	while arr_t >= arr:
		arr_t -= arr
		if not game.shift(d):
			arr_t = 0.0
			break


# -- input ------------------------------------------------------------------------------
func press(a: String) -> void:
	var play := can_play()
	match a:
		"left":
			left_held = true
			last_dir = -1
			das_t = 0.0
			charged = false
			if play:
				game.shift(-1)
		"right":
			right_held = true
			last_dir = 1
			das_t = 0.0
			charged = false
			if play:
				game.shift(1)
		"soft":
			soft_held = true
		"hard":
			if play and clock - last_drop > DROP_GAP:
				last_drop = clock
				drop()
		"cw":
			if play:
				game.rotate(1)
		"ccw":
			if play:
				game.rotate(-1)
		"180":
			if play:
				game.rotate(2)
		"hold":
			if play:
				hold()


func release(a: String) -> void:
	match a:
		"left":
			left_held = false
			if last_dir == -1:
				last_dir = 1 if right_held else 0
				das_t = 0.0
				charged = false
		"right":
			right_held = false
			if last_dir == 1:
				last_dir = -1 if left_held else 0
				das_t = 0.0
				charged = false
		"soft":
			soft_held = false


## HOLD, and the banked charge with it: the piece going into the slot takes its own charge back, or
## (at a full meter, where the smash is on) the meter's; the one coming out brings the slot's.
func hold() -> void:
	if not game.active() or game.hold_used:
		return
	var into := BANK_BACK if live else BANK_METER if energy.full and smash_allowed() else BANK_NONE
	var out := bank and game.hold >= 0
	game.do_hold()
	bank = into != BANK_NONE
	live = out
	if into == BANK_METER:
		banks += 1
		energy.spend()                       # the meter starts again from nothing
		smash.update(false, smash_allowed())
	if into != BANK_NONE or out:
		charge_moved.emit(into, out)


## A hard drop, or the smash if it is armed: the charge in play first, then the meter's.
func drop() -> void:
	if not game.active():
		return
	if live and smash_allowed():
		live = false
		_smash(false)
		return
	if settings.energy and energy.full and smash_allowed():
		smash.armed = true
		smash.consume()
		_smash(true)
		return
	var was_full := settings.energy and energy.full
	if was_full:
		energy.release()                         # no smash here: the drop only lets the meter go
	game.hard_drop()


## meter: the meter's charge (it empties); else a banked one (the meter is not touched).
func _smash(meter := true) -> void:
	var res: Dictionary = game.smash_drop()
	smashes += 1
	if meter:
		energy.spend()
	spent = true                             # either way its blast feeds no meter
	var cells: PackedInt32Array = res.cells
	var cx := 0.0
	for i in cells:
		cx += Blast.cell_pos(i).x / cells.size()
	hitstop = SMASH_STOP
	chain = 0
	pending = {"kind": Blast.SMASH, "centre": Vector2(cx, 0.0), "fixed": cells}


# -- the blasts -------------------------------------------------------------------------
func _start_blast() -> void:
	var kind: int = pending.kind
	var centre: Vector2 = pending.centre
	smash_fixed = pending.fixed
	pending = {}
	if kind != Blast.SOFT:
		if stash.is_empty() and game.cur >= 0:
			stash = [game.cur, game.rot, game.px, game.py]
			game.cur = -1
		chain += 1
		blasts += 1
		if settings.energy and not spent:
			energy.blast()
	var max_t := Blast.T_SOFT if kind == Blast.SOFT else Blast.T_MAX if chain <= 1 else Blast.T_CASCADE
	landing_n = 0
	flown = game.blocks() - smash_fixed.size()
	blast.start(game, centre, hash([seed_, game.pieces, chain]), kind, max_t, smash_fixed, 1.0 + FORCE_UP * maxi(0, chain - 1), 0 if chain < 2 else chain)
	blast_started.emit(kind, chain, centre)
	if blast.used == 0:
		_blast_over()


## A row the landing has filled: it goes while the rest are still coming down.
func _row_full(r: int) -> void:
	var cols := game.grid.slice(r * Rules.W, r * Rules.W + Rules.W)
	game.landing_row(r, maxi(1, chain))
	landing_n += 1
	landing_row.emit({"row": r, "colors": cols, "n": landing_n, "chain": chain})


func _blast_over() -> void:
	if blast.kind == Blast.SOFT:
		blast.clear()
		blast_landed.emit(0, 0)
		game.zen_restack()
		resumed_play.emit()
		return
	blast.clear()
	smash_fixed = PackedInt32Array()
	blast_landed.emit(flown, landing_n)
	game.landing_done(landing_n, maxi(1, chain))      # may set pending again: a cascade
	if game.over or not pending.is_empty():
		return
	chain = 0
	spent = false
	if not stash.is_empty():
		var p := stash
		stash = []
		game.cur = p[0]
		game.rot = p[1]
		game.px = p[2]
		game.py = p[3]
		game.grav_acc = 0.0
		game.lock_timer = 0.0
		if not game.fits(game.cur, game.rot, game.px, game.py):
			game.buried()
	else:
		game.next_piece()
	if not game.over and not game.topped:
		resumed_play.emit()


# -- what the rules say -----------------------------------------------------------------
func on_move() -> void:
	moved.emit()

func on_rotate() -> void:
	rotated.emit()

func on_hold() -> void:
	held.emit()

func on_hard_drop(t: int, r: int, x: int, from: int, to: int) -> void:
	hard_dropped.emit(t, r, x, from, to)

func on_smash(t: int, r: int, x: int, from: int, to: int, hit: Array) -> void:
	smashed.emit({"type": t, "rot": r, "x": x, "from": from, "to": to, "hit": hit,
		"points": Rules.SMASH_POINTS * game.level * hit.size()})

func on_lock(cleared: int, rows: Array[int], spin: int, b2b: bool, combo: int, pc: bool, hard: bool) -> void:
	var landing := chain > 0
	if settings.energy:
		if not landing:
			energy.piece(hard)
		if (cleared or spin) and not spent:
			energy.clear(cleared, spin, b2b, combo, pc)
	if cleared >= 4:
		hitstop = CASCADE_STOP if landing else 230.0
		if (game.mode == Rules.BAKETRIS or game.mode == Rules.ZEN) and chain < chain_max:
			var cy := 0.0
			for r in rows:
				cy += (r + 0.5) / rows.size()
			if rows.is_empty():
				cy = 1.5                           # a cascade: from the floor up
			pending = {"kind": Blast.BAKETRIS, "centre": Vector2(0, cy), "fixed": PackedInt32Array()}
	elif cleared > 0 and not landing:
		hitstop = 120.0 if spin == 2 else 35.0 + 20 * cleared
	var up := game.level != last_level
	last_level = game.level
	locked.emit({"cleared": cleared, "rows": rows, "colors": game.clear_colors if cleared else [], "spin": spin,
		"b2b": b2b, "combo": combo, "pc": pc, "hard": hard, "level_up": up, "landing": landing,
		"cascade": landing and cleared >= 4, "chain": chain})

func on_end(win: bool) -> void:
	running = false
	bank = false                             # a banked charge goes with the game
	live = false
	clear_inputs()
	ended.emit(win)

func on_topout() -> void:
	var fixed := PackedInt32Array()
	pending = {"kind": Blast.SOFT, "centre": Vector2(0, 8), "fixed": fixed}
	hitstop = 250.0
	chain = 0
	spent = false
	stash = []
	zen_topped.emit()
