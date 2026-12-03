class_name Songs
extends RefCounted
## The songs (tools/music/songs.py made them): file, title, bars in the loop, beats a bar.
## KOROBEINIKI (folk); VICTORY LAP and UNDERTOW were written for the game (1.5).

const LIST := [
	["korobeiniki", "KOROBEINIKI", 16, 4],
	["victory_lap", "VICTORY LAP", 24, 2],
	["undertow", "UNDERTOW", 16, 4],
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
