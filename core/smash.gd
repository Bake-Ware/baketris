class_name Smash
extends RefCounted
## When the overdrive smash is armed. It arms each time the energy ENTERS OVERDRIVE and
## stays armed until a hard drop uses it. One per entry: the next entry counts only once
## the energy has clearly fallen out (below LEAVE, so a wobble on the line is not a new
## entry) and climbed back.

const ENTER := 0.75                # Energy.STEPS[2]
const LEAVE := 0.65

var inside := false
var armed := false
var entries := 0

func reset() -> void:
	inside = false
	armed = false
	entries = 0

## Feed it the energy every frame. True on the frame OVERDRIVE is entered.
func update(e: float, allowed: bool) -> bool:
	if not inside and e >= ENTER:
		inside = true
		entries += 1
		if allowed:
			armed = true
		return true
	if inside and e < LEAVE:
		inside = false
	return false

## A hard drop: true if this one is the smash (and it is spent).
func consume() -> bool:
	if not armed:
		return false
	armed = false
	return true
