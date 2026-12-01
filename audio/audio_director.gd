class_name AudioDirector
extends Node
## Sound: the sfx, the announcer on its own bus (hot, and the music ducks hard under it),
## and the music: every song in every theme's style, four sample-locked stems each. The base
## always as it is, the energy only adding parts (bassline, second rhythm part, lead) on bar
## lines; a new theme's style comes in over the old, at the same place, on a bar line too.

const RATE := 48000.0
const SFX := ["move", "rot", "hold", "lock", "hard", "c1", "c2", "c3", "c4", "kaboom"]
const SHARED := ["spin", "pc", "over", "win", "tick", "go", "level", "armed", "smash", "blast", "land", "zen"]
const VOICES := ["single", "double", "triple", "baketris", "tspin", "combo", "megacombo", "backtoback", "allclear", "blast", "overdrive"]
const STEMS := Songs.STEMS
const XFADE := 0.30                      # s: one style into another, from the bar line
const RESAMPLE := 128.0 / RATE           # an Ogg stream's read-ahead in the engine
const KEEP := 4                          # this many songs-in-a-style stay loaded
const FADE := 0.12                       # s: a layer's fade at the bar line
const KEEP_BARS := 2                     # a layer stays at least this long
const VOICE_DB := 4.0                    # the announcer's bus over the rest
const DUCK_VOICE := 0.22                 # the music's level under the announcer (-13 dB)
const DUCK_SFX := 0.72
const DUCK_BOOM := 0.30

var settings: Settings
var sfx := {}
var sfx_sets := {}                       # theme -> its ten; a few kept
var sfx_order: Array = []
var voices := {}
var players: Array[AudioStreamPlayer] = []
var next_p := 0
var voice := AudioStreamPlayer.new()
var voice_q: Array[String] = []
var decks: Array[AudioStreamPlayer] = []  # two: the style that plays, and the one it is crossing to
var syncs: Array = [null, null]
var deck := 0
var xf := 1.0                            # how far the playing deck has come in (1: all of it)
var loaded := {}                         # [song, style] -> AudioStreamSynchronized
var order: Array = []                    # ... oldest first
var keep: Array = []
var asked: Array = []                    # the [song, style] being loaded off the main thread
var next_style := -1                     # a style to cross to: at the next bar line once it is loaded
var at_once := false                     # ... or as soon as it is loaded
var style := 0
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
	for k in 2:
		var m := AudioStreamPlayer.new()
		m.bus = "Music"
		add_child(m)
		decks.append(m)
	for v: String in VOICES:
		voices[v] = _load("res://assets/voice/%s.ogg" % v)
	for n: String in SHARED:
		sfx[n] = _load("res://assets/sfx/%s.wav" % n)
	apply()


func _load(path: String) -> AudioStream:
	return load(path) if ResourceLoader.exists(path) else null


func use_theme(t: int, gently := false) -> void:
	theme = t
	cross_to(t, not gently)
	var d := sfx_set(t)
	for n: String in SFX:
		sfx[n] = d[n]


static func sfx_path(t: int, n: String) -> String:
	return "res://assets/sfx/t%d_%s.wav" % [t, n]


## A theme's sounds, and its style of the song that plays, read ahead of time.
func want_theme(t: int) -> void:
	if not sfx_sets.has(t):
		for n: String in SFX:
			ResourceLoader.load_threaded_request(sfx_path(t, n))
		sfx_sets[t] = {}                  # asked for
		sfx_order.append(t)
	if song >= 0 and playing():
		ask(song, t)


func sfx_set(t: int) -> Dictionary:
	var d: Dictionary = sfx_sets.get(t, {})
	if d.is_empty():
		for n: String in SFX:
			d[n] = ResourceLoader.load_threaded_get(sfx_path(t, n)) if sfx_sets.has(t) else _load(sfx_path(t, n))
		sfx_sets[t] = d
	sfx_order.erase(t)
	sfx_order.append(t)
	while sfx_order.size() > KEEP:
		var old: int = sfx_order.pop_front()
		if (sfx_sets[old] as Dictionary).is_empty():      # still being read: let it come
			for n: String in SFX:
				ResourceLoader.load_threaded_get(sfx_path(old, n))
		sfx_sets.erase(old)
	return d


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
func stream_of(s: int, st: int) -> AudioStreamSynchronized:
	var key := [s, st]
	if loaded.has(key):
		order.erase(key)
		order.append(key)
		return loaded[key]
	var sy := AudioStreamSynchronized.new()
	sy.stream_count = STEMS.size()
	for k in STEMS.size():
		var o := _load(Songs.path(s, st, k)) as AudioStreamOggVorbis
		if o == null:
			return null
		o.loop = true
		sy.set_sync_stream(k, o)
	loaded[key] = sy
	order.append(key)
	while order.size() > KEEP:
		loaded.erase(order.pop_front())
	return sy


## Asks for a song in a style to be read off the main thread.
func ask(s: int, st: int) -> void:
	if loaded.has([s, st]) or asked == [s, st]:
		return
	asked = [s, st]
	for k in STEMS.size():
		ResourceLoader.load_threaded_request(Songs.path(s, st, k))


func ready_(s: int, st: int) -> bool:
	if loaded.has([s, st]):
		return true
	if asked != [s, st]:
		return false
	for k in STEMS.size():
		var r := ResourceLoader.load_threaded_get_status(Songs.path(s, st, k))
		if r == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	for k in STEMS.size():
		keep.append(ResourceLoader.load_threaded_get(Songs.path(s, st, k)))      # held until stream_of takes them up
	asked = []
	stream_of(s, st)
	keep.clear()
	return true


func start_song(i: int) -> void:
	stop_music()
	song = i
	want_layers = 0
	peak_layers = 0
	layer_on = [true, false, false, false]
	layer_gain = [1.0, 0.0, 0.0, 0.0]
	layer_bar = [0, 0, 0, 0]
	bar = -1
	bars_done = 0
	last_pos = 0.0
	loops = 0
	style = theme
	next_style = -1
	xf = 1.0
	_put(deck, stream_of(i, style), 0.0)


## Plays a stream on a deck from a place in it, its layers as they are now.
func _put(d: int, sy: AudioStreamSynchronized, pos: float) -> void:
	syncs[d] = sy
	if sy == null:
		return
	for k in 4:
		sy.set_sync_stream_volume(k, linear_to_db(maxf(0.0001, layer_gain[k])))
	decks[d].stream = sy
	decks[d].volume_linear = 1.0 if d == deck and xf >= 1.0 else 0.0
	decks[d].play(pos)


## To another style of the song that plays, at the same place in it.
func cross_to(st: int, now := false) -> void:
	if song < 0 or not playing() or (st == style and next_style < 0):
		next_style = -1
		return
	next_style = st
	at_once = now
	ask(song, st)


func _cross() -> void:
	var st := next_style
	next_style = -1
	if st == style:
		return
	var sy := stream_of(song, st)
	if sy == null:
		return
	var paused := decks[deck].stream_paused
	var other := 1 - deck
	decks[other].stop()
	# no mixing between reading the place and starting the other from it: they run in step
	AudioServer.lock()
	# (the place it tells is ahead of what it has played by its resampler's buffer)
	var pos := fposmod(decks[deck].get_playback_position() - RESAMPLE, sy.get_sync_stream(0).get_length())
	deck = other
	xf = 0.0
	_put(other, sy, pos)
	AudioServer.unlock()
	decks[other].stream_paused = paused
	style = st


func playing() -> bool:
	return decks[deck].playing or decks[deck].stream_paused


func stop_music() -> void:
	for d in decks:
		d.stop()
		d.stream_paused = false
		d.volume_linear = 1.0
	next_style = -1
	xf = 1.0
	beat = 0.0


func stop_all() -> void:
	stop_music()
	voice_q.clear()
	voice.stop()
	for p in players:
		p.stop()


func _exit_tree() -> void:
	stop_all()
	for d in decks:
		d.stream = null
	syncs = [null, null]
	loaded.clear()
	for k in STEMS.size():                     # a load still running: let it finish
		if not asked.is_empty():
			ResourceLoader.load_threaded_get(Songs.path(asked[0], asked[1], k))


func pause_music(on: bool) -> void:
	for d in decks:
		d.stream_paused = on and (d.playing or d.stream_paused)


func bar_len() -> float:
	return stream_of(song, style).get_sync_stream(0).get_length() / Songs.bars(song)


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
	var m := decks[deck]
	if syncs[deck] != null and m.playing and not m.stream_paused:
		var pos := m.get_playback_position() + AudioServer.get_time_since_last_mix()
		if pos < last_pos - 1.0:
			loops += 1
			if cycle and loops >= 2:
				start_song((song + 1) % Songs.count())
				return
		last_pos = pos
		var bl := bar_len()
		var b := int(pos / bl)
		if b != bar:
			bar = b
			on_bar()
			if next_style >= 0 and ready_(song, next_style):
				_cross()
		elif next_style >= 0 and at_once and ready_(song, next_style):
			_cross()
		var bt: float = fposmod(pos - AudioServer.get_output_latency(), bl / Songs.beats(song))
		beat = exp(-bt / (bl / Songs.beats(song)) * 4.5)
		for k in range(1, 4):
			var to := 1.0 if layer_on[k] else 0.0
			if layer_gain[k] != to:
				layer_gain[k] = move_toward(layer_gain[k], to, dt / FADE)
				for sy: AudioStreamSynchronized in syncs:
					if sy:
						sy.set_sync_stream_volume(k, linear_to_db(maxf(0.0001, layer_gain[k])))
		if xf < 1.0:
			xf = minf(1.0, xf + dt / XFADE)
			m.volume_linear = sin(xf * PI * 0.5)
			decks[1 - deck].volume_linear = cos(xf * PI * 0.5)
			if xf >= 1.0:
				decks[1 - deck].stop()
				syncs[1 - deck] = null
	else:
		beat = 0.0
		if next_style >= 0 and m.stream_paused and ready_(song, next_style):
			_cross()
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
