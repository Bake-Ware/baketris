#!/bin/sh
# Exports the Android APK: dist/baketris-<version>.apk (arm64-v8a; Vulkan, the Mobile renderer)
#   GODOT=/path/to/godot packaging/build_apk.sh            # EMULATOR=1: also x86_64, OpenGL (for the SDK emulator)
# Needs the 4.7.1 Android export templates, and in Godot's editor settings the Android SDK, a Java SDK and a
# debug keystore (export/android/...); the keystore's name and password go in .godot/export_credentials.cfg,
# never in git.
set -eu
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
mkdir -p dist
touch dist/.gdignore
sed -i "s/^version\/name=.*/version\/name=\"$V\"/" export_presets.cfg
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release Android "dist/baketris-$V.apk"
[ -n "${EMULATOR:-}" ] && "$GODOT" --headless --path . --export-debug "Android emulator" "dist/baketris-$V-emulator.apk"
ls -l dist/baketris-"$V"*.apk
