"""The twenty styles, one a theme: their own instruments, kit, playing and room.

Patterns are 16 steps to a bar of four (arrange.adapt puts them in three and in six-eight).
Bass: r root, o octave, f fifth, t third, d fifth below, a a step into the next bar; - holds.
Arp: the digit is which tone of the chord, upward. Chord: x X o g hits, by strength."""

from .arrange import P
from .synth import TWANG

NAMES = ["garage", "neon", "forge", "glacier", "voxel", "toybox", "abyss", "paper", "clockwork", "circuit", "temple", "bakery", "cosmos",
         "storm", "pinball", "hive", "garden", "disco", "cathedral", "desert"]

STYLES = {
    # GARAGE is garage.py: the grunge it always was.
    "neon": {                                                  # synthwave
        "room": (1.9, 6000, 220, 0.02),
        "drums": {"p44": {"kick909": ("x...x...x...x...", -6), "gated": ("....X.......X...", -8, 0.05), "hat": ("..x...x...x...x.", -18, 0.3),
                          "hat/2": ("x.x.x.x.x.x.x.x.", -25, -0.3)},
                  "fill": {"tomhi": ("..........x.x...", -12, 0.4), "tomlo": ("..............xx", -11, -0.4)}, "thin": ("hat",), "crash": "crash", "verb": 0.16},
        "parts": [P("bass", "synthbass", "r.rrr.rrr.rrr.ro", -3, 0, oct=0, gate=0.8, duck=0.6),
                  P("pad", "synthpad", "x---------------", -13, 0, reg=58, chorus=0.5, verb=0.3, duck=0.5, role_="chord") if False else
                  P("chord", "synthpad", "x-------x-------", -11, 0, reg=58, gate=1.0, chorus=0.5, verb=0.3, duck=0.5),
                  P("arp", "chip50", "0.2.4.2.0.2.5.2.", -16, 0.4, reg=64, gate=0.6, lp=3800, delay=(3, 0.45, 3), verb=0.2, duck=0.3),
                  P("mel", "supersaw", None, -5, 0, gate=0.95, verb=0.22, delay=(6, 0.3, 2)),
                  P("mel", "fmbell", None, -17, -0.3, oct=1, when="sec1", verb=0.3)],
        "bass2": P("bass", "fmbass", ["..rr.orr..rr.oaa", ".rr.r.or.rr.rofr"], 0, oct=0, gate=0.7, duck=0.5, hp=50),
        "gtr2": P("chord", "pluckpad", "..x..x.x..x..xx.", 0, reg=67, gate=0.5, chorus=0.8, verb=0.25, delay=(3, 0.35, 2)),
        "lead": P("harm", "moog", None, 0, gate=0.96, verb=0.25, delay=(4, 0.35, 3))},

    "forge": {                                                 # industrial: anvils, low brass, a machine
        "room": (1.3, 3500, 140, 0.01), "bus_drive": 1.3,
        "drums": {"p44": {"boomkick": ("x.....x.x.......", -5), "kick": ("..x.......x..x..", -8), "metal": ("....X.......X..x", -10, -0.15), "anvil": ("x..x..x.x..x..x.", -19, 0.45),
                          "ratchet": ("......x.......x.", -18, -0.5)},
                  "fill": {"anvil": ("........xxxxxxxx", -15, 0.2), "tomlo": ("............x.x.", -9)}, "thin": ("anvil",), "crash": "gong", "verb": 0.22, "drive": 1.6},
        "parts": [P("bass", "fuzzbass", "r.r.rr.r..r.rr.o", -3, 0, gate=0.7, duck=0.4),
                  P("chord", "guitar_mute", "x.xx..x.x.xx..xx", -5, 0, reg=40, voice="power", amp=11, double=11),
                  P("chord", "horn", "X-----X---------", -8, 0.1, reg=50, voice="spread", gate=0.95, verb=0.25),
                  P("chord", "choir_o", "x---------------", -15, 0, reg=55, gate=1, verb=0.4, when="sec1"),
                  P("mel", ("brass", "horn"), None, -4, -0.05, oct=-1, gate=0.9, verb=0.25),
                  P("mel", "moog", None, -10, 0.2, oct=0, drive=2.0, gate=0.9, when="sec1", verb=0.15)],
        "bass2": P("bass", "acid", ["rrr.rrr.rrr.rrof", "r.rrr.rrr.rrroaa"], 0, gate=0.6, drive=2.5, duck=0.5, hp=45),
        "gtr2": P("chord", "guitar_ring", "..x-....x-..x-x-", 0, reg=52, voice="power", amp=9, double=13, gate=0.8),
        "lead": P("harm", "brass", None, 0, gate=0.92, verb=0.3, drive=1.3)},

    "glacier": {                                               # bells, harp and voices in the cold
        "room": (3.6, 8000, 300, 0.03),
        "drums": {"p44": {"kicksoft": ("x.......x.......", -9), "icecrack": ("....x.......x...", -15, 0.2), "chime": ("x.......x...x...", -27, -0.5),
                          "shaker": ("..o...o...o...o.", -24, 0.4)}, "thin": ("icecrack",), "ducks": (), "verb": 0.5},
        "parts": [P("bass", "fingerbass", "r-------f---r---", -6, 0, gate=0.95),
                  P("arp", "harp", "0.2.4.5.6.5.4.2.", -8, -0.35, reg=57, gate=1.0, verb=0.45),
                  P("chord", "choir", "x---------------", -9, 0, reg=64, gate=1.0, verb=0.5),
                  P("chord", "slowstr", "x---------------", -13, 0, reg=52, gate=1.0, verb=0.4, voice="spread"),
                  P("mel", "celesta", None, -4, 0.1, oct=0, gate=1.0, verb=0.45, delay=(6, 0.3, 2)),
                  P("mel", "glassbell", None, -13, -0.2, oct=1, gate=1.0, verb=0.6, when="sec1")],
        "bass2": P("bass", "upright", ["r...f.r...o.f...", "r...f.o...f.r.a."], 0, gate=0.9, verb=0.1, hp=40),
        "gtr2": P("arp", "glock", ["4.5.6.7.6.5.7.6.", "7.6.5.4.5.6.7.8."], 0, reg=62, gate=0.8, verb=0.4, pan=0.4),
        "lead": P("harm", "flute", None, 0, gate=0.98, grid=2, verb=0.5)},

    "voxel": {                                                 # four channels and no more
        "room": (0.3, 6000, 300, 0.005),
        "drums": {"p44": {"chipkick": ("x.....x.x.......", -7), "chipsnare": ("....x.......x...", -9), "chiphat": ("x.x.x.x.x.x.x.xx", -19, 0.0)},
                  "fill": {"chipsnare": ("............xxxx", -11)}, "ducks": ()},
        "parts": [P("bass", "chiptri", "r.r.r.r.r.r.o.r.", -2, 0, oct=0, gate=0.85),
                  P("chord", "chiparp", "x.x.x.x.x.x.x.x.", -13, -0.35, reg=60, voice="two", gate=0.7),
                  P("mel", "chip", None, -4, 0.12, gate=0.88, delay=(3, 0.25, 1), delay_lp=9000)],
        "bass2": P("bass", "chip50", ["r.orr.orr.orr.oo", "r.orr.orr.ofr.aa"], 0, gate=0.5, hp=60),
        "gtr2": P("arp", "chip12", ["0246024602460246", "0135013501350135"], 0, reg=62, gate=0.8, pan=0.45),
        "lead": P("harm", "chip12", None, 0, gate=0.9, delay=(2, 0.3, 2), delay_lp=9000)},

    "toybox": {                                                # a toy band
        "swing": 0.28, "room": (0.6, 7000, 250, 0.008),
        "drums": {"p44": {"cajon": ("x.......x.......", -9), "woodlo": ("....x.......x...", -12, -0.3), "wood": ("..x...x...x..xx.", -17, 0.35), "tamb": ("....o.......o...", -20, 0.2),
                          "triangle": ("x...............", -24, 0.5)}, "ducks": (), "verb": 0.12, "fill": {"ratchet": ("............x...", -15)}},
        "parts": [P("bass", "tuba", "r-..f-..r-..f-..", -4, -0.1, gate=0.6, verb=0.08),
                  P("chord", "ukulele", "..x...x...x...xo", -8, 0.35, reg=64, strum=0.008, gate=0.8, verb=0.1),
                  P("mel", "toypiano", None, -4, 0.0, gate=0.95, verb=0.15),
                  P("mel", "clarinet", None, -11, -0.25, oct=-1, gate=0.8, when="sec1", verb=0.12),
                  P("arp", "musicbox", "....4...5...4.6.", -15, 0.5, reg=67, verb=0.25)],
        "bass2": P("bass", "bassoon", ["r.o.f.o.r.o.f.a.", "r.f.o.f.r.f.r.aa"], 0, gate=0.5, hp=60),
        "gtr2": P("chord", "xylo", "x.xx..x.x.xx..xx", 0, reg=69, voice="two", gate=0.6, pan=-0.35, verb=0.15),
        "lead": P("harm", "whistle", None, 0, gate=0.9, verb=0.2)},

    "abyss": {                                                 # dub, from under water
        "room": (2.6, 2600, 120, 0.03), "bus_eq": [(20, 0), (2500, 0), (6000, -4), (12000, -10), (24000, -20)],
        "drums": {"p44": {"kick808": ("......x.......x.", -5), "rim": ("....x.......x...", -13, 0.2), "hat": ("..o...o...o...o.", -22, -0.3), "drop": ("x..........x....", -20, 0.5),
                          "openhat": ("......o.........", -24, -0.4)}, "thin": ("rim",), "ducks": ("kick808",), "verb": 0.4},
        "parts": [P("bass", "subbass", "r---..r-f-..o-r-", -1, 0, gate=0.85),
                  P("chord", "epiano", "....x-......x-..", -8, -0.2, reg=60, gate=0.6, delay=(6, 0.55, 4), delay_lp=2200, verb=0.35),
                  P("chord", "synthpad", "x---------------", -13, 0, reg=55, gate=1.0, lp=900, chorus=0.3, verb=0.4),
                  P("mel", "melodica", None, -5, 0.1, gate=0.9, lp=2600, delay=(6, 0.4, 3), delay_lp=1800, verb=0.35)],
        "bass2": P("bass", "fingerbass", ["..r.f.r...r.o.f.", "r..rf..ro..rf.a."], 0, gate=0.7, lp=1500, hp=45, verb=0.1),
        "gtr2": P("chord", "organ", "..x...x...x...x.", 0, reg=66, gate=0.35, lp=2400, pan=0.35, delay=(3, 0.4, 3), delay_lp=2000, verb=0.3),
        "lead": P("harm", "vibes", None, 0, gate=1.0, grid=2, verb=0.45, delay=(6, 0.4, 3), delay_lp=2500)},

    "paper": {                                                 # a folk trio, close and dry
        "swing": 0.12, "room": (0.7, 5500, 200, 0.01),
        "drums": {"p44": {"cajon": ("x.....x.x.......", -8), "cajonslap": ("....x.......x...", -12, 0.1), "brush": ("x.o.x.o.x.o.x.o.", -19, -0.25), "shaker": ("..x...x...x...x.", -21, 0.35)},
                  "thin": ("cajonslap",), "ducks": (), "verb": 0.1},
        "parts": [P("bass", "upright", "r---..f-r---f-a-", -5, 0, gate=0.9),
                  P("arp", "nylon", "0.2.4.3.0.3.4.2.", -6, -0.4, reg=52, gate=1.0, verb=0.12),
                  P("chord", "steel", "x..xo.x.x..xo.xo", -12, 0.45, reg=59, strum=0.012, gate=0.9, verb=0.1),
                  P("mel", "recorder", None, -4, 0.05, gate=0.92, grace=True, verb=0.18),
                  P("mel", "nylon", None, -10, -0.2, when="sec1", gate=1.0, verb=0.1)],
        "bass2": P("bass", "nylon", ["r.f.o.f.r.f.o.a.", "r.fro.f.r.fro.aa"], 0, oct=0, gate=0.9, hp=55),
        "gtr2": P("chord", "banjo", "..xox.xo..xox.xo", 0, reg=66, strum=0.006, voice="two", gate=0.5, pan=0.4, verb=0.08),
        "lead": P("harm", "whistle", None, 0, gate=0.92, verb=0.22)},

    "clockwork": {                                             # a baroque band inside a clock
        "room": (1.2, 6000, 220, 0.012),
        "drums": {"p44": {"tick": ("x...x...x...x...", -12, 0.25), "tock": ("..x...x...x...x.", -13, -0.25), "ratchet": ("............x...", -17, 0.4), "woodlo": ("x.......x.......", -13),
                          "chime": ("x...............", -22, 0.3)}, "ducks": (), "verb": 0.12, "fill": {"ratchet": ("........x...x...", -15, -0.3)}},
        "parts": [P("bass", "bassoon", "r-..r-..f-..r-a-", -5, -0.15, gate=0.75, verb=0.12),
                  P("arp", "harpsi", "0242024203420342", -7, 0.3, reg=57, gate=0.8, verb=0.12),
                  P("chord", "pizz", "x...x...x...x.x.", -9, -0.35, reg=60, gate=0.6, verb=0.18),
                  P("mel", "harpsi", None, -4, 0.0, gate=0.95, grace=True, verb=0.15),
                  P("mel", "celesta", None, -12, 0.35, oct=1, when="sec1", verb=0.25)],
        "bass2": P("bass", "pizz", ["r.f.o.f.r.f.o.a.", "r.rff.rro.off.aa"], 0, gate=0.8, hp=45, verb=0.15),
        "gtr2": P("chord", "spicc", "x.xxx.xxx.xxx.xx", 0, reg=64, gate=0.5, chorus=0.6, verb=0.2),
        "lead": P("harm", "oboe", None, 0, gate=0.9, verb=0.22)},

    "circuit": {                                               # electro: broken beats, FM, acid
        "room": (0.5, 9000, 400, 0.006),
        "drums": {"p44": {"kick909": ("x..x......x.....", -5), "tightsnare": ("....X..x.x..X...", -9), "hat": ("x.xxx.xxx.xxx.xx", -20, 0.25), "glitch": ("..x....x......x.", -20, -0.5),
                          "blip": (".......x.....x..", -18, 0.5), "clap": ("............x...", -14)},
                  "fill": {"tightsnare": ("........x.xxxxxx", -13), "zap": ("..........x.....", -15)}, "thin": ("glitch",), "verb": 0.08, "drive": 1.2},
        "parts": [P("bass", "fmbass", "r..r..o.r.r..fro", -2, 0, gate=0.6, duck=0.4),
                  P("arp", "chip12", "0.4.2.5.0.4.6.5.", -15, -0.4, reg=67, gate=0.4, delay=(3, 0.4, 2), delay_lp=8000),
                  P("chord", "fmbell", "x.....x...x.....", -14, 0.3, reg=66, gate=0.5, delay=(5, 0.4, 2), verb=0.1),
                  P("mel", "chip50", None, -5, 0.05, gate=0.75, lp=6000, chorus=1.1),
                  P("mel", "fmbell", None, -13, 0, when="sec1", gate=0.8, delay=(3, 0.3, 2))],
        "bass2": P("bass", "acid", ["r.ror.rfr.ror.oa", "rr.orr.frr.oofaa"], 0, gate=0.55, drive=1.8, duck=0.4, hp=60),
        "gtr2": P("arp", "fmbell", ["8.6.4.6.8.7.5.4.", "4688468846884688"], 0, reg=58, gate=0.4, pan=0.4, delay=(2, 0.35, 2)),
        "lead": P("harm", "supersaw", None, 0, gate=0.85, delay=(3, 0.35, 3))},

    "temple": {                                                # drums in the trees
        "room": (1.6, 4000, 160, 0.02),
        "drums": {"p44": {"tomlo": ("x..x..x.x..x..x.", -8, -0.2), "conga": ("..x..x....x..x..", -12, 0.3), "congahi": ("....x..x....x..x", -13, 0.45), "shaker": ("xoxoxoxoxoxoxoxo", -22, -0.4),
                          "woodlo": ("x...x...x...x...", -19, 0.1), "boomkick": ("x...............", -9)},
                  "fill": {"tomhi": ("........x.xxx.xx", -12, 0.2)}, "thin": ("congahi",), "ducks": ("boomkick",), "verb": 0.2},
        "parts": [P("drone", "digeridoo", "x-------x---x---", -9, -0.05, oct=0, gate=0.95, verb=0.1),
                  P("bass", "logs", "r..r..f.r..r..o.", -4, 0, oct=1, gate=0.9, verb=0.1),
                  P("arp", "marimba", "0.24.2.40.24.5.4", -7, 0.35, reg=59, gate=0.9, verb=0.2),
                  P("mel", "panflute", None, -4, -0.1, gate=0.9, verb=0.35),
                  P("mel", "kalimba", None, -12, 0.3, when="sec1", gate=1.0, verb=0.25)],
        "bass2": P("bass", "marimba", ["r.rf.ro.r.rf.roa", "rr.frr.orr.frofa"], 0, oct=0, gate=0.9, hp=45, verb=0.1),
        "gtr2": P("arp", "kalimba", ["4.6.5.7.4.6.5.8.", "5.7.6.4.5.7.8.6."], 0, reg=60, gate=1.0, pan=-0.4, verb=0.25),
        "lead": P("harm", "ocarina", None, 0, gate=0.92, grid=2, verb=0.4)},

    "bakery": {                                                # a cafe: accordion, brushes, the pump
        "swing": 0.45, "room": (0.8, 6000, 220, 0.01),
        "drums": {"p44": {"brush": ("....x.......x...", -13, 0.15), "swish": ("x.......x.......", -18, -0.2), "ride": ("x...x.o.x...x.o.", -24, 0.35), "kicksoft": ("x.......x.......", -13), "spoon": ("......x.......x.", -20, -0.4)},
                  "ducks": (), "verb": 0.1, "fill": {"pot": ("..........x.x...", -18, 0.4)}},
        "parts": [P("bass", "upright", "r---f---r---d-a-", -4, 0, gate=0.9),
                  P("chord", "steel", "o...X...o...X...", -7, 0.4, reg=58, strum=0.010, gate=0.45, verb=0.08),
                  P("mel", "reed", None, -5, -0.05, gate=0.92, grace=True, verb=0.15),
                  P("chord", "reed", "....x-......x-..", -14, -0.35, reg=62, gate=0.6, verb=0.12),
                  P("mel", "vibes", None, -13, 0.3, when="sec1", verb=0.2)],
        "bass2": P("bass", "upright", ["r.t.f.o.r.t.f.a.", "r.f.t.f.o.f.t.a."], 0, gate=0.85, hp=45),
        "gtr2": P("chord", "nylon", "..o.x.o...o.x.oo", 0, reg=66, strum=0.008, gate=0.5, pan=-0.4, verb=0.1),
        "lead": P("harm", "clarinet", None, 0, gate=0.9, verb=0.2)},

    "cosmos": {                                                # space rock: motorik, organ, theremin
        "room": (4.2, 6500, 220, 0.04),
        "drums": {"p44": {"kick": ("x.x...x.x.x...x.", -8), "snare": ("....x.......x...", -12), "ride": ("x.x.x.x.x.x.x.x.", -24, 0.35), "openhat": ("..............x.", -24, -0.3)},
                  "fill": {"tomhi": ("........xx......", -13, 0.3), "tomlo": ("..........xx.xx.", -12, -0.3)}, "thin": ("snare",), "crash": "swell", "verb": 0.22},
        "parts": [P("bass", "moog", "r.r.r.r.r.r.r.f.", -3, 0, oct=0, gate=0.75, lp=900, duck=0.3),
                  P("arp", "organ", "0246420202464202", -10, -0.35, reg=60, gate=0.9, verb=0.3, delay=(3, 0.35, 2)),
                  P("chord", "mellotron", "x---------------", -10, 0.1, reg=60, gate=1.0, voice="spread", verb=0.45),
                  P("mel", "theremin", None, -4, 0.0, gate=0.99, verb=0.5, delay=(8, 0.35, 3)),
                  P("mel", "mellotron", None, -12, 0.3, oct=-1, when="sec1", gate=0.98, verb=0.4)],
        "bass2": P("bass", "synthbass", ["rrorrrorrrorrrof", "r.orr.orr.orr.oa"], 0, gate=0.65, hp=45, duck=0.4),
        "gtr2": P("chord", "organ", "x-x.x-x.x-x.x-xx", 0, reg=65, gate=0.7, trem=(0.5, 5.6), pan=0.35, verb=0.3),
        "lead": P("harm", "moog", None, 0, gate=0.96, verb=0.45, delay=(6, 0.4, 3))},

    "storm": {                                                 # an orchestra in weather
        "room": (2.8, 5000, 150, 0.03),
        "drums": {"p44": {"timp": ("x.......x.....xx", -9, -0.15), "taiko": ("x...x..x....x...", -10, 0.1), "roll": ("..............x.", -16, 0.2), "tamb": ("....x.......x...", -24, 0.4)},
                  "fill": {"taikohi": ("........x.x.xxxx", -13, 0.2), "swell": ("........x.......", -15)}, "thin": ("taiko",), "crash": "thunder", "ducks": (), "verb": 0.35},
        "parts": [P("bass", ("strings", "pizz"), "r.r.r.r.r.r.r.f.", -5, 0.25, gate=0.6, verb=0.2),
                  P("arp", "spicc", "0020402000204030", -6, -0.3, reg=52, gate=0.6, chorus=0.5, verb=0.22),
                  P("chord", "horn", "x-------x-------", -9, 0.2, reg=55, gate=0.97, voice="spread", verb=0.35),
                  P("mel", ("strings", "horn"), None, -4, 0.0, gate=0.97, verb=0.32),
                  P("mel", "strings", None, -9, -0.3, oct=1, when="sec1", gate=0.97, verb=0.35)],
        "bass2": P("bass", "spicc", ["rr.rr.rrrr.rr.oa", "rrr.rrr.rrr.rofa"], 0, gate=0.6, hp=40, verb=0.15),
        "gtr2": P("chord", "tremstr", "x-------x-------", 0, reg=67, gate=1.0, chorus=0.7, verb=0.3),
        "lead": P("harm", "brass", None, 0, gate=0.93, verb=0.35)},

    "pinball": {                                               # surf: spring reverb, combo organ
        "room": (1.4, 4200, 450, 0.035),
        "drums": {"p44": {"kick": ("x.....x.x.x.....", -7), "snare": ("....x..x....x...", -9), "ride": ("x.x.x.x.x.x.x.x.", -22, 0.3), "cowbell": ("x...x...x...x...", -24, -0.45)},
                  "fill": {"snare": ("..........xxxxxx", -12), "tomlo": ("........x.......", -10, -0.3), "tomhi": ("......x.........", -11, 0.3)}, "crash": "crash", "verb": 0.22},
        "parts": [P("bass", "fingerbass", "r.r.f.r.r.r.f.o.", -4, 0, gate=0.7),
                  P("chord", "surf", "..x...x...x...xx", -9, 0.4, reg=60, strum=0.006, gate=0.5, amp=1.6, cab=TWANG, verb=0.35),
                  P("chord", "organ", "x...x...x...x...", -14, -0.35, reg=64, gate=0.35, trem=(0.35, 6.5)),
                  P("mel", "surf", None, -3, -0.05, oct=-1, gate=0.95, amp=2.2, cab=TWANG, verb=0.45),
                  P("mel", "organ", None, -12, 0.25, when="sec1", gate=0.85, trem=(0.4, 6.8), verb=0.15)],
        "bass2": P("bass", "slap", ["r.rof.r.r.rof.aa", "rr.orr.frr.oofaa"], 0, gate=0.6, hp=50),
        "gtr2": P("chord", "surf", "xxxx.xxxxxxx.xxx", 0, reg=67, voice="two", gate=0.6, amp=1.8, cab=TWANG, pan=0.45, verb=0.35),
        "lead": P("harm", "organ", None, 0, gate=0.9, trem=(0.4, 6.6), verb=0.25)},

    "hive": {                                                  # steel pans and congas in the sun
        "swing": 0.10, "room": (0.9, 7500, 250, 0.01),
        "drums": {"p44": {"kicksoft": ("x..x..x.x..x..x.", -9), "conga": ("....x......x....", -12, 0.35), "congahi": ("..x...x.x.....xx", -13, 0.45), "shaker": ("xoxxxoxxxoxxxoxx", -21, -0.4),
                          "clave": ("x..x..x...x.x...", -19, -0.25), "cowbell": ("....x.......x...", -25, 0.1)}, "ducks": (), "thin": ("conga",), "verb": 0.1},
        "parts": [P("bass", "fingerbass", "r--r--o-r--f--o-", -4, 0, gate=0.75),
                  P("arp", "marimba", "0.2.4.2.3.5.4.2.", -8, -0.4, reg=60, gate=0.8, verb=0.12),
                  P("chord", "tremstr", "x---------------", -16, 0, reg=62, gate=1.0, chorus=0.9, verb=0.2),
                  P("chord", "nylon", "x..x..x...x.x...", -10, 0.4, reg=62, strum=0.006, gate=0.5, verb=0.1),
                  P("mel", "steelpan", None, -3, 0.05, gate=1.0, rep=1, verb=0.2)],
        "bass2": P("bass", "upright", ["r..r.fo.r..r.fa.", "r.f.o..fr.f.o.aa"], 0, gate=0.8, hp=45),
        "gtr2": P("chord", "kalimba", "x.xx.x.xx.xx.x.x", 0, reg=69, voice="two", gate=0.9, pan=0.35, verb=0.15),
        "lead": P("harm", "flute", None, 0, gate=0.88, verb=0.2)},

    "garden": {                                                # koto, bamboo flute, a drum far off
        "room": (2.2, 5000, 200, 0.025),
        "drums": {"p44": {"taiko": ("x.......x.......", -11, -0.1), "taikohi": ("......x.......xx", -16, 0.2), "clave": ("....x.......x...", -20, 0.35), "wood": ("............x...", -20, -0.4)},
                  "ducks": (), "thin": ("taikohi",), "verb": 0.4, "fill": {"drop": ("..........x...x.", -22, 0.5)}},
        "parts": [P("bass", "koto", "r-------f---r---", -6, -0.1, oct=0, gate=1.0, verb=0.2),
                  P("arp", "koto", "0..24...5.4.2...", -7, 0.3, reg=57, gate=1.0, verb=0.25),
                  P("chord", "shamisen", "....x.......x.x.", -13, -0.4, reg=57, voice="two", gate=0.6, verb=0.15),
                  P("mel", "shaku", None, -4, 0.0, gate=0.96, verb=0.4),
                  P("mel", "koto", None, -9, 0.25, when="sec1", gate=1.0, verb=0.25)],
        "bass2": P("bass", "shamisen", ["r..rf..or..rf.a.", "r.r.f.o.r.r.f.aa"], 0, oct=0, gate=0.7, hp=55, verb=0.1),
        "gtr2": P("arp", "shamisen", ["0.02.0.40.02.0.5", "4.42.0.24.45.4.2"], 0, reg=62, gate=0.6, pan=0.35, verb=0.15),
        "lead": P("harm", "koto", None, 0, gate=1.0, oct=0, verb=0.3)},

    "disco": {                                                 # four on the floor, strings, wah
        "room": (1.1, 7000, 260, 0.012),
        "drums": {"p44": {"kick909": ("x...x...x...x...", -5), "clap": ("....x.......x...", -10), "openhat": ("..x...x...x...x.", -18, 0.25), "hat": ("x..xx..xx..xx..x", -22, -0.25), "tamb": ("....x.......x...", -23, 0.4)},
                  "fill": {"snap": ("..........x.x.x.", -16, 0.2)}, "crash": "crash", "thin": ("openhat",), "verb": 0.12},
        "parts": [P("bass", "slap", "r.o.r.o.r.o.f.o.", -3, 0, gate=0.6, duck=0.25),
                  P("chord", "wah", ".xx..x.xx..x.xx.", -8, 0.4, reg=62, gate=0.5, verb=0.08),
                  P("chord", "strings", "x-------x-------", -11, 0, reg=64, gate=0.95, chorus=0.6, verb=0.25),
                  P("mel", "strings", None, -4, -0.1, oct=0, gate=0.94, chorus=0.5, verb=0.22),
                  P("mel", "strings", None, -9, 0.2, oct=1, when="sec1", gate=0.94, verb=0.25),
                  P("chord", "stab", "x.....x.........", -12, -0.3, reg=62, gate=0.3, when="sec1", verb=0.15)],
        "bass2": P("bass", "synthbass", ["..or..or..or.foa", ".ror.ror.ror.ofa"], 0, gate=0.5, duck=0.4, hp=50),
        "gtr2": P("chord", "epiano", "x.x..x.x..x.x.x.", 0, reg=67, gate=0.5, pan=-0.35, chorus=0.9, verb=0.12),
        "lead": P("harm", "brass", None, 0, gate=0.75, verb=0.2)},

    "cathedral": {                                             # the organ, the choir, the bells
        "room": (5.0, 4500, 160, 0.045),
        "drums": {"p44": {"timp": ("x.......x.......", -12), "gong": ("x...............", -24, 0.2)}, "ducks": (), "verb": 0.4, "fill": {"roll": ("............x.x.", -20)}},
        "parts": [P("bass", "pipes", "r---r---f---r-a-", -5, 0, oct=0, gate=0.95, verb=0.25),
                  P("chord", "pipes", "x-------x-------", -9, 0, reg=57, gate=0.97, verb=0.35),
                  P("chord", "choir", "x---------------", -10, 0, reg=62, gate=1.0, verb=0.5, chorus=0.3),
                  P("mel", "pipes", None, -4, 0.0, gate=0.95, verb=0.35),
                  P("mel", "choir_o", None, -9, 0.15, when="sec1", gate=0.98, verb=0.5)],
        "bass2": P("bass", "pipes", ["r.f.o.f.r.f.o.a.", "r.r.f.f.o.o.f.aa"], 0, oct=0, gate=0.8, hp=40, verb=0.2),
        "gtr2": P("arp", "pipes", ["0246424602464246", "4642464246424642"], 0, reg=62, gate=0.85, pan=0.3, verb=0.3),
        "lead": P("harm", "tubular", None, 0, gate=1.0, runs=False, verb=0.45)},

    "desert": {                                                # oud, ney, hand drums
        "swing": 0.06, "room": (1.2, 5000, 200, 0.015),
        "drums": {"p44": {"dum": ("x.....x.x.......", -8, -0.05), "tek": ("..x.x.....x.x.xx", -13, 0.25), "tamb": ("..x...x...x...x.", -21, 0.4), "shaker": ("x.o.x.o.x.o.x.o.", -24, -0.4)},
                  "fill": {"tek": ("........x.xxx.xx", -14, -0.2)}, "thin": ("tek",), "ducks": (), "verb": 0.18},
        "parts": [P("bass", "oud", "r-..r-r-f-..r-o-", -5, -0.15, oct=0, gate=0.8, verb=0.1),
                  P("drone", "sitar", "x-----x-x-----x-", -13, 0.35, oct=1, gate=0.95, verb=0.2),
                  P("chord", "bouzouki", "..x.x.x...x.x.xo", -10, 0.4, reg=59, voice="two", strum=0.006, gate=0.5, verb=0.12),
                  P("mel", "ney", None, -5, 0.0, gate=0.95, grace=True, verb=0.3),
                  P("mel", "oud", None, -8, -0.2, oct=-1, rep=1, gate=0.8, verb=0.12)],
        "bass2": P("bass", "upright", ["r.rf.rr.r.rf.ro.", "r.r.f.rro.f.r.aa"], 0, gate=0.75, hp=45),
        "gtr2": P("arp", "bouzouki", ["0.00.20.4.44.20.", "4.42.0.24.45.42."], 0, reg=62, gate=0.5, pan=0.4, verb=0.12),
        "lead": P("harm", "sitar", None, 0, gate=1.0, verb=0.25)},
}

from .styles_more import MORE  # noqa: E402

STYLES.update(MORE)
NAMES += list(MORE)
