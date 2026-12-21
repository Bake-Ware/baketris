class_name Sprays
extends MultiMeshInstance3D
## The chunks and sparks where the Compatibility renderer draws (a browser; a phone on OpenGL): it
## does not draw particles emitted one by one (emit_particle), so this does what particle.gdshader
## does on the CPU, and draws them as a MultiMesh with the same mesh and material. It answers to
## what BoardView asks of a GPUParticles3D.

var amount := 1400:
	set(v):
		amount = v
		n = 0
		if multimesh:
			multimesh.instance_count = v
			multimesh.visible_instance_count = 0
var lifetime := 1.0
var process_material: ShaderMaterial            # particle.gdshader's: grav, drag, floor_y, spin, stretch
var draw_pass_1: Mesh:
	set(m):
		draw_pass_1 = m
		if multimesh:
			multimesh.mesh = m
var visibility_aabb: AABB:
	set(v):
		visibility_aabb = v
		custom_aabb = v
var emitting := false                           # (asked for, and nothing to do here)
var one_shot := false
var explosiveness := 0.0
var fixed_fps := 0
var local_coords := false

var n := 0                                      # live ones, first in the arrays
var pos := PackedVector3Array()
var vel := PackedVector3Array()
var col := PackedColorArray()
var cus := PackedColorArray()                   # as particle.gdshader's CUSTOM: size, age, life scale, seed
var buf := PackedFloat32Array()
const STRIDE := 20                              # 12 transform, 4 colour, 4 custom


func _init() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.instance_count = amount
	multimesh.visible_instance_count = 0


func emit_particle(xf: Transform3D, v: Vector3, c: Color, custom: Color, _flags: int) -> void:
	if n >= amount:
		return
	if pos.size() <= n:
		pos.resize(amount)
		vel.resize(amount)
		col.resize(amount)
		cus.resize(amount)
	pos[n] = xf.origin
	vel[n] = v
	col[n] = c
	cus[n] = custom
	n += 1


func _param(k: String, d: Variant) -> Variant:
	var v: Variant = process_material.get_shader_parameter(k) if process_material else null
	return d if v == null else v


func _process(dt: float) -> void:
	if n == 0:
		if multimesh.visible_instance_count != 0:
			multimesh.visible_instance_count = 0
		return
	var grav: float = _param("grav", 30.0)
	var drag: float = _param("drag", 0.6)
	var floor_y: float = _param("floor_y", -50.0)
	var spin: float = _param("spin", 9.0)
	var stretch: bool = _param("stretch", false)
	var time := Time.get_ticks_msec() / 1000.0
	var keep := maxf(0.0, 1.0 - drag * dt)
	var life := maxf(lifetime, 0.001)
	if buf.size() != amount * STRIDE:
		buf.resize(amount * STRIDE)
	var i := 0
	while i < n:
		var cu := cus[i]
		cu.g += dt / (life * maxf(cu.b, 0.001))
		if cu.g >= 1.0:                          # gone: the last live one takes its place
			n -= 1
			pos[i] = pos[n]
			vel[i] = vel[n]
			col[i] = col[n]
			cus[i] = cus[n]
			continue
		var v := vel[i]
		v.y -= grav * dt
		v *= keep
		var p := pos[i]
		if p.y < floor_y and v.y < 0.0:
			v.y *= -0.35
			v.x *= 0.6
			v.z *= 0.6
			p.y = floor_y
		p += v * dt                              # (the engine moves a particle by its velocity after process())
		pos[i] = p
		vel[i] = v
		cus[i] = cu
		var s := cu.r * (1.0 - cu.g * cu.g)
		var b: Basis
		if stretch:
			var y := (v + Vector3(0.0001, 0.0, 0.0)).normalized()
			var x := (y.cross(Vector3(0, 0, 1)) + Vector3(0.0, 0.00001, 0.0)).normalized()
			b = Basis(x * s, y * (s + v.length() * 0.028 * (1.0 - cu.g)), x.cross(y) * s)
		else:
			var sd := cu.a
			var ax := (Vector3(sin(sd * 91.0), cos(sd * 57.0), sin(sd * 33.0 + 1.0)) + Vector3(0.001, 0.001, 0.001)).normalized()
			b = Basis(ax, sd * 6.28 + time * spin * (0.4 + sd)).scaled(Vector3(s, s, s))
		var o := i * STRIDE
		buf[o] = b.x.x
		buf[o + 1] = b.y.x
		buf[o + 2] = b.z.x
		buf[o + 3] = p.x
		buf[o + 4] = b.x.y
		buf[o + 5] = b.y.y
		buf[o + 6] = b.z.y
		buf[o + 7] = p.y
		buf[o + 8] = b.x.z
		buf[o + 9] = b.y.z
		buf[o + 10] = b.z.z
		buf[o + 11] = p.z
		var c := col[i]
		buf[o + 12] = c.r
		buf[o + 13] = c.g
		buf[o + 14] = c.b
		buf[o + 15] = c.a
		buf[o + 16] = cu.r
		buf[o + 17] = cu.g
		buf[o + 18] = cu.b
		buf[o + 19] = cu.a
		i += 1
	multimesh.buffer = buf
	multimesh.visible_instance_count = n
