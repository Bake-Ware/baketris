#!/bin/sh
# Exports and packs one target into dist/ (the version is project.godot's config/version):
#   packaging/build.sh [deck]   dist/baketris-<version>-deck.tar.gz      Linux x86_64, with the Steam art
#   packaging/build.sh linux    dist/baketris-<version>-linux-x86_64.tar.gz   any Linux desktop
#   packaging/build.sh windows  dist/baketris-<version>-windows-x86_64.zip    the game, and the music's player beside it (a .dll)
#   packaging/build.sh macos    dist/baketris-<version>-macos.zip        a universal .app, unsigned
# GODOT=/path/to/godot picks the engine; BAKE=1 with a display (a headless compositor will do)
# puts the Linux builds' shaders in compiled, for a quicker first start.
set -eu
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
T=${1:-deck}
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
mkdir -p build dist
case "$T" in deck | linux) QUIET=1 native/build.sh linux ;; windows | macos) QUIET=1 native/build.sh "$T" ;; esac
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
    [ -s build/baketris/libbake_music.linux.x86_64.so ] || { echo "the export has no music player" >&2; exit 1; }
    chmod 755 build/baketris/install.sh build/baketris/baketris.sh build/baketris/baketris.x86_64
    tar -C build --owner=0 --group=0 -czf "$OUT" baketris
    ;;
windows)
    rm -rf build/windows
    mkdir -p build/windows
    "$GODOT" --headless --path . --export-release Windows build/windows/Baketris.exe
    [ -s build/windows/bake_music.windows.x86_64.dll ] || { echo "the export has no music player" >&2; exit 1; }
    printf 'Baketris %s\r\n\r\nUnpack both files into one folder and start Baketris.exe. bake_music.windows.x86_64.dll plays the music: without it beside the game, the game is silent but for its sounds.\r\nWindows may ask the first time, as the game is not signed: More info, Run anyway.\r\nYour settings and songs are kept in %%APPDATA%%\\baketris.\r\n' "$V" > build/windows/README.txt
    cp packaging/LICENSES.txt build/windows/LICENSES.txt
    OUT=dist/baketris-$V-windows-x86_64.zip
    rm -f "$OUT"
    python3 - "$OUT" build/windows Baketris.exe bake_music.windows.x86_64.dll README.txt LICENSES.txt <<'PY'
import sys, zipfile
with zipfile.ZipFile(sys.argv[1], "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
    for n in sys.argv[3:]:
        z.write(sys.argv[2] + "/" + n, "Baketris/" + n)
PY
    ;;
macos)
    rm -rf build/macos
    mkdir -p build/macos
    "$GODOT" --headless --path . --export-release macOS build/macos/Baketris.zip
    OUT=dist/baketris-$V-macos.zip
    python3 - build/macos/Baketris.zip <<'PY'
import sys, zipfile
n = [i.filename for i in zipfile.ZipFile(sys.argv[1]).infolist() if "bake_music" in i.filename]
if not n: sys.exit("the export has no music player")
PY
    cp build/macos/Baketris.zip "$OUT"
    ;;
*)
    echo "packaging/build.sh: deck, linux, windows or macos (not $T)" >&2
    exit 2
    ;;
esac
[ -s "$OUT" ] || { echo "no $OUT" >&2; exit 1; }
ls -l "$OUT"
