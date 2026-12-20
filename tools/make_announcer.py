"""Makes Baketris's announcer clips: assets/voice/*.ogg. Run on a desk machine, never on
the Deck (it has no TTS); the clips are committed.

The voice: Piper (https://github.com/OHF-Voice/piper1-gpl), its en_US "joe" medium voice
from rhasspy/piper-voices (the models MIT; joe's dataset CC0, per its MODEL_CARD). Plain
words, said by Piper, then made deep and heavy with ffmpeg: the Rook Deck app's chain
(rubberband down 6 semitones, low-end lift, tanh soft clip, compression, slap-back echo,
limiter), unchanged, and after it the LOUD stage, new here: more compression, then gain
into a look-ahead limiter until the clip measures TARGET LUFS, with a true-peak ceiling.
Original audio: nothing from any game.

    uv venv -p 3.12 /tmp/ttsvenv && . /tmp/ttsvenv/bin/activate
    uv pip install piper-tts==1.8.0
    python tools/make_announcer.py [--before DIR_OF_THE_OLD_CLIPS]

It prints each clip's length, peak and loudness (and the old clip's, with --before): the
check that it is speech, not silence or clipping, since it can't be listened to here."""

from __future__ import annotations

import json
import subprocess
import sys
import wave
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "assets" / "voice"
CACHE = Path.home() / ".cache" / "rookmote-tts"
RAW = HERE.parent / "scratch" / "voice-raw"
VOICE = "en/en_US/joe/medium/en_US-joe-medium"
BASE = "https://huggingface.co/rhasspy/piper-voices/resolve/main/"
TARGET = -9.0            # LUFS, integrated
CEILING = -1.2           # dBTP after the Vorbis encode, at most

# name -> what it says: one take, or several (name_1, name_2...: the game picks, never the same
# twice running). Plain words, our own.
CLIPS = {
    "single": ["Single line!", "One line!"],
    "double": ["Double!", "Double!"],
    "triple": ["Triple!", "Triple!"],
    "tspin": ["T-spin!", "Nice spin!"],
    "combo": ["Combo!", "Combo!"],
    "megacombo": ["Mega combo!"],
    "backtoback": ["Back to back!"],
    "allclear": ["All clear!", "Spotless!"],
    "overdrive": ["Overdrive!", "Overdrive!"],
    "charged": ["Charged!", "Charging up!", "Warming up!"],
    "surging": ["Surging now!", "Power surge!", "Building up!"],
    "almost": ["Almost there!", "One more push!", "Nearly full!"],
    "banked": ["Banked!", "Saved for later!"],
    "unleash": ["Unleash it!", "Locked and loaded!"],
    "smash": ["Crushed!", "Straight through!", "Obliterated!"],
    "cascade2": ["Double blast!"],
    "cascade3": ["Triple blast!"],
    "cascade4": ["Monster blast!"],
    "cascade5": ["Full meltdown!"],
    "levelup": ["Level up!", "Speeding up!"],
    "newbest": ["New best!", "A new record!"],
    "danger": ["Danger!", "Watch the top!", "Look out above!"],
    "start": ["Here we go!", "Let's bake!", "Fire it up!"],
    "over": ["Game over.", "That's all."],
    "finished": ["Finished!", "You did it!"],
    "zen": ["Breathe."],
    "thirty": ["Thirty seconds!"],
    "ten": ["Ten seconds!"],
    "tenlines": ["Ten lines to go!"],
    "hundred": ["One hundred lines!"],
    # the table (1.4.0): each player by number, rounds, the match, and the blast between wells
    "ko_1": ["Player one is out!"],
    "round_1": ["Player one takes the round!"],
    "match_1": ["Player one wins the match!"],
    "ko_2": ["Player two is out!"],
    "round_2": ["Player two takes the round!"],
    "match_2": ["Player two wins the match!"],
    "ko_3": ["Player three is out!"],
    "round_3": ["Player three takes the round!"],
    "match_3": ["Player three wins the match!"],
    "ko_4": ["Player four is out!"],
    "round_4": ["Player four takes the round!"],
    "match_4": ["Player four wins the match!"],
    "ko_5": ["Player five is out!"],
    "round_5": ["Player five takes the round!"],
    "match_5": ["Player five wins the match!"],
    "ko_6": ["Player six is out!"],
    "round_6": ["Player six takes the round!"],
    "match_6": ["Player six wins the match!"],
    "ko_7": ["Player seven is out!"],
    "round_7": ["Player seven takes the round!"],
    "match_7": ["Player seven wins the match!"],
    "ko_8": ["Player eight is out!"],
    "round_8": ["Player eight takes the round!"],
    "match_8": ["Player eight wins the match!"],
    "round1": ["Round one!"],
    "round2": ["Round two!"],
    "round3": ["Round three!"],
    "round4": ["Round four!"],
    "round5": ["Round five!"],
    "round6": ["Round six!"],
    "round7": ["Round seven!"],
    "round8": ["Round eight!"],
    "round9": ["Round nine!"],
    "from_1": ["From player one!"],
    "from_2": ["From player two!"],
    "from_3": ["From player three!"],
    "from_4": ["From player four!"],
    "from_5": ["From player five!"],
    "from_6": ["From player six!"],
    "from_7": ["From player seven!"],
    "from_8": ["From player eight!"],
    "lasttwo": ["Last two standing!", "Down to two!"],
    "shock": ["Shockwave!", "Incoming!", "Special delivery!"],
    "draw": ["It's a draw!"],
    "speedup": ["Speed up!", "Overtime!"],
    "toppedout": ["Topped out!", "Too high!"],
    "time": ["Time!"],
}
# The BAKETRIS call is one word, BAKE-tris, from phonemes: tools/voice holds the three takes chosen
# (no break in it, pitch falling, heard as B... by a speech recogniser). a: "[[bˈeɪktɹɪs!]]";
# b: a voiced start, "[[mbˈeɪktɹɪs!]]"; c: cut out of "[[ɡɹˈeɪt bˈeɪktɹɪs!]]", where the B is firmest.
TAKES = {"baketris_a": "baketris_a.wav", "baketris_b": "baketris_b.wav", "baketris_c": "baketris_c.wav"}

FILTER = ("rubberband=pitch=0.707:tempo=0.94:formant=preserved,"
          "highpass=f=55,bass=g=7:f=120:w=0.8,equalizer=f=2500:t=q:w=1.2:g=3,"
          "volume=2.2,asoftclip=type=tanh,"
          "acompressor=threshold=-18dB:ratio=4:attack=5:release=120:makeup=4,"
          "aecho=0.85:0.55:55|110|170:0.32|0.2|0.1,"
          "apad=pad_dur=0.15,alimiter=limit=0.89,aresample=44100")
# the hotter master: even out, a little presence, then gain into a limiter run at 4x so
# the peaks between samples are held too
LOUD = ("acompressor=threshold=-20dB:ratio=3:attack=3:release=90:makeup=2,"
        "equalizer=f=3200:t=q:w=1.0:g=2,volume={gain}dB,"
        "aresample=176400,alimiter=limit={limit}:attack=2:release=40:level=false,aresample=44100")


def fetch(name: str) -> Path:
    CACHE.mkdir(parents=True, exist_ok=True)
    p = CACHE / Path(name).name
    if not p.exists():                       # curl: it retries (the model is 60 MB)
        subprocess.run(["curl", "-sL", "--retry", "3", "-o", str(p), BASE + name], check=True)
    return p


def measure(path: Path) -> dict:
    r = subprocess.run(["ffmpeg", "-v", "info", "-i", str(path), "-af", "volumedetect,ebur128=peak=true", "-f", "null", "-"],
                       capture_output=True, text=True).stderr
    out = {}
    for line in r.splitlines():
        if "max_volume" in line:
            out["peak_db"] = float(line.split(":")[1].split()[0])
        if "mean_volume" in line:
            out["mean_db"] = float(line.split(":")[1].split()[0])
        if line.strip().startswith("I:") and "LUFS" in line:
            out["lufs"] = float(line.split(":")[1].split()[0])
        if line.strip().startswith("Peak:"):
            out["true_peak_db"] = float(line.split(":")[1].split()[0])
    d = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)],
                       capture_output=True, text=True).stdout.strip()
    out["seconds"] = round(float(d), 2)
    return out


def master(raw: Path, dst: Path) -> dict:
    """The chain, then gain until it measures TARGET, the limiter lowered while the true peak is over CEILING."""
    gain, limit = 0.0, 0.84
    m: dict = {}
    for _ in range(14):
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-af",
                        FILTER + "," + LOUD.format(gain=round(gain, 2), limit=round(limit, 4)), "-ac", "1",
                        "-c:a", "libvorbis", "-q:a", "5", str(dst)], check=True)
        m = measure(dst)
        if m["true_peak_db"] > CEILING:
            limit *= 0.97
        elif abs(m["lufs"] - TARGET) > 0.25 and gain < 18:
            gain += (TARGET - m["lufs"]) * 0.9
        else:
            break
    m["gain_db"] = round(gain, 2)
    return m


def main() -> int:
    from piper import PiperVoice, SynthesisConfig
    before = Path(sys.argv[sys.argv.index("--before") + 1]) if "--before" in sys.argv else None
    model = fetch(VOICE + ".onnx")
    fetch(VOICE + ".onnx.json")
    card = fetch(VOICE.rsplit("/", 1)[0] + "/MODEL_CARD")
    print(card.read_text().split("## Training")[0].strip())
    voice = PiperVoice.load(str(model))
    cfg = SynthesisConfig(length_scale=1.25, noise_scale=0.5, noise_w_scale=0.6)
    OUT.mkdir(parents=True, exist_ok=True)
    RAW.mkdir(parents=True, exist_ok=True)
    report = {}
    bad = 0
    todo = [(n, HERE / "voice" / f, None) for n, f in TAKES.items()]
    for name, texts in CLIPS.items():
        for k, text in enumerate(texts):
            todo.append((name if len(texts) == 1 else f"{name}_{k + 1}", None, text))
    only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else None
    for name, raw, text in todo:
        if only and name not in only:
            continue
        if raw is None:
            raw = RAW / f"{name}.wav"
            with wave.open(str(raw), "wb") as w:
                voice.synthesize_wav(text, w, syn_config=cfg)
        dst = OUT / f"{name}.ogg"
        m = master(raw, dst)
        report[name] = {"after": m}
        if before and (before / f"{name}.ogg").exists():
            report[name]["before"] = measure(before / f"{name}.ogg")
        b = report[name].get("before", {})
        print(f"{name:11s} {str(text)!r:20s} before {b.get('lufs')} LUFS peak {b.get('true_peak_db')}   after {m['lufs']} LUFS peak {m['true_peak_db']}   {m['seconds']} s")
        if m["seconds"] < 0.3 or m.get("mean_db", -99) < -40 or m["true_peak_db"] > -0.3:
            print(f"  !! {name} looks wrong (too short, silent or clipped)", file=sys.stderr)
            bad = 1
    if not only:
     (OUT / "README").write_text(
        "Baketris's announcer clips, made by tools/make_announcer.py with Piper's en_US joe medium voice\n"
        "(rhasspy/piper-voices, MIT; dataset CC0), pitched down and processed with ffmpeg. Original audio.\n"
        "Measurements when made (before: the Rook Deck app's clips):\n" + json.dumps(report, indent=1) + "\n")
    return bad


if __name__ == "__main__":
    sys.exit(main())
