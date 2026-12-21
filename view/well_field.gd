class_name WellField
extends RefCounted
## What the wall behind a stack knows of it: a small picture, a texel a cell and one round the edge, the
## colour of the block that is there and whether there is one. well_back.gdshader reads it smoothed: the
## blocks' shadow on the wall and their colour thrown back from it, for a texture read or two.

const W := 12
const H := 24

var tex: ImageTexture
var cols: PackedByteArray          # the seven colours, as bytes
var data := PackedByteArray()


func _init() -> void:
	data.resize(W * H * 4)
	tex = ImageTexture.create_from_image(Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, data))


func colors(pal: Array[Color]) -> void:
	cols = PackedByteArray()
	for c in pal:
		cols.append_array([c.r8, c.g8, c.b8])


func fill(g: PackedByteArray) -> void:
	data.fill(0)
	for i in mini(g.size(), Rules.W * (H - 1)):
		var v := g[i]
		if v:
			var o := ((i / Rules.W + 1) * W + i % Rules.W + 1) * 4
			var c := (v - 1) * 3
			data[o] = cols[c]
			data[o + 1] = cols[c + 1]
			data[o + 2] = cols[c + 2]
			data[o + 3] = 255
	tex.update(Image.create_from_data(W, H, false, Image.FORMAT_RGBA8, data))
