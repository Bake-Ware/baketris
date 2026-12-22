#!/bin/sh
# Starts Baketris from wherever it is installed (the Steam shortcut points here). A .mid file named is opened in it.
if [ $# -eq 1 ] && [ -f "$1" ]; then set -- "$(readlink -f "$1")"; fi
cd "$(dirname "$(readlink -f "$0")")" || exit 1
exec ./baketris.x86_64 "$@"
