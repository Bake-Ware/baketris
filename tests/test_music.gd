extends SceneTree
## The music as it plays (the player's own thread, in real time): a style crosses to another on a bar line, at the same place; the
## energy's layers come in and go on bar lines and carry over; a paused song crosses too; nothing is late and nothing clicks; a
## player's own songs and the one being listened to play like the game's; without the player the game is silent and says so once.
##   godot --headless --path . -s tests/test_music.gd

var main: Node
var a: AudioDirector
var m: MusicPlayer

func wait(s: float) -> void:
	await create_timer(s).timeout

func until(f: Callable, s: float) -> float:
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < s * 1000.0:
		await process_frame
	return (Time.get_ticks_msec() - t0) / 1000.0

func heard() -> bool:
	return a.playing() and m.ask(MusicPlayer.WAITING) == 0.0

func _initialize() -> void:
	Songs.dir = "user://songs_test_music"
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await process_frame
	main.settings.path = "user://test_music.json"
	a = main.audio
	m = a.music
	main.set_process(false)
	TestLib.ok(m.works(), "the player is here: " + m.why)
	if m.works():
		await styles()
		await layers()
		await sound()
		await songs()
	silent()
	a.stop_music()
	for n: int in Songs.own.keys():
		Songs.remove(Songs.OWN + n)
	quit(TestLib.done("music"))

func styles() -> void:
	a.use_theme(0)
	a.start_song(0)
	var t := await until(heard, 5.0)
	TestLib.ok(heard() and a.style == 0, "plays in the theme's style (after %.2f s)" % t)
	TestLib.ok(t < 1.0, "soon")
	a.want_layers = 3
	await until(func() -> bool: return int(m.ask(MusicPlayer.LAYERS)) == 7, 4.0)
	TestLib.eq(int(m.ask(MusicPlayer.LAYERS)), 7, "the energy's three layers come in")
	await until(func() -> bool: return a.to_bar() > 1.0, 4.0)
	var before := a.place()
	a.use_theme(1, true)
	await wait(0.1)
	TestLib.ok(a.style == 0 and a.next_style == 1, "a gentle change waits for the bar line")
	t = await until(func() -> bool: return a.style == 1, 5.0)
	var off := fmod(a.place(), a.bar_len())
	TestLib.ok(a.style == 1 and minf(off, a.bar_len() - off) < 0.06, "and comes in on it (%.0f ms on, after %.2f s)" % [off * 1000, t])
	TestLib.ok(absf(a.place() - before - t - 0.1) < 0.15, "at the same place in the song (%.3f s in %.3f)" % [a.place() - before, t + 0.1])
	await wait(0.5)
	TestLib.eq(int(m.ask(MusicPlayer.LAYERS)), 7, "its layers on as they were")
	TestLib.ok(m.ask(MusicPlayer.GAIN, 3) > 0.99, "at their full level")
	var now_at := a.place()
	a.use_theme(2)
	t = await until(func() -> bool: return a.style == 2, 5.0)
	TestLib.ok(a.style == 2 and t < 1.0, "from the menus: at once (%.2f s)" % t)
	TestLib.ok(a.place() >= now_at - 0.05 and a.place() < now_at + t + 0.15, "on from the same place")
	await wait(0.4)
	a.pause_music(true)
	await wait(0.1)
	var p := a.place()
	await wait(0.3)
	TestLib.ok(absf(a.place() - p) < 0.001, "paused: it stands still")
	a.use_theme(3)
	await until(func() -> bool: return a.style == 3, 5.0)
	TestLib.ok(a.style == 3 and absf(a.place() - p) < 0.06, "paused: crossed, still paused")
	a.pause_music(false)
	await wait(0.4)
	TestLib.ok(a.place() > p + 0.2 and a.place() < p + 0.8, "and goes on from there")
	a.stop_music()
	a.use_theme(5, true)
	await wait(0.2)
	TestLib.ok(not a.playing(), "a theme change does not start stopped music")
	a.start_song(Songs.count() - 1)
	await until(heard, 5.0)
	TestLib.eq(a.style, 5, "the next song starts in the new style")
	a.stop_music()

## In on the bar line the step is reached, out only at a line, after two bars.
func layers() -> void:
	a.use_theme(0)
	a.start_song(0)
	await until(heard, 5.0)
	TestLib.eq(int(m.ask(MusicPlayer.LAYERS)), 0, "a song starts with its base alone")
	await until(func() -> bool: return a.to_bar() > 0.8, 4.0)
	a.want_layers = 1
	await wait(0.2)
	TestLib.eq(int(m.ask(MusicPlayer.LAYERS)), 0, "a layer waits for its bar")
	a.want_layers = 0                                    # (a peak between two lines counts)
	var bar := int(m.ask(MusicPlayer.BAR))
	await until(func() -> bool: return int(m.ask(MusicPlayer.LAYERS)) == 1, 4.0)
	var on := int(m.ask(MusicPlayer.BAR))
	TestLib.eq(on, bar + 1, "in on the next line")
	await until(func() -> bool: return int(m.ask(MusicPlayer.LAYERS)) == 0, 9.0)
	TestLib.eq(int(m.ask(MusicPlayer.BAR)), on + 2, "out after two bars, on a line")
	for q: Array in [[[2], 3, "SURGING: the bass and the second guitar"], [[3], 7, "OVERDRIVE: the lead on top"], [[0], 4, "out again, the newest kept its two bars"], [[], 0, "then out"],
			[[3, 0], 7, "OVERDRIVE spent between two lines still brings its parts in"], [[], 7, "for two bars"], [[], 0, "and out on a line, not cut"]]:
		for v: int in q[0]:
			a.want_layers = v
		bar = int(m.ask(MusicPlayer.BAR))
		await until(func() -> bool: return int(m.ask(MusicPlayer.BAR)) != bar, 4.0)
		TestLib.eq(int(m.ask(MusicPlayer.LAYERS)), q[1], q[2])
		await wait(0.1)
	a.stop_music()

## What comes out: no gap and no click through starts, theme changes and pauses, and nothing late.
func sound() -> void:
	var c := AudioEffectCapture.new()
	c.buffer_length = 8.0
	var bus := AudioServer.get_bus_index("Music")
	AudioServer.set_bus_volume_db(bus, 0.0)
	AudioServer.add_bus_effect(bus, c)
	a.set_process(false)
	var missed := m.ask(MusicPlayer.MISSED)
	a.use_theme(18)                                      # CATHEDRAL and COSMOS: held notes, where a click would show
	a.start_song(0)
	await until(heard, 5.0)
	m.ask(MusicPlayer.WANT, 3)
	await wait(1.0)
	a.use_theme(12)
	await wait(1.0)
	a.use_theme(18, true)
	await wait(2.4)
	a.pause_music(true)
	await wait(0.2)
	a.pause_music(false)
	await wait(0.6)
	a.stop_music()
	await wait(0.2)
	var x := c.get_buffer(c.get_frames_available())
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	a.set_process(true)
	TestLib.eq(m.ask(MusicPlayer.MISSED), missed, "nothing was late")
	var on := false
	var quiet := 0
	var gaps := []
	var power := 0.0
	var d := PackedFloat32Array()                         # the third difference: a step stands out of it, a tone hardly
	d.resize(x.size())
	var sum := PackedFloat64Array()                        # ... and its power so far
	sum.resize(x.size() + 1)
	for i in x.size():
		if i > 2:
			d[i] = absf(x[i].x - 3.0 * x[i - 1].x + 3.0 * x[i - 2].x - x[i - 3].x)
		sum[i + 1] = sum[i] + d[i] * d[i]
		power += x[i].x * x[i].x
		if x[i].length_squared() < 1e-9:
			quiet += 1
			if quiet == 480 and on and i > 9600:          # (the song before has its last 10 ms at the start)
				gaps.append(snappedf(i / 48000.0, 0.01))
		else:
			quiet = 0
			on = true
	var clicks := []
	for i in range(260, x.size() - 260):                  # a click: far over what is round it, before and after (a drum goes on)
		if d[i] > 0.02:
			var round_ := maxf(sum[i - 5] - sum[i - 245], sum[i + 245] - sum[i + 5]) / 240.0
			if d[i] > 12.0 * sqrt(round_ + 1e-9) and (clicks.is_empty() or i / 48000.0 > clicks[-1] + 0.01):
				clicks.append(snappedf(i / 48000.0, 0.001))
	TestLib.ok(sqrt(power / maxf(1.0, x.size())) > 0.03, "there is music (%.3f)" % sqrt(power / maxf(1.0, x.size())))
	TestLib.ok(gaps.size() <= 2, "silent only in the pause and after the end (at %s of %.2f s)" % [gaps, x.size() / 48000.0])
	TestLib.ok(clicks.is_empty(), "no click (at %s)" % [clicks])

## A song of one's own, one listened to, one that is no song, and what stays loaded.
func songs() -> void:
	var b := FileAccess.get_file_as_bytes("res://audio/songs/undertow.mid")
	var i := Songs.add(b, "mine")
	TestLib.ok(i >= Songs.OWN and Songs.has(i), "a song is kept")
	a.start_song(i)
	await until(heard, 5.0)
	TestLib.ok(heard() and a.song == i, "and plays")
	TestLib.ok(absf(m.ask(MusicPlayer.LEN) - 53.3333) < 0.01, "all of it")
	Songs.trial = {"bytes": FileAccess.get_file_as_bytes("res://audio/songs/victory_lap.mid"), "title": "TRY"}
	a.start_song(Songs.TRIAL)
	await until(heard, 5.0)
	TestLib.ok(heard() and absf(m.ask(MusicPlayer.LEN) - 45.0) < 0.01, "one that is not kept plays too")
	var at := a.place()
	a.adopt(Songs.TRIAL, i)
	TestLib.ok(a.song == i and a.place() >= at, "kept while it plays: it goes on")
	a.stop_music()
	for bad: PackedByteArray in [PackedByteArray(), "MThd".to_utf8_buffer(), b.slice(0, 40), PackedByteArray([0, 1, 2, 3])]:
		TestLib.ok(m.give(MusicPlayer.MIDI, bad) <= 0 and m.text(MusicPlayer.ERROR) != "", "no song: " + m.text(MusicPlayer.ERROR))
	for k in 80:                                         # (one after another: they do not pile up)
		var id := m.give(MusicPlayer.MIDI, b)
		TestLib.ok(id > 0, "song %d read" % k)
		m.ask(MusicPlayer.FORGET, id)

## Without the player (no library for this machine): every call is harmless, and there is a line to say so with.
func silent() -> void:
	var core := m.core
	m.core = null
	a.start_song(0)
	a.use_theme(3, true)
	a.pause_music(true)
	a.want_layers = 2
	a._process(0.1)
	TestLib.ok(not a.playing() and a.place() == 0.0 and a.to_bar() == 0.0 and a.style == 0, "no player: silent, and no harm")
	m.core = core
	TestLib.ok(MusicPlayer.file_name().contains("bake_music"), "it can say which file is missing")
