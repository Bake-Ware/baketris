#!/bin/bash
# Records a scene of real gameplay (tools/record_gameplay.gd) with Godot's movie writer, on a headless
# compositor at a phone's size (tools/headless.sh: nothing on the desktop): scratch/rec/SCENE.avi and
# its EVENT log. GODOT=/path/to/godot picks the engine.
#   tools/record.sh SCENE SECONDS        (SCENE: hero, clip:THEME, table)      RES=1080x2400 by default
cd "$(dirname "$0")/.." || exit 1
mkdir -p scratch/rec
N=${1//:/_}
R=${RES:-1080x2400}
# the movie is the window's size at the start: a project override just for this run (never committed)
printf '[display]\nwindow/size/window_width_override=%s\nwindow/size/window_height_override=%s\n' "${R%x*}" "${R#*x}" > override.cfg
trap 'rm -f override.cfg' EXIT
RES=${RES:-1080x2400} T=${T:-1200} tools/headless.sh "${GODOT:-godot} --path $PWD --display-driver wayland --resolution ${RES:-1080x2400} --write-movie $PWD/scratch/rec/$N.avi --fixed-fps 60 -s tools/record_gameplay.gd -- --fresh --nofocus $1 ${2:-30}" > scratch/rec/$N.log 2>&1
grep -E "^EVENT|^START" scratch/rec/$N.log
ls -la scratch/rec/$N.avi
