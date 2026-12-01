class_name Songs
extends RefCounted
## The songs (tools/music/songs.py made them): file, title, bars in the loop, beats a bar.

const LIST := [
	["korobeiniki", "KOROBEINIKI", 16, 4],
	["mountain_king", "MOUNTAIN KING", 16, 4],
	["minuet", "MINUET IN G", 32, 3],
	["ode_to_joy", "ODE TO JOY", 32, 4],
	["drunken_sailor", "DRUNKEN SAILOR", 16, 4],
	["can_can", "CAN-CAN", 16, 4],
	["rondo", "RONDO ALLA TURCA", 16, 4],
	["fur_elise", "FÜR ELISE", 16, 3],
	["swan_lake", "SWAN LAKE", 16, 4],
	["entertainer", "THE ENTERTAINER", 16, 4],
	["greensleeves", "GREENSLEEVES", 16, 2],
	["washerwoman", "IRISH WASHERWOMAN", 16, 2],
]
const STEMS := ["base", "bass2", "gtr2", "lead"]
## The themes' music styles, by theme (directories of assets/music).
const STYLES := ["garage", "neon", "forge", "glacier", "voxel", "toybox", "abyss", "paper", "clockwork", "circuit", "temple", "bakery", "cosmos",
	"storm", "pinball", "hive", "garden", "disco", "cathedral", "desert",
	"bit8", "bit16", "bit32", "bit64", "dotlcd",
	"tui", "nixie", "comic", "clay", "studs",
	"kaiju", "retro", "desk", "toon", "squig",
	"invent", "video", "fuzzy", "marbles", "blacksun",
	"oils", "fractal", "planck", "amoeba", "jewels",
	"zombies", "dino", "alien", "deco", "cyber",
	"glitch", "eink", "cards", "quantum", "chat",
	"memes", "popcorn", "christmas", "halloween", "newyear",
	"lunar", "summer", "witch", "holo", "scribbles"]

static func count() -> int:
	return LIST.size()

static func file(i: int) -> String:
	return LIST[i][0]

static func title(i: int) -> String:
	return LIST[i][1]

static func bars(i: int) -> int:
	return LIST[i][2]

static func beats(i: int) -> int:
	return LIST[i][3]

static func path(song: int, style: int, stem: int) -> String:
	return "res://assets/music/%s/%s_%s.ogg" % [STYLES[style], LIST[song][0], STEMS[stem]]
