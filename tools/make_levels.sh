#!/bin/bash
# audio/levels.bin: how loud every part of the game's own songs has to be in every style, measured once here so that a game
# never has to. Again whenever audio/voices.txt, audio/styles.txt, a song or native/src changes a sound:   tools/make_levels.sh
set -euo pipefail
cd "$(dirname "$0")/.."
native/build.sh cli >/dev/null
T=$(mktemp -d)
trap 'rm -rf "${T:?}"' EXIT
for s in korobeiniki victory_lap undertow take_two; do for i in $(seq 0 5 $(($(grep -c "^style " audio/styles.txt) - 1))); do echo "$s $i $((i + 4))"; done; done |
    xargs -P "${JOBS:-8}" -L1 bash -c 'build/player audio/voices.txt audio/styles.txt table "$0/$1-$(printf %02d "$2")" "audio/songs/$1.mid" "$2" "$3" tests/fixtures/loudness_1.9.txt' "$T"
cat "$T"/* > audio/levels.bin
ls -l audio/levels.bin
