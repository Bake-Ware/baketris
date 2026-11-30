#!/bin/sh
# Installs Baketris for the current user (deck on a Steam Deck), no root needed:
#   ./install.sh [directory]        default: ~/Games/baketris
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
DIR=${1:-"$HOME/Games/baketris"}
APPS=${XDG_DATA_HOME:-"$HOME/.local/share"}/applications
mkdir -p "$DIR" "$APPS"
DIR=$(cd "$DIR" && pwd)
if [ "$HERE" != "$DIR" ]; then
    for f in baketris.x86_64 baketris.pck icon.png README.md LICENSES.txt OFL-fonts.txt VERSION; do
        # in beside, then renamed over: an upgrade never leaves half a file
        cp "$HERE/$f" "$DIR/.$f.new" && mv -f "$DIR/.$f.new" "$DIR/$f"
    done
    mkdir -p "$DIR/steam"
    cp "$HERE"/steam/*.png "$DIR/steam/"
fi
chmod 755 "$DIR/baketris.x86_64"
sed "s|@DIR@|$DIR|g" "$HERE/baketris.desktop" > "$APPS/baketris.desktop"
[ "$HERE" = "$DIR" ] || cp "$HERE/baketris.desktop" "$DIR/baketris.desktop"
cat <<M

Baketris $(cat "$HERE/VERSION") is in $DIR
(settings and bests are kept apart, in ~/.local/share/baketris)

To play it from Gaming Mode:
  1. Desktop Mode: open Steam > Games > Add a Non-Steam Game to My Library...
  2. Tick "Baketris" (or Browse... to $DIR/baketris.x86_64), Add Selected Programs.
  3. Its controller layout: "Gamepad". No Proton: it is a Linux game.
  4. The art, in $DIR/steam: right-click the game in the library >
     Manage > Set custom artwork: capsule_600x900.png (the tall one); on its page,
     right-click the banner > Set Custom Background: hero_1920x620.png, and
     Set Custom Logo: logo_1280x480.png. header_920x430.png is the wide capsule.
M
