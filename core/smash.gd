class_name Smash
extends RefCounted
## When the overdrive smash is armed: while the meter is full (latched) and the mode allows it.

var inside := false                # the meter was full at the last update
var armed := false
var entries := 0

func reset() -> void:
	inside = false
	armed = false
	entries = 0

## Every frame. True on the frame OVERDRIVE is entered.
func update(full: bool, allowed: bool) -> bool:
	armed = full and allowed
	var entered := full and not inside
	inside = full
	if entered:
		entries += 1
	return entered

## A hard drop: true if this one is the smash (and it is spent).
func consume() -> bool:
	if not armed:
		return false
	armed = false
	inside = false
	return true
