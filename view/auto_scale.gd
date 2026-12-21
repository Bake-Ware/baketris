class_name AutoScale
extends RefCounted
## RENDER SCALE AUTO: how much of the screen's size the 3D is drawn at, from what frames take. Down at
## once when the GPU comes near the budget (before frames are missed), as far as it needs to; up again
## slowly, a small step at a time, only while that would still leave room. Steps of a twentieth: too small
## to be seen changing, and seconds apart. Holds no engine state (tests/test_scale.gd plays GPUs to it).

const LOW := 0.5
const STEP := 0.05
const DOWN_S := 0.5                # s it looks at before going down
const UP_S := 2.5                  # ... and up
const HIGH := 0.82                 # of the budget: more than this and frames will soon be missed
const AIM := 0.68                  # where it goes down to
const ROOM := 0.62                 # it goes up only if the next step would still be under this

var scale := 0.8
var top := 1.0
var miss := true                   # missed frames count too (a phone; a desktop's may be another program's)
var dts := PackedFloat32Array()
var gpus := PackedFloat32Array()
var t := 0.0
var calm := 0.0
var burnt := 0.0                   # s it will not go up: the last step up had to be taken back
var last_up := 99.0


func _init(from := 0.8, misses := true) -> void:
	scale = from
	miss = misses


## One frame: s it took, ms of the GPU (0: not known), ms there are for one. True when scale has changed.
func frame(dt: float, gpu: float, budget: float) -> bool:
	t += dt
	last_up += dt
	burnt = maxf(0.0, burnt - dt)
	dts.append(dt * 1000.0)
	gpus.append(gpu)
	if t < DOWN_S or dts.size() < 12:
		return false
	var d := dts.duplicate()
	var g := gpus.duplicate()
	d.sort()
	g.sort()
	var f := d[d.size() / 2]
	var u := g[int(g.size() * 0.8)]
	var span := t
	t = 0.0
	dts.clear()
	gpus.clear()
	var over := u > budget * HIGH
	var late := miss and f > budget * 1.12 and (u <= 0.0 or u > budget * 0.5)        # (late, and it may be the GPU)
	if over or late:
		calm = 0.0
		if scale <= LOW + 0.001:
			return false
		var k := sqrt(budget * AIM / u) if over else 0.9                # what is drawn goes with the square
		if last_up < 8.0:
			burnt = 30.0
		scale = maxf(LOW, minf(scale - STEP, floorf(scale * k / STEP) * STEP))
		return true
	var next := minf(top, scale + STEP)
	var room := u > 0.0 and u * pow(next / scale, 2.0) < budget * ROOM or u <= 0.0 and f < budget * 1.03
	if room and scale < top - 0.001 and burnt <= 0.0:
		calm += span
		if calm >= UP_S:
			calm = 0.0
			last_up = 0.0
			scale = next
			return true
	else:
		calm = 0.0
	return false
