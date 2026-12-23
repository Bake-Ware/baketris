class_name AudioDirector
extends Node
## Sound: the sfx, the announcer on its own bus (hot, and the music ducks hard under it),
## and the music (music_player.gd): a song played live in the theme's style. Its base always
## as it is, the energy only adding parts (bassline, second rhythm part, lead) on bar lines;
## a new theme's style comes in over the old, at the same place, on a bar line too.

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
const KEEP := 4                          # this many themes' sounds stay loaded, and songs
const VOICE_DB := 4.0                    # the announcer's bus over the rest
const DUCK_VOICE := 0.22                 # the music's level under the announcer (-13 dB)
const DUCK_SFX := 0.72
const DUCK_BOOM := 0.30

var settings: Settings
var lines := {}                          # LINES, and the table's numbered ones (match_1, round3...)
var sfx := {}
var sfx_sets := {}                       # theme -> its ten; a few kept
var sfx_order: Array = []
var sfx_tasks := {}                      # theme -> [the job reading them, what it fills]
var sfx_waiting := -1                     # a browser: the theme whose sounds are on their way
var voices := {}
var players: Array[AudioStreamPlayer] = []
var next_p := 0
var mouths: Array[AudioStreamPlayer] = []  # two: the line being said, and the one it cut fading
var mouth := 0
var saying := ""                         # the line being said
var said_at := {}                        # line -> when (s)
var last_take := {}
var voice_t := 0.0
var music: MusicPlayer
var ids := {}                            # song -> the player's number for it
var paused := false
var song := -1
var theme := 0
var style: int:                          # the theme whose style plays
	get: return int(music.ask(MusicPlayer.STYLE))
var next_style: int:                     # one on its way (-1: none): it comes in at the next bar line, or at once
	get: return int(music.ask(MusicPlayer.NEXT))
var want_layers := 0:                    # the energy step: how many added parts
	set(v):
		if v != want_layers:
			want_layers = v
			music.ask(MusicPlayer.WANT, v)
var duck := 1.0
var boom_t := 0.0
var cycle := false                       # another song after this one has gone round
var loops: int:
	get: return int(music.ask(MusicPlayer.LOOPS))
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
	music = MusicPlayer.new()
	add_child(music)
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
	for t: int in sfx_sets:
		if (sfx_sets[t] as Dictionary).is_empty() and Packs.theme_pack(t) == n:
			return true
	return false


static func _load(path: String) -> AudioStream:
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
	var p := "res://assets/sfx/t%d_%s.wav" % [t, n]
	if t >= More.FIRST and not ResourceLoader.exists(p):   # (still to be made)
		return "res://assets/sfx/t0_%s.wav" % n
	return p


## A theme's sounds, read ahead of time: on a thread, and as a pressing job. Never ResourceLoader's own threaded loading: its jobs share the
## few places for unpressing ones (one of a 4-core machine's threads, two of 8) with the themes being put together, and such a theme may be
## waiting for the main thread (Themes.shader). The main thread waiting for the sounds then waited for ever.
func want_theme(t: int) -> void:
	if not Packs.want(Packs.theme_pack(t)):
		return
	if not sfx_sets.has(t):
		var into := {}
		sfx_tasks[t] = [WorkerThreadPool.add_task(_read_sfx.bind(t, into), true), into]
		sfx_sets[t] = {}                  # asked for
		sfx_order.append(t)


static func _read_sfx(t: int, into: Dictionary) -> void:
	for n: String in SFX:
		into[n] = _load(sfx_path(t, n))


## What want_theme asked for, waited for if need be.
func _sfx_read(t: int) -> Dictionary:
	var a: Array = sfx_tasks[t]
	sfx_tasks.erase(t)
	WorkerThreadPool.wait_for_task_completion(a[0])
	return a[1]


func sfx_set(t: int) -> Dictionary:
	var d: Dictionary = sfx_sets.get(t, {})
	if d.is_empty():
		if sfx_tasks.has(t):
			d = _sfx_read(t)
		else:
			_read_sfx(t, d)
		sfx_sets[t] = d
	sfx_order.erase(t)
	sfx_order.append(t)
	while sfx_order.size() > KEEP:
		var old: int = sfx_order.pop_front()
		if sfx_tasks.has(old):            # still being read: let it come
			_sfx_read(old)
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
func start_song(i: int) -> void:
	paused = false
	want_layers = 0
	beat = 0.0
	song = i
	if not music.works():
		return
	if not ids.has(i):
		var id := music.give(MusicPlayer.MIDI, Songs.bytes(i))
		if id <= 0:
			push_warning("%s: %s" % [Songs.title(i), music.text(MusicPlayer.ERROR)])
			stop_music()
			return
		ids[i] = id
	music.ask(MusicPlayer.PLAY, ids[i], theme)
	for k: int in ids.keys():
		if ids.size() > KEEP and k != i and music.ask(MusicPlayer.FORGET, ids[k]) > 0.0:
			ids.erase(k)


## A song that has changed or gone: not to be played from memory.
func forget(i: int) -> void:
	if song == i:
		stop_music()
		song = -1
	if ids.has(i):
		music.ask(MusicPlayer.FORGET, ids[i])
		ids.erase(i)


## The song that plays has another number now (one listened to, and kept).
func adopt(from: int, to: int) -> void:
	if ids.has(from):
		ids[to] = ids[from]
		ids.erase(from)
	if song == from:
		song = to


## Where the song is (s).
func place() -> float:
	return music.ask(MusicPlayer.POS)


## To another style of the song that plays, at the same place in it.
func cross_to(st: int, now := false) -> void:
	if song >= 0 and playing() and (st != style or next_style >= 0):
		music.ask(MusicPlayer.CROSS, st, float(now))


## A browser: something it wants to play is still being fetched.
func waiting() -> bool:
	return sfx_waiting >= 0


func playing() -> bool:
	return music.ask(MusicPlayer.PLAYING) > 0.0


func stop_music() -> void:
	music.ask(MusicPlayer.STOP)
	beat = 0.0
	paused = false


func stop_all() -> void:
	stop_music()
	hush()
	for p in players:
		p.stop()


func _exit_tree() -> void:
	for t: int in sfx_tasks.keys():
		_sfx_read(t)
	Packs.hold = Callable()
	stop_all()


func pause_music(on: bool) -> void:
	paused = on and playing()
	music.ask(MusicPlayer.PAUSE, float(on))


## Seconds to the next bar line of the song (0 when none plays).
func to_bar() -> float:
	if song < 0 or paused or not playing():
		return 0.0
	var left := music.ask(MusicPlayer.TO_BAR) - music.since_mix()
	return left if left > 0.0 else left + bar_len()


func bar_len() -> float:
	return music.ask(MusicPlayer.BAR_LEN)


func _process(dt: float) -> void:
	voice_t += dt
	if sfx_waiting >= 0 and Packs.want(Packs.theme_pack(sfx_waiting)):
		var d := sfx_set(sfx_waiting)
		for n: String in SFX:
			sfx[n] = d[n]
		sfx_waiting = -1
	boom_t = maxf(0.0, boom_t - dt)
	var bl := music.ask(MusicPlayer.BEAT_LEN)
	if bl > 0.0 and not paused and playing():
		var all := Songs.all()
		if cycle and all.size() > 1 and loops >= (2 if music.ask(MusicPlayer.LEN) < 100.0 else 1):
			start_song(all[(all.find(song) + 1) % all.size()])
			return
		beat = exp(-fposmod(music.ask(MusicPlayer.SINCE_BEAT) + music.since_mix() - AudioServer.get_output_latency(), bl) / bl * 4.5)
	else:
		beat = 0.0
	var target := 1.0
	if speaking():
		target = DUCK_VOICE
	elif boom_t > 0:
		target = DUCK_BOOM
	duck = move_toward(duck, target, dt * (9.0 if target < duck else 1.6))
	_music_level()


func _music_level() -> void:
	var m := db(settings.vol_music / 10.0) + linear_to_db(duck)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), m)
	music.level(m + db(settings.vol_master / 10.0))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), db(settings.vol_sfx / 10.0) + (linear_to_db(DUCK_SFX) if speaking() else 0.0))


func boom(s := 1.2) -> void:
	boom_t = maxf(boom_t, s)
