#!/bin/bash
# Builds the music player (native/src, plain C, no libraries but the system's) into audio/lib, for the targets named, or for all this machine can:
#   native/build.sh [linux] [windows] [macos] [android] [android-emulator] [ios] [web] [cli]
# linux, windows, macos and web are built by zig's C compiler, wherever this runs (python3 -m pip install ziglang==0.17.1, or ZIG=...);
# android by the NDK (ANDROID_NDK_HOME, or the newest in the SDK); ios by Xcode, so only on a Mac. cli: the renderer the tools and tests use, build/player.
# The libraries are not in git: tools/ci_setup.sh and the packaging scripts call this.
set -euo pipefail
cd "$(dirname "$0")"
OUT=../audio/lib
B=../build/native
mkdir -p $OUT $B
touch ../build/.gdignore
ZIG=${ZIG:-}
if [ -z "$ZIG" ]; then
    for p in "$PWD/../scratch/midi/venv/bin/python" "$PWD/../build/zig/bin/python" python3; do
        if "$p" -c 'import ziglang' 2>/dev/null; then ZIG="$p -m ziglang"; break; fi
    done
fi
need_zig() {
    [ -n "$ZIG" ] && return
    python3 -m venv ../build/zig && ../build/zig/bin/python -m pip install -q ziglang==0.17.1
    ZIG="$PWD/../build/zig/bin/python -m ziglang"
}
CORE="src/dsp.c src/voice.c src/song.c src/style.c src/engine.c src/player.c"
F="-std=gnu11 -O3 -ffast-math -fno-finite-math-only -fvisibility=hidden -Wall -DNDEBUG"
T=("$@")
if [ ${#T[@]} = 0 ]; then
    T=(linux windows macos web cli)
    [ "$(uname)" = Darwin ] && T=(macos ios)
fi
for t in "${T[@]}"; do
    case $t in
    linux) need_zig; $ZIG cc $F -target x86_64-linux-gnu.2.28 -mcpu=x86_64_v2 -shared -fPIC -s -o $OUT/libbake_music.linux.x86_64.so src/godot.c $CORE -lm -lpthread ;;
    windows) need_zig; $ZIG cc $F -target x86_64-windows-gnu -mcpu=x86_64_v2 -shared -s -o $B/bake_music.windows.x86_64.dll src/godot.c $CORE; cp $B/bake_music.windows.x86_64.dll $OUT/ ;;
    macos)
        need_zig
        for a in x86_64:x86_64_v2:10.13 aarch64:apple_m1:11.0; do IFS=: read -r a m v <<< "$a"; $ZIG cc $F -target $a-macos.$v -mcpu=$m -shared -s -Wl,-install_name,@rpath/libbake_music.macos.dylib -o $B/bake_music.$a.dylib src/godot.c $CORE; done
        python3 fat.py $OUT/libbake_music.macos.dylib $B/bake_music.x86_64.dylib $B/bake_music.aarch64.dylib ;;
    android | android-emulator)
        N=${ANDROID_NDK_HOME:-$(ls -d "${ANDROID_HOME:-$HOME/Android/Sdk}"/ndk/* 2>/dev/null | sort -V | tail -1)}
        [ -d "$N" ] || { echo "native/build.sh: no Android NDK" >&2; exit 1; }
        CC=$(ls "$N"/toolchains/llvm/prebuilt/*/bin/clang | head -1)
        if [ $t = android ]; then A=aarch64-linux-android24 O=arm64 M=-mcpu=cortex-a53; else A=x86_64-linux-android24 O=x86_64 M=-msse4.2; fi
        "$CC" --target=$A $F $M -shared -fPIC -s -Wl,-z,max-page-size=16384 -o $OUT/libbake_music.android.$O.so src/godot.c $CORE -lm ;;
    ios)
        rm -rf ../audio/lib/libbake_music.ios.xcframework
        for k in dev:iphoneos:arm64-apple-ios14.0 sim:iphonesimulator:arm64-apple-ios14.0-simulator; do
            IFS=: read -r d sdk tr <<< "$k"
            mkdir -p $B/$d
            for f in src/godot.c $CORE; do xcrun -sdk $sdk clang $F -target $tr -isysroot "$(xcrun -sdk $sdk --show-sdk-path)" -c $f -o $B/$d/$(basename $f .c).o; done
            xcrun -sdk $sdk libtool -static -o $B/$d/libbake_music.a $B/$d/*.o
        done
        xcodebuild -create-xcframework -library $B/dev/libbake_music.a -library $B/sim/libbake_music.a -output $OUT/libbake_music.ios.xcframework >/dev/null ;;
    web) need_zig; $ZIG cc $F -target wasm32-wasi -mcpu=generic+simd128+bulk_memory -mexec-model=reactor -s -Wl,--export=malloc,--export=free -Wl,-z,stack-size=1048576 -o ../web/music/music.wasm src/wasm.c $CORE -lm ;;
    cli) need_zig; $ZIG cc $F -mcpu=x86_64_v2 -o ../build/player src/cli.c $CORE -lm -lpthread ;;
    *) echo "native/build.sh: $t?" >&2; exit 2 ;;
    esac
    echo "native: $t"
done
[ -n "${QUIET:-}" ] || ls -l $OUT | awk 'NR > 1 {print $5, $9}'
