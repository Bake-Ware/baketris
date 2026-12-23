extends SceneTree
## Every shader file made into a material and drawn once, so that the engine says which it refuses (tools/phone.sh). Needs a display.
##   godot --path . -s tests/all_shaders.gd -- --fresh --nofocus

func _initialize() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position.z = 5.0
	var n := 0
	for f in DirAccess.get_files_at("res://view/shaders"):
		if not f.ends_with(".gdshader"):
			continue
		n += 1
		print("SHADER ", f)                                # (what is complained of after this line is its)
		var m := ShaderMaterial.new()
		m.shader = load("res://view/shaders/" + f)
		var x: Node
		match m.shader.get_mode():
			Shader.MODE_CANVAS_ITEM:
				x = ColorRect.new()
				x.size = Vector2(50, 50)
				x.material = m
			Shader.MODE_SPATIAL:
				x = MeshInstance3D.new()
				x.mesh = BoxMesh.new()
				x.material_override = m
			Shader.MODE_SKY:
				x = WorldEnvironment.new()
				x.environment = Environment.new()
				x.environment.background_mode = Environment.BG_SKY
				x.environment.sky = Sky.new()
				x.environment.sky.sky_material = m
		root.add_child(x)
		await process_frame
		await process_frame
		x.free()
	print("SHADERS ", n)
	OS.kill(OS.get_process_id())                         # (see tests/look.gd)
