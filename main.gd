extends Node
## Baketris: the game's states, the pad, and what each event sounds and shows like.

enum { BOOT, MENU, SETTINGS, CONTROLS, READY, PLAY, PAUSE, OVER, MULTI, BENCH, SONGS }       # MULTI: a table (multi.gd has it); BENCH: the benchmark (bench.gd); SONGS: finding and adding songs (ui/song_shelf.gd)
const MENU_ITEMS := ["BAKETRIS", "ZEN", "MARATHON", "SPRINT", "ULTRA", "VERSUS", "SCORE ATTACK", "SETTINGS", "CONTROLS", "QUIT"]
const MENU_MODE := [Rules.BAKETRIS, Rules.ZEN, Rules.MARATHON, Rules.SPRINT, Rules.ULTRA, Multi.M_VERSUS, Multi.M_SCORE]
const DOES := ["TEST VOICE", "BENCHMARK", "FIND SONGS", "ADD A MIDI", "BACK"]       # settings that are something to do, not to set
const ROWS := ["THEME", "THEME CYCLE", "CYCLE FROM", "CYCLE ORDER", "SONG", "FIND SONGS", "ADD A MIDI", "MASTER VOLUME", "MUSIC VOLUME", "EFFECTS VOLUME", "ANNOUNCER", "ANNOUNCER VOLUME", "BAKETRIS CALL", "TEST VOICE",
	"ENERGY", "OVERDRIVE SMASH", "GHOST", "DAS", "ARR", "SOFT DROP", "D-PAD / STICK UP", "SCREEN SHAKE", "REDUCE FLASHES", "RUMBLE", "BACK"]
enum { STEP_MODE, STEP_LEVEL, STEP_MUSIC, STEP_THEME, STEP_PLAYERS }       # the start-game wizard (state MENU)
const STEP_NAMES := ["MODE", "LEVEL", "MUSIC", "THEME", "PLAYERS"]
const SONG_ITEMS := ["FIND SONGS", "ADD A MIDI"]       # after the songs in the MUSIC step
const TAB_ALL := 1
const CYCLE_ROWS := ["CHANGE", "FROM", "ORDER"]
const TOUCH_ROWS := ["TOUCH PAD", "DRAG SPEED"]       # a touch screen's own settings
const REST := 0.14                     # s the cursor rests on a theme before it is loaded
const PAUSE_ITEMS := ["RESUME", "RESTART", "SETTINGS", "MENU"]
const OVER_ITEMS := ["AGAIN", "MENU"]
const TEST_CALLS := ["baketris", "overdrive", "charged", "surging", "almost", "smash", "cascade2", "cascade5", "danger", "levelup", "start", "newbest", "allclear"]
const PAD := {JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right", JOY_BUTTON_DPAD_DOWN: "soft", JOY_BUTTON_DPAD_UP: "hard_up",
	JOY_BUTTON_A: "cw", JOY_BUTTON_B: "ccw", JOY_BUTTON_Y: "180", JOY_BUTTON_X: "hold", JOY_BUTTON_LEFT_SHOULDER: "hold",
	JOY_BUTTON_RIGHT_SHOULDER: "hold", JOY_BUTTON_START: "pause", JOY_BUTTON_BACK: "pause"}
const KEYS := {KEY_LEFT: "left", KEY_RIGHT: "right", KEY_DOWN: "soft", KEY_S: "soft", KEY_UP: "hard", KEY_SPACE: "hard", KEY_X: "cw",
	KEY_ENTER: "cw", KEY_Z: "ccw", KEY_CTRL: "ccw", KEY_A: "180", KEY_C: "hold", KEY_SHIFT: "hold", KEY_ESCAPE: "pause", KEY_P: "pause"}
const ALMOST := 0.86                   # the meter's last stretch
const DANGER := 16                     # rows: near the top
const SHAKE := [0.0, 0.4, 0.7, 1.0]
const CALM_FLASH := 0.25                 # REDUCE FLASHES: what is left of one
const MENU_W := 770.0                   # on its side, how wide the menus' column is (in UI units)
const WIDEST := 2.4                      # the widest picture (21:9 and a little more); wider screens get bars
const BUZZ := [[0.35, 0.15, 0.03], [1.0, 0.8, 0.06], [0.6, 1.0, 0.10], [0.8, 1.0, 0.16], [1.0, 1.0, 0.45], [1.0, 1.0, 0.6],
	[0.22, 0.0, 0.03], [0.15, 0.0, 0.012]]   # weak, strong, seconds (6: the tick of a banked charge in play; 7: a held piece's step)
const TICK_EVERY := 0.24                 # s between those ticks

var settings := Settings.new()
var rows: Array = ROWS                   # the settings' rows: ROWS, and on a touch screen its own too
var touch: Touch
var ses: Session
var view: BoardView
var ui: GameUI
var audio: AudioDirector
var shelf: SongShelf
var shelf_from := MENU                 # where SONGS returns
var bot := Bot.new()
var state := BOOT
var boot_i := 0
var tab := TAB_ALL                    # the theme step's: favourites, all, the groups, the cycle
var tab_t := 9.0                      # since it changed
var picked := false                   # a theme was picked by hand since the last game began
var rest_t := 0.0
var rest_on := -1                     # the theme the cursor is resting on
var tab_mem := {}                     # tab -> where its cursor was
var theme_entry := -1                 # the picked theme when the THEME step was come to: B puts it back
var theme_to := 0                     # the theme asked for (theme_now until it is loaded)
var upcoming := -1                    # a cycle's next one
var theme_now := 0                    # the theme that is on (settings.theme is the picked one)
var cycle := ThemeCycle.new(Themes.COUNT)
var next_theme := -1                  # a switch waiting for the blast to be over
var looked_us := 0                    # when the themes were last looked after
var bar_wait := 0.0                   # how long a ready one has waited for the music, and the frame it was last asked in
var bar_look := -9
var back_to := MENU                   # where SETTINGS returns
var sel := 0
var step := STEP_MODE
var mode := Rules.BAKETRIS
var ready_t := 0.0
var go_played := false
var over_t := 0.0
var story := PackedByteArray()      # the game that is played: how high the stack was after each piece
var story_at := {}                 # ... and which of them did something: 1 four rows, 2 a blast, 3 a smash
var new_best := false
var own_game := false              # the game in the well is the player's: not the menus' demo (ZEN too), a table's, the benchmark's
var best_was := 0                  # the best when it began: the one to beat, on the screen till it ends
var keep_t := 0.0
var test_call := -1
var joy_x := 0
var joy_y := 0
var trig_l := false
var trig_r := false
var nav_hold := ""
var nav_t := 0.0
var pad_dev := 0
var last_dev := 0                     # the pad (or the keyboard) last used: the first player's on the join screen
var multi: Multi
var bench: Bench
var moved_snd := false
var demo := false
var fresh_game := false
var said_hundred := false
var said_ten := false
var almost := false
var danger := false
var ultra_left := 0.0
var quitting := false
var cold: Array = []                  # themes this install has never drawn: their shaders are not compiled yet
var cold_key := ""
var idle_t := 0.0


func _ready() -> void:
	get_tree().auto_accept_quit = false
	Packs.setup()
	if Packs.on:
		add_child(Packs.new())
	var first_run := not FileAccess.file_exists(settings.path)
	if not OS.get_cmdline_user_args().has("--fresh"):
		settings.load_file()
	if first_run and web_ios():                        # an iPhone's or iPad's browser: light to begin with
		settings.graphics = 1
		settings.render_scale = Settings.SCALES.find(0.7) + 1
	if not OS.get_cmdline_user_args().has("--fresh") and DisplayServer.get_name() != "headless" and not OS.has_feature("web"):
		_cold_start()                                   # (a browser readies each theme as it comes, paced: all of them in the menus would stutter them)
	ses = Session.new(settings)
	add_child(ses)
	view = BoardView.new()
	add_child(view)
	view.cold = cold.duplicate()
	multi = Multi.new()
	multi.main = self
	add_child(multi)
	bench = Bench.new()
	bench.main = self
	add_child(bench)
	touch = Touch.new()
	touch.main = self
	add_child(touch)
	if Touch.available():
		rows = ROWS.slice(0, ROWS.size() - 1) + TOUCH_ROWS + (["SCREEN"] if mobile() else []) + ["BACK"]
	if Touch.available():
		rows[rows.find("RUMBLE")] = "HAPTICS"
	if web_ios():
		rows.erase("HAPTICS")                           # (Safari cannot vibrate, nor a pad's motors)
		rows.erase("RUMBLE")
	if phone():
		rows = rows.slice(0, rows.size() - 1) + ["GRAPHICS", "RENDER SCALE"] + (["FRAME RATE"] if rates().size() > 1 else []) + (["CAMERA TILT"] if mobile() or not OS.has_feature("web") else []) + ["BENCHMARK", "BACK"]
	else:
		rows = rows.slice(0, rows.size() - 1) + ["DISPLAY", "BENCHMARK", "BACK"]
	audio = AudioDirector.new()
	audio.settings = settings
	add_child(audio)
	shelf = SongShelf.new()
	shelf.main = self
	add_child(shelf)
	mode = settings.mode
	theme_now = settings.theme_at if settings.theme_cycle else settings.theme
	theme_to = theme_now
	audio.use_theme(theme_now)
	var ul := CanvasLayer.new()
	ul.layer = 1
	add_child(ul)
	ui = GameUI.new()
	ui.main = self
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ul.add_child(ui)
	var pl := CanvasLayer.new()
	pl.layer = 10
	add_child(pl)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = Themes.shader_mat("post")
	pl.add_child(rect)
	view.post = rect.material
	view.post_rect = rect
	view.shake_m = SHAKE[settings.shake]
	view.flash_m = CALM_FLASH if settings.calm_flash else 1.0
	view.show_ghost = settings.ghost
	view.tilt_on = settings.tilt and phone()
	view.setup(ses, theme_now)
	ses.moved.connect(func() -> void: moved_snd = true)
	ses.rotated.connect(func() -> void: _snd("rot", 0.5))            # (_snd: never the demo's)
	ses.held.connect(func() -> void:
		_snd("hold", 0.6)
		buzz(0))
	ses.hard_dropped.connect(_on_hard)
	ses.locked.connect(_on_locked)
	ses.ended.connect(_on_end)
	ses.energy_step.connect(_on_step)
	ses.overdrive_entered.connect(_on_overdrive)
	ses.charge_moved.connect(_on_charge)
	ses.smashed.connect(_on_smash)
	ses.blast_started.connect(_on_blast)
	ses.blast_landed.connect(_on_landed)
	ses.landing_row.connect(_on_landing_row)
	ses.blast.glass_hit.connect(func(_at: Vector3) -> void:
		_snd("thud", 1.0, 0.92 + randf() * 0.16)
		buzz(3))
	view.cracks_cb = ui.crack
	get_window().size_changed.connect(_orient)
	_orient()
	_apply_screen()
	if measures():
		for v: RID in [get_viewport().get_viewport_rid(), view.vp.get_viewport_rid()]:
			RenderingServer.viewport_set_measure_render_time(v, true)
	auto.scale = 0.8 if phone() else 1.0
	auto.miss = phone()
	if phone():
		_apply_graphics()
	ses.zen_topped.connect(_on_zen)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	if OS.has_feature("template") and settings.window == 1:
		_apply_window()                                # (an exported build starts on the whole screen)
	for i in 60:                                       # something on its materials while they warm
		ses.game.grid[i] = 1 + i % 7
	if (OS.has_feature("web") and str(JavaScriptBridge.eval("location.search", true)).contains("smoke")) or " ".join(OS.get_cmdline_user_args()).contains("--smoke"):
		var smoke: Node = load("res://web/smoke.gd").new()      # the browser build's smoke run (web/smoke.gd)
		smoke.set("main", self)
		add_child(smoke)


## The loading screen: until the theme it starts in is ready (the rest come as they are wanted).
func _boot() -> void:
	boot_i += 1
	if boot_i == 3:
		view.set_theme(theme_now, true)
		ses.game.next_piece()
	if boot_i > 8:
		ses.game.grid.fill(0)
		ui.fade = 1.0
		if OS.get_cmdline_user_args().has("--time"):
			print("ready after %d ms" % Time.get_ticks_msec())
		go_menu()
		if audio.music.why:                              # (no player here: the game goes on without music, and says so once)
			ui.tip(audio.music.why)
		shelf.from_outside(OS.get_cmdline_args())
		SongLibrary.begin()


## Puts a theme on now: at once, or the picture turning into it (quickly, under the wizard's
## cursor; or in play, with the music's style crossing on the bar line in the middle of it).
enum { AT_ONCE, QUICK, GENTLY }
func set_theme_now(t: int, how := AT_ONCE) -> void:
	theme_now = t
	theme_to = t
	settings.theme_at = t
	audio.use_theme(t, how != AT_ONCE)               # the style crosses on the bar line
	if how == AT_ONCE:
		view.set_theme(t)
	else:
		view.morph(t, BoardView.MORPH_T if how == GENTLY else BoardView.MORPH_QUICK)
	if how == GENTLY:
		ui.toast(Themes.NAMES[t])
	_look_ahead()


## A theme wanted on as soon as it is loaded (the wizard's cursor, a new game).
func ask_theme(t: int) -> void:
	theme_to = t
	view.want(t)
	audio.want_theme(t)


## Loads what a cycle will want next, ahead of time.
func _look_ahead() -> void:
	upcoming = -1
	if settings.theme_cycle != ThemeCycle.OFF:
		cycle.use(settings.pool())
		upcoming = cycle.next(theme_now, settings.theme_shuffle)
		view.want(upcoming)
		audio.want_theme(upcoming)


## Compiling a theme's shaders the first time takes up to a second or two. So that it is not in
## play, the menu goes through the themes an install has not drawn yet, when nothing is pressed.
const COLD := "user://drawn.json"
func _cold_start() -> void:
	var pck := OS.get_executable_path().get_basename() + ".pck"
	cold_key = "%s %d" % [ProjectSettings.get_setting("application/config/version"), FileAccess.get_modified_time(pck if FileAccess.file_exists(pck) else OS.get_executable_path())]
	cold = range(Themes.COUNT)
	var f := FileAccess.open(COLD, FileAccess.READ)
	if f:
		var d: Variant = JSON.parse_string(f.get_as_text())
		if d is Dictionary and d.get("key") == cold_key and d.get("left") is Array:
			cold = (d.left as Array).map(func(v: Variant) -> int: return int(v)).filter(func(v: int) -> bool: return v >= 0 and v < Themes.COUNT)


func _cold_tick(dt: float) -> void:
	idle_t += dt
	if cold.is_empty():
		return
	for t: int in view.built:
		if view.built[t].state == BoardView.READY and cold.has(t):
			cold.erase(t)
			var f := FileAccess.open(COLD, FileAccess.WRITE)
			if f:
				f.store_string(JSON.stringify({"key": cold_key, "left": cold}))
			break
	if state in [MENU, CONTROLS, SETTINGS, SONGS] and idle_t > 1.5 and theme_to == theme_now and view.tasks.is_empty() and not view.morphing() and not view.loading() and not cold.is_empty():
		view.want(cold[0])


func _themes_tick(dt: float) -> void:
	var now := Time.get_ticks_usec()
	var frame := (now - looked_us) / 1e6             # real time since the last look (dt has its limit)
	looked_us = now
	_cold_tick(dt)
	tab_t += dt
	if rest_on >= 0:
		rest_t -= dt
		if rest_t <= 0.0:
			ask_theme(rest_on)
			rest_on = -1
	if theme_to != theme_now and view.ready_to_show(theme_to):
		set_theme_now(theme_to, QUICK)
	var playing := (state == PLAY and not ses.busy()) or (state == MULTI and multi.state == Multi.PLAY) or (demo_cycles() and not ses.busy())
	if next_theme >= 0 and playing and not view.morphing():
		if packs_failed(next_theme):
			next_theme = _fetched_instead(next_theme)
		if not view.ready_to_show(next_theme) or not packs_in(next_theme):
			view.want(next_theme)
			audio.want_theme(next_theme)
		elif _on_time(frame):
			var t := next_theme
			next_theme = -1
			set_theme_now(t, GENTLY)


## A browser: a theme's own sounds have been fetched (or could not be: it goes on without
## them). Elsewhere always.
func packs_in(t: int) -> bool:
	return Packs.here(Packs.theme_pack(t)) or packs_failed(t)


func packs_failed(t: int) -> bool:
	return Packs.failed(Packs.theme_pack(t))


## Offline, the cycle goes on to one that is here instead.
func _fetched_instead(t: int) -> int:
	var all := cycle.themes().filter(func(k: int) -> bool: return k != theme_now and Packs.here(Packs.theme_pack(k)))
	return t if all.is_empty() else all[randi() % all.size()]


## What the corner says while the game waits for something being fetched ("" when nothing).
func loading_text() -> String:
	if not Packs.on:
		return ""
	var waits := audio.waiting() or (next_theme >= 0 and not packs_in(next_theme))
	if not waits:
		return ""
	if Packs.fetching():
		var p := Packs.progress()
		return "LOADING %d%%" % [int(100.0 * p[0] / maxf(p[1], 1.0))] if p[1] > 0 else "LOADING"
	return "OFFLINE" if not bool(JavaScriptBridge.eval("navigator.onLine", true)) else ""


## The middle of the change is to be on a bar line of the music, where the style crosses. A slow machine's frames
## can step over that moment bar after bar: then it is the first frame after it, and after a whole bar in any case
## (a browser's sound clock can jump by more than the frame took).
func _on_time(frame: float) -> bool:
	var n := Engine.get_process_frames()
	bar_wait = bar_wait + frame if n == bar_look + 1 else 0.0
	bar_look = n
	var left := audio.to_bar()
	var bar := audio.bar_len()
	if left <= 0.0 or bar < 0.8 or absf(left - BoardView.MORPH_T * 0.5) < 0.05:
		return true
	return fposmod(BoardView.MORPH_T * 0.5 - left, bar) <= frame or bar_wait > bar + 0.1


# -- states ----------------------------------------------------------------------------------
func go_menu() -> void:
	leave_game()
	if multi.table:
		multi.leave()
	state = MENU
	view.menu_to = 1.0
	demo = true
	theme_entry = -1
	audio.want_layers = 0
	ses.start(Rules.ZEN, int(Time.get_unix_time_from_system()))
	ses.go()
	view.reset_fx()
	ui.clear()
	cycle.use(settings.pool())                          # the demo cycles the themes as it clears lines
	cycle.mark = 0
	go_step(STEP_MODE)
	_preview_song()                                      # and the music goes on under the menus
	audio.pause_music(false)


# -- the wizard: MODE, its options, MUSIC, THEME, play ----------------------------------------
## The steps the picked mode has.
func steps() -> Array:
	if multi_mode(mode):
		return [STEP_MODE, STEP_PLAYERS, STEP_MUSIC, STEP_THEME]
	return [STEP_MODE, STEP_LEVEL, STEP_MUSIC, STEP_THEME] if mode == Rules.MARATHON else [STEP_MODE, STEP_MUSIC, STEP_THEME]


func go_step(s: int) -> void:
	step = s
	match s:
		STEP_MODE:
			sel = maxi(0, MENU_MODE.find(mode))
		STEP_LEVEL:
			sel = settings.start_level - 1
		STEP_PLAYERS:
			_clear_axes()
			multi.open_lobby(last_dev)
		STEP_MUSIC:
			sel = maxi(0, Settings.song_choices().find(settings.song))
			_preview_song()
		STEP_THEME:
			if theme_entry < 0:
				theme_entry = settings.theme
			var l := tab_list(tab)
			if on_cycle() or not l.has(_shown()):
				tab = TAB_ALL
			_to_theme()


## The theme step's tabs: the favourites, all, each group, and the cycle.
func tabs() -> Array:
	return ["★", "ALL"] + Themes.GROUPS + ["CYCLE"]


func tab_list(k: int) -> Array:
	if k == 0:
		return settings.favs
	if k == TAB_ALL:
		return range(Themes.COUNT)
	return Themes.in_group(k - 2) if k < Themes.GROUPS.size() + 2 else []


func on_cycle() -> bool:
	return tab == tabs().size() - 1


## The theme the picture is on or going to: the cursor's, once it rests.
func _shown() -> int:
	return rest_on if rest_on >= 0 else theme_to


## To another tab: the cursor lands where it was in it last (or on the theme that is shown, or the
## first), and that theme is shown and heard at once.
func change_tab(d: int) -> void:
	if not on_cycle():
		tab_mem[tab] = sel
	tab = posmod(tab + d, tabs().size())
	tab_t = 0.0
	audio.play("tick", 0.5)
	var l := tab_list(tab)
	if on_cycle() or l.is_empty():
		sel = 0
		return
	var at := l.find(_shown())
	sel = at if at >= 0 else clampi(tab_mem.get(tab, 0), 0, l.size() - 1)
	take_choice()


## The cursor on the theme that is shown (or the list's first).
func _to_theme() -> void:
	var l := tab_list(tab)
	sel = maxi(0, l.find(_shown())) if l else 0


func mark_favourite(t := -1) -> void:
	var l := tab_list(tab)
	if state != MENU or step != STEP_THEME or l.is_empty():
		return
	var on := settings.favourite(t if t >= 0 else l[sel])
	audio.play("level" if on else "tick", 0.4)
	if tab == 0:                               # taken off the list: the cursor is on another, shown
		sel = clampi(sel, 0, maxi(0, settings.favs.size() - 1))
		if not settings.favs.is_empty():
			take_choice()
	settings.save()


## What the cursor is on is what is picked: take it, and show it.
func take_choice() -> void:
	match step:
		STEP_MODE:
			if sel < MENU_MODE.size():
				mode = MENU_MODE[sel]
				settings.mode = mode
		STEP_LEVEL:
			settings.start_level = sel + 1
		STEP_MUSIC:
			if sel < Settings.song_choices().size():
				settings.song = Settings.song_choices()[sel]
				_preview_song()
		STEP_THEME:
			var l := tab_list(tab)
			if l:
				settings.theme = l[sel]
				picked = true
				rest_on = l[sel]
				rest_t = REST


func _preview_song() -> void:
	if settings.song == Settings.MUSIC_OFF:
		audio.stop_music()
	elif Songs.has(settings.song):
		if audio.song != settings.song or not audio.playing():
			audio.start_song(settings.song)
	elif not audio.playing():
		audio.start_song(Songs.all().pick_random())


func step_on() -> void:
	var all := steps()
	var i := all.find(step)
	if i + 1 < all.size():
		go_step(all[i + 1])
	else:
		start_game(mode)


func step_back() -> void:
	var all := steps()
	var i := all.find(step)
	if step == STEP_THEME:
		_restore_theme()
	if i > 0:
		go_step(all[i - 1])


## B on the THEME step: the theme that was picked before it, shown and heard again.
func _restore_theme() -> void:
	if theme_entry < 0:
		return
	settings.theme = theme_entry
	theme_entry = -1
	rest_on = -1
	picked = false
	if theme_to != settings.theme or theme_now != settings.theme:
		ask_theme(settings.theme)


static func multi_mode(m: int) -> bool:
	return m == Multi.M_VERSUS or m == Multi.M_SCORE


static func mode_name(m: int) -> String:
	return "VERSUS" if m == Multi.M_VERSUS else "SCORE ATTACK" if m == Multi.M_SCORE else Rules.MODE_NAMES[m]


func start_game(m: int) -> void:
	if multi_mode(m):
		start_multi(m)
		return
	leave_game()
	mode = m
	demo = false
	next_theme = -1
	cycle.use(settings.pool())
	var th := cycle.start(settings.theme_cycle, settings.theme, theme_now, settings.theme_shuffle, picked)
	picked = false
	rest_on = -1
	theme_entry = -1
	if th != theme_now or theme_to != theme_now:
		ask_theme(th)
	elif Packs.on:                                     # a browser: the cycle's next one fetched from the start
		_look_ahead()
	state = READY
	ready_t = 1300.0
	go_played = false
	new_best = false
	over_t = 0.0
	story.clear()
	story_at.clear()
	view.menu_to = 0.0
	settings.mode = m
	if Touch.available() and settings.touch_tips < TOUCH_TIPS and not settings.touch_pad:
		settings.touch_tips += 1                          # the first games by touch: how to take hold of the piece
		ui.tip(TOUCH_TIP)
	settings.save()
	ses.game.start_level = settings.start_level
	fresh_game = true
	said_hundred = settings.start_level > 10 and m == Rules.MARATHON
	said_ten = false
	almost = false
	danger = false
	ultra_left = Rules.ULTRA_MS
	audio.hush()
	audio.said_at.clear()
	ui.fade = maxf(ui.fade, 0.45)                        # from the demo to a fresh board: a quick dip
	ses.start(m, int(Time.get_unix_time_from_system() * 1000000.0))
	own_game = true
	best_was = settings.bests[m]
	keep_t = 0.0
	view.reset_fx()
	ui.clear()
	_start_music()
	audio.play("tick", 0.6)


## A score is kept when it is reached, not only when the game ends: ZEN never does, and a killed app or a flat
## battery says no goodbye. In play every KEEP_EVERY seconds (_process), and at every pause and leaving. A SPRINT's
## and an ULTRA's count only finished.
const KEEP_EVERY := 20.0

func keep_score() -> bool:
	keep_t = 0.0
	return own_game and ses.game.mode in [Rules.ZEN, Rules.BAKETRIS, Rules.MARATHON] and settings.take(ses.game.mode, ses.game.score, ses.game.time_ms, false)


func leave_game() -> void:
	keep_score()
	own_game = false


## The best a game of that mode is played against (the one it began with: what it has kept itself since is its own).
func best_of(m: int) -> int:
	return best_was if own_game and m == ses.game.mode else settings.bests[m] if m < settings.bests.size() else 0


## A table: the players from the join screen (the first player and a CPU if it was skipped).
func start_multi(m: int) -> void:
	leave_game()
	mode = m
	demo = false
	next_theme = -1
	cycle.use(settings.pool())
	var th := cycle.start(settings.theme_cycle, settings.theme, theme_now, settings.theme_shuffle, picked)
	picked = false
	rest_on = -1
	theme_entry = -1
	if th != theme_now or theme_to != theme_now:
		ask_theme(th)
	settings.mode = m
	settings.save()
	if multi.players() < 2:
		multi.open_lobby(last_dev)
	ses.running = false
	ses.start(Rules.ZEN, 1)
	ses.game.grid.fill(0)
	state = MULTI
	view.menu_to = 0.0
	_clear_axes()
	audio.hush()
	audio.said_at.clear()
	ui.clear()
	_start_music()
	multi.begin(m)


func _start_music() -> void:
	audio.cycle = settings.song == Settings.CYCLE
	if settings.song == Settings.MUSIC_OFF:
		audio.stop_music()
		return
	var i: int = settings.song if Songs.has(settings.song) else Songs.all().pick_random()
	audio.start_song(i)
	audio.pause_music(true)
	ui.toast("♪ " + Songs.title(i))


func pause_game() -> void:
	if state != PLAY and state != READY:
		return
	state = PAUSE
	sel = 0
	ses.running = false
	keep_score()
	touch.clear()
	ses.clear_inputs()
	_clear_axes()
	audio.pause_music(true)


func resume_game() -> void:
	state = READY
	ready_t = 450.0
	go_played = false
	ses.clear_inputs()


func _clear_axes() -> void:
	joy_x = 0
	joy_y = 0
	nav_hold = ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if is_inside_tree() and (state == PLAY or state == READY) and not OS.get_cmdline_user_args().has("--nofocus"):
			pause_game()
		elif is_inside_tree() and state == MULTI and multi.state in [Multi.READY, Multi.PLAY] and not OS.get_cmdline_user_args().has("--nofocus"):
			multi.pause(multi.first_human())
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:          # the phone's back: B (in play, a pause)
		go_back()
	elif what == NOTIFICATION_APPLICATION_PAUSED and is_inside_tree():
		# a phone: a call, the home screen, the screen off. Paused, nothing held, and silent
		# until it is back (it comes back to the pause menu, not into play)
		if state == PLAY or state == READY:
			pause_game()
		elif state == MULTI and multi.state in [Multi.READY, Multi.PLAY, Multi.ROUND_OVER]:
			multi.pause(multi.first_human() if multi.first_human() != -1 else Touch.DEVICE)
		touch.clear()
		_clear_axes()
		AudioServer.set_bus_mute(0, true)
		away = true
	elif what == NOTIFICATION_APPLICATION_RESUMED and is_inside_tree():
		AudioServer.set_bus_mute(0, false)
		away = false


## Everything quiet first: the mixer lets go of the music before its files are freed.
func quit_game() -> void:
	if quitting:
		return
	quitting = true
	leave_game()
	settings.save()
	audio.stop_all()
	for k in 4:
		await get_tree().process_frame
	get_tree().quit()


func _process(delta: float) -> void:
	var dt := minf(delta, 0.1)
	var ms := dt * 1000.0
	moved_snd = false
	_nav_repeat(dt)
	match state:
		BOOT:
			_boot()
		READY:
			if theme_to == theme_now or ready_t > 600.0:      # the game waits for its theme, not the other way round
				ready_t -= ms
			if ready_t <= 500 and not go_played:
				go_played = true
				audio.play("go", 0.7)
			if ready_t <= 0:
				state = PLAY
				ses.go()
				audio.pause_music(false)
				if fresh_game:
					fresh_game = false
					audio.say("start")
		PLAY:
			ses.tick(ms)
			audio.want_layers = ses.heat
			_watch(dt)
			keep_t += dt
			if keep_t >= KEEP_EVERY:
				keep_score()
		OVER:
			over_t += dt
		MULTI:
			multi.tick(dt)
		BENCH:
			bench.tick(ms)
		MENU, SETTINGS, CONTROLS, SONGS:
			if demo:
				bot.tick(ses, ms, 420.0)
				ses.tick(ms)
				audio.want_layers = ses.heat                 # the music follows the game behind the menus
			_menu_region()
	if state != BOOT:
		_themes_tick(dt)
	_auto_scale(dt)
	var awake := state in [PLAY, READY, PAUSE, BENCH] or state == MULTI
	if awake != screen_on and (Touch.available() or OS.has_feature("web")):
		screen_on = awake
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.bkScreen && bkScreen.keep(%s)" % awake, true)     # (a wake lock)
		else:
			DisplayServer.screen_set_keep_on(awake)          # in play the screen stays on; in the menus it may sleep
	if OS.has_feature("web"):
		_web_safe_tick(dt)
	if moved_snd and not demo:
		audio.play("move", 0.5)
	audio.muted = demo and not state in [SETTINGS, MENU, SONGS]
	shelf.tick(dt)
	view.beat = audio.beat
	view.calm = state != PLAY and (state != MULTI or multi.calm())
	view.update(dt, state == PLAY or demo or state == MULTI)
	_charge_feel(dt)
	if in_game() or state == BENCH or state == MULTI and multi.playing():
		_cursor(false)
	ui.tick(dt)


## A banked OVERDRIVE: a quiet hum while a charged hold is on the screen in play, and while its
## piece is in play a light tick in the hand (the pad's, or the phone).
func _charge_feel(dt: float) -> void:
	audio.hum(view.charge_on > 0.0 and (state == PLAY or (state == MULTI and multi.playing())) and not demo, view.charge_on)
	if state == PLAY and ses.live and ses.can_play():
		tick_t -= dt
		if tick_t <= 0.0:
			tick_t = TICK_EVERY
			buzz(6)
	else:
		tick_t = 0.0


# -- events ----------------------------------------------------------------------------------
func _snd(n: String, vol := 1.0, pitch := 1.0) -> void:
	if not demo:
		audio.play(n, vol, pitch)


func _on_hard(_t: int, _r: int, _x: int, _f: int, _to: int) -> void:
	_snd("hard", 1.0, 0.95 + randf() * 0.1)
	buzz(1)


func _on_locked(i: Dictionary) -> void:
	if not demo and state != MULTI:
		var g := ses.game.grid
		var top := g.size() - 1
		while top >= 0 and g[top] == 0:
			top -= 1
		story.append(top / Rules.W + 1 if top >= 0 else 0)
		if i.cleared >= 4 and not i.landing:
			story_at[story.size() - 1] = maxi(1, story_at.get(story.size() - 1, 0))
	if (not demo or demo_cycles()) and cycle.lines(settings.theme_cycle, ses.game.lines):
		next_theme = upcoming if upcoming >= 0 else cycle.next(theme_now, settings.theme_shuffle)
	var names := ["", "SINGLE", "DOUBLE", "TRIPLE", "BAKETRIS!"]
	var c: int = i.cleared
	var lines := []
	var w := Themes.ui(theme_now, "text")
	var hot := Themes.ui(theme_now, "hot")
	var acc := Themes.ui(theme_now, "accent")
	if i.spin > 0:
		lines.append(["T-SPIN" if i.spin == 2 else "T-SPIN MINI", view.pal_ui[Rules.T]])
		if c > 0:
			lines.append([names[mini(c, 4)], view.pal_ui[Rules.T]])
	elif i.landing and c > 0:
		lines.append(["%d LINE%s" % [c, "S!" if c > 1 else ""], acc])
		if i.chain > 1:
			lines.append(["x%d" % i.chain, hot])
	elif c > 4:
		lines.append(["%d LINES!" % c, acc])
	elif c > 1:
		lines.append([names[c], acc if c == 4 else w])
	if i.b2b:
		lines.append(["BACK-TO-BACK", acc])
	if i.combo >= 1:
		lines.append(["COMBO %d" % i.combo, hot])
	if i.pc:
		lines.append(["ALL CLEAR", acc])
	if i.level_up:
		lines.append(["LEVEL %d" % ses.game.level, acc])
		_snd("level", 0.6)
	if not demo and lines:
		ui.pop(lines, 2.2 if c >= 4 else 1.5, c >= 4)
	if not demo:
		_call(i)
	if i.landing:
		pass                            # its rows have sounded one by one
	elif c >= 4:
		_snd("quake", 0.8)
		_snd("kaboom", 0.95, 0.92 + randf() * 0.1)
		_snd("c4", 0.6)
		if not demo:
			audio.boom(1.3)
		buzz(4)
	elif c > 0:
		_snd("c%d" % c, 1.0, 1.0 + maxi(0, i.combo) * 0.05)
		if i.spin:
			_snd("spin", 0.8)
		buzz(4 if i.spin == 2 else 3 if c >= 2 else 2)
	else:
		if i.spin:
			_snd("spin", 0.7)
		if not i.hard:
			_snd("lock", 0.8)
			buzz(0)
	if i.pc:
		_snd("pc", 1.0)


func _call(i: Dictionary) -> void:
	var lines: Array = []
	if i.pc:
		lines.append("allclear")
	if i.spin:
		lines.append("tspin")
	if i.cleared > 0 and not i.cascade:
		lines.append(["", "single", "double", "triple", "baketris"][mini(i.cleared, 4)])
	if i.b2b:
		lines.append("backtoback")
	if i.combo >= 2:
		lines.append("megacombo" if i.combo >= 5 else "combo")
	if i.level_up:
		lines.append("levelup")
	if mode == Rules.MARATHON and ses.game.lines >= 100 and said_hundred == false:
		said_hundred = true
		lines.append("hundred")
	if mode == Rules.SPRINT and ses.game.lines >= Rules.SPRINT_LINES - 10 and not said_ten:
		said_ten = true
		lines.append("tenlines")
	audio.say_best(lines)


## The lines that are about how things stand, every frame in play.
func _watch(_dt: float) -> void:
	var g := ses.game
	if mode == Rules.ULTRA:
		var was := ultra_left
		ultra_left = Rules.ULTRA_MS - g.time_ms
		for d: Array in [[30000.0, "thirty"], [10000.0, "ten"]]:
			if was > d[0] and ultra_left <= d[0]:
				audio.say(d[1])
	if settings.energy and not ses.energy.full:
		var e := ses.energy.e
		if e >= ALMOST and not almost:
			almost = true
			audio.say("almost")
		elif e < ALMOST - 0.12:
			almost = false
	if not ses.busy():
		var top := 0
		for i in range(g.grid.size() - 1, -1, -1):
			if g.grid[i]:
				top = i / Rules.W + 1
				break
		if top >= DANGER and not danger:
			danger = true
			audio.say("danger")
		elif top <= DANGER - 4:
			danger = false


func _on_step(step: int, up: bool) -> void:
	if demo:
		return
	if up:
		_snd("level", 0.45)
		if step < 3:
			ui.toast(Energy.NAMES[step])
			audio.say("charged" if step == 1 else "surging")


func _on_overdrive(is_armed: bool) -> void:
	if demo:
		return
	ui.banner("OVERDRIVE", "SMASH ARMED: HARD DROP" if is_armed else "")
	audio.say("overdrive")
	_snd("armed", 0.9)
	buzz(3)


## A hold moved a banked OVERDRIVE (Session.charge_moved).
func _on_charge(into: int, out: bool) -> void:
	if demo:
		return
	if out:                                            # the charged piece comes into play, armed
		_snd("unbank", 0.9)
		audio.say("unleash")
		ui.toast("SMASH ARMED")
		buzz(3)
	elif into == Session.BANK_METER:                   # the meter's charge goes into the slot
		_snd("bank", 0.9)
		audio.say("banked")
		ui.toast("OVERDRIVE BANKED")
		if ui.ban == "OVERDRIVE" and ui.ban_t < 1.6:
			ui.ban_sub = "BANKED IN THE HOLD"          # (the banner of its filling, still up, said HARD DROP)
		buzz(2)
	else:                                              # an armed piece goes back, its charge with it
		_snd("bank", 0.6, 0.9)
		buzz(0)


func _on_smash(i: Dictionary) -> void:
	_snd("smash", 0.9)
	story_at[story.size()] = 3
	if not demo:
		audio.say("smash")
		audio.boom(1.2)
	buzz(5)
	if not demo:
		ui.pop([["OVERDRIVE SMASH", Themes.ui(theme_now, "hot")], ["+%d" % i.points, Themes.ui(theme_now, "accent")]], 1.8, true)


func _on_blast(kind: int, chain: int, _c: Vector2) -> void:
	if kind == Blast.SOFT:
		_snd("zen", 0.9)
		return
	story_at[story.size()] = maxi(2, story_at.get(story.size(), 0))
	_snd("blast", 1.0, 1.0 - 0.05 * mini(chain - 1, 4))
	_snd("quake", minf(1.0, 0.7 + 0.1 * chain), 1.0 - 0.06 * mini(chain - 1, 4))
	if not demo:
		audio.boom(1.0 + 0.3 * chain)
		if settings.haptics:
			Input.start_joy_vibration(pad_dev, 1.0, 1.0, 0.45 + 0.15 * chain)
		if chain >= 2:
			_snd("kaboom", 1.0, 1.0 - 0.06 * (chain - 1))
			audio.say("cascade%d" % mini(chain, 5))
			ui.pop([["CASCADE x%d" % chain, Themes.ui(theme_now, "hot")]], 1.5, true, 1.0 + 0.16 * (chain - 2))


func _on_landing_row(i: Dictionary) -> void:
	_snd("c%d" % mini(i.n, 4), 0.55 + 0.1 * mini(i.n, 4), 1.0 + 0.06 * mini(i.n, 10))
	buzz(1)
	if not demo:
		ui.rows_in_air(i.n, i.chain)


func _on_landed(count: int, _rows: int) -> void:
	if count:
		_snd("land", 0.8)
		buzz(1)


func _on_zen() -> void:
	if not demo:
		audio.say("zen")
		ui.pop([["BREATHE", Themes.ui(theme_now, "accent")]], 1.8, false)


func _on_end(win: bool) -> void:
	if demo:
		return
	state = OVER
	sel = 0
	over_t = 0.0
	_clear_axes()
	audio.stop_music()
	settings.save()
	new_best = settings.take(mode, ses.game.score, ses.game.time_ms, win) or (mode != Rules.SPRINT and ses.game.score > best_was)
	own_game = false
	audio.play("win" if win else "over", 1.0)
	audio.say("newbest" if new_best else "finished" if win else "over")
	buzz(2 if win else 4)


## A tall window (a phone upright): a UI 720 wide, the well framed to fill the height, the menus
## low. Otherwise everything as it always was (1280 by 800).
func _orient() -> void:
	var w := get_window()
	var tall := w.size.y > w.size.x * 1.05
	var want := Vector2i(720, 1280) if tall else Vector2i(1280, 800)
	# wider than 21:9 (a 32:9 screen): the picture is kept at WIDEST, in the middle, the rest black (the
	# themes' scenes are not built that wide)
	var bars := not tall and float(w.size.x) / maxf(w.size.y, 1.0) > WIDEST + 0.01
	if bars:
		want = Vector2i(roundi(800 * WIDEST), 800)
	var aspect := Window.CONTENT_SCALE_ASPECT_KEEP if bars else Window.CONTENT_SCALE_ASPECT_EXPAND
	if w.content_scale_aspect != aspect:
		w.content_scale_aspect = aspect
	if w.content_scale_size != want:
		w.content_scale_size = want
	var sr := safe_frac()
	if tall and settings.touch_pad and touch:
		sr.size.y -= pad_room()                         # the on-screen pad's room under the well
	elif settings.touch_pad and touch and Touch.available():
		sr = Rect2(sr.position.x + 0.17, sr.position.y, sr.size.x - 0.34, sr.size.y)    # on its side: a table keeps the sides for it
	view.set_portrait(tall, sr)
	ui.portrait = tall


## A phone (Android or iOS; --phone tries it on a desk): its own graphics settings, and AUTO render scale.
static func phone() -> bool:
	return mobile() or web_touch() or OS.get_cmdline_user_args().has("--phone")


## A phone's or a tablet's browser (the page's own test too: an iPad says it is a Mac).
static func web_touch() -> bool:
	return OS.has_feature("web") and (OS.has_feature("web_android") or web_ios())


## A browser on the whole screen (the browser's own F11 too).
static func web_full() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval("!!(window.bkScreen && bkScreen.full())", true))


static func web_ios() -> bool:
	return OS.has_feature("web") and (OS.has_feature("web_ios") or bool(JavaScriptBridge.eval("!!(window.bkScreen && bkScreen.ios)", true)))


## Really on a phone (Android or iOS): the one path both take for what only a phone's system can do
## (its orientation, its safe area, its vibration).
static func mobile() -> bool:
	return OS.has_feature("mobile")


## The frame rates the screen offers.
static func rates() -> Array:
	var hz := DisplayServer.screen_get_refresh_rate()
	return Settings.RATES.filter(func(r: int) -> bool: return r == 60 or hz >= r - 1.5)


var screen_on := true
var away := false                          # a phone: put away (a call, the home screen)
var auto := AutoScale.new()               # RENDER SCALE AUTO: its pick, by what frames take
var tick_t := 0.0                        # s to the next tick of a banked charge in play


func _apply_graphics() -> void:
	if not phone():
		return
	var sc: float = auto.scale if settings.render_scale == 0 else Settings.SCALES[settings.render_scale - 1]
	view.set_graphics(sc, settings.graphics == 1)
	var r: int = Settings.RATES[settings.fps]
	Engine.max_fps = r if rates().has(r) else 60


func scale_auto() -> bool:
	return not phone() or settings.render_scale == 0


## What the GPU takes is asked for: the phones' AUTO, and a desktop's or a Deck's safety net (a browser on
## a desk cannot tell).
func measures() -> bool:
	return DisplayServer.get_name() != "headless" and (phone() or not OS.has_feature("web"))


## RENDER SCALE AUTO (AutoScale). A desktop has it too, from the full size down, for a GPU that cannot.
var hz_t := 0.0
var screen_hz := 60.0

func _auto_scale(dt: float) -> void:
	if not measures() or not scale_auto():
		return
	if state != PLAY and not (state == MULTI and multi.state == Multi.PLAY):
		return
	hz_t -= dt
	if hz_t <= 0.0:                                      # (asking the screen is dear: a third of a millisecond on X11)
		hz_t = 3.0
		screen_hz = maxf(DisplayServer.screen_get_refresh_rate(), 60.0)
	var hz := float(Engine.max_fps) if Engine.max_fps > 0 else screen_hz
	var g := RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()) + RenderingServer.viewport_get_measured_render_time_gpu(view.vp.get_viewport_rid())
	if auto.frame(dt, g, 1000.0 / clampf(hz, 30.0, 90.0 if not phone() else 240.0)):
		if phone():
			_apply_graphics()
		else:
			view.set_graphics(auto.scale, false)


## SCREEN (a phone): which way up the game is.
## A desktop's window: the whole screen, or a window (resizable; a good size and in the middle when it
## is first made one). Alt+Enter and F11 change it too.
func _apply_window(asked := false) -> void:
	if OS.has_feature("web"):                           # a browser: the whole screen only when asked (it wants a tap or a key)
		if asked and not phone():
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if settings.window == 0 else DisplayServer.WINDOW_MODE_WINDOWED)
		return
	if phone() or DisplayServer.get_name() == "headless":
		return
	if settings.window == 0:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var scr := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var sz := DisplayServer.window_get_size()
	if sz.x >= scr.size.x or sz.y >= scr.size.y or sz.x < 640:
		var h := int(scr.size.y * 0.78)
		sz = Vector2i(mini(int(h * 1.6), int(scr.size.x * 0.9)), h)
		DisplayServer.window_set_size(sz)
		DisplayServer.window_set_position(scr.position + (scr.size - sz) / 2)


func toggle_window() -> void:
	settings.window = (1 if web_full() else 0) if OS.has_feature("web") else 1 - settings.window
	_apply_window(true)
	settings.save()


func _apply_screen() -> void:
	if not mobile():
		return
	DisplayServer.screen_set_orientation([DisplayServer.SCREEN_PORTRAIT, DisplayServer.SCREEN_LANDSCAPE, DisplayServer.SCREEN_SENSOR][settings.screen])


## The demo behind the menus cycles the themes as a game would: on the main menu (not in the wizard's
## steps or the settings, where a theme and a song are being picked and heard).
func demo_cycles() -> bool:
	return demo and settings.theme_cycle != ThemeCycle.OFF and ((state == MENU and step == STEP_MODE and rest_on < 0) or state == CONTROLS)


## The part of the screen the menus leave for the game behind them: on its side, the right of the
## menus' column; upright, over the menus (which are low).
func _menu_region() -> void:
	var vs := get_viewport().get_visible_rect().size
	var sf := safe_frac()
	var r: Rect2
	if view.portrait:
		var top := maxf(0.0, safe_rect().end.y - 806.0) / vs.y
		r = Rect2(sf.position.x, sf.position.y, sf.size.x, maxf(top - sf.position.y, 0.2))
	else:
		var x0 := (MENU_W + ui.m_ox) / vs.x
		r = Rect2(x0, sf.position.y, maxf(sf.end.x - x0, 0.2), sf.size.y)
	if r != view.menu_region:
		view.set_menu_region(r)
func go_back() -> void:
	if state == MULTI:
		if multi.state in [Multi.READY, Multi.PLAY, Multi.ROUND_OVER]:
			multi.pause(Touch.DEVICE if multi.seat_of(Touch.DEVICE) else multi.first_human())
		elif multi.state == Multi.PAUSE:
			multi.resume()
		elif multi.state == Multi.OVER:
			multi.leave()
			go_menu()
		return
	if in_game():
		pause_game()
	elif state == MENU and step == STEP_MODE:
		quit_game()
	else:
		back()


## The screen a finger can use: inside the notch, the corners and the gesture bar (in UI units).
func safe_rect() -> Rect2:
	var vis := get_viewport().get_visible_rect().size
	var f := safe_frac()
	return Rect2(f.position * vis, f.size * vis)


var safe_override := Rect2()
var web_safe := Rect2(0, 0, 1, 1)          # a browser's: the page's safe-area insets (a notch, the home bar), read now and then
var web_safe_t := 0.0


func _web_safe_tick(dt: float) -> void:
	web_safe_t -= dt
	if web_safe_t > 0.0:
		return
	web_safe_t = 0.5
	var v := str(JavaScriptBridge.eval("window.bkScreen ? bkScreen.safe() : ''", true)).split(" ")
	if v.size() != 4:
		return
	var l := clampf(float(v[0]), 0.0, 0.3)
	var t := clampf(float(v[1]), 0.0, 0.3)
	var r := Rect2(l, t, 1.0 - l - clampf(float(v[2]), 0.0, 0.3), 1.0 - t - clampf(float(v[3]), 0.0, 0.3))
	if not r.is_equal_approx(web_safe):
		web_safe = r
		_orient()               # (tests, renders: a phone's notch and gesture bar, as shares of the screen)


## The safe part of the window, as shares of it (0..1).
func safe_frac() -> Rect2:
	if safe_override.size.x > 0:
		return safe_override
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--insets="):                  # --insets=top,bottom (shares of the height)
			var v := a.substr(9).split(",")
			return Rect2(0, float(v[0]), 1, 1.0 - float(v[0]) - float(v[1]))
	if OS.has_feature("web"):
		return web_safe
	var w := Vector2(get_window().size)
	var sa := DisplayServer.get_display_safe_area()
	if mobile() and sa.size.x > 0 and w.x > 0:
		return Rect2(Vector2(sa.position) / w, Vector2(sa.size) / w)
	return Rect2(0, 0, 1, 1)


## Upright with TOUCH PAD: the share of the screen's height under the well kept for the pad.
func pad_room() -> float:
	var w := Vector2(get_window().size)
	return minf(0.27, 0.17 * 2.6 * w.x / maxf(w.y, 1.0))        # what the pad needs (Touch.pad_layout), no more


## The tip shown at the start of the first few games on a touch screen (until a piece has been grabbed).
const TOUCH_TIPS := 3
const TOUCH_TIP := "HOLD THE PIECE TO DRAG IT  ·  DRAG DOWN TO DROP IT FASTER"


## A piece has been grabbed by touch: the tip is not needed any more.
func touch_learned() -> void:
	if settings.touch_tips < TOUCH_TIPS:
		settings.touch_tips = TOUCH_TIPS
		ui.tip_t = minf(ui.tip_t, 0.6)


func touch_pause() -> void:
	if state == MULTI:
		multi.pause(Touch.DEVICE)
	else:
		pause_game()


## A tap on something the UI drew.
func touch_hit(kind: String, arg: Variant, _at: Vector2) -> void:
	if state == MENU and step == STEP_PLAYERS:          # the join screen: the first player's (the finger's) buttons
		var owner: int = multi.slots[0].device
		match kind:
			"key":
				var nm: String = {"A": "a", "B": "b", "START": "start"}.get(arg, "")
				if nm != "":
					multi.lobby_button(owner, nm)
			"lobby":
				multi.cursor = arg
				audio.play("move", 0.5)
			"ladj":
				multi.cursor = arg[0]
				multi.lobby_button(owner, "left" if arg[1] < 0 else "right")
			"crumb":
				if arg == STEP_MODE:
					step_back()
		return
	if state == MULTI:
		match kind:
			"item":
				multi.sel = arg
				multi._menu("a")
			"key":
				if arg == "Y" and multi.state == Multi.LOST:
					multi.cpu_takes_over()
		return
	if kind == "songs":
		if state == SONGS:
			shelf.hit(arg[0], arg[1])
		else:
			shelf.open(arg)
		return
	match kind:
		"key" when arg == "MORE":                     # the settings, a page on (from the end: to the top)
			sel = sel + 18 if sel + 11 < rows.size() - 1 else 0
			sel = mini(sel, rows.size() - 2)
			audio.play("move", 0.6)
		"key":
			var b: int = {"A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "START": JOY_BUTTON_START, "Y": JOY_BUTTON_Y, "X": JOY_BUTTON_X}.get(arg, -1)
			if b >= 0:
				pad_button(b, true)
				pad_button(b, false)
		"skip":                                       # the first run's shader preparation: not now
			cold.clear()
			audio.play("tick", 0.5)
		"crumb":
			var all := steps()
			if state == MENU and all.find(arg) >= 0 and all.find(arg) < all.find(step):
				while step != arg:
					step_back()
		"fav":                                        # the star on a theme's card
			mark_favourite(arg)
		"tab":
			if state == MENU and step == STEP_THEME:
				change_tab(arg)
		"adj":
			if state == SETTINGS:
				sel = arg[0]
				adjust(arg[1])
			elif state == MENU and step == STEP_THEME and on_cycle():
				sel = arg[0]
				_adjust_cycle(CYCLE_ROWS[sel], arg[1])
				audio.play("tick", 0.4)
		"item":
			var i: int = arg
			match state:
				MENU:
					var again := i == sel
					sel = i
					if step == STEP_MODE or (again and step != STEP_LEVEL) or (step == STEP_MUSIC and items()[i] in SONG_ITEMS):
						activate()
					else:
						take_choice()
						audio.play("move", 0.6)
				SETTINGS:
					if i == sel or rows[i] in DOES:      # (things to do: one tap)
						sel = i
						activate()
					else:
						sel = i
						audio.play("move", 0.6)
				PAUSE, OVER:
					sel = i
					activate()


## A drag through a list: one row on.
func touch_scroll(d: int) -> void:
	if state in [MENU, SETTINGS] or (state == SONGS and not shelf.typing):
		nav("down" if d > 0 else "up")


## A swipe sideways: the next or the last theme tab.
func touch_swipe(d: int) -> void:
	if state == MENU and step == STEP_THEME:
		change_tab(d)
	elif state == SONGS:
		shelf.tab(d)


func buzz(kind: int) -> void:
	if not settings.haptics or demo:
		return
	var b: Array = BUZZ[kind]
	if last_dev == Touch.DEVICE or (Touch.available() and Input.get_connected_joypads().is_empty() and not OS.has_feature("web")):   # (a browser: only after a finger, it wants one first)
		vibrate(kind)                                        # a phone in the hand: the phone shakes
		return
	Input.start_joy_vibration(pad_dev, b[0], b[1], b[2])


## A phone's own vibration for a rumble: as long, as strong.
static func vibrate(kind: int) -> void:
	var b: Array = BUZZ[kind]
	if phone() and not web_ios():                               # (Safari has no vibration)
		Input.vibrate_handheld(maxi(8, int(b[2] * 1000.0 * (0.6 if kind < 2 else 1.0))), clampf(maxf(b[0], b[1]) * 0.85, 0.1, 1.0))


# -- input -----------------------------------------------------------------------------------
func in_game() -> bool:
	return state == PLAY or state == READY


func _input(e: InputEvent) -> void:
	if not (e is InputEventJoypadMotion and absf(e.axis_value) < 0.3) and not e is InputEventMouseMotion:
		idle_t = 0.0
	if e is InputEventKey and e.pressed and not e.echo and not phone() and (e.keycode == KEY_F11 or (e.alt_pressed and (e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER))):
		toggle_window()                                 # Alt+Enter, F11: fullscreen or a window
		return
	if e is InputEventKey or e is InputEventJoypadButton:
		_cursor(false)
	if e is InputEventKey:
		last_dev = Multi.KEYBOARD
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.5):
		last_dev = e.device
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		idle_t = 0.0
		last_dev = Touch.DEVICE
		touch.event(e)
		return
	if e is InputEventMouseButton and Touch.available() and (not OS.has_feature("web") or e.device == InputEvent.DEVICE_ID_EMULATION):
		return                                          # (a touch screen's taps come as mice too)
	if e is InputEventMouse:
		_mouse(e)
		return
	if state == MULTI or (state == MENU and step == STEP_PLAYERS):
		if multi.event(e):
			return
	if e is InputEventJoypadButton:
		pad_dev = e.device
		pad_button(e.button_index, e.pressed)
	elif e is InputEventJoypadMotion:
		pad_dev = e.device
		match e.axis:
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y:
				stick(Input.get_joy_axis(e.device, JOY_AXIS_LEFT_X) if e.axis != JOY_AXIS_LEFT_X else e.axis_value,
					Input.get_joy_axis(e.device, JOY_AXIS_LEFT_Y) if e.axis != JOY_AXIS_LEFT_Y else e.axis_value)
			JOY_AXIS_TRIGGER_LEFT:
				trigger(false, e.axis_value)
			JOY_AXIS_TRIGGER_RIGHT:
				trigger(true, e.axis_value)
	elif e is InputEventKey and not e.echo:
		_key(e)


## A mouse in the menus: it points (the item under it is the one picked), a click is a tap (what is
## drawn there), the wheel goes through a list, the right button goes back. In play it hides.
func _mouse(e: InputEventMouse) -> void:
	if e is InputEventMouseMotion:
		if (e as InputEventMouseMotion).relative.length() > 1.5 and not in_game():
			_cursor(true)
			_hover(e.position)
		return
	var b := e as InputEventMouseButton
	if in_game() or not b.pressed:
		return
	_cursor(true)
	last_dev = Multi.KEYBOARD
	match b.button_index:
		MOUSE_BUTTON_LEFT:
			for k in range(ui.hits.size() - 1, -1, -1):
				var h: Array = ui.hits[k]
				if (h[0] as Rect2).has_point(b.position):
					touch_hit(h[1], h[2], b.position)
					return
		MOUSE_BUTTON_WHEEL_UP: touch_scroll(-1)
		MOUSE_BUTTON_WHEEL_DOWN: touch_scroll(1)
		MOUSE_BUTTON_RIGHT: back()


## The mouse over a list's item: it is the one picked (where that only moves the cursor).
func _hover(p: Vector2) -> void:
	if not ((state == MENU and step == STEP_MODE) or state in [SETTINGS, PAUSE, OVER]):
		return
	for k in range(ui.hits.size() - 1, -1, -1):
		var h: Array = ui.hits[k]
		if (h[0] as Rect2).has_point(p):
			if h[1] == "item" and h[2] != sel:
				sel = h[2]
				audio.play("move", 0.5)
			return


## The menus' button hints name keys rather than a pad's buttons: on a desktop when the keyboard
## was the last thing used, or nothing else is plugged in (the join screen and a table stay a pad's).
const KEY_HINTS := {"A": "ENTER", "B": "ESC", "START": "P", "Y": "S", "X": "F"}
func hint_name(b: String) -> String:
	if phone() or state == MULTI or (state == MENU and step == STEP_PLAYERS):
		return b
	if last_dev == Multi.KEYBOARD or Input.get_connected_joypads().is_empty():
		return KEY_HINTS.get(b, b)
	return b


## A finger has the menus: what is on the screen says what it does, not which button does it.
func by_touch() -> bool:
	return last_dev == Touch.DEVICE or (Touch.available() and Input.get_connected_joypads().is_empty() and phone())


func _cursor(on: bool) -> void:
	if phone() or DisplayServer.get_name() == "headless":
		return
	var m := Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_HIDDEN
	if Input.mouse_mode != m:
		Input.mouse_mode = m


func _key(e: InputEventKey) -> void:
	var a: String = KEYS.get(e.keycode, "")
	if in_game():
		if a == "pause":
			if e.pressed:
				pause_game()
		elif a != "":
			if e.pressed:
				ses.press(a)
			else:
				ses.release(a)
		return
	if state == SONGS and shelf.key(e):
		return
	var nav: String = {KEY_UP: "up", KEY_DOWN: "down", KEY_LEFT: "left", KEY_RIGHT: "right"}.get(e.keycode, "")
	if nav != "":
		_nav_key(nav, e.pressed)
	elif e.pressed and (e.keycode == KEY_ENTER or e.keycode == KEY_SPACE):
		activate()
	elif e.pressed and e.keycode == KEY_ESCAPE:
		back()
	elif e.pressed and (e.keycode == KEY_Q or e.keycode == KEY_E) and state == MENU and step == STEP_THEME:
		change_tab(1 if e.keycode == KEY_E else -1)
	elif e.pressed and e.keycode == KEY_F:
		if state == MENU and step == STEP_MUSIC:
			shelf.open(SongShelf.FIND)
		else:
			mark_favourite()
	elif e.pressed and e.keycode == KEY_P and state == MENU:
		start_game(mode)
	elif e.pressed and e.keycode == KEY_S and state == MENU:
		open_settings(MENU)


func pad_button(b: int, down: bool) -> void:
	var a: String = PAD.get(b, "")
	if in_game():
		if a == "":
			return
		if a == "pause":
			if down:
				pause_game()
			return
		if a == "hard_up":
			a = "hard"
			if not settings.up_drop:
				return
		if down:
			ses.press(a)
		else:
			ses.release(a)
		return
	match b:
		JOY_BUTTON_DPAD_UP: _nav_key("up", down)
		JOY_BUTTON_DPAD_DOWN: _nav_key("down", down)
		JOY_BUTTON_DPAD_LEFT: _nav_key("left", down)
		JOY_BUTTON_DPAD_RIGHT: _nav_key("right", down)
		JOY_BUTTON_START:
			if down:
				if state == MENU:
					start_game(mode)
				elif state == SONGS and shelf.typing:
					shelf.done()
				else:
					activate()
		JOY_BUTTON_X:
			if down:
				if state == SONGS:
					shelf.pad_x()
				elif state == MENU and step == STEP_MUSIC:
					shelf.open(SongShelf.FIND)
				else:
					mark_favourite()
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			if down and state == SONGS:
				shelf.tab(1 if b == JOY_BUTTON_RIGHT_SHOULDER else -1)
			if down and state == MENU and step == STEP_THEME:
				change_tab(1 if b == JOY_BUTTON_RIGHT_SHOULDER else -1)
		JOY_BUTTON_Y:
			if down and state == SONGS:
				shelf.pad_y()
			elif down and state == MENU:
				open_settings(MENU)
		JOY_BUTTON_A:
			if down:
				activate()
		JOY_BUTTON_B, JOY_BUTTON_BACK:
			if down:
				back()


## L2 hold, R2 hard drop (pressed past 0.4, let go under 0.25).
func trigger(right: bool, v: float) -> void:
	var was := trig_r if right else trig_l
	var on := v > (0.25 if was else 0.4)
	if on and not was and in_game():
		ses.press("hard" if right else "hold")
	if right:
		trig_r = on
	else:
		trig_l = on


func stick(sx: float, sy: float) -> void:
	var tx := 0.35 if joy_x != 0 else 0.55
	var nx := -1 if sx < -tx else 1 if sx > tx else 0
	var ny := -1 if sy < -0.75 else 1 if sy > (0.35 if joy_y == 1 else 0.6) else 0
	if nx and ny:
		if absf(sx) >= absf(sy):
			ny = 0
		else:
			nx = 0
	if nx != joy_x:
		if joy_x:
			_axis("left" if joy_x < 0 else "right", false)
		joy_x = nx
		if nx:
			_axis("left" if nx < 0 else "right", true)
	if ny != joy_y:
		var was := joy_y
		joy_y = ny
		if was == 1:
			_axis("soft", false)
		elif was == -1 and not in_game():
			_nav_key("up", false)
		if ny == 1:
			_axis("soft", true)
		elif ny == -1:
			if in_game():
				if settings.up_drop:
					ses.press("hard")
			else:
				_nav_key("up", true)


func _axis(a: String, down: bool) -> void:
	if in_game():
		if down:
			ses.press(a)
		else:
			ses.release(a)
	else:
		_nav_key("down" if a == "soft" else a, down)


func _nav_key(d: String, down: bool) -> void:
	if down:
		nav_hold = d
		nav_t = 0.38
		nav(d)
	elif nav_hold == d:
		nav_hold = ""


func _nav_repeat(dt: float) -> void:
	if nav_hold == "" or in_game():
		return
	nav_t -= dt
	if nav_t <= 0:
		nav_t = 0.09
		nav(nav_hold)


func items() -> Array:
	match state:
		MENU:
			match step:
				STEP_MODE: return MENU_ITEMS
				STEP_LEVEL: return range(1, 21)
				STEP_MUSIC: return Settings.song_choices().map(func(i: int) -> String: return Settings.song_label(i)) + SONG_ITEMS
			return CYCLE_ROWS if on_cycle() else tab_list(tab).map(func(t: int) -> String: return Themes.NAMES[t])
		SETTINGS: return rows
		PAUSE: return PAUSE_ITEMS
		OVER: return OVER_ITEMS
	return ["BACK"]


func nav(d: String) -> void:
	if state == BOOT:
		return
	if state == SONGS:
		shelf.nav(d)
		return
	var n := items().size()
	if n == 0:
		return
	if state == MENU and step == STEP_LEVEL:             # a row of twenty: sideways one, up and down five
		sel = clampi(sel + {"left": -1, "right": 1, "up": 5, "down": -5}[d], 0, n - 1)
		audio.play("move", 0.6)
		take_choice()
		return
	if state == MENU and step == STEP_THEME and (d == "left" or d == "right"):     # a wall of cards, read across
		if on_cycle():
			_adjust_cycle(CYCLE_ROWS[sel], 1 if d == "right" else -1)
			audio.play("tick", 0.4)
			return
		sel = clampi(sel + (1 if d == "right" else -1), 0, n - 1)
		audio.play("move", 0.6)
		take_choice()
		return
	if state == MENU and step == STEP_THEME and not on_cycle():
		const W := GameUI.ACROSS
		var last := (n - 1) / W
		if last > 0:
			var row := posmod(sel / W + (1 if d == "down" else -1), last + 1)      # (round from the bottom to the top)
			sel = mini(row * W + sel % W, n - 1)
		audio.play("move", 0.6)
		take_choice()
		return
	match d:
		"up":
			sel = posmod(sel - 1, n)
			audio.play("move", 0.6)
		"down":
			sel = posmod(sel + 1, n)
			audio.play("move", 0.6)
		"left", "right":
			if state == SETTINGS:
				adjust(1 if d == "right" else -1)
			return
	if state == MENU:
		take_choice()


func activate() -> void:
	match state:
		SONGS: shelf.press()
		MENU:
			audio.play("tick", 0.6)
			if step == STEP_MODE and sel >= MENU_MODE.size():
				match MENU_ITEMS[sel]:
					"SETTINGS": open_settings(MENU)
					"CONTROLS":
						state = CONTROLS
						sel = 0
					"QUIT": quit_game()
				return
			if step == STEP_THEME:
				if on_cycle():
					_adjust_cycle(CYCLE_ROWS[sel], 1)
					return
				if tab_list(tab).is_empty():
					return
			if step == STEP_MUSIC and items()[sel] in SONG_ITEMS:
				shelf.open(SONG_ITEMS.find(items()[sel]))
				return
			take_choice()
			step_on()
		SETTINGS:
			if rows[sel] == "BACK":
				back()
			elif rows[sel] == "BENCHMARK":
				start_bench()
			elif rows[sel] in SONG_ITEMS:
				audio.play("tick", 0.6)
				shelf.open(SONG_ITEMS.find(rows[sel]))
			else:
				adjust(1)
		CONTROLS:
			back()
		BENCH:
			if bench.done:
				back()
		PAUSE:
			match sel:
				0: resume_game()
				1: start_game(mode)
				2: open_settings(PAUSE)
				3: go_menu()
		OVER:
			if over_t > 0.6:
				if sel == 0:
					start_game(mode)
				else:
					go_menu()


## BENCHMARK: from the settings, and back to them.
func start_bench() -> void:
	if back_to == PAUSE or multi.table:                   # (it wants the well: a paused game is left alone)
		ui.toast("FROM THE MAIN MENU ONLY")
		return
	settings.save()
	state = BENCH
	audio.hush()
	bench.start()


func open_settings(from: int) -> void:
	back_to = from
	state = SETTINGS
	sel = 0


## Out of SONGS: the picked song goes on, or begins again.
func shelf_left() -> void:
	state = shelf_from
	if state == SETTINGS and back_to == PAUSE and settings.song != Settings.MUSIC_OFF:
		if (Songs.has(settings.song) and audio.song != settings.song) or not audio.playing():
			_start_music()
		audio.pause_music(false)
	else:
		_preview_song()
	if state == MENU:
		var to := sel
		go_step(step)
		if step == STEP_MUSIC and settings.song == Settings.CYCLE:
			sel = mini(to, items().size() - 1)
		elif step == STEP_MODE:
			sel = mini(to, items().size() - 1)
	else:
		sel = maxi(0, rows.find("SONG"))


func back() -> void:
	match state:
		SONGS:
			shelf.back()
		MENU:
			audio.play("tick", 0.4)
			step_back()
		SETTINGS:
			settings.save()
			state = back_to
			if back_to == MENU:
				var from := step
				go_step(from)
				if from == STEP_MODE:
					sel = MENU_ITEMS.find("SETTINGS")
				elif from == STEP_THEME:
					_preview_song()
			else:
				sel = 2
				audio.pause_music(true)
		CONTROLS:
			state = MENU
			go_step(STEP_MODE)
			sel = MENU_ITEMS.find("CONTROLS")
		PAUSE:
			resume_game()
		OVER:
			if over_t > 0.6:
				go_menu()
		BENCH:
			bench.stop()
			audio.play("tick", 0.4)
			go_menu()
			open_settings(MENU)
			sel = maxi(0, rows.find("BENCHMARK"))


func value(row: String) -> String:
	var on := func(b: bool) -> String: return "ON" if b else "OFF"
	var pct := func(v: int) -> String: return "%d%%" % (v * 10)
	match row:
		"THEME": return Themes.NAMES[rest_on if rest_on >= 0 else theme_to]
		"THEME CYCLE": return ThemeCycle.LABELS[settings.theme_cycle]
		"CYCLE FROM": return cycle_from_name()
		"CYCLE ORDER": return ThemeCycle.ORDERS[int(settings.theme_shuffle)]
		"SONG": return Settings.song_label(settings.song)
		"MASTER VOLUME": return pct.call(settings.vol_master)
		"MUSIC VOLUME": return pct.call(settings.vol_music)
		"EFFECTS VOLUME": return pct.call(settings.vol_sfx)
		"ANNOUNCER": return on.call(settings.announcer)
		"ANNOUNCER VOLUME": return pct.call(settings.vol_voice)
		"BAKETRIS CALL": return ["A", "B", "C"][settings.call_take]
		"TEST VOICE": return "TAP" if by_touch() else "PRESS A"
		"ENERGY": return on.call(settings.energy)
		"OVERDRIVE SMASH": return "ALL MODES" if settings.smash_all else "BAKETRIS + ZEN"
		"GHOST": return on.call(settings.ghost)
		"DAS": return "%d ms" % settings.das
		"ARR": return "INSTANT" if settings.arr() == 0 else "%d ms" % settings.arr()
		"SOFT DROP": return "INSTANT" if settings.sdf_i == 4 else "%dx" % settings.sdf()
		"D-PAD / STICK UP": return "HARD DROP" if settings.up_drop else "OFF"
		"SCREEN SHAKE": return ["OFF", "LOW", "MEDIUM", "FULL"][settings.shake]
		"REDUCE FLASHES": return on.call(settings.calm_flash)
		"CAMERA TILT": return on.call(settings.tilt)
		"FIND SONGS": return "FREE ONES"
		"ADD A MIDI": return "ANY FILE"
		"BENCHMARK": return "TAP: A MINUTE" if by_touch() else "A MINUTE" if hint_name("A") == "" else "PRESS " + hint_name("A")
		"RUMBLE", "HAPTICS": return on.call(settings.haptics)
		"TOUCH PAD": return on.call(settings.touch_pad)
		"SCREEN": return ["PORTRAIT", "LANDSCAPE", "AUTO"][settings.screen]
		"GRAPHICS": return ["FULL", "LIGHT"][settings.graphics]
		"RENDER SCALE": return "AUTO (%d%%)" % roundi(auto.scale * 100) if settings.render_scale == 0 else "%d%%" % roundi(Settings.SCALES[settings.render_scale - 1] * 100)
		"FRAME RATE": return "%d" % Settings.RATES[settings.fps]
		"DRAG SPEED": return "%.1fx" % (settings.drag_speed / 10.0)
		"DISPLAY": return ["FULLSCREEN", "WINDOWED"][(0 if web_full() else 1) if OS.has_feature("web") else settings.window]
	return ""


func cycle_from_name() -> String:
	var k := settings.cycle_from
	if k == 1 and settings.favs.is_empty():
		return "FAVOURITES (NONE YET)"
	return ["ALL", "FAVOURITES"][k] if k < 2 else Themes.GROUPS[k - 2]


func _adjust_cycle(row: String, d: int) -> void:
	var s := settings
	match row:
		"CHANGE":
			s.theme_cycle = posmod(s.theme_cycle + d, 3)
			if s.theme_cycle == ThemeCycle.OFF:
				s.theme = theme_to
		"FROM": s.cycle_from = posmod(s.cycle_from + d, Themes.GROUPS.size() + 2)
		"ORDER": s.theme_shuffle = not s.theme_shuffle
	_look_ahead()


func adjust(d: int) -> void:
	var s := settings
	match rows[sel]:
		"THEME":
			s.theme = posmod((rest_on if rest_on >= 0 else theme_to) + d, Themes.COUNT)
			picked = true
			rest_on = s.theme
			rest_t = REST
			view.add_trauma(0.3)
			audio.play("hard", 0.8)
			return
		"SONG":
			var ch := Settings.song_choices()
			s.song = ch[posmod(ch.find(s.song) + d, ch.size())]
			if back_to == MENU:
				_preview_song()
			else:
				_start_music()
				if Songs.has(s.song):
					audio.pause_music(false)
			return
		"THEME CYCLE": _adjust_cycle("CHANGE", d)
		"CYCLE FROM": _adjust_cycle("FROM", d)
		"CYCLE ORDER": _adjust_cycle("ORDER", d)
		"MASTER VOLUME": s.vol_master = clampi(s.vol_master + d, 0, 10)
		"MUSIC VOLUME": s.vol_music = clampi(s.vol_music + d, 0, 10)
		"EFFECTS VOLUME": s.vol_sfx = clampi(s.vol_sfx + d, 0, 10)
		"ANNOUNCER":
			s.announcer = not s.announcer
			if s.announcer:
				audio.say("baketris")
		"ANNOUNCER VOLUME":
			s.vol_voice = clampi(s.vol_voice + d, 1, 10)
			audio.say("single", true)
		"BAKETRIS CALL":
			s.call_take = posmod(s.call_take + d, 3)
			audio.say("baketris", true)
			return
		"TEST VOICE":
			test_call = (test_call + 1) % TEST_CALLS.size()
			audio.say(TEST_CALLS[test_call], true)
			return
		"ENERGY":
			s.energy = not s.energy
			ses.energy.reset()
			ses.smash.reset()
		"OVERDRIVE SMASH": s.smash_all = not s.smash_all
		"GHOST":
			s.ghost = not s.ghost
			view.show_ghost = s.ghost
		"DAS": s.das = clampi(s.das + d * 10, 40, 300)
		"ARR": s.arr_i = clampi(s.arr_i + d, 0, Settings.ARRS.size() - 1)
		"SOFT DROP": s.sdf_i = clampi(s.sdf_i + d, 0, Settings.SDFS.size() - 1)
		"D-PAD / STICK UP": s.up_drop = not s.up_drop
		"SCREEN SHAKE":
			s.shake = clampi(s.shake + d, 0, 3)
			view.shake_m = SHAKE[s.shake]
			view.add_trauma(0.6)
		"REDUCE FLASHES":
			s.calm_flash = not s.calm_flash
			view.flash_m = CALM_FLASH if s.calm_flash else 1.0
		"CAMERA TILT":
			s.tilt = not s.tilt
			view.tilt_on = s.tilt
		"BENCHMARK":
			return
		"RUMBLE", "HAPTICS":
			s.haptics = not s.haptics
			buzz(1)
		"TOUCH PAD":
			s.touch_pad = not s.touch_pad
			_orient()
		"SCREEN":
			s.screen = posmod(s.screen + d, 3)
			_apply_screen()
		"GRAPHICS":
			s.graphics = 1 - s.graphics
			_apply_graphics()
		"RENDER SCALE":
			s.render_scale = clampi(s.render_scale + d, 0, Settings.SCALES.size())
			_apply_graphics()
		"FRAME RATE":
			var rs := rates()
			s.fps = Settings.RATES.find(rs[posmod(rs.find(Settings.RATES[s.fps]) + d, rs.size())])
			_apply_graphics()
		"DRAG SPEED": s.drag_speed = clampi(s.drag_speed + d, 5, 20)
		"DISPLAY":
			s.window = (1 if web_full() else 0) if OS.has_feature("web") else 1 - s.window
			_apply_window(true)
		_: return
	audio.apply()
	audio.play("tick", 0.4)
