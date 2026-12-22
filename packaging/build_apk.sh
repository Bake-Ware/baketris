#!/bin/sh
# Exports the Android APK: dist/baketris-<version>-android.apk (arm64-v8a; Vulkan, the Mobile renderer)
#   GODOT=/path/to/godot packaging/build_apk.sh            # EMULATOR=1: also x86_64, OpenGL (for the SDK emulator)
# The version is project.godot's config/version; the APK's version code comes from it (1.7.0: 10700).
# After Godot's export the manifest is given its .mid intent filters (packaging/apk_manifest.py), and the APK is
# aligned and signed again, with the same key.
# Needs the Android NDK (the music's player: native/build.sh), the 4.7.1 Android export templates, the Android SDK and a Java SDK (Godot's editor settings), and a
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
native/build.sh android ${EMULATOR:+android-emulator}
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

# the SDK, a Java and the key, from where Godot has them
ES=$(ls "${XDG_CONFIG_HOME:-$HOME/.config}"/godot/editor_settings-4*.tres "$HOME/Library/Application Support"/Godot/editor_settings-4*.tres 2>/dev/null | sort -V | tail -1 || true)
es() { sed -n "s|^export/android/$1 = \"\(.*\)\"|\1|p" "$ES" 2>/dev/null | tail -1; }
SDK=${ANDROID_HOME:-$(es android_sdk_path)}
SDK=${SDK:-$HOME/Android/Sdk}
BT=$(ls -d "$SDK"/build-tools/* | sort -V | tail -1)
command -v java >/dev/null || { JAVA_HOME=$(es java_sdk_path); PATH=$JAVA_HOME/bin:$PATH; export JAVA_HOME PATH; }
cred() { # preset, release or debug, "", _user or _password
    awk -v p="[preset.$1.options]" -v k="keystore/$2$3" '/^\[/ { on = $0 == p } on && index($0, k "=") == 1 { s = substr($0, length(k) + 2); gsub(/^"|"$/, "", s); print s; exit }' .godot/export_credentials.cfg 2>/dev/null
}
finish() { # apk, preset, release or debug
    k=$(echo "$3" | tr a-z A-Z)
    eval "KS=\${GODOT_ANDROID_KEYSTORE_${k}_PATH:-} KU=\${GODOT_ANDROID_KEYSTORE_${k}_USER:-} KP=\${GODOT_ANDROID_KEYSTORE_${k}_PASSWORD:-}"
    KS=${KS:-$(cred "$2" "$3" "")} KU=${KU:-$(cred "$2" "$3" _user)} KP=${KP:-$(cred "$2" "$3" _password)}
    if [ -z "$KS" ] && [ "$3" = debug ]; then KS=$HOME/.android/debug.keystore KU=androiddebugkey KP=android; fi
    export KP
    unzip -Z1 "$1" | grep -q '^lib/.*/libbake_music' || { echo "build_apk: no music player in $1" >&2; exit 1; }
    python3 packaging/apk_manifest.py "$1" "$1.tmp"
    "$BT/zipalign" -P 16 -f 4 "$1.tmp" "$1"
    rm -f "$1.tmp"
    "$BT/apksigner" sign --ks "$KS" --ks-key-alias "$KU" --ks-pass env:KP --key-pass env:KP "$1"
    "$BT/apksigner" verify "$1" >/dev/null
    rm -f "$1.idsig"
}
P=$(sed -n '/^\[preset\.[0-9]*\]/h; /^name="Android"$/{g;s/[^0-9]//g;p;}' export_presets.cfg)
Q=$(sed -n '/^\[preset\.[0-9]*\]/h; /^name="Android emulator"$/{g;s/[^0-9]//g;p;}' export_presets.cfg)
"$GODOT" --headless --path . --export-release Android "dist/baketris-$V-android.apk"
finish "dist/baketris-$V-android.apk" "$P" release
if [ -n "${EMULATOR:-}" ]; then
    "$GODOT" --headless --path . --export-debug "Android emulator" "dist/baketris-$V-android-emulator.apk"
    finish "dist/baketris-$V-android-emulator.apk" "$Q" debug
fi
ls -l dist/baketris-"$V"-android*.apk
