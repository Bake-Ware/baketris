class_name Settings
extends RefCounted
## The settings and the bests, in the game's own user dir (user://baketris.json).

const PATH := "user://baketris.json"
const ARRS := [0, 8, 16, 25, 33, 50, 66, 83, 100]
const SDFS := [5, 10, 20, 40, 41]
const SCALES := [0.5, 0.6, 0.7, 0.8, 0.9, 1.0]     # RENDER SCALE's fixed steps (AUTO picks among them)
const RATES := [60, 90, 120]
const SHUFFLE := 100               # a song setting past the songs: these (SHUFFLE no longer offered: a saved one is CYCLE)
const CYCLE := 101
const MUSIC_OFF := 102             # (a player's own song: Songs.OWN and up; in the file as "own_song", which 1.9.0 passes over)

var path := PATH
var das := 150
var arr_i := 4
var sdf_i := 2
var ghost := true
var up_drop := true                # d-pad up (and stick up) drops, as the pad mapping has it
var shake := 3                     # OFF, LOW, MEDIUM, FULL
var calm_flash := false            # REDUCE FLASHES
var tilt := true                   # a phone: the picture leans with it
var haptics := true
var energy := true
var smash_all := false             # the smash in Marathon / Sprint / Ultra too
var mode := 3                      # the mode last played
var start_level := 1               # Marathon's
var theme := 0                     # the picked theme
var theme_cycle := 2               # ThemeCycle's OFF, EACH_GAME, EVERY_10 (since 1.6.1 every ten lines...)
var theme_shuffle := true          # ... in a shuffled order
var cycle_from := 0                # 0 all, 1 the favourites, 2... a group
var favs: Array = []               # the favourite themes
var theme_at := 0                  # where the cycle has got to
var song := 0
var vol_master := 10
var vol_music := 7
var vol_sfx := 8
var announcer := true
var vol_voice := 10
var call_take := 0                 # which BAKETRIS call: A, B, C
var touch_pad := false             # a touch screen: the on-screen pad, not the finger
var graphics := 0                  # a phone's: FULL, LIGHT
var render_scale := 0              # AUTO, then SCALES
var fps := 0                       # 60, 90, 120 (what the screen offers)
var screen := 0                    # a phone: PORTRAIT, LANDSCAPE, AUTO
var drag_speed := 10               # ... and how far the finger moves a column (10: a block's width)
var touch_tips := 0                # games begun with the grab tip shown (main.TOUCH_TIPS: no more)
var window := 0                    # a desktop's: FULLSCREEN, WINDOWED
var mp_rounds := 3                 # VERSUS: rounds to win the match
var mp_reach := 0                  # BLAST REACH: NEIGHBOURS, EVERYONE, OFF
var mp_minutes := 3                # SCORE ATTACK's length
var mp_slots: Array = []           # the join screen's CPU slots as they were left: [kind, level] each
var bests := [0, 0, 0, 0, 0]       # score; Sprint: ms
var save_fails := 0

const KEYS := ["das", "arr_i", "sdf_i", "ghost", "up_drop", "shake", "calm_flash", "tilt", "haptics", "energy", "smash_all", "mode", "start_level", "theme", "theme_cycle", "theme_shuffle", "cycle_from", "theme_at", "song",
	"vol_master", "vol_music", "vol_sfx", "announcer", "vol_voice", "call_take", "mp_rounds", "mp_reach", "mp_minutes", "touch_pad", "drag_speed", "touch_tips", "screen", "graphics", "render_scale", "fps", "window"]
static var RANGES := {"das": [40, 300], "arr_i": [0, 8], "sdf_i": [0, 4], "shake": [0, 3], "theme": [0, Themes.COUNT - 1], "theme_cycle": [0, 2], "cycle_from": [0, Themes.GROUPS.size() + 1], "theme_at": [0, Themes.COUNT - 1], "song": [0, 102], "mode": [0, 6], "start_level": [1, 20],
	"vol_master": [0, 10], "vol_music": [0, 10], "vol_sfx": [0, 10], "vol_voice": [1, 10], "call_take": [0, 2], "mp_rounds": [1, 9], "mp_reach": [0, 2], "mp_minutes": [1, 10], "drag_speed": [5, 20], "touch_tips": [0, 9], "screen": [0, 2], "graphics": [0, 1], "render_scale": [0, 6], "fps": [0, 2], "window": [0, 1]}

static func song_choices() -> Array:
	return Songs.all() + [CYCLE, MUSIC_OFF]

static func song_label(i: int) -> String:
	return {CYCLE: "CYCLE", SHUFFLE: "SHUFFLE", MUSIC_OFF: "OFF"}.get(i, Songs.title(i) if Songs.has(i) else "?")

func arr() -> int:
	return ARRS[arr_i]

func sdf() -> int:
	return SDFS[sdf_i]

## The themes a cycle goes through.
func pool() -> Array:
	var p := favs.duplicate() if cycle_from == 1 else Themes.in_group(cycle_from - 2) if cycle_from >= 2 else []
	return p if p else range(Themes.COUNT)

func favourite(t: int) -> bool:
	if favs.has(t):
		favs.erase(t)
		return false
	favs.append(t)
	favs.sort()
	return true

func load_file() -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	if not d is Dictionary:
		return
	for k: String in KEYS:
		if not d.has(k):
			continue
		var v: Variant = d[k]
		if get(k) is bool:
			if v is bool:
				set(k, v)
		elif v is float or v is int:
			set(k, clampi(int(v), RANGES[k][0], RANGES[k][1]))
	if not d.has("ver") and d.get("song") is float and d.song >= 4:      # 1.1's numbers for these
		song = [SHUFFLE, CYCLE, MUSIC_OFF][clampi(int(d.song) - 4, 0, 2)]
	if not d.has("ver") or d.ver < 3:                      # before 1.3 the shake's top was 2
		shake = [0, 1, 3][clampi(shake, 0, 2)]
	if song >= Songs.count() and song < SHUFFLE:          # a song that has gone (1.5 kept one of twelve)
		song = 0
	if d.get("ver", 0) < 4 and song >= 1 and song < SHUFFLE:          # before 1.5 these were other songs, now gone
		song = 0
	if d.get("ver", 0) < 5:                                # 1.6.1: the themes cycle every ten lines, shuffled, for
		theme_cycle = ThemeCycle.EVERY_10                    # everyone once (a later change of them is kept)
		theme_shuffle = true
	if song == SHUFFLE:
		song = CYCLE
	var mine: Variant = d.get("own_song")
	if (mine is float or mine is int) and mine >= 0 and mine < 1e6 and Songs.has(Songs.OWN + int(mine)):
		song = Songs.OWN + int(mine)
	favs = []
	if d.get("favs") is Array:
		for v: Variant in d.favs:
			if (v is float or v is int) and int(v) >= 0 and int(v) < Themes.COUNT and not favs.has(int(v)):
				favs.append(int(v))
		favs.sort()
	if d.get("bests") is Array:
		for i in mini(5, d.bests.size()):
			if d.bests[i] is float or d.bests[i] is int:
				bests[i] = maxi(0, int(d.bests[i]))

func save() -> bool:
	var d := {"ver": 5, "bests": bests, "favs": favs}
	for k: String in KEYS:
		d[k] = get(k)
	if Songs.is_own(song):                                 # (1.9.0 and before read KOROBEINIKI)
		d.song = 0
		d.own_song = song - Songs.OWN
	# a file written beside it and moved over it (a crash halfway leaves the old one); in a browser
	# straight over it: the engine copies user:// to IndexedDB when a written file is closed, and a
	# move after that would not be copied (nor last a reload)
	var tmp := path if OS.has_feature("web") else path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null or not f.store_string(JSON.stringify(d, " ")):
		save_fails += 1
		return false
	f.close()
	if tmp == path:
		return true
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path)) == OK

## Takes a finished game's result; true if it is a new best.
func take(mode: int, score: int, ms: float, win: bool) -> bool:
	if mode == Rules.SPRINT:
		if not win or (bests[1] != 0 and int(ms) >= bests[1]):
			return false
		bests[1] = int(ms)
	else:
		if score <= bests[mode]:
			return false
		bests[mode] = score
	save()
	return true
