class_name JavaRandom
extends RefCounted
## java.util.Random, bit for bit (the 48-bit LCG and nextInt's rejection loop),
## so a seed deals the same bags as Game.java.

const MULT := 0x5DEECE66D
const MASK := (1 << 48) - 1
var seed_: int

func _init(s: int = 0) -> void:
	seed_ = (s ^ MULT) & MASK

func _next(bits: int) -> int:
	seed_ = (seed_ * MULT + 0xB) & MASK      # wraps at 64 bits; the low 48 are exact
	return seed_ >> (48 - bits)              # only ever asked for 31 bits or fewer here

func next_int(bound: int) -> int:
	if bound & -bound == bound:
		return (bound * _next(31)) >> 31
	while true:
		var bits := _next(31)
		var val := bits % bound
		if bits - val + (bound - 1) < (1 << 31):
			return val
	return 0
