#!/usr/bin/env python3
"""World Fracture's trailer score (owner, Jan 2: music "More like destiny"): an original epic orchestral cue — choir,
strings, brass, timpani and taiko — written note by note here and played by a General MIDI orchestra (FluidR3_GM via
fluidsynth), then reverb and mastering with ffmpeg. Not Destiny's music: its own themes, in its spirit (a choir over
strings in a minor key, a horn call, war drums, a full-orchestra climax and a hard stop).

The cue follows the trailer's acts (tools/trailer_shots.json `acts`):
  0–8 s    cold open   a low string drone, a choir breath, timpani hits on the flashes
  8–30 s   the world   choir and strings, the horn theme (NOVA tells the story over it)
  30–55 s  the rise    taiko pulse, the low-string ostinato, brass stabs, a swell and a snare roll
  55–72 s  the climax  everything: choir forte, brass on the theme, drums; the hard stop on 72
  72–80 s  the tail    the last chord ringing out under the logo
  python3 tools/make_trailer_score.py --out score.wav [--sf2 /usr/share/sounds/sf2/FluidR3_GM.sf2]
"""
import argparse, os, subprocess, tempfile
import mido

BPM = 100
BEAT = 60.0 / BPM            # 0.6 s
TPB = 480

# General MIDI programs / channels
CH = { "strings": (0, 48), "tremolo": (1, 44), "choir": (2, 52), "horn": (3, 60), "brass": (4, 61), "lowbrass": (5, 57),
       "timpani": (6, 47), "taiko": (7, 116), "cello": (8, 42), "drums": (9, None), "voice": (10, 53), "piano": (11, 0) }

D = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
def n(name):                 # "D3", "Bb2", "F#4" → MIDI number
    p = D[name[0]]
    i = 1
    if name[1] == "b":
        p -= 1; i = 2
    elif name[1] == "#":
        p += 1; i = 2
    return 12 * (int(name[i:]) + 1) + p

# chords (root-position voicings for pads) in D minor
CHORD = { "Dm": ["D3", "A3", "D4", "F4", "A4"], "Bb": ["Bb2", "F3", "Bb3", "D4", "F4"], "F": ["F2", "C3", "F3", "A3", "C4"],
          "C": ["C3", "G3", "C4", "E4", "G4"], "Gm": ["G2", "D3", "G3", "Bb3", "D4"], "A": ["A2", "E3", "A3", "C#4", "E4"],
          "Dm/F": ["F2", "A3", "D4", "F4", "A4"] }

class Score:
    def __init__(self):
        self.ev = []         # (seconds, channel, note, velocity, duration seconds)
        self.cc = []         # (seconds, channel, controller, value)
    def note(self, t, part, pitch, vel, dur):
        self.ev.append((t, CH[part][0], n(pitch) if isinstance(pitch, str) else pitch, int(max(1, min(127, vel))), dur))
    def chord(self, t, part, name, vel, dur, lo=0, hi=5, octave=0):
        for p in CHORD[name][lo:hi]:
            self.note(t, part, n(p) + 12 * octave, vel, dur)
    def swell(self, t0, t1, part, v0, v1, steps=16):
        for k in range(steps + 1):
            self.cc.append((t0 + (t1 - t0) * k / steps, CH[part][0], 11, int(v0 + (v1 - v0) * k / steps)))
    def drum(self, t, key, vel):
        self.ev.append((t, 9, key, int(max(1, min(127, vel))), 0.2))

    def midi(self, path):
        mid = mido.MidiFile(ticks_per_beat=TPB)
        tr = mido.MidiTrack()
        mid.tracks.append(tr)
        tr.append(mido.MetaMessage("set_tempo", tempo=mido.bpm2tempo(BPM), time=0))
        msgs = []
        for part, (ch, prog) in CH.items():
            if prog is not None:
                msgs.append((0.0, 0, mido.Message("program_change", channel=ch, program=prog)))
            msgs.append((0.0, 1, mido.Message("control_change", channel=ch, control=91, value=90)))   # reverb send
            msgs.append((0.0, 1, mido.Message("control_change", channel=ch, control=7, value=110)))
            msgs.append((0.0, 1, mido.Message("control_change", channel=ch, control=11, value=100)))
        for (t, ch, c, v) in self.cc:
            msgs.append((t, 1, mido.Message("control_change", channel=ch, control=c, value=max(0, min(127, v)))))
        for (t, ch, p, v, d) in self.ev:
            msgs.append((t, 3, mido.Message("note_on", channel=ch, note=p, velocity=v)))
            msgs.append((t + d, 2, mido.Message("note_off", channel=ch, note=p, velocity=0)))
        msgs.sort(key=lambda m: (m[0], m[1]))
        last = 0
        for (t, _, m) in msgs:
            tick = int(round(t / BEAT * TPB))
            m.time = max(0, tick - last)
            last = max(last, tick)
            tr.append(m)
        mid.save(path)

def compose(length=80.0):
    s = Score()
    bar = 4 * BEAT                                   # 2.4 s
    # ---------------------------------------------------------------- 0–8 s cold open
    s.note(0.0, "tremolo", "D2", 44, 8.0)
    s.note(0.0, "cello", "D2", 40, 8.0)
    s.swell(0.0, 5.0, "tremolo", 20, 80)
    s.note(1.2, "choir", "D4", 40, 4.2); s.note(1.2, "choir", "A4", 36, 4.2)
    s.swell(1.2, 5.2, "choir", 40, 120)
    for t, v in [(2.2, 70), (3.2, 80), (4.2, 92)]:   # the flashes
        s.note(t, "timpani", "D2", v, 1.0)
        s.drum(t, 49 if t > 4 else 57, v - 20)
    s.note(5.4, "timpani", "D2", 127, 2.0); s.note(5.4, "taiko", "D2", 127, 1.0); s.drum(5.4, 49, 120)
    s.chord(5.4, "lowbrass", "Dm", 110, 2.4, 0, 3)
    # (7.8 s: a breath of silence before the story)
    # ---------------------------------------------------------------- 8–30 s the world (choir, strings, the horn theme)
    prog = ["Dm", "Bb", "F", "C", "Dm", "Gm", "Bb", "A", "Dm"]
    t = 8.0
    s.swell(8.0, 12.0, "strings", 40, 95)
    s.swell(8.0, 12.0, "choir", 40, 90)
    for ch in prog:
        s.chord(t, "strings", ch, 62, bar + 0.1, 0, 5)
        s.chord(t, "choir", ch, 58, bar + 0.1, 2, 5)
        s.note(t, "cello", CHORD[ch][0], 60, bar)
        t += bar
    # the horn theme (original): a rising call and its answer, over bars 3–8 of the world
    theme = [("D4", 1), ("E4", 0.5), ("F4", 0.5), ("A4", 2), ("G4", 1), ("F4", 0.5), ("E4", 0.5), ("C4", 2),
             ("D4", 1), ("F4", 1), ("Bb4", 1.5), ("A4", 0.5), ("G4", 1), ("E4", 1), ("A4", 2)]
    t = 8.0 + 2 * bar
    for p, beats in theme:
        s.note(t, "horn", p, 78, beats * BEAT * 0.98)
        t += beats * BEAT
    # a piano pulse, soft, for the story
    for k in range(int((30.0 - 8.0) / BEAT)):
        tt = 8.0 + k * BEAT
        ch = prog[min(len(prog) - 1, int((tt - 8.0) / bar))]
        s.note(tt, "piano", n(CHORD[ch][3]) + 12, 38 if k % 2 else 48, BEAT * 0.9)
    # ---------------------------------------------------------------- 30–55 s the rise (taiko, ostinato, brass)
    t0, t1 = 30.0, 55.0
    rise = ["Dm", "Dm", "Bb", "Bb", "F", "F", "C", "A", "Dm", "Bb", "Gm", "A"]
    osti = ["D3", "D3", "F3", "D3", "E3", "D3", "C3", "D3"]
    s.swell(t0, t1, "strings", 45, 125)
    s.swell(t0, t1, "brass", 40, 120)
    k = 0
    tt = t0
    while tt < t1 - 0.01:
        ch = rise[min(len(rise) - 1, int((tt - t0) / (bar * 0.85)))]
        root = n(CHORD[ch][0]) % 12
        base = n(osti[k % 8]) - n("D3") + root + 48
        s.note(tt, "cello", base, 80 + int(30 * (tt - t0) / (t1 - t0)), BEAT * 0.45)
        s.note(tt, "strings", base + 12, 60 + int(40 * (tt - t0) / (t1 - t0)), BEAT * 0.45)
        k += 1
        tt += BEAT / 2
    tt = t0
    i = 0
    while tt < t1 - 0.01:                                # taiko: a war-drum pattern, denser as it climbs
        dens = 0.5 + (tt - t0) / (t1 - t0)
        s.note(tt, "taiko", "C2", 60 + int(45 * (dens - 0.5)), 0.3)
        if i % 2 == 1 or dens > 1.1:
            s.note(tt + BEAT / 2, "taiko", "G2", 45 + int(45 * (dens - 0.5)), 0.25)
        if i % 4 == 3:
            s.drum(tt, 57, 90)
        tt += BEAT
        i += 1
    for j, ch in enumerate(rise):                        # brass stabs on each chord
        tt = t0 + j * bar * 0.85
        if tt < t1:
            s.chord(tt, "brass", ch, 95 + j * 2, BEAT * 0.8, 1, 4)
            s.chord(tt, "lowbrass", ch, 90 + j * 2, BEAT * 1.6, 0, 2)
            s.chord(tt, "choir", ch, 70 + j * 3, bar * 0.8, 2, 5)
    for k in range(32):                                  # the snare roll into the climax
        s.drum(53.0 + k * 2.0 / 32, 38, 60 + k * 2)
    s.note(53.0, "timpani", "A2", 90, 2.0)
    # ---------------------------------------------------------------- 55–72 s the climax
    climax = ["Dm", "Bb", "F", "C", "Dm", "Gm", "Bb", "A"]
    t = 55.0
    cbar = (72.0 - 55.0) / len(climax)                   # ~2.1 s a chord
    s.swell(55.0, 56.0, "choir", 110, 127)
    for j, ch in enumerate(climax):
        s.chord(t, "choir", ch, 110, cbar + 0.05, 1, 5)
        s.chord(t, "choir", ch, 100, cbar + 0.05, 2, 5, octave=1)      # the choir doubled an octave up
        s.chord(t, "brass", ch, 100, cbar * 0.5, 1, 4)
        s.chord(t, "strings", ch, 105, cbar + 0.05, 0, 5)
        s.chord(t, "lowbrass", ch, 115, cbar, 0, 2)
        s.note(t, "timpani", CHORD[ch][0], 120, 0.8)
        s.drum(t, 49, 110)
        tt = t
        while tt < t + cbar - 0.01:
            s.note(tt, "taiko", "C2", 122, 0.3)
            s.note(tt + BEAT / 2, "taiko", "G2", 105, 0.25)
            root = n(CHORD[ch][0]) % 12 + 48
            for q in range(4):
                s.note(tt + q * BEAT / 4, "cello", root + (0, 0, 3, 0)[q], 100, BEAT * 0.22)
            tt += BEAT
        t += cbar
    # the brass on the theme, an octave up, forte
    t = 55.0
    for p, beats in theme:
        s.note(t, "brass", n(p) + 12, 118, beats * BEAT * 0.98)
        s.note(t, "horn", p, 110, beats * BEAT * 0.98)
        t += beats * BEAT * 1.08
        if t > 71.0:
            break
    # ---------------------------------------------------------------- 72 s the hard stop, and the tail
    s.chord(72.0, "choir", "Dm", 127, 7.0, 0, 5)
    s.chord(72.0, "strings", "Dm", 120, 7.0, 0, 5)
    s.chord(72.0, "lowbrass", "Dm", 127, 3.0, 0, 3)
    s.note(72.0, "timpani", "D2", 127, 3.0)
    s.note(72.0, "taiko", "C2", 127, 1.0)
    s.drum(72.0, 49, 127); s.drum(72.0, 57, 120)
    s.swell(73.0, 79.5, "choir", 127, 20)
    s.swell(73.0, 79.5, "strings", 127, 20)
    return s

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="trailer_score.wav")
    ap.add_argument("--sf2", default="/usr/share/sounds/sf2/FluidR3_GM.sf2")
    a = ap.parse_args()
    with tempfile.TemporaryDirectory() as d:
        mid = os.path.join(d, "score.mid")
        raw = os.path.join(d, "raw.wav")
        compose().midi(mid)
        subprocess.run(["fluidsynth", "-ni", "-g", "0.9", "-R", "1", "-C", "1", "-r", "48000", "-F", raw,
                        "-o", "synth.reverb.room-size=0.92", "-o", "synth.reverb.width=1.0", "-o", "synth.reverb.level=0.7",
                        a.sf2, mid], check=True, capture_output=True)
        # a hall: a long echo tail under it, a little glue, then loudness for a trailer
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", raw, "-af",
                        "aecho=0.8:0.5:60|110|170:0.22|0.16|0.1,acompressor=threshold=-18dB:ratio=3:attack=20:release=250,"
                        "equalizer=f=80:t=q:w=1:g=3,equalizer=f=3500:t=q:w=1:g=2,loudnorm=I=-14:TP=-1.0:LRA=18,atrim=0:80",
                        "-ar", "48000", a.out], check=True)
    print("wrote", a.out)

if __name__ == "__main__":
    main()
