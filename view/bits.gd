class_name Bits
extends MultiMeshInstance3D
## What flies off: chunks, sparks, dust. Each bit is written down once, as it is thrown (where from, how
## fast, when, how big, for how long); where it is after that the vertex shader works out by itself
## (bits.gdshaderinc). So it costs the CPU nothing in the air, is the same on every renderer, and a
## blast hands over one array and not five hundred calls.

const S := 16

var buf := PackedFloat32Array()
var amount := 0
var at := 0                       # where the next one goes (round and round)
var top := 0                      # how many are drawn: up to the highest used
var until := 0.0                  # when the last of them is gone
var now := 0.0
var fresh := false


func _init(amount_: int) -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	custom_aabb = AABB(Vector3(-300, -300, -60), Vector3(600, 600, 120))
	multimesh.custom_aabb = custom_aabb              # (or the engine goes through them all, each time one is thrown)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_amount(amount_)


func set_amount(a: int) -> void:
	amount = a
	multimesh.visible_instance_count = 0
	multimesh.instance_count = a
	buf.resize(a * S)
	buf.fill(0.0)
	at = 0
	top = 0
	until = 0.0


## c: linear. kind: the shader's to use (dust: how much it hangs).
func throw(p: Vector3, v: Vector3, c: Color, size: float, life: float, sd: float, floor_y := -1.4) -> void:
	var o := at * S
	buf[o] = v.x
	buf[o + 1] = now
	buf[o + 2] = sd
	buf[o + 3] = p.x
	buf[o + 4] = v.y
	buf[o + 5] = size
	buf[o + 6] = floor_y
	buf[o + 7] = p.y
	buf[o + 8] = v.z
	buf[o + 9] = life
	buf[o + 11] = p.z
	buf[o + 12] = c.r
	buf[o + 13] = c.g
	buf[o + 14] = c.b
	buf[o + 15] = c.a
	at += 1
	if at > top:
		top = at
	if at >= amount:
		at = 0
	if now + life > until:
		until = now + life
	fresh = true


func clear() -> void:
	until = 0.0


func tick(dt: float) -> void:
	now += dt
	if material_override and (fresh or top > 0):
		(material_override as ShaderMaterial).set_shader_parameter("now", now)
	if fresh:
		fresh = false
		multimesh.buffer = buf
		multimesh.visible_instance_count = top
	elif top > 0 and now > until:
		top = 0
		at = 0
		multimesh.visible_instance_count = 0
		if now > 600.0:                      # (the clock starts again while nothing is in the air: it stays exact)
			now = 0.0
			until = 0.0
