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

**Energy.** Playing fast fills the tube by the well: CHARGED, SURGING, OVERDRIVE. Each step adds a part to the
music and pushes the theme harder.

**Overdrive smash.** Each time the energy enters OVERDRIVE the smash arms: the piece burns, the well lights up, a
beam shows its path. The next hard drop goes through everything to the floor (50 points a block x the level, on
top of the drop's own), and what is left of the stack is blasted. One per entry; it arms again only after the
energy has fallen clearly out of OVERDRIVE (under 0.65; it starts at 0.75) and climbed back. An unused smash
keeps. On in BAKETRIS and ZEN; the OVERDRIVE SMASH setting allows it in the others.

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
lava field), GLACIER (ice, snow, aurora), VOXEL TUBE (27-cube blocks behind a CRT), TOYBOX (wooden blocks, daylight).

## Install on the Deck

    tar xf baketris-deck-1.0.0.tar.gz && baketris/install.sh

It installs to `~/Games/baketris` and prints how to add it to Steam. Needs no Proton and no root.

## Build

    GODOT=/path/to/godot-4.7.1 packaging/build.sh      # dist/baketris-deck-<version>.tar.gz

needs the official 4.7.1 export templates in `~/.local/share/godot/export_templates/4.7.1.stable`.

Tests (headless, no display):

    godot --headless --path . --import                                   # once
    godot --headless --path . -s tests/test_rules.gd                     # against Game.java's traces
    godot --headless --path . -s tests/test_modes.gd                     # energy, smash, blast, ZEN
    godot --headless --fixed-fps 60 --path . -s tests/test_game.gd       # pad, menus, audio logic, soak
    godot --headless --path . -s tests/test_stems.gd                     # the stems loop on the same frame

`tests/shots.gd`, `tests/perf.gd` and `tests/art.gd` render pictures, frame times and the Steam art; they need a
display (a headless compositor will do: `WLR_BACKENDS=headless sway`).

## How it is put together

- `core/`: `rules.gd` (rules.py, itself Game.java, in GDScript), `energy.gd`, `smash.gd`, `blast.gd` (Jolt bodies on the
  physics server), `session.gd` (a game in play, no drawing), `settings.gd`, `bot.gd` (plays behind the menu and in the soak test)
- `view/`: `board_view.gd`, `themes.gd`, `block_mesh.gd`, the shaders. `ui/`: the HUD and menus. `audio/`: sound.
- Renderer: Godot's Mobile (Vulkan), 2x MSAA, one shadowed sun, glow.

## How the audio was made

Everything is synthesised here; nothing is taken from any game.

- **Music** (`tools/make_music.py`; numpy, ffmpeg): public-domain melodies, four songs, each four stems of exactly the
  same length at 48 kHz. `base` always plays, untouched by the energy. CHARGED adds `bass2`, SURGING `gtr2`, OVERDRIVE
  `lead`; they come in and out on bar lines with a 120 ms fade, sample-locked in an AudioStreamSynchronized.
  Measurements of every stem and combination, and the check of every added note against its bar's harmony:
  `assets/music/report.json`.
- **Effects** (`tools/make_sfx.py`; numpy): ten a theme, and the shared ones.
- **Announcer** (`tools/make_announcer.py`; Piper, ffmpeg): Piper's en_US "joe" medium voice, pitched down and
  processed, mastered to about -11 LUFS. Loudness before and after: `assets/voice/README`.

## Licences

The voice: models from rhasspy/piper-voices, MIT; joe's dataset CC0. Fonts: Fira Sans, SIL OFL 1.1. Godot: MIT.
See `packaging/LICENSES.txt`.
