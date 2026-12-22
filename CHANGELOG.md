# Changes

## 1.9.0

The look and the speed of it, all through. The rules, the scoring, the timing and the controls are as they were.

- **Blocks that belong together.** Every theme joins its blocks in one of three ways: a landed piece melts into its own
  colour (molten metal, sand, hedges, clay), or stays one solid piece until something cuts it (a car part, a cake, a
  wrapped present), or is four squares, as before. Blocks that touch darken where they meet, what is on top catches the
  light, and a cut face shows its inside. Whatever explodes still breaks into single squares, always.
- **Clears made of the material.** Ice cracks, sand pours away, paper burns, a screen blanks out: seventeen ways to go.
- **The blast.** A held breath, then light that floods the place, blocks white-hot that cool to their own colour as they
  fly, dust, and a scorched wall that fades. The OVERDRIVE smash is its own thing now: a pillar of fire.
- **The well comes first.** The scenery is drawn back behind it in all 65 themes; the ghost and the seven colours are
  easier to tell; score, hold and next stand on ten kinds of plate (stamped steel, a printed ticket, tubes, chalk...), with
  numbers that move the way that thing would.
- **Places that know a game is on**: they answer to energy, level, danger and blasts. Thirteen are remade: GARAGE, DESERT,
  GARDEN, FORGE, GLACIER, KAIJU, STORM, COSMOS, PAPER, BAKERY, RETROWAVE, BLACK SUN and CHRISTMAS.
- **Backgrounds no longer race.** In most themes the scenery could suddenly run many times too fast when the energy went
  up or down, the more so the longer the game had been open. It keeps its pace now.
- The theme step is a wall of pictures. GAME OVER draws the game you played as a skyline. By touch the menus have buttons
  of their own, and a star on every theme for the favourites.
- By touch, the settings have their own BACK and MORE SETTINGS buttons, the first start's SKIP is out of the menu's way, and
  the start picture fills an upright screen.
- The camera leans with the piece, the stack and (on a phone) the hand: CAMERA TILT turns the phone's part off.
- **ZEN keeps its best score.** ZEN never ends, so its best was never written down. It is now taken while you play and
  whenever you leave. BAKETRIS and MARATHON keep a best you reached in a game you leave half way, too.
- New icon and box art, with the new blocks.
- New settings: REDUCE FLASHES, and BENCHMARK, a run of about a minute through several themes whose result stays on the
  screen (and in `benchmark.txt` in the game's user folder). RENDER SCALE's AUTO works in finer steps.
- The game could stand still for good when two themes were being made ready at once; fixed.
- **In a browser** the colours are now those of the downloads: they were darker and redder than meant, and VOXEL TUBE's
  blocks could not be seen at all. And a browser that fails to load the game's sound at the start is asked again:
  before, that game had no sound.
- Lighter to draw, in most themes by a good deal, and no more work for the processor than before.
- The first time a theme is ever shown on a machine it could stand still for up to two seconds while the graphics driver
  got its shaders ready: the theme now comes a moment later, and the game does not stop.

## 1.8.1

- **Grab the piece by touch.** Hold a finger on the falling piece (or drag from it) and it goes where you take it:
  sideways, and down as far as your finger goes, the fast fall touch did not have. Let go and it falls on from there.
  A slow drag down anywhere is the soft drop. Taps, swipes, HOLD and the on-screen pad work as before.
- The CONTROLS screen shows the touch controls on a phone, and the first games by touch say how to grab.
- At a table on one screen, more than one person can play by touch, each on their own well.

## 1.8.0

- **Play in a browser**, at <https://baketris.bake.systems/play/>: about 12 MB to start, each theme's sounds and each
  song's style fetched as they come (LOADING in the corner) and kept, so it plays offline afterwards; settings and bests
  kept in the browser. Keyboard, mouse and pads on a desktop; touch, upright, on phones and tablets (the screen kept on
  in play). An iPhone or iPad starts on LIGHT graphics. It draws with WebGL 2: simpler than the downloads in places.
- Big animated text no longer grows the font memory (every target).

## 1.7.0

- **Banking the OVERDRIVE.** HOLD at a full meter puts the charge in the hold slot with the piece (the meter starts
  again from nothing); swapped back in, that piece's hard drop is the smash. The charged slot crackles and hums.
- **Desktop builds.** Windows (one .exe), macOS (a universal app) and Linux, beside the Deck and Android. On a desktop:
  fullscreen or a window (DISPLAY in the settings, Alt+Enter, F11), the mouse in the menus, the keyboard's keys in the
  controls screen and the button hints, any window shape (very wide screens get bars at the sides).
- The source is public, with builds made by GitHub Actions for every version tag.

## 1.6.1

- A pad fix; the theme cycle every ten lines, shuffled, by default; the menus drawn over a game the CPU is playing.
