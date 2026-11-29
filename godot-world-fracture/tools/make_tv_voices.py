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
    "CELESTE": (98, 1.0), "JUNO": (128, 0.97), "VEGA": (158, 0.97),
    "COACH_MIRA": (188, 1.05), "MOTH": (224, 1.0), "MAYA": (242, 0.98), "TESSA": (266, 1.0), "LOLA": (302, 0.98),
    "DR_HALE": (344, 1.04), "TENANT": (440, 1.0), "INES": (470, 1.0), "ROSA": (524, 1.0), "DOT": (596, 0.92),
    "MS_ALDER": (626, 1.02), "KIRA": (650, 0.97), "BEA": (698, 1.0), "SABLE": (746, 0.95),     "KOA": (830, 0.98), "HOST_VANE": (872, 0.98), "RHYS": (56, 1.04),
    # The Last District (the owner's scripts)
    "RENEE": (14, 1.02), "LAURA": (62, 1.0), "DISPATCH": (794, 1.0), "NEWS_REPORTER": (518, 0.98), "EMPLOYEE": (512, 1.0),
    "MARCUS": (8, 1.0), "HARRIS": (20, 1.12), "VICTOR": (32, 1.08), "DARIUS": (50, 0.97), "DANIEL": (428, 1.0),
    "BLAKE": (410, 1.0), "COLE": (416, 1.0), "GUARD": (458, 1.05), "OFFICER": (464, 1.0), "MAN": (476, 1.05),
    "ATTENDANT": (482, 1.0), "INFORMANT": (488, 1.05), "FIGURE": (494, 1.1), "UNKNOWN_VOICE": (500, 1.18),
    "RECORDS_CLERK": (506, 1.0),
    # men
    "DEV": (86, 0.98),
    "MR_BRODY": (92, 1.08), "APPLICANT": (104, 1.0), "LANDLORD": (110, 1.05), "BROKER": (116, 0.98), "PRODUCER": (122, 1.0),
    "REPORTER_ALI": (134, 0.95), "GIDEON": (146, 1.0), "HOLLIS": (152, 1.06), "BARON": (200, 1.06), "MARCUS": (212, 0.98),
    "THE_SIGNAL": (248, 1.2), "PAUL": (272, 1.0), "KEEPER_JUDE": (284, 1.1), "MO": (296, 1.0), "THE_HOST": (308, 1.15),
    "NARRATOR": (320, 1.0), "BOONE": (326, 0.9), "RUIZ": (332, 1.0), "NICO": (338, 0.97), "POP": (350, 1.1),
    "RAFE": (362, 0.97), "WALT": (368, 1.0), "UNCLE_LENNY": (374, 1.0), "PIP": (386, 0.92), "DESMOND": (392, 1.0),
    "SOL": (398, 1.05), "MO_RELL": (404, 0.98),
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
                    if not who:
                        continue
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
