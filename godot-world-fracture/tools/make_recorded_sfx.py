#!/usr/bin/env python3
"""World Fracture's recorded sound effects (owner, Dec 1: "Audio in game sounds such as waterfall rain tires gun fire
explosions etc"). make_sfx.py synthesizes every cue; the ones here are built on real CC0 recordings instead, layered
with a little of the synth where a recording lacks something (the chest thump under an explosion, the tyre's squeal
over a gravel slide). The sources live outside the Godot project, in assets-src/audio/cc0/ (assets-src/audio/cc0/
SOURCES.md says where each came from and its licence), so they never ship; only the cues below do.

    explosion, explosion_2, explosion_3   a recorded blast, three takes (pitch and tail), a sub thump under it
    explosion_big                         the blast lower and longer, with debris raining after it
    car_explode                           the blast with metal coming apart
    tyre_skid  (loop)                     rubber squealing across asphalt, over a recorded slide's grit
    tyre_roll  (loop)                     tyres on the road: the hiss and rumble that grow with speed

Writes audio/sfx/<name>.wav (mono, 24 kHz, 16-bit) like make_sfx.py, whose RECORDED list keeps it from overwriting
these. Usage: python3 -I tools/make_recorded_sfx.py [name ...]
"""
import importlib.util
import os
import sys
import wave

import numpy as np
from scipy.signal import resample_poly

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(os.path.dirname(os.path.dirname(HERE)), "assets-src", "audio", "cc0")

spec = importlib.util.spec_from_file_location("make_sfx", os.path.join(HERE, "make_sfx.py"))
ms = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ms)
SR = ms.SR
rng = np.random.default_rng(11)


def load(name):
    """a source recording, mono, at the cues' rate, peak 1"""
    with wave.open(os.path.join(SRC, name)) as w:
        sr = w.getframerate()
        ch = w.getnchannels()
        width = w.getsampwidth()
        raw = w.readframes(w.getnframes())
    if width == 2:
        x = np.frombuffer(raw, np.int16).astype(np.float64) / 32768
    elif width == 3:
        b = np.frombuffer(raw, np.uint8).reshape(-1, 3)
        v = (b[:, 0].astype(np.int32) | (b[:, 1].astype(np.int32) << 8) | (b[:, 2].astype(np.int32) << 16))
        v = np.where(v & 0x800000, v - 0x1000000, v)
        x = v.astype(np.float64) / 8388608
    else:
        raise ValueError("%s: %d-byte samples" % (name, width))
    if ch > 1:
        x = x.reshape(-1, ch).mean(axis=1)
    g = np.gcd(sr, SR)
    x = resample_poly(x, SR // g, sr // g)
    return x / max(np.max(np.abs(x)), 1e-6)


def pitch(x, k):
    """play `x` at `k` times the speed (and pitch)"""
    if abs(k - 1.0) < 1e-3:
        return x
    n = int(len(x) / k)
    return np.interp(np.arange(n) * k, np.arange(len(x)), x)


def fade(x, inn=0.003, out=0.25):
    n = len(x)
    e = np.ones(n)
    a = int(inn * SR)
    b = int(out * SR)
    if a:
        e[:a] = np.linspace(0, 1, a)
    if b:
        e[-b:] *= np.linspace(1, 0, b) ** 2
    return x * e


def norm(x, peak=0.95):
    return x / max(np.max(np.abs(x)), 1e-6) * peak


def thump(d, f0=55.0, decay=0.35):
    """the chest hit under a blast: a falling sine burst"""
    tt = ms.t(d)
    f = f0 * (1.0 + 1.5 * np.exp(-tt * 18))
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-tt / decay) * np.clip(tt / 0.004, 0, 1)


def lay(*parts):
    n = max(len(p) for p, _ in parts)
    out = np.zeros(n)
    for p, g in parts:
        out[:len(p)] += p * g
    return out


# ------------------------------------------------------------------------------------------------ the cues
def explosion(k=1.0, tail=1.0):
    rec = pitch(load("fs811927-explosion.wav"), k)
    if tail > 1.0:
        # a longer roll-off: the recording's last half second stretched and low-passed into a rumble
        extra = ms.lp(pitch(rec[-int(0.8 * SR):], 0.6), 400, 2)
        rec = np.concatenate([rec, extra * np.linspace(0.6, 0, len(extra)) ** 1.5])
    x = lay((rec, 0.85), (thump(1.2, 50 / k), 0.55))
    return norm(fade(x, 0.001, 0.5))


def explosion_big():
    x = explosion(0.78, 1.6)
    debris = ms.hp(pitch(load("fs816376-destruction.wav"), 1.1), 300, 1)
    d = np.zeros(len(x) + int(0.4 * SR))
    off = int(0.35 * SR)
    d[off:off + len(debris)] += debris[: len(d) - off] * 0.35
    d[:len(x)] += x
    return norm(fade(d, 0.001, 0.8))


def car_explode():
    x = explosion(0.9, 1.3)
    metal = pitch(load("fs816376-destruction.wav"), 0.95)
    return norm(fade(lay((x, 1.0), (np.concatenate([np.zeros(int(0.12 * SR)), metal]), 0.45)), 0.001, 0.6))


def tyre_skid():
    """a squeal: a narrow band near 1.1 kHz that wavers in pitch and level, with its 2nd and 3rd harmonics, over the
    recorded slide's grit, made seamless"""
    d = 3.0
    tt = ms.t(d)
    wob = ms.lp(rng.standard_normal(len(tt)), 6, 2)
    wob = wob / max(np.max(np.abs(wob)), 1e-6)
    f = 1080 + 140 * wob + 30 * np.sin(2 * np.pi * 7.3 * tt)
    ph = 2 * np.pi * np.cumsum(f) / SR
    amp = 0.75 + 0.25 * ms.lp(rng.standard_normal(len(tt)), 14, 2) / 0.2
    amp = np.clip(amp, 0.3, 1.2)
    tone = (np.sin(ph) + 0.45 * np.sin(2 * ph + 0.3) + 0.2 * np.sin(3 * ph + 1.1)) * amp
    # the rubber's rasp: noise in the same band, rough
    rasp = ms.bp(rng.standard_normal(len(tt)), 700, 3200) * 0.6
    grit = load("fs529225-skid-gravel.wav")
    grit = np.resize(grit, len(tt))
    x = lay((np.tanh(tone * 0.9), 0.55), (rasp, 0.35), (ms.hp(grit, 200, 1), 0.3))
    return norm(ms.seamless(x), 0.8)


def tyre_roll():
    """tyres on asphalt: a low rumble with a broad hiss on top; the game raises its pitch and level with speed"""
    d = 3.0
    n = int(d * SR)
    rumble = ms.lp(rng.standard_normal(n), 120, 3) * 4.0
    hiss = ms.bp(rng.standard_normal(n), 400, 2500) * 0.5
    # the tread's patter: noise bursts at a steady rate
    tt = ms.t(d)
    patter = ms.bp(rng.standard_normal(n), 200, 900) * (0.5 + 0.5 * np.sin(2 * np.pi * 23 * tt)) * 0.35
    return norm(ms.seamless(lay((rumble, 1.0), (hiss, 0.6), (patter, 1.0))), 0.7)


CUES = {
    "explosion": lambda: explosion(1.0),
    "explosion_2": lambda: explosion(0.92, 1.2),
    "explosion_3": lambda: explosion(1.08),
    "explosion_big": explosion_big,
    "car_explode": car_explode,
    "tyre_skid": tyre_skid,
    "tyre_roll": tyre_roll,
}

if __name__ == "__main__":
    for n in sys.argv[1:] or list(CUES):
        ms.write(n, CUES[n]())
        print("recorded sfx", n)
