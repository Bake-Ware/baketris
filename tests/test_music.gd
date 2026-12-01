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
	quit(TestLib.done("music"))

func styles() -> void:
	a.use_theme(0)
	a.start_song(0)
	await wait(0.4)
	TestLib.ok(a.playing() and a.style == 0, "plays in the theme's style")
	a.want_layers = 3
	a.on_bar()
	await wait(0.3)
	var before := a.decks[a.deck].get_playback_position()
	a.use_theme(1, true)
	await wait(0.1)
	TestLib.ok(a.style == 0 and a.next_style == 1, "a gentle change waits for the bar line")
	var t := 0.0
	var at_bar := -1.0
	while a.style == 0 and t < 4.0:
		await process_frame
		t += 1.0 / 60
	at_bar = fmod(a.decks[a.deck].get_playback_position(), a.bar_len())
	at_bar = minf(at_bar, a.bar_len() - at_bar)
	TestLib.ok(a.style == 1 and at_bar < 0.05, "and comes in on it (%.0f ms off)" % (at_bar * 1000))
	TestLib.ok(a.decks[0].playing and a.decks[1].playing, "both play while they cross")
	TestLib.ok(a.decks[a.deck].get_playback_position() > before, "at the same place in the song")
	await wait(0.5)
	TestLib.ok(a.decks[a.deck].playing and not a.decks[1 - a.deck].playing and a.decks[a.deck].volume_linear > 0.99, "then only the new one")
	var sy: AudioStreamSynchronized = a.syncs[a.deck]
	TestLib.ok(sy.get_sync_stream_volume(3) > -1.0 and a.layer_on[3], "its energy layers on as they were")
	var now_at := a.decks[a.deck].get_playback_position()
	a.use_theme(2)
	t = 0.0
	while a.style == 1 and t < 2.0:
		await process_frame
		t += 1.0 / 60
	TestLib.ok(a.style == 2 and t < 0.5, "from the menus: at once (%.2f s)" % t)
	TestLib.ok(a.decks[a.deck].get_playback_position() >= now_at - 0.05, "on from the same place")
	await wait(0.4)
	a.pause_music(true)
	await wait(0.1)
	var p := a.decks[a.deck].get_playback_position()
	a.use_theme(3)
	await wait(0.6)
	TestLib.ok(a.style == 3 and a.decks[a.deck].stream_paused, "paused: crossed, still paused")
	a.pause_music(false)
	await wait(0.4)
	TestLib.ok(a.decks[a.deck].playing and a.decks[a.deck].get_playback_position() > p - 0.05 and a.decks[a.deck].get_playback_position() < p + 0.8, "and goes on from there")
	a.stop_music()
	a.use_theme(5, true)
	await wait(0.2)
	TestLib.ok(not a.playing(), "a theme change does not start stopped music")
	a.start_song(1)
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
		a.decks[k].bus = "T%d" % k
		caps.append(c)
	var offs := []
	for round_ in 6:
		a.use_theme(0)
		a.start_song(round_ % Songs.count())
		var twin := AudioStreamSynchronized.new()           # a style that is the same files
		twin.stream_count = 4
		for k in 4:
			twin.set_sync_stream(k, a.stream_of(a.song, 0).get_sync_stream(k))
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
