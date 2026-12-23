class_name Kit
extends RefCounted
## What the batches of themes share: small builders.

static func m(s: String, p := {}) -> ShaderMaterial:
	return Themes.shader_mat(s, p)


## A picture behind everything, as big as the camera sees.
static func backdrop(root: Node3D, shader: String, p := {}, z := -34.0) -> MeshInstance3D:
	var k := (24.4 - z) / 24.4
	var mi := Themes._mesh(root, Themes._quad(Vector2(41.0, 25.6) * k), Themes.shader_mat("back_" + shader, p), Vector3(0, 10.5, z))
	mi.set_meta("back", true)
	return mi


## One of the few painted pictures (assets/tex) into a material. A browser has them in the theme's pack (More's "tex",
## tools/make_packs.gd): one that is not here yet is put in when it has come (paint_late, once a frame).
static var late: Array = []                # [material, parameter, picture's name]

static func paint(mat: ShaderMaterial, k: String, name: String) -> void:
	var p := "res://assets/tex/%s.webp" % name
	if ResourceLoader.exists(p):
		mat.set_shader_parameter(k, load(p))
	else:
		late.append([weakref(mat), k, name])


static func paint_late() -> void:
	var l := late
	late = []
	for a: Array in l:
		var mat: ShaderMaterial = a[0].get_ref()
		if mat:
			paint(mat, a[1], a[2])


static func cyl(r0: float, r1: float, h: float, segs := 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r0
	c.bottom_radius = r1
	c.height = h
	c.radial_segments = segs
	c.rings = 0
	return c


static func ball(r: float, segs := 20) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = segs
	s.rings = maxi(2, segs / 2)
	return s


static func ring(r0: float, r1: float, rings := 28) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r0
	t.outer_radius = r1
	t.rings = rings
	t.ring_segments = 8
	return t


static func box(x: float, y: float, z: float) -> BoxMesh:
	return BlockMesh.box(Vector3(x, y, z))


static func put(root: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	return Themes._mesh(root, mesh, mat, at, rot, scl)


static func node(root: Node3D, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = at
	root.add_child(n)
	return n


## No glow, no tone curve: the colours as they are written.
static func flat(env: Environment, bg := Color.BLACK) -> void:
	env.background_color = bg
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_white = 1.0
	env.glow_enabled = false
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6


## What floats about in a place (Themes._motes, Act.weather, glows) goes behind the plates and what is written on them.
static func behind(root: Node3D) -> void:
	for n: Node in root.get_children():
		if n is MultiMeshInstance3D:
			var mat := n.material_override as ShaderMaterial
			if mat and mat.shader == Themes.shader_mat("ambient").shader:
				mat.render_priority = -3


## A column of parts up both sides of the well.
static func sides(n: int, y0: float, dy: float, size: Vector3, x := 5.26) -> Array:
	var a := []
	for k in n:
		for s in [-1, 1]:
			a.append([size, Vector3(s * x, y0 + k * dy, 0)])
	return a
