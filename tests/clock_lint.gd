class_name ClockLint
extends RefCounted
## Finds speeds that follow a live value by multiplying the clock with it: time * (a + b * heat) moves the
## whole past along when heat changes, and after half an hour of play the scenery races for as long as the
## energy eases from one step to the next. It should be time * a + heat_t * b (common.gdshaderinc).
## Reads shaders and GDScript with one small expression parser: a product (or a quotient) where one factor
## is a clock (not yet inside a sin, fract, noise...) and another holds a live value is a finding. Names
## given such values are followed.

const CLOCKS := ["TIME", "clock", "heat_t", "time", "World.time", "World.heat_t", "World.danger_t", "Time.get_ticks_msec", "Time.get_ticks_usec"]
const LIVE := ["heat", "heat_s", "beat", "armed", "armed_s", "mood", "boom_at", "boom_col", "boom_uv", "piece_at", "piece_col",
	"World.danger", "World.height", "World.level", "World.energy", "World.drive", "World.boom", "World.clear", "World.hush",
	"World.land", "World.over", "World.piece_x", "World.piece_y", "World.score", "World.best", "World.blasts"]
## What a clock is still a clock inside of.
const OPEN := ["floor", "ceil", "round", "floorf", "ceilf", "roundf", "snappedf", "abs", "absf", "float", "int", "floori", "vec2", "vec3", "vec4", "mat2", "Vector2", "Vector3",
	"max", "min", "maxf", "minf", "rot", "rot2", "rotate", ""]

var toks: Array[String] = []
var lines := PackedInt32Array()
var i := 0
var clocks := {}
var live := {}
var found: Array = []              # [line, what]


static func check(text: String, shader: bool) -> Array:
	var l := ClockLint.new()
	l._read(text, shader)
	l._run()
	return l.found


func _read(text: String, shader: bool) -> void:
	var rx := RegEx.create_from_string("//[^\\n]*|/\\*[\\s\\S]*?\\*/|\\n|[A-Za-z_][A-Za-z_0-9]*(?:\\.[A-Za-z_][A-Za-z_0-9]*)*|[0-9][0-9.]*(?:e-?[0-9]+)?|\\.[0-9]+" if shader else
			"#[^\\n]*|\"(?:[^\"\\\\\\n]|\\\\.)*\"|\\n|[A-Za-z_][A-Za-z_0-9]*(?:\\.[A-Za-z_][A-Za-z_0-9]*)*|[0-9][0-9.]*(?:e-?[0-9]+)?|\\.[0-9]+")
	var full := RegEx.create_from_string(rx.get_pattern() + "|:=|[-+*/=!<>]=|&&|\\|\\||\\*\\*|<<|>>|\\S")
	var line := 1
	for m in full.search_all(text):
		var s := m.get_string()
		if s == "\n":
			line += 1
			continue
		if s.begins_with("//") or s.begins_with("#") or s.begins_with("/*"):
			line += s.count("\n")
			continue
		toks.append(s)
		lines.append(line)


func _at(k := 0) -> String:
	return toks[i + k] if i + k < toks.size() else ""


static func _name(s: String) -> bool:
	return s != "" and (s[0] == "_" or s.to_lower() != s.to_upper()) and not s[0].is_valid_int() and s[0] != "\"" and s[0] != "."


func _run() -> void:
	while i < toks.size():
		var was := i
		if _at() == "void" or _at() == "func":
			clocks = {}
			live = {}
		var n := _at()
		if _name(n) and _at(1) in ["=", ":=", "+=", "-=", "*=", "/="] or (_name(n) and _at(1) == ":" and _name(_at(2)) and _at(3) == "="):
			var op := _at(1) if _at(1) != ":" else "="
			i += 2 if _at(1) != ":" else 4
			var v := _sum()
			var b := n.get_slice(".", 0)
			if op in ["=", ":="]:
				if n == b:
					clocks[n] = v.x > 0
					live[n] = v.y > 0
			elif op in ["*=", "/="]:
				if (_clock(n) and v.y) or (_live(n) and v.x):
					_hit(was)
			else:
				if v.x:
					clocks[b] = true
				if v.y:
					live[b] = true
			continue
		_sum()
		if i == was:
			i += 1


func _hit(at: int) -> void:
	var a := maxi(0, at)
	found.append([lines[a], " ".join(toks.slice(a, mini(a + 16, toks.size())))])


func _clock(n: String) -> bool:
	return bool(clocks.get(n, clocks.get(n.get_slice(".", 0), n in CLOCKS)))


func _live(n: String) -> bool:
	return bool(live.get(n, live.get(n.get_slice(".", 0), n in LIVE or n.get_slice(".", 0) in LIVE)))


## Each of these: x: it is a clock, y: it holds a live value.
func _sum() -> Vector2i:
	var v := _product()
	while _at() in ["+", "-"]:
		i += 1
		var w := _product()
		v = Vector2i(v.x | w.x, v.y | w.y)
	while _at() in ["<", ">", "<=", ">=", "==", "!=", "&&", "||", "and", "or", "?"]:
		var q := _at() == "?"
		i += 1
		var w := _sum()
		if q and _at() == ":":
			i += 1
			var u := _sum()
			w = Vector2i(w.x | u.x, w.y | u.y)
			v = Vector2i(w.x, v.y | w.y)
		else:
			v = Vector2i(0, v.y | w.y)
	return v


func _product() -> Vector2i:
	var at := i
	var v := _unary()
	while _at() in ["*", "/", "%", "**"]:
		i += 1
		var w := _unary()
		if (v.x and w.y and not w.x) or (w.x and v.y and not v.x):
			_hit(at)
		v = Vector2i(v.x | w.x, v.y | w.y)
	return v


func _unary() -> Vector2i:
	while _at() in ["-", "+", "!", "not"]:
		i += 1
	var t := _at()
	var v := Vector2i.ZERO
	if t == "(" or t == "[":
		v = _args()
	elif _name(t):
		i += 1
		if _at() == "(":
			var w := _args()
			var f := t.get_slice(".", t.get_slice_count(".") - 1)
			v = Vector2i(w.x if f in OPEN else 0, w.y)
			if _clock(t):
				v.x = 1
		else:
			v = Vector2i(int(_clock(t)), int(_live(t)))
	elif t != "" and (t[0].is_valid_int() or t[0] == "." or t[0] == "\""):
		i += 1
	else:
		return v
	while _at() == "[" or _at() == ".":
		if _at() == "[":
			var w := _args()
			v.y |= w.y
		else:
			i += 1
			if _name(_at()):
				i += 1
	return v


func _args() -> Vector2i:
	var close := ")" if _at() == "(" else "]"
	i += 1
	var v := Vector2i.ZERO
	while i < toks.size() and _at() != close:
		var was := i
		var w := _sum()
		v = Vector2i(v.x | w.x, v.y | w.y)
		if i == was:
			if _at() in [";", "{", "}"]:
				return v
			i += 1
	i += 1
	return v
