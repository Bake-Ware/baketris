#!/bin/bash
# Cuts and encodes the recorded gameplay (scratch/rec/*.avi, from tools/record.sh) for the download page:
# ONLY=NAME does just that one (hero, hero-sound, clip-blast, ...), so that several can run at once.
# dist/site/media/NAME.mp4 (H.264 high, yuv420p, faststart), NAME.webm (VP9), NAME.jpg (poster); the hero
# also with its sound (hero-sound.mp4 AAC, hero-sound.webm Opus). 540x1200 (from 1080x2400).
cd "$(dirname "$0")/.." || exit 1
O=dist/site/media
mkdir -p $O scratch/enc
V="scale=540:1200:flags=lanczos:in_range=full:out_range=limited,format=yuv420p"
enc() {  # name src start(s) length(s) poster-at(s) crf [height kept, of 2400: the rest cut from the bottom]
	[ -n "$ONLY" ] && [ "$ONLY" != "$1" ] && return
	local h=${7:-2400}
	local V="crop=1080:$h:0:0,scale=540:$((h / 2)):flags=lanczos:in_range=full:out_range=limited,format=yuv420p"
	ffmpeg -v error -y -ss "$3" -i "scratch/rec/$2.avi" -t "$4" -an -vf "$V" -c:v libx264 -color_range tv -profile:v high -preset slow -crf "$6" -g 120 -movflags +faststart "$O/$1.mp4"
	# VP9, two passes at the H.264's own bitrate (its CRF scale would not come down to that size)
	local kb=$(( $(stat -c %s "$O/$1.mp4") * 8 / 1000 / $4 ))
	ffmpeg -v error -y -ss "$3" -i "scratch/rec/$2.avi" -t "$4" -an -vf "$V" -c:v libvpx-vp9 -color_range tv -b:v ${kb}k -pass 1 -passlogfile "scratch/enc/$1" -row-mt 1 -deadline good -cpu-used 4 -g 120 -f webm /dev/null
	ffmpeg -v error -y -ss "$3" -i "scratch/rec/$2.avi" -t "$4" -an -vf "$V" -c:v libvpx-vp9 -color_range tv -b:v ${kb}k -pass 2 -passlogfile "scratch/enc/$1" -row-mt 1 -deadline good -cpu-used 2 -g 120 "$O/$1.webm"
	ffmpeg -v error -y -ss "$(python3 -c "print($3 + $5)")" -i "scratch/rec/$2.avi" -frames:v 1 -vf "crop=1080:$h:0:0,scale=540:$((h / 2)):flags=lanczos" -q:v 4 "$O/$1.jpg"
}
# (the game starts 6 frames after its START line: 339 in the hero's movie, 159 in the others)
# (CRF chosen for size: the hero under 6 MB; the footage is busy, every frame full of particles and passes)
enc hero hero 5.75 28 1.0 35
enc clip-blast clip_GARAGE 2.75 7 0.85 33
enc clip-smash clip_KAIJU 2.75 7 3.1 34
enc clip-theme clip_DESERT 2.75 7 0.05 32
enc clip-table table 2.75 8 0.95 35 2080
[ -n "$ONLY" ] && [ "$ONLY" != hero-sound ] && exit 0
# the hero with the game's own sound (the movie writer's mix, in sync)
ffmpeg -v error -y -ss 5.75 -i scratch/rec/hero.avi -t 28 -vf "$V" -c:v libx264 -color_range tv -profile:v high -preset slow -crf 35 -g 120 -c:a aac -b:a 96k -movflags +faststart "$O/hero-sound.mp4"
KB=$(( ($(stat -c %s "$O/hero-sound.mp4") * 8 / 1000 - 96 * 28) / 28 ))
ffmpeg -v error -y -ss 5.75 -i scratch/rec/hero.avi -t 28 -an -vf "$V" -c:v libvpx-vp9 -color_range tv -b:v ${KB}k -pass 1 -passlogfile scratch/enc/hs -row-mt 1 -deadline good -cpu-used 4 -g 120 -f webm /dev/null
ffmpeg -v error -y -ss 5.75 -i scratch/rec/hero.avi -t 28 -vf "$V" -c:v libvpx-vp9 -color_range tv -b:v ${KB}k -pass 2 -passlogfile scratch/enc/hs -row-mt 1 -deadline good -cpu-used 2 -g 120 -c:a libopus -b:a 96k "$O/hero-sound.webm"
ls -la $O
