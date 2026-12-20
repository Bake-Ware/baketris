#!/bin/sh
# Exports the Android APK: dist/baketris-<version>-android.apk (arm64-v8a; Vulkan, the Mobile renderer)
#   GODOT=/path/to/godot packaging/build_apk.sh            # EMULATOR=1: also x86_64, OpenGL (for the SDK emulator)
# The version is project.godot's config/version; the APK's version code comes from it (1.7.0: 10700).
# Needs the 4.7.1 Android export templates, the Android SDK and a Java SDK (Godot's editor settings), and a
# keystore to sign with: its path, user and password in .godot/export_credentials.cfg (never in git), or in
# GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD (as in CI).
set -eu
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
CODE=$(echo "$V" | awk -F. '{print $1 * 10000 + $2 * 100 + $3}')
mkdir -p dist
touch dist/.gdignore
grep -q "^version/code=$CODE\$" export_presets.cfg || sed -i "s/^version\/code=.*/version\/code=$CODE/" export_presets.cfg
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release Android "dist/baketris-$V-android.apk"
[ -n "${EMULATOR:-}" ] && "$GODOT" --headless --path . --export-debug "Android emulator" "dist/baketris-$V-android-emulator.apk"
ls -l dist/baketris-"$V"-android*.apk
