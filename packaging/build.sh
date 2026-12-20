#!/bin/sh
# Exports and packs one target into dist/ (the version is project.godot's config/version):
#   packaging/build.sh [deck]   dist/baketris-<version>-deck.tar.gz      Linux x86_64, with the Steam art
#   packaging/build.sh linux    dist/baketris-<version>-linux-x86_64.tar.gz   any Linux desktop
#   packaging/build.sh windows  dist/baketris-<version>-windows-x86_64.exe    one file, the game inside
#   packaging/build.sh macos    dist/baketris-<version>-macos.zip        a universal .app, unsigned
# GODOT=/path/to/godot picks the engine; BAKE=1 with a display (a headless compositor will do)
# puts the Linux builds' shaders in compiled, for a quicker first start.
set -eu
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
T=${1:-deck}
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
mkdir -p build dist
touch build/.gdignore dist/.gdignore
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
case "$T" in
deck | linux)
    rm -rf build/baketris
    mkdir -p build/baketris
    [ -n "${BAKE:-}" ] && HEADLESS="--audio-driver Dummy" || HEADLESS=--headless
    # shellcheck disable=SC2086
    "$GODOT" $HEADLESS --path . --export-release Linux build/baketris/baketris.x86_64
    cp assets/icon.png packaging/baketris.desktop packaging/baketris.sh packaging/install.sh packaging/LICENSES.txt README.md build/baketris/
    cp assets/fonts/OFL.txt build/baketris/OFL-fonts.txt
    echo "$V" > build/baketris/VERSION
    if [ "$T" = deck ]; then
        mkdir -p build/baketris/steam
        cp assets/steam/*.png build/baketris/steam/
        OUT=dist/baketris-$V-deck.tar.gz
    else
        OUT=dist/baketris-$V-linux-x86_64.tar.gz
    fi
    chmod 755 build/baketris/install.sh build/baketris/baketris.sh build/baketris/baketris.x86_64
    tar -C build --owner=0 --group=0 -czf "$OUT" baketris
    ;;
windows)
    rm -rf build/windows
    mkdir -p build/windows
    "$GODOT" --headless --path . --export-release Windows build/windows/Baketris.exe
    OUT=dist/baketris-$V-windows-x86_64.exe
    cp build/windows/Baketris.exe "$OUT"
    ;;
macos)
    rm -rf build/macos
    mkdir -p build/macos
    "$GODOT" --headless --path . --export-release macOS build/macos/Baketris.zip
    OUT=dist/baketris-$V-macos.zip
    cp build/macos/Baketris.zip "$OUT"
    ;;
*)
    echo "packaging/build.sh: deck, linux, windows or macos (not $T)" >&2
    exit 2
    ;;
esac
[ -s "$OUT" ] || { echo "no $OUT" >&2; exit 1; }
ls -l "$OUT"
