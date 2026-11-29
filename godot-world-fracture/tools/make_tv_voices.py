#!/usr/bin/env python3
"""Voices the TV shows (data/tv/shows.json) with Piper (local neural TTS, en-us-libritts-high from github.com/rhasspy/piper
release v0.0.2): one cast voice per speaker, plain (no radio / TV-speaker treatment), levelled to a common loudness and
written to audio/tv/<show>_<episode>_<line>.ogg, the file names scripts/city/tv_station.gd looks for. A line with no clip
still plays, timed by its length.

Usage: python3 tools/make_tv_voices.py <dir holding en-us-libritts-high.onnx> [--force] [--only SHOW_ID]
Needs: pip install piper-tts soundfile numpy; ffmpeg.
The speakers here avoid the ids make_voices.py gives NOVA, the news anchor and the story's cast."""
import json, os, subprocess, sys, tempfile, wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "audio", "tv")

# speaker -> (libritts speaker id, length_scale)
CAST = {
    # women
    "PRIYA": (14, 1.0), "LENA": (62, 1.0), "JADE": (98, 0.97), "QUILL": (140, 1.08), "MAYA": (188, 0.98), "TESSA": (242, 1.0),
    "IMOGEN": (290, 1.0), "COOK_MAYA": (344, 1.0), "LUNA": (440, 0.95), "NOOR": (524, 1.0), "DR_HALE": (596, 1.04),
    "TENANT": (650, 1.0), "AUDIENCE_2": (698, 1.0), "COOK_ARI": (746, 0.97),
    # men
    "TOM": (8, 1.0), "REPORTER_ALI": (50, 0.95), "LANDLORD": (110, 1.05), "BROKER": (134, 0.98), "PRODUCER": (200, 1.0),
    "DANTE": (272, 0.95), "KAIRO": (326, 1.0), "SILAS": (350, 1.02), "ENGINEER": (374, 1.0), "VEX": (398, 0.97),
    "NARRATOR": (416, 1.14), "REX": (458, 0.9), "HALCYON": (476, 1.0), "GHOSTLINE": (494, 1.0), "VOLT": (512, 0.96),
    "IRONSIDE": (542, 1.08), "NYX7": (578, 0.95), "OFFICER": (608, 1.0), "COWELL": (686, 1.0), "INFORMANT": (722, 1.05),
    "CARTOGRAPHER": (752, 1.12), "CHIEF": (776, 1.1), "DEV": (806, 0.98), "MR_BRODY": (824, 1.08), "APPLICANT": (848, 1.0),
    "DEX": (878, 0.98), "VISITOR": (890, 1.12), "AUDIENCE_1": (86, 1.0), "BANDLEADER": (284, 1.0), "BRUNO": (308, 1.02),
    "COOK_DEV": (404, 0.98),
}

def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args:
        sys.exit(__doc__)
    force = "--force" in sys.argv
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
    import numpy as np, soundfile as sf
    from piper import PiperVoice
    from piper.config import SynthesisConfig
    voice = PiperVoice.load(os.path.join(args[0], "en-us-libritts-high.onnx"))
    shows = json.load(open(os.path.join(ROOT, "data", "tv", "shows.json")))["shows"]
    os.makedirs(OUT, exist_ok=True)
    made = 0
    for sh in shows:
        if only and sh["id"] != only:
            continue
        for ei, ep in enumerate(sh["episodes"], 1):
            n = 0
            for sc in ep["scenes"]:
                for who, text in sc[1]:
                    n += 1
                    out = os.path.join(OUT, "%s_%d_%02d.ogg" % (sh["id"], ei, n))
                    if os.path.exists(out) and not force:
                        continue
                    spk, ls = CAST[who]
                    tmp = tempfile.mktemp(suffix=".wav")
                    with wave.open(tmp, "wb") as w:
                        voice.synthesize_wav(text, w, syn_config=SynthesisConfig(speaker_id=spk, length_scale=ls, noise_scale=0.6, noise_w_scale=0.75))
                    y, sr = sf.read(tmp)
                    os.remove(tmp)
                    if y.ndim > 1:
                        y = y.mean(axis=1)
                    live = y[np.abs(y) > 0.01]
                    rms = float(np.sqrt(np.mean(live ** 2))) if live.size else 0.0
                    if rms < 1e-4:
                        sys.exit("silent take: %s %s" % (out, text))
                    y = y * (0.1 / rms)
                    peak = float(np.abs(y).max())
                    if peak > 0.89:
                        y = y * (0.89 / peak)
                    pad = np.zeros(int(sr * 0.12))
                    y = np.concatenate([pad, y, pad])
                    wav = tempfile.mktemp(suffix=".wav")
                    sf.write(wav, y, sr, subtype="PCM_16")
                    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", out], check=True)
                    os.remove(wav)
                    made += 1
    print("voiced %d lines into %s" % (made, OUT))

if __name__ == "__main__":
    main()
