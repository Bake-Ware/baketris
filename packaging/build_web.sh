#!/bin/bash
# Builds the browser version into dist/web (OUT=... for elsewhere): served at /play/.
#   packaging/build_web.sh
#   NEXT=1 packaging/build_web.sh   a preview: the feature "next" (see tools/preview.sh), its own saves and cache
# What it makes:
#   index.html                      the page (web/shell.html), not to be cached long
#   baketris-<hash>.js/.wasm/.pck   the engine and the core (code, pictures, common sounds, the
#                                   announcer, the music, the first theme's sounds)
#   baketris-<hash>.music*          the music's player (native/src as WebAssembly, web/music)
#   baketris-<hash>.audio*.js       the engine's audio worklets; .png icons
#   packs/<name>.<hash>.pck         each theme's sounds (web/packs.gd)
#   *.br, *.gz                      the same, compressed ahead of time (brotli_static/gzip_static)
# Names with a hash in them never change what is in them: they can be cached for good.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
GODOT=${GODOT:-godot}
OUT=${OUT:-$ROOT/dist/web}
B=$ROOT/build/web
rm -rf "$B"
mkdir -p "$B/packs"
native/build.sh web
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . -s tools/make_packs.gd -- "$B/packs"
rm -f web/theme_shaders.json
"$GODOT" --headless --path . -s tools/theme_shaders.gd 2>&1 | grep -E "^theme_shaders" || true
[ -s web/theme_shaders.json ] || { echo "build_web: tools/theme_shaders.gd made nothing" >&2; exit 1; }
EX=$(cat "$B/packs/excludes.txt")
rm -f "$B/packs/excludes.txt"

# the Web preset, for this export only: the packs' files left out of the core, the index put in
cp export_presets.cfg "$ROOT/build/.export_presets.cfg.web"
restore() {
    mv -f "$ROOT/build/.export_presets.cfg.web" "$ROOT/export_presets.cfg"
    rm -f "$ROOT/web/packs.json" "$ROOT/web/theme_shaders.json"
}
trap restore EXIT
python3 - "$EX" <<'PY'
import os, re, sys
p = "export_presets.cfg"
s = open(p).read()
m = re.search(r'\[preset\.(\d+)\]\n+name="Web"\n(.*?)\n\[preset\.\1\.options\]', s, re.S)
head = m.group(2)
head2 = re.sub(r'^exclude_filter="(.*)"$', lambda q: 'exclude_filter="%s,%s"' % (q.group(1), sys.argv[1]), head, flags=re.M)
head2 = re.sub(r'^include_filter="(.*)"$', lambda q: 'include_filter="%s"' % ",".join(x for x in [q.group(1), "web/packs.json,web/theme_shaders.json"] if x), head2, flags=re.M)
if "include_filter=" not in head2:
    head2 += '\ninclude_filter="web/packs.json,web/theme_shaders.json"'
if os.environ.get("NEXT"):
    head2 = head2.replace('custom_features=""', 'custom_features="next"')
assert head2 != head
s = s.replace(head, head2, 1)
if os.environ.get("THREADS") == "1":
    s = re.sub(r'(\[preset\.%s\.options\][^\[]*?)variant/thread_support=false' % m.group(1), r'\1variant/thread_support=true', s, flags=re.S)
open(p, "w").write(s)
PY
"$GODOT" --headless --path . --export-release "Web" "$B/index.html" 2>&1 | grep -E "ERROR|error" || true
restore
trap - EXIT
[ -s "$B/index.wasm" ] && [ -s "$B/index.pck" ] || { echo "build_web: the export failed" >&2; exit 1; }

if [ -n "${NEXT:-}" ]; then
    sed -i -e "s/const NEXT = '';/const NEXT = '-next';/" -e "s/<title>Baketris</<title>Baketris Next</" "$B/index.html"
    grep -q "const NEXT = '-next'" "$B/index.html" || { echo "build_web: the shell has no NEXT" >&2; exit 1; }
fi

for f in music.js music-worker.js music-worklet.js music.wasm; do cp "web/music/$f" "$B/index.$f"; done

# names that change with what is in them
H=$(cat "$B/index.js" "$B/index.wasm" "$B/index.pck" "$B"/index.music* | sha256sum | cut -c1-10)
N=baketris-$H
for f in "$B"/index.*; do
    [ "$f" = "$B/index.html" ] && continue
    mv "$f" "$B/$N.${f#"$B"/index.}"
done
sed -i -e "s/\"executable\":\"index\"/\"executable\":\"$N\"/" -e "s/\"index\.\(pck\|wasm\)\"/\"$N.\1\"/g" \
    -e "s/\([\"']\)index\.\(music\.js\|js\|icon\.png\|apple-touch-icon\.png\|png\)\([\"']\)/\1$N.\2\3/g" "$B/index.html"
if grep -q 'index\.\(js\|wasm\|pck\)' "$B/index.html"; then
    echo "build_web: index.html still names index.*" >&2
    exit 1
fi

# compressed ahead of time (the packs are ogg and adpcm: not worth it)
[ -n "${QUICK:-}" ] || for f in "$B"/*.js "$B"/*.wasm "$B"/*.pck "$B"/index.html; do
    gzip -9 -k -f "$f"
    if command -v brotli >/dev/null; then brotli -q 11 -k -f "$f"; fi
done

mkdir -p "$OUT"
rsync -a --delete "$B/" "$OUT/"
echo "build_web: $OUT"
( cd "$OUT" && du -sh . && ls -la --block-size=K "$N".* index.html* | awk '{print $5, $9}' )
