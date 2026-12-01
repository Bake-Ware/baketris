class_name AudioDirector
extends Node
## Sound: the sfx, the announcer on its own bus (hot, and the music ducks hard under it),
## and the music: four sample-locked stems a song, the base always as it is, the energy
## only adding parts (bassline, second guitar, lead) on bar lines.

const RATE := 48000.0
const SFX := ["move", "rot", "hold", "lock", "hard", "c1", "c2", "c3", "c4", "kaboom"]
const SHARED := ["spin", "pc", "over", "win", "tick", "go", "level", "armed", "smash", "blast", "land", "zen"]
const VOICES := ["single", "double", "triple", "baketris", "tspin", "combo", "megacombo", "backtoback", "allclear", "blast", "overdrive"]
const SONG_FILES := ["korobeiniki", "mountain_king", "minuet", "ode_to_joy"]
const SONG_BPM := [138.0, 132.0, 138.0, 126.0]
const SONG_BAR8 := [8, 8, 6, 8]          # eighths a bar
const STEMS := ["base", "bass2", "gtr2", "lead"]
const FADE := 0.12                       # s: a layer's fade at the bar line
const KEEP_BARS := 2                     # a layer stays at least this long
const VOICE_DB := 4.0                    # the announcer's bus over the rest
const DUCK_VOICE := 0.22                 # the music's level under the announcer (-13 dB)
const DUCK_SFX := 0.72
const DUCK_BOOM := 0.30

var settings: Settings
var sfx := {}
var theme_sfx: Array[Dictionary] = []
var voices := {}
var players: Array[AudioStreamPlayer] = []
var next_p := 0
var voice := AudioStreamPlayer.new()
var voice_q: Array[String] = []
var music := AudioStreamPlayer.new()
var sync: AudioStreamSynchronized
var songs := {}
var song := -1
var theme := 0
var want_layers := 0:                    # the energy step
	set(v):
		want_layers = v
		peak_layers = maxi(peak_layers, v)
var peak_layers := 0                     # the most it has been since the last bar line
var layer_on := [true, false, false, false]
var layer_gain := [1.0, 0.0, 0.0, 0.0]
var layer_bar := [0, 0, 0, 0]
var bar := -1
var bars_done := 0
var duck := 1.0
var boom_t := 0.0
var cycle := false
var loops := 0
var last_pos := 0.0
var beat := 0.0
var over_cd := 0.0                       # the OVERDRIVE call's cooldown
var log_: Array = []                     # what was asked for (the tests read it)
var muted := false


func _ready() -> void:
	for b in ["Music", "Sfx", "Voice"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_effect_count(0) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(0, lim)
		var vl := AudioEffectHardLimiter.new()
		vl.ceiling_db = -0.3
		AudioServer.add_bus_effect(AudioServer.get_bus_index("Voice"), vl)
	for k in 16:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		players.append(p)
	voice.bus = "Voice"
	add_child(voice)
	music.bus = "Music"
	add_child(music)
	for v: String in VOICES:
		voices[v] = _load("res://assets/voice/%s.ogg" % v)
	for n: String in SHARED:
		sfx[n] = _load("res://assets/sfx/%s.wav" % n)
	for t in Themes.COUNT:                        # all of them now: a theme change in play loads nothing
		var d := {}
		for n: String in SFX:
			d[n] = _load("res://assets/sfx/t%d_%s.wav" % [t, n])
		theme_sfx.append(d)
	apply()


func _load(path: String) -> AudioStream:
	return load(path) if ResourceLoader.exists(path) else null


func use_theme(t: int) -> void:
	theme = t
	for n: String in SFX:
		sfx[n] = theme_sfx[t][n]


static func db(v: float) -> float:
	return linear_to_db(maxf(0.0001, pow(v, 1.5)))


func apply() -> void:
	AudioServer.set_bus_volume_db(0, db(settings.vol_master / 10.0))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), db(settings.vol_sfx / 10.0))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), db(settings.vol_voice / 10.0) + VOICE_DB)
	_music_level()


func play(n: String, vol := 1.0, pitch := 1.0) -> void:
	if muted:
		return
	log_.append(n)
	if log_.size() > 200:
		log_ = log_.slice(100)
	var s: AudioStream = sfx.get(n)
	if s == null:
		return
	var p := players[next_p]
	next_p = (next_p + 1) % players.size()
	p.stream = s
	p.volume_db = linear_to_db(maxf(0.001, vol))
	p.pitch_scale = pitch
	p.play()


# -- the announcer ---------------------------------------------------------------------------
## Says these one after the other. A new call replaces what is queued, not what is being said.
func say(names: Array, force := false) -> void:
	if muted or not (settings.announcer or force):
		return
	voice_q.clear()
	for n: Variant in names:
		if n != null and voices.get(n) != null and voice_q.size() < 3:
			voice_q.append(n)
			log_.append("say:" + str(n))


## The OVERDRIVE call: at once, over whatever is being said; never twice in 12 s.
func call_overdrive() -> bool:
	if over_cd > 0 or muted or not settings.announcer:
		return false
	over_cd = 12.0
	voice_q.clear()
	voice.stop()
	say(["overdrive"])
	return true


# -- the music -------------------------------------------------------------------------------
func load_song(i: int) -> AudioStreamSynchronized:
	if songs.has(i):
		return songs[i]
	var s := AudioStreamSynchronized.new()
	s.stream_count = STEMS.size()
	for k in STEMS.size():
		var st := _load("res://assets/music/%s_%s.ogg" % [SONG_FILES[i], STEMS[k]]) as AudioStreamOggVorbis
		if st == null:
			return null
		st.loop = true
		s.set_sync_stream(k, st)
	songs[i] = s
	return s


func start_song(i: int) -> void:
	stop_music()
	song = i
	sync = load_song(i)
	want_layers = 0
	peak_layers = 0
	layer_on = [true, false, false, false]
	layer_gain = [1.0, 0.0, 0.0, 0.0]
	layer_bar = [0, 0, 0, 0]
	bar = -1
	bars_done = 0
	last_pos = 0.0
	loops = 0
	if sync == null:
		return
	for k in 4:
		sync.set_sync_stream_volume(k, 0.0 if k == 0 else -80.0)
	music.stream = sync
	music.play()


func playing() -> bool:
	return music.playing


func stop_music() -> void:
	music.stop()
	music.stream_paused = false
	beat = 0.0


func pause_music(on: bool) -> void:
	music.stream_paused = on


func bar_len() -> float:
	return roundf(RATE * 30.0 / SONG_BPM[song]) * SONG_BAR8[song] / RATE


## At a bar line: which layers play until the next. A layer comes in as soon as the energy
## has reached its step and goes out once it has been under it at a line, after KEEP_BARS.
func on_bar() -> void:
	bars_done += 1
	for k in range(1, 4):
		if peak_layers >= k and not layer_on[k]:
			layer_on[k] = true
			layer_bar[k] = bars_done
		elif want_layers < k and layer_on[k] and bars_done - layer_bar[k] >= KEEP_BARS:
			layer_on[k] = false
	peak_layers = want_layers


func _process(dt: float) -> void:
	over_cd = maxf(0.0, over_cd - dt)
	boom_t = maxf(0.0, boom_t - dt)
	if not voice.playing and not voice_q.is_empty():
		voice.stream = voices[voice_q.pop_front()]
		voice.play()
	if sync != null and music.playing and not music.stream_paused:
		var pos := music.get_playback_position() + AudioServer.get_time_since_last_mix()
		if pos < last_pos - 1.0:
			loops += 1
			if cycle and loops >= 2:
				start_song((song + 1) % SONG_FILES.size())
				return
		last_pos = pos
		var b := int(pos / bar_len())
		if b != bar:
			bar = b
			on_bar()
		var bt: float = fmod(pos - AudioServer.get_output_latency(), 60.0 / SONG_BPM[song]) / (60.0 / SONG_BPM[song])
		beat = exp(-maxf(0.0, bt) * 4.5)
		for k in range(1, 4):
			var to := 1.0 if layer_on[k] else 0.0
			if layer_gain[k] != to:
				layer_gain[k] = move_toward(layer_gain[k], to, dt / FADE)
				sync.set_sync_stream_volume(k, linear_to_db(maxf(0.0001, layer_gain[k])))
	else:
		beat = 0.0
	var target := 1.0
	if voice.playing:
		target = DUCK_VOICE
	elif boom_t > 0:
		target = DUCK_BOOM
	duck = move_toward(duck, target, dt * (9.0 if target < duck else 1.6))
	_music_level()


func _music_level() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), db(settings.vol_music / 10.0) + linear_to_db(duck))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), db(settings.vol_sfx / 10.0) + (linear_to_db(DUCK_SFX) if voice.playing else 0.0))


func boom(s := 1.2) -> void:
	boom_t = maxf(boom_t, s)
