extends SceneTree
## The music files: every song in every style is there, its four stems exactly as long as each
## other and as in every other style; and, decoded by the engine past its own end, a loop's
## start comes round again on the same frame in all four (a song a style, all the songs in turn).
##   godot --headless --path . -s tests/test_stems.gd

func stem(s: int, st: int, k: int) -> AudioStreamOggVorbis:
	return load(Songs.path(s, st, k)) as AudioStreamOggVorbis

func loop_at(o: AudioStreamOggVorbis, rate: float) -> Array:
	o.loop = true
	var n := roundi(o.get_length() * rate)
	var p := o.instantiate_playback()
	p.start(0.0)
	var a := p.mix_audio(1.0, 24576)
	var left := n - 24576 - 2048
	while left > 0:
		var k := mini(left, 262144)
		p.mix_audio(1.0, k)
		left -= k
	var b := p.mix_audio(1.0, 24576 + 4096)
	var best := -999
	var best_e := 1e18
	var pw := 1e-9
	for i in range(2000, 22000, 7):
		pw += a[i].length_squared()
	for off in range(2048 - 12, 2048 + 13):
		var e := 0.0
		for i in range(2000, 22000, 7):
			e += (a[i] - b[off + i]).length_squared()
		if e < best_e:
			best_e = e
			best = off - 2048
	return [best, best_e / pw]

func _initialize() -> void:
	var rate := AudioServer.get_mix_rate()
	var bytes := 0
	for s in Songs.count():
		var want := -1.0
		for st in Songs.STYLES.size():
			var lens := []
			for k in Songs.STEMS.size():
				var o := stem(s, st, k)
				TestLib.ok(o != null, Songs.path(s, st, k))
				if o:
					lens.append(o.get_length())
			if want < 0 and lens:
				want = lens[0]
			var ok_: bool = lens.size() == 4 and lens[0] == want
			for l: float in lens:
				ok_ = ok_ and (absf(l - want) < 1e-9 or absf(l * 2 - want) < 1e-9)
			TestLib.ok(ok_, "%s %s: four stems, whole or half loops, the same as in every style %s" % [Songs.file(s), Songs.STYLES[st], lens])
		var bl := want / Songs.bars(s)
		print("%-15s %.3f s, %d bars of %.4f s" % [Songs.file(s), want, Songs.bars(s), bl])
	for st in Songs.STYLES.size():
		var s := st % Songs.count()
		var ends := []
		var worst := 0.0
		for k in Songs.STEMS.size():
			var r := loop_at(stem(s, st, k), rate)
			ends.append(r[0])
			worst = maxf(worst, r[1])
		TestLib.ok(ends.max() <= 1 and ends.min() >= -1, "%s %s loops on the frame %s" % [Songs.STYLES[st], Songs.file(s), ends])
		TestLib.ok(worst < 0.06, "%s %s: its start comes round again (error %.4f)" % [Songs.STYLES[st], Songs.file(s), worst])
	quit(TestLib.done("stems"))
