#!/bin/sh
# Runs the headless test set (no display needed); exits non-zero if any suite fails.
#   GODOT=/path/to/godot tools/test.sh            # all of them, about a quarter of an hour
#   GODOT=... tools/test.sh rules bank game       # some
#   JOBS=6 GODOT=... tools/test.sh                # so many side by side, each with a user folder of its own (a few minutes)
# A suite that fails is run once more: test_game and test_music wait for the music's bar lines in real
# time, and a busy machine can miss one; a failure that comes back is a failure.
cd "$(dirname "$0")/.." || exit 1
GODOT=${GODOT:-godot}
ALL="rules modes scale clock shaders themes bank table stems music songs menus game multi layout touch cpu"
[ $# -gt 0 ] && ALL="$*"
[ -n "$IMPORTED" ] || "$GODOT" --headless --path . --import >/dev/null 2>&1 || true
if [ "${JOBS:-1}" -gt 1 ]; then
    D=$(mktemp -d)
    trap 'rm -rf "${D:?}"' EXIT
    # shellcheck disable=SC2086
    printf '%s\n' $ALL | xargs -P "$JOBS" -I{} sh -c 'mkdir -p "$1/{}.home"; XDG_DATA_HOME="$1/{}.home" JOBS=1 IMPORTED=1 "$0" {} > "$1/{}" 2>&1 || touch "$1/{}.bad"' "$0" "$D"
    bad=""
    for t in $ALL; do
        grep -v "^all passed\|^failed:" "$D/$t"
        [ -e "$D/$t.bad" ] && bad="$bad $t"
    done
    [ -z "$bad" ] || { echo "failed:$bad"; exit 1; }
    echo "all passed"
    exit 0
fi
args() {
    case "$1" in
    rules | modes | scale | clock | shaders | themes | bank | table | stems | music) echo "-s tests/test_$1.gd" ;;
    songs | menus | game | multi | cpu) echo "--fixed-fps 60 -s tests/test_$1.gd" ;;
    layout | touch) echo "--fixed-fps 60 -s tests/test_$1.gd -- --touch" ;;
    *) echo "no suite $1" >&2; exit 2 ;;
    esac
}
# each suite at most 40 minutes (a hang shows as a failure, not a stuck run)
LIMIT=""
command -v timeout >/dev/null && LIMIT="timeout -k 10 2400"
bad=""
for t in $ALL; do
    a=$(args "$t") || exit 2
    for try in 1 2; do
        # shellcheck disable=SC2086
        out=$($LIMIT "$GODOT" --headless --path . $a 2>&1)
        rc=$?
        line=$(echo "$out" | grep -E "^$t: [0-9]+ checks" | tail -1)
        # (a script error ends the function it happens in: the checks after it are not run, and nothing else says so)
        if [ $rc -eq 0 ] && [ -n "$line" ] && echo "$line" | grep -q " 0 failed" && ! echo "$out" | grep -q "SCRIPT ERROR"; then
            echo "ok    $line$([ $try = 2 ] && echo ' (the second time)')"
            break
        fi
        echo "$out" | grep -E "FAIL|SCRIPT ERROR|Parse Error" | head -10
        if [ $try = 2 ]; then
            echo "FAIL  $t: ${line:-no result (exit $rc)}"
            bad="$bad $t"
        else
            echo "again $t: ${line:-no result (exit $rc)}"
        fi
    done
done
[ -z "$bad" ] || { echo "failed:$bad"; exit 1; }
echo "all passed"
