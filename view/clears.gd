class_name Clears
extends RefCounted
## How a cleared row goes, by what the theme's blocks are made of: ice cracks, clay is squashed, paper
## tears, a tube is switched off. A handful of ways (block.gdshaderinc's block_die), each theme one of
## them with its own numbers.

enum { BITS, SQUASH, POP, MELT, OFF, PIXELS, SLICE, TEAR, BURN, DRIFT, OWN }

## how; the pieces it comes in; a: out, up, pull, turn; b: gone from, starts put off by, seconds, flash;
## OWN: the theme's block shader does it itself (block_die leaves the corner alone; dying and bk2.y, how far gone, are there for it).
## inside; dust: how much, and hard-edged or not; extra: chunks and sparks thrown with it (of the usual).
const WAYS := {
	"ice": {"how": BITS, "cut": "shards", "a": Vector4(5.5, 5.0, 34.0, 9.0), "b": Vector4(0.75, 0.12, 0.62, 1.1), "in": "ffffff", "dust": 0.5, "extra": 0.5},
	"glass": {"how": BITS, "cut": "splinters", "a": Vector4(7.5, 5.0, 38.0, 13.0), "b": Vector4(0.7, 0.08, 0.55, 1.3), "in": "ffffff", "dust": 0.0, "extra": 0.7},
	"stone": {"how": BITS, "cut": "lumps", "a": Vector4(3.0, 3.0, 42.0, 5.0), "b": Vector4(0.78, 0.18, 0.66, 0.35), "in": "8a8078", "dust": 1.0, "extra": 0.8},
	"sand": {"how": BITS, "cut": "grid4", "a": Vector4(0.7, 0.3, 26.0, 3.0), "b": Vector4(0.40, 0.55, 0.80, 0.12), "in": "ffffff", "dust": 1.2, "extra": 0.3},
	"cubes": {"how": BITS, "cut": "grid3", "a": Vector4(3.2, 5.0, 40.0, 0.0), "b": Vector4(0.7, 0.25, 0.60, 0.7), "in": "ffffff", "dust": 0.0, "extra": 0.5},
	"bricks": {"how": BITS, "cut": "grid2", "a": Vector4(4.6, 8.0, 46.0, 6.0), "b": Vector4(0.8, 0.1, 0.66, 0.4), "in": "d8d8d8", "dust": 0.0, "extra": 0.5},
	"squash": {"how": SQUASH, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(0.62, 0.0, 0.52, 0.2), "in": "ffffff", "dust": 0.5, "extra": 0.35},
	"pop": {"how": POP, "cut": "splinters", "a": Vector4(9.0, 0.0, 16.0, 9.0), "b": Vector4(0.7, 0.0, 0.50, 0.5), "in": "ffffff", "dust": 0.6, "extra": 0.7},
	"melt": {"how": MELT, "cut": "drips", "a": Vector4(0, 0, 0, 0), "b": Vector4(0.72, 0.35, 0.72, 0.25), "in": "ffffff", "dust": 0.0, "extra": 0.5},
	"off": {"how": OFF, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.40, 1.4), "in": "ffffff", "dust": 0.0, "extra": 0.8},
	"pixels": {"how": PIXELS, "cut": "grid4", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.40, 0.6), "in": "ffffff", "dust": 0.0, "extra": 0.3},
	"slice": {"how": SLICE, "cut": "halves", "a": Vector4(0, 0, 40.0, 0), "b": Vector4(0.7, 0.0, 0.55, 0.6), "in": "ffffff", "dust": 0.3, "extra": 1.0},
	"tear": {"how": TEAR, "cut": "strips", "a": Vector4(7.0, 7.0, 16.0, 5.0), "b": Vector4(0.75, 0.15, 0.72, 0.2), "in": "fff8ea", "dust": 0.0, "extra": 0.6},
	"pour": {"how": MELT, "cut": "drips", "a": Vector4(0, 0, 0, 0), "b": Vector4(0.80, 0.30, 0.80, 1.2), "in": "ffe8b8", "dust": 0.0, "extra": 0.9},
	"petals": {"how": DRIFT, "cut": "", "a": Vector4(3.0, 3.0, 6.0, 5.0), "b": Vector4(0.45, 0.25, 1.05, 0.25), "in": "ffffff", "dust": 0.0, "extra": 0.7},
	"burn": {"how": BURN, "cut": "grid4", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.56, 0.3), "in": "30140a", "dust": 0.6, "extra": 0.8},
	"drift": {"how": DRIFT, "cut": "shards", "a": Vector4(3.4, 2.0, -3.0, 5.0), "b": Vector4(0.35, 0.3, 0.85, 0.7), "in": "ffffff", "dust": 0.0, "extra": 0.6},
	"own": {"how": OWN, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.75, 0.0), "in": "ffffff", "dust": 0.0, "extra": 0.5},
}
## by theme, in the themes' order
static var OF: Array = OLD + More.col("clear")
const OLD := ["slice", "off", "pour", "ice", "cubes", "pop",
	"drift", "tear", "slice", "off", "stone", "squash", "drift",
	"stone", "pop", "melt", "petals", "glass", "glass", "sand",
	"pixels", "cubes", "stone", "pop", "pixels",
	"pixels", "off", "tear", "squash", "bricks",
	"stone", "slice", "pixels", "pop", "squash",
	"burn", "off", "pop", "glass", "burn",
	"melt", "drift", "pixels", "pop", "glass",
	"melt", "stone", "drift", "slice", "off",
	"pixels", "pixels", "tear", "drift", "pop",
	"pop", "pop", "ice", "burn", "pop",
	"burn", "melt", "burn", "off", "tear"]

static var cuts := {}
static var lock := Mutex.new()


static func of(t: int) -> Dictionary:
	var w: Variant = OF[t]
	return w if w is Dictionary else WAYS[w]


## The pieces a block comes in (made once each); the theme's own mesh where it goes whole.
static func mesh(t: int, own: Mesh) -> Mesh:
	var cut: String = of(t).cut
	if cut == "":
		return own
	lock.lock()
	if not cuts.has(cut):
		cuts[cut] = BlockMesh.balls(0.22, _seeds(cut)) if cut == "balls" else BlockMesh.fracture(0.485, _seeds(cut))
		(cuts[cut] as Mesh).get_rid()
	var m: Mesh = cuts[cut]
	lock.unlock()
	return m


static func _seeds(cut: String) -> PackedVector3Array:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var p := PackedVector3Array()
	match cut:
		"shards", "splinters", "lumps":
			for k in {"shards": 13, "splinters": 20, "lumps": 7}[cut]:
				p.append(Vector3(r.randf() - 0.5, r.randf() - 0.5, r.randf() - 0.5) * 0.95)
		"grid2", "grid3", "grid4":
			var n := int(cut.right(1))
			for x in n:
				for y in n:
					for z in (n if n < 4 else 2):          # (four across, but only two deep: nobody sees the rest)
						p.append(Vector3((x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5, (z + 0.5) / (n if n < 4 else 2) - 0.5) + Vector3(x * 0.0001, y * 0.0002, z * 0.0003))
		"balls":                                           # (nine in front, eight between them behind)
			for x in 3:
				for y in 3:
					p.append(Vector3((x - 1) * 0.30 + (r.randf() - 0.5) * 0.10, (y - 1) * 0.30 + (r.randf() - 0.5) * 0.10, 0.16 + r.randf() * 0.10))
			for x in 2:
				for y in 2:
					p.append(Vector3((x - 0.5) * 0.34, (y - 0.5) * 0.34, 0.27))
					p.append(Vector3((x - 0.5) * 0.50, (y - 0.5) * 0.50, -0.18))
		"halves":
			p = PackedVector3Array([Vector3(-0.2, 0.11, 0.0), Vector3(0.2, -0.11, 0.0)])
		"strips":
			for k in 6:
				p.append(Vector3((k + 0.5) / 6.0 - 0.5 + (r.randf() - 0.5) * 0.05, (r.randf() - 0.5) * 0.4, 0.0))
		"drips":
			for k in 7:
				for y in 3:
					p.append(Vector3((k + 0.5) / 7.0 - 0.5, (y + 0.5) / 3.0 - 0.5, 0.001 * k))
	return p
