#!/bin/bash
# For CI (Linux or macOS): fetches Godot 4.7.1 from its GitHub release, checks it against the release's
# SHA512-SUMS, and puts the export templates named (if any) where Godot looks for them:
#   tools/ci_setup.sh                                          just the engine (the tests)
#   tools/ci_setup.sh linux_release.x86_64 macos.zip ...       and those templates
# Downloads are kept in $GODOT_CACHE (default ~/godot-cache), which CI caches. Sets GODOT in $GITHUB_ENV.
set -euo pipefail
VER=4.7.1
TAG=$VER-stable
URL=https://github.com/godotengine/godot/releases/download/$TAG
D=${GODOT_CACHE:-$HOME/godot-cache}
mkdir -p "$D"
case "$(uname)" in
Linux)
    ZIP=Godot_v${TAG}_linux.x86_64.zip
    BIN=$D/Godot_v${TAG}_linux.x86_64
    TPL=$HOME/.local/share/godot/export_templates/$VER.stable
    ;;
Darwin)
    ZIP=Godot_v${TAG}_macos.universal.zip
    BIN=$D/Godot.app/Contents/MacOS/Godot
    TPL="$HOME/Library/Application Support/Godot/export_templates/$VER.stable"
    ;;
*) echo "ci_setup.sh: Linux or macOS" >&2; exit 2 ;;
esac
curl -fsSL -o "$D/SHA512-SUMS.txt" "$URL/SHA512-SUMS.txt"
fetch() {
    if [ ! -f "$D/$1" ] || ! (cd "$D" && grep " $1\$" SHA512-SUMS.txt | shasum -a 512 -c - >/dev/null); then
        echo "fetching $1"
        curl -fsSL -o "$D/$1" "$URL/$1"
        (cd "$D" && grep " $1\$" SHA512-SUMS.txt | shasum -a 512 -c -)
    fi
}
fetch "$ZIP"
[ -x "$BIN" ] || unzip -q -o "$D/$ZIP" -d "$D"
"$BIN" --version
if [ $# -gt 0 ]; then
    fetch Godot_v${TAG}_export_templates.tpz
    mkdir -p "$TPL"
    members=(templates/version.txt)
    for t in "$@"; do members+=("templates/$t"); done
    unzip -q -o -j "$D/Godot_v${TAG}_export_templates.tpz" "${members[@]}" -d "$TPL"
    ls -l "$TPL"
fi
[ -n "${GITHUB_ENV:-}" ] && echo "GODOT=$BIN" >> "$GITHUB_ENV"
echo "GODOT=$BIN"
