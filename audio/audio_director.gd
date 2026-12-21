class_name AudioDirector
extends Node
## Sound: the sfx, the announcer on its own bus (hot, and the music ducks hard under it),
## and the music: every song in every theme's style, four sample-locked stems each. The base
## always as it is, the energy only adding parts (bassline, second rhythm part, lead) on bar
## lines; a new theme's style comes in over the old, at the same place, on a bar line too.

const RATE := 48000.0
const SFX := ["move", "rot", "hold", "lock", "hard", "c1", "c2", "c3", "c4", "kaboom"]
const SHARED := ["spin", "pc", "over", "win", "tick", "go", "level", "armed", "smash", "blast", "land", "zen", "quake", "thud",
	"bank", "unbank"]
const HUM := [0.30, 0.15, 1.4]           # a charged hold's hum: its level as it starts, the level it settles to, and after how long (s)
## The announcer's lines: how important (a BIG one is not cut short by a lesser), how many takes
## there are, and how long (s) before the same line may be said again.
const BIG := 70
const LINES := {
	"over": [100, 2, 0.0], "finished": [100, 2, 0.0], "newbest": [100, 2, 0.0], "zen": [98, 1, 0.0], "start": [30, 3, 0.0],
	"overdrive": [95, 2, 12.0], "cascade5": [94, 1, 0.0], "cascade4": [93, 1, 0.0], "cascade3": [92, 1, 0.0], "cascade2": [91, 1, 0.0],
	"smash": [90, 3, 0.0], "baketris": [88, 1, 0.0], "allclear": [86, 2, 0.0], "hundred": [80, 1, 0.0], "thirty": [78, 1, 0.0], "ten": [78, 1, 0.0],
	"tenlines": [76, 1, 0.0], "danger": [72, 3, 15.0], "backtoback": [64, 1, 0.0], "tspin": [62, 2, 0.0], "megacombo": [60, 1, 4.0],
	"triple": [54, 2, 0.0], "levelup": [50, 2, 0.0], "almost": [48, 3, 14.0], "surging": [44, 3, 14.0], "combo": [40, 2, 3.0],
	"double": [36, 2, 0.0], "charged": [32, 3, 14.0], "single": [20, 2, 0.0],
	"unleash": [58, 2, 4.0], "banked": [56, 2, 6.0],      # a banked OVERDRIVE: out of the hold armed; into it
	# a table's: the match and its rounds over all; who is out, who blew whom
	"draw": [99, 1, 0.0], "time": [100, 1, 0.0], "lasttwo": [87, 2, 0.0], "toppedout": [80, 2, 4.0], "speedup": [74, 2, 8.0],
	"shock": [71, 3, 5.0]}
const TABLE_LINES := {"match_": [101, 1, 0.0], "round_": [99, 1, 0.0], "ko_": [85, 1, 0.0], "from_": [72, 1, 4.0]}
const CUT := 0.03                        # s: the fade of a line that is cut
const PANS := [-0.75, -0.4, 0.4, 0.75]   # the panned sfx buses (0: the Sfx bus itself)
const TAIL := 0.35                       # s: this near its end a line no longer holds the floor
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
var lines := {}                          # LINES, and the table's numbered ones (match_1, round3...)
var sfx := {}
var sfx_sets := {}                       # theme -> its ten; a few kept
var sfx_order: Array = []
var sfx_waiting := -1                     # a browser: the theme whose sounds are on their way
var song_waiting := -1                    # and the song that starts when its style of it has come
var hold_paused := false                  # (the pause it starts in)
var voices := {}
var players: Array[AudioStreamPlayer] = []
var next_p := 0
var mouths: Array[AudioStreamPlayer] = []  # two: the line being said, and the one it cut fading
var mouth := 0
var saying := ""                         # the line being said
var said_at := {}                        # line -> when (s)
var last_take := {}
var voice_t := 0.0
var decks: Array = []                    # two: the style that plays, and the one it is crossing to; four players each
var on_deck: Array = [null, null]        # the four streams on each
var deck_vol := [1.0, 1.0]
var paused := false
var deck := 0
var xf := 1.0                            # how far the playing deck has come in (1: all of it)
var loaded := {}                         # [song, style] -> its four streams
var order: Array = []                    # ... oldest first
var keep: Array = []
var asked: Array = []                    # the [song, style]s being loaded off the main thread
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
var log_: Array = []                     # what was asked for (the tests read it)
var hum_p: AudioStreamPlayer
var hum_v := 0.0
var muted := false


func _ready() -> void:
	for b in ["Music", "Sfx", "Voice"]:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for k in PANS.size():                    # a table's: each player's sounds from where its well is
		var b := "Pan%d" % k
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Sfx")
			var pn := AudioEffectPanner.new()
			pn.pan = PANS[k]
			AudioServer.add_bus_effect(i, pn)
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
	for k in 2:
		var v := AudioStreamPlayer.new()
		v.bus = "Voice"
		add_child(v)
		mouths.append(v)
	for k in 2:
		var four: Array[AudioStreamPlayer] = []
		for j in STEMS.size():
			var m := AudioStreamPlayer.new()
			m.bus = "Music"
			if OS.has_feature("web"):            # mixed by the engine, not kept whole as a Web Audio buffer each
				m.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
			add_child(m)
			four.append(m)
		decks.append(four)
	lines = LINES.duplicate()
	for k: String in TABLE_LINES:
		for i in range(1, 9):
			lines[k + str(i)] = TABLE_LINES[k]
	for i in range(1, 10):
		lines["round%d" % i] = [96, 1, 0.0]
	for v: String in lines:
		var takes := []
		if v == "baketris":
			for k in ["a", "b", "c"]:
				takes.append(_load("res://assets/voice/baketris_%s.ogg" % k))
		elif lines[v][1] == 1:
			takes.append(_load("res://assets/voice/%s.ogg" % v))
		else:
			for k in int(lines[v][1]):
				takes.append(_load("res://assets/voice/%s_%d.ogg" % [v, k + 1]))
		voices[v] = takes
	for n: String in SHARED:
		sfx[n] = _load("res://assets/sfx/%s.wav" % n)
	apply()
	if Packs.on:
		Packs.hold = _reading_from


## (a browser) A pack still being read from: not to be let go of yet.
func _reading_from(n: String) -> bool:
	for key: Array in asked:
		if Packs.music_pack(key[0], key[1]) == n:
			return true
	for t: int in sfx_sets:
		if (sfx_sets[t] as Dictionary).is_empty() and Packs.theme_pack(t) == n:
			return true
	return false


func _load(path: String) -> AudioStream:
	return load(path) if ResourceLoader.exists(path) else null


func use_theme(t: int, gently := false) -> void:
	theme = t
	cross_to(t, not gently)
	sfx_waiting = -1
	if not Packs.want(Packs.theme_pack(t)):         # (a browser: its sounds still on their way; these go on)
		sfx_waiting = t
		return
	var d := sfx_set(t)
	for n: String in SFX:
		sfx[n] = d[n]


static func sfx_path(t: int, n: String) -> String:
	return "res://assets/sfx/t%d_%s.wav" % [t, n]


## A theme's sounds, and its style of the song that plays, read ahead of time.
func want_theme(t: int) -> void:
	if not Packs.want(Packs.theme_pack(t)):
		if song >= 0 and playing():
			ask(song, t)
		return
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


func play(n: String, vol := 1.0, pitch := 1.0, pan := 0.0) -> void:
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
	p.bus = "Sfx"
	if absf(pan) > 0.15:
		var best := 0
		for k in PANS.size():
			if absf(PANS[k] - pan) < absf(PANS[best] - pan):
				best = k
		p.bus = "Pan%d" % best
	p.volume_db = linear_to_db(maxf(0.001, vol))
	p.pitch_scale = pitch
	p.play()


## The hum of a banked OVERDRIVE, while a charged hold is on the screen (on_s: for how long): loud
## enough to notice as it starts, then low; it fades in and out.
func hum(on: bool, on_s: float) -> void:
	if hum_p == null:
		var st := _load("res://assets/sfx/charge_hum.wav") as AudioStreamWAV
		if st == null:
			return
		st = st.duplicate()
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate)
		hum_p = AudioStreamPlayer.new()
		hum_p.bus = "Sfx"
		hum_p.stream = st
		add_child(hum_p)
	var want := 0.0
	if on and not muted and not paused:
		want = lerpf(HUM[0], HUM[1], clampf((on_s - 0.4) / HUM[2], 0.0, 1.0))
	hum_v = move_toward(hum_v, want, get_process_delta_time() * 1.5)
	if hum_v <= 0.001:
		if hum_p.playing:
			hum_p.stop()
		return
	hum_p.volume_db = linear_to_db(hum_v)
	if not hum_p.playing:
		hum_p.play(randf() * 1.5)


# -- the announcer ---------------------------------------------------------------------------
func speaking() -> bool:
	return mouths[mouth].playing


## How much of the line being said is left (s).
func left() -> float:
	var m := mouths[mouth]
	return m.stream.get_length() - m.get_playback_position() if m.playing else 0.0


## Says a line now, or not at all: it cuts in on the one being said, unless that is a big one
## and this is less; nothing waits. True if it is said.
func say(line: String, force := false) -> bool:
	if muted or not (settings.announcer or force) or not lines.has(line):
		return false
	var p: int = lines[line][0]
	if not force:
		if voice_t - said_at.get(line, -1000.0) < lines[line][2]:
			return false
		if speaking() and saying != "" and lines[saying][0] >= BIG and p < lines[saying][0] and left() > TAIL:
			return false
	var takes: Array = voices[line]
	var k := 0
	if line == "baketris":
		k = settings.call_take
	elif takes.size() > 1:
		k = randi() % takes.size()
		if k == last_take.get(line, -1):
			k = (k + 1) % takes.size()
	last_take[line] = k
	if takes[k] == null:
		return false
	if speaking():
		var old := mouths[mouth]
		create_tween().tween_property(old, "volume_linear", 0.0, CUT).finished.connect(old.stop)
		mouth = 1 - mouth
	var m := mouths[mouth]
	m.stop()
	m.volume_linear = 1.0
	m.stream = takes[k]
	m.play()
	saying = line
	said_at[line] = voice_t
	log_.append("say:" + line)
	return true


## The most important of these.
func say_best(these: Array) -> bool:
	var best := ""
	for l: Variant in these:
		if l != null and (best == "" or lines[l][0] > lines[best][0]):
			best = l
	return best != "" and say(best)


func hush() -> void:
	for m in mouths:
		m.stop()
	saying = ""


# -- the music -------------------------------------------------------------------------------
## The four stems of a song in a style. The base is the whole loop; the others may be a whole
## part of it (the song gone through once) and loop inside it.
func stream_of(s: int, st: int) -> Array:
	var key := [s, st]
	if loaded.has(key):
		order.erase(key)
		order.append(key)
		return loaded[key]
	var four := []
	for k in STEMS.size():
		var o := _load(Songs.path(s, st, k)) as AudioStreamOggVorbis
		if o == null:
			return []
		o.loop = true
		four.append(o)
	loaded[key] = four
	order.append(key)
	while order.size() > KEEP:
		loaded.erase(order.pop_front())
	return four


## Asks for a song in a style to be read off the main thread. Several may be on their way at
## once (the style to cross to, and a cycle's next one behind it): each is its own request.
const ASKS_KEPT := 4
func ask(s: int, st: int) -> void:
	var key := [s, st]
	if loaded.has(key) or asked.has(key) or not Packs.want(Packs.music_pack(s, st)):
		return
	asked.append(key)
	for k in STEMS.size():
		ResourceLoader.load_threaded_request(Songs.path(s, st, k))
	while asked.size() > ASKS_KEPT:                # an old one nobody took up: let it go once it is read
		var old: Array = asked[0]
		if not _arrived(old):
			break
		asked.pop_front()
		for k in STEMS.size():
			ResourceLoader.load_threaded_get(Songs.path(old[0], old[1], k))


func _arrived(key: Array) -> bool:
	for k in STEMS.size():
		if ResourceLoader.load_threaded_get_status(Songs.path(key[0], key[1], k)) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	return true


## In memory yet? Asks for it if nobody has.
func ready_(s: int, st: int) -> bool:
	var key := [s, st]
	if loaded.has(key):
		return true
	if not asked.has(key):
		ask(s, st)
		return false
	if not _arrived(key):
		return false
	for k in STEMS.size():
		keep.append(ResourceLoader.load_threaded_get(Songs.path(s, st, k)))      # held until stream_of takes them up
	asked.erase(key)
	stream_of(s, st)
	keep.clear()
	return true


func start_song(i: int) -> void:
	stop_music()
	song_waiting = -1
	var st := theme
	var m := Packs.music_pack(i, st)
	if not Packs.want(m):                            # a browser: that style of it is on its way
		if not Packs.failed(m):
			song_waiting = i
			song = i
			return
		st = 0                                       # it could not be fetched: the one in the core
		i = 0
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
	style = st
	next_style = -1
	xf = 1.0
	paused = false
	_put(deck, stream_of(i, style), 0.0)
	if st != theme:
		cross_to(theme)


## Plays four stems on a deck from a place in the song, the layers as they are now, all four
## starting in the same mix: they run in step from there.
func _put(d: int, four: Array, pos: float) -> void:
	on_deck[d] = four if four else null
	if not four:
		return
	deck_vol[d] = 1.0 if xf >= 1.0 else 0.0
	AudioServer.lock()
	for k in STEMS.size():
		var p: AudioStreamPlayer = decks[d][k]
		p.stream = four[k]
		p.volume_linear = deck_vol[d] * layer_gain[k]
		p.play(fposmod(pos, four[k].get_length()))
		p.stream_paused = paused
	AudioServer.unlock()


func _stop_deck(d: int) -> void:
	for p: AudioStreamPlayer in decks[d]:
		p.stop()
		p.stream_paused = false
	on_deck[d] = null


func _deck_levels(d: int) -> void:
	for k in STEMS.size():
		decks[d][k].volume_linear = deck_vol[d] * layer_gain[k]


func place() -> float:
	return decks[deck][0].get_playback_position()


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
	var four := stream_of(song, st)
	if not four:
		return
	var other := 1 - deck
	_stop_deck(other)
	# no mixing between reading the place and starting the others from it
	AudioServer.lock()
	# (the place it tells is ahead of what it has played by its resampler's buffer)
	var pos := fposmod(place() - RESAMPLE, four[0].get_length())
	deck = other
	xf = 0.0
	_put(other, four, pos)
	AudioServer.unlock()
	style = st


## A browser: something it wants to play is still being fetched.
func waiting() -> bool:
	return song_waiting >= 0 or sfx_waiting >= 0 or (next_style >= 0 and song >= 0 and not Packs.here(Packs.music_pack(song, next_style)))


func playing() -> bool:
	return on_deck[deck] != null and (decks[deck][0].playing or paused)


func stop_music() -> void:
	song_waiting = -1
	for d in 2:
		_stop_deck(d)
		deck_vol[d] = 1.0
	next_style = -1
	xf = 1.0
	beat = 0.0
	paused = false


func stop_all() -> void:
	stop_music()
	hush()
	for p in players:
		p.stop()


func _exit_tree() -> void:
	Packs.hold = Callable()
	stop_all()
	for d: Array in decks:
		for p: AudioStreamPlayer in d:
			p.stream = null
	loaded.clear()
	for key: Array in asked:                   # a load still running: let it finish
		for k in STEMS.size():
			ResourceLoader.load_threaded_get(Songs.path(key[0], key[1], k))
	asked.clear()


func pause_music(on: bool) -> void:
	hold_paused = on
	paused = on and on_deck[deck] != null
	AudioServer.lock()
	for d in 2:
		if on_deck[d] != null:
			for p: AudioStreamPlayer in decks[d]:
				p.stream_paused = on
	AudioServer.unlock()


## Seconds to the next bar line of the song (0 when none plays).
func to_bar() -> float:
	if song < 0 or on_deck[deck] == null or paused or not decks[deck][0].playing:
		return 0.0
	var bl := bar_len()
	# (a browser mixes the music well ahead, project.godot's output_latency.web: what is heard is behind)
	var heard := place() + AudioServer.get_time_since_last_mix() - (AudioServer.get_output_latency() if OS.has_feature("web") else 0.0)
	return bl - fposmod(heard, bl)


func bar_len() -> float:
	return (stream_of(song, style)[0] as AudioStream).get_length() / Songs.bars(song)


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
	voice_t += dt
	if song_waiting >= 0 and (Packs.want(Packs.music_pack(song_waiting, theme)) or Packs.failed(Packs.music_pack(song_waiting, theme))):
		var hp := hold_paused
		start_song(song_waiting)
		pause_music(hp)
	if sfx_waiting >= 0 and Packs.want(Packs.theme_pack(sfx_waiting)):
		var d := sfx_set(sfx_waiting)
		for n: String in SFX:
			sfx[n] = d[n]
		sfx_waiting = -1
	boom_t = maxf(0.0, boom_t - dt)
	if on_deck[deck] != null and not paused and decks[deck][0].playing:
		var pos := place() + AudioServer.get_time_since_last_mix()
		if pos < last_pos - 1.0:
			loops += 1
			if cycle and loops >= 2 and Songs.count() > 1:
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
				_deck_levels(deck)
				if xf < 1.0:
					_deck_levels(1 - deck)
		if xf < 1.0:
			xf = minf(1.0, xf + dt / XFADE)
			deck_vol[deck] = sin(xf * PI * 0.5)
			deck_vol[1 - deck] = cos(xf * PI * 0.5)
			_deck_levels(deck)
			_deck_levels(1 - deck)
			if xf >= 1.0:
				_stop_deck(1 - deck)
	else:
		beat = 0.0
		if next_style >= 0 and paused and ready_(song, next_style):
			_cross()
	var target := 1.0
	if speaking():
		target = DUCK_VOICE
	elif boom_t > 0:
		target = DUCK_BOOM
	duck = move_toward(duck, target, dt * (9.0 if target < duck else 1.6))
	_music_level()


func _music_level() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), db(settings.vol_music / 10.0) + linear_to_db(duck))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), db(settings.vol_sfx / 10.0) + (linear_to_db(DUCK_SFX) if speaking() else 0.0))


func boom(s := 1.2) -> void:
	boom_t = maxf(boom_t, s)
