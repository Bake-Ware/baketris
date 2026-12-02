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


func _ready() -> void:
	chain_max = Table.CHAIN_MAX          # no blast of its own: the table's


func _physics_process(_dt: float) -> void:
	pass


func busy() -> bool:
	return waiting or not pending.is_empty() or soft_t >= 0.0


func start(mode: int, seed_value: int) -> void:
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
	pending = {}
	if kind == Blast.SOFT:
		soft_t = 0.0
		penalties += 1
		var cost := maxi(game.score / 5, 1000)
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
	table.blast_from(self, kind, centre, fixed, chain)


## The table is about to throw this well's blocks: the piece waits.
func hold_piece() -> void:
	if stash.is_empty() and game.cur >= 0:
		stash = [game.cur, game.rot, game.px, game.py]
		game.cur = -1
	waiting = true
	landing_n = 0
	flown = game.blocks() - smash_fixed.size()


## A row of this well the landing has filled.
func table_row(r: int, ch: int) -> void:
	var cols := game.grid.slice(r * Rules.W, r * Rules.W + Rules.W)
	game.landing_row(r, maxi(1, ch))
	landing_n += 1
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
