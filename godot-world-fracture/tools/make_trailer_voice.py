#!/usr/bin/env python3
"""NOVA tells the story in the trailer (owner, Jan 2: "I want … Nova" to tell the story). Each line of
tools/trailer_shots.json `vo` is spoken by Kokoro's af_heart (NOVA's cast voice, tools/kokoro_cast.py) through the
kokoro-onnx runtime, given NOVA's synthetic treatment (tools/make_voices.py FX["nova"]: a pitch-locked chorus, a short
metallic slap, an airy top) and equalised to the owner's own NOVA recordings (assets-src/voices-provided 04/06/08/09),
so she sounds like the NOVA in the game. One wav a line in <out>/.
  python3 tools/make_trailer_voice.py --out /tmp/trailer/vo --model-dir /path/with/kokoro-v1.0.onnx+voices-v1.0.bin
"""
import argparse, json, os, subprocess, tempfile
import numpy as np
import soundfile as sf

GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROVIDED = os.path.join(os.path.dirname(GAME), "assets-src", "voices-provided")
NOVA_REF = ["04.ogg", "06.ogg", "08.ogg", "09.ogg"]
NOVA_FX = ("highpass=f=120,chorus=0.55:0.85:22|31:0.32|0.24:0.3|0.45:1.6|2.2,aecho=0.8:0.6:14|29:0.16|0.1,"
           "treble=g=3:f=6500,vibrato=f=5.5:d=0.04,acompressor=threshold=-20dB:ratio=3:attack=4:release=60")

def spectrum(y):
    import librosa
    m = np.abs(librosa.stft(y, n_fft=1024, hop_length=256))
    e = (m ** 2).sum(axis=0)
    keep = e > e.max() * 0.01
    return np.sqrt((m[:, keep] ** 2).mean(axis=1)) + 1e-9

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", required=True)
    ap.add_argument("--model-dir", required=True)
    ap.add_argument("--voice", default="af_heart")
    ap.add_argument("--speed", type=float, default=0.9)
    a = ap.parse_args()
    import librosa
    from kokoro_onnx import Kokoro
    from scipy.ndimage import uniform_filter1d
    os.makedirs(a.out, exist_ok=True)
    tts = Kokoro(os.path.join(a.model_dir, "kokoro-v1.0.onnx"), os.path.join(a.model_dir, "voices-v1.0.bin"))
    lines = json.load(open(os.path.join(GAME, "tools", "trailer_shots.json")))["vo"]
    # the owner's NOVA: the long-term spectrum every line is equalised toward
    ref = np.concatenate([librosa.load(os.path.join(PROVIDED, f), sr=24000)[0] for f in NOVA_REF if os.path.exists(os.path.join(PROVIDED, f))])
    ref_s = spectrum(ref) if len(ref) else None
    for i, ln in enumerate(lines):
        y, sr = tts.create(ln["text"], voice=a.voice, speed=float(ln.get("speed", a.speed)), lang="en-us")
        y = y.astype(np.float32)
        if ref_s is not None:
            gain = uniform_filter1d(np.clip(ref_s / spectrum(y), 0.25, 4.0), 9)
            st = librosa.stft(y, n_fft=1024, hop_length=256)
            y = librosa.istft(st * gain[:, None], hop_length=256, length=len(y)).astype(np.float32)
        with tempfile.TemporaryDirectory() as d:
            raw = os.path.join(d, "raw.wav")
            sf.write(raw, y / (np.abs(y).max() + 1e-6) * 0.9, sr)
            out = os.path.join(a.out, "%02d.wav" % i)
            subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", raw, "-af", NOVA_FX + ",loudnorm=I=-16:TP=-1.5", "-ar", "48000", out], check=True)
        print("NOVA %02d  %.2fs  %s" % (i, len(y) / sr, ln["text"]))

if __name__ == "__main__":
    main()
