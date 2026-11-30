class_name Energy
extends RefCounted
## The player's energy (energy.py): pieces placed a second drive it, other inputs add a
## little, clears lift it at once. Four steps the music layers and the effects follow.

const TAU_ := 2.0
const INPUT_TAU := 1.2
const FLOOR := 0.5
const SPAN := 2.0
const INPUT_FLOOR := 2.5
const INPUT_GAIN := 0.04
const PUSH := 0.075
const ATTACK := 2.0
const DECAY := 0.17
const STEPS := [0.25, 0.5, 0.75]
const NAMES := ["", "CHARGED", "SURGING", "OVERDRIVE"]

var e := 0.0
var pps := 0.0
var aps := 0.0
var pending := 0.0
var pieces := 0

func reset() -> void:
	e = 0.0
	pps = 0.0
	aps = 0.0
	pending = 0.0
	pieces = 0

func act(weight := 1.0) -> void:
	pending += weight

func piece() -> void:
	pieces += 1
	boost(PUSH)

func boost(x: float) -> void:
	e = minf(1.0, e + x)

func clear(cleared: int, spin: int, b2b: bool, combo: int, pc: bool) -> void:
	var x: float = [0.0, 0.04, 0.07, 0.10, 0.22][mini(cleared, 4)]
	if spin:
		x += 0.08
	if b2b:
		x += 0.06
	if combo > 0:
		x += 0.025 * mini(combo, 6)
	if pc:
		x += 0.25
	boost(x)

func update(dt_ms: float) -> void:
	var s := maxf(0.0, dt_ms) / 1000.0
	pps = pps * exp(-s / TAU_) + pieces / TAU_
	aps = aps * exp(-s / INPUT_TAU) + pending / INPUT_TAU
	pieces = 0
	pending = 0.0
	var target := clampf((pps - FLOOR) / SPAN + maxf(0.0, aps - INPUT_FLOOR) * INPUT_GAIN, 0.0, 1.0)
	if target > e:
		e = minf(target, e + ATTACK * s)
	else:
		e = maxf(target, e - DECAY * s)

func step() -> int:
	var n := 0
	for t: float in STEPS:
		if e >= t:
			n += 1
	return n
