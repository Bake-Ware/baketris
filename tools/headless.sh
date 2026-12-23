#!/bin/bash
# Runs a command inside a headless sway (its own compositor and runtime dir): a real GPU and a real
# window, nothing on the desktop. Its output ends up in scratch/headless.log, printed at the end.
#   RES=1920x1080 T=120 tools/headless.sh "godot --path $PWD --display-driver wayland ..."
# Several at once do not disturb each other. BAKETRIS_WINDOWS=2: at most two of them on this machine, the others wait (on kaiju,
# whose cards are not ours alone).
# PHONE=1: under the limits of an Android phone (tools/phone_limits.json), as Vulkan's profiles layer imitates them: Godot refuses there what it would refuse on
# the phone. The layer: the package vulkan-profiles, unpacked anywhere (VK_PROFILES=its root; needs jsoncpp beside it) or installed. RENDERER: Mobile only.
cd "$(dirname "$0")/.." || exit 1
S=$(mktemp -d "$PWD/scratch/hl.XXXX") || exit 1
trap 'rm -rf "${S:?}"' EXIT
chmod 700 "$S"
export XDG_RUNTIME_DIR=$S
unset DISPLAY WAYLAND_DISPLAY SWAYSOCK DBUS_SESSION_BUS_ADDRESS
export WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=${WLR_RENDERER:-gles2}
CMD=$*
if [ -n "$PHONE" ]; then
	L=${VK_PROFILES:-$HOME/baketris-tools/vkprofiles/root}/usr
	[ -e "$L/share/vulkan/explicit_layer.d/VkLayer_khronos_profiles.json" ] || L=/usr
	[ -e "$L/share/vulkan/explicit_layer.d/VkLayer_khronos_profiles.json" ] || { echo "PHONE=1 needs VK_LAYER_KHRONOS_profiles (package vulkan-profiles)" >&2; exit 2; }
	export VK_LAYER_PATH=$L/share/vulkan/explicit_layer.d VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_profiles
	export VK_KHRONOS_PROFILES_PROFILE_FILE=$PWD/tools/phone_limits.json VK_KHRONOS_PROFILES_PROFILE_NAME=VP_BAKETRIS_phone
	export VK_KHRONOS_PROFILES_SIMULATE_CAPABILITIES=SIMULATE_PROPERTIES_BIT,SIMULATE_FEATURES_BIT VK_KHRONOS_PROFILES_DEBUG_REPORTS=DEBUG_REPORT_ERROR_BIT
	[ "$L" = /usr ] || CMD="export LD_LIBRARY_PATH=$L/lib; $CMD"      # (here, not above: sway has a capability, and such programs lose this variable)
fi
cat > "$S/sway.cfg" <<C
output HEADLESS-1 resolution ${RES:-1280x800}@60Hz
default_border none
exec sh -c '$CMD > $S/headless.log 2>&1; swaymsg exit'
C
if [ -n "$BAKETRIS_WINDOWS" ]; then
	exec 9<> /dev/null
	while :; do
		for k in $(seq "$BAKETRIS_WINDOWS"); do exec 9> "/tmp/baketris_window_$k"; flock -n 9 && break 2; done
		sleep 0.5
	done
fi
ulimit -c 0                                            # (a crash at exit must not sit there writing gigabytes of core)
timeout "${T:-120}" sway --unsupported-gpu -c "$S/sway.cfg" > "$S/sway.log" 2>&1 9>&-      # (and what outlives this must not keep the slot)
cp "$S/headless.log" "$S/sway.log" scratch/ 2>/dev/null
cat "$S/headless.log"
