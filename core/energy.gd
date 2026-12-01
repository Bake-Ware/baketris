class_name Energy
extends RefCounted
## The player's energy, 0 to 1. Every piece adds some, quicker pieces and forced drops a
## little more, clears by their kind; gains shrink toward the top. A pause after the last
## gain, then it drains, slowly at first. Full is OVERDRIVE: it latches, no drain, until a
## hard drop spends it (the smash) or lets it go.
## Every number is here. tests/test_modes.gd holds it to: about 1 piece a second dropped
## fills it in 25-35 s, 1.5 in 12-18 s, 0.5 settles round CHARGED and never fills.

const LOCK := 0.038                # a piece that locks on its own
const DROP := 0.049                # a piece forced down (hard drop)
const PACE_POW := 0.80             # how much pace counts: a gain is x (pieces a second) ^ this...
const PACE_MIN := 0.45             # ...but at least this
const PACE_MAX := 1.9              # ...and at most this
const PACE_FIRST := 1.0            # the pace taken for the first piece of a game
const CLEARS := [0.0, 0.026, 0.052, 0.085, 0.20]   # 0-4 lines (x the pace, as a piece's is)
const SPIN := 0.07                 # a T-spin
const B2B := 0.05                  # back-to-back
const COMBO := 0.018               # each step of a combo...
const COMBO_MAX := 6               # ...up to this many
const ALL_CLEAR := 0.20            # the well emptied
const BLAST := 0.12                # a BAKETRIS blast going off
const TOP_SLOW := 0.62             # how much smaller gains are at the very top (0.62: 38 % of what they are at the bottom)
const HOLD := 1.5                  # s after the last gain before it drains
const DRAIN_0 := 0.030             # a second, as the drain starts...
const DRAIN_UP := 0.070            # ...and how much faster it gets each second...
const DRAIN_MAX := 0.24            # ...up to this
const RELEASED_UNDER := 0.75       # let go without a smash: it takes no gains until it has drained under this
const STEPS := [0.25, 0.55, 1.0]   # CHARGED, SURGING; full is OVERDRIVE
const NAMES := ["", "CHARGED", "SURGING", "OVERDRIVE"]

var e := 0.0
var full := false                  # latched: OVERDRIVE
var released := false              # let go at full: draining, taking nothing
var idle := 0.0                    # s since the last gain
var since_piece := -1.0            # s since the last piece (-1: none yet)
var pace_x := 1.0                  # what the last piece's pace made of its gain


func reset() -> void:
	e = 0.0
	full = false
	released = false
	idle = 0.0
	since_piece = -1.0
	pace_x = 1.0


## A gain: less of it the higher the meter is.
func gain(x: float) -> void:
	if full or released or x <= 0.0:
		return
	idle = 0.0
	e += x * (1.0 - TOP_SLOW * e)
	if e >= 1.0:
		e = 1.0
		full = true


## A piece has locked: hard, if it was forced down.
func piece(hard: bool) -> void:
	var pace := PACE_FIRST
	if since_piece >= 0.0:
		pace = 1.0 / maxf(since_piece, 0.05)
	since_piece = 0.0
	pace_x = clampf(pow(pace, PACE_POW), PACE_MIN, PACE_MAX)
	gain((DROP if hard else LOCK) * pace_x)


func clear(cleared: int, spin: int, b2b: bool, combo: int, pc: bool) -> void:
	var x: float = CLEARS[mini(cleared, 4)]
	if spin:
		x += SPIN
	if b2b:
		x += B2B
	if combo > 0:
		x += COMBO * mini(combo, COMBO_MAX)
	if pc:
		x += ALL_CLEAR
	gain(x * pace_x)


func blast() -> void:
	gain(BLAST)


## The smash: all of it.
func spend() -> void:
	e = 0.0
	full = false
	released = false
	idle = 0.0


## A hard drop at full with no smash to use: it starts to drain (after the hold).
func release() -> void:
	if full:
		full = false
		released = true
		idle = 0.0


## held: the piece is held off (a blast is flying): no time passes for the meter.
func update(dt_ms: float, held := false) -> void:
	if held:
		return
	var s := maxf(0.0, dt_ms) / 1000.0
	if since_piece >= 0.0:
		since_piece += s
	var was := idle
	idle += s
	if full or e <= 0.0 or idle <= HOLD:
		return
	var from := maxf(was, HOLD)
	var rate := minf(DRAIN_MAX, DRAIN_0 + DRAIN_UP * ((from + idle) * 0.5 - HOLD))
	e = maxf(0.0, e - rate * (idle - from))
	if released and e < RELEASED_UNDER:
		released = false


func step() -> int:
	if full:
		return 3
	return 2 if e >= STEPS[1] else 1 if e >= STEPS[0] else 0
