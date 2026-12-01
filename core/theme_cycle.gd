class_name ThemeCycle
extends RefCounted
## Which theme is on: the picked one, or another each game or every ten lines, from all of them,
## the favourites or one group, in order or shuffled (every theme of those once before any comes
## again, and never the same twice running).

enum { OFF, EACH_GAME, EVERY_10 }
const LABELS := ["OFF", "EACH GAME", "EVERY 10 LINES"]
const ORDERS := ["IN ORDER", "SHUFFLE"]

var count := 1
var pool: Array = []               # the themes it goes through; empty: all
var rng := RandomNumberGenerator.new()
var bag: Array[int] = []
var mark := 0                      # tens of lines already answered for


func _init(n: int) -> void:
	count = n
	rng.randomize()


func themes() -> Array:
	return range(count) if pool.is_empty() else pool


func use(p: Array) -> void:
	if p != pool:
		pool = p.duplicate()
		bag.clear()


func next(cur: int, shuffle: bool) -> int:
	var all := themes()
	if all.size() < 2:
		return cur if all.is_empty() else all[0]
	if not shuffle:
		bag.clear()
		for t: int in all:             # the next up from this one, whether it is one of them or not
			if t > cur:
				return t
		return all[0]
	bag = bag.filter(func(t: int) -> bool: return t != cur)
	if bag.is_empty():
		for t: int in all:
			if t != cur:
				bag.append(t)
		for i in range(bag.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var v := bag[i]
			bag[i] = bag[j]
			bag[j] = v
	return bag.pop_back()


## A new game: the theme it starts in. One just picked by hand is the first whatever the cycle.
func start(mode: int, picked: int, cur: int, shuffle: bool, fresh := false) -> int:
	mark = 0
	if fresh:
		return picked
	match mode:
		EACH_GAME: return next(cur, shuffle)
		EVERY_10: return cur
	return picked


## The lines so far, after each clear: true once for each ten passed (a blast can pass two).
func lines(mode: int, total: int) -> bool:
	var m := total / 10
	if m <= mark:
		return false
	mark = m
	return mode == EVERY_10
