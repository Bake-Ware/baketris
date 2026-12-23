class_name World
extends RefCounted
## What the world round the well knows about the game: BoardView writes it each frame, the themes' own
## ticks read it (and every shader through the globals mood, boom_uv, boom_at, piece_at). All of it is
## smoothed: nothing here jumps but the blast.

static var time := 0.0
static var dt := 0.016             # this frame's, of the same clock
static var heat_t := 0.0          # the energy step, summed over the clock: a speed that follows it is
                                  # time * a + heat_t * b, never time * (a + b * heat) (common.gdshaderinc)
static var danger_t := 0.0        # the same of danger
static var danger := 0.0          # 0..1: how near the top the stack is (from 11 rows up to 18)
static var height := 0.0          # 0..1: how high the stack is
static var level := 0.0           # 0..1: level 1 to 15
static var energy := 0.0          # the meter, 0..1
static var drive := 0.0           # 0..1: OVERDRIVE
static var boom := 0.0            # a blast: 1 as it goes off, gone in about a second
static var boom_t := 99.0         # s since the last one
static var boom_side := 1.0       # which way it knocked the place
static var clear := 0.0           # a clear: 0.25 a row, gone in half a second
static var clear_t := 99.0
static var clear_y := 0.0         # ... where, its middle, and how many rows (0: not in one well alone)
static var clear_n := 0
static var hush := 0.0            # the held breath before a blast
static var land := 0.0            # a hard drop, gone in a quarter of a second
static var smash_t := 99.0        # s since a smash came through
static var piece_x := 0.0         # where the falling piece is, -5..5
static var piece_y := 10.0
static var piece_col := Color.WHITE
static var over := 0.0            # the game is lost: the lights go down
static var blasts := 0            # 4-line blasts this game
static var best := 0              # the best score there is in this mode
static var best_text := ""
static var score := 0
static var lines := 0             # rows gone this game
static var tall := false         # the screen is upright
static var flash := 1.0         # how bright what flashes may be (REDUCE FLASHES)
static var playing := false       # a person's game is on (not the menus' demo)


static func reset() -> void:
	danger = 0.0
	height = 0.0
	boom = 0.0
	boom_t = 99.0
	clear = 0.0
	clear_t = 99.0
	hush = 0.0
	land = 0.0
	smash_t = 99.0
	over = 0.0
	blasts = 0
