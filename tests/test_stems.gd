extends SceneTree
## The songs as sound, rendered by the player without a game (build/player, made by native/build.sh cli): every song has its levels
## in every style; in a style a song, all the songs in turn: as loud as the music of 1.9.0 was, no overflow, no silent stem, its
## beginning comes round again after its end, and a start from the middle is the same music as having come there.
##   godot --headless --path . -s tests/test_stems.gd

const PLAYER := "build/player"

func _initialize() -> void:
	if not FileAccess.file_exists("res://" + PLAYER):
		OS.execute("bash", [ProjectSettings.globalize_path("res://native/build.sh"), "cli"])
	TestLib.ok(FileAccess.file_exists("res://" + PLAYER), "the player's test program is built")
	var names := []
	for l in FileAccess.get_file_as_string("res://audio/styles.txt").split("\n"):
		if l.begins_with("style "):
			names.append(l.get_slice(" ", 1))
	TestLib.eq(names, Songs.STYLES, "audio/styles.txt has the themes' styles, in their order")
	TestLib.eq(names.size(), Themes.COUNT, "a style a theme")
	var was := {}
	for l in FileAccess.get_file_as_string("res://tests/fixtures/loudness_1.9.txt").split("\n"):
		var v := l.split(" ")
		if v.size() == 3:
			was["%s %s" % [v[0], v[1]]] = float(v[2])
	TestLib.eq(was.size(), Songs.count() * names.size(), "the old music's loudness is known")
	TestLib.eq(FileAccess.get_file_as_bytes("res://audio/levels.bin").size() % (Songs.count() * names.size()), 0, "levels for every song in every style")
	var threads := []
	for s in Songs.count():
		for half in 2:
			var t := Thread.new()
			t.start(run.bind(s, names.filter(func(n: String) -> bool: return names.find(n) % Songs.count() == s and (names.find(n) / 3) % 2 == half)))
			threads.append([s, t])
	var secs := {}
	var n := 0
	for a: Array in threads:
		var song: String = Songs.LIST[a[0]][0]
		for l: String in a[1].wait_to_finish():
			var v := l.split(" ")
			if v.size() < 8:
				TestLib.ok(false, "%s: %s" % [song, l])
				continue
			n += 1
			var w := "%s %s" % [song, v[0]]
			secs[song] = secs.get(song, float(v[1]))
			TestLib.eq(float(v[1]), secs[song], w + ": as long as in every style")
			TestLib.ok(absf(float(v[2]) - was.get(w, 0.0)) < 1.0, "%s: as loud as it was (%s, %.1f)" % [w, v[2], was.get(w, 0.0)])
			TestLib.ok(float(v[3]) < 1.0 and int(v[7]) == 0, "%s: no overflow (%s)" % [w, v[3]])
			TestLib.ok(float(v[4]) > -40.0, "%s: every stem sounds (%s dB)" % [w, v[4]])
			TestLib.ok(float(v[5]) < 0.4, "%s: comes round again (%s)" % [w, v[5]])
			TestLib.ok(float(v[6]) < 0.4, "%s: the same from the middle (%s)" % [w, v[6]])
	TestLib.eq(n, names.size(), "a line a style")
	print(secs)
	quit(TestLib.done("stems"))


func run(s: int, styles: Array) -> Array:
	var out := []
	var at := func(p: String) -> String: return ProjectSettings.globalize_path("res://" + p)
	OS.execute(at.call(PLAYER), [at.call("audio/voices.txt"), at.call("audio/styles.txt"), "check", at.call("audio/songs/%s.mid" % Songs.LIST[s][0]), at.call("audio/levels.bin")] + styles, out)
	return Array("".join(out).strip_edges().split("\n"))
