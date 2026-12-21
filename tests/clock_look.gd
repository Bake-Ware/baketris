extends SceneTree
## The picture's side of test_clock: with the clock half an hour old the energy steps 0 1 2 3 0, and from
## one frame to the next the picture may not change more than it does at a steady energy. Prints a line a
## theme, how much faster the steps are than the fastest steady one, and WORSE where it races. Runs on
## older versions of the game too. Needs a GPU and a display (a headless compositor), a small window.
##   godot --path . --fixed-fps 60 -s tests/clock_look.gd -- --fresh --nofocus [themes|all]
const AT := 1800.0
const HOLD := 70                 # frames at each energy
var main: Node
var last := PackedByteArray()

func frames(n: int) -> void:
	for k in n:
		await process_frame

## How much of the picture changed since the last call: the mean over a small copy, in 1/255.
func change() -> float:
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(96, 60, Image.INTERPOLATE_BILINEAR)
	var b := im.get_data()
	var d := 0
	if last.size() == b.size():
		for i in range(0, b.size(), 3):
			d += absi(b[i] - last[i]) + absi(b[i + 1] - last[i + 1]) + absi(b[i + 2] - last[i + 2])
	last = b
	return d / float(b.size())

## A typical fast frame of these: the third biggest in ten.
func fast(a: Array) -> float:
	a = a.duplicate()
	a.sort()
	return a[int(a.size() * 0.75)]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await frames(1)
	main.settings.path = "user://look.json"
	main.settings.song = Settings.MUSIC_OFF
	main.settings.theme_cycle = 0
	Engine.time_scale = 600.0        # the older shaders' TIME
	await frames(int(AT / 10.0))
	Engine.time_scale = 1.0
	main.view.time = AT
	if "clock" in main.view:
		main.view.clock = AT
	var bad := 0
	for t: int in range(Themes.COUNT) if a.size() < 3 or a[2] == "all" else Array(a[2].split(",")).map(func(s: String) -> int: return int(s)):
		main.settings.theme = t
		main.set_theme_now(t)
		main.start_game(Rules.ZEN)
		main.ready_t = 0
		main.view.menu_k = 0.0
		main.view.menu_to = 0.0
		var steady := []
		var step := []
		main.view.heat_over = 0
		main.view.heat_s = 0.0
		await frames(20)
		for h: int in [1, 2, 3, 0]:
			main.view.heat_over = h
			var from: float = main.view.heat_s
			var win := []
			for k in HOLD:
				main.ses.game.py = 18
				main.ses.game.grav_acc = 0.0
				main.view.beat = 0.0
				main.ui.ban_t = 9.0
				var d := await change()
				if k > 1 and k < 24:
					win.append(d)
				elif k == 40:
					main.view.heat_s = float(h)          # (the last of the easing, times half an hour, is still a race)
				elif k >= 45:
					steady.append(d)
			step.append(fast(win))
		var s := fast(steady)
		var m: float = step.max()
		var worse: bool = m > s * 1.7 + 1.6
		bad += int(worse)
		print("%-14s steady %5.2f  steps %5.2f  x%.1f %s" % [Themes.NAMES[t], s, m, m / maxf(s, 0.05), "WORSE" if worse else ""])
	print("clock_look: %d of them race" % bad)
	quit()
