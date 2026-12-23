extends SceneTree
## Records real gameplay for the download page, with Godot's movie writer (fixed 60 fps, the
## engine's own sound in sync). The CPU (BRUTAL) plays; the board and the queue are set up so a
## short loop holds the things worth showing. It prints the frame of every event (EVENT lines) so
## the right stretch can be cut out. Run it on a headless compositor at a phone's size:
##   RES=1080x2400 tools/record.sh SCENE            (SCENE: hero, clip:THEME, play:THEME (as clip, from a cool meter), tour:THEME,THEME,..., table)
##   godot --path . --write-movie OUT.avi --fixed-fps 60 -s tools/record_gameplay.gd -- --fresh --nofocus SCENE SECONDS

var main: Node
var f := 0                       # frames since the scene began (after the themes are warm)
var cpu: Cpu
var cpus := {}
var packer: RefCounted = load("res://tests/packer.gd").new()

func frames(n: int) -> void:
	for k in n:
		await process_frame

func event(what: String) -> void:
	print("EVENT %d %s" % [f, what])

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var scene: String = a[2]
	var secs := float(a[3]) if a.size() > 3 else 30.0
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	var s: Settings = main.settings
	s.path = "user://record.json"
	s.song = 0
	s.theme_cycle = ThemeCycle.OFF
	s.shake = 3
	s.ghost = true
	main.view.shake_m = main.SHAKE[3]
	var themes: Array = []
	match scene:
		"hero":
			themes = [Themes.NAMES.find("GARDEN"), Themes.NAMES.find("FORGE"), Themes.NAMES.find("GLACIER")]
		"table":
			themes = [Themes.NAMES.find("COSMOS")]
		_:
			themes = [Themes.NAMES.find(scene.substr(5).replace("_", " "))]
	if scene.begins_with("tour:"):
		themes = Array(scene.substr(5).replace("_", " ").split(",")).map(func(n: String) -> int: return Themes.NAMES.find(n))
	if themes.has(-1):
		printerr("no theme of that name: ", scene)
		quit(1)
		return
	for t: int in themes:                                   # everything warm first (the start is cut off)
		main.set_theme_now(t)
		await frames(90)
	s.theme = themes[0]                                     # (a game starts in the picked theme)
	main.set_theme_now(themes[0])
	await frames(60)
	print("START %d" % Engine.get_process_frames())
	if scene.begins_with("table"):
		await table(secs)
	else:
		await single(themes, secs, scene == "hero" or themes.size() > 1, 0.30 if scene.begins_with("play:") else -1.0)
	quit()

func fill(st: Rules, ready_rows: int, more: int, seed_: int) -> void:
	var g: PackedByteArray = packer.packed(ready_rows + more, seed_, 9)      # real pieces, the right-hand column open
	for row in ready_rows:                                  # these rows whole but for it
		for c in 9:
			if g[row * 10 + c] == 0:
				g[row * 10 + c] = g[row * 10 + c - 1] if c > 0 else 1
	st.grid = g
	if st == main.ses.game and main.view.table_draw == null:
		main.view.joins.put(g, packer.ids[[ready_rows + more, seed_, 9]])

func single(themes: Array, secs: float, hero: bool, from := -1.0) -> void:
	main.start_game(Rules.BAKETRIS)
	main.ready_t = 0
	main.view.menu_k = 0.0
	main.view.menu_to = 0.0
	main.ui.fade = 0.0
	await frames(2)
	main.ui.toast_t = 0.0
	var ses: Session = main.ses
	var g := ses.game
	fill(g, 4, 3, 7)
	g.queue[1] = Rules.I
	ses.energy.e = from if from >= 0.0 else (0.55 if hero else 0.9)
	main.view.dirty = true
	cpu = Cpu.new(Cpu.BRUTAL, 11)
	ses.blast_started.connect(func(k: int, ch: int, _c: Vector2) -> void: event("blast kind %d chain %d" % [k, ch]))
	ses.smashed.connect(func(_i: Dictionary) -> void: event("smash"))
	ses.overdrive_entered.connect(func(_x: bool) -> void: event("overdrive"))
	var last_piece := -1
	var morphs := []
	for k in range(1, themes.size()):
		morphs.append([int(secs * 60 * k * (0.36 if themes.size() == 3 else 1.0 / themes.size())), themes[k]])
	var was_morph := false
	while f < int(secs * 60):
		if main.state != main.PLAY:
			main.state = main.PLAY                           # (never a pause or a game over in shot)
		cpu.tick(ses, 1000.0 / 60.0)
		if g.pieces != last_piece:                           # an I every few pieces: 4-line clears to show
			last_piece = g.pieces
			if g.pieces % 5 == 2 and g.queue.size() > 2:
				g.queue[2] = Rules.I
		for m: Array in morphs:
			if f == m[0]:
				main.next_theme = m[1]
		var mo: bool = main.view.morphing()
		if mo and not was_morph:
			event("morph to %s" % Themes.NAMES[main.view.morph_to if main.view.morph_to >= 0 else main.view.theme])
		was_morph = mo
		if g.over or g.topped:
			event("topped: a fresh board")
			fill(g, 4, 2, f)
			g.over = false
		await process_frame
		f += 1

func table(secs: float) -> void:
	var m: Multi = main.multi
	m.slots = []
	for i in 4:
		m.slots.append({"kind": Multi.CPU, "device": -1, "cpu": Cpu.BRUTAL, "level": 6})
	main.start_multi(Multi.M_VERSUS)
	m.ready_t = 0
	main.view.menu_k = 0.0
	main.view.menu_to = 0.0
	main.ui.fade = 0.0
	await frames(3)
	for st: Seat in m.seats:
		fill(st.game, 4 if st.index == 1 else 2, 3, st.index * 13 + 5)
		st.energy.e = 0.8
	m.seats[1].game.queue[0] = Rules.I
	m.seats[2].game.queue[1] = Rules.I
	m.table.blasted.connect(func(o: Seat, _k: int, hits: Array, _s: Dictionary, _c: int) -> void: event("table blast from P%d hits %d" % [o.index + 1, hits.size()]))
	while f < int(secs * 60):
		await process_frame
		f += 1
