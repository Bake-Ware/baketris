#!/bin/bash
# The processor's work a frame, as a test with a limit: the instructions the main thread executes (counted by the
# processor itself, tools/icount.c), one player playing and blasting and eight wells blasting at once, against the
# numbers stored in tests/work.txt. More than a tenth over a stored number fails. A count hardly depends on what
# else the machine is doing with one player (runs differ by a few percent), but the eight wells' does: under a load of 20
# the same commit counted 28 to 33 where it counts 24 on a quiet machine. A failure there alone: ask again when
# it is quiet, or count the commit that stored the number beside it. It also depends on the engine's version and the graphics driver, so after a change of those store the numbers again.
#   GODOT=/path/to/godot tools/work.sh            compare        (about 2 minutes; Linux, sway, gcc, a GPU)
#   GODOT=/path/to/godot tools/work.sh --store    store the numbers as they are now
cd "$(dirname "$0")/.." || exit 1
S=$PWD/scratch; mkdir -p "$S/work_data"
if [ "$(cat /proc/sys/kernel/perf_event_paranoid)" -gt 2 ]; then echo "the kernel does not let a program count its instructions (perf_event_paranoid)"; exit 2; fi
gcc -O2 -shared -fPIC -o "$S/icount.so" tools/icount.c -ldl || exit 2
export XDG_DATA_HOME=$S/work_data                              # not the player's own files
run() {
	RES=1280x800 T=400 tools/headless.sh "env LD_PRELOAD=$S/icount.so ${GODOT:-godot} --path $PWD --display-driver x11 --audio-driver Dummy --disable-vsync --fixed-fps 60 -s $*" 2>&1
}
{
	run tests/perf_cpu.gd -- --fresh --nofocus 0,40,19 full,light |
		awk '$3 == "play" || $3 == "blast" { print $1 "_" $2 "_" $3, $5 }'
	run tests/perf_mp.gd -- --fresh --nofocus 0 8 | awk '/main thread ran/ { print "GARAGE_8_wells_blast", $8 }'
} > "$S/work.txt"
[ "$(wc -l < "$S/work.txt")" = 13 ] || { echo "FAIL  a run ended early (see scratch/headless.log)"; cat "$S/work.txt"; exit 1; }
if [ "$1" = --store ]; then
	{ echo "# millions of instructions a frame on the main thread, on average (tools/work.sh --store)"; cat "$S/work.txt"; } > tests/work.txt
	cat tests/work.txt; exit
fi
awk 'NR == FNR { if ($1 !~ /^#/) was[$1] = $2; next }
	{ over = $1 in was ? ($2 / was[$1] - 1) * 100 : 999; bad = over > 10; n += bad
	  printf "%-5s %-24s %6.2f   stored %6.2f   %+5.1f%%\n", bad ? "FAIL" : "ok", $1, $2, was[$1], over }
	END { print n ? n " over the limit" : "all within the limit"; exit n > 0 }' tests/work.txt "$S/work.txt"
