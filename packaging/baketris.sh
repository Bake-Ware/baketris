#!/bin/sh
# Starts Baketris from wherever it is installed (the Steam shortcut points here).
cd "$(dirname "$(readlink -f "$0")")" || exit 1
exec ./baketris.x86_64 "$@"
