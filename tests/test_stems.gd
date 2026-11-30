extends SceneTree
## The stems really loop together: each is decoded by the engine past its own end, and what
## comes after must be its start again, at exactly the same frame in all four.
##   godot --headless --path . -s tests/test_stems.gd

func _initialize() -> void:
	var rate := AudioServer.get_mix_rate()
	for song: String in AudioDirector.SONG_FILES:
		var ends := []
		for stem: String in AudioDirector.STEMS:
			var s: AudioStreamOggVorbis = load("res://assets/music/%s_%s.ogg" % [song, stem])
			s.loop = true
			var n := roundi(s.get_length() * rate)
			var p := s.instantiate_playback()
			p.start(0.0)
			var a := p.mix_audio(1.0, 8192)
			var left := n - 8192 - 2048
			while left > 0:
				var k := mini(left, 65536)
				p.mix_audio(1.0, k)
				left -= k
			var b := p.mix_audio(1.0, 8192 + 4096)
			# where in b does a begin? (expected at 2048, give or take nothing)
			var best := -1
			var best_e := 1e18
			for off in range(2048 - 64, 2048 + 65):
				var e := 0.0
				for i in range(2000, 5000, 3):
					var d := a[i] - b[off + i]
					e += d.x * d.x + d.y * d.y
				if e < best_e:
					best_e = e
					best = off
			var pw := 0.0
			for i in range(2000, 5000, 3):
				pw += a[i].x * a[i].x + a[i].y * a[i].y
			ends.append(best - 2048)
			TestLib.ok(best_e < pw * 0.02 + 1e-6, "%s %s: the loop's start comes round again (error %.4f of %.4f)" % [song, stem, best_e, pw])
		print(song, " loop offsets in frames: ", ends, " at ", rate, " Hz")
		TestLib.ok(ends.max() == ends.min(), "%s: all four loop on the same frame %s" % [song, ends])
	quit(TestLib.done("stems"))
