extends SceneTree
## What a phone can take of our shaders. Godot refuses one whose varyings go over the device's limit, and then draws the thing blank and without
## a word on the screen (2.1.0 did that to fifteen themes' blocks on most Android phones; a desktop card has room for more). So they are counted
## here as the engine counts them (4.7.1, servers/rendering/shader_language.cpp, "Too many varyings"): every one that is declared, used or not,
## a whole slot each whatever its size, a mat3 three, an array so many times; the renderer's own come first.
##   Half of all Android phones: maxFragmentInputComponents 112, so 28 slots (vulkan.gpuinfo.org). The Mobile renderer has 15 of its own
##   (scene_shader_forward_mobile.cpp, base_varying_index), 9 on a canvas (renderer_canvas_render_rd.cpp). That leaves 13 and 19.
##   In a browser a phone may have only the 15 that WebGL 2 promises; there Godot counts from 0, and then the driver counts, with Godot's own
##   (gles3/shaders/scene.glsl) and packed as GLSL ES 3.00 says in chapter 11.
## The bounds are lower than what fits, so that there is room for one more. PHONE=1 tools/headless.sh runs the whole game under such limits.

const SLOTS := 28              # of a phone
const BASE := {"spatial": 15, "canvas_item": 9}
const BLOCK := 11              # what we allow ourselves: a block's shader
const OTHER := 12              # and any other
const WEB := 15
const DIR := "res://view/shaders/"
const SAMPLERS := 8            # a stage has at least 16, the renderer's own among them
const UNIFORMS := 16384        # bytes: the smallest uniform block there may be


func _initialize() -> void:
	counts()
	var n := 0
	var most := {}
	for dir: String in ["res://view/", "res://ui/"]:
		for f in shaders_in(dir):
			n += 1
			one(f, whole(f), most)
	TestLib.ok(n > 400, "the shaders are found (%d)" % n)
	print("  most varyings of ours: ", most)
	quit(TestLib.done("shaders"))


static func shaders_in(dir: String) -> Array[String]:
	var r: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gdshader"):
			r.append(dir + f)
	for d in DirAccess.get_directories_at(dir):
		r.append_array(shaders_in(dir + d + "/"))
	return r


## Its text without comments, and with what it includes. (An #if is not looked into: both its sides count.)
static func whole(path: String) -> String:
	var t := bare(FileAccess.get_file_as_string(path))
	var inc := RegEx.create_from_string("(?m)^[ \\t]*#include[ \\t]+\"([^\"]+)\"[^\\n]*")
	while true:
		var m := inc.search(t)
		if m == null:
			return t
		var p := m.get_string(1)
		p = p if p.begins_with("res://") else path.get_base_dir().path_join(p)
		assert(FileAccess.file_exists(p))
		t = t.substr(0, m.get_start()) + bare(FileAccess.get_file_as_string(p)) + t.substr(m.get_end())
	return t


static func bare(t: String) -> String:
	return RegEx.create_from_string("(?s)/\\*.*?\\*/|//[^\\n]*").sub(t, "", true)


## [type, name, how many (of an array), flat] of each varying.
static func varyings(t: String) -> Array:
	var r := []
	var num := RegEx.create_from_string("\\[\\s*(\\w+)\\s*\\]")
	for m in RegEx.create_from_string("\\bvarying\\s+((?:(?:flat|smooth|lowp|mediump|highp)\\s+)*)(\\w+)\\s*([^;]+);").search_all(t):
		for part in m.get_string(3).split(","):
			var a := num.search(part)
			var k := 1
			if a:
				k = a.get_string(1).to_int() if a.get_string(1).is_valid_int() else constant(t, a.get_string(1))
			elif m.get_string(3).begins_with("["):
				k = num.search(m.get_string(3)).get_string(1).to_int()
			r.append([m.get_string(2), num.sub(part, "", true).strip_edges(), k, "flat" in m.get_string(1)])
	return r


static func constant(t: String, name: String) -> int:
	var m := RegEx.create_from_string("(?:#define\\s+%s\\s+|const\\s+int\\s+%s\\s*=\\s*)(\\d+)" % [name, name]).search(t)
	return m.get_string(1).to_int() if m else 99


## As the engine counts: so many slots.
static func slots(vs: Array) -> int:
	var n := 0
	for v: Array in vs:
		n += int({"mat2": 2, "mat3": 3, "mat4": 4}.get(v[0], 1)) * int(v[2])
	return n


static func width(type: String) -> int:
	return type.right(1).to_int() if type.right(1).is_valid_int() else 1


## As a GLSL ES driver packs: the rows they take; flat ones and smooth ones apart, which some do.
static func rows(vs: Array) -> int:
	var n := 0
	for flat: bool in [true, false]:
		var c := [0, 0, 0, 0, 0]
		for v: Array in vs:
			if v[3] == flat:
				var w := width(v[0])
				c[w] += (w if String(v[0]).begins_with("mat") else 1) * int(v[2])
		var twos := int(c[2])
		var ones := maxi(int(c[1]) - int(c[3]), 0)             # (one beside each of three)
		n += int(c[4]) + int(c[3]) + (twos + 1) / 2
		ones = maxi(ones - (twos % 2) * 2, 0)
		n += (ones + 3) / 4
	return n


## Godot's own in the browser, for a shader with this text: gles3/shaders/scene.glsl. (Our suns have one shadow map each: SHADOW_ORTHOGONAL.)
static func own_web(t: String) -> Array:
	var has := func(w: String) -> bool: return RegEx.create_from_string("\\b%s\\b" % w).search(t) != null
	var r := [["vec3", "vertex_interp", 1, false], ["vec3", "normal_interp", 1, false]]
	if has.call("COLOR"): r.append(["vec4", "color_interp", 1, false])
	if has.call("UV"): r.append(["vec2", "uv_interp", 1, false])
	if has.call("UV2"): r.append(["vec2", "uv2_interp", 1, false])
	if has.call("TANGENT") or has.call("BINORMAL") or has.call("NORMAL_MAP"):
		r.append_array([["vec3", "tangent_interp", 1, false], ["vec3", "binormal_interp", 1, false]])
	if not has.call("unshaded"): r.append(["vec4", "shadow_coord", 1, false])
	return r


func one(f: String, t: String, most: Dictionary) -> void:
	var name := f.get_file()
	var type := RegEx.create_from_string("shader_type\\s+(\\w+)").search(t).get_string(1)
	var vs := varyings(t)
	var n := slots(vs)
	var kind := "block" if name.begins_with("block_") else type
	most[kind] = maxi(n, most.get(kind, 0))
	var most_ := BLOCK if kind == "block" else OTHER
	TestLib.ok(n <= most_, "%s has %d varyings, %d at the most: pack small ones into one (%s)" % [name, n, most_, ", ".join(vs.map(func(v: Array) -> String: return v[1]))])
	TestLib.ok(int(BASE.get(type, 0)) + n <= SLOTS, "%s: a phone refuses it (%d of %d)" % [name, int(BASE.get(type, 0)) + n, SLOTS])
	if type == "spatial":
		var web := rows(vs + own_web(t))
		most[kind + " web"] = maxi(web, most.get(kind + " web", 0))
		TestLib.ok(n <= WEB and web <= WEB, "%s: a phone's browser may refuse it (%d rows of %d)" % [name, web, WEB])
	var smp := 0
	var bytes := 0
	for m in RegEx.create_from_string("\\buniform\\s+(?:(?:lowp|mediump|highp)\\s+)?(\\w+)\\s+\\w+\\s*(?:\\[\\s*(\\w+)\\s*\\])?").search_all(t):
		var k := 1
		if m.get_string(2) != "":
			k = m.get_string(2).to_int() if m.get_string(2).is_valid_int() else constant(t, m.get_string(2))
		if m.get_string(1).begins_with("sampler"):
			smp += k
		else:
			bytes += 16 * k * (width(m.get_string(1)) if m.get_string(1).begins_with("mat") else 1)
	most["samplers"] = maxi(smp, most.get("samplers", 0))
	most["uniform bytes"] = maxi(bytes, most.get("uniform bytes", 0))
	TestLib.ok(smp <= SAMPLERS, "%s has %d textures" % [name, smp])
	TestLib.ok(bytes <= UNIFORMS, "%s has %d bytes of uniforms" % [name, bytes])
	TestLib.ok(RegEx.create_from_string("\\binstance\\s+uniform\\b").search(t) == null, "%s has uniforms of its own a thing (there are 16 slots, and none in some browsers)" % name)


## The counting itself, on what 2.1.0 got wrong.
func counts() -> void:
	var t := bare("varying flat vec4 a; // varying float no;\nvarying float b, c;\n/* varying vec2 no; */ varying mat3 m;\nvarying vec2 d[3];\nvarying flat ivec3 e;")
	TestLib.eq(slots(varyings(t)), 1 + 2 + 3 + 3 + 1, "varyings are counted as the engine does")
	TestLib.eq(varyings(t).size(), 6, "each by its name")
	TestLib.eq(rows([["vec3", "a", 1, false], ["float", "b", 1, false], ["vec2", "c", 1, false], ["vec2", "d", 1, false]]), 2, "and packed as a browser does")
	TestLib.eq(rows([["vec3", "a", 1, false], ["float", "b", 1, true]]), 2, "flat ones apart")
