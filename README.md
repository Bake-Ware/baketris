# Baketris

A falling-block game for the Steam Deck (1280x800, 60 fps, its own pad, Vulkan), in Godot 4.7.1.
It is the Baketris from the Rook Deck app, on its own and in 3D.

## Modes

| Mode | |
|---|---|
| **BAKETRIS** | A 4-line clear blows every block left off the stack. They tumble and land as the new stack; rows clear in the air as they fill, and four at once blast again (five blasts in a row at most). Levels as in Marathon, no line limit. |
| **ZEN** | The BAKETRIS blast too, endless at the level-1 speed. No levels, goal or timer. Topping out clears the well with a soft blast and play goes on. |
| **MARATHON** | 150 lines, faster every ten. |
| **SPRINT** | 40 lines against the clock. |
| **ULTRA** | Two minutes. |
| **VERSUS** | 2 to 8 players, people and CPUs, a well each. Last one standing takes the round; ROUNDS TO WIN takes the match. |
| **SCORE ATTACK** | 2 to 8, side by side for a set TIME (1 to 10 minutes). Nobody is knocked out: topping out clears your stack and costs a fifth of your score. Highest score wins. |

**Energy.** Every piece adds to the tube by the well, quicker pieces and forced drops a little more, clears by their
kind; it fills more slowly the higher it is, and drains only after a pause of 1.5 s. CHARGED, SURGING, and full:
OVERDRIVE, which stays until the next hard drop. Each step adds a part to the music and pushes the theme harder. All the
numbers are in `core/energy.gd`. (About one piece a second fills it in half a minute, one and a half in a quarter.)

**Overdrive smash.** While the meter is full the smash is armed: the piece burns, the well lights up, a beam shows its
path. The next hard drop goes through everything to the floor (50 points a block x the level, on top of the drop's own),
what is left of the stack is blasted, and the meter is spent. On in BAKETRIS and ZEN; the OVERDRIVE SMASH setting allows
it in the others (without it, that drop just lets the meter drain).

**Starting a game.** MODE, its options (Marathon: start level), MUSIC, THEME, play. What the cursor is on is picked,
heard and shown; A goes on, B goes back, START plays at once with what is picked, Y opens the settings. It remembers.

## Players at one table

VERSUS and SCORE ATTACK go MODE, PLAYERS, MUSIC, THEME. On PLAYERS the controller that got there is P1 (on the Deck,
its own controls); every other controller joins with A and leaves with B (the keyboard can stand in for one). P1 moves
up and down the places: left and right make an empty place a CPU (EASY, NORMAL, HARD, BRUTAL) or empty again, and change
the match's options under them (ROUNDS TO WIN, BLAST REACH, TIME). On their own place each player's left and right set
their start level. A goes on, START plays at once: VS CPU is MODE VERSUS, A, START.

Up to four wells stand in a row, five to eight in two rows. Each has its hold, next, meter and score; one theme (a cycle
too: every ten lines of whoever has the most), one picture, one track whose layers follow the hottest meter, and one
announcer, who calls the rounds, the match, who is out, the last two and who set a blast off. Each player's sounds come
from where the well is.

**The blast between wells.** A 4-line clear (or a landing that clears four) is a shockwave: the wells next to it have the
top six rows of their stacks thrown hard, the ones after that the top two lightly (BLAST REACH: NEIGHBOURS; EVERYONE hits
every well; OFF none). In VERSUS the four rows it cleared, and some of its own stack, fly over the walls into the wells
beside it in its row: that is the attack, there is no other garbage. Everything lands again, in cells of a well, colours
and count kept across the table; a hit player's piece waits until their well has settled (two seconds or so at most) and
is lifted clear if blocks land where it was; rows that fill as it lands clear for that well's owner, and four set off its
own blast, four in a row at most across the whole table. A streak in the blaster's colour runs to every well it hits.
An OVERDRIVE smash shakes the neighbours lightly. Past 90 seconds a VERSUS round speeds everyone up a level every ten
seconds, and past level 20 shortens the time to place a piece, so that every round ends.

**CPUs.** They play with a person's presses: EASY is slow, makes mistakes and never hard-drops; NORMAL is steady and tries
for 4-line clears; HARD is quicker and holds for the I; BRUTAL is fast, exact, holds its smash until it is worth it and aims
it. Measured head to head (20 VERSUS rounds each): NORMAL beat EASY 16 times, HARD beat NORMAL 18, BRUTAL beat HARD 17.

A controller that goes during a match pauses it: A on any controller not playing takes that place, Y lets a CPU play on.
START pauses (the controller that paused has the menu).

## Controls

| Pad | Keyboard | |
|---|---|---|
| d-pad / left stick | arrows | move (hold: DAS, then ARR) |
| down | down, S | soft drop |
| up, R2 | up, space | hard drop |
| A / B / Y | X, Enter / Z, Ctrl / A | rotate right / left / half a turn |
| X, L1, R1, L2 | C, Shift | hold |
| START, VIEW | Esc, P | pause |

Menus: A picks, B goes back, left and right change. Settings and bests are in `~/.local/share/baketris/baketris.json`.

## Themes

Sixty-five, each with its own blocks, surroundings, full-screen pass, sounds and style of music, in nine groups:

| Group | |
|---|---|
| MACHINES | VOXEL TUBE, CIRCUIT, 8-BIT, 16-BIT, 32-BIT, 64-BIT, DOT LCD, TERMINAL, NIXIE, DESKTOP |
| PAGES & PAINT | PAPER, COMIC, CLAY, TOON, INVENTOR, OILS, E-INK, SCRIBBLES |
| MATERIALS | FORGE, GLACIER, CLOCKWORK, HIVE, FUZZY, MARBLES, JEWELS |
| PLACES | GARAGE, ABYSS, TEMPLE, STORM, GARDEN, CATHEDRAL, DESERT, ALIEN WORLD, METROPOLIS |
| SCIENCE | COSMOS, FRACTAL, PLANCK, AMOEBA, QUANTUM |
| SCREENS | NEON, DISCO, RETROWAVE, SQUIGGLE, VIDEO HOUR, CYBERPUNK, GLITCH, CHAT, MEMES, HOLOGRAM |
| CREATURES & NIGHT | KAIJU, BLACK SUN, ZOMBIES, PREHISTORY, WITCHCRAFT |
| PLAY & PARTY | TOYBOX, BAKERY, PINBALL, STUDS, CARDS, POPCORN |
| SEASONS | CHRISTMAS, HALLOWEEN, NEW YEAR, LUNAR NEW YEAR, SUMMER |

All original: eras, materials and genres, not anybody's brands, characters or pictures. In the THEME step L1 and R1 change
the group (favourites, all, the groups, the cycle), X marks a favourite.

**THEME CYCLE**: OFF (the picked theme), EACH GAME, EVERY 10 LINES; FROM all of them, the favourites or a group; IN ORDER
or SHUFFLE. A theme is loaded when it is wanted (a cycle's next one ahead of time), four stay in memory. One turns into the
next in 1.3 s, the blocks in place, the middle of it on the music's bar line, where the music crosses to the new style.
A new install compiles each theme's shaders the first time; the menu does that by itself while nothing is pressed.

## Install on the Deck

    tar xf baketris-deck-1.4.0.tar.gz && baketris/install.sh

It installs to `/home/deck/Games/Baketris` (give a directory to put it elsewhere); the launcher is `baketris.sh` there,
so a Steam shortcut to it survives upgrades. Needs no Proton and no root. The Steam library art is in its `steam/`:
`portrait.png`, `wide.png`, `hero.png`, `logo.png`, `icon.png`.

## Build

    GODOT=/path/to/godot-4.7.1 packaging/build.sh      # dist/baketris-deck-<version>.tar.gz

needs the official 4.7.1 export templates in `~/.local/share/godot/export_templates/4.7.1.stable`. With `BAKE=1` and a
display the shaders go in compiled (a quicker first start); after adding a shader run `tools/make_baked.sh`.

The box art: `tests/art.gd` renders its layers from the game's own blocks, `tools/compose_art.py` puts them together.

Tests (headless, no display):

    godot --headless --path . --import                                   # once
    godot --headless --path . -s tests/test_rules.gd                     # against Game.java's traces
    godot --headless --path . -s tests/test_modes.gd                     # energy, smash, blast, ZEN
    godot --headless --fixed-fps 60 --path . -s tests/test_game.gd       # pad, menus, audio logic, soak
    godot --headless --path . -s tests/test_stems.gd                     # the stems: lengths, loops
    godot --headless --path . -s tests/test_music.gd                     # styles crossing, in real time
    godot --headless --path . -s tests/test_table.gd                     # the blast across 2-8 wells
    godot --headless --fixed-fps 60 --path . -s tests/test_multi.gd      # join screen, pads, rounds, SCORE ATTACK
    godot --headless --fixed-fps 60 --path . -s tests/test_cpu.gd        # the CPU levels, head to head, eight for 10 min

`tests/shots.gd`, `tests/perf.gd`, `tests/perf_mp.gd` (tables, all wells blasting at once), `tests/perf_gpu.gd`, `tests/perf_switch.gd`, `tests/mem.gd` and `tests/art.gd` render pictures, frame times and the art; they need a
display (a headless compositor will do: `WLR_BACKENDS=headless sway`).

## How it is put together

- `core/`: `rules.gd` (rules.py, itself Game.java, in GDScript), `energy.gd`, `smash.gd`, `theme_cycle.gd`, `songs.gd`, `blast.gd` (Jolt bodies on the
  physics server), `session.gd` (a game in play, no drawing), `settings.gd`, `bot.gd` (plays behind the menu and in the soak test);
  for tables `seat.gd` (a player), `table.gd` (the match's wells and the blasts between them), `table_blast.gd` (their
  physics, all wells in one space), `cpu.gd` (the CPU levels). `multi.gd`: the join screen, the match, the pads, the HUD.
- `view/`: `board_view.gd`, `table_draw.gd` (a table's wells), `themes.gd` (the table), `themes_more.gd`, `themes_new.gd`, `themes_b1.gd` to `themes_b9.gd` (five each), `kit.gd`, `block_mesh.gd`,
  the shaders (`block_*`, `back_*`, `pass_*`; `morph.gdshader`). `ui/`: the HUD and menus. `audio/`: sound.
- Renderer: Godot's Mobile (Vulkan), 2x MSAA, one shadowed sun, glow.

## How the audio was made

Everything is synthesised here; nothing is taken from any game.

- **Music** (`tools/make_music.py`, `tools/music/`; numpy, ffmpeg): twelve melodies, each arranged and synthesised in
  sixty-five styles, one a theme: its own instruments, kit, playing and room (`styles.py`, `styles_more.py`; GARAGE, the
  grunge, is `garage.py`). Each of those is four stems, the base the same length in every style of a song, the others that
  long or exactly half of it: `base` always plays; CHARGED adds `bass2`, SURGING `gtr2`, OVERDRIVE `lead`, on bar lines with a 120 ms fade, sample-locked
  (four players started in one mix). A change of theme crosses two of those over, started in step. No tempo, pitch or filter
  changes ever. Every stem and layer combination is measured and every added note checked against its bar:
  `assets/music/report.json`; how far apart the styles are: `python3 tools/music/compare.py`.
- **Effects** (`tools/make_sfx.py`; numpy): ten a theme (`sfx_more.py` from the 21st on), and the shared ones.
- **Announcer** (`tools/make_announcer.py`; Piper, ffmpeg): Piper's en_US "joe" medium voice, pitched down and
  processed, mastered to about -11 LUFS. Loudness before and after: `assets/voice/README`.

### The songs

All in the public domain: traditional, or published before 1929 by composers who died before 1929. The notes were
written out here by hand (`tools/music/songs.py`); no MIDI, sheet-music files or recordings were used.

| Song | Composer | First published | Why it is free |
|---|---|---|---|
| Korobeiniki | Russian folk song | 19th century (words: N. Nekrasov, 1861) | traditional |
| In the Hall of the Mountain King | Edvard Grieg (d. 1907) | 1875 (Peer Gynt; published 1888) | composer died 1907 |
| Minuet in G | Christian Petzold (d. 1733) | c. 1725 | composer died 1733 |
| Ode to Joy | Ludwig van Beethoven (d. 1827) | 1824 | composer died 1827 |
| Drunken Sailor | sea shanty | sung by the 1830s | traditional |
| Can-can (Infernal Galop) | Jacques Offenbach (d. 1880) | 1858 | composer died 1880 |
| Rondo alla Turca | W. A. Mozart (d. 1791) | 1784 | composer died 1791 |
| Für Elise | Ludwig van Beethoven (d. 1827) | 1867 (written 1810) | composer died 1827 |
| Swan Lake, scene | P. I. Tchaikovsky (d. 1893) | 1877 | composer died 1893 |
| The Entertainer | Scott Joplin (d. 1917) | 1902 | published before 1929, composer died 1917 |
| Greensleeves | English ballad | registered 1580 | traditional |
| The Irish Washerwoman | Irish jig | in print by the 1790s | traditional |

## Licences

The voice: models from rhasspy/piper-voices, MIT; joe's dataset CC0. Fonts: Fira Sans, SIL OFL 1.1. Godot: MIT.
See `packaging/LICENSES.txt`.
