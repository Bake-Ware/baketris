extends SceneTree
## The music as it plays (in real time): a style crosses to another on a bar line, at the same
## place, the two in step; the layers carry over; a paused song crosses too.
##   godot --headless --path . -s tests/test_music.gd

var main: Node
var a: AudioDirector

func wait(s: float) -> void:
	await create_timer(s).timeout

func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await process_frame
	main.settings.path = "user://test_music.json"
	a = main.audio
	main.set_process(false)
	await styles()
	await in_step()
	await stems_in_step()
	quit(TestLib.done("music"))

func styles() -> void:
	a.use_theme(0)
	a.start_song(0)
	await wait(0.4)
	TestLib.ok(a.playing() and a.style == 0, "plays in the theme's style")
	a.want_layers = 3
	a.on_bar()
	await wait(0.3)
	var before := a.place()
	a.use_theme(1, true)
	await wait(0.1)
	TestLib.ok(a.style == 0 and a.next_style == 1, "a gentle change waits for the bar line")
	var t := 0.0
	var at_bar := -1.0
	while a.style == 0 and t < 4.0:
		await process_frame
		t += 1.0 / 60
	at_bar = fmod(a.place(), a.bar_len())
	at_bar = minf(at_bar, a.bar_len() - at_bar)
	TestLib.ok(a.style == 1 and at_bar < 0.05, "and comes in on it (%.0f ms off)" % (at_bar * 1000))
	TestLib.ok(a.decks[0][0].playing and a.decks[1][0].playing, "both play while they cross")
	TestLib.ok(a.place() > before, "at the same place in the song")
	await wait(0.5)
	TestLib.ok(a.decks[a.deck][0].playing and not a.decks[1 - a.deck][0].playing and a.decks[a.deck][0].volume_linear > 0.99, "then only the new one")
	TestLib.ok(a.decks[a.deck][3].volume_linear > 0.9 and a.layer_on[3], "its energy layers on as they were")
	var now_at := a.place()
	a.use_theme(2)
	t = 0.0
	while a.style == 1 and t < 2.0:
		await process_frame
		t += 1.0 / 60
	TestLib.ok(a.style == 2 and t < 0.5, "from the menus: at once (%.2f s)" % t)
	TestLib.ok(a.place() >= now_at - 0.05, "on from the same place")
	await wait(0.4)
	a.pause_music(true)
	await wait(0.1)
	var p := a.place()
	a.use_theme(3)
	await wait(0.6)
	TestLib.ok(a.style == 3 and a.decks[a.deck][0].stream_paused, "paused: crossed, still paused")
	a.pause_music(false)
	await wait(0.4)
	TestLib.ok(a.decks[a.deck][0].playing and a.place() > p - 0.05 and a.place() < p + 0.8, "and goes on from there")
	a.stop_music()
	a.use_theme(5, true)
	await wait(0.2)
	TestLib.ok(not a.playing(), "a theme change does not start stopped music")
	a.start_song(Songs.count() - 1)
	TestLib.eq(a.style, 5, "the next song starts in the new style")
	a.stop_music()

## The same stream on both decks, caught on two buses: how many frames apart they run.
func in_step() -> void:
	var caps := []
	for k in 2:
		AudioServer.add_bus()
		var b := AudioServer.bus_count - 1
		AudioServer.set_bus_name(b, "T%d" % k)
		var c := AudioEffectCapture.new()
		c.buffer_length = 2.0
		AudioServer.add_bus_effect(b, c)
		for p: AudioStreamPlayer in a.decks[k]:
			p.bus = "T%d" % k
		caps.append(c)
	var offs := []
	for round_ in 6:
		a.use_theme(0)
		a.start_song(round_ % Songs.count())
		var twin: Array = a.stream_of(a.song, 0).duplicate()      # a style that is the same files
		a.loaded[[a.song, 1]] = twin
		await wait(0.9 + round_ * 0.173)
		a.cross_to(1, true)
		while a.style == 0:
			await process_frame
		await wait(0.05)
		AudioServer.lock()
		for c: AudioEffectCapture in caps:
			c.clear_buffer()
		AudioServer.unlock()
		await wait(0.16)
		AudioServer.lock()
		var n := mini(caps[0].get_frames_available(), caps[1].get_frames_available())
		var x: PackedVector2Array = caps[0].get_buffer(n)
		var y: PackedVector2Array = caps[1].get_buffer(n)
		AudioServer.unlock()
		# the levels move against each other: compare in short windows, each made the same loudness
		var best := 0
		var best_c := -2.0
		for off in range(-400, 401):
			var sxy := 0.0
			var sxx := 1e-9
			var syy := 1e-9
			for i in range(500, mini(n - 500, 4500), 4):
				var u := x[i].x
				var v := y[i + off].x
				sxy += u * v
				sxx += u * u
				syy += v * v
			var c2 := sxy / sqrt(sxx * syy)
			if c2 > best_c:
				best_c = c2
				best = off
		offs.append(best)
		TestLib.ok(best_c > 0.9, "the two are the same music (%.3f)" % best_c)
		a.loaded.erase([a.song, 1])
		a.order.erase([a.song, 1])
		a.stop_music()
		await wait(0.1)
	print("frames apart, six crossings: ", offs, " (48 to a millisecond)")
	for o: int in offs:
		TestLib.ok(absi(o) <= 24, "within half a millisecond: %d frames" % o)

## The four stems of one deck: the base caught against itself on every player.
func stems_in_step() -> void:
	var caps := []
	for k in 4:
		AudioServer.add_bus()
		var b := AudioServer.bus_count - 1
		AudioServer.set_bus_name(b, "S%d" % k)
		var c := AudioEffectCapture.new()
		c.buffer_length = 2.0
		AudioServer.add_bus_effect(b, c)
		caps.append(c)
	for d in 2:
		for k in 4:
			a.decks[d][k].bus = "S%d" % k
	var offs := []
	for round_ in 3:
		var same: AudioStream = a.stream_of(round_, 0)[0]
		a.use_theme(0)
		a.loaded[[round_, 0]] = [same, same, same, same]
		a.layer_on = [true, true, true, true]
		a.start_song(round_)
		for k in 4:
			a.layer_gain[k] = 1.0
		a.set_process(false)
		a._deck_levels(a.deck)
		await wait(0.7)
		AudioServer.lock()
		for c: AudioEffectCapture in caps:
			c.clear_buffer()
		AudioServer.unlock()
		await wait(0.15)
		AudioServer.lock()
		var bufs := []
		var n := 1 << 20
		for c: AudioEffectCapture in caps:
			n = mini(n, c.get_frames_available())
		for c: AudioEffectCapture in caps:
			bufs.append(c.get_buffer(n))
		AudioServer.unlock()
		for k in [1, 2, 3]:
			var err := 0.0
			var pw := 1e-9
			for i in range(0, mini(n, 4000), 3):
				err += (bufs[0][i] - bufs[k][i]).length_squared()
				pw += bufs[0][i].length_squared()
			offs.append(snappedf(err / pw, 0.0001))
		a.set_process(true)
		a.stop_music()
		a.loaded.erase([round_, 0])
		a.order.erase([round_, 0])
	print("the four players of a deck against each other (error, 0 is sample for sample): ", offs)
	for o: float in offs:
		TestLib.ok(o < 0.001, "the stems of a song run sample for sample")
