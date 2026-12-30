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
    rifle smg lmg sidearm sniper shotgun heavy (+ _2, _3)   real guns, one class per cue, three takes each
    rain, water, waterfall  (loops)       recorded rain, a river, a waterfall
    <gun>_far                             the same guns from a distance (sfx_at plays them past ~30 m)
    step, step_grass/_dirt/_sand/_snow/_water (+ _2, _3), punch, reload, land, door, engine   recorded foley
    gun_mech (+ _2, _3)                   the player's own gun cycling, laid under each shot (audio.gd gun layers)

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


def shot(src, length, k=1.0, thump_db=0.0, tail_lp=0.0):
    """one recorded gunshot, trimmed to `length` seconds with its room tail faded, at `k` x speed; `thump_db` > 0 lays a
    sub hit under it (machine guns, heavy rifles: the recordings are from a few metres off, a player's own gun is felt)"""
    x = pitch(load(src), k)
    x = x[: int(length * SR)]
    if tail_lp:
        # the tail darkens as it rings out: a low-passed copy crossfaded in after the crack
        dark = ms.lp(x, tail_lp, 2)
        m = np.clip((np.arange(len(x)) / SR - 0.06) / 0.2, 0, 1)
        x = x * (1 - m) + dark * m
    if thump_db > 0:
        x = lay((x, 1.0), (thump(min(length, 0.5), 60 / k, 0.09), 10 ** (thump_db / 20) * 0.5))
    # the same soft saturation the synth guns get (make_sfx.finish): a recording's crack is all peak and little body,
    # and played raw it sat 5-8 dB under the synth set
    return ms.finish(fade(x, 0.001, length * 0.45), peak=0.92, drive=2.4)


def loop_from(src, seconds=12.0, hp_hz=0.0, lp_hz=0.0, peak=0.8):
    """a seamless loop out of a recorded bed"""
    x = load(src)[: int(seconds * SR)]
    if hp_hz:
        x = ms.hp(x, hp_hz, 1)
    if lp_hz:
        x = ms.lp(x, lp_hz, 2)
    return norm(ms.seamless(x), peak)


## the guns: real recordings from The Free Firearm Sound Library (CC0), one weapon class per cue, three takes each
GUNS = {
    "rifle": [("ffsl-ak47-1.wav", 0.75, 1.0, 2), ("ffsl-ar15-1.wav", 0.75, 1.0, 2), ("ffsl-sks-1.wav", 0.75, 1.0, 2)],
    "smg": [("ffsl-ppsh-1.wav", 0.45, 1.0, 0), ("ffsl-m45-1.wav", 0.45, 1.0, 0), ("ffsl-ppsh-2.wav", 0.45, 1.03, 0)],
    "lmg": [("ffsl-ak47-2.wav", 0.7, 0.9, 5), ("ffsl-ar15-2.wav", 0.7, 0.9, 5), ("ffsl-sks-2.wav", 0.7, 0.88, 5)],
    "sidearm": [("ffsl-1911-1.wav", 0.6, 1.0, 0), ("ffsl-ppq-1.wav", 0.6, 1.0, 0), ("ffsl-bersa-1.wav", 0.6, 1.0, 0)],
    "sniper": [("ffsl-mosin-1.wav", 1.6, 1.0, 3), ("ffsl-tikka-1.wav", 1.6, 1.0, 3), ("ffsl-1917-1.wav", 1.6, 1.0, 3)],
    "shotgun": [("ffsl-nova-1.wav", 1.2, 1.0, 4), ("ffsl-model12-1.wav", 1.2, 1.0, 4), ("ffsl-cd-1.wav", 1.2, 1.0, 4)],
    "heavy": [("ffsl-savage-1.wav", 1.5, 0.78, 8), ("ffsl-mosin-2.wav", 1.5, 0.8, 8), ("ffsl-1917-2.wav", 1.5, 0.8, 8)],
}

CUES = {
    "explosion": lambda: explosion(1.0),
    "explosion_2": lambda: explosion(0.92, 1.2),
    "explosion_3": lambda: explosion(1.08),
    "explosion_big": explosion_big,
    "car_explode": car_explode,
    "tyre_skid": tyre_skid,
    "tyre_roll": tyre_roll,
    # rain on the city (Rain (loopable), CC0): two beds, the heavier one by default
    "rain": lambda: ms.seamless(ms.finish(load("oga-rain-loopable-3.wav")[: int(12.15 * SR)], peak=0.85, drive=1.5)),
    # flowing water: the Vistula (CC0) for rivers, boats and the sea's edge
    "water": lambda: loop_from("oga-vistula-river.wav", 12.0, hp_hz=60, peak=0.45),
    # the player's own gun cycling (bolt / slide clack), three takes, laid under each shot at close range
    "gun_mech": lambda: mech_cue("rd-metal-close.wav", 1.25),
    "gun_mech_2": lambda: mech_cue("bb-click-2.wav", 1.0),
    "gun_mech_3": lambda: mech_cue("rd-metal-close.wav", 1.45),
    # a waterfall's roar (kurt, "Stream & Waterfall", CC-BY 3.0: credited in audio/sfx/LICENSE-waterfall.md)
    "waterfall": lambda: loop_from("oga-kurt-waterfall1.wav", 12.0, hp_hz=40),
}


# ------------------------------------------------------------------------------------------------ everyday foley
def step_from(src, k=1.0, lp_hz=0.0, hp_hz=0.0, length=0.22, grit=None):
    """one footstep: a recorded step trimmed to `length`, optionally re-pitched / filtered into another ground"""
    x = pitch(load(src), k)[: int(length * SR)]
    if lp_hz:
        x = ms.lp(x, lp_hz, 2)
    if hp_hz:
        x = ms.hp(x, hp_hz, 1)
    if grit is not None:
        g = pitch(load(grit), 1.15)[: len(x)]
        x = lay((x, 1.0), (ms.hp(g, 1500, 1), 0.3))
    # a touch of the synth set's saturation: the raw steps sat 4-5 dB under the old ones
    return ms.finish(fade(x, 0.001, length * 0.4), peak=0.88, drive=1.9)


def at(x, sec):
    return np.concatenate([np.zeros(int(sec * SR)), x])


def reload_cue():
    """a magazine change: the mag drops out, the new one seats with a clack, the charging handle snaps forward"""
    out_ = load("rd-metal-open.wav")[: int(0.22 * SR)]
    seat = load("rd-metal-close.wav")[: int(0.2 * SR)]
    snap = pitch(load("bb-spring-blade-1.wav"), 1.15)[: int(0.22 * SR)]
    x = lay((fade(out_, 0.001, 0.08), 0.55), (at(fade(seat, 0.001, 0.08), 0.3), 0.9), (at(fade(snap, 0.001, 0.1), 0.55), 0.8))
    return norm(fade(x, 0.001, 0.1), 0.9)


def mech_cue(src, k=1.0, start=0.0):
    """the action cycling on the player's own gun (Dec 3, "sound audio ... better then call of duty"): a short, bright
    metal clack laid under the shot by audio.gd at close range — the bolt, not the bang"""
    x = pitch(load(src), k)
    a = int(start * SR)
    x = x[a: a + int(0.09 * SR)]
    x = ms.hp(x, 900, 2)
    return norm(fade(x, 0.001, 0.05), 0.85)


def land_cue():
    """landing from a jump or a fall: a body's soft thud and both feet on concrete"""
    x = lay((load("kenney-soft-heavy-0.wav")[: int(0.3 * SR)], 0.9), (load("kenney-footstep-concrete-3.wav"), 0.6),
            (at(load("kenney-footstep-concrete-1.wav"), 0.03), 0.45))
    return norm(fade(x, 0.001, 0.08), 0.9)


def engine_cue():
    """a car engine under load (GiocoSound's low-revs take, CC0): the game pitches it up with the revs"""
    return norm(ms.seamless(load("fs401556-engine-low.wav")[: int(1.95 * SR)]), 0.8)


STEPS = {
    "step": [("kenney-footstep-concrete-%d.wav" % i, {}) for i in range(3)],
    "step_grass": [("kenney-footstep-grass-%d.wav" % i, {}) for i in range(3)],
    "step_snow": [("kenney-footstep-snow-%d.wav" % i, {}) for i in range(3)],
    # dirt: grass steps, lower and duller, with a little concrete grit; sand: snow's crunch, higher and thinner
    "step_dirt": [("kenney-footstep-grass-%d.wav" % i, {"k": 0.86, "lp_hz": 2600, "grit": "kenney-footstep-concrete-3.wav"}) for i in range(3)],
    "step_sand": [("kenney-footstep-snow-%d.wav" % (i + 1), {"k": 1.12, "hp_hz": 250}) for i in range(3)],
    "step_water": [("rd-footstep-wet-%d.wav" % (i + 1), {"length": 0.3}) for i in range(3)],
}

## distant gunfire: the library's mid-distance takes, for shots heard from past FAR in audio.gd's sfx_at
FAR = {
    "rifle_far": ("ffsl-ak47-mid-1.wav", 1.0), "lmg_far": ("ffsl-ak47-mid-1.wav", 0.9),
    "smg_far": ("ffsl-ppsh-mid-1.wav", 1.0), "sidearm_far": ("ffsl-1911-mid-1.wav", 1.0),
    "sniper_far": ("ffsl-mosin-mid-1.wav", 1.0), "heavy_far": ("ffsl-mosin-mid-1.wav", 0.8),
    "shotgun_far": ("ffsl-nova-mid-1.wav", 1.0),
}

for _g, _takes in GUNS.items():
    for _i, (_src, _len, _k, _th) in enumerate(_takes):
        CUES[_g if _i == 0 else "%s_%d" % (_g, _i + 1)] = (lambda a=_src, b=_len, c=_k, d=_th: shot(a, b, c, d, 2600 if b > 1.0 else 0.0))
for _s, _takes in STEPS.items():
    for _i, (_src, _kw) in enumerate(_takes):
        CUES[_s if _i == 0 else "%s_%d" % (_s, _i + 1)] = (lambda a=_src, kw=_kw: step_from(a, **kw))
for _f, (_src, _k) in FAR.items():
    # a distant shot is mostly its rolling report: the crack is gone, the tail is the point
    CUES[_f] = (lambda a=_src, k=_k: ms.finish(fade(ms.lp(pitch(load(a), k)[: int(1.8 * SR)], 3500, 2), 0.002, 0.9), peak=0.9, drive=1.6))
CUES["punch"] = lambda: ms.finish(fade(lay((load("kenney-punch-medium-0.wav"), 0.9), (load("kenney-punch-heavy-1.wav"), 0.5)), 0.001, 0.08), peak=0.92, drive=2.6)
CUES["reload"] = reload_cue
CUES["land"] = land_cue
CUES["door"] = lambda: ms.finish(fade(load("rd-door-1.wav"), 0.001, 0.1), peak=0.9, drive=1.8)
CUES["engine"] = engine_cue
# ladders (owner, Dec 29): a boot on a steel rung (three takes), the hands taking hold, the rails hissing under a slide
for _i in range(3):
    CUES["ladder_step" if _i == 0 else "ladder_step_%d" % (_i + 1)] = (lambda i=_i: ms.finish(fade(ms.lp(pitch(load("rd-metal-hit-%d.wav" % (i + 1)), 0.82 + 0.07 * i)[: int(0.32 * SR)], 4200, 2), 0.001, 0.14) * 0.8, peak=0.8, drive=1.4))
CUES["ladder_grab"] = lambda: ms.finish(fade(ms.lp(load("rd-metal-close.wav")[: int(0.35 * SR)], 5000, 2), 0.001, 0.12), peak=0.85, drive=1.5)


def ladder_slide():
    """hands and boots sliding down steel rails: a bright friction hiss over the rails' ring and a low rumble, 0.5 s"""
    d = 0.5
    n = int(d * SR)
    t = np.arange(n) / SR
    hiss = ms.bp(ms.noise(d), 1800, 6200) * (0.75 + 0.25 * np.sin(2 * np.pi * 9 * t))
    ring = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((1240, 0.10), (2310, 0.06), (3480, 0.04)))
    rumble = ms.lp(ms.noise(d), 260, 2) * 0.8
    x = hiss + ring + rumble
    return ms.finish(fade(x, 0.02, 0.12), peak=0.75, drive=1.3)


CUES["ladder_slide"] = ladder_slide

if __name__ == "__main__":
    for n in sys.argv[1:] or list(CUES):
        ms.write(n, CUES[n]())
        print("recorded sfx", n)
