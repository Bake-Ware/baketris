extends SceneTree
## Which shaders each theme reads, for the browser build (web/theme_shaders.json, in its core):
## there everything happens on the one thread, and a theme's shaders read all at once hold a frame
## up for a quarter of a second, so BoardView reads them one a frame before it puts the theme together.
##   godot --headless --path . -s tools/theme_shaders.gd

func _initialize() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT or main.state == null:
		await process_frame
	var out := {}
	for t in Themes.COUNT:
		Themes.shaders.clear()
		var b: Dictionary = main.view._assemble(t)
		var used: Array = Themes.shaders.keys()
		used.sort()
		out[str(t)] = used
		for w: Array in b.waiting:
			w[1].free()
		b.root.free()
		b.well.free()
	var f := FileAccess.open("res://web/theme_shaders.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	var n := 0
	for k: String in out:
		n += (out[k] as Array).size()
	print("theme_shaders: %d themes, %d shaders read in all (%.1f a theme)" % [out.size(), n, float(n) / out.size()])
	quit(0)
