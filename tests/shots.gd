extends SceneTree
## Renders the game's states to PNG (needs a display: run it in a headless compositor).
##   godot --path . -s tests/shots.gd -- --fresh --nofocus OUT [theme,theme...] [state,state...]

var main: Node
var out := ""

func frames(n: int) -> void:
	for k in n:
		await process_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])

func fill(rows: int, seed_: int, gap := -1) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	main.ses.game.grid.fill(0)
	for row in rows:
		var hole := r.randi() % 10 if gap < 0 else gap
		for c in 10:
			if c != hole and (row < rows - 3 or r.randf() < 0.65):
				main.ses.game.grid[row * 10 + c] = 1 + r.randi() % 7
	main.view.dirty = true

func put(t: int, rot: int, x: int, y: int) -> void:
	var g: Rules = main.ses.game
	g.cur = t; g.rot = rot; g.px = x; g.py = y
	main.view.pvis = Vector2(x, y)

func game(mode: int) -> void:
	main.start_game(mode)
	main.ready_t = 0
	main.view.menu_k = 0.0
	main.ui.fade = 0.0
	await frames(3)

## A table of n (all CPUs but the first), their wells filled a little, in play.
func table(n: int, mode := Multi.M_VERSUS) -> void:
	var m: Multi = main.multi
	m.slots = []
	for i in n:
		m.slots.append({"kind": Multi.HUMAN if i == 0 else Multi.CPU, "device": 0 if i == 0 else -1, "cpu": i % 4, "level": 1})
	main.mode = mode
	main.start_multi(mode)
	m.ready_t = 0
	main.view.menu_k = 0.0
	main.ui.fade = 0.0
	await frames(3)
	m.bots.clear()
	for st in m.seats:
		var r := RandomNumberGenerator.new()
		r.seed = st.index * 7 + 3
		st.game.grid.fill(0)
		var rows := 4 + r.randi() % 8
		for row in rows:
			var hole := r.randi() % 10
			for c in 10:
				if c != hole and (row < rows - 3 or r.randf() < 0.65):
					st.game.grid[row * 10 + c] = 1 + r.randi() % 7
		st.game.hold = st.index % 7
		st.game.cur = (st.index + 2) % 7
		st.game.py = 17
		st.running = false

func m_top(st: Seat) -> void:
	st.running = true
	st.game.score = 12000
	for i in Rules.W * 22:
		st.game.grid[i] = 1 + i % 7 if i % Rules.W != 0 else 0
	st.game.cur = -1
	st.stash = []
	st.game.next_piece()

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[2]
	var themes := range(Themes.COUNT)
	if a.size() > 3 and a[3] != "all":
		themes = []
		for s in a[3].split(","):
			themes.append(int(s))
	var states := "play,armed,over,smash,blast,kaboom,zen,menu,settings,pause,end".split(",")
	if a.size() > 4:
		states = a[4].split(",")
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await frames(1)
	main.settings.path = "user://shots.json"
	for t: int in themes:
		main.settings.theme = t
		main.set_theme_now(t)
		for s in states:
			seed(1)
			main.view.rng.seed = 1
			match s:
				"menu":
					main.go_menu()
					main.ui.fade = 0
					fill(7, 3)
					main.view.menu_k = 1.0
					await frames(60)
				"mode", "level", "music", "theme":
					main.mode = Rules.MARATHON
					main.go_menu()
					main.view.menu_k = 1.0
					main.go_step(["mode", "level", "music", "theme"].find(s))
					await frames(40)
				"settings":
					main.go_menu()
					main.view.menu_k = 1.0
					main.open_settings(0)
					await frames(40)
				"controls":
					main.go_menu()
					main.view.menu_k = 1.0
					main.state = main.CONTROLS
					await frames(10)
				"morph":                                  # into the next theme, at four moments
					await game(Rules.BAKETRIS)
					fill(8, 2)
					put(Rules.T, 0, 4, 14)
					main.ses.game.hold = Rules.I
					await frames(30)
					var to: int = themes[(themes.find(t) + 1) % themes.size()]
					main.view.prepare(to)
					main.view.morph(to, 1.3)
					for q in 4:
						while main.view.morph_to >= 0 or main.view.morph_k < [0.2, 0.4, 0.6, 0.8][q]:
							await frames(1)
							put(Rules.T, 0, 4, 14)
						await shot("%d_morph%d" % [t, q])
					await frames(60)
				"padplay":                               # TOUCH PAD on (a phone's)
					main.settings.touch_pad = true
					main._orient()
					await game(Rules.BAKETRIS)
					fill(8, 2)
					put(Rules.T, 0, 4, 14)
					main.ses.game.hold = Rules.I
					await frames(50)
					await shot("%d_%s" % [t, s])
					main.settings.touch_pad = false
					main._orient()
					continue
				"play":
					await game(Rules.BAKETRIS)
					fill(8, 2)
					put(Rules.T, 0, 4, 14)
					main.ses.game.hold = Rules.I
					await frames(50)
				"armed":
					await game(Rules.BAKETRIS)
					fill(9, 5)
					put(Rules.L, 1, 4, 18)
					main.ses.energy.e = 1.0
					main.ses.energy.full = true
					main.view.heat_s = 3.0
					await frames(90)
					main.view.heat_s = 3.0
					await frames(2)
				"drive":                                  # OVERDRIVE, unarmed: the theme pushed all the way
					await game(Rules.BAKETRIS)
					fill(8, 2)
					put(Rules.T, 0, 4, 14)
					main.ses.game.hold = Rules.I
					main.ses.smash.inside = true
					for k in 50:
						main.ses.energy.e = 1.0
						main.ses.energy.full = true
						main.view.heat_s = 3.0
						main.view.beat = 0.6
						await frames(1)
				"over":
					await game(Rules.BAKETRIS)
					fill(6, 5)
					main.ses.energy.e = 1.0
					main.ses.energy.full = true
					await frames(22)
				"smash", "smash2":
					await game(Rules.ZEN)
					fill(11, 5)
					put(Rules.J, 1, 4, 19)
					main.ses.energy.e = 1.0
					main.ses.energy.full = true
					main.view.heat_s = 3.0
					await frames(2)
					main.ui.ban_t = 9
					main.ses.press("hard")
					await frames(6 if s == "smash" else 12)
				"blast":
					await game(Rules.BAKETRIS)
					fill(12, 7, 9)
					put(Rules.I, 1, 7, 18)
					main.ses.press("hard")
					while main.ses.blast.used == 0:
						await frames(1)
					await frames(14)
				"casc", "casc2", "casc3":               # the third blast of a cascade, at three moments
					await game(Rules.BAKETRIS)
					fill(14, 7, 9)
					main.ses.game.cur = -1
					main.ses.chain = 2
					main.ses.pending = {"kind": Blast.BAKETRIS, "centre": Vector2(0, 1.5), "fixed": PackedInt32Array()}
					main.ses.hitstop = 0.0
					while main.ses.blast.used == 0:
						await frames(1)
					await frames({"casc": 9, "casc2": 22, "casc3": 52}[s])
				"kaboom":
					await game(Rules.MARATHON)
					fill(10, 8, 9)
					put(Rules.I, 1, 7, 18)
					main.ses.press("hard")
					await frames(7)
				"zen":
					await game(Rules.ZEN)
					fill(19, 6)
					for c in range(2, 8):
						for r in range(18, 22):
							main.ses.game.grid[r * 10 + c] = 1 + (c + r) % 7
					main.ses.press("hard")
					main.ses.clock += 200
					while main.ses.blast.used == 0:
						main.ses.clock += 200
						main.ses.press("hard")
						await frames(1)
					await frames(32)
				"mp2", "mp3", "mp4", "mp5", "mp6", "mp8":
					await table(int(s.substr(2)))
					await frames(40)
				"mpblast", "mpblast2":                  # P1's 4-line blast, and its shock in the wells beside
					await table(3 if s == "mpblast" else 6)
					var st: Seat = main.multi.seats[1 if s == "mpblast" else 1]
					st.running = true
					for row in 4:
						for c in 10:
							st.game.grid[row * 10 + c] = 1 + (row + c) % 7
					for row in range(4, 12):
						for c in 10:
							st.game.grid[row * 10 + c] = 1 + (row * 3 + c) % 7 if c != (row % 10) else 0
					await frames(2)
					main.multi.table.blast_from(st, Blast.BAKETRIS, Vector2(0, 2), PackedInt32Array(), 1)
					while main.multi.table.blast.used == 0:
						await frames(1)
					await frames(16)
				"mpsa":                                 # SCORE ATTACK, three, one just topped out
					main.settings.mp_minutes = 3
					await table(3, Multi.M_SCORE)
					await frames(20)
					m_top(main.multi.seats[1])
					await frames(30)
				"lobby", "lobbysa":
					if s == "lobbysa":
						main.mode = Multi.M_SCORE
						main.go_menu()
						main.view.menu_k = 1.0
						main.go_step(main.STEP_PLAYERS)
						await frames(40)
						await shot("%d_%s" % [t, s])
						continue
					main.mode = Multi.M_VERSUS
					main.go_menu()
					main.view.menu_k = 1.0
					main.go_step(main.STEP_PLAYERS)
					await frames(40)
				"pause":
					await game(Rules.BAKETRIS)
					fill(8, 2)
					await frames(5)
					main.pause_game()
					await frames(5)
				"end":
					await game(Rules.BAKETRIS)
					fill(19, 2)
					main.ses.game._finish(false)
					await frames(60)
			await shot("%d_%s" % [t, s])
	quit()
