#!/usr/bin/env python3
"""World Fracture's placeholder mission scores (owner, Dec 6: "I want separate cinematic music for missions" — "Both":
Claude composes placeholder scores now, the owner's AI-made tracks replace them cue by cue).

Reads data/music/score.json (every mission's cues: the scene each one scores, its type and the owner's music direction)
and writes one original loop per cue, synthesised here with numpy, to
    audio/score/placeholder/m<mission>/<cue>.ogg      (boss cues also <cue>_p2.ogg and <cue>_p3.ogg, one per phase)
Recurring themes (the Harbinger's, the Five's five-note motif, Cole's) are written to audio/score/placeholder/themes/.

The owner's own tracks win: scripts/audio/score.gd plays audio/score/m<mission>/<cue>.ogg (or audio/score/themes/<cue>.ogg)
when it exists and falls back to the placeholder. The cue sheets with prompts for an AI music tool are
docs/story/fracture-descent/music-cue-sheets.md (written by this script too).

Every mission sounds like itself: its own key, tempo and scale (seeded by the mission id); every cue type its own
arrangement:
  tension    low drone, pulse, sparse metallic hits                       (command rooms, approaches, investigations)
  action     driving percussion, string ostinato, bass, brass accents      (firefights, chases, escapes)
  boss       action plus brass stabs and choir; _p2 and _p3 add tempo, layers and intensity per phase
  emotional  slow strings and a piano-like melody, no percussion          (memorials, sacrifice)
  mystery    pads, bell motif, silence between phrases                   (archives, revelations)
  grand      wide strings, horns, choir, big drums                        (arrivals, war, finales)
  dark       a villain's theme: low brass, restrained choir, distortion   (the Harbinger)

    python3 tools/make_score.py [--force] [--only 06]
"""
import json, os, subprocess, sys, tempfile, hashlib
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SR = 32000
OUT = os.path.join(ROOT, "audio", "score", "placeholder")
DOC = os.path.join(os.path.dirname(ROOT), "docs", "story", "fracture-descent", "music-cue-sheets.md")
rng = np.random.default_rng(1)

MINOR = [0, 2, 3, 5, 7, 8, 10]
DORIAN = [0, 2, 3, 5, 7, 9, 10]
PHRYG = [0, 1, 3, 5, 7, 8, 10]
MAJOR = [0, 2, 4, 5, 7, 9, 11]
# the recurring motifs (scale degrees): the Five (owner: "a distinctive five-note motif"), the Harbinger, Cole
FIVE = [0, 4, 3, 1, 4]
HARB = [0, 1, 4, 5, 1]
COLE = [4, 3, 2, 0, 1, 2]


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12.0)


def env(n, a, d, s, r):
    a, d, r = int(a * SR), int(d * SR), int(r * SR)
    e = np.full(n, s, dtype=np.float32)
    a = min(a, n); e[:a] = np.linspace(0, 1, a, endpoint=False) if a else e[:a]
    if a + d < n:
        e[a:a + d] = np.linspace(1, s, d, endpoint=False)
    if r and n > r:
        e[-r:] *= np.linspace(1, 0, r)
    return e


def lp(x, cut):
    """one-pole low-pass (cut in Hz, scalar or per-sample array)"""
    cut = np.broadcast_to(np.asarray(cut, dtype=np.float32), x.shape)
    a = 1.0 - np.exp(-2 * np.pi * cut / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):          # numba-free but kept to short notes / stems
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def lp_fast(x, cut):
    """fixed-cut low-pass via FFT (for long stems)"""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= 1 / np.sqrt(1 + (f / cut) ** 4)
    return np.fft.irfft(X, len(x)).astype(np.float32)


def bp_fast(x, lo, hi):
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= ((f > lo) & (f < hi)).astype(np.float32)
    return np.fft.irfft(X, len(x)).astype(np.float32)


def saw(f, n, detune=(0.0,), phase=None):
    t = np.arange(n) / SR
    out = np.zeros(n, dtype=np.float32)
    for d in detune:
        ph = (t * f * (1 + d) + (rng.random() if phase is None else phase)) % 1.0
        out += (2 * ph - 1).astype(np.float32)
    return out / len(detune)


def sine(f, n, ph=0.0):
    return np.sin(2 * np.pi * f * np.arange(n) / SR + ph).astype(np.float32)


def reverb(x, secs=2.4, wet=0.32):
    n = int(secs * SR)
    ir = (rng.standard_normal(n) * np.exp(-np.arange(n) / (SR * secs / 6.0))).astype(np.float32)
    ir = lp_fast(ir, 6000)
    ir /= np.sqrt((ir ** 2).sum())
    L = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(ir, L), L)[:len(x)]
    # fold the tail back so the loop's start carries the end's reverb
    tail = np.fft.irfft(np.fft.rfft(x, L) * np.fft.rfft(ir, L), L)[len(x):]
    y[:len(tail)] += tail[:len(x)]
    return ((1 - wet) * x + wet * y * 0.9).astype(np.float32)


class Mission:
    """a mission's own musical identity, seeded by its id"""
    def __init__(self, mid):
        h = int(hashlib.sha1(mid.encode()).hexdigest(), 16)
        self.root = 38 + (h % 7)                      # D2 .. G#2-ish
        self.scale = [MINOR, DORIAN, PHRYG, MINOR][(h >> 4) % 4]
        self.tempo = 88 + (h >> 8) % 24               # its pulse; types scale it
        self.prog = [[0, 5, 3, 6], [0, 3, 4, 0], [0, 6, 5, 4], [0, 2, 5, 4]][(h >> 12) % 4]
        self.seed = h % 100000

    def note(self, degree, octave=0):
        sc = self.scale
        o, d = divmod(degree, 7)
        return self.root + 12 * (o + octave) + sc[d]


def chord(m, deg, octave=1):
    return [m.note(deg, octave), m.note(deg + 2, octave), m.note(deg + 4, octave)]


def place(buf, at, x, gain=1.0):
    at = int(at)
    if at >= len(buf):
        return
    k = min(len(x), len(buf) - at)
    buf[at:at + k] += x[:k] * gain


# ------------------------------------------------------------------------------------------ instruments
def pad_layer(m, n, bar, prog, octave=1, bright=1400, gain=0.22, choir=False):
    out = np.zeros(n, dtype=np.float32)
    nb = int(bar * SR)
    for i in range(0, n, nb):
        deg = prog[(i // nb) % len(prog)]
        seg = min(nb + int(0.6 * SR), n - i)
        s = np.zeros(seg, dtype=np.float32)
        for nt in chord(m, deg, octave):
            s += saw(hz(nt), seg, detune=(-0.004, 0.0, 0.005))
        s = lp_fast(s, bright)
        if choir:
            s = bp_fast(s, 500, 1400) * 1.6 + s * 0.3
        s *= env(seg, 0.9, 0.5, 0.85, 0.7)
        place(out, i, s, gain)
    return out


def bass_layer(m, n, beat, prog, bar_beats=4, pattern=(1, 0, 1, 1), gain=0.32):
    out = np.zeros(n, dtype=np.float32)
    step = beat / 2
    for k in range(int(n / (step * SR))):
        if not pattern[k % len(pattern)]:
            continue
        deg = prog[int(k * step / (beat * bar_beats)) % len(prog)]
        f = hz(m.note(deg, -1))
        ln = int(step * SR * 0.95)
        s = (sine(f, ln) * 0.8 + lp_fast(saw(f, ln), 600) * 0.4) * env(ln, 0.005, 0.12, 0.6, 0.04)
        place(out, k * step * SR, s, gain)
    return out


def ostinato(m, n, beat, prog, bar_beats=4, octave=2, gain=0.12, sub=4):
    out = np.zeros(n, dtype=np.float32)
    step = beat / sub      # sixteenths at sub=4
    arp = [0, 2, 4, 2, 0, 4, 2, 4]
    for k in range(int(n / (step * SR))):
        deg = prog[int(k * step / (beat * bar_beats)) % len(prog)]
        nt = m.note(deg + arp[k % len(arp)], octave)
        ln = int(step * SR * 0.9)
        s = lp_fast(saw(hz(nt), ln, detune=(-0.003, 0.003)), 2600) * env(ln, 0.004, 0.05, 0.5, 0.03)
        place(out, k * step * SR, s, gain * (1.15 if k % 4 == 0 else 0.85))
    return out


def kick(ln=0.45):
    n = int(ln * SR)
    t = np.arange(n) / SR
    f = 42 + 110 * np.exp(-t * 28)
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7)).astype(np.float32)


def taiko(ln=0.9):
    n = int(ln * SR)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * np.cumsum(70 + 60 * np.exp(-t * 18)) / SR) * np.exp(-t * 4.5)
    skin = lp_fast(rng.standard_normal(n).astype(np.float32), 900) * np.exp(-t * 22) * 0.6
    return (body + skin).astype(np.float32)


def metal(ln=0.35, lo=2500, hi=7000):
    n = int(ln * SR)
    t = np.arange(n) / SR
    return (bp_fast(rng.standard_normal(n).astype(np.float32), lo, hi) * np.exp(-t * 14)).astype(np.float32)


def snare(ln=0.3):
    n = int(ln * SR)
    t = np.arange(n) / SR
    return (bp_fast(rng.standard_normal(n).astype(np.float32), 900, 6000) * np.exp(-t * 18) * 0.8
            + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25) * 0.5).astype(np.float32)


def drums(n, beat, style, gain=0.5):
    out = np.zeros(n, dtype=np.float32)
    k_ = kick(); t_ = taiko(); s_ = snare()
    steps = int(n / (beat / 2 * SR))
    for k in range(steps):
        at = k * beat / 2 * SR
        b = k % 16
        if style == "action":
            if b in (0, 3, 6, 8, 11, 14): place(out, at, k_, 0.9)
            if b in (4, 12): place(out, at, s_, 0.6)
            if b % 2 == 1: place(out, at, metal(0.08, 6000, 11000), 0.12)
            if b in (0, 8): place(out, at, t_, 0.5)
        elif style == "boss":
            if b in (0, 2, 3, 6, 8, 10, 11, 14): place(out, at, k_, 0.95)
            if b in (4, 12): place(out, at, s_, 0.7)
            if b in (0, 7, 8, 15): place(out, at, t_, 0.8)
            place(out, at, metal(0.06, 6500, 12000), 0.08)
        elif style == "grand":
            if b in (0, 6, 8, 12, 14): place(out, at, t_, 0.9)
            if b in (4, 12): place(out, at, s_, 0.35)
        elif style == "tension":
            if b in (0, 10): place(out, at, k_, 0.5)
            if b == 7: place(out, at, metal(0.5, 1800, 5000), 0.25)
        elif style == "dark":
            if b in (0, 8): place(out, at, t_, 0.7)
            if b == 12: place(out, at, metal(0.7, 900, 3000), 0.2)
    return out * gain


def brass_stabs(m, n, beat, prog, bar_beats=4, gain=0.18, every=1):
    out = np.zeros(n, dtype=np.float32)
    nb = beat * bar_beats
    for i in range(int(n / (nb * SR))):
        if i % every:
            continue
        deg = prog[i % len(prog)]
        ln = int(beat * 1.4 * SR)
        s = np.zeros(ln, dtype=np.float32)
        for nt in chord(m, deg, 0) + [m.note(deg, 1)]:
            s += saw(hz(nt), ln, detune=(-0.006, 0.006))
        e = env(ln, 0.02, 0.3, 0.45, 0.25)
        s = lp_fast(s, 1800) * e
        place(out, i * nb * SR, s, gain)
    return out


def melody(m, n, beat, motif, start_beats, octave=2, note_beats=1.0, gain=0.16, voice="pluck", repeat_every=None):
    out = np.zeros(n, dtype=np.float32)
    t0 = start_beats
    while t0 * beat * SR < n:
        for j, d in enumerate(motif):
            nt = m.note(d, octave)
            ln = int(note_beats * beat * SR * (1.6 if voice != "pluck" else 2.2))
            f = hz(nt)
            if voice == "pluck":      # piano-like: Karplus-Strong-ish decaying partials
                tt = np.arange(ln) / SR
                s = sum(np.sin(2 * np.pi * f * h * tt) * np.exp(-tt * (1.6 + h * 1.1)) / h for h in range(1, 6))
            elif voice == "bell":
                tt = np.arange(ln) / SR
                s = np.sin(2 * np.pi * f * tt + 2.2 * np.sin(2 * np.pi * f * 3.5 * tt) * np.exp(-tt * 2)) * np.exp(-tt * 1.4)
            elif voice == "horn":
                s = lp_fast(saw(hz(nt - 12), ln, detune=(-0.004, 0.004)), 1100) * env(ln, 0.12, 0.3, 0.7, 0.3)
            else:                      # string line
                s = lp_fast(saw(f, ln, detune=(-0.005, 0.0, 0.005)), 2400) * env(ln, 0.25, 0.2, 0.8, 0.35)
            place(out, (t0 + j * note_beats) * beat * SR, np.asarray(s, dtype=np.float32), gain)
        if repeat_every is None:
            break
        t0 += repeat_every
    return out


def drone(m, n, gain=0.2, dark=False):
    f = hz(m.root - 12)
    s = sine(f, n) * 0.7 + lp_fast(saw(f * (1.0 if not dark else 1.0), n, detune=(-0.002, 0.002)), 220 if dark else 380) * 0.6
    s += sine(f * 1.5, n) * (0.0 if dark else 0.15)
    wob = 0.8 + 0.2 * np.sin(2 * np.pi * np.arange(n) / SR / 7.0)
    return (s * wob * gain).astype(np.float32)


# ------------------------------------------------------------------------------------------ arrangements
def compose(m, cue, kind, phase=1, motif=None):
    tempo = {"tension": 0.8, "action": 1.35, "boss": 1.4, "emotional": 0.62, "mystery": 0.7, "grand": 1.0, "dark": 0.75}[kind]
    bpm = m.tempo * tempo * (1.0 + 0.06 * (phase - 1))
    beat = 60.0 / bpm
    bars = 16 if kind in ("action", "boss") else 12
    n = int(bars * 4 * beat * SR)
    prog = m.prog
    mix = np.zeros(n, dtype=np.float32)
    if kind == "tension":
        mix += drone(m, n, 0.22)
        mix += pad_layer(m, n, beat * 8, prog, octave=0, bright=700, gain=0.12)
        mix += drums(n, beat, "tension", 0.5)
        mix += bass_layer(m, n, beat, prog, pattern=(1, 0, 0, 0, 1, 0, 0, 0), gain=0.2)
    elif kind == "action":
        mix += drums(n, beat, "action", 0.55)
        mix += ostinato(m, n, beat, prog, gain=0.11)
        mix += bass_layer(m, n, beat, prog, pattern=(1, 1, 0, 1), gain=0.28)
        mix += pad_layer(m, n, beat * 4, prog, octave=1, bright=1600, gain=0.1)
        mix += brass_stabs(m, n, beat, prog, gain=0.12, every=2)
    elif kind == "boss":
        mix += drums(n, beat, "boss", 0.55 + 0.08 * phase)
        mix += ostinato(m, n, beat, prog, gain=0.1 + 0.02 * phase)
        mix += bass_layer(m, n, beat, prog, pattern=(1, 1, 1, 1) if phase > 1 else (1, 0, 1, 1), gain=0.3)
        mix += brass_stabs(m, n, beat, prog, gain=0.16 + 0.03 * phase, every=1 if phase > 1 else 2)
        mix += pad_layer(m, n, beat * 4, prog, octave=1, bright=1300, gain=0.12 + 0.03 * phase, choir=phase >= 2)
        if phase == 3:
            mix += melody(m, n, beat, motif or [0, 2, 4, 3], 8, octave=1, note_beats=2, gain=0.12, voice="horn", repeat_every=16)
    elif kind == "emotional":
        mix += pad_layer(m, n, beat * 8, prog, octave=1, bright=1100, gain=0.16)
        mix += melody(m, n, beat, motif or COLE, 4, octave=2, note_beats=1.5, gain=0.2, voice="pluck", repeat_every=16)
        mix += melody(m, n, beat, (motif or COLE)[::-1], 12, octave=1, note_beats=2, gain=0.09, voice="string", repeat_every=24)
    elif kind == "mystery":
        mix += drone(m, n, 0.14)
        mix += pad_layer(m, n, beat * 8, prog, octave=1, bright=900, gain=0.12, choir=True)
        mix += melody(m, n, beat, motif or FIVE, 4, octave=3, note_beats=1.0, gain=0.14, voice="bell", repeat_every=20)
    elif kind == "grand":
        mix += drums(n, beat, "grand", 0.6)
        mix += pad_layer(m, n, beat * 4, prog, octave=1, bright=2200, gain=0.16, choir=True)
        mix += bass_layer(m, n, beat, prog, pattern=(1, 0, 0, 0, 1, 0, 1, 0), gain=0.26)
        mix += melody(m, n, beat, motif or FIVE, 4, octave=1, note_beats=2, gain=0.15, voice="horn", repeat_every=16)
        mix += ostinato(m, n, beat, prog, octave=2, gain=0.06)
    elif kind == "dark":
        mix += drone(m, n, 0.26, dark=True)
        mix += pad_layer(m, n, beat * 8, prog, octave=0, bright=600, gain=0.14, choir=True)
        mix += melody(m, n, beat, motif or HARB, 2, octave=0, note_beats=2, gain=0.2, voice="horn", repeat_every=16)
        mix += drums(n, beat, "dark", 0.6)
        mix = np.tanh(mix * 1.6) / 1.6
    mix = reverb(mix, 3.0 if kind in ("grand", "mystery", "emotional", "dark") else 1.8, 0.35 if kind != "action" else 0.22)
    # loop seam: a short crossfade of the end into the start
    xf = int(0.25 * SR)
    mix[:xf] = mix[:xf] * np.linspace(0, 1, xf) + mix[-xf:] * np.linspace(1, 0, xf)
    mix = mix[:-xf]
    peak = np.abs(mix).max() or 1.0
    return (mix / peak * 0.85).astype(np.float32)


def write_ogg(x, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        tmp = f.name
    import wave
    with wave.open(tmp, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "3", path], check=True)
    os.remove(tmp)


MOTIFS = {"five": FIVE, "harbinger": HARB, "cole": COLE}


def cue_sheets(score):
    out = ["# World Fracture — mission music cue sheets",
           "",
           "Every mission has its own score; every action scene its own cue (owner, Dec 6). Placeholder music for every cue",
           "is in the game now (`tools/make_score.py`). To replace a cue with your own track, make it with your AI music tool",
           "from the prompt below and drop it into the repo at the path shown: the game plays your file instead of the",
           "placeholder, nothing else to change. Boss cues can have phase versions (`_p2`, `_p3`) that the game blends to as",
           "the boss's health falls. Make loops 60–120 s long, OGG Vorbis, no fade-out at the end.",
           "",
           "Recurring themes live in `audio/score/themes/` and play in every mission that uses them.",
           ""]
    for mid, ms in score["missions"].items():
        out += ["## Mission %s — %s" % (mid, ms["title"]), ""]
        for cue, c in ms["cues"].items():
            where = ("audio/score/themes/%s.ogg" % cue) if c.get("theme") else ("audio/score/m%s/%s.ogg" % (mid, cue))
            out += ["### %s — %s" % (cue, c["scene"]),
                    "- **File:** `godot-world-fracture/%s`%s" % (where, "  (+ `_p2`, `_p3` for the boss phases)" if c["type"] == "boss" else ""),
                    "- **Direction (your script):** %s" % c["direction"],
                    "- **Prompt:** %s" % c["prompt"], ""]
    os.makedirs(os.path.dirname(DOC), exist_ok=True)
    open(DOC, "w").write("\n".join(out) + "\n")


def main():
    force = "--force" in sys.argv
    only = sys.argv[sys.argv.index("--only") + 1] if "--only" in sys.argv else ""
    score = json.load(open(os.path.join(ROOT, "data", "music", "score.json")))
    cue_sheets(score)
    done = 0
    for mid, ms in score["missions"].items():
        if only and mid != only:
            continue
        m = Mission(mid)
        for cue, c in ms["cues"].items():
            base = os.path.join(OUT, "themes" if c.get("theme") else "m" + mid, cue)
            phases = [1, 2, 3] if c["type"] == "boss" else [1]
            for ph in phases:
                path = base + ("" if ph == 1 else "_p%d" % ph) + ".ogg"
                if os.path.exists(path) and not force:
                    continue
                tm = Mission(c["theme"]) if c.get("theme") else m
                x = compose(tm, cue, c["type"], ph, MOTIFS.get(c.get("motif", "")))
                write_ogg(x, path)
                done += 1
                print("scored", os.path.relpath(path, ROOT), flush=True)
    print("cues written:", done)


if __name__ == "__main__":
    main()
