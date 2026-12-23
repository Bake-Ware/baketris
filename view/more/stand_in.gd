extends RefCounted
## What stands where a theme of More has not been made yet. Gone when all of them are.

static func block_mesh(_t: int) -> ArrayMesh:
	return BlockMesh.rounded(0.48, 0.085, 2)


static func chunk_mesh(_t: int) -> Mesh:
	return BlockMesh.box(Vector3(0.9, 0.9, 0.12))


static func build(_t: int, root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("101418")
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	Themes._sun(root, Color.WHITE, 1.0, Vector3(-44, 28, 0))
	out.well = {"base": Color(0.02, 0.02, 0.03, 0.95), "line": Color("303840"), "style": 0, "line_w": 0.02}
	out.frame = {"base": Color("404850"), "glow": Color("8090a0"), "metal": 0.2, "rough": 0.6, "lit": 0.1}
