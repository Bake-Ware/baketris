#!/bin/bash
# The game under a phone's limits (PHONE=1 tools/headless.sh, tools/phone_limits.json): what a phone's Vulkan would refuse, Godot refuses here, and
# such a thing is drawn blank. Once before every release:
#   tools/phone.sh OUT [THEMES]      THEMES: numbers with commas, else all
# First every shader file, then the themes, a line of four, a table and a morph, pictures into OUT (look at them). Fails if anything was refused.
cd "$(dirname "$0")/.." || exit 1
O=$1; G=${GODOT:-godot}; export PHONE=1 T=${T:-580} BAKETRIS_WINDOWS=${BAKETRIS_WINDOWS:-2}
[ -n "$O" ] || { echo "tools/phone.sh OUT [THEMES]" >&2; exit 2; }
mkdir -p "$O"; O=$(cd "$O" && pwd); rm -f "$O"/*.log "$O"/*_half.jpg
go() {      # name, script, arguments
	RES=720x1560 tools/headless.sh "$G --path $PWD --display-driver x11 --audio-driver Dummy --disable-vsync --fixed-fps 60 --resolution 720x1560 -s tests/$2.gd -- --fresh --nofocus $3" > "$O/$1.log" 2>&1
	grep -q "Using Device" "$O/$1.log" || echo "ERROR: $1 did not start" >> "$O/$1.log"
}
go shaders all_shaders "" &
if [ -n "$2" ]; then go themes look "$O $2 half,quad" & else
	for k in 0 1 2 3; do go "themes$k" look "$O $k/4 half,quad" & done
fi
go more shots "$O 5,16,64,85,87 menu,mode,theme,morph,mp4,mpblast,casc,over" &
wait
grep -a "^SHADERS" "$O/shaders.log" || echo "ERROR: not every shader was tried" | tee -a "$O/shaders.log"
WANT=$(cat "$O"/themes*.log | awk '/^THEMES/ {n += $2} END {print n + 0}'); HAVE=$(find "$O" -name '*_half.jpg' | wc -l)
[ "$WANT" -gt 0 ] && [ "$HAVE" = "$WANT" ] || echo "ERROR: $HAVE themes drawn of $WANT" | tee -a "$O/shaders.log"
echo "$HAVE themes, $(find "$O" -name '*.jpg' -o -name '*.png' | wc -l) pictures"
BAD=$(cat "$O"/*.log | grep -aE "^SHADER |SHADER ERROR|Shader compilation failed|did not start|not every shader|themes drawn|Too many" | grep -aB1 -E "ERROR|failed" | sort | uniq -c)
[ -z "$BAD" ] && echo "nothing refused" || { echo "$BAD"; exit 1; }
