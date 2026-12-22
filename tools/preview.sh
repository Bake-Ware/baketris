#!/bin/bash
# Builds a preview that installs beside the released game and keeps its own saves:
#   GODOT=/path/to/godot-4.7.1 tools/preview.sh            into dist/next/ (OUT=... for elsewhere; ONLY="deck android web" builds some)
#   deck      baketris-<v>-deck.tar.gz      goes to ~/Games/BaketrisNext, "Baketris Next" in the menu
#   android   baketris-<v>-android.apk      systems.bake.baketris3d.next, "Baketris Next", signed with the same key
#   web       web/                          to be served beside /play/ (say, at /next/)
# The builds carry the feature "next"; project.godot's overrides for it (config/name.next, config/version.next,
# config/custom_user_dir_name.next) give them their name, their version and their own user:// folder. The export
# presets are changed for the time of the build only.
set -euo pipefail
cd "$(dirname "$0")/.."
export GODOT=${GODOT:-godot}
V=$(sed -n 's/^config\/version\.next="\(.*\)"/\1/p' project.godot)
[ -n "$V" ] || { echo "preview: no config/version.next in project.godot" >&2; exit 2; }
B=build/next
OUT=${OUT:-dist/next}
mkdir -p "$B" "$OUT"
touch build/.gdignore dist/.gdignore
KEEP=build/.export_presets.cfg.next
cp export_presets.cfg "$KEEP"
trap 'mv -f "$KEEP" export_presets.cfg' EXIT
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true

# the presets as the preview wants them (their numbers stay: the keystore's credentials go by them)
python3 - "$V" <<'PY'
import re, sys
s = open("export_presets.cfg").read()
out = []
for part in re.split(r'(?=^\[preset\.\d+\]$)', s, flags=re.M):
    name = re.search(r'^name="(.*)"$', part, re.M)
    if name and name.group(1) in ("Linux", "Android"):
        part = part.replace('custom_features=""', 'custom_features="next"', 1)
        part = part.replace('package/unique_name="systems.bake.baketris3d"', 'package/unique_name="systems.bake.baketris3d.next"')
        part = part.replace('package/name="Baketris"', 'package/name="Baketris Next"')
        part = part.replace('version/name=""', 'version/name="%s"' % sys.argv[1])
    out.append(part)
open("export_presets.cfg", "w").write("".join(out))
PY

for t in ${ONLY:-deck android web}; do
    case $t in
    deck)
        D=$B/baketris-next
        rm -rf "${D:?}"
        mkdir -p "$D/steam"
        "$GODOT" --headless --path . --export-release Linux "$D/baketris.x86_64"
        cp assets/icon.png packaging/LICENSES.txt README.md "$D/"
        cp assets/fonts/OFL.txt "$D/OFL-fonts.txt"
        cp assets/steam/*.png "$D/steam/"
        cp packaging/baketris.sh "$D/"
        sed -e 's/^Name=Baketris$/Name=Baketris Next/' packaging/baketris.desktop > "$D/baketris.desktop"
        sed -e 's|Games/Baketris|Games/BaketrisNext|g' -e 's|APPS/baketris\.desktop|APPS/baketris-next.desktop|g' \
            -e 's|share/baketris\.|share/baketris-next.|' -e 's|name it Baketris\.|name it Baketris Next.|' \
            -e 's|^Baketris \$|Baketris Next $|' -e 's|Installs Baketris for|Installs Baketris Next for|' \
            -e "s|puts Baketris in|puts Baketris Next in|" packaging/install.sh > "$D/install.sh"
        echo "$V" > "$D/VERSION"
        chmod 755 "$D/install.sh" "$D/baketris.sh" "$D/baketris.x86_64"
        tar -C "$B" --owner=0 --group=0 -czf "$OUT/baketris-$V-deck.tar.gz" baketris-next
        ;;
    android)
        "$GODOT" --headless --path . --export-release Android "$OUT/baketris-$V-android.apk"
        [ -s "$OUT/baketris-$V-android.apk" ]
        ;;
    web)
        NEXT=1 OUT=$(cd "$OUT" && pwd)/web packaging/build_web.sh
        ;;
    *) echo "preview: no target $t" >&2; exit 2 ;;
    esac
done
(cd "$OUT" && sha256sum baketris-"$V"-*.tar.gz baketris-"$V"-*.apk > SHA256SUMS 2>/dev/null || true)
ls -l "$OUT"
