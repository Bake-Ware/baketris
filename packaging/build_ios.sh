#!/bin/bash
# iOS. Exports the Xcode project into build/ios (on any OS; needs the 4.7.1 iOS export template) and, on a Mac
# with Xcode, builds it:
#   packaging/build_ios.sh       dist/baketris-<version>-ios-unsigned.ipa   (not signed: for sideloading tools,
#                                                                          or to re-sign; it will not install as is)
#   SIGNED=1 packaging/build_ios.sh   dist/baketris-<version>-ios.ipa, signed for App Store Connect / TestFlight:
#       needs APPLE_TEAM_ID, and the distribution certificate and provisioning profile installed (CI does it from
#       its secrets, see RELEASING.md); BUILD_NUMBER sets the build (TestFlight wants each upload's higher).
# Godot wants a team ID even to write the project: without APPLE_TEAM_ID the unsigned build gets a placeholder,
# which signs nothing. export_presets.cfg is put back as it was afterwards.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
GODOT=${GODOT:-godot}
V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
TEAM=${APPLE_TEAM_ID:-UNSIGNED00}
[ -n "${SIGNED:-}" ] && [ -z "${APPLE_TEAM_ID:-}" ] && { echo "SIGNED=1 needs APPLE_TEAM_ID" >&2; exit 2; }
mkdir -p build
cp export_presets.cfg build/.export_presets.cfg.ios
trap 'mv -f "$ROOT/build/.export_presets.cfg.ios" "$ROOT/export_presets.cfg"' EXIT
sed -i.bak "s/^application\/app_store_team_id=.*/application\/app_store_team_id=\"$TEAM\"/" export_presets.cfg && rm -f export_presets.cfg.bak
if [ -n "${PROFILE_UUID:-}" ]; then
    sed -i.bak "s/^application\/provisioning_profile_uuid_release=.*/application\/provisioning_profile_uuid_release=\"$PROFILE_UUID\"/" export_presets.cfg && rm -f export_presets.cfg.bak
fi
rm -rf build/ios
mkdir -p build/ios dist
touch build/.gdignore dist/.gdignore
if [ "$(uname)" = Darwin ]; then native/build.sh ios; fi     # (the music's player, as a static library in the app)
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release iOS build/ios/Baketris.ipa
[ -d build/ios/Baketris.xcodeproj ] || { echo "no Xcode project" >&2; exit 1; }
echo "Xcode project: build/ios/Baketris.xcodeproj"
if [ "$(uname)" != Darwin ] || ! command -v xcodebuild >/dev/null; then
    echo "(the .ipa is built on a Mac with Xcode)"
    exit 0
fi
cd build/ios
B=${BUILD_NUMBER:-1}
if [ -z "${SIGNED:-}" ]; then
    xcodebuild -project Baketris.xcodeproj -scheme Baketris -configuration Release -sdk iphoneos \
        -destination generic/platform=iOS -archivePath Baketris.xcarchive archive \
        CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" DEVELOPMENT_TEAM="" \
        CURRENT_PROJECT_VERSION="$B" | tail -n 20
    rm -rf Payload
    mkdir Payload
    cp -R Baketris.xcarchive/Products/Applications/Baketris.app Payload/
    OUT=../../dist/baketris-$V-ios-unsigned.ipa
    rm -f "$OUT"
    zip -qry "$OUT" Payload
else
    xcodebuild -project Baketris.xcodeproj -scheme Baketris -configuration Release -sdk iphoneos \
        -destination generic/platform=iOS -archivePath Baketris.xcarchive archive \
        CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM="$APPLE_TEAM_ID" CODE_SIGN_IDENTITY="Apple Distribution" \
        PROVISIONING_PROFILE_SPECIFIER="${PROFILE_UUID:-}" CURRENT_PROJECT_VERSION="$B" | tail -n 20
    xcodebuild -exportArchive -archivePath Baketris.xcarchive -exportPath export \
        -exportOptionsPlist Baketris/export_options.plist | tail -n 20
    OUT=../../dist/baketris-$V-ios.ipa
    mv -f export/*.ipa "$OUT"
fi
ls -l "$OUT"
