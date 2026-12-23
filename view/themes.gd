class_name Themes
extends RefCounted
## Ninety-four themes (the first twenty here, in themes_more.gd and themes_new.gd, up to 64 in themes_b1.gd on, from 65 on a script each in
## view/more/, with their tables in more.gd), each its own block shape and material, lights, sky, surroundings, motes,
## particles, well and UI. build() makes one under a Node3D; the shaders follow the
## global uniforms heat (the energy), beat and armed.

const COUNT := 94
static var NAMES: Array = OLD_NAMES + More.col("name")
const OLD_NAMES := ["GARAGE", "NEON", "FORGE", "GLACIER", "VOXEL TUBE", "TOYBOX",
	"ABYSS", "PAPER", "CLOCKWORK", "CIRCUIT", "TEMPLE", "BAKERY", "COSMOS",
	"STORM", "PINBALL", "HIVE", "GARDEN", "DISCO", "CATHEDRAL", "DESERT",
	"8-BIT", "16-BIT", "32-BIT", "64-BIT", "DOT LCD",
	"TERMINAL", "NIXIE", "COMIC", "CLAY", "STUDS",
	"KAIJU", "RETROWAVE", "DESKTOP", "TOON", "SQUIGGLE",
	"INVENTOR", "VIDEO HOUR", "FUZZY", "MARBLES", "BLACK SUN",
	"OILS", "FRACTAL", "PLANCK", "AMOEBA", "JEWELS",
	"ZOMBIES", "PREHISTORY", "ALIEN WORLD", "METROPOLIS", "CYBERPUNK",
	"GLITCH", "E-INK", "CARDS", "QUANTUM", "CHAT",
	"MEMES", "POPCORN", "CHRISTMAS", "HALLOWEEN", "NEW YEAR",
	"LUNAR NEW YEAR", "SUMMER", "WITCHCRAFT", "HOLOGRAM", "SCRIBBLES"]
# how blocks of a colour that touch are joined (Joins): F they melt into one body, P each piece is one
# solid thing and stays apart from its neighbours, C every block by itself
static var JOIN: Array = OLD_JOIN + More.col("join")
const OLD_JOIN := [P, P, F, F, C, P,          # GARAGE NEON FORGE GLACIER VOXEL TUBE TOYBOX
	F, P, P, F, P, P, P,                  # ABYSS PAPER CLOCKWORK CIRCUIT TEMPLE BAKERY COSMOS
	P, C, C, F, C, P, F,                  # STORM PINBALL HIVE GARDEN DISCO CATHEDRAL DESERT
	C, C, C, P, C,                        # 8-BIT 16-BIT 32-BIT 64-BIT DOT LCD
	C, C, P, F, P,                        # TERMINAL NIXIE COMIC CLAY STUDS
	P, P, P, P, P,                        # KAIJU RETROWAVE DESKTOP TOON SQUIGGLE
	P, P, F, C, F,                        # INVENTOR VIDEO HOUR FUZZY MARBLES BLACK SUN
	F, F, P, F, C,                        # OILS FRACTAL PLANCK AMOEBA JEWELS
	F, P, F, P, P,                        # ZOMBIES PREHISTORY ALIEN WORLD METROPOLIS CYBERPUNK
	C, C, C, F, P,                        # GLITCH E-INK CARDS QUANTUM CHAT
	C, C, P, C, P,                        # MEMES POPCORN CHRISTMAS HALLOWEEN NEW YEAR
	P, P, F, P, P]                        # LUNAR NEW YEAR SUMMER WITCHCRAFT HOLOGRAM SCRIBBLES
const F := Joins.FUSE
const P := Joins.PIECE
const C := Joins.CELLS
# the picker's groups: new ones at the end only (settings keep the number)
const GROUPS := ["MACHINES", "PAGES & PAINT", "MATERIALS", "PLACES", "SCIENCE", "SCREENS", "CREATURES & NIGHT", "PLAY & PARTY", "SEASONS", "NEW IN 2.1"]
const NEWEST := 9                  # this one is not a kind: the last to come, each in its own group as well
static var GROUP: Array = OLD_GROUP + More.col("group")
const OLD_GROUP := [3, 5, 2, 2, 0, 7,
	3, 1, 2, 0, 3, 7, 4,
	3, 7, 2, 3, 5, 3, 3,
	0, 0, 0, 0, 0,
	0, 0, 1, 1, 7,
	6, 5, 0, 1, 5,
	1, 5, 2, 2, 6,
	1, 4, 4, 4, 2,
	6, 6, 3, 3, 5,
	5, 1, 7, 4, 5,
	5, 7, 8, 8, 8,
	8, 8, 6, 5, 1]
# I O T S Z J L
static var PALETTES: Array = OLD_PALETTES + More.col("pal")
const OLD_PALETTES := [
	["b53560", "3f86b5", "dda21c", "2e9d88", "7550a8", "86a632", "d2501c"],
	["ff2f9e", "2fa8ff", "ffbe24", "18ffc4", "9c4cff", "9aff2c", "ff5526"],
	["ff3a78", "2a78ff", "ffb818", "18e0a8", "9a3cff", "a4f020", "ff4410"],
	["ff4fb0", "2f9fff", "ffc030", "20e8c0", "8a50ff", "98e830", "ff5a30"],
	["ff3f9f", "3f9fff", "ffcf2f", "2fefbf", "9f5fff", "9fef2f", "ff5f2f"],
	["e0588f", "3f93d4", "f0b02c", "36ad95", "8460c0", "8dbb3c", "e2592f"],
	["ff4f9a", "3f9cff", "ffc23a", "1fe0c0", "a05cff", "a8f03c", "ff6a3a"],
	["c9446e", "3a78a8", "d99a22", "2a8f7c", "7656a0", "7a9a34", "cf4a26"],
	["c43f6a", "2f7fc0", "f0b429", "23a08c", "7f4fb8", "8aae2c", "e0531c"],
	["ff3d8f", "2c95ff", "ffc021", "14d8b0", "9550ff", "93e02a", "ff5a22"],
	["e8467f", "3c9be0", "f2b52a", "2cc9a0", "9a66e0", "a4d42e", "f0622a"],
	["f06a9c", "4fa8e0", "f5c542", "3cc0a0", "a070d0", "9ccc44", "e8582c"],
	["ff3a90", "2f8fff", "ffbe1e", "12e0b8", "9a48ff", "98f028", "ff5420"],
	["e0407c", "3f8fd8", "e8b02c", "1fae94", "7f5cc8", "8fbf30", "e2581c"],
	["ff3f8f", "2f9cff", "ffc81e", "18dcb0", "9a50ff", "90e82a", "ff5a20"],
	["c8186e", "3fa0e8", "ffcf2a", "20c4a4", "9058d8", "a0d82c", "ff8a1c"],
	["e8245c", "2f6cff", "ffb40c", "4ecab4", "b85cf0", "5cb81e", "ff4a14"],
	["ff3fa0", "2fa4ff", "ffc424", "14e4c0", "a04cff", "9cf02c", "ff5c24"],
	["ff4a86", "3f8cff", "ffc02c", "20d8a8", "9858ff", "94e034", "ff5a22"],
	["e08a90", "5c78b8", "dca02c", "f0e8d8", "4a3e58", "8c9440", "b0401c"],
	["f83888", "3878f8", "f8b800", "00d8a8", "9850f8", "88d818", "f85820"],
	["e83c8c", "3c88e8", "f0b028", "20c8a0", "8c50e0", "90cc30", "f06028"],
	["d84080", "3c80c8", "d8a030", "2cb090", "8858c8", "88b038", "d85c30"],
	["ff4a9a", "2f8cff", "ffc81e", "14d8a8", "9a58ff", "8ee02a", "ff6424"],
	["4a6a20", "2a5a3a", "8a8a20", "1f6a4a", "3a4a2a", "6a9a20", "7a7a3a"],
	["ff5090", "40a0ff", "ffd040", "30e8b0", "b070ff", "a0f040", "ff7030"],
	["d81890", "4a8aff", "ffb03a", "40d8a8", "a070ff", "b0d83c", "ff7e18"],
	["f02878", "2080f0", "ffc400", "00c8a0", "8a40e8", "88d400", "ff4a14"],
	["e0507a", "4a86c8", "ecb03a", "3aa890", "8a62b8", "92b844", "e0623a"],
	["e8408a", "2a6ad8", "f4c820", "18a890", "8a4ac0", "8cc820", "e8501c"],
	["e8447e", "4a90d8", "f0b030", "30c0a0", "9060d0", "9cc838", "f0602c"],
	["ff2a90", "2a90ff", "ffc428", "10e0c8", "a040ff", "90f030", "ff5a28"],
	["c82878", "2a9cf0", "d8a818", "18a088", "b050d8", "78a818", "d85020"],
	["ff4a88", "3a9aff", "ffc82a", "1ad8a8", "9a5aff", "9ae030", "ff642a"],
	["ff6aa8", "4aa0ff", "ffb41c", "3ad8b8", "a070f0", "58c82a", "ff8050"],
	["b03a5a", "2f86c4", "c88a20", "2a8070", "9a4ea2", "7a8a2a", "c0501c"],
	["ff2f88", "2f90ff", "ffd020", "14e0a8", "a04aff", "a0f02a", "ff5a20"],
	["f05a98", "4aa0e8", "f8c43a", "3cc8a0", "9a70e0", "a0d848", "f4703a"],
	["e8408a", "3a8ae8", "f4b428", "1cb898", "8a50d8", "8cc82c", "f05c24"],
	["ff4a90", "4aa8ff", "ffd040", "2ae8b8", "b070ff", "a8f040", "ff7030"],
	["d8487e", "2f86c4", "e8b02c", "2c9c88", "9a50a8", "88a82c", "d85a28"],
	["ff3a98", "3a98ff", "ffc838", "18e0c0", "9a50ff", "98e838", "ff6030"],
	["ff5a9a", "5aa0ff", "ffc84a", "3ae8b8", "b070ff", "a8f050", "ff7a3a"],
	["d04a86", "2a98f0", "d8a830", "2a9a80", "b05ae0", "88a838", "d8683a"],
	["ff3a8a", "3a8aff", "ffc030", "14d898", "a04aff", "90e030", "ff4a24"],
	["c8487a", "5a88b8", "ffbe38", "4aa088", "8a68b0", "5e9c1c", "c8602c"],
	["d0587e", "4a88b8", "dca838", "3a9c88", "8a68b8", "94a83c", "d8682c"],
	["ff4aa8", "4a9aff", "ffc848", "2affc0", "a860ff", "a0f048", "ff7040"],
	["c8306a", "2a70b8", "ffd23a", "1a9a80", "7a48a8", "64a81c", "ee4a12"],
	["ff2a7a", "2a9aff", "ffc020", "10e8b8", "a040ff", "a0f020", "ff5a1a"],
	["ff2a78", "2a98ff", "ffd020", "14ffc0", "a848ff", "a0ff28", "ff6a20"],
	["505050", "303030", "707070", "202020", "404040", "606060", "808080"],
	["c82850", "2860b0", "d89820", "188868", "6a40a0", "70962a", "c8481c"],
	["ff5aa8", "5aa8ff", "ffd058", "3affd0", "b478ff", "a8ff58", "ff8048"],
	["ff4a88", "3a8cff", "ffb820", "10b890", "9058f0", "60c030", "ff6a30"],
	["ff4a8a", "1aa6ff", "ffc824", "18c898", "b446ff", "80cc28", "ff6428"],
	["f0609a", "5aa0e0", "f4c040", "50c0a0", "a070d8", "a8cc50", "f07838"],
	["d8306a", "2a6ac8", "e8b030", "1a8a60", "7a48b0", "7ca82a", "d8401c"],
	["e04a90", "4a78d0", "f0b020", "2ab088", "8a48c8", "90b828", "f06a14"],
	["ff4a98", "4a9cff", "ffcc40", "2ae0b8", "a860ff", "a0e840", "ff7030"],
	["e0286a", "2a68c0", "f0b020", "18987a", "8040b0", "80a820", "e03a18"],
	["ff4a8a", "2a9af0", "ffc420", "10c8b0", "9a5ae8", "80d030", "ff6a2a"],
	["ff4a9a", "4a90ff", "ffb830", "20e890", "a050ff", "98e030", "ff6a2a"],
	["ff4a9a", "3a9aff", "ffd048", "20ffc8", "a868ff", "a0ff48", "ff7a3a"],
	["d83a78", "1f86d8", "e0a010", "10987a", "9a3cc0", "70a018", "e0501a"]]
static var UI: Array = OLD_UI + More.col("ui")
const OLD_UI := [
	{"text": "e8e0d2", "dim": "8f867a", "accent": "e8a020", "hot": "ff5a1e", "rad": 3, "panel": "14110ecc", "line": "6b5a3c"},
	{"text": "eaf4ff", "dim": "7f8ab8", "accent": "ff3fb0", "hot": "ff4a3a", "rad": 10, "panel": "0a0820c0", "line": "3f7dff"},
	{"text": "ffe9d0", "dim": "a07a62", "accent": "ff9a2a", "hot": "ff3a10", "rad": 0, "panel": "140806cc", "line": "7a2c10"},
	{"text": "f2fbff", "dim": "86a8bc", "accent": "6fe8ff", "hot": "ff6a8a", "rad": 14, "panel": "06182acc", "line": "4a90b8"},
	{"text": "d8ffe8", "dim": "5f9a86", "accent": "ffe04a", "hot": "ff4a6a", "rad": 0, "panel": "04100cdd", "line": "2fbf8f"},
	{"text": "fff6e6", "dim": "e0c4a6", "accent": "ffb84a", "hot": "e02a4a", "rad": 18, "panel": "4a3226e0", "line": "c89a68", "light": true},
	{"text": "dff8ff", "dim": "6aa0b0", "accent": "4ff0d8", "hot": "ff7a5a", "panel": "02141ccc", "line": "1f7a88", "rad": 22},
	{"text": "fff8ea", "dim": "d8c4a8", "accent": "ffd27a", "hot": "e8402c", "panel": "3a2c28e0", "line": "b8946a", "rad": 0, "light": true},
	{"text": "ffeccb", "dim": "b09468", "accent": "f0c060", "hot": "ff5a2a", "panel": "1a1108d8", "line": "a8782c", "rad": 8},
	{"text": "dcffe8", "dim": "74a886", "accent": "7dff9a", "hot": "ff6a3a", "panel": "03140bd8", "line": "2fa860", "rad": 2},
	{"text": "fbf6dc", "dim": "a8a880", "accent": "f2d060", "hot": "ff6a2a", "panel": "0d140acc", "line": "6f7a48", "rad": 0},
	{"text": "fff4e2", "dim": "e8c8a0", "accent": "ffc46a", "hot": "ff5a4a", "panel": "4a2a1ae0", "line": "d09a60", "rad": 18, "light": true},
	{"text": "f0eaff", "dim": "9a8fc8", "accent": "c8a0ff", "hot": "ff5a7a", "panel": "0a0620cc", "line": "6f5fd0", "rad": 12},
	{"text": "eaf2ff", "dim": "8a9ab4", "accent": "7fb4ff", "hot": "ff7a3a", "panel": "0a1018cc", "line": "8a5a38", "rad": 4},
	{"text": "fff2ff", "dim": "b09ad0", "accent": "ffd02a", "hot": "ff3f7a", "panel": "12062acc", "line": "c8ccd8", "rad": 24},
	{"text": "fff2d0", "dim": "c8a468", "accent": "ffc22a", "hot": "ff5a1e", "panel": "241204d8", "line": "b87a1c", "rad": 16},
	{"text": "f6ecec", "dim": "b09aa4", "accent": "ffb0a0", "hot": "ff5a3a", "panel": "140c14d4", "line": "8a5a30", "rad": 2},
	{"text": "fff0ff", "dim": "b48ac8", "accent": "ff6ad8", "hot": "ffb02a", "panel": "140420cc", "line": "d050c8", "rad": 20},
	{"text": "f2efff", "dim": "9a98b8", "accent": "c8b4ff", "hot": "ff9a4a", "panel": "0a0a16d4", "line": "6a6880", "rad": 0},
	{"text": "fff4e0", "dim": "e0c090", "accent": "ffc860", "hot": "ff5a2a", "panel": "4a2e18e0", "line": "c8965a", "rad": 3, "light": true},
	{"text": "ffffff", "dim": "8880c8", "accent": "f8d838", "hot": "f83858", "rad": 0, "panel": "04020ee0", "line": "5848c8"},
	{"text": "fff4e0", "dim": "b890c0", "accent": "ffc838", "hot": "ff5060", "rad": 6, "panel": "1a0a30e0", "line": "d89838"},
	{"text": "f0e6da", "dim": "a08c90", "accent": "ff9a3a", "hot": "ff4a2a", "rad": 0, "panel": "140e14dc", "line": "7a5c48"},
	{"text": "ffffff", "dim": "c8e0ff", "accent": "ffd83a", "hot": "ff4a5a", "rad": 20, "panel": "0a2a6ad8", "line": "ffe070"},
	{"text": "1c3418", "dim": "4a6030", "accent": "0c2410", "hot": "000000", "rad": 2, "panel": "b4c078f0", "line": "1c3418", "hud": "10280f", "out": "b4c078"},
	{"text": "c8ffd8", "dim": "4a9a6a", "accent": "50ff90", "hot": "ff6040", "rad": 0, "panel": "020a06e8", "line": "2fbf6a"},
	{"text": "ffe6cc", "dim": "a87a58", "accent": "ff9a3a", "hot": "ff4a1a", "rad": 12, "panel": "140804d8", "line": "b8863a"},
	{"text": "fffaf0", "dim": "d8c8b0", "accent": "ffd800", "hot": "ff2a1a", "rad": 0, "panel": "18102ce8", "line": "fff6e0"},
	{"text": "fff4e4", "dim": "e0c8b0", "accent": "ffc45a", "hot": "ff5a3a", "rad": 26, "panel": "3a2838e0", "line": "e8a060", "light": true},
	{"text": "ffffff", "dim": "d8dce0", "accent": "ffd020", "hot": "ff3a2a", "rad": 6, "panel": "202830e0", "line": "f4c820"},
	{"text": "f4ead8", "dim": "a89888", "accent": "ff8a3a", "hot": "ff3a1a", "rad": 2, "panel": "120c0ad8", "line": "7a5a48"},
	{"text": "ffeaff", "dim": "c08ac8", "accent": "40e8ff", "hot": "ff4ab0", "rad": 0, "panel": "1a0430d4", "line": "ff50b0"},
	{"text": "ffffff", "dim": "b8d8d8", "accent": "ffe060", "hot": "ff5050", "rad": 0, "panel": "003c40e8", "line": "c8c8c4"},
	{"text": "ffffff", "dim": "c8dcff", "accent": "ffe04a", "hot": "ff4a3a", "rad": 14, "panel": "0c2060d8", "line": "ffffff"},
	{"text": "ffffff", "dim": "e0c8f0", "accent": "ffe83a", "hot": "ff4a90", "rad": 0, "panel": "38186ce0", "line": "30e0c8"},
	{"text": "38200e", "dim": "6a4a2a", "accent": "5a2c10", "hot": "a82a10", "rad": 0, "panel": "ecd8aef0", "line": "6a4424", "hud": "38200e", "out": "f4e4c0"},
	{"text": "ffffff", "dim": "b0b0c8", "accent": "ffe030", "hot": "ff2a7a", "rad": 0, "panel": "0c0a14d8", "line": "ffe030"},
	{"text": "fff6fa", "dim": "e8c8e0", "accent": "ffd86a", "hot": "ff5a8a", "rad": 30, "panel": "4a2a5ae0", "line": "ffb0c8", "light": true},
	{"text": "fff4e0", "dim": "d8bc98", "accent": "ffc860", "hot": "ff5a3a", "rad": 24, "panel": "38200ee0", "line": "d8984a", "light": true},
	{"text": "fff2e4", "dim": "d0a890", "accent": "ffc070", "hot": "ff4a3a", "rad": 0, "panel": "140812dc", "line": "ff9a50"},
	{"text": "fff2d8", "dim": "c8b088", "accent": "ffc84a", "hot": "ff5a2a", "rad": 2, "panel": "141434dc", "line": "b8863a"},
	{"text": "eee8ff", "dim": "9a8ac8", "accent": "b890ff", "hot": "ff5aa0", "rad": 0, "panel": "0a0420d4", "line": "7a50ff"},
	{"text": "fff0d8", "dim": "a890c0", "accent": "ffc860", "hot": "ff5a8a", "rad": 30, "panel": "0c0620d4", "line": "c08a40"},
	{"text": "12302a", "dim": "3a5a50", "accent": "0c4a3a", "hot": "b02a4a", "rad": 30, "panel": "c8d8bcf0", "line": "3a6a5a", "hud": "0e2a24", "out": "dce8d0"},
	{"text": "fff0e0", "dim": "d0a0a8", "accent": "ffd070", "hot": "ff4a7a", "rad": 10, "panel": "200614dc", "line": "d8a040"},
	{"text": "e8f0d8", "dim": "90a080", "accent": "a8e050", "hot": "d83a3a", "rad": 4, "panel": "0c140cdc", "line": "5a7040"},
	{"text": "fff0d8", "dim": "d0b088", "accent": "ffc058", "hot": "ff5a1a", "rad": 6, "panel": "2a180cdc", "line": "c8a868"},
	{"text": "e8f4ff", "dim": "90a8d0", "accent": "60ffd8", "hot": "ff60c0", "rad": 26, "panel": "0a0c2cd4", "line": "3ab0b0"},
	{"text": "fff0d0", "dim": "c0a070", "accent": "f0c060", "hot": "ff6a3a", "rad": 0, "panel": "120c10e0", "line": "c89a48"},
	{"text": "e8f4ff", "dim": "8898c0", "accent": "20e0ff", "hot": "ff2a80", "rad": 0, "panel": "0a0a18d8", "line": "ff2a90"},
	{"text": "f0f0ff", "dim": "8888b0", "accent": "20ffe0", "hot": "ff2a6a", "rad": 0, "panel": "08080ee8", "line": "ff2a6a"},
	{"text": "1a1a1a", "dim": "4a4a4a", "accent": "101010", "hot": "000000", "rad": 0, "panel": "e8e8e0f4", "line": "202020", "hud": "141414", "out": "e8e8e0"},
	{"text": "fff4dc", "dim": "c0b890", "accent": "f0c860", "hot": "ff4a3a", "rad": 8, "panel": "0c2818e0", "line": "c89a48"},
	{"text": "e8f0ff", "dim": "8098d0", "accent": "80c8ff", "hot": "ff60b0", "rad": 40, "panel": "060a20d4", "line": "4a80ff"},
	{"text": "ffffff", "dim": "d0d0f0", "accent": "ffd84a", "hot": "ff4a80", "rad": 28, "panel": "28284ce0", "line": "ffffff"},
	{"text": "ffffff", "dim": "c8ccd8", "accent": "ffffff", "hot": "ff3a3a", "rad": 4, "panel": "202228e8", "line": "ffffff"},
	{"text": "fff4dc", "dim": "d8b898", "accent": "ffd050", "hot": "ff3a2a", "rad": 16, "panel": "2c0c0ce0", "line": "e8c060"},
	{"text": "f8fcff", "dim": "a8b8d8", "accent": "ffd870", "hot": "ff4a4a", "rad": 14, "panel": "0c1634dc", "line": "d8303a"},
	{"text": "fff0dc", "dim": "b898b0", "accent": "ff9a30", "hot": "c050ff", "rad": 6, "panel": "160a1adc", "line": "c8601a"},
	{"text": "fffaf0", "dim": "b0a8c8", "accent": "ffd870", "hot": "ff5a9a", "rad": 20, "panel": "0a0a1cd8", "line": "e0b858"},
	{"text": "fff0d0", "dim": "d8a888", "accent": "ffd050", "hot": "ff4a2a", "rad": 8, "panel": "30060ae0", "line": "e8b040"},
	{"text": "ffffff", "dim": "c8e8f4", "accent": "ffe050", "hot": "ff5a5a", "rad": 24, "panel": "0a4a6ad8", "line": "ffe8a0"},
	{"text": "f0e8ff", "dim": "a890c8", "accent": "b080ff", "hot": "60ff80", "rad": 10, "panel": "12081ed8", "line": "7a48c0"},
	{"text": "e0fbff", "dim": "78b0c0", "accent": "40e8ff", "hot": "ff6a9a", "rad": 2, "panel": "041418c8", "line": "30c8e8"},
	{"text": "101a5a", "dim": "4a5288", "accent": "1a2a90", "hot": "d02030", "rad": 0, "panel": "eeeee8f2", "line": "1a2a90", "hud": "101a5a", "out": "f2f2ec"}]
# what flies off: gravity, chunk size, glow, spark colour, spark gravity
static var FX: Array = OLD_FX + More.col("fx")
const OLD_FX := [
	{"grav": 30.0, "size": 0.24, "emis": 0.06, "metal": 0.6, "spark": "ffb44a", "sgrav": 24.0, "spower": 2.4},
	{"grav": 14.0, "size": 0.18, "emis": 1.6, "metal": 0.0, "spark": "7fe8ff", "sgrav": 2.0, "spower": 2.6},
	{"grav": 24.0, "size": 0.26, "emis": 0.9, "metal": 0.2, "spark": "ff7a1e", "sgrav": -7.0, "spower": 3.0},
	{"grav": 26.0, "size": 0.22, "emis": 0.30, "metal": 0.0, "spark": "d8f6ff", "sgrav": 5.0, "spower": 1.6},
	{"grav": 34.0, "size": 0.25, "emis": 0.6, "metal": 0.0, "spark": "a8ffd8", "sgrav": 0.0, "spower": 1.6},
	{"grav": 18.0, "size": 0.20, "emis": 0.05, "metal": 0.0, "spark": "fff2b8", "sgrav": 8.0, "spower": 0.9},
	{"grav": -3.0, "size": 0.20, "emis": 0.5, "metal": 0.0, "spark": "8ff8ff", "sgrav": -10.0, "spower": 1.3},
	{"grav": 9.0, "size": 0.26, "emis": 0.10, "metal": 0.0, "spark": "ffe8b0", "sgrav": 4.0, "spower": 0.8},
	{"grav": 30.0, "size": 0.22, "emis": 0.08, "metal": 0.9, "spark": "ffd070", "sgrav": 26.0, "spower": 2.2},
	{"grav": 20.0, "size": 0.18, "emis": 0.5, "metal": 0.3, "spark": "9dffb8", "sgrav": 0.0, "spower": 2.2},
	{"grav": 28.0, "size": 0.26, "emis": 0.06, "metal": 0.0, "spark": "ffe890", "sgrav": -2.0, "spower": 1.5},
	{"grav": 22.0, "size": 0.22, "emis": 0.10, "metal": 0.0, "spark": "fff0d0", "sgrav": 12.0, "spower": 0.9},
	{"grav": 0.0, "size": 0.20, "emis": 0.7, "metal": 0.2, "spark": "d8c8ff", "sgrav": 0.0, "spower": 2.4},
	{"grav": 30.0, "size": 0.22, "emis": 0.08, "metal": 0.5, "spark": "a8c8ff", "sgrav": 2.0, "spower": 2.8},
	{"grav": 26.0, "size": 0.18, "emis": 0.5, "metal": 0.3, "spark": "ffe070", "sgrav": 14.0, "spower": 2.2},
	{"grav": 12.0, "size": 0.24, "emis": 0.35, "metal": 0.0, "spark": "ffc040", "sgrav": 5.0, "spower": 1.6},
	{"grav": 5.0, "size": 0.24, "emis": 0.20, "metal": 0.0, "spark": "ffc8b8", "sgrav": -1.0, "spower": 1.3},
	{"grav": 16.0, "size": 0.17, "emis": 0.6, "metal": 0.6, "spark": "ffb0f0", "sgrav": 0.0, "spower": 2.6},
	{"grav": 26.0, "size": 0.22, "emis": 0.7, "metal": 0.0, "spark": "e0d0ff", "sgrav": -3.0, "spower": 2.0},
	{"grav": 24.0, "size": 0.22, "emis": 0.08, "metal": 0.0, "spark": "ffe0a0", "sgrav": 6.0, "spower": 0.9},
	{"grav": 26.0, "size": 0.26, "emis": 1.0, "metal": 0.0, "spark": "f8f8f8", "sgrav": 10.0, "spower": 1.4},
	{"grav": 22.0, "size": 0.22, "emis": 0.9, "metal": 0.0, "spark": "ffe890", "sgrav": 4.0, "spower": 1.6},
	{"grav": 30.0, "size": 0.28, "emis": 0.4, "metal": 0.0, "spark": "ffa850", "sgrav": 18.0, "spower": 1.8},
	{"grav": 18.0, "size": 0.26, "emis": 0.4, "metal": 0.0, "spark": "fff6b0", "sgrav": 6.0, "spower": 1.5},
	{"grav": 20.0, "size": 0.2, "emis": 0.0, "metal": 0.0, "spark": "000000", "sgrav": 8.0, "spower": 1.0},
	{"grav": 20.0, "size": 0.24, "emis": 1.0, "metal": 0.0, "spark": "80ffb0", "sgrav": 0.0, "spower": 1.6},
	{"grav": 24.0, "size": 0.2, "emis": 0.5, "metal": 0.1, "spark": "ff9a4a", "sgrav": 10.0, "spower": 2.4},
	{"grav": 24.0, "size": 0.28, "emis": 0.9, "metal": 0.0, "spark": "ffe040", "sgrav": 8.0, "spower": 1.6},
	{"grav": 24.0, "size": 0.26, "emis": 0.06, "metal": 0.0, "spark": "ffe0a8", "sgrav": 14.0, "spower": 0.8},
	{"grav": 30.0, "size": 0.24, "emis": 0.08, "metal": 0.0, "spark": "fff4c0", "sgrav": 16.0, "spower": 0.9},
	{"grav": 32.0, "size": 0.27, "emis": 0.05, "metal": 0.0, "spark": "ff9a3a", "sgrav": 6.0, "spower": 2.4},
	{"grav": 16.0, "size": 0.18, "emis": 1.1, "metal": 0.4, "spark": "ff80d0", "sgrav": 2.0, "spower": 2.2},
	{"grav": 28.0, "size": 0.24, "emis": 0.9, "metal": 0.0, "spark": "ffffff", "sgrav": 14.0, "spower": 1.2},
	{"grav": 20.0, "size": 0.24, "emis": 0.9, "metal": 0.0, "spark": "fff8c0", "sgrav": 4.0, "spower": 1.6},
	{"grav": 16.0, "size": 0.26, "emis": 0.9, "metal": 0.0, "spark": "ffe83a", "sgrav": 4.0, "spower": 1.4},
	{"grav": 10.0, "size": 0.24, "emis": 0.5, "metal": 0.0, "spark": "6a4424", "sgrav": 6.0, "spower": 0.6},
	{"grav": 24.0, "size": 0.22, "emis": 0.7, "metal": 0.1, "spark": "fff080", "sgrav": 4.0, "spower": 2.2},
	{"grav": 8.0, "size": 0.24, "emis": 0.25, "metal": 0.0, "spark": "fff0f4", "sgrav": 2.0, "spower": 0.7},
	{"grav": 30.0, "size": 0.2, "emis": 0.4, "metal": 0.0, "spark": "fff8e0", "sgrav": 14.0, "spower": 1.6},
	{"grav": -6.0, "size": 0.24, "emis": 0.7, "metal": 0.0, "spark": "ffd8a0", "sgrav": -12.0, "spower": 1.8},
	{"grav": 18.0, "size": 0.26, "emis": 0.6, "metal": 0.0, "spark": "ffe08a", "sgrav": 8.0, "spower": 1.0},
	{"grav": 0.0, "size": 0.2, "emis": 1.0, "metal": 0.0, "spark": "c8a8ff", "sgrav": 0.0, "spower": 2.2},
	{"grav": 0.0, "size": 0.18, "emis": 1.2, "metal": 0.0, "spark": "ffd890", "sgrav": 0.0, "spower": 2.6},
	{"grav": -2.0, "size": 0.22, "emis": 0.7, "metal": 0.0, "spark": "f0fff0", "sgrav": -3.0, "spower": 0.7},
	{"grav": 26.0, "size": 0.2, "emis": 0.8, "metal": 0.3, "spark": "fff0d0", "sgrav": 6.0, "spower": 2.4},
	{"grav": 26.0, "size": 0.24, "emis": 0.1, "metal": 0.0, "spark": "b0e060", "sgrav": 14.0, "spower": 1.2},
	{"grav": 28.0, "size": 0.26, "emis": 0.06, "metal": 0.0, "spark": "ffa84a", "sgrav": 8.0, "spower": 1.8},
	{"grav": 4.0, "size": 0.22, "emis": 0.8, "metal": 0.1, "spark": "80ffe0", "sgrav": -3.0, "spower": 2.0},
	{"grav": 26.0, "size": 0.2, "emis": 0.4, "metal": 0.7, "spark": "ffe0a0", "sgrav": 12.0, "spower": 2.0},
	{"grav": 26.0, "size": 0.2, "emis": 0.5, "metal": 0.5, "spark": "60e0ff", "sgrav": 14.0, "spower": 2.4},
	{"grav": 0.0, "size": 0.24, "emis": 1.0, "metal": 0.0, "spark": "20ffe0", "sgrav": 0.0, "spower": 2.0},
	{"grav": 20.0, "size": 0.22, "emis": 0.0, "metal": 0.0, "spark": "101010", "sgrav": 10.0, "spower": 0.6},
	{"grav": 8.0, "size": 0.28, "emis": 0.1, "metal": 0.0, "spark": "fff0c8", "sgrav": 6.0, "spower": 0.9},
	{"grav": 0.0, "size": 0.14, "emis": 1.2, "metal": 0.0, "spark": "c0e0ff", "sgrav": 0.0, "spower": 2.6},
	{"grav": 10.0, "size": 0.22, "emis": 0.9, "metal": 0.0, "spark": "ffffff", "sgrav": -2.0, "spower": 1.0},
	{"grav": 24.0, "size": 0.26, "emis": 0.9, "metal": 0.0, "spark": "ffffff", "sgrav": 8.0, "spower": 1.2},
	{"grav": 20.0, "size": 0.22, "emis": 0.2, "metal": 0.0, "spark": "fff0c0", "sgrav": 10.0, "spower": 1.0},
	{"grav": 18.0, "size": 0.22, "emis": 0.15, "metal": 0.0, "spark": "f0f8ff", "sgrav": 4.0, "spower": 1.2},
	{"grav": 24.0, "size": 0.22, "emis": 0.25, "metal": 0.0, "spark": "ffa040", "sgrav": -4.0, "spower": 2.0},
	{"grav": 6.0, "size": 0.18, "emis": 0.8, "metal": 0.3, "spark": "fff0c0", "sgrav": 10.0, "spower": 2.6},
	{"grav": 10.0, "size": 0.2, "emis": 0.5, "metal": 0.3, "spark": "ffd060", "sgrav": 2.0, "spower": 2.4},
	{"grav": 12.0, "size": 0.24, "emis": 0.2, "metal": 0.0, "spark": "ffffff", "sgrav": 10.0, "spower": 1.2},
	{"grav": 8.0, "size": 0.2, "emis": 0.7, "metal": 0.0, "spark": "c0a0ff", "sgrav": -4.0, "spower": 2.4},
	{"grav": -1.0, "size": 0.18, "emis": 1.2, "metal": 0.0, "spark": "80f0ff", "sgrav": -2.0, "spower": 2.6},
	{"grav": 8.0, "size": 0.26, "emis": 0.6, "metal": 0.0, "spark": "1a2a90", "sgrav": 6.0, "spower": 0.6}]
static var SHADERS: Array = OLD_SHADERS + More.col("file")
const OLD_SHADERS := ["garage", "neon", "forge", "glacier", "voxel", "toybox", "abyss", "paper", "clock", "circuit", "temple", "bakery", "cosmos",
	"storm", "pinball", "hive", "garden", "disco", "cathedral", "desert",
	"bit8", "bit16", "bit32", "bit64", "dotlcd",
	"tui", "nixie", "comic", "clay", "brick",
	"kaiju", "retro", "desk", "toon", "squig",
	"invent", "video", "fuzzy", "marble", "blacksun",
	"oils", "fractal", "planck", "amoeba", "jewel",
	"zombie", "dino", "alien", "deco", "cyber",
	"glitch", "eink", "card", "quant", "chat",
	"meme", "popc", "xmas", "hallow", "newy",
	"lunar", "summer", "witch", "holo", "scrib"]

## The themes from 20 on are in scripts of five, those from 65 on have one each.
static var batches := {}                 # read once and kept (reading one again compiles it again)
static func _batch_of(t: int) -> int:
	return t if t >= More.FIRST else (t - 20) / 5 + 1


static func batch(t: int) -> GDScript:
	var k := _batch_of(t)
	ask_m.lock()
	var g: GDScript = batches.get(k)
	ask_m.unlock()
	if g == null:
		g = load("res://view/more/%s.gd" % (SHADERS[t] if More.made(t) else "stand_in") if t >= More.FIRST else "res://view/themes_b%d.gd" % k)
		ask_m.lock()
		batches[k] = g
		ask_m.unlock()
	return g


static func has_batch(t: int) -> bool:
	ask_m.lock()
	var h := t < 20 or batches.has(_batch_of(t))
	ask_m.unlock()
	return h


# the first twenty's full-screen passes (the others make their own); VOXEL TUBE has its tube
const PASSES := ["garage", "neon", "forge", "glacier", "", "toybox", "abyss", "paper", "clock", "circuit", "temple", "bakery", "cosmos",
	"storm", "pinball", "hive", "garden", "disco", "cathed", "desert"]

static func palette(t: int) -> Array[Color]:
	var out: Array[Color] = []
	for h: String in PALETTES[t]:
		out.append(Color(h))
	return out


static func is_new(t: int) -> bool:
	return t >= More.FIRST


static func in_group(g: int) -> Array:
	if g == NEWEST:
		return range(More.FIRST, COUNT)
	return range(COUNT).filter(func(t: int) -> bool: return GROUP[t] == g)


static func fx(t: int) -> Dictionary:
	return FX[t]


static func light(t: int) -> bool:
	return UI[t].get("light", false)


static func ui(t: int, k: String) -> Color:
	return Color(UI[t][k])


static func block_mesh(t: int) -> ArrayMesh:
	match t:
		0: return BlockMesh.paneled(0.485, 0.05, 0.13, -0.055, 0.045)
		1: return BlockMesh.paneled(0.475, 0.07, 0.07, -0.14, 0.0, 0.07)
		2: return BlockMesh.rounded(0.485, 0.13, 3)
		3: return BlockMesh.rounded(0.485, 0.17, 4)
		4: return BlockMesh.voxels(0.485, 3, 0.012)
		5: return BlockMesh.rounded(0.48, 0.085, 2)
	if t >= 20:
		return batch(t).block_mesh(t)
	return ThemesMore.block_mesh(t) if t < 13 else ThemesNew.block_mesh(t)


# Reading a shader from the engine's cache holds the frame up (12-55 ms here), whichever thread
# asks. So a theme put together on a worker asks the main thread for each one it has not got,
# and BoardView hands them out when a held frame is not seen.
static var shaders := {}
static var asked: Array[String] = []
static var ask_m := Mutex.new()
static var giving_up := false


static func shader(path: String) -> Shader:
	ask_m.lock()
	var s: Shader = shaders.get(path)
	ask_m.unlock()
	if s:
		return s
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		return give(path)
	while not giving_up:                     # (quitting: never wait again)
		ask_m.lock()                         # asked for again each time round: it may have been let go of meanwhile
		s = shaders.get(path)
		if s == null and not asked.has(path):
			asked.append(path)
		ask_m.unlock()
		if s:
			return s
		OS.delay_msec(1)
	return null


## Loads one (main thread), for whoever waits.
static func give(path: String) -> Shader:
	var s: Shader = load("res://view/shaders/%s.gdshader" % path)
	ask_m.lock()
	shaders[path] = s
	asked.erase(path)
	ask_m.unlock()
	return s


## Lets go of one that nothing uses, once there are many.
static func trim(most: int, keep: Array = []) -> void:
	if shaders.size() <= most:
		return
	ask_m.lock()
	for k: String in shaders:
		if (shaders[k] as Shader).get_reference_count() == 1 and not keep.has(k):
			shaders.erase(k)
			break
	ask_m.unlock()


static func has_shader(path: String) -> bool:
	ask_m.lock()
	var h := shaders.has(path)
	ask_m.unlock()
	return h


static func next_asked() -> String:
	ask_m.lock()
	var p: String = asked[0] if not asked.is_empty() else ""
	ask_m.unlock()
	return p


static func shader_mat(path: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(path)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


static func block_material(t: int, piece: float) -> ShaderMaterial:
	var pv := PackedVector3Array()
	for c: Color in palette(t):
		c = c.srgb_to_linear()
		pv.append(Vector3(c.r, c.g, c.b))
	return shader_mat("block_" + (SHADERS[t] if t < More.FIRST or More.made(t) else "toybox"), {"piece": piece, "pals": pv})


static func chunk_mesh(t: int) -> Mesh:
	if t >= 20:
		return batch(t).chunk_mesh(t)
	match t:
		6: return BlockMesh.rounded(0.4, 0.39, 3)           # bubbles
		7: return BlockMesh.box(Vector3(1.1, 0.8, 0.03))    # scraps of paper
		8: return BlockMesh.gear(0.6, 8, 0.28)
		9: return BlockMesh.box(Vector3(0.9, 0.5, 0.2))
		10: return BlockMesh.rock(5, Vector3.ONE * 0.55, 0.8, 4)
		11: return BlockMesh.rock(9, Vector3(0.6, 0.45, 0.6), 0.4, 5)   # crumbs
		12: return BlockMesh.gem(0.5, 0.3)
		13: return BlockMesh.rock(7, Vector3(0.6, 0.4, 0.5), 0.7, 4)
		14: return BlockMesh.gem(0.45, 0.2)
		15: return BlockMesh.rounded(0.4, 0.3, 2)               # drops of honey
		16: return BlockMesh.box(Vector3(1.0, 0.04, 0.7))       # petals
		17: return BlockMesh.box(Vector3(0.8, 0.8, 0.08))       # bits of mirror
		18: return BlockMesh.gem(0.45, 0.1)
		19: return BlockMesh.rock(11, Vector3(0.55, 0.35, 0.5), 0.6, 4)
		2: return BlockMesh.rock(3, Vector3.ONE * 0.6, 0.7, 4)
		3:
			var p := PrismMesh.new()                   # shards
			p.size = Vector3(0.6, 1.5, 0.3)
			return p
		5:
			return BlockMesh.box(Vector3(0.9, 0.9, 0.12))     # confetti
		0: return BlockMesh.box(Vector3(1.0, 0.8, 0.3))
		1: return BlockMesh.box(Vector3(0.22, 1.5, 0.22))     # bits of tube
	return BlockMesh.box(Vector3.ONE)


# -- the surroundings ---------------------------------------------------------------------
static func build(t: int, root: Node3D) -> Dictionary:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 4.0
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 1.0
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var out := {"env": env, "tick": [], "post": 0.0, "vignette": 0.3, "shadow": true}
	match t:
		0: _garage(root, env, out)
		1: _neon(root, env, out)
		2: _forge(root, env, out)
		3: _glacier(root, env, out)
		4: _voxel(root, env, out)
		5: _toybox(root, env, out)
		_:
			if t >= 20:
				batch(t).build(t, root, env, out)
			elif t < 13:
				ThemesMore.build(t, root, env, out)
			else:
				ThemesNew.build(t, root, env, out)
	if t < 20 and PASSES[t] != "":
		out.pass = shader_mat("pass_" + PASSES[t])
		out.pass_well = true
		if t == 1:
			out.hist = 0.10
	return out


static func _sky(env: Environment, shader: String, params := {}, ambient := 0.5) -> void:
	var sky := Sky.new()
	sky.sky_material = shader_mat(shader, params)
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY        # the reflections once; the visible sky still moves
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = ambient
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY


static func _mesh(root: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mesh.get_rid()                             # made now, on the worker, not when it is first in the scene
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if root:
		root.add_child(mi)
	return mi


static func _quad(size: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	return q


static func _std(col: Color, metal := 0.0, rough := 0.8, emis := Color.BLACK, e := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = metal
	m.roughness = rough
	if e > 0:
		m.emission_enabled = true
		m.emission = emis
		m.emission_energy_multiplier = e
	return m


static func _sun(root: Node3D, col: Color, energy: float, rot_deg: Vector3, shadow := true) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.rotation_degrees = rot_deg
	l.shadow_enabled = shadow
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	l.directional_shadow_max_distance = 48.0
	l.shadow_blur = 1.4
	l.shadow_bias = 0.05
	root.add_child(l)
	return l


static func _omni(root: Node3D, col: Color, energy: float, at: Vector3, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.position = at
	l.omni_range = rng
	root.add_child(l)
	return l


static func _motes(root: Node3D, n: int, params: Dictionary) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _quad(Vector2.ONE)
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in n:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = shader_mat("ambient", params)
	mi.custom_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 60, 80))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _multi(root: Node3D, mesh: Mesh, mat: Material, xfs: Array, custom := []) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not custom.is_empty()
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		if not custom.is_empty():
			mm.set_instance_custom_data(i, custom[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _garage(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("0b0908")
	env.ambient_light_color = Color("5a4a3c")
	env.ambient_light_energy = 0.55
	env.glow_intensity = 0.5
	_sun(root, Color("ffd2a0"), 1.25, Vector3(-42, 24, 0))
	var wall := shader_mat("garage_wall")
	_mesh(root, _quad(Vector2(60, 36)), wall, Vector3(0, 10, -7))
	_mesh(root, _quad(Vector2(60, 34)), shader_mat("bg_concrete"), Vector3(0, -1.6, 6), Vector3(-PI / 2, 0, 0))
	var steel := _std(Color("3a3631"), 0.8, 0.45)
	var pipe := CylinderMesh.new()
	pipe.top_radius = 0.32
	pipe.bottom_radius = 0.32
	pipe.height = 60
	_mesh(root, pipe, steel, Vector3(0, 19.2, -6.2), Vector3(0, 0, PI / 2))
	_mesh(root, pipe, _std(Color("5c2f1c"), 0.5, 0.7), Vector3(-13.6, 10, -6.2))
	_mesh(root, pipe, steel, Vector3(13.2, 10, -6.3))
	var valve := TorusMesh.new()
	valve.inner_radius = 0.55
	valve.outer_radius = 0.85
	_mesh(root, valve, _std(Color("a3231a"), 0.3, 0.5), Vector3(13.2, 13.0, -5.7), Vector3(PI / 2, 0, 0))
	var drum := CylinderMesh.new()
	drum.top_radius = 1.5
	drum.bottom_radius = 1.5
	drum.height = 4.2
	var hoop := TorusMesh.new()
	hoop.inner_radius = 1.45
	hoop.outer_radius = 1.62
	for d: Array in [[-12.4, "27506b"], [-15.0, "7a2a1a"], [12.6, "6b5a1f"]]:
		_mesh(root, drum, _std(Color(d[1]), 0.45, 0.5), Vector3(d[0], 0.5, -3.2))
		for hy in [-0.6, 0.5, 1.6]:
			_mesh(root, hoop, _std(Color(d[1]).darkened(0.35), 0.5, 0.5), Vector3(d[0], hy, -3.2))
	var tyre := TorusMesh.new()
	tyre.inner_radius = 0.95
	tyre.outer_radius = 1.9
	for k in 3:
		_mesh(root, tyre, _std(Color("0f0f10"), 0.0, 0.95), Vector3(15.2 + 0.2 * (k % 2), -1.1 + 0.95 * k, -2.6))
	# the lamp, swinging
	var arm := Node3D.new()
	arm.position = Vector3(-9.8, 24, -2.0)
	root.add_child(arm)
	var cable := CylinderMesh.new()
	cable.top_radius = 0.04
	cable.bottom_radius = 0.04
	cable.height = 4.5
	_mesh(arm, cable, _std(Color("111111")), Vector3(0, -2.2, 0))
	var shade := CylinderMesh.new()
	shade.top_radius = 0.3
	shade.bottom_radius = 1.35
	shade.height = 0.95
	_mesh(arm, shade, _std(Color("2c4a3a"), 0.6, 0.4), Vector3(0, -4.7, 0))
	var bulb := SphereMesh.new()
	bulb.radius = 0.42
	bulb.height = 0.84
	var bulb_n := _mesh(arm, bulb, _std(Color.WHITE, 0, 1, Color("ffce80"), 5.0), Vector3(0, -5.15, 0))
	_mesh(arm, _quad(Vector2(5, 5)), shader_mat("glow", {"col": Color("ffb45a"), "power": 0.22, "shape": 2, "beat_k": 0.1}), Vector3(0, -5.2, 0.3))
	var lamp := _omni(arm, Color("ffb469"), 5.0, Vector3(0.6, -5.6, 1.5), 24.0)
	var beacon := _mesh(root, bulb, _std(Color("300a06"), 0, 0.5, Color("ff2a10"), 0.3), Vector3(13.4, 17.2, -5.6))
	var beam := _mesh(root, _quad(Vector2(22, 7)), shader_mat("glow", {"col": Color("ff2a10"), "power": 0.0, "shape": 2, "beat_k": 0.0, "heat_k": 0.0}), Vector3(13.4, 17.2, -5.2))
	_motes(root, 160, {"col": Color("ffd8a0"), "col2": Color("8a7a68"), "size": 0.075, "power": 0.4, "drift": Vector3(0.15, -0.12, 0.05)})
	# the best there is, stencilled on the wall
	var best := Label3D.new()
	best.font = load("res://assets/fonts/FiraSansCompressed-HeavyItalic.ttf")
	best.font_size = 64
	best.outline_size = 0
	best.pixel_size = 0.028
	best.position = Vector3(15.6, 5.9, -6.9)
	best.rotation.z = 0.05
	best.modulate = Color(0.85, 0.80, 0.68, 0.55)
	best.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	root.add_child(best)
	# and a cat, on the end of the beam
	var cat_m := shader_mat("cat")
	var cat := _mesh(null, _quad(Vector2(3.0, 3.0)), cat_m, Vector3(4.72, 21.0 - 0.25, 1.0))
	out.on_well = [cat]
	# the lamp hangs on a real pendulum: a landing nudges it, a blast throws it, the bulb browns out
	var st := {"t": 0.0, "a": 0.05, "v": 0.0, "boom": 99.0, "brown": 0.0, "duck": 0.0, "blink": 0.0, "look": Vector2.ZERO, "n": 0, "new": 1.0, "best": -1, "said": [], "red": 1.0}
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		var dt := clampf(time - st.t, 0.0, 0.05)
		st.t = time
		if World.boom_t < st.boom:                       # something went off
			st.v += World.boom_side * 2.4
			st.brown = 1.0
		st.boom = World.boom_t
		st.v += World.land * 0.9 * dt * signf(st.v + 0.001)
		st.v += (-st.a * 3.6 - st.v * 0.34 + sin(time * 1.7) * (0.035 + 0.05 * heat)) * dt
		st.a = clampf(st.a + st.v * dt, -1.1, 1.1)
		st.brown = maxf(0.0, st.brown - dt * 0.55)
		arm.rotation.z = st.a
		var flick: float = 1.0 - 0.85 * st.brown * (0.6 + 0.4 * sin(time * 31.0) * sin(time * 17.0))
		if fmod(time * 7.3, 43.0) < 0.4:
			flick *= 0.55
		var e: float = (1.0 + heat * 0.16 + beat * heat * 0.10) * flick * (1.0 - 0.75 * World.over) * (1.0 - 0.6 * World.hush)
		lamp.light_energy = 5.0 * e
		(bulb_n.material_override as StandardMaterial3D).emission_energy_multiplier = 5.0 * e
		wall.set_shader_parameter("lamp", arm.position + Vector3(sin(st.a), -cos(st.a), 0.0) * 5.2)
		wall.set_shader_parameter("lamp_e", e)
		var alarm := maxf(World.danger, clampf(heat - 1.5, 0.0, 1.0) * 0.7)
		var turn := time * 3.2
		var r: float = alarm * (0.35 + 0.65 * pow(maxf(0.0, cos(turn)), 2.0))
		wall.set_shader_parameter("red_e", r)
		if r > 0.001 or st.red > 0.001:
			(beacon.material_override as StandardMaterial3D).emission_energy_multiplier = 0.3 + r * 7.0
			(beam.material_override as ShaderMaterial).set_shader_parameter("power", r * 0.55)
		st.red = r
		if World.blasts != st.n:
			st.n = World.blasts
			st.new = 0.0
		st.new = minf(1.0, st.new + dt * 2.2)
		if st.said != [st.n, st.new, World.tall]:
			st.said = [st.n, st.new, World.tall]
			wall.set_shader_parameter("tally", float(st.n))
			wall.set_shader_parameter("tally_new", st.new)
			wall.set_shader_parameter("tally_at", Vector4(-5.2, 22.35, 0.85, 6.0) if World.tall else Vector4(-17.6, 11.5, 1.15, 3.0))
		if World.best != st.best:
			st.best = World.best
			best.text = "BEST\n%s" % World.best_text if World.best > 0 else ""
		var ba := snappedf(0.5 * clampf(e, 0.25, 1.0), 0.05)          # (in steps: a label is put together anew each time)
		if absf(best.modulate.a - ba) > 0.01:
			best.modulate.a = ba
		# the cat
		var hide := World.boom_t < 1.5 or World.hush > 0.3 or World.smash_t < 1.5
		st.duck = move_toward(st.duck, 1.0 if hide else 0.55 if World.boom_t < 2.6 else 0.0, dt * (9.0 if hide else 1.1))
		var to := Vector2(clampf((World.piece_x - (4.3 if World.tall else 9.0)) / 5.0, -1.0, 1.0), clampf((World.piece_y - (21.0 if World.tall else 3.0)) / 7.0, -1.0, 1.0)) if World.piece_y > 0.0 else Vector2.ZERO
		st.look = (st.look as Vector2).lerp(to, 1.0 - exp(-dt * 9.0))
		st.blink = 1.0 if fmod(time, 4.7) < 0.11 or fmod(time, 11.3) < 0.09 else maxf(0.0, st.blink - dt * 9.0)
		cat_m.set_shader_parameter("look", st.look)
		cat.position = Vector3(4.86, 20.62, 1.0) if World.tall else Vector3(12.7, 2.75, -2.6)
		cat.scale = Vector3.ONE * (1.0 if World.tall else 1.45)
		cat_m.set_shader_parameter("duck", st.duck)
		cat_m.set_shader_parameter("blink", maxf(st.blink, 0.35 * (1.0 - World.danger) * smoothstep(0.0, 1.0, sin(time * 0.21))))
		cat_m.set_shader_parameter("perk", maxf(World.danger, minf(heat * 0.4, 1.0)))
		cat_m.set_shader_parameter("tail", time * 1.1 + World.danger_t * 1.6 + sin(time * 0.7)))
	out.well = {"base": Color(0.03, 0.026, 0.022, 0.93), "line": Color("4a4034"), "style": 0, "line_w": 0.028}
	out.frame = {"base": Color("4a3a1c"), "glow": Color("ff9a2a"), "metal": 0.75, "rough": 0.45, "lit": 0.06}


static func _neon(root: Node3D, env: Environment, out: Dictionary) -> void:
	_sky(env, "sky_flat", {"top": Color("05030f"), "mid": Color("2a0a3c"), "low": Color("05030a")}, 0.5)
	env.glow_intensity = 0.95
	env.glow_strength = 1.08
	_sun(root, Color("8f9cff"), 0.55, Vector3(-38, -30, 0))
	_omni(root, Color("ff2fa0"), 2.2, Vector3(-9, 8, 5), 18.0)
	_omni(root, Color("2fa8ff"), 2.2, Vector3(9, 12, 5), 18.0)
	_mesh(root, _quad(Vector2(140, 90)), shader_mat("bg_grid"), Vector3(0, -1.5, -30), Vector3(-PI / 2, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	# a row of light pylons down each side
	for k in 9:
		for s in [-1, 1]:
			var z := -4.0 - k * 5.0
			var x: float = s * (15.8 + k * 3.8)
			var c := Color("ff2fa0") if (k + int(s > 0)) % 2 else Color("22b8ff")
			_mesh(root, BlockMesh.box(Vector3(0.18, 12 + k * 2.2, 0.18)), shader_mat("glow", {"col": c, "power": 0.7, "beat_k": 0.8}), Vector3(x, 4.6 + k * 1.1, z))
			_mesh(root, _quad(Vector2(2.6, 13 + k * 2.2)), shader_mat("glow", {"col": c, "power": 0.18, "shape": 1, "beat_k": 0.9}), Vector3(x, 4.6 + k * 1.1, z + 0.1))
	# turning rings behind the well
	var rings := Node3D.new()
	rings.position = Vector3(0, 11, -26)
	root.add_child(rings)
	for k in 5:
		var tm := TorusMesh.new()
		tm.inner_radius = 8.0 + k * 3.6
		tm.outer_radius = tm.inner_radius + 0.16
		tm.rings = 6
		tm.ring_segments = 5
		tm.rings = 48
		var c2 := Color.from_hsv(fmod(0.88 - k * 0.075, 1.0), 0.85, 1.0)
		_mesh(rings, tm, shader_mat("glow", {"col": c2, "power": 0.55, "beat_k": 0.8, "heat_k": 0.5}), Vector3(0, 0, -k * 2.0), Vector3(PI / 2, 0, 0))
	_motes(root, 260, {"col": Color("ff5fc0"), "col2": Color("4fc8ff"), "size": 0.09, "power": 0.9, "drift": Vector3(0, 0.8, 0.4), "sway": 0.2, "square": true})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		rings.rotation.z = (time + World.heat_t) * 0.1
		var i := 0
		for r: Node3D in rings.get_children():
			r.rotation.x = PI / 2 + sin((time * 0.4 + World.heat_t * 0.25) + i * 0.7) * (0.12 + heat * 0.14)
			r.scale = Vector3.ONE * (1.0 + 0.03 * beat * (1 + heat))
			i += 1)
	out.well = {"base": Color(0.012, 0.008, 0.035, 0.84), "line": Color("2a3aa8"), "style": 0, "line_w": 0.03}
	out.frame = {"base": Color("0a0a18"), "glow": Color("ff2fa8"), "metal": 0.4, "rough": 0.25, "lit": 2.2}
	out.vignette = 0.35


static func _forge(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("120402")
	env.ambient_light_color = Color("7a3018")
	env.ambient_light_energy = 0.6
	env.glow_intensity = 0.85
	env.glow_strength = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color("3a0d04")
	env.fog_density = 0.012
	_sun(root, Color("ffc9a0"), 0.9, Vector3(-40, 28, 0))
	var low := _omni(root, Color("ff5a14"), 5.0, Vector3(0, -2.5, 5.0), 22.0)
	var lake := _mesh(root, _quad(Vector2(120, 80)), shader_mat("bg_lava"), Vector3(0, -2.2, -22), Vector3(-PI / 2, 0, 0))
	var rock := shader_mat("bg_rock")
	_mesh(root, BlockMesh.rock(8, Vector3(44, 34, 7), 0.5, 14), rock, Vector3(0, 12, -34))
	for d: Array in [[-13.5, -5, 2.6, 13], [-18, -11, 3.6, 18], [14, -6, 2.8, 14], [18.5, -10, 3.8, 18], [-24, -18, 5, 22], [24, -18, 5, 22], [-11, -14, 2.0, 9], [11.5, -15, 2.0, 8]]:
		_mesh(root, BlockMesh.rock(int(d[0] * 7) + 99, Vector3(d[2], d[3], d[2]), 0.55, 9), rock, Vector3(d[0], d[3] * 0.25 - 2, d[1]))
	for d: Array in [[-15.5, 26, -12], [15, 27, -10], [-8, 27, -20], [8.5, 28, -22], [0, 29, -26]]:
		var sp := _mesh(root, BlockMesh.rock(int(d[0]) + 50, Vector3(2.2, 8, 2.2), 0.5, 7), rock, Vector3(d[0], d[1], d[2]))
		sp.rotation.z = d[0] * 0.01
	for d: Array in [[-20.5, -22.0], [19.0, -24.0]]:                                     # lava falls
		_mesh(root, _quad(Vector2(4.2, 34)), shader_mat("bg_lava", {"dir": Vector2(1, 0), "scale": 0.5}), Vector3(d[0], 12, d[1] + 2.5))
	# anvil-dark plinth under the well
	_mesh(root, BlockMesh.rock(21, Vector3(9.5, 2.0, 4.0), 0.35, 9), rock, Vector3(0, -2.9, 0))
	_motes(root, 320, {"col": Color("ff6a1a"), "col2": Color("ffc04a"), "size": 0.10, "power": 1.6, "drift": Vector3(0.3, 2.2, 0.2), "sway": 0.9})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		low.light_energy = (4.5 + heat * 1.8 + beat * (0.5 + heat) + 5.0 * World.danger + 6.0 * World.clear) * (0.9 + 0.1 * sin(time * 7.0) * sin(time * 3.1))
		var q := Act.blast(2.4)
		lake.position.y = -2.2 + 2.6 * World.danger + sin(World.boom_t * 5.0) * 0.7 * q * q)      # the lava comes up as the stack does
	# danger: the mountain spits; a blast brings the roof down, and the lake throws it back
	Act.weather(root, out, 420, {"col": Color("ff5a12"), "col2": Color("ffd060"), "size": 0.15, "power": 2.2, "drift": Vector3(0.8, 7.5, 0.6), "sway": 1.6, "centre": Vector3(0, 9, -3), "box": Vector3(40, 28, 14)}, func() -> float: return smoothstep(0.05, 0.9, World.danger))
	Act.shaken(root, out, BlockMesh.rock(6, Vector3.ONE * 0.55, 0.7, 4), 70, [[Vector3(-14, 24, -9), Vector3(5, 3, 4)], [Vector3(14, 24, -9), Vector3(5, 3, 4)], [Vector3(0, 27, -18), Vector3(8, 2, 3)]],
		{"col": Color("1a1210"), "col2": Color("5a2a18"), "lit": 0.1, "grav": 26.0, "out_": Vector3(2, 0, 3)}, -2.6, 3.4)
	Act.shaken(root, out, BlockMesh.rock(3, Vector3.ONE * 0.3, 0.6, 4), 160, [[Vector3(-12, -2.6, -5), Vector3(4, 0.2, 3)], [Vector3(12, -2.6, -5), Vector3(4, 0.2, 3)]],
		{"col": Color("ff5a10"), "col2": Color("ffc850"), "lit": 2.6, "grav": 22.0, "out_": Vector3(3.5, 24, 3)}, -2.9, 2.6)
	out.dusk = Vector3(0.75, 0.30, 0.30)
	out.well = {"base": Color(0.03, 0.012, 0.008, 0.90), "line": Color("5a2010"), "style": 1, "line_w": 0.05}
	out.ember = 2.6
	out.hot_col = Vector4(1.0, 0.45, 0.10, 0.30)
	out.frame = {"base": Color("1c1412"), "glow": Color("ff5a12"), "metal": 0.6, "rough": 0.5, "lit": 0.55}
	out.vignette = 0.28


static func _glacier(root: Node3D, env: Environment, out: Dictionary) -> void:
	_sky(env, "sky_aurora", {}, 0.6)
	env.glow_intensity = 0.55
	env.fog_enabled = true
	env.fog_light_color = Color("2a5a78")
	env.fog_density = 0.009
	env.fog_sky_affect = 0.0
	_sun(root, Color("d8ecff"), 1.15, Vector3(-46, -28, 0))
	var aur := _omni(root, Color("3fffc0"), 1.4, Vector3(8, 17, 5), 22.0)
	_omni(root, Color("7a6aff"), 1.2, Vector3(-9, 4, 5), 20.0)
	var ice := shader_mat("ice")
	var snow := _std(Color("c8dcea"), 0.0, 0.95)
	_mesh(root, BlockMesh.rock(5, Vector3(48, 3.4, 40), 0.35, 14), snow, Vector3(0, -5.0, -24))
	_mesh(root, BlockMesh.rock(31, Vector3(9.5, 1.6, 4.5), 0.3, 9), snow, Vector3(0, -2.2, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var spikes: Array[Node3D] = []
	for k in 26:
		var s := -1 if k % 2 else 1
		var far := rng.randf()
		var sp := PrismMesh.new() if k % 3 == 0 else null
		var m: Mesh
		if sp:
			sp.size = Vector3(1.6, 1, 1.6)
			m = sp
		else:
			var cy := CylinderMesh.new()
			cy.top_radius = 0.0
			cy.bottom_radius = 1.0
			cy.height = 1.0
			cy.radial_segments = 5 + k % 3
			cy.rings = 0
			m = cy
		var h := 3.5 + rng.randf() * 9.0 * (0.5 + far)
		var at := Vector3(s * (10.5 + far * 18 + rng.randf() * 3), -2.8 + h * 0.5, -2.5 - far * 24)
		spikes.append(_mesh(root, m, ice, at, Vector3(rng.randf_range(-0.12, 0.12), rng.randf() * TAU, s * rng.randf_range(-0.25, 0.05)), Vector3(1.0 + h * 0.10, h, 1.0 + h * 0.10)))
		spikes[-1].set_meta("z", spikes[-1].rotation.z)
	for k in 7:                                                                          # far peaks
		_mesh(root, BlockMesh.rock(60 + k, Vector3(11, 9 + 5 * (k % 3), 6), 0.6, 8), _std(Color("3d607c"), 0.0, 0.9), Vector3(-42 + k * 14, -3, -52))
	_motes(root, 420, {"col": Color("ffffff"), "col2": Color("b8dcff"), "size": 0.085, "power": 0.75, "drift": Vector3(0.7, -1.3, 0.1), "sway": 0.8, "centre": Vector3(0, 10, -3), "box": Vector3(40, 28, 18)})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		aur.light_energy = 1.2 + heat * 0.9 + beat * heat * 0.4 + World.clear * 2.0
		aur.light_color = Color.from_hsv(0.44 + 0.14 * sin(time * 0.6) + 0.08 * heat, 0.7, 1.0)
		env.fog_density = 0.009 + 0.030 * World.danger                                      # the white-out
		ice.set_shader_parameter("crack", Act.blast(2.6))
		var q := Act.blast(1.1)
		for i in spikes.size():                                                             # they ring with it
			spikes[i].rotation.z = float(spikes[i].get_meta("z")) + sin(World.boom_t * (38.0 + i) + i) * 0.035 * q * q)
	# danger is a blizzard; a blast brings the snow down off both slopes, and cracks light up in the ice
	Act.weather(root, out, 700, {"col": Color("ffffff"), "col2": Color("d0e8ff"), "size": 0.10, "power": 0.8, "drift": Vector3(17.0, -5.5, 1.0), "sway": 1.3, "centre": Vector3(0, 9, -2), "box": Vector3(46, 30, 16)}, func() -> float: return smoothstep(0.1, 1.0, World.danger))
	Act.shaken(root, out, BlockMesh.rock(4, Vector3.ONE * 0.42, 0.6, 4), 150, [[Vector3(-13, 9, -9), Vector3(5, 3, 4)], [Vector3(13, 10, -9), Vector3(5, 3, 4)], [Vector3(-10, 14, -14), Vector3(4, 2, 3)], [Vector3(11, 15, -14), Vector3(4, 2, 3)]],
		{"col": Color("dcecf6"), "col2": Color("a8d0e8"), "lit": 0.25, "grav": 17.0, "out_": Vector3(3, 1, 7)}, -2.6, 4.0)
	out.fear = Vector4(0.72, 0.86, 1.0, 0.6)                                                # (not the red one: a white-out)
	out.dusk = Vector3(0.52, 0.56, 0.92)
	out.haze = Color("0c2a44")
	out.haze_k = 0.12
	out.well = {"base": Color(0.012, 0.045, 0.085, 0.80), "line": Color("2f6a90"), "style": 0, "line_w": 0.022}
	out.frame = {"base": Color("8fc4dc"), "glow": Color("5fe8ff"), "metal": 0.1, "rough": 0.12, "lit": 0.35}


static func _voxel(root: Node3D, env: Environment, out: Dictionary) -> void:
	env.background_color = Color("02040a")
	env.ambient_light_color = Color("8090a0")
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_intensity = 0.8
	env.glow_hdr_threshold = 0.85
	_sun(root, Color.WHITE, 0.45, Vector3(-40, 26, 0), false)
	var xfs := []
	var cus := []
	for y in 20:
		for x in 34:
			xfs.append(Transform3D(Basis().scaled(Vector3(1.3, 1.3, 3.0)), Vector3((x - 16.5) * 1.42, (y - 2.5) * 1.42, -12.5)))
			cus.append(Color(x - 16.5, y - 9.5, 0, 0))
	_multi(root, BlockMesh.box(Vector3.ONE), shader_mat("vox_wall"), xfs, cus)
	var inv := []                                                                       # two stepped towers
	for s in [-1, 1]:
		for y in 9:
			for x in 3 - y / 3:
				inv.append(Transform3D(Basis().scaled(Vector3.ONE * 1.4), Vector3(s * (12.0 + x * 1.5), -0.8 + y * 1.5, -4.5)))
	_multi(root, BlockMesh.voxels(0.49, 3, 0.02), shader_mat("block_voxel"), inv, _towers(inv.size()))
	_motes(root, 260, {"col": Color("a8ffd8"), "col2": Color("ffd84a"), "size": 0.10, "power": 0.9, "drift": Vector3(0, -2.6, 0), "sway": 0.0, "square": true})
	out.well = {"base": Color(0.004, 0.012, 0.014, 0.94), "line": Color("127a5a"), "style": 1, "line_w": 0.055}
	out.frame = {"base": Color("0a3a2c"), "glow": Color("2fffb0"), "metal": 0.0, "rough": 1.0, "lit": 0.65}
	out.post = 1.0
	out.vignette = 0.5


static func _towers(n: int) -> Array:
	var pal := palette(4)
	var out := []
	for i in n:
		var c := pal[i % 7].darkened(0.55)
		out.append(Color(c.r, c.g, c.b, float(i % 5) / 5))
	return out


static func _toybox(root: Node3D, env: Environment, out: Dictionary) -> void:
	_sky(env, "sky_day", {}, 0.5)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 6.0
	env.glow_intensity = 0.25
	env.glow_hdr_threshold = 1.2
	var sun := _sun(root, Color("fff0d4"), 1.25, Vector3(-48, 32, 0))
	_mesh(root, _quad(Vector2(120, 70)), _std(Color("e9c79a"), 0, 0.9), Vector3(0, -1.6, -20), Vector3(-PI / 2, 0, 0))
	var rug := CylinderMesh.new()
	rug.top_radius = 13
	rug.bottom_radius = 13
	rug.height = 0.1
	_mesh(root, rug, _std(Color("c9505a"), 0, 1.0), Vector3(0, -1.5, -3))
	var rug2 := CylinderMesh.new()
	rug2.top_radius = 10
	rug2.bottom_radius = 10
	rug2.height = 0.14
	_mesh(root, rug2, _std(Color("f3ddb8"), 0, 1.0), Vector3(0, -1.48, -3))
	var toys := Node3D.new()
	root.add_child(toys)
	var ball := SphereMesh.new()
	ball.radius = 1.9
	ball.height = 3.8
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.7
	cone.height = 3.6
	var tor := TorusMesh.new()
	tor.inner_radius = 0.9
	tor.outer_radius = 2.0
	var rb := BlockMesh.rounded(1.5, 0.35, 4)
	var pal := palette(5)
	for d: Array in [[ball, 1, -12.6, 0.4, -5], [cone, 3, -16.2, 0.2, -8], [rb, 6, -14.4, 0.0, -2.2], [tor, 2, 13.2, -0.5, -4], [tor, 4, 13.2, 0.7, -4],
			[rb, 5, 16.2, 0, -7], [cone, 0, 16.2, 3.3, -7], [ball, 2, 19, 0.4, -12], [rb, 1, -20, 0, -13], [rb, 2, -20, 3.1, -13]]:
		var mi := _mesh(toys, d[0], _std(pal[d[1]].lightened(0.12), 0, 0.5), Vector3(d[2], d[3], d[4]))
		mi.set_meta("y", d[3])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var mob := Node3D.new()                                                              # the mobile overhead
	mob.position = Vector3(0, 23.5, -9)
	root.add_child(mob)
	for k in 6:
		var a := TAU * k / 6
		var sh: Mesh = [ball, tor, rb][k % 3]
		_mesh(mob, sh, _std(pal[k], 0, 0.45), Vector3(cos(a) * 17, -2.0 - (k % 2) * 2.0, sin(a) * 6), Vector3(0.4, a, 0), Vector3.ONE * 0.65)
	_motes(root, 120, {"col": Color("fff6d8"), "col2": Color("ffd0a0"), "size": 0.12, "power": 0.20, "drift": Vector3(0.1, 0.25, 0.0), "sway": 1.2})
	out.tick.append(func(time: float, heat: float, beat: float) -> void:
		mob.rotation.y = (time * 0.12 + World.heat_t * 0.22)
		sun.light_energy = 1.35 + 0.08 * heat * beat
		var i := 0
		for c: Node3D in toys.get_children():
			var hop := absf(sin((time * 2.0 + World.heat_t) + i * 1.3)) * heat * 0.35
			c.position.y = float(c.get_meta("y")) + hop
			c.scale = Vector3(1 + 0.03 * heat * beat, 1 - 0.05 * heat * beat, 1 + 0.03 * heat * beat)
			i += 1)
	out.well = {"base": Color(0.24, 0.19, 0.17, 0.95), "line": Color("6a5546"), "style": 2, "line_w": 0.03}
	out.frame = {"base": Color("c98f52"), "glow": Color("ffb84a"), "metal": 0.0, "rough": 0.6, "lit": 0.0}
	out.vignette = 0.12
