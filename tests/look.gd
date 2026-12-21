extends SceneTree
## Pictures to judge the look by, the same on any version of the game: stacks of real pieces (packed by
## a small greedy packer from a fixed seed), fixed moments, and frames through a clear, the four-line
## blast and a smash. Needs a display (a headless compositor) and --fixed-fps 60.
##   godot --path . --fixed-fps 60 -s tests/look.gd -- --fresh --nofocus OUT [themes|all] [moments]
## Moments: empty half top danger drive drop clear quad smash menu theme pause end. Add ":light" for LIGHT.

var main: Node
var out := ""
var pack := {}
var ids := {}

func frames(n: int) -> void:
	for k in n:
		await process_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, name], 0.92)

## Pieces dropped where they fit best into nine columns until the stack is so high; column hole stays open.
func packed(rows: int, seed_: int, hole := 9) -> PackedByteArray:
	var key := [rows, seed_, hole]
	if pack.has(key):
		return pack[key].duplicate()
	var g := PackedByteArray()
	g.resize(Rules.W * Rules.H)
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var bag := []
	var who := PackedInt32Array()
	who.resize(g.size())
	for n in rows * 3:
		if bag.is_empty():
			bag = range(7)
		var t: int = bag.pop_at(r.randi() % bag.size())
		var best := []
		for rot in 4:
			var cl: PackedInt32Array = Rules.CELLS[t][rot]
			for x in range(-2, 9):
				var y := 25
				if not fits(g, cl, x, y, hole):
					continue
				while fits(g, cl, x, y - 1, hole):
					y -= 1
				var s := 0.0
				for k in range(0, 8, 2):
					var c := x + cl[k]
					var ry := y - cl[k + 1]
					s += ry * 1.0
					var b := ry - 1
					while b >= 0 and g[b * 10 + c] == 0:
						if not mine(cl, x, y, c, b):
							s += 9.0
						b -= 1
				if best.is_empty() or s < best[0]:
					best = [s, rot, x, y]
		if best.is_empty():
			break
		var cl: PackedInt32Array = Rules.CELLS[t][best[1]]
		var hi := 0
		for k in range(0, 8, 2):
			hi = maxi(hi, best[3] - cl[k + 1])
		if hi >= rows:
			if n > rows * 9 / 4 - 2:
				break
			continue
		for k in range(0, 8, 2):
			g[(best[3] - cl[k + 1]) * 10 + best[2] + cl[k]] = t + 1
			who[(best[3] - cl[k + 1]) * 10 + best[2] + cl[k]] = n + 1
	pack[key] = g
	ids[key] = who
	return g.duplicate()

func mine(cl: PackedInt32Array, x: int, y: int, c: int, b: int) -> bool:
	for k in range(0, 8, 2):
		if x + cl[k] == c and y - cl[k + 1] == b:
			return true
	return false

func fits(g: PackedByteArray, cl: PackedInt32Array, x: int, y: int, hole: int) -> bool:
	for k in range(0, 8, 2):
		var c := x + cl[k]
		var r := y - cl[k + 1]
		if c < 0 or c > 9 or c == hole or r < 0 or r >= Rules.H or g[r * 10 + c]:
			return false
	return true

func stack(rows: int, seed_: int, hole := 9, full := 0) -> void:
	var g := packed(rows, seed_, hole)
	for r in full:                                         # these rows whole but for the hole
		for c in 10:
			if c != hole and g[r * 10 + c] == 0:
				g[r * 10 + c] = g[r * 10 + c - 1] if c > 0 else 1
	main.ses.game.grid = g
	if "joins" in main.view:
		main.view.joins.put(g, ids[[rows, seed_, hole]])
	main.view.dirty = true

func put(t: int, rot: int, x: int, y: int) -> void:
	var g: Rules = main.ses.game
	g.cur = t; g.rot = rot; g.px = x; g.py = y
	g.grav_acc = 0.0
	main.view.pvis = Vector2(x, y)

func game(mode: int) -> void:
	main.start_game(mode)
	main.ready_t = 0
	main.view.menu_k = 0.0
	main.view.menu_to = 0.0
	main.ui.fade = 0.0
	main.ses.game.queue.assign([Rules.I, Rules.S, Rules.O, Rules.L, Rules.J, Rules.Z, Rules.T])
	main.ses.game.hold = Rules.L
	main.ses.game.score = 48250
	main.ses.game.lines = 27
	await frames(2)

## Where each block of the stack is on the screen, for tools/contrast.py: [kind, x, y] each, and the well's corners.
func cells(name: String) -> void:
	var v: BoardView = main.view
	var g: PackedByteArray = main.ses.game.grid
	var out_ := {"cells": [], "well": [], "size": [root.size.x, root.size.y], "name": Themes.NAMES[v.theme], "way": ["FUSE", "PIECE", "CELLS"][Themes.JOIN[v.theme]] if "JOIN" in Themes else ""}
	var k := Vector2(root.size) / v.get_viewport().get_visible_rect().size
	for i in g.size():
		if g[i]:
			var p := v.on_screen(Vector3(i % 10 - 4.5, i / 10 + 0.5, 0.5)) * k
			out_.cells.append([g[i] - 1, p.x, p.y])
	for c: Vector3 in [Vector3(-5, 0, 0.5), Vector3(5, 20, 0.5)]:
		var p := v.on_screen(c) * k
		out_.well.append_array([p.x, p.y])
	FileAccess.open("%s/%s.json" % [out, name], FileAccess.WRITE).store_string(JSON.stringify(out_))

func level(n: int) -> void:
	main.ses.game.lines = n * 10 - 3
	main.ses.game.level = n

## n shots, at these frames after now.
func film(name: String, at: Array) -> void:
	var f := 0
	for k in at.size():
		await frames(at[k] - f)
		f = at[k]
		await shot("%s_%02d" % [name, k])

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[2]
	DirAccess.make_dir_recursive_absolute(out)
	var themes := range(Themes.COUNT)
	if a.size() > 3 and a[3] != "all":
		themes = Array(a[3].split(",")).map(func(s: String) -> int: return int(s))
	var moments := (a[4] if a.size() > 4 else "half").split(",")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await frames(1)
	main.settings.path = "user://look.json"
	main.settings.song = Settings.MUSIC_OFF
	main.settings.theme_cycle = 0
	for t: int in themes:
		main.settings.theme = t
		main.set_theme_now(t)
		for s0: String in moments:
			var s := s0.get_slice(":", 0)
			var light := s0.ends_with(":light")
			main.view.set_graphics(1.0, light)
			var name := "%02d_%s%s" % [t, s, "_light" if light else ""]
			seed(1)
			main.view.rng.seed = 1
			match s:
				"menu", "theme", "music", "level", "mode":
					main.mode = Rules.MARATHON
					if main.view.portrait:
						main.last_dev = Touch.DEVICE            # (a phone: a finger has the menus)
					main.go_menu()
					main.ui.fade = 0
					main.view.menu_k = 1.0
					stack(7, 3)
					if s != "menu":
						main.go_step(["mode", "level", "music", "theme"].find(s))
					await frames(60)
					await shot(name)
				"empty", "half", "top", "danger", "drive":
					await game(Rules.BAKETRIS)
					stack({"empty": 0, "half": 9, "top": 15, "danger": 18, "drive": 9}[s], 11)
					put(Rules.T, 0, 4, 19 if s == "danger" else 17)
					for k in 60:
						main.ui.ban_t = 9.0
						put(Rules.T, 0, 4, 19 if s == "danger" else 17)
						if s == "drive":
							main.ses.smash.inside = true
							main.ses.energy.e = 1.0
							main.ses.energy.full = true
							main.view.heat_s = 3.0
							main.view.beat = 0.6
						else:
							main.ses.energy.e = 0.4
						await frames(1)
					cells(name)
					await shot(name)
				"drop":
					await game(Rules.BAKETRIS)
					stack(9, 11)
					await frames(40)
					put(Rules.T, 0, 4, 19)
					main.ses.press("hard")
					await film(name, [1, 3, 5, 8, 14])
				"clear":
					await game(Rules.MARATHON)
					stack(9, 11, 9, 2)
					main.ses.game.grid[29] = 1
					await frames(40)
					put(Rules.J, 1, 7, 18)
					main.ses.press("hard")
					await film(name, [1, 4, 8, 13, 20, 30])
				"quad":
					await game(Rules.BAKETRIS)
					stack(12, 7, 9, 4)
					await frames(40)
					put(Rules.I, 1, 7, 18)
					main.ses.press("hard")
					await film(name, [2, 7, 11, 15, 20, 28, 40, 60, 100, 160])
				"smash":
					await game(Rules.ZEN)
					stack(12, 7)
					main.ses.energy.e = 1.0
					main.ses.energy.full = true
					main.view.heat_s = 3.0
					await frames(40)
					put(Rules.J, 1, 4, 19)
					main.ui.ban_t = 9
					main.ses.press("hard")
					await film(name, [3, 8, 11, 15, 20, 28, 40, 60, 100])
				"pause":
					await game(Rules.BAKETRIS)
					stack(9, 11)
					await frames(20)
					main.pause_game()
					await frames(20)
					await shot(name)
				"end":
					await game(Rules.BAKETRIS)
					stack(19, 11)
					if "story" in main:
						for k in 120:
							main.story.append(clampi(int(5 + 4 * sin(k * 0.16) + k * 0.08 + (k % 5)), 0, 20))
						main.story_at = {22: 1, 41: 2, 63: 1, 78: 3, 100: 2}
					main.ses.game._finish(false)
					await frames(120)
					await shot(name)
		if main.has_method("go_menu"):
			main.go_menu()
	quit()
