class_name MusicPlayer
extends Node
## The music: songs kept as notes (MIDI files), played live by the player in native/src with a theme's instruments
## (audio/voices.txt, audio/styles.txt). It is a Godot extension, and in a browser the same C as WebAssembly in a worker
## (web/music/); where neither loads the game is silent, and says so once. Three calls: ask, give, take (native/src/player.h).

enum { PLAY = 1, CROSS, STOP, PAUSE, WANT, POS, LEN, LOOPS, BAR, TO_BAR, BAR_LEN, SINCE_BEAT, BEAT_LEN, PLAYING, SONG, STYLE, NEXT, LAYERS, WAITING,
	MISSED, USED, LOAD, FORGET, BARS, STYLES, SECS, GAIN, SEEK }
enum { VOICES = 1, STYLESHEET, LEVELS, MIDI, FIND_STYLE }
enum { ERROR = 1, NEW_LEVELS, INFO }
const OWN_LEVELS := "user://music_levels.bin"       # what was measured here, for songs that did not come with the game
const OWN_MAX := 1 << 20
const RATE := 48000.0

var core: Object                         # BakeMusic, or a browser's window.bakeMusic
var web := false
var out: AudioStreamPlayer
var why := ""                            # why there is no music, if there is none
var save_t := 0.0


func _ready() -> void:
	if OS.has_feature("web"):
		core = JavaScriptBridge.get_interface("bakeMusic")
		web = true
		if core == null or not core.works:
			why = "This browser cannot play the music."
			core = null
			return
	elif ClassDB.class_exists(&"BakeMusic"):
		core = ClassDB.instantiate(&"BakeMusic")
	else:
		why = "NO MUSIC: %s is missing or does not run here." % file_name()
		return
	for f: Array in [[VOICES, "res://audio/voices.txt"], [STYLESHEET, "res://audio/styles.txt"]]:
		if give(f[0], FileAccess.get_file_as_bytes(f[1])) != 1:
			why = "NO MUSIC: " + text(ERROR)
			push_warning(why)
			core = null
			return
	for p: String in ["res://audio/levels.bin", OWN_LEVELS]:
		if FileAccess.file_exists(p):
			give(LEVELS, FileAccess.get_file_as_bytes(p))
	if not web:
		out = AudioStreamPlayer.new()
		out.bus = "Music"
		out.stream = core
		add_child(out)
		out.play()


static func file_name() -> String:
	return {"Windows": "bake_music.windows.x86_64.dll", "macOS": "libbake_music.macos.dylib", "Android": "libbake_music.android.arm64.so"}.get(OS.get_name(), "libbake_music.linux.x86_64.so")


func works() -> bool:
	return core != null


func ask(op: int, a := 0.0, b := 0.0) -> float:
	return core.ask(op, a, b) if core else 0.0


func give(op: int, d: PackedByteArray) -> int:
	if core == null:
		return 0
	return core.give(op, Marshalls.raw_to_base64(d)) if web else core.give(op, d)


func take(op: int, a := 0) -> PackedByteArray:
	if core == null:
		return PackedByteArray()
	var v: Variant = core.take(op, a)
	return v if v is PackedByteArray else JavaScriptBridge.js_buffer_to_packed_byte_array(v) if v is JavaScriptObject else PackedByteArray()


func text(op: int, a := 0) -> String:
	return take(op, a).get_string_from_utf8()


## The bus's level, for a browser: its music does not come through the engine's buses.
func level(db: float) -> void:
	if web and core:
		core.level(db_to_linear(db))


## How long ago the last piece of sound was mixed, and how late what is mixed is heard (s).
func since_mix() -> float:
	return 0.0 if web else AudioServer.get_time_since_last_mix()


func _process(dt: float) -> void:
	save_t += dt
	if save_t < 5.0 or core == null:
		return
	save_t = 0.0
	var b := take(NEW_LEVELS)
	if b.is_empty():
		return
	var old := FileAccess.get_file_as_bytes(OWN_LEVELS) if FileAccess.file_exists(OWN_LEVELS) else PackedByteArray()
	if old.size() + b.size() > OWN_MAX:
		old = PackedByteArray()
	var f := FileAccess.open(OWN_LEVELS, FileAccess.WRITE)
	if f:
		f.store_buffer(old + b)
		f.close()


func _exit_tree() -> void:
	if core:
		ask(STOP)
	if out:
		out.stop()
		out.stream = null
	core = null
