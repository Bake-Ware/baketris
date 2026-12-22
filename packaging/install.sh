#!/bin/sh
# Installs Baketris for this user, no root needed (a Steam Deck, or any Linux desktop):
#   ./install.sh               into ~/Games/Baketris (on a Deck: /home/deck/Games/Baketris)
#   ./install.sh DIRECTORY     somewhere else
# It also puts Baketris in the desktop's menu.
# The launcher is baketris.sh in there; a Steam shortcut to it keeps working over upgrades.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
DIR=${1:-"$HOME/Games/Baketris"}
APPS=${XDG_DATA_HOME:-"$HOME/.local/share"}/applications
mkdir -p "$DIR"
DIR=$(cd "$DIR" && pwd)
# in beside, then renamed over: an upgrade never leaves half a file, nor touches a running game
put() {
    cp "$HERE/$1" "$DIR/.$(basename "$1").new"
    chmod "$2" "$DIR/.$(basename "$1").new"
    mv -f "$DIR/.$(basename "$1").new" "$DIR/$1"
}
if [ "$HERE" != "$DIR" ]; then
    if [ -e "$DIR/baketris.sh" ] && ! cmp -s "$HERE/baketris.sh" "$DIR/baketris.sh"; then
        cp -p "$DIR/baketris.sh" "$DIR/baketris.sh.old"
        echo "(the launcher that was there is kept as baketris.sh.old)"
    fi
    for f in baketris.pck icon.png README.md LICENSES.txt OFL-fonts.txt baketris.desktop VERSION; do put "$f" 644; done
    for f in libbake_music.linux.x86_64.so baketris.x86_64 baketris.sh install.sh; do put "$f" 755; done
    if [ -d "$HERE/steam" ]; then
        mkdir -p "$DIR/steam"
        for f in "$HERE"/steam/*.png; do put "steam/$(basename "$f")" 644; done
    fi
fi
mkdir -p "$DIR/midi"                                    # (.mid files put here show up in the game: ADD A MIDI, FROM A FOLDER)
if mkdir -p "$APPS" 2>/dev/null; then
    sed "s|@DIR@|$DIR|g" "$HERE/baketris.desktop" > "$APPS/baketris.desktop.new" && mv -f "$APPS/baketris.desktop.new" "$APPS/baketris.desktop"
fi
cat <<M

Baketris $(cat "$HERE/VERSION") is in $DIR; it starts with $DIR/baketris.sh
or from the desktop's menu (Games). Settings and bests are kept apart, in ~/.local/share/baketris.
M
[ -d "$HERE/steam" ] || exit 0
cat <<M

If it is not in Steam yet:
  1. Desktop Mode: Steam > Games > Add a Non-Steam Game to My Library... > Browse...
     to $DIR/baketris.sh, Add Selected Programs, and name it Baketris.
  2. Its controller layout: "Gamepad". No Proton: it is a Linux game.
The art is in $DIR/steam. Right-click the game in the library >
Manage > Set custom artwork: portrait.png (the tall capsule), wide.png (the wide one);
on its page, right-click the banner > Set Custom Background: hero.png, Set Custom Logo:
logo.png. The shortcut's own icon (Properties): icon.png.
M
