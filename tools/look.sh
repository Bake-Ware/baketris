#!/bin/bash
# Pictures of themes to judge them by, with nothing on the desktop (tests/look.gd through tools/headless.sh):
#   tools/look.sh OUT THEMES [MOMENTS]        THEMES: numbers with commas; MOMENTS: tests/look.gd's
# Into OUT/deck (1280x800), OUT/phone (1080x2400) and, with GL=1, OUT/gl (1280x800, the browser's Compatibility renderer).
# ONLY="deck phone gl" picks. Side by side, a window each. What scripts and shaders complain of is printed.
cd "$(dirname "$0")/.." || exit 1
O=$1; T=$2; M=${3:-half,drive,clear,quad}; G=${GODOT:-godot}
mkdir -p "$O"
$G --headless --path . --import 2>&1 | grep -iE "SCRIPT ERROR|SHADER ERROR|Parse Error" -A3
one() {
	R=$2; N=$1; shift 2
	RES=$R T=${T_MAX:-280} tools/headless.sh "$G --path $PWD --display-driver wayland --audio-driver Dummy --fixed-fps 60 --resolution $R $* -s tests/look.gd -- --fresh --nofocus $PWD/$O/$N $T $M" > "$O/$N.log" 2>&1
	grep -iE "SCRIPT ERROR|SHADER ERROR|^ERROR|Parse Error|: error" -A3 "$O/$N.log" | sort | uniq -c | sort -rn | head -20
	echo "$N: $(find "$O/$N" -name '*.jpg' | wc -l) pictures"
}
for k in ${ONLY:-deck phone ${GL:+gl}}; do
	case $k in deck) one deck 1280x800 ;; phone) one phone 1080x2400 ;; gl) one gl 1280x800 --rendering-method gl_compatibility ;; esac &
done
wait
