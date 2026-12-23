class_name More
extends RefCounted
## The themes from 65 on (2.1): what is known of each without putting it together. One entry a theme, whole and by itself, so that
## two of them can be worked on at once; Themes, Clears, Plates and Songs read theirs out of it. What a theme is made of is in
## view/more/<file>.gd (block_mesh, chunk_mesh, build), its shaders are block_<file>, back_<file>, pass_<file>..., its style is <file>.
##   join: Joins'. group: Themes.GROUPS'. clear: one of Clears.WAYS, or one of its own, written out the same way
##   tex: (if any) its painted pictures, assets/tex/<name>.webp: in a browser they come in its pack.
##   pal: I O T S Z J L. ui, fx: as in Themes.UI and Themes.FX. plate: Plates'.

const F := Joins.FUSE
const P := Joins.PIECE
const C := Joins.CELLS
const FIRST := 65
const OF := [
	# -- 65 -------------------------------------------------------------------------------------------------------------
	{
		"name": "PILLS", "file": "pills", "join": P, "group": 7,
		"clear": {"how": 10, "cut": "balls", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.95, 0.0), "in": "ffffff", "dust": 0.0, "extra": 0.35}, "plate": Plates.SOFT,
		"pal": ["f0407c", "2f86e8", "ffc21a", "14b894", "9a54e0", "7cc420", "ff5a24"],
		"ui": {"text": "f4fffb", "dim": "a8d0c8", "accent": "5affc8", "hot": "ff4a6a", "rad": 22, "panel": "0c2c30e0", "line": "7fe0d0"},
		"fx": {"grav": 10.0, "size": 0.16, "emis": 0.5, "metal": 0.0, "spark": "e8fffa", "sgrav": -9.0, "spower": 1.4},
	},
	# -- 66 -------------------------------------------------------------------------------------------------------------
	{
		"name": "TERRARIUM", "file": "terra", "join": F, "group": 6,
		"clear": {"how": Clears.OWN, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.85, 0.0), "in": "ffffff", "dust": 1.2, "extra": 0.8}, "plate": Plates.SOFT,
		"pal": ["d8486a", "3f8fc0", "e0b030", "28a888", "8a5cb8", "7cb82c", "dc6028"],
		"ui": {"text": "f2ffe4", "dim": "a0b890", "accent": "b8f060", "hot": "ff7a4a", "rad": 20, "panel": "0c1c10dc", "line": "6a9a58"},
		"fx": {"grav": 8.0, "size": 0.22, "emis": 0.15, "metal": 0.0, "spark": "d8ffb0", "sgrav": -2.0, "spower": 0.9},
	},
	# -- 67 -------------------------------------------------------------------------------------------------------------
	{
		"name": "NEON ARCADE", "file": "arcade", "join": P, "group": 3,
		"clear": {"how": Clears.BITS, "cut": "splinters", "a": Vector4(8.5, 6.0, 38.0, 13.0), "b": Vector4(0.72, 0.10, 0.72, 0.6), "in": "ffe6b0", "dust": 0.0, "extra": 1.6}, "plate": Plates.BULBS,
		"pal": ["ff2a8a", "2a9cff", "ffc41a", "10e8c0", "a44cff", "98f028", "ff5a1e"],
		"ui": {"text": "fff2ff", "dim": "a890d0", "accent": "ffd83a", "hot": "ff3a6a", "rad": 6, "panel": "0c0618d8", "line": "ff48c0"},
		"fx": {"grav": 18.0, "size": 0.18, "emis": 1.2, "metal": 0.1, "spark": "ffe080", "sgrav": 6.0, "spower": 2.4},
	},
	# -- 68 -------------------------------------------------------------------------------------------------------------
	{
		"name": "LAUNDROMAT", "file": "laundry", "join": P, "group": 3, "plate": Plates.SOFT,
		"clear": {"how": Clears.OWN, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.95, 0.0), "in": "ffffff", "dust": 0.0, "extra": 0.9},
		"pal": ["ec5a8c", "3f8fe0", "f4c238", "2cbca4", "9468d0", "8cc440", "f06a34"],
		"ui": {"text": "ffffff", "dim": "d4ecf0", "accent": "ffe25a", "hot": "ff5a6a", "rad": 24, "panel": "1c5468e0", "line": "bfeaf0"},
		"fx": {"grav": 5.0, "size": 0.2, "emis": 0.1, "metal": 0.0, "spark": "ffffff", "sgrav": -4.0, "spower": 0.9},
	},
	# -- 69 -------------------------------------------------------------------------------------------------------------
	{
		"name": "DEEP SEA", "file": "sub", "join": P, "group": 3, "plate": Plates.STAMPED,
		"clear": {"how": Clears.OWN, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.05, 0.0), "in": "ffffff", "dust": 0.0, "extra": 1.0},
		"pal": ["f04a88", "3a94f0", "f4bc2c", "1cdcb4", "9a5cf0", "98d834", "ff6430"],
		"ui": {"text": "d8fff0", "dim": "70a898", "accent": "58ffb8", "hot": "ff7a3a", "rad": 10, "panel": "03100ed8", "line": "b8863c"},
		"fx": {"grav": -3.0, "size": 0.18, "emis": 0.5, "metal": 0.3, "spark": "a0ffe8", "sgrav": -9.0, "spower": 1.6},
	},
	# -- 70 -------------------------------------------------------------------------------------------------------------
	{
		"name": "HAUNTED MANSION", "file": "haunt", "join": P, "group": 6, "plate": Plates.STONE,
		"clear": {"how": Clears.OWN, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.0, 0.0), "in": "ffffff", "dust": 0.0, "extra": 0.8},
		"pal": ["e8508a", "4a90e8", "e8c040", "38d0a8", "a068e8", "98cc48", "ec6838"],
		"ui": {"text": "f0ecff", "dim": "9a90b8", "accent": "b0ffd8", "hot": "ff6a4a", "rad": 4, "panel": "100a18dc", "line": "8a6a48"},
		"fx": {"grav": -3.0, "size": 0.2, "emis": 0.7, "metal": 0.0, "spark": "c8fff0", "sgrav": -3.0, "spower": 1.6},
	},
	# -- 71 -------------------------------------------------------------------------------------------------------------
	{
		"name": "SUSHI BAR", "file": "sushi", "join": P, "group": 7, "clear": {"how": Clears.OWN, "cut": "strips", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.80, 0.0), "in": "fff4e0", "dust": 0.2, "extra": 0.8}, "plate": Plates.PRINT,
		"pal": ["ff5a72", "3a78c8", "ffc22a", "18a088", "a050b8", "86bc2c", "ff6a14"],
		"ui": {"text": "fff6e4", "dim": "dcc4a0", "accent": "ffcf6a", "hot": "ff4a30", "rad": 8, "panel": "2c1810e0", "line": "c89058"},
		"fx": {"grav": 20.0, "size": 0.2, "emis": 0.1, "metal": 0.0, "spark": "fff0d8", "sgrav": 6.0, "spower": 0.9},
	},
	# -- 72 -------------------------------------------------------------------------------------------------------------
	{
		"name": "VOLCANO ISLAND", "file": "volcano", "join": P, "group": 3, "clear": {"how": Clears.OWN, "cut": "shards", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.95, 0.0), "in": "3a1408", "dust": 0.5, "extra": 1.0}, "plate": Plates.STONE,
		"pal": ["e84a7c", "2a88d8", "f6b824", "14b89c", "9458cc", "8cc030", "f05a20"],
		"ui": {"text": "fff2dc", "dim": "d8b090", "accent": "ffc83a", "hot": "ff4a1a", "rad": 12, "panel": "1c1428d8", "line": "d88a40"},
		"fx": {"grav": 22.0, "size": 0.24, "emis": 0.2, "metal": 0.0, "spark": "ff9a3a", "sgrav": -4.0, "spower": 2.0},
	},
	# -- 73 -------------------------------------------------------------------------------------------------------------
	{
		"name": "TRAIN SET", "file": "train", "join": P, "group": 7, "clear": {"how": Clears.OWN, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.05, 0.0), "in": "ffffff", "dust": 1.6, "extra": 0.5}, "plate": Plates.STAMPED,
		"pal": ["d83a64", "2f74c0", "eab02c", "1f9c80", "8450b0", "78a42c", "e0521c"],
		"ui": {"text": "fff6e2", "dim": "d4c09c", "accent": "ffd05a", "hot": "ff4a2a", "rad": 6, "panel": "1c2c20e0", "line": "c89a50"},
		"fx": {"grav": 26.0, "size": 0.22, "emis": 0.06, "metal": 0.4, "spark": "fff4e0", "sgrav": -8.0, "spower": 1.2},
	},
	# -- 74 -------------------------------------------------------------------------------------------------------------
	{
		"name": "CANDY SHOP", "file": "candy", "join": P, "group": 7, "clear": {"how": Clears.OWN, "cut": "shards", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.90, 0.0), "in": "ffffff", "dust": 0.4, "extra": 1.0}, "plate": Plates.SOFT,
		"pal": ["ff4a8c", "3a9cff", "ffc824", "18ccaa", "a45cf0", "94d830", "ff6a2c"],
		"ui": {"text": "fff4fa", "dim": "f0c4dc", "accent": "ffe05a", "hot": "ff3a6a", "rad": 30, "panel": "5a1c44e0", "line": "ffb0d4"},
		"fx": {"grav": 22.0, "size": 0.2, "emis": 0.3, "metal": 0.0, "spark": "fff0fa", "sgrav": 8.0, "spower": 1.4},
	},
	# -- 75 -------------------------------------------------------------------------------------------------------------
	{
		"name": "SPACE STATION", "file": "station", "join": P, "group": 4, "clear": {"how": Clears.OWN, "cut": "grid2", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.0, 0.0), "in": "20262e", "dust": 0.8, "extra": 0.8}, "plate": Plates.SCREEN,
		"pal": ["e84c80", "3a8ce0", "f0b830", "20c4a4", "9060d8", "90c434", "f06428"],
		"ui": {"text": "eaf6ff", "dim": "90a8c0", "accent": "5ad0ff", "hot": "ff7a3a", "rad": 4, "panel": "0c141cdc", "line": "9ab0c4"},
		"fx": {"grav": 0.0, "size": 0.22, "emis": 0.2, "metal": 0.4, "spark": "c8ecff", "sgrav": 0.0, "spower": 2.0},
	},
	# -- 76 -------------------------------------------------------------------------------------------------------------
	{
		"name": "ORIGAMI", "file": "origami", "join": P, "group": 1, "clear": {"how": 10, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.5, 0.0), "in": "ffffff", "dust": 0.0, "extra": 0.25}, "plate": Plates.PRINT,
		"pal": ["d04a6c", "3a6ea8", "dcaa34", "3a9a88", "7a5ca4", "86a044", "d8603a"],
		"ui": {"text": "2a2430", "dim": "6a6070", "accent": "a83248", "hot": "b82a30", "rad": 0, "panel": "f4efe4f0", "line": "b8a890", "hud": "2a2430", "out": "f8f4ea"},
		"fx": {"grav": 1.5, "size": 0.3, "emis": 0.1, "metal": 0.0, "spark": "c8a050", "sgrav": 0.0, "spower": 0.5},
	},
	# -- 77 -------------------------------------------------------------------------------------------------------------
	{
		"name": "EARTHWORMS", "file": "worms", "join": P, "group": 6, "clear": {"how": 10, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.85, 0.0), "in": "ffffff", "dust": 0.5, "extra": 0.4}, "plate": Plates.SOFT,
		"pal": ["f0708c", "5a94c8", "e8b84a", "4cb49c", "a07cc4", "9cb850", "f0600e"],
		"ui": {"text": "fff0dc", "dim": "c8a888", "accent": "ffc070", "hot": "ff6a4a", "rad": 18, "panel": "24140cdc", "line": "8a6038"},
		"fx": {"grav": 24.0, "size": 0.24, "emis": 0.06, "metal": 0.0, "spark": "c89060", "sgrav": 16.0, "spower": 0.8},
	},
	# -- 78 -------------------------------------------------------------------------------------------------------------
	{
		"name": "JUKEBOX", "file": "juke", "join": P, "group": 3, "clear": {"how": 10, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.05, 0.0), "in": "ffffff", "dust": 0.0, "extra": 0.3}, "plate": Plates.BULBS,
		"pal": ["ec3c78", "2f8ce0", "f8c030", "1cc0b0", "a050d8", "90c830", "f0502c"],
		"ui": {"text": "fff8ec", "dim": "e0b8c0", "accent": "ffd84a", "hot": "ff4a5a", "rad": 26, "panel": "380c1ce0", "line": "f0c8d0"},
		"fx": {"grav": 24.0, "size": 0.2, "emis": 0.3, "metal": 0.6, "spark": "ffe8a0", "sgrav": 10.0, "spower": 2.0},
	},
	# -- 79 -------------------------------------------------------------------------------------------------------------
	{
		"name": "STREET ART", "file": "street", "join": F, "group": 1, "clear": {"how": 10, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.10, 0.0), "in": "ffffff", "dust": 0.0, "extra": 0.2}, "plate": Plates.CHALK,
		"pal": ["ff3a88", "2a9cff", "ffc81e", "14d8b4", "a44cff", "94e428", "ff5c22"],
		"ui": {"text": "ffffff", "dim": "b0b0bc", "accent": "ffe030", "hot": "ff3a5a", "rad": 2, "panel": "101014dc", "line": "58d8ff"},
		"fx": {"grav": 12.0, "size": 0.2, "emis": 0.5, "metal": 0.0, "spark": "ffffff", "sgrav": 2.0, "spower": 1.4},
	},
	# -- 80 -------------------------------------------------------------------------------------------------------------
	{
		"name": "LIBRARY", "file": "library", "join": P, "group": 1, "clear": {"how": 10, "cut": "strips", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.45, 0.0), "in": "ffffff", "dust": 0.3, "extra": 0.3}, "plate": Plates.STAMPED,
		"pal": ["b83a58", "34689c", "d09a30", "2c8874", "74509c", "749434", "c4501f"],
		"ui": {"text": "fff0d4", "dim": "c0a078", "accent": "f0c868", "hot": "ff6a3a", "rad": 4, "panel": "1c100adc", "line": "a87838"},
		"fx": {"grav": 9.0, "size": 0.26, "emis": 0.06, "metal": 0.0, "spark": "ffe0a0", "sgrav": -1.0, "spower": 0.8},
	},
	# -- 81 -------------------------------------------------------------------------------------------------------------
	{
		"name": "CAMPFIRE", "file": "camp", "join": P, "group": 6, "clear": {"how": 10, "cut": "lumps", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.15, 0.0), "in": "ff9a40", "dust": 0.0, "extra": 0.9}, "plate": Plates.STAMPED,
		"pal": ["d84c6c", "3f86b8", "ecb038", "34a08c", "8464ac", "88a43c", "e86428"],
		"ui": {"text": "fff0d8", "dim": "b8a088", "accent": "ffb84a", "hot": "ff5a1e", "rad": 8, "panel": "120e14d8", "line": "8a5a30"},
		"fx": {"grav": 18.0, "size": 0.2, "emis": 0.6, "metal": 0.0, "spark": "ffa040", "sgrav": -8.0, "spower": 2.4},
	},
	# -- 82 -------------------------------------------------------------------------------------------------------------
	{
		"name": "SNOW GLOBE", "file": "globe", "join": P, "group": 8, "clear": {"how": 10, "cut": "balls", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.60, 0.0), "in": "ffffff", "dust": 0.0, "extra": 0.4}, "plate": Plates.GLASS,
		"pal": ["e0567e", "4a8ccc", "ecb84c", "38b09c", "9068c0", "90b44c", "e46c40"],
		"ui": {"text": "f8fcff", "dim": "b0c4dc", "accent": "ffe09a", "hot": "ff6a6a", "rad": 30, "panel": "14243cdc", "line": "b8d4ec"},
		"fx": {"grav": 3.0, "size": 0.16, "emis": 0.8, "metal": 0.4, "spark": "ffffff", "sgrav": 1.0, "spower": 1.8},
	},
	# -- 83 -------------------------------------------------------------------------------------------------------------
	{
		"name": "ANCIENT EGYPT", "file": "egypt", "join": P, "group": 3, "clear": {"how": 10, "cut": "shards", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.15, 0.0), "in": "d8a058", "dust": 0.8, "extra": 0.6}, "plate": Plates.STONE,
		"pal": ["cc4860", "2a6cb8", "e8b030", "1c9c90", "7c50a4", "84a038", "dc5a24"],
		"ui": {"text": "fff0cc", "dim": "c8a470", "accent": "ffd050", "hot": "ff6a2a", "rad": 2, "panel": "1c1008dc", "line": "c89a3c"},
		"fx": {"grav": 26.0, "size": 0.24, "emis": 0.1, "metal": 0.2, "spark": "ffd878", "sgrav": 3.0, "spower": 1.8},
	},
	# -- 84 -------------------------------------------------------------------------------------------------------------
	{
		"name": "DINO DIG", "file": "dig", "join": P, "group": 4, "clear": {"how": 10, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.25, 0.0), "in": "e8c890", "dust": 0.6, "extra": 0.3}, "plate": Plates.CHALK,
		"pal": ["d0587c", "4c84b0", "e0ac3c", "3c9c88", "8466a8", "8ca044", "d86c34"],
		"ui": {"text": "fff4dc", "dim": "d0b48c", "accent": "ffd068", "hot": "ff6a3a", "rad": 8, "panel": "2c1e10e0", "line": "c8a060"},
		"fx": {"grav": 26.0, "size": 0.24, "emis": 0.05, "metal": 0.0, "spark": "f0d8a0", "sgrav": 8.0, "spower": 1.0},
	},
	# -- 85 -------------------------------------------------------------------------------------------------------------
	{
		"name": "TRAFFIC JAM", "file": "traffic", "join": P, "group": 0, "clear": {"how": Clears.OWN, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.0, 0.0), "in": "ffffff", "dust": 0.9, "extra": 0.6}, "plate": Plates.FLIP,
		"pal": ["e83c70", "2a80e0", "f8c020", "14b09c", "8c50d0", "84c028", "f4521c"],
		"ui": {"text": "ffffff", "dim": "b0b8c0", "accent": "ffd82a", "hot": "ff3a2a", "rad": 8, "panel": "14181cdc", "line": "f0c020"},
		"fx": {"grav": 24.0, "size": 0.2, "emis": 0.3, "metal": 0.5, "spark": "ffd870", "sgrav": 14.0, "spower": 2.2},
	},
	# -- 86 -------------------------------------------------------------------------------------------------------------
	{
		"name": "SNAKES", "file": "snakes", "join": P, "group": 6, "clear": {"how": 10, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.95, 0.0), "in": "ffffff", "dust": 0.4, "extra": 0.35}, "plate": Plates.STONE,
		"pal": ["e04474", "2c86cc", "f0b628", "1cac8c", "8c54c8", "84b42c", "ec5c24"],
		"ui": {"text": "fff2d8", "dim": "d0b080", "accent": "ffcc58", "hot": "ff5a2a", "rad": 14, "panel": "2a160cdc", "line": "c88a44"},
		"fx": {"grav": 22.0, "size": 0.2, "emis": 0.1, "metal": 0.1, "spark": "ffd890", "sgrav": 8.0, "spower": 1.2},
	},
	# -- 87 -------------------------------------------------------------------------------------------------------------
	{
		"name": "PIPES", "file": "pipes", "join": P, "group": 0,
		"clear": {"how": 10, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.0, 0.0), "in": "60ff40", "dust": 0.0, "extra": 0.5}, "plate": Plates.STAMPED,
		"pal": ["d8406c", "2f84cc", "e8b030", "20a88c", "8654bc", "88b030", "e05c24"],
		"ui": {"text": "f0ffe8", "dim": "98b0a0", "accent": "7dff4a", "hot": "ff6a2a", "rad": 10, "panel": "0c1614dc", "line": "b0803c"},
		"fx": {"grav": 20.0, "size": 0.18, "emis": 1.0, "metal": 0.0, "spark": "90ff50", "sgrav": 10.0, "spower": 2.0},
	},
	# -- 88 -------------------------------------------------------------------------------------------------------------
	{
		"name": "MAYAN", "file": "mayan", "join": P, "group": 3, "clear": {"how": 10, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.30, 0.0), "in": "a0e8d0", "dust": 0.6, "extra": 0.4}, "plate": Plates.STONE,
		"pal": ["d43c60", "2478b4", "e4ac34", "18b090", "7a54a8", "78a834", "dc5428"],
		"ui": {"text": "f4fff0", "dim": "a0bc98", "accent": "70f0c0", "hot": "ff6a30", "rad": 0, "panel": "0c1c18dc", "line": "3aa088"},
		"fx": {"grav": 26.0, "size": 0.24, "emis": 0.3, "metal": 0.1, "spark": "90ffd8", "sgrav": -2.0, "spower": 1.8},
	},
	# -- 89 -------------------------------------------------------------------------------------------------------------
	{
		"name": "OKTOBERFEST", "file": "beer", "join": C, "group": 8, "clear": {"how": Clears.OWN, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.0, 0.0), "in": "ffffff", "dust": 0.3, "extra": 0.8}, "plate": Plates.PRINT,
		"pal": ["e0487c", "3c88d8", "f4b424", "28ac90", "8c5cc4", "90b838", "ec6424"],
		"ui": {"text": "fffaec", "dim": "c8dcf0", "accent": "ffd050", "hot": "ff5a2a", "rad": 14, "panel": "12305ce0", "line": "e8f0f8"},
		"fx": {"grav": 16.0, "size": 0.2, "emis": 0.5, "metal": 0.0, "spark": "fff8e0", "sgrav": 6.0, "spower": 1.2},
	},
	# -- 90 -------------------------------------------------------------------------------------------------------------
	{
		"name": "MUTATION", "file": "mutation", "tex": ["mutation_city", "mutation_near"], "join": F, "group": 6, "clear": {"how": 10, "cut": "balls", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 0.90, 0.0), "in": "ffffff", "dust": 0.0, "extra": 0.6}, "plate": Plates.SCREEN,
		"pal": ["f03a62", "3a7ec8", "e8a834", "22b0a0", "8a58c0", "90a83c", "e85c20"],
		"ui": {"text": "fff0ec", "dim": "b08890", "accent": "ff3a30", "hot": "ff2018", "rad": 0, "panel": "0a0610dc", "line": "c02028"},
		"fx": {"grav": 22.0, "size": 0.26, "emis": 0.3, "metal": 0.1, "spark": "ff5040", "sgrav": 6.0, "spower": 2.2},
	},
	# -- 91 -------------------------------------------------------------------------------------------------------------
	{
		"name": "EXCAVATOR", "file": "digger", "join": F, "group": 0, "clear": {"how": 10, "cut": "balls", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.0, 0.0), "in": "ffffff", "dust": 1.1, "extra": 0.5}, "plate": Plates.STAMPED,
		"pal": ["c04864", "4a7ca8", "e8b440", "3c9484", "7c5c94", "8c9a3c", "cc5c28"],
		"ui": {"text": "fff4dc", "dim": "c8b48c", "accent": "ffc81e", "hot": "ff5a1e", "rad": 4, "panel": "201a12dc", "line": "f0b81c"},
		"fx": {"grav": 30.0, "size": 0.26, "emis": 0.03, "metal": 0.0, "spark": "d8b080", "sgrav": 12.0, "spower": 1.2},
	},
	# -- 92 -------------------------------------------------------------------------------------------------------------
	{
		"name": "X-RAY", "file": "xray", "join": P, "group": 4, "clear": {"how": 10, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.20, 0.0), "in": "d8f4ff", "dust": 0.0, "extra": 0.4}, "plate": Plates.GLASS,
		"pal": ["ff6aa0", "5aa8ff", "ffd060", "40f0cc", "b484ff", "b0f060", "ff8850"],
		"ui": {"text": "e8f8ff", "dim": "80a8c0", "accent": "a0e8ff", "hot": "ff7a7a", "rad": 4, "panel": "040c14d8", "line": "6ab8e0"},
		"fx": {"grav": 16.0, "size": 0.2, "emis": 1.0, "metal": 0.0, "spark": "d0f4ff", "sgrav": 0.0, "spower": 1.8},
	},
	# -- 93 -------------------------------------------------------------------------------------------------------------
	{
		"name": "WIREFRAME", "file": "wire", "join": P, "group": 5, "clear": {"how": 10, "cut": "", "a": Vector4(0, 0, 0, 0), "b": Vector4(1.0, 0.0, 1.15, 0.0), "in": "ffffff", "dust": 0.0, "extra": 0.5}, "plate": Plates.SCREEN,
		"pal": ["ff4a90", "4aa0ff", "ffc030", "30f0b0", "b070ff", "a0f040", "ff7830"],
		"ui": {"text": "c8ffd0", "dim": "58a070", "accent": "ffb830", "hot": "ff6a30", "rad": 0, "panel": "020a06e4", "line": "38e070"},
		"fx": {"grav": 0.0, "size": 0.16, "emis": 1.6, "metal": 0.0, "spark": "80ffa0", "sgrav": 0.0, "spower": 2.2},
	},
]


static func col(k: String) -> Array:
	return OF.map(func(d: Dictionary) -> Variant: return d[k])


## A theme's painted pictures (most have none).
static func pictures(t: int) -> Array:
	return OF[t - FIRST].get("tex", []) if t >= FIRST else []


static func made(t: int) -> bool:
	return ResourceLoader.exists("res://view/more/%s.gd" % OF[t - FIRST].file)
