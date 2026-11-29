#!/usr/bin/env python3
"""Pirate 88.3 · Rooftop Signal: the pirate station's DJ (owner, Nov 29: the black market and racing "Jetset radio style",
picked "pirate radio DJ"). An original DJ, DJ Volta, on an unlicensed station that plays the dial's own music and cuts in
between every track with word from the street: the black market's exotic of the week, its convoy-hot stock and
contraband, the race meets and the skate races. The voiced lines are general; the HUD line under them names the actual
item or meet (scripts/audio/radio.gd `pirate_line`), so the station stays right as the stock turns over.

Writes data/pirate_dj.json { "ident": {...}, "segments": [{ "id", "topic", "text", "path" }] } and the recordings,
audio/radio/pirate/<id>.ogg: Piper (the libritts voice the voice bank uses, a quick read), a hot-mic treatment
(make_voices.py's FX "radio", louder top), and a short synth sting ahead of each.

Usage: python3 -I tools/make_pirate_radio.py <piper voices dir> [--force]
"""
import importlib.util, json, os, subprocess, sys, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "audio", "radio", "pirate")
DATA = os.path.join(ROOT, "data", "pirate_dj.json")

spec = importlib.util.spec_from_file_location("make_voices", os.path.join(ROOT, "tools", "make_voices.py"))
mv = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mv)

VOICE = ("en-us-libritts-high", 330)
FX = "highpass=f=180,lowpass=f=6500,equalizer=f=2200:t=q:w=1:g=5,acompressor=threshold=-24dB:ratio=5:attack=3:release=50"

IDENT = ("ident", "You're locked to eighty eight point three. Rooftop Signal. Pirate radio, no license, no apologies. "
         "This is DJ Volta, and the city is ours tonight.")
# topic: exotic | hot | contraband | race | skate | street — radio.gd picks the next segment's topic in this order
SEGMENTS = [
    ("exotic-1", "exotic", "Listen up. Rusty Trigger just got a crate in. One piece, this week only. You know the alley. "
                           "Don't make me say it twice."),
    ("race-1", "race", "Engines on the avenue tonight. The meets are pinned on your map. Win one, and I'll say your "
                       "name on air."),
    ("hot-1", "hot", "Fell off a convoy, if you know what I mean. Hot iron at the black market, cheap. Grab it before "
                     "the owners come looking."),
    ("skate-1", "skate", "Skaters! Race is on, east sidewalk, right by the spawn. Grind the rails, tag the walls, "
                         "beat the clock. Gold pays."),
    ("street-1", "street", "They paint over it. We paint it back. That's the deal, and we never miss a day."),
    ("contraband-1", "contraband", "Hey, skaters. Rusty's selling skates with grind plates. Lace up and take the "
                                   "sidewalks back."),
    ("exotic-2", "exotic", "Something strange behind the counter at Rusty Trigger's. One week, then it's gone. Bring "
                           "Nex. Leave the questions."),
    ("race-2", "race", "Street meet is live. Bring something fast, and keep it off the radar. Heat's up, you run, "
                       "you hide, you lose them."),
    ("contraband-2", "contraband", "Police scanner at the black market. Hear them coming before they ever see you."),
    ("skate-2", "skate", "Somebody went gold on the sidewalk course and I want a rematch. Rooftop Signal says, go "
                         "faster."),
    ("hot-2", "hot", "New boxes at the black market every morning. No receipts, no warranty, no problem."),
    ("street-2", "street", "Rooftop Signal, broadcasting from somewhere you will never find. Stay loud, Nexus City."),
]


def sting(out):
    # a rising two-tone zap and a click: the station's cut-in
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i",
                    "aevalsrc='0.5*sin(2*PI*(500+2600*t)*t)*exp(-6*t)+0.35*sin(2*PI*1320*t)*exp(-14*t)':s=22050:d=0.32",
                    "-ac", "1", out], check=True)


def make(model_dir, sid, text, force):
    out = os.path.join(OUT, sid + ".ogg")
    if os.path.exists(out) and not force:
        return out
    tmp = tempfile.mkdtemp()
    raw = os.path.join(tmp, "raw.wav")
    from piper.config import SynthesisConfig
    import wave
    mv.piper(model_dir, VOICE[0], VOICE[1], text, raw)  # loads the voice
    v = mv._voices[VOICE[0]]
    with wave.open(raw, "wb") as w:   # the quick, punchy read
        v.synthesize_wav(text, w, syn_config=SynthesisConfig(speaker_id=VOICE[1], length_scale=0.88, noise_scale=0.7,
                                                            noise_w_scale=0.8))
    z = os.path.join(tmp, "sting.wav")
    sting(z)
    joined = os.path.join(tmp, "joined.wav")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", z, "-i", raw, "-filter_complex",
                    "[0:a]aresample=22050[a];[1:a]aresample=22050[b];[a][b]concat=n=2:v=0:a=1", joined], check=True)
    mv.ffmpeg(joined, out, FX)
    return out


def main():
    model_dir = sys.argv[1]
    force = "--force" in sys.argv
    os.makedirs(OUT, exist_ok=True)
    rel = lambda p: "res://" + os.path.relpath(p, ROOT).replace(os.sep, "/")
    ident = make(model_dir, IDENT[0], IDENT[1], force)
    segs = []
    for sid, topic, text in SEGMENTS:
        segs.append({"id": sid, "topic": topic, "text": text, "path": rel(make(model_dir, sid, text, force))})
        print(sid, round(mv.duration(os.path.join(OUT, sid + ".ogg")), 1), "s")
    data = {"name": "Pirate 88.3 · Rooftop Signal", "dj": "DJ Volta",
            "ident": {"title": "Station ID", "artist": "DJ Volta", "path": rel(ident), "text": IDENT[1]},
            "segments": segs}
    with open(DATA, "w") as f:
        json.dump(data, f, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
