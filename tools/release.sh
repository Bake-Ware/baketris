#!/bin/sh
# Builds a release: tools/release.sh <version>      (see RELEASING.md)
#  1. the version: project.godot's config/version is the one place it is kept; if it is not <version> yet it is
#     set there (and the Android version code that comes from it), to be committed and tagged;
#  2. the headless tests (tools/test.sh; SKIP_TESTS=1 skips them);
#  3. every target that builds on this machine, into dist/<version>/baketris-<version>-<target>.<ext>:
#     deck, linux-x86_64, windows-x86_64, macos (from Linux or macOS), android (with the Android SDK set up in
#     Godot's editor settings and a keystore; see packaging/build_apk.sh), ios (on a Mac with Xcode only),
#     web (the browser version: dist/web, served at /play/, and a zip of it; packaging/build_web.sh);
#     ONLY="deck linux" builds some;
#  4. SHA256SUMS beside them.
# GODOT=/path/to/godot-4.7.1 picks the engine.
set -eu
cd "$(dirname "$0")/.."
V=${1:-}
echo "$V" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || { echo "usage: tools/release.sh <major.minor.patch>" >&2; exit 2; }
export GODOT=${GODOT:-godot}
"$GODOT" --version | grep -q '^4\.7\.1\.' || echo "(warning: this is Godot $("$GODOT" --version), the game is made with 4.7.1)"

CUR=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
if [ "$CUR" != "$V" ]; then
    sed -i.bak "s/^config\/version=\".*\"/config\/version=\"$V\"/" project.godot && rm -f project.godot.bak
    echo "version: $CUR -> $V in project.godot (commit it, then tag v$V)"
fi
CODE=$(echo "$V" | awk -F. '{print $1 * 10000 + $2 * 100 + $3}')
sed -i.bak "s/^version\/code=.*/version\/code=$CODE/" export_presets.cfg && rm -f export_presets.cfg.bak

if [ -z "${SKIP_TESTS:-}" ]; then
    tools/test.sh
fi

OUT=dist/$V
mkdir -p "$OUT"
touch dist/.gdignore
TARGETS=${ONLY:-"deck linux windows macos android ios web"}
made="" skipped=""
for t in $TARGETS; do
    case $t in
    deck) f=baketris-$V-deck.tar.gz; packaging/build.sh deck ;;
    linux) f=baketris-$V-linux-x86_64.tar.gz; packaging/build.sh linux ;;
    windows) f=baketris-$V-windows-x86_64.exe; packaging/build.sh windows ;;
    macos) f=baketris-$V-macos.zip; packaging/build.sh macos ;;
    android)
        f=baketris-$V-android.apk
        if ! packaging/build_apk.sh; then
            skipped="$skipped android(no Android SDK or keystore?)"
            continue
        fi
        ;;
    web)
        f=baketris-$V-web.zip
        packaging/build_web.sh
        rm -f "dist/$f"
        if command -v zip >/dev/null; then
            (cd dist/web && zip -q -r -X "../$f" .)
        else
            python3 -c 'import os, sys, zipfile
z = zipfile.ZipFile(sys.argv[2], "w", zipfile.ZIP_DEFLATED)
for d, _, fs in sorted(os.walk(sys.argv[1])):
    for n in sorted(fs):
        p = os.path.join(d, n)
        z.write(p, os.path.relpath(p, sys.argv[1]))
z.close()' dist/web "dist/$f"
        fi
        ;;
    ios)
        f=baketris-$V-ios-unsigned.ipa
        if [ "$(uname)" != Darwin ] || ! command -v xcodebuild >/dev/null; then
            skipped="$skipped ios(needs a Mac with Xcode)"
            continue
        fi
        packaging/build_ios.sh
        ;;
    *) echo "no target $t" >&2; exit 2 ;;
    esac
    mv -f "dist/$f" "$OUT/$f"
    made="$made $f"
done
(cd "$OUT" && rm -f SHA256SUMS && for f in baketris-"$V"-*; do
    if command -v sha256sum >/dev/null; then sha256sum "$f"; else shasum -a 256 "$f"; fi
done > SHA256SUMS)
echo
echo "made in $OUT:$made"
[ -z "$skipped" ] || echo "not made here:$skipped"
cat "$OUT/SHA256SUMS"
