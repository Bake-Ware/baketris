# Changes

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
