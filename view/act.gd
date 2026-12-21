class_name Act
extends RefCounted
## What the deep themes' worlds do when a game is played in front of them: small parts, each its own node
## and its own tick, that cost nothing while they are not on.

## Weather that comes with a value (0..1): snow, embers, leaves... p: ambient.gdshader's.
static func weather(root: Node3D, out: Dictionary, n: int, p: Dictionary, by: Callable) -> void:
	Themes._motes(root, n, p)
	var mi: MultiMeshInstance3D = root.get_child(root.get_child_count() - 1)
	var mat := mi.material_override as ShaderMaterial
	var full: float = p.get("power", 1.0)
	var st := {"on": -1.0}
	mi.visible = false
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		var k: float = by.call()
		if absf(k - st.on) < 0.01:
			return
		st.on = k
		mi.visible = k > 0.02
		mat.set_shader_parameter("power", full * k)
		mi.multimesh.visible_instance_count = maxi(1, int(n * clampf(k * 1.4, 0.0, 1.0))))


## Things a blast shakes loose: n of the mesh fall from the places given ([Vector3 middle, Vector3 half
## size] each) and lie on the floor till they fade. floor_y: where that is.
static func shaken(root: Node3D, out: Dictionary, mesh: Mesh, n: int, places: Array, p: Dictionary, floor_y := -2.3, life := 3.6) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	var xfs := []
	var cus := []
	for i in n:
		var q: Array = places[i % places.size()]
		var at: Vector3 = q[0] + (q[1] as Vector3) * Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		xfs.append(Transform3D(Basis().scaled(Vector3.ONE * rng.randf_range(0.5, 1.3)), at))
		cus.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var mat := Themes.shader_mat("shaken", p)
	mat.set_shader_parameter("floor_y", floor_y)
	mat.set_shader_parameter("life", life)
	Themes._multi(root, mesh, mat, xfs, cus)
	var mi: MultiMeshInstance3D = root.get_child(root.get_child_count() - 1)
	mi.custom_aabb = AABB(Vector3(-80, -40, -90), Vector3(160, 120, 120))
	mi.visible = false
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		mi.visible = World.boom_t < life
		if mi.visible:
			mat.set_shader_parameter("t", World.boom_t))


## 1 as a blast goes off, then down: gone after s seconds.
static func blast(s: float) -> float:
	return clampf(1.0 - World.boom_t / s, 0.0, 1.0)


## A thing that takes this long to come and this long to go, following a value.
static func ease_to(now: float, to: float, up := 1.2, down := 0.6) -> float:
	return move_toward(now, to, World.dt * (up if to > now else down))


## A bolt that jumps from a to b: by() gives how strong it is now (0: not there). w: how wide it may stray.
static func bolt(root: Node3D, out: Dictionary, a: Vector3, b: Vector3, w: float, col: Color, by: Callable, p := {}) -> MeshInstance3D:
	var l := a.distance_to(b)
	var q := {"col": col, "len": l, "wide": w, "sway": w * 0.22, "seed_": a.x * 0.37 + b.y * 0.11}
	q.merge(p, true)
	var mat := Themes.shader_mat("bolt", q)
	var mi := Themes._mesh(root, Themes._quad(Vector2(w, l)), mat, (a + b) * 0.5)
	var up := (a - b).normalized()
	var side := up.cross(Vector3.BACK).normalized()
	mi.basis = Basis(side, up, side.cross(up))
	mi.visible = false
	var st := {"on": 0.0}
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		var k: float = by.call()
		mi.visible = k > 0.01
		if absf(k - st.on) > 0.004:
			st.on = k
			mat.set_shader_parameter("power", k))
	return mi


## On and off by itself, more often the higher k (0..1) is: 1 while it is on. i: which of several.
static func spit(i: int, rate: float, k: float) -> float:
	return 1.0 if fposmod(sin(floor(World.time * rate + i * 0.37) * 12.9 + i * 7.0) * 437.5, 1.0) < k else 0.0


## Things that stand about jump when a blast goes off, each in its own time, and land with a wobble.
static func hop(out: Dictionary, nodes: Array, high := 2.0, turn := 0.5) -> void:
	var at := nodes.map(func(n: Node3D) -> Array: return [n.position, n.rotation])
	var st := {"on": false}
	out.tick.append(func(_time: float, _heat: float, _beat: float) -> void:
		var on := World.boom_t < 2.2
		if not on and not st.on:
			return
		st.on = on
		for i in nodes.size():
			var t := maxf(0.0, World.boom_t - 0.05 - 0.03 * (i % 7))
			var up := maxf(0.0, sin(t * 6.5)) * exp(-t * 2.6) if on else 0.0
			nodes[i].position = at[i][0] + Vector3(0, up * high * (0.7 + 0.13 * (i * 5 % 7)), 0)
			nodes[i].rotation = at[i][1] + Vector3(0, 0, sin(t * 11.0 + i) * exp(-t * 3.0) * turn * (1.0 if i % 2 else -1.0) if on else 0.0))
