#!/usr/bin/env python3
"""Casts every speaker of data/dialogue/voices.json onto a Kokoro-82M voice (the Dec 6 re-voice; make_voices.py reads
data/dialogue/kokoro_cast.json). The main cast is picked by name (MAIN); everyone else keeps their gender: the median
pitch of their current takes says man or woman, and a voice is drawn from that pool by their name, steering clear of the
main cast's voices. The machine voices (the Fracture's constructs, PA and system voices on Piper's alan / amy) stay
on Piper: their treatments are built for that robotic read.
  python3 tools/kokoro_cast.py"""
import json, os, glob, zlib
import numpy as np, librosa
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LINES = os.path.join(ROOT, "audio", "voices", "lines")
MAIN = {"NOVA": "af_heart", "PLAYER_m": "am_michael", "PLAYER_f": "af_bella", "PLAYER_r": "am_michael", "MARA": "af_kore",
        "ROOK": "am_adam", "THE FIRST KEEPER": "bm_george", "THE HARBINGER": "bm_daniel", "VYRAK": "bm_daniel", "NEWS": "af_jessica",
        "GLOBAL BROADCAST": "af_jessica"}
FEMALE = ["af_sarah", "af_nicole", "bf_emma", "af_river", "bf_alice", "af_aoede", "bf_isabella", "af_sky", "af_alloy", "bf_lily", "af_nova"]
MALE = ["am_eric", "am_liam", "bm_lewis", "am_onyx", "am_fenrir", "bm_fable", "am_echo", "am_puck"]
CHILD = "af_sky"

def f0(path):
    y, sr = librosa.load(path, sr=16000)
    f, voiced, _ = librosa.pyin(y, fmin=60, fmax=400, sr=sr)
    f = f[voiced] if voiced is not None else f
    f = f[~np.isnan(f)]
    return float(np.median(f)) if len(f) else 0.0

# the treatments move the pitch (asetrate): undo it before judging the voice
SHIFT = {"vyrak": 0.8, "deep": 0.9, "crown": 0.86, "fracture": 0.75, "child": 1.22}
F_WORDS = ("WOMAN", "MOTHER", "MOM", "GIRL", "SISTER", "LADY", "QUEEN", "WIFE", "DAUGHTER", "NURSE")
M_WORDS = ("MAN", "BOY", "FATHER", "DAD", "BROTHER", "KING", "HUSBAND", "SON", "GUY")

def gender_hint(sp, people):
    words = sp.replace("(", " ").replace(")", " ").split()
    if any(w in F_WORDS for w in words):
        return "f"
    if any(w in M_WORDS for w in words):
        return "m"
    b = people.get(sp)
    return b if b else ""

def main():
    import importlib.util
    spec = importlib.util.spec_from_file_location("mv", os.path.join(ROOT, "tools", "make_voices.py"))
    mv = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mv)
    people = {}
    pj = os.path.join(ROOT, "data", "dialogue", "people.json")
    if os.path.exists(pj):
        for p in json.load(open(pj)).get("people", {}).values():
            if isinstance(p, dict) and p.get("name"):
                people[str(p["name"]).upper()] = "f" if str(p.get("body", "")).startswith("f") else "m"
    v = json.load(open(os.path.join(ROOT, "data", "dialogue", "voices.json")))
    by = {}
    for lid, x in v["lines"].items():
        by.setdefault(x["speaker"], []).append(lid)
    cast = {}
    for sp, ids in sorted(by.items()):
        if sp == "PLAYER":
            continue
        if sp in MAIN:
            cast[sp] = MAIN[sp]
            continue
        pitches = []
        for lid in ids[:3]:
            p = os.path.join(LINES, lid + ".ogg")
            if os.path.exists(p):
                pitches.append(f0(p))
        hz = float(np.median(pitches)) if pitches else 120.0
        fx = mv.CAST.get(sp, (None, None, "plain"))[2]
        hz /= SHIFT.get(fx, 1.0)
        g = gender_hint(sp, people) or ("f" if hz > 165 else "m")
        if fx == "child":
            cast[sp] = CHILD
            continue
        pool = FEMALE if g == "f" else MALE
        cast[sp] = pool[zlib.crc32(sp.encode()) % len(pool)]
        print("%-34s %5.0f Hz  %s" % (sp, hz, cast[sp]), flush=True)
    for k in ("PLAYER_m", "PLAYER_f", "PLAYER_r"):
        cast[k] = MAIN[k]
    json.dump(cast, open(os.path.join(ROOT, "data", "dialogue", "kokoro_cast.json"), "w"), indent=0, sort_keys=True)
    print(len(cast), "speakers cast")

if __name__ == "__main__":
    main()
