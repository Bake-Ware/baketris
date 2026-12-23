extends SceneTree
## All theme changes in a row, with a time limit on each: as a cycle does them (loaded while the game
## plays, then one turns into the next), and at once with others being made ready at the same time. A change
## that never comes, or a game that stands still, fails; a watchdog says which one it was.
##   godot --headless --path . -s tests/test_themes.gd

const LIMIT := 15000               # ms, one change (its shaders are read while the game holds still for a hit)
const STILL := 30000               # ms without a frame: it has stopped for good

var main: Node
var beat := 0                      # (ms) when the last frame was
var doing := ""
var over := false


func watch() -> void:
	while not over:
		OS.delay_msec(200)
		if Time.get_ticks_msec() - beat > STILL:
			print("FAIL: the game stands still: %s" % doing)
			print("themes: 1 checks, 1 failed")
			OS.kill(OS.get_process_id())


func frame() -> void:
	await process_frame
	beat = Time.get_ticks_msec()


## Nothing borrowed: each of the new ones has its own script, shaders, sounds, style and pictures.
func whole() -> void:
	var seen := {}
	for t in range(More.FIRST, Themes.COUNT):
		var n: String = Themes.NAMES[t]
		var file: String = More.OF[t - More.FIRST].file
		TestLib.ok(ResourceLoader.exists("res://view/more/%s.gd" % file), "%s has a script" % n)
		for s: String in ["block_", "back_"]:
			TestLib.ok(ResourceLoader.exists("res://view/shaders/%s%s.gdshader" % [s, file]), "%s has its %s" % [n, s])
		for p: String in More.pictures(t):
			TestLib.ok(ResourceLoader.exists("res://assets/tex/%s.webp" % p), "%s has its picture %s" % [n, p])
		for s: String in AudioDirector.SFX:
			var w: AudioStreamWAV = load(AudioDirector.sfx_path(t, s)) as AudioStreamWAV
			TestLib.ok(w != null and w.data.size() > 400, "%s has a sound for %s" % [n, s])
			if w:
				var h := hash(w.data)
				TestLib.ok(not seen.has(h), "%s's %s is its own (%s)" % [n, s, seen.get(h, "")])
				seen[h] = "%s %s" % [n, s]


func _initialize() -> void:
	whole()
	beat = Time.get_ticks_msec()
	doing = "starting"
	var dog := Thread.new()
	dog.start(watch)
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await frame()
	main.settings.path = "user://test_themes.json"
	main.settings.song = Settings.MUSIC_OFF
	main.settings.theme_cycle = ThemeCycle.OFF
	main.start_game(Rules.ZEN)
	main.ready_t = 0
	for k in 10:
		await frame()
	var g: Rules = main.ses.game
	var n := 0
	var worst := 0
	for lap in 2:
		for i in Themes.COUNT:
			var t := (i + 1) % Themes.COUNT if lap == 0 else (i * 7 + 3) % Themes.COUNT
			doing = "%s, %s" % [Themes.NAMES[t], "in play" if lap == 0 else "at once, with two more being made ready"]
			var from := Time.get_ticks_msec()
			if lap == 0:
				main.next_theme = t
			else:
				main.view.want((t + 9) % Themes.COUNT)
				main.view.want(t)
				main.set_theme_now(t)
			while (main.next_theme >= 0 or main.theme_now != t or main.view.theme != t or main.view.morphing()) and Time.get_ticks_msec() - from < LIMIT:
				g.py = 20
				g.grav_acc = 0.0
				n += 1
				if n % 30 == 5:
					main.ses.hitstop = 75.0
				await frame()
			worst = maxi(worst, Time.get_ticks_msec() - from)
			TestLib.ok(main.next_theme < 0 and main.view.theme == t and not main.view.morphing(), "%s: on in %d ms" % [doing, Time.get_ticks_msec() - from])
	print("the longest change: %d ms" % worst)
	over = true
	dog.wait_to_finish()
	quit(TestLib.done("themes"))
