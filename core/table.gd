class_name Table
extends Node
## A table of players (2 to 8), each a Seat with a well of their own, and the blasts between
## them: a 4-line clear's blast is a shock that throws the neighbours' stacks too (the wells
## next to it hard, the next ones lightly) and sends some of its own blocks over the walls into
## theirs. One such throw at a time (blasts that are ready together go together); a landing
## that clears four sets off the next, to CHAIN_MAX in all.

signal blasted(origin: Seat, kind: int, hits: Array, sent: Dictionary, chain: int)   # hits [[seat, strength]]
signal episode_over

enum { NEIGHBOURS, EVERYONE, OFF }        # BLAST REACH
enum { VERSUS, SCORE_ATTACK }
const STRONG := 1.0
const LIGHT := 0.45
const STRONG_ROWS := 6                   # rows from the top of a stack a hard hit throws (the rest only shakes)
const LIGHT_ROWS := 2
const SEND := 0.12                       # of the blaster's blocks, the share that goes over (VERSUS: with all the rows it cleared)
const SEND_SMASH := 0.0
const SEND_SA := 0.10                    # in SCORE ATTACK it is play, not attack
const CHAIN_MAX := 4                     # throws in a row, across the whole table
const OVERTIME := 90.0                   # VERSUS: s into a round, everyone's level starts going up...
const OVERTIME_STEP := 10.0              # ... one level every so often, so that a round ends
const LOCK_MIN := 150.0                  # ms: and at the top speed the time to place a piece shrinks to this

var seats: Array[Seat] = []
var blast := TableBlast.new()
var layout: Array = []                   # [col, row] of each seat
var reach := NEIGHBOURS
var kind := VERSUS
var chain := 0
var involved: Array[Seat] = []
var queue: Array = []                    # [seat, kind, centre, fixed, chain, the cleared rows' colours]
var episodes := 0
var longest_hold := 0.0                  # s: the longest any player was out of play for one throw
var _hold_t := 0.0
var running := false
var round_t := 0.0
var speedups := 0


func _ready() -> void:
	add_child(blast)


## Seats at their places: [col, row] each; their wells spacing apart (or at xs, if given).
func seat(players: Array[Seat], places: Array, spacing: float, xs := []) -> void:
	for s in seats:
		if s.get_parent() == self:
			remove_child(s)
	seats = players
	layout = places
	var origins := []
	var games := []
	for i in seats.size():
		var s: Seat = seats[i]
		s.index = i
		s.table = self
		if s.get_parent() == null:
			add_child(s)
		origins.append(Vector2(xs[i] if i < xs.size() else places[i][0] * spacing, places[i][1]))
		games.append(s.game)
	blast.configure(origins, games)


func start_round(mode: int, seed_: int) -> void:
	blast.clear()
	round_t = 0.0
	speedups = 0
	chain = 0
	involved = []
	queue = []
	for s in seats:
		s.start(mode, seed_)
		s.game.endless = kind == SCORE_ATTACK


## A frame of the round's time. True when overtime puts everyone's level up.
func advance(dt: float) -> bool:
	round_t += dt
	if kind != VERSUS or round_t <= OVERTIME + speedups * OVERTIME_STEP:
		return false
	speedups += 1
	for s in seats:                          # one up from where each is; past 20, less time to place
		if s.game.level >= 20:
			s.game.lock_ms = maxf(LOCK_MIN, s.game.lock_ms - 50.0)
		s.game.start_level = mini(20, maxi(s.game.start_level, s.game.level) + 1)
		s.game.level = s.game.start_level
	return true


## How far apart two seats are: 1 next to each other (or one above the other), 2 one between.
func distance(a: Seat, b: Seat) -> int:
	var pa: Array = layout[a.index]
	var pb: Array = layout[b.index]
	return maxi(absi(pa[0] - pb[0]), absi(pa[1] - pb[1]))


func alive() -> Array[Seat]:
	return seats.filter(func(s: Seat) -> bool: return not s.out)


## A seat's blast is ready (its freeze is over).
func blast_from(s: Seat, k: int, centre: Vector2, fixed: PackedInt32Array, ch: int, cleared := []) -> void:
	queue.append([s, k, centre, fixed, ch, cleared])


func _physics_process(dt: float) -> void:
	if not blast.done:
		_hold_t += dt
		blast.tick(dt, _row_full)
		if blast.done:
			_over()
		return
	if not queue.is_empty():
		_begin()


## Everything that is ready goes at once.
func _begin() -> void:
	var throws := {}                         # seat index -> throw
	var strength := {}                       # seat -> the hardest hit it takes
	chain = 0
	involved = []
	var hits_of := []
	for q: Array in queue:
		var s: Seat = q[0]
		var k: int = q[1]
		chain = maxi(chain, q[4])
		throws[s.index] = {"well": s.index, "kind": k, "centre": q[2], "fixed": q[3], "force": 1.0 + Session.FORCE_UP * maxi(0, q[4] - 1), "rows": 0, "over": {}}
		s.chain = mini(s.chain, CHAIN_MAX)
		involved.append(s)
		var hits := []
		if reach != OFF:
			for o: Seat in alive():
				if o == s:
					continue
				var d := distance(s, o)
				var st := 0.0
				if k == Blast.SMASH:
					st = LIGHT if d == 1 or reach == EVERYONE else 0.0
				else:
					st = STRONG if d == 1 else LIGHT if d == 2 or reach == EVERYONE else 0.0
				if st > 0.0:
					hits.append([o, st])
					strength[o] = maxf(strength.get(o, 0.0), st)
		hits_of.append([s, k, hits, q[5] if q.size() > 5 else []])
	queue = []
	# what goes over: a share of each blaster's blocks, to the wells next to it in its row
	var sent := {}
	for h: Array in hits_of:
		var s: Seat = h[0]
		var share := SEND if kind == VERSUS else SEND_SA
		if h[1] == Blast.SMASH:
			share = SEND_SMASH
		var to := []
		for hit: Array in h[2]:
			var o: Seat = hit[0]
			if hit[1] >= STRONG and layout[o.index][1] == layout[s.index][1] and not throws.has(o.index):
				to.append(o)
		var n := int(roundf(s.game.blocks() * share))
		var rows: Array = h[3] if kind == VERSUS else []     # VERSUS: the cleared rows fly too, all of them over
		if to.is_empty() or n + rows.size() == 0:
			continue
		var over := {}
		for j in n + rows.size():
			var o: Seat = to[j % to.size()]
			over[o.index] = over.get(o.index, 0) + 1
		throws[s.index].over = over
		throws[s.index].extra = rows
		sent[s] = over
	for o: Seat in strength:
		if throws.has(o.index):
			continue
		o.hold_piece()
		o.chain = chain
		involved.append(o)
		var side := 0.0
		for h: Array in hits_of:
			side += signf(float(layout[o.index][0] - layout[(h[0] as Seat).index][0]))
		throws[o.index] = {"well": o.index, "kind": Blast.BAKETRIS, "centre": Vector2(0, 10), "force": 0.55 * strength[o], "side": clampf(side, -1, 1),
			"rows": STRONG_ROWS if strength[o] >= STRONG else LIGHT_ROWS, "over": {}}
	for h: Array in hits_of:
		blasted.emit(h[0], h[1], h[2], sent.get(h[0], {}), chain)
	episodes += 1
	_hold_t = 0.0
	blast.start(throws.values(), hash([episodes, chain]))
	if blast.done:
		_over()


func _row_full(w: int, r: int) -> void:
	seats[w].table_row(r, maxi(1, chain))


func _over() -> void:
	longest_hold = maxf(longest_hold, _hold_t)
	var was := involved
	involved = []
	blast.clear()
	for s in was:
		s.table_done(chain)
	episode_over.emit()


## A seat that lost blocks it never got back (none, by the rules): the table's count.
func blocks() -> int:
	var n := 0
	for s in seats:
		n += s.game.blocks()
	for k in blast.used:
		if blast.state[k] == TableBlast.FLY:
			n += 1
	return n
