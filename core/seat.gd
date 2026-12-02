class_name Seat
extends Session
## One player at a table: a Session whose blasts the table throws (with the neighbours' stacks,
## and over the walls), and whose piece the table holds off while blocks are in the air.

signal knocked_out
signal soft_cleared                      # SCORE ATTACK: topped out, the stack cleared away

var table: Node                          # the Table
var index := 0
var cpu := -1                            # its level (Cpu.EASY...), or -1: a person
var device := -1                         # the pad it plays on (-2 the keyboard)
var out := false                         # knocked out this round
var waiting := false                        # the table has blocks of its in the air
var hit_n := 0                           # rows its landing has cleared (as landing_n)
var rounds := 0
var place := 0                           # where it finished the round (1 the winner)
var soft_t := -1.0
var penalties := 0
var last_cost := 0                        # what the last top-out cost (SCORE ATTACK)
var base_level := 1                      # the level it starts each round at
var landed_colors := []                  # the rows its landing has cleared, their colours (the next blast throws them)


func _ready() -> void:
	chain_max = Table.CHAIN_MAX          # no blast of its own: the table's


func _physics_process(_dt: float) -> void:
	pass


## A 4-line clear: its rows' blocks go with the blast (at a table they fly at the neighbours).
func on_lock(cleared: int, rows: Array[int], spin: int, b2b: bool, combo: int, pc: bool, hard: bool) -> void:
	var cols := []
	if cleared >= 4:
		if chain > 0:
			cols = landed_colors
		else:
			for r: PackedByteArray in game.clear_colors:
				cols.append_array(Array(r))
	landed_colors = []
	super.on_lock(cleared, rows, spin, b2b, combo, pc, hard)
	if not pending.is_empty() and pending.kind == Blast.BAKETRIS:
		pending.cleared = cols


func busy() -> bool:
	return waiting or not pending.is_empty() or soft_t >= 0.0


func start(mode: int, seed_value: int) -> void:
	game.own_level = true
	game.start_level = base_level        # (overtime moved it on last round)
	game.lock_ms = Rules.LOCK_MS
	super.start(mode, seed_value)
	out = false
	waiting = false
	soft_t = -1.0
	hit_n = 0
	place = 0


func tick(dt: float) -> void:
	if soft_t >= 0.0:                    # topped out in SCORE ATTACK: the stack fades, then play goes on
		soft_t += dt
		if soft_t >= Blast.T_SOFT * 1000.0:
			soft_t = -1.0
			pending = {}
			game.zen_restack()
			resumed_play.emit()
		return
	super.tick(dt)


## The blast is the table's.
func _start_blast() -> void:
	var kind: int = pending.kind
	var centre: Vector2 = pending.centre
	var fixed: PackedInt32Array = pending.fixed
	var cleared: Array = pending.get("cleared", [])
	pending = {}
	if kind == Blast.SOFT:
		soft_t = 0.0
		penalties += 1
		var cost := mini(game.score, maxi(game.score / 5, 1000))
		last_cost = cost
		game.score = maxi(0, game.score - cost)
		game.grid.fill(0)
		blast_started.emit(kind, 1, centre)
		soft_cleared.emit()
		return
	smash_fixed = fixed
	hold_piece()
	chain += 1
	blasts += 1
	if settings.energy and not spent:
		energy.blast()
	blast_started.emit(kind, chain, centre)
	table.blast_from(self, kind, centre, fixed, chain, cleared)


## The table is about to throw this well's blocks: the piece waits.
func hold_piece() -> void:
	if stash.is_empty() and game.cur >= 0:
		stash = [game.cur, game.rot, game.px, game.py]
		game.cur = -1
	waiting = true
	landing_n = 0
	landed_colors = []
	flown = game.blocks() - smash_fixed.size()


## A row of this well the landing has filled.
func table_row(r: int, ch: int) -> void:
	var cols := game.grid.slice(r * Rules.W, r * Rules.W + Rules.W)
	game.landing_row(r, maxi(1, ch))
	landing_n += 1
	landed_colors.append_array(Array(cols))
	landing_row.emit({"row": r, "colors": cols, "n": landing_n, "chain": ch})


## Everything is down: as a blast's end (maybe a 4-line landing: the next blast).
func table_done(ch: int) -> void:
	waiting = false
	smash_fixed = PackedInt32Array()
	blast_landed.emit(flown, landing_n)
	chain = ch
	game.landing_done(landing_n, maxi(1, ch))
	landing_n = 0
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
		while game.py < Rules.VIS + 1 and not game.fits(game.cur, game.rot, game.px, game.py):
			game.py += 1                     # blocks came down where it was: it is lifted clear (out only if the top is shut)
		if not game.fits(game.cur, game.rot, game.px, game.py):
			game.buried()
	elif game.cur < 0:
		game.next_piece()
	if not game.over and not game.topped:
		resumed_play.emit()


func on_end(win: bool) -> void:
	super.on_end(win)
	if not win:
		out = true
		knocked_out.emit()
