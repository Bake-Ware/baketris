class_name Plates
extends RefCounted
## What the score, the hold and the next stand on: ten things made, each theme one of them in its own
## colours (plate.gdshader draws it, GameUI writes on it and moves the numbers the way it would).

enum { STAMPED, TUBES, PRINT, SCREEN, FLIP, STONE, SOFT, CHALK, GLASS, BULBS }
static var OF: Array = OLD + More.col("plate")
const OLD := [STAMPED, TUBES, STAMPED, GLASS, SCREEN, SOFT,
	GLASS, PRINT, FLIP, SCREEN, STONE, PRINT, GLASS,
	STAMPED, BULBS, SOFT, STONE, BULBS, STONE, STONE,
	SCREEN, SCREEN, STAMPED, SOFT, SCREEN,
	SCREEN, TUBES, PRINT, SOFT, SOFT,
	STAMPED, TUBES, SCREEN, SOFT, SOFT,
	PRINT, FLIP, SOFT, SOFT, STONE,
	PRINT, GLASS, GLASS, SOFT, BULBS,
	CHALK, STONE, GLASS, FLIP, TUBES,
	SCREEN, PRINT, PRINT, GLASS, SOFT,
	PRINT, BULBS, BULBS, CHALK, BULBS,
	BULBS, SOFT, CHALK, GLASS, PRINT]
## where they are: [middle, size], in blocks: hold, next, score, how it stands, best
const WIDE := [[Vector3(-9.12, 19.0, -1.0), Vector2(5.28, 4.08)], [Vector3(9.12, 13.95, -1.0), Vector2(5.28, 14.17)],
	[Vector3(-9.12, 14.95, -1.0), Vector2(5.28, 3.3)], [Vector3(-9.12, 10.0, -1.0), Vector2(5.28, 6.0)], [Vector3(9.12, 5.15, -1.0), Vector2(5.28, 2.7)]]
const TALL := [[Vector3(-3.95, 23.15, -1.0), Vector2(3.5, 2.9)], [Vector3(1.95, 23.15, -1.0), Vector2(7.6, 2.9)],
	[Vector3(0.02, 26.18, -1.0), Vector2(11.46, 2.75)], [], []]
const EDGE := 0.35                 # round each, for its shadow

static var made := {}
static var made_m := Mutex.new()            # (a theme being put together on a worker thread asks, too)


static func colors(t: int) -> Dictionary:
	made_m.lock()
	if not made.has(t):
		made[t] = _colors(t)
	var c: Dictionary = made[t]
	made_m.unlock()
	return c


static func _colors(t: int) -> Dictionary:
	var how: int = OF[t]
	var u: Dictionary = Themes.UI[t]
	var line := Color(u.line)
	var base := Color(u.panel)
	base.a = 1.0
	var c := {"how": how, "base": base, "line": line, "ink": Color(u.text), "dim": Color(u.text, 0.72), "accent": Color(u.accent), "slot": base.darkened(0.35)}
	var inked: bool = u.has("hud")
	match how:
		STAMPED:
			c.base = base.lerp(line, 0.30)
		TUBES:
			c.base = base.darkened(0.3)
			c.ink = Color(u.accent).lerp(Color.WHITE, 0.72)
		PRINT:
			if inked:
				c.ink = Color(u.hud)
				c.dim = Color(u.hud, 0.78)
			else:
				c.base = Color("f3e8cf").lerp(line, 0.10)
				c.ink = Color("2a1c14").lerp(base, 0.4)
				c.dim = Color(c.ink, 0.80)
				c.accent = Color(u.hot).darkened(0.30)
				c.slot = base
		SCREEN:
			c.base = base if inked else base.darkened(0.25)
			if inked:
				c.ink = Color(u.hud)
				c.dim = Color(u.hud, 0.8)
		FLIP:
			c.base = base.lerp(Color(0.02, 0.02, 0.025), 0.4)
		STONE:
			var g := line.lerp(Color(0.62, 0.60, 0.56), 0.5)
			var v := maxf(0.55, g.v)
			g = Color.from_hsv(g.h, g.s * 0.55, v)
			c.base = g
			c.ink = Color(0.10, 0.08, 0.07).lerp(base, 0.3)
			c.dim = Color(c.ink, 0.85)
			c.accent = Color(u.hot).darkened(0.55)
			c.slot = base
		SOFT:
			c.base = base.lerp(line, 0.10 if not inked else 0.0)
			if inked:
				c.ink = Color(u.hud)
				c.dim = Color(u.hud, 0.8)
		CHALK:
			c.base = base.lerp(Color(0.06, 0.09, 0.075), 0.55)
			c.ink = Color("f2efe4")
			c.dim = Color(c.ink, 0.75)
		GLASS:
			c.base = base.darkened(0.1)
		BULBS:
			c.base = base.lerp(Color(u.hot), 0.10).darkened(0.1)
	if inked:                                              # (pieces on the light: nothing dark behind them)
		c.slot = c.base.lerp(Color.WHITE, 0.30)
	return c


static func material(t: int) -> ShaderMaterial:
	var c := colors(t)
	var m := Themes.shader_mat("plate", {"how": c.how, "base": c.base, "line": c.line, "accent": Themes.ui(t, "accent"), "slot": c.slot, "rad": clampf(float(Themes.UI[t].rad) / 40.0, 0.0, 0.8)})
	return m
