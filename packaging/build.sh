#!/bin/sh
# Exports the Linux x86_64 build and packs dist/baketris-deck-<version>.tar.gz
#   GODOT=/path/to/godot packaging/build.sh
set -eu
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
rm -rf build/baketris
mkdir -p build/baketris dist
touch build/.gdignore dist/.gdignore
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release Linux build/baketris/baketris.x86_64
cp assets/icon.png packaging/baketris.desktop packaging/install.sh packaging/LICENSES.txt README.md build/baketris/
cp assets/fonts/OFL.txt build/baketris/OFL-fonts.txt
echo "$V" > build/baketris/VERSION
mkdir -p build/baketris/steam
cp assets/steam/*.png build/baketris/steam/
chmod 755 build/baketris/install.sh build/baketris/baketris.x86_64
tar -C build --owner=0 --group=0 -czf "dist/baketris-deck-$V.tar.gz" baketris
ls -l "dist/baketris-deck-$V.tar.gz"
