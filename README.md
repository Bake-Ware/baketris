<p align="center"><img src="assets/steam/logo.png" alt="Baketris" width="560"></p>

**A love letter to Tetris.**

> Baketris is an unofficial fan project. It is not affiliated with or endorsed by The Tetris Company;
> Tetris is a trademark of The Tetris Company.

<p align="center"><img src="docs/play.gif" alt="A game on a phone: a 4-line clear blows the stack apart, then OVERDRIVE and the smash" width="270"></p>

A falling-block game in 3D, made with Godot 4.7.1, for the Steam Deck, Windows, macOS, Linux and Android phones
(and iPhones, built from source). A 4-line clear blows what is left of the stack apart and the blocks tumble down
into a new one. Playing fast charges a meter to OVERDRIVE, whose next hard drop smashes straight through to the floor.
There are 94 themes, each with its own blocks, world, sounds and style of music, and up to eight players at one table,
people and CPUs, whose blasts land in each other's wells. The music is played live from notes: bring any MIDI file, or find
one in the game, and all 94 themes play it in their own style.

## Download

From the [Releases page](https://github.com/Bake-Ware/baketris/releases), or from <https://baketris.bake.systems>.

| Platform | File | First run |
|---|---|---|
| Windows 10/11, x86_64 | `baketris-<version>-windows-x86_64.zip` | Unpack it into a folder and run `Baketris.exe`; the `.dll` beside it plays the music, so keep them together. It is not code-signed, so SmartScreen may warn: **More info**, then **Run anyway**. |
| macOS 10.13+ (Intel and Apple silicon) | `baketris-<version>-macos.zip` | See [below](#macos-the-first-time): it is not signed or notarised. |
| Linux x86_64 | `baketris-<version>-linux-x86_64.tar.gz` | `tar xf baketris-*-linux-x86_64.tar.gz && baketris/baketris.sh`, or `baketris/install.sh` to put it in `~/Games/Baketris` and the desktop's menu. Vulkan needed. |
| Steam Deck | `baketris-<version>-deck.tar.gz` | In Desktop Mode, `tar xf baketris-*-deck.tar.gz && baketris/install.sh`; it tells you how to add it to Steam (no Proton). |
| Android 7+, arm64 | `baketris-<version>-android.apk` | Open it on the phone and allow installing from that app, or `adb install`. It is `systems.bake.baketris3d`; Vulkan, or OpenGL ES 3 where there is none. |
| A browser (iPhone and iPad too) | <https://baketris.bake.systems/play/> | Nothing to install; about 15 MB to start, each theme's sounds fetched as it comes. See [below](#in-a-browser). |
| iPhone | none yet | Play in Safari (above), or build it yourself from source with Xcode (see [Building](#building)); there is no App Store or TestFlight build yet. |

### macOS, the first time

The app is not signed with an Apple Developer ID or notarised, so macOS will not open it with a double-click the
first time. Unzip it and drag **Baketris.app** to Applications, then either:

- double-click it, press **Done** (or **OK**) on the warning, open **System Settings > Privacy & Security**, scroll
  down to "Baketris was blocked..." and press **Open Anyway**, then confirm; (on macOS 14 and older a right-click on
  the app, **Open**, **Open** does the same), or
- in Terminal: `xattr -dr com.apple.quarantine /Applications/Baketris.app`

After that it opens normally.

### In a browser

The same game, built for the web (`baketris-<version>-web.zip` is the folder served at `/play/`). It differs from the
downloads: it draws with WebGL 2 (Godot's Compatibility renderer), the blocks' chunks and sparks are worked out on the
CPU, the sound effects have no panning or limiter, and a theme can stutter the first time it comes on while its shaders
compile. An iPhone or iPad starts on LIGHT graphics at 70% resolution. Settings and bests are kept in the browser's
storage; fetched themes stay cached, so it plays offline once they have been fetched. Only Chromium has been tried.

## Your own songs

Any Standard MIDI File (`.mid`, `.midi`) becomes the game's music. The game finds the tune, the bass, the chords and the drums in
it, works out the harmony bar by bar, and the theme that is on plays it with its own instruments: a rag on 8-BIT's square waves,
a hymn on GARAGE's guitars. The energy's added layers come in as ever; where a file has nothing for one, it is made from the
harmony. MUSIC and SETTINGS have two ways to a song:

- **FIND SONGS**: a library of about 3,400 free pieces, on shelves (FAMOUS, RAGTIME, FOLK, SPOOKY, FAST, CHRISTMAS, BACH, BEETHOVEN...)
  and searchable by title, composer, instrument or style, with a pad, a finger or a keyboard. A plays a piece at once in the theme
  that is on; KEEP IT puts it among your songs. The list is part of the game and the thirty-two on the first shelf too; the others
  are fetched from baketris.bake.systems when you play them. Each shows its composer, its licence and where it comes from.
- **ADD A MIDI**: the system's file picker (Android, desktop, browser); a folder's files in a list you can use with a pad (`Downloads`,
  `Music`, and `midi` beside the game: a file saved there shows up by itself); a link. A file can also be
  dropped on the window or the page, opened with Baketris or shared to it (Android), or named on the command line.
  In a browser a link works only where the other site allows its files to be read by other pages; most do not. Save the file and choose it.

Songs you add stay on your device (`songs/` in the game's user folder, or the browser's storage): the game sends nothing anywhere. They
stand in the MUSIC step and the SONG setting with the built-in ones, CYCLE plays them too, and YOUR SONGS renames and removes them.
Formats 0 and 1 are read, up to 4 MB; format 2 (loose patterns) is refused. A MIDI file from the web may be somebody's
copyright: that is between you and them, for your own ears.

The library's pieces come from the [Mutopia Project](https://www.mutopiaproject.org), the [Open Hymnal](http://openhymnal.org) and
[Wikimedia Commons](https://commons.wikimedia.org), all in the public domain or under Creative Commons BY or BY-SA licences, and from
twenty-two old tunes set for the game by hand (`tools/library/`). Every one went through the game's own arranger first; what came out
dull, or did not read, was left out. The full list with licences and links is
[SOURCES.txt](https://baketris.bake.systems/midi/SOURCES.txt).

## Pictures

![Six of the 94 themes: FORGE, GARDEN, DESERT, COSMOS, BAKERY, PAPER](docs/themes.jpg)

![Six of the new ones: MUTATION, EXCAVATOR, DEEP SEA, ANCIENT EGYPT, SNAKES, CAMPFIRE](docs/themes_new.jpg)

![A 4-line clear in GARAGE: the stack blown apart](docs/blast.jpg)

![Four players at one table in COSMOS: one well's blast thrown into its neighbours](docs/table.jpg)

![On a phone, upright: GLACIER, STORM, RETROWAVE, and the menu](docs/phone.jpg)

## Modes

| Mode | |
|---|---|
| **BAKETRIS** | A 4-line clear blows every block left off the stack. They tumble and land as the new stack; rows clear in the air as they fill, and four at once blast again (five blasts in a row at most). Levels as in Marathon, no line limit. |
| **ZEN** | The BAKETRIS blast too, endless at the level-1 speed. No levels, goal or timer. Topping out clears the well with a soft blast and play goes on. Its best score is kept while you play. |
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

**Banking it.** HOLD while the meter is full and the charge goes into the hold slot with the piece: the meter empties
and charges again from nothing, and the held piece crackles with arcs and shakes in its slot. Swap it back into play and
it comes out armed: its hard drop is the smash, and the meter is not touched, so with the meter full again two smashes
are lined up (the one in play first). Held again, the charge goes back with it; a charged piece that locks on its own
hands its charge to the next. It lasts through clears, blasts and theme changes, and goes with the game. Every player at
a table has their own; HARD and BRUTAL CPUs keep a banked charge until they want a smash.

**The menus** are drawn over a game the CPU is playing in the theme that is on (it cycles the themes as it
clears lines, and the music plays); the wizard's MUSIC and THEME show and play on it.

**Starting a game.** MODE, its options (Marathon: start level), MUSIC, THEME, play. What the cursor is on is picked,
heard and shown; A goes on, B goes back, START plays at once with what is picked, Y opens the settings. It remembers.

**Settings worth knowing.** SCREEN SHAKE and REDUCE FLASHES calm the blasts. BENCHMARK plays a fixed run of about a minute
through several themes and shows the frame rate, the slowest 1%, the GPU's time and the render scale; the same is written
to `benchmark.txt` in the game's user folder.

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

| | Pad (the Deck's own, or any) | Keyboard |
|---|---|---|
| move | d-pad / left stick (hold: DAS, then ARR) | left / right |
| soft drop | down | down, S |
| hard drop | up, R2 | up, space |
| rotate right / left / half a turn | A / B / Y | X, Enter / Z, Ctrl / A |
| hold | X, L1, R1, L2 | C, Shift |
| pause | START, VIEW | Esc, P |
| in the menus | A picks, B back, left and right change, START plays at once, Y settings | arrows, Enter picks, Esc back, P plays at once, S settings, F favourite, Q / E the theme groups; or the mouse |
| fullscreen or a window | | Alt+Enter, F11 (and DISPLAY in the settings) |

The CONTROLS screen in the game shows the same. Settings and bests are kept in the game's user folder
(`~/.local/share/baketris` on Linux, `%APPDATA%\baketris` on Windows, `~/Library/Application Support/baketris` on macOS).

### Touch (a phone)

The touch controls are those of the original, 2D Android Baketris, and since 1.8.1 the piece can be grabbed:

| Touch | |
|---|---|
| hold a finger on the piece (or just beside it) | grab it: it lifts and glows; then it goes where the finger takes it, sideways and down (the fast fall), never up nor through anything; let go and it falls on from there (no drop) |
| drag starting on the piece | grabs it at once (a quick flick from it is still the swipe) |
| drag left or right | the piece follows the finger, a column a block's width (DRAG SPEED changes how far) |
| slow drag down | soft drop: the piece comes down with the finger |
| tap anywhere | rotate |
| quick swipe up | hold |
| quick swipe down | hard drop (not a flick straight after a sideways move); only the hard drop smashes |
| tap above the well | pause |
| back gesture | B: back in the menus, pause in play |

TOUCH PAD in the settings puts the original's on-screen pad under the well instead (a d-pad, A, B, HOLD, DROP).
Menus: tap what you want (a second tap on a song or a theme goes on), swipe sideways for the theme tabs, drag a list,
or tap the buttons along the bottom. A Bluetooth pad works as on the Deck.

Upright, the well fills the height with the hold and next over it; on its side it is laid out as on the Deck (SCREEN:
PORTRAIT, LANDSCAPE, AUTO). CAMERA TILT lets the view lean a little with the phone. The phone's own settings: GRAPHICS (FULL; LIGHT has no shadows or MSAA, fewer particles and
the nine heaviest full-screen passes off), RENDER SCALE (AUTO picks by the frame times, or 50-100 %), FRAME RATE (60, or
90 and 120 when the screen offers them), HAPTICS. The first start prepares the themes' shaders in the menu (a bar shows how
far; SKIP leaves it for later). VERSUS and SCORE ATTACK work against CPUs by touch; more people play on the same screen (◂ ▸ on a
place on the join screen: TOUCH, each on their own well) or each on a controller, four at most on a phone.

## Themes

Ninety-four, each with its own blocks, surroundings, full-screen pass, sounds and style of music, in nine groups:

| Group | |
|---|---|
| MACHINES | VOXEL TUBE, CIRCUIT, 8-BIT, 16-BIT, 32-BIT, 64-BIT, DOT LCD, TERMINAL, NIXIE, DESKTOP, TRAFFIC JAM, PIPES, EXCAVATOR |
| PAGES & PAINT | PAPER, COMIC, CLAY, TOON, INVENTOR, OILS, E-INK, SCRIBBLES, ORIGAMI, STREET ART, LIBRARY |
| MATERIALS | FORGE, GLACIER, CLOCKWORK, HIVE, FUZZY, MARBLES, JEWELS |
| PLACES | GARAGE, ABYSS, TEMPLE, STORM, GARDEN, CATHEDRAL, DESERT, ALIEN WORLD, METROPOLIS, NEON ARCADE, LAUNDROMAT, DEEP SEA, VOLCANO ISLAND, JUKEBOX, ANCIENT EGYPT, MAYAN |
| SCIENCE | COSMOS, FRACTAL, PLANCK, AMOEBA, QUANTUM, SPACE STATION, DINO DIG, X-RAY |
| SCREENS | NEON, DISCO, RETROWAVE, SQUIGGLE, VIDEO HOUR, CYBERPUNK, GLITCH, CHAT, MEMES, HOLOGRAM, WIREFRAME |
| CREATURES & NIGHT | KAIJU, BLACK SUN, ZOMBIES, PREHISTORY, WITCHCRAFT, TERRARIUM, HAUNTED MANSION, EARTHWORMS, CAMPFIRE, SNAKES, MUTATION |
| PLAY & PARTY | TOYBOX, BAKERY, PINBALL, STUDS, CARDS, POPCORN, PILLS, SUSHI BAR, TRAIN SET, CANDY SHOP |
| SEASONS | CHRISTMAS, HALLOWEEN, NEW YEAR, LUNAR NEW YEAR, SUMMER, SNOW GLOBE, OKTOBERFEST |

The twenty-nine from PILLS on came in 2.1: they are marked NEW in the THEME step, and are a group of their own there as well, NEW IN 2.1.

All original: eras, materials and genres, not anybody's brands, characters or pictures. In the THEME step L1 and R1 change
the group (favourites, all, the groups, the cycle), X marks a favourite (by touch: the star on its picture).

Blocks join in one of three ways, one a theme (`view/joins.gd`): they melt into their own colour, or a piece stays one
solid piece until something cuts it, or they are single squares. A blast always breaks them into single squares.

**THEME CYCLE**: OFF (the picked theme), EACH GAME, EVERY 10 LINES (the default, in SHUFFLE order, since 1.6.1); FROM all of them, the favourites or a group; IN ORDER
or SHUFFLE. A theme is loaded when it is wanted (a cycle's next one ahead of time), four stay in memory. One turns into the
next in 1.3 s, the blocks in place, the middle of it on the music's bar line, where the music crosses to the new style.
A new install compiles each theme's shaders the first time; the menu does that by itself while nothing is pressed (not in a browser, where each theme readies its own as it comes).

## Building

You need [Godot 4.7.1](https://godotengine.org/download/archive/4.7.1-stable/) and its official export templates in
`~/.local/share/godot/export_templates/4.7.1.stable` (the editor's Export dialog installs them). Open the folder in the
editor and press Play, or:

    godot --path .                                           # play it from the source

    GODOT=/path/to/godot-4.7.1 packaging/build.sh deck      # dist/baketris-<version>-deck.tar.gz
    GODOT=/path/to/godot-4.7.1 packaging/build.sh linux     # dist/baketris-<version>-linux-x86_64.tar.gz
    GODOT=/path/to/godot-4.7.1 packaging/build.sh windows   # dist/baketris-<version>-windows-x86_64.zip
    GODOT=/path/to/godot-4.7.1 packaging/build.sh macos     # dist/baketris-<version>-macos.zip

All of them build on Linux. The music's player is compiled first, by `native/build.sh` (Zig's C compiler, which it fetches with pip
into `build/zig` if there is none; the Android NDK for a phone; Xcode for iOS). To run from the source, once: `native/build.sh linux`
(or `macos`, `windows`). Without it the game runs, silent but for its sounds, and says so.

With `BAKE=1` and a display the Linux builds' shaders go in compiled (a quicker first
start); after adding a shader run `tools/make_baked.sh`.

For a browser: `packaging/build_web.sh` (with the 4.7.1 `web_nothreads_release.zip` template, and `brotli`) builds
`dist/web`: the engine, the music's player, a core pack and a pack per theme's sounds (`tools/make_packs.gd`),
with hashed names and gzip and brotli copies. `python3 tests/web_serve.py dist/web 8060` serves it at
<http://127.0.0.1:8060/play/>; `node tests/web_smoke.mjs dist/web` runs it in headless Chromium (`?smoke` in the page's
address: themes, a game, a blast, a table, real input, packs failing, saves kept over a reload).

For an iPhone: `packaging/build_ios.sh` (with the 4.7.1 iOS export template) writes the Xcode project to
`build/ios`, from any OS. On a Mac with Xcode: open `build/ios/Baketris.xcodeproj`, pick your team under Signing &
Capabilities (a free Apple ID will do; it may want a bundle identifier of your own), plug the iPhone in and Run.
On a Mac the script also builds an unsigned `.ipa`. iPhone builds have not been tried on a device yet.

For Android: `packaging/build_apk.sh` (dist/baketris-<version>-android.apk; `EMULATOR=1` also an x86_64 OpenGL build for
the SDK emulator). It needs the official 4.7.1 Android export templates, the Android SDK, its NDK and a Java SDK in Godot's
editor settings, and a keystore; the keystore's user and password go in `.godot/export_credentials.cfg`, never in git.

Tests (headless, no display):

    godot --headless --path . --import                                   # once
    godot --headless --path . -s tests/test_rules.gd                     # against Game.java's traces
    godot --headless --path . -s tests/test_modes.gd                     # energy, smash, blast, ZEN
    godot --headless --path . -s tests/test_themes.gd                    # all 94 theme changes in a row, a limit on each
    godot --headless --path . -s tests/test_bank.gd                      # holding banks the OVERDRIVE
    godot --headless --fixed-fps 60 --path . -s tests/test_game.gd       # pad, menus, audio logic, soak
    godot --headless --path . -s tests/test_stems.gd                     # every song in every style: stems, layers, loops, levels
    godot --headless --path . -s tests/test_music.gd                     # the live player, in real time: styles crossing, layers
    godot --headless --fixed-fps 60 --path . -s tests/test_songs.gd      # MIDI files of all kinds, the library, adding and keeping
    godot --headless --path . -s tests/test_table.gd                     # the blast across 2-8 wells
    godot --headless --fixed-fps 60 --path . -s tests/test_multi.gd      # join screen, pads, rounds, SCORE ATTACK
    godot --headless --fixed-fps 60 --path . -s tests/test_cpu.gd        # the CPU levels, head to head, eight for 10 min
    godot --headless --fixed-fps 60 --path . -s tests/test_menus.gd      # the menus over a game that is playing
    godot --headless --fixed-fps 60 --path . -s tests/test_layout.gd -- --touch           # the phone's layouts
    godot --headless --fixed-fps 60 --path . -s tests/test_touch.gd -- --touch --phone   # touch, portrait, a phone's settings

`tests/shots.gd`, `tests/perf.gd`, `tests/perf_mp.gd` (tables, all wells blasting at once), `tests/perf_gpu.gd`, `tests/perf_switch.gd`, `tests/mem.gd` and `tools/art.gd` render pictures, frame times and the art; they need a
display (a headless compositor will do: `tools/headless.sh`).
`tools/work.sh` is the speed test with a limit: it counts the instructions the main thread executes a frame (one player at a
tall stack, blasts, eight wells blasting) and fails if any is more than a tenth over the numbers in `tests/work.txt`. A count
does not depend on what else the machine is doing, so it can be trusted where a time cannot.

The box art: `tools/art.gd` renders its layers from the game's own blocks, `tools/compose_art.py` puts them together.
The download page is `site/` (`python3 site/build.py`), its clips recorded from real play by `tools/record.sh`.

## How it is put together

- `core/`: `rules.gd` (rules.py, itself Game.java, in GDScript), `energy.gd`, `smash.gd`, `theme_cycle.gd`, `songs.gd`, `blast.gd` (Jolt bodies on the
  physics server), `session.gd` (a game in play, no drawing), `settings.gd`, `bot.gd` (plays behind the menu and in the soak test);
  for tables `seat.gd` (a player), `table.gd` (the match's wells and the blasts between them), `table_blast.gd` (their
  physics, all wells in one space), `cpu.gd` (the CPU levels). `multi.gd`: the join screen, the match, the pads, the HUD.
- `view/`: `board_view.gd`, `table_draw.gd` (a table's wells), `themes.gd` (the table), `themes_more.gd`, `themes_new.gd`, `themes_b1.gd` to `themes_b9.gd` (five each), `kit.gd`, `block_mesh.gd`,
  `joins.gd` (how blocks join), `act.gd` (what a place does about the game),
  the shaders (`block_*`, `back_*`, `pass_*`; `morph.gdshader`). `ui/`: the HUD and menus. `audio/`: sound.
- Renderer: Godot's Mobile (Vulkan), 2x MSAA, one shadowed sun, glow.

## Where the audio comes from

Everything is synthesised here; nothing is taken from any game.

- **Music** (`native/`, `audio/`): played live by a small synthesiser written for this game (plain C, no libraries; `native/src`). The songs
  are MIDI files (`audio/songs`), read like anybody's. `song.c` reads a file and finds the tune, the bass, the figures, the drums, the
  key and each bar's chords; `style.c` gives them to a theme's band; `voice.c` and `dsp.c` are the instruments (plucked and bowed strings,
  FM, pulse waves, organs, amplified guitars, drums, rooms); `engine.c` plays four stems: `base` always, CHARGED adds a bass or a low part,
  SURGING a second guitar or its like, OVERDRIVE the lead, on bar lines with a 120 ms fade. A change of theme crosses into the new style at
  the same place in the song. The instruments and the 94 styles are text: `audio/voices.txt`, `audio/styles.txt`, a few lines each,
  explained at their top. `audio/levels.bin` (`tools/make_levels.sh`) is how loud every part must be, measured beforehand; for a song of
  yours the game measures it as it first plays.
  A worker thread renders about a second ahead and the audio thread only mixes, so nothing there waits, allocates or reads files. The
  player is a Godot extension on the desktops and phones; in a browser the same C is WebAssembly in a worker that feeds an AudioWorklet
  (`web/music`). Until 1.9 the music was 780 recorded files, 181 MB; it is 130 KB of notes, text and measurements now.
- **Effects** (`tools/make_sfx.py`; numpy): ten a theme (`sfx_more.py` from the 21st on), and the shared ones.
- **Announcer** (`tools/make_announcer.py`; Piper, ffmpeg): Piper's en_US "joe" medium voice, pitched down and
  processed, mastered to about -11 LUFS. Loudness before and after: `assets/voice/README`.

### The songs

Four, each in all ninety-four styles (the MUSIC step and the SONG setting: the four, your own, CYCLE, OFF):

| Song | | Key, metre, tempo | Form (one loop) |
|---|---|---|---|
| KOROBEINIKI | Russian folk song, 19th century (words: N. Nekrasov, 1861); public domain | A minor, 4/4, 138 | 8 bars, twice: 28 s |
| VICTORY LAP | an original composition written for this game (2026) | D major, 6/8, dotted crotchet 64 | verse 8 bars, chorus 8, chorus again higher 8: 45 s |
| UNDERTOW | an original composition written for this game (2026) | D minor, 4/4, 72 | verse 8 bars, chorus 8: 53 s |
| TAKE TWO | an original composition written for this game (2026), for its PILLS | F major, 4/4, 132 | verse 16 bars, chorus 16: 58 s |

VICTORY LAP is a slow stadium anthem: a verse on keys that climbs, then a big plain chorus in long notes, its harmony
line (the OVERDRIVE layer) the stacked guitars. UNDERTOW is slow and heavy: drowsy verses on a wobbling clean guitar over
a creeping bass, chords a little wrong for the key, then a thick distorted chorus. Their melodies and chords are new,
written here (`tools/music/songs.py`); they take a kind of music, not anybody's song. KOROBEINIKI's notes were written out
here by hand. `tools/make_songs.py` writes them as MIDI files; nothing in the player knows them from yours.

## Credits

Made by [Bake](https://github.com/Bake-Ware), written with Claude Code.

- Engine: [Godot Engine](https://godotengine.org) 4.7.1 (MIT), physics by Jolt (MIT).
- Fonts: Fira Sans Compressed and Condensed, by The Mozilla Foundation and Telefonica S.A. (SIL Open Font License 1.1).
- Announcer: made with [Piper](https://github.com/OHF-Voice/piper1-gpl) and its en_US "joe" medium voice
  (rhasspy/piper-voices, MIT; trained on joe's dataset, CC0). Piper itself is not part of the game.
- The song library: the [Mutopia Project](https://www.mutopiaproject.org) and its typesetters, the [Open Hymnal](http://openhymnal.org),
  and the makers named with each piece on [Wikimedia Commons](https://commons.wikimedia.org).
- KOROBEINIKI: a Russian folk song of the 19th century, public domain, arranged here.
- MUTATION's city: two painted layers (`assets/tex/mutation_city.webp`, `mutation_near.webp`), made for this game with an image model on
  our own computer (Qwen-Image-Edit-2511, Apache 2.0) from descriptions of a scene, then cut into layers (`tools/paint/cut.py`); everything that
  moves or shines in them is the game's own drawing. No other picture in the game was made that way.
- Everything else (code, the 94 themes, the music, the sounds, the art) was made for this game.

## Licence

There is no licence for the game itself: the source is here to read, learn from and build for yourself, but all
rights are reserved. The third-party notices (Godot's MIT licence, the fonts' OFL, the Piper voice) are in
[`packaging/LICENSES.txt`](packaging/LICENSES.txt), and go with every build.
