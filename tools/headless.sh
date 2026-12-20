#!/bin/bash
# Runs a command inside a headless sway (its own compositor and runtime dir): a real GPU and a real
# window, nothing on the desktop. Its output ends up in scratch/headless.log, printed at the end.
#   RES=1920x1080 T=120 tools/headless.sh "godot --path $PWD --display-driver wayland ..."
cd "$(dirname "$0")/.." || exit 1
S=$PWD/scratch
mkdir -p "$S/xdg" && chmod 700 "$S/xdg"
export XDG_RUNTIME_DIR=$S/xdg
unset DISPLAY WAYLAND_DISPLAY SWAYSOCK DBUS_SESSION_BUS_ADDRESS
export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=${WLR_RENDERER:-gles2}
cat > "$S/sway.cfg" <<C
output HEADLESS-1 resolution ${RES:-1280x800}@60Hz
default_border none
exec sh -c '$* > $S/headless.log 2>&1; swaymsg exit'
C
timeout "${T:-120}" sway --unsupported-gpu -c "$S/sway.cfg" > "$S/sway.log" 2>&1
cat "$S/headless.log"
