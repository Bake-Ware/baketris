extends SceneTree
## Records the real mix (Master, after its limiter) of a scripted minute to a WAV, to measure:
##   godot --headless --path . -s tests/capture.gd -- --fresh --nofocus OUT.wav
## 0 s the base alone, 8 s every layer, 16 s a "Baketris" call over it, 20 s a kaboom and the OVERDRIVE call

func wait(s: float) -> void:
	await create_timer(s).timeout

func _initialize() -> void:
	var out := OS.get_cmdline_user_args()[2]
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	while main.state == main.BOOT:
		await wait(0.1)
	main.settings.path = "user://capture.json"
	var rec := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, rec)
	main.start_game(Rules.ZEN)
	main.ready_t = 0
	await wait(0.2)
	main.settings.energy = false
	main.ses.running = false              # only the sound here
	rec.set_recording_active(true)
	main.audio.want_layers = 0
	main.state = main.READY
	main.ready_t = 1e9
	main.audio.pause_music(false)
	await wait(8)
	main.audio.want_layers = 3
	await wait(8)
	main.audio.say(["baketris"])
	await wait(4)
	main.audio.play("kaboom", 0.85)
	main.audio.play("c4", 0.6)
	main.audio.boom(1.3)
	main.audio.call_overdrive()
	await wait(5)
	main.audio.play("smash", 0.9)
	main.audio.play("blast", 0.9)
	main.audio.boom(1.2)
	await wait(3)
	rec.set_recording_active(false)
	rec.get_recording().save_to_wav(out)
	quit()
