# Baketris

A falling-block game for the Steam Deck (1280x800, 60 fps, its own pad, Vulkan), in Godot 4.7.1.
It is the Baketris from the Rook Deck app, on its own and in 3D.

## Modes

| Mode | |
|---|---|
| **BAKETRIS** | A 4-line clear blows every block left off the stack. They tumble and land as the new stack; rows they fill clear, and may blast again (two blasts in a row at most). Levels as in Marathon, no line limit. |
| **ZEN** | The BAKETRIS blast too, endless at the level-1 speed. No levels, goal or timer. Topping out clears the well with a soft blast and play goes on. |
| **MARATHON** | 150 lines, faster every ten. |
| **SPRINT** | 40 lines against the clock. |
| **ULTRA** | Two minutes. |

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

GARAGE (painted crates, brick and a swinging lamp), NEON (tubes, rings, a grid floor), FORGE (cracked crust over a
lava field), GLACIER (ice, snow, aurora), VOXEL TUBE (27-cube blocks behind a CRT), TOYBOX (wooden blocks, daylight),
ABYSS (glowing shells, kelp, jellyfish), PAPER (folded blocks, cut-out mountains), CLOCKWORK (enamelled brass among
turning gears), CIRCUIT (chips on a board), TEMPLE (carved stone in a jungle), BAKERY (iced buns, an oven), COSMOS (cut
gems, a ringed planet), STORM (glazed blocks in copper, rain and lightning), PINBALL (lit plastic and chrome), HIVE
(honey in wax), GARDEN (lacquer and gold at dusk), DISCO (mirror tiles), CATHEDRAL (stained glass in stone), DESERT
(glazed tiles, dunes). Each has its own sounds and its own style of music.

**THEME CYCLE**: OFF (the picked theme), EACH GAME (the next one every new game), EVERY 10 LINES (changes in play: the
surroundings fade over, the well and the piece never). **CYCLE ORDER**: IN ORDER, or SHUFFLE (all of them before any
comes again). Every theme is built while the game starts and kept, so a change costs nothing; the music crosses to the
new theme's style at the next bar line, at the same place in the song.

## Install on the Deck

    tar xf baketris-deck-1.2.0.tar.gz && baketris/install.sh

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

`tests/shots.gd`, `tests/perf.gd`, `tests/perf_switch.gd` and `tests/art.gd` render pictures, frame times and the art; they need a
display (a headless compositor will do: `WLR_BACKENDS=headless sway`).

## How it is put together

- `core/`: `rules.gd` (rules.py, itself Game.java, in GDScript), `energy.gd`, `smash.gd`, `theme_cycle.gd`, `songs.gd`, `blast.gd` (Jolt bodies on the
  physics server), `session.gd` (a game in play, no drawing), `settings.gd`, `bot.gd` (plays behind the menu and in the soak test)
- `view/`: `board_view.gd`, `themes.gd`, `themes_more.gd`, `themes_new.gd`, `block_mesh.gd`, the shaders. `ui/`: the HUD and menus. `audio/`: sound.
- Renderer: Godot's Mobile (Vulkan), 2x MSAA, one shadowed sun, glow.

## How the audio was made

Everything is synthesised here; nothing is taken from any game.

- **Music** (`tools/make_music.py`, `tools/music/`; numpy, ffmpeg): twelve melodies, each arranged and synthesised in
  twenty styles, one a theme: its own instruments, kit, playing and room (`styles.py`; GARAGE, the grunge, is `garage.py`).
  Each of those is four stems of exactly the same length at 48 kHz, the same length in every style of a song: `base`
  always plays; CHARGED adds `bass2`, SURGING `gtr2`, OVERDRIVE `lead`, on bar lines with a 120 ms fade, sample-locked in
  an AudioStreamSynchronized. A change of theme crosses two of those over, started in step. No tempo, pitch or filter
  changes ever. Every stem and layer combination is measured and every added note checked against its bar:
  `assets/music/report.json`; how far apart the styles are: `python3 tools/music/compare.py`.
- **Effects** (`tools/make_sfx.py`; numpy): ten a theme, and the shared ones.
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
