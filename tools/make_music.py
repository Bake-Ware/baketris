"""Baketris's music. Twelve public-domain melodies (tools/music/songs.py), each arranged and
synthesised in sixty-five styles, one a theme (styles.py, styles_more.py; GARAGE's is garage.py),
and each of those in four loop-aligned stems, the added three going once through the song:

  base   always plays           bass2  CHARGED adds it
  gtr2   SURGING adds it        lead   OVERDRIVE adds it

    python3 tools/make_music.py [styles|all] [songs|all]      # needs numpy and ffmpeg; JOBS=8
    python3 tools/make_music.py measure [styles|all] [songs|all]   # measures what is there
    python3 tools/make_music.py garage/minuet,neon/rondo       # just these

Writes assets/music/<style>/<song>_<stem>.ogg and assets/music/report.json."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from music import render  # noqa: E402

if __name__ == "__main__":
    if sys.argv[1:2] == ["report"]:
        render.summary()
    elif sys.argv[1:2] == ["measure"]:
        render.main(sys.argv[2:], only_measure=True)
    else:
        render.main(sys.argv[1:])
