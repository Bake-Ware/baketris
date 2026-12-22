class_name Bench
extends Node
## SETTINGS, BENCHMARK: the same minute or so of play on every device: eight themes, a computer playing,
## a four-line blast in each; then what it came to, on the screen and in user://benchmark.txt.

const THEMES := ["GARAGE", "GLACIER", "GARDEN", "VOXEL TUBE", "OILS", "FORGE", "KAIJU", "COSMOS"]
const EACH := 8.0                  # s of each that count
const SETTLE := 0.8                # s of each that do not (its first frames)
const BLAST := 3.2                 # s in: the four lines
const PATH := "user://benchmark.txt"
const AGAIN := "The graphics driver was still readying shaders. Run it again: that one counts."

var main: Node
var on := false
var done := false                  # the result is up
var at := 0                        # which theme
var t := -1.0                      # s of it; under 0 it is still being loaded
var waited := 0.0
var blasted := false
var last_us := 0
var bot := Bot.new()
var all: Array = []                # per theme: {"name", "dt": ms each, "gpu": ms each}
var lines: Array = []              # the result: [what, value] each
var was := {}                      # what it puts back
var first_run := false             # a frame so long that shaders were still being readied


func start() -> void:
	was = {"theme": main.theme_now, "vsync": DisplayServer.window_get_vsync_mode(), "fps": Engine.max_fps}
	on = true
	done = false
	at = 0
	all = []
	lines = []
	main.demo = true
	main.next_theme = -1
	main.rest_on = -1
	main.audio.stop_music()
	main.view.menu_to = 0.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)       # (as fast as it goes, where the system lets it)
	Engine.max_fps = 0
	_measure(true)
	_next()


func stop() -> void:
	if not on:
		return
	on = false
	_measure(false)
	DisplayServer.window_set_vsync_mode(was.vsync)
	Engine.max_fps = was.fps
	main._apply_graphics()
	main.ask_theme(was.theme)


func _measure(b: bool) -> void:
	for v: RID in _views():
		RenderingServer.viewport_set_measure_render_time(v, b or main.measures())


func _views() -> Array:
	return [main.get_viewport().get_viewport_rid(), main.view.vp.get_viewport_rid()]


func theme() -> int:
	return Themes.NAMES.find(THEMES[at])


func _next() -> void:
	t = -1.0
	waited = 0.0
	blasted = false
	main.view.want(theme())


func _game() -> void:
	main.ses.start(Rules.ZEN, 7 + at)
	main.ses.go()
	main.view.reset_fx()
	main.ui.clear()
	for i in 40:                                         # a third of a well to begin with
		if i % 10 != (i / 10 * 3 + at) % 10:
			main.ses.game.grid[i] = 1 + (i * 5 + i / 10 + at) % 7
	main.view.dirty = true


## Every frame. ms: the game's.
func tick(ms: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - last_us) / 1000.0
	last_us = now
	if not on or done:
		return
	if t < 0.0:
		waited += ms / 1000.0
		if main.view.ready_to_show(theme()) or waited > 20.0:
			main.set_theme_now(theme())
			_game()
			all.append({"name": THEMES[at], "dt": PackedFloat32Array(), "gpu": PackedFloat32Array()})
			t = 0.0
		return
	t += took / 1000.0
	bot.tick(main.ses, ms, 260.0)
	main.ses.tick(ms)
	if t >= BLAST and not blasted and not main.ses.busy():
		blasted = true
		_four()
	if t > SETTLE:
		all[-1].dt.append(took)
		all[-1].gpu.append(gpu())
	if t >= SETTLE + EACH:
		at += 1
		if at < THEMES.size():
			_next()
		else:
			at = THEMES.size() - 1
			_finish()


func gpu() -> float:
	var g := 0.0
	for v: RID in _views():
		g += RenderingServer.viewport_get_measured_render_time_gpu(v)
	return g


## Four rows with one hole, and the long piece in it.
func _four() -> void:
	var g: Rules = main.ses.game
	g.grid.fill(0)
	for r in 11:
		for c in 10:
			if c != 9 and (r < 4 or (r * 7 + c * 3) % 5):
				g.grid[r * 10 + c] = 1 + (r * 3 + c * 5 + at) % 7
	g.cur = Rules.I
	g.rot = 1
	g.px = 7
	g.py = 18
	main.view.dirty = true
	main.ses.press("hard")


static func low(a: PackedFloat32Array, share: float) -> float:
	var b := a.duplicate()
	b.sort()
	var n := maxi(1, int(b.size() * share))
	var s := 0.0
	for k in n:
		s += b[b.size() - 1 - k]
	return s / n


static func mean(a: PackedFloat32Array) -> float:
	var s := 0.0
	for v in a:
		s += v
	return s / maxf(a.size(), 1)


static func device() -> String:
	var m := OS.get_model_name()
	return m if m != "GenericDevice" else OS.get_distribution_name() if OS.get_distribution_name() != "" else OS.get_name()


func _finish() -> void:
	done = true
	var dt := PackedFloat32Array()
	var gp := PackedFloat32Array()
	for d: Dictionary in all:
		dt.append_array(d.dt)
		gp.append_array(d.gpu)
	var known := mean(gp) > 0.01
	first_run = low(dt, 0.0) > 400.0
	var full: Vector2i = main.get_window().size
	var px: Vector2i = main.view.vp.size
	lines = [["DEVICE", device()], ["GRAPHICS CHIP", RenderingServer.get_video_adapter_name()],
		["AVERAGE", "%.0f fps" % (1000.0 / maxf(mean(dt), 0.01))], ["1% LOW", "%.0f fps" % (1000.0 / maxf(low(dt, 0.01), 0.01))],
		["WORST FRAME", "%.1f ms" % low(dt, 0.0)], ["GPU, AVERAGE", "%.2f ms" % mean(gp) if known else "not known here"],
		["GPU, 1% HIGH", "%.2f ms" % low(gp, 0.01) if known else "not known here"],
		["SCREEN", "%d x %d" % [full.x, full.y]], ["RENDER SCALE", "%d%%%s" % [roundi(100.0 * px.x / maxf(full.x, 1)), " (AUTO)" if main.scale_auto() else ""]],
		["GRAPHICS", "LIGHT" if main.view.light else "FULL"], ["VERSION", ProjectSettings.get_setting_with_override("application/config/version")]]
	var s := "BAKETRIS BENCHMARK  %s\n" % Time.get_datetime_string_from_system(false, true)
	for l: Array in lines:
		s += "%-16s %s\n" % l
	s += "system           %s, %s\n\n%-14s %8s %8s %9s\n" % [OS.get_name(), RenderingServer.get_current_rendering_method(), "theme", "fps", "1% low", "GPU ms"]
	for d: Dictionary in all:
		s += "%-14s %8.0f %8.0f %9.2f\n" % [d.name, 1000.0 / maxf(mean(d.dt), 0.01), 1000.0 / maxf(low(d.dt, 0.01), 0.01), mean(d.gpu)]
	if first_run:
		s += "\n%s\n" % AGAIN
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(s)
		f.close()
	print(s)
	main.ses.running = false


## The flat part (GameUI draws it): what is running, or what it came to.
func draw(ui: GameUI) -> void:
	var w := ui.size.x
	var sr: Rect2 = main.safe_rect()
	if not done:
		var y := sr.end.y - 30.0
		var k := (at + clampf(t / (SETTLE + EACH), 0.0, 1.0)) / THEMES.size()
		ui.draw_rect(Rect2(w * 0.5 - 180, y, 360, 6), Color(1, 1, 1, 0.25))
		ui.draw_rect(Rect2(w * 0.5 - 180, y, 360 * k, 6), ui.col("accent"))
		ui.txt("BENCHMARK  %d / %d    %s stops it" % [at + 1, THEMES.size(), "a tap" if main.by_touch() else main.hint_name("B")], w * 0.5, y - 12, 20, ui.hud_text(), 1, GameUI.SEMI, 7, ui.hud_out())
		ui.hit(Rect2(Vector2.ZERO, ui.size), "key", "B")
		return
	ui._dim(0.72)
	var bw := minf(w - 48.0, 660.0)
	var x := w * 0.5 - bw * 0.5
	var y := maxf(sr.position.y + 20.0, ui.size.y * 0.5 - 390.0)
	ui.panel(Rect2(x, y, bw, 776))
	ui.txt("BENCHMARK", x + 32, y + 56, 44, ui.col("accent"), 0, GameUI.HEAVY)
	var fps: String = lines[2][1]
	ui.txt(fps, x + bw - 32, y + 60, 50, ui.col("text"), 2, GameUI.HEAVY)
	y += 100.0
	for l: Array in lines:
		ui.txt(l[0], x + 32, y, 20, ui.col("text", 0.75))
		var sz := 22
		while GameUI.SEMI.get_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > bw - 250 and sz > 11:
			sz -= 1
		ui.txt(l[1], x + bw - 32, y, sz, ui.col("text"), 2)
		y += 30.0
	y += 18.0
	var top := 0.0
	for d: Dictionary in all:
		top = maxf(top, 1000.0 / maxf(mean(d.dt), 0.01))
	for d: Dictionary in all:                            # a bar a theme: its frames a second, and its lows
		var f := 1000.0 / maxf(mean(d.dt), 0.01)
		var lo := 1000.0 / maxf(low(d.dt, 0.01), 0.01)
		ui.txt(d.name, x + 32, y, 17, ui.col("text", 0.85))
		var bx := x + 190.0
		var full := bw - 190.0 - 120.0
		ui.draw_rect(Rect2(bx, y - 13, full * f / top, 14), ui.col("accent", 0.45))
		ui.draw_rect(Rect2(bx, y - 13, full * lo / top, 14), ui.col("accent"))
		ui.txt("%.0f / %.0f" % [f, lo], x + bw - 32, y, 18, ui.col("text"), 2)
		y += 27.0
	ui.txt("frames a second, and the slowest hundredth.  Saved: %s" % PATH, x + 32, y + 12, 15, ui.col("text", 0.65))
	if first_run:
		ui.txt(AGAIN, x + 32, y + 34, 15, ui.col("accent"))
	ui.txt("%s  BACK" % ("TAP:" if main.by_touch() else main.hint_name("B")), x + bw - 32, y + 60, 20, ui.col("accent"), 2)
	ui.hit(Rect2(Vector2.ZERO, ui.size), "key", "B")
