#!/usr/bin/env python3
"""The world's sounds (owner, Dec 29: "Sounds and audio need clean up should feel and sound like a movie. Guns sounds,
animal sounds, different car engine, sounds car tires, wind blowing leafs on the ground, kicking a can, everything in
the game needs a corresponding sound that goes with it").

    the animals   every species of wildlife.gd its own call, alarm, attack and hurt (scripts/audio/animal_voices.gd
                  says which cue is whose): dog barks and cat meows recorded; growls, roars, grunts, screams and
                  chatter from recorded creature takes re-pitched to the animal's size; birds, owls, crows, pigeons,
                  parrots, hawks, herons, howls, snake hisses and rattles, wing flaps synthesized (no CC0 recordings
                  of those reach this machine: opengameart.org is blocked here)
    loose things  can_kick / can_roll / can_land, bottle_clink, glass_break, box_thud, metal_clang, bag_rustle
    impacts       impact_concrete / _metal / _wood / _dirt / _water / _glass / _flesh (+ _2, _3), ricochet
    the wind      leaves_skitter (+ _2, _3: a gust sends leaves over the ground), leaves_wind (loop: a canopy in wind)
    the car       tyre_gravel (loop: off the asphalt), car_crash / car_bump (+ _2), glass_tinkle
    the city      dog_far (a dog somewhere in the blocks), crickets (night loop), birds_day (a daytime loop)

The sources live in assets-src/audio/cc0/ (SOURCES.md); only the cues ship. Writes audio/sfx/<name>.wav (mono 24 kHz,
16-bit, like make_sfx.py). Usage: python3 -I tools/make_world_sfx.py [name ...]
"""
import importlib.util
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("make_recorded_sfx", os.path.join(HERE, "make_recorded_sfx.py"))
rs = importlib.util.module_from_spec(spec)
spec.loader.exec_module(rs)
ms = rs.ms
SR = ms.SR
load, pitch, fade, norm, lay = rs.load, rs.pitch, rs.fade, rs.norm, rs.lay
rng = np.random.default_rng(30)


# ------------------------------------------------------------------------------------------------ helpers
def t(d):
    return np.arange(int(d * SR)) / SR


def noise(d):
    return rng.standard_normal(int(d * SR))


def seg(x, start, length):
    a = int(start * SR)
    return x[a:a + int(length * SR)]


def trim(x, th=0.02, pre=0.005):
    """drop the silence before and after"""
    idx = np.where(np.abs(x) > th)[0]
    if len(idx) == 0:
        return x
    a = max(0, idx[0] - int(pre * SR))
    return x[a:idx[-1] + int(0.02 * SR)]


def room(x, size=0.6, wet=0.25):
    """a short, dark reflection tail (outdoors: a few slapbacks off trees and walls)"""
    y = np.concatenate([x, np.zeros(int(size * SR))])
    out = y.copy()
    for d, g in [(0.031, 0.5), (0.047, 0.42), (0.071, 0.33), (0.113, 0.25), (0.167, 0.18), (0.241, 0.12)]:
        k = int(d * size / 0.6 * SR)
        out[k:] += ms.lp(y[:len(y) - k], 2400, 1) * g * wet * 2
    return out


def tone(freq, d, harm=(1.0,), vib=0.0, vib_hz=5.0):
    """a voice: `freq` (an array over time, or a number), its harmonics at the given levels, a vibrato"""
    tt = t(d)
    f = np.broadcast_to(np.asarray(freq, dtype=float), tt.shape) if np.ndim(freq) == 0 else np.asarray(freq)[:len(tt)]
    f = f * (1 + vib * np.sin(2 * np.pi * vib_hz * tt))
    ph = 2 * np.pi * np.cumsum(f) / SR
    # no overtone above 10.5 kHz (it would fold back down at 24 kHz as a false, falling whistle)
    return sum(a * np.sin((i + 1) * ph) * ((i + 1) * f < 10500) for i, a in enumerate(harm))


def glide(points, d):
    """a pitch contour through (time, Hz) points"""
    tt = t(d)
    ts, fs = zip(*points)
    return np.interp(tt, ts, fs)


def shape(d, a, r, hold=None):
    tt = t(d)
    e = np.clip(tt / max(a, 1e-4), 0, 1)
    rel_from = d - r if hold is None else hold
    e *= np.clip((d - tt) / max(r, 1e-4), 0, 1) if hold is None else np.where(tt < rel_from, 1, np.exp(-(tt - rel_from) / r))
    return e


def place(total, *parts):
    out = np.zeros(int(total * SR))
    for at, x, g in parts:
        a = int(at * SR)
        n = min(len(x), len(out) - a)
        if n > 0:
            out[a:a + n] += x[:n] * g
    return out


def fin(x, peak=0.9, drive=1.4, out=0.05):
    return ms.finish(fade(x, 0.002, out), peak=peak, drive=drive)


# ------------------------------------------------------------------------------------------------ birds (synth)
def chirp(d, f0, f1, curve=1.0):
    """one note of a small bird: a fast sweep with a sharp onset"""
    tt = t(d)
    f = f0 + (f1 - f0) * (tt / d) ** curve
    return tone(f, d, (1.0, 0.18, 0.05)) * np.sin(np.pi * np.clip(tt / d, 0, 1)) ** 0.7


def songbird(k):
    """a phrase of 3–7 notes: sweeps between 2.6 and 6.5 kHz, a trill at the end on two takes"""
    r = np.random.default_rng(100 + k)
    parts, at = [], 0.0
    for i in range(int(r.integers(3, 7))):
        d = float(r.uniform(0.04, 0.11))
        f0, f1 = float(r.uniform(2600, 5200)), float(r.uniform(3000, 6500))
        parts.append((at, chirp(d, f0, f1, float(r.uniform(0.5, 2.0))), float(r.uniform(0.6, 1.0))))
        at += d + float(r.uniform(0.02, 0.09))
    if k != 2:
        for i in range(10):
            parts.append((at, chirp(0.025, 4200 + 300 * k, 3600 + 300 * k), 0.7 - i * 0.04))
            at += 0.035
    return fin(room(place(at + 0.1, *parts), 0.4, 0.12), 0.75, 0.3)


def crow(k):
    """caw: a harsh, buzzing voice near 550 Hz falling, through a nasal formant; two or three in a row"""
    out = []
    n = [2, 3, 2][k]
    for i in range(n):
        d = 0.32 + 0.04 * k
        f = glide([(0, 620 + 30 * k), (0.06, 700), (d, 480)], d)
        buzz = tone(f, d, (1, 0.9, 0.8, 0.7, 0.6, 0.5, 0.4, 0.3, 0.25, 0.2), vib=0.03, vib_hz=38)
        x = ms.bp(buzz, 900, 3200) + 0.3 * ms.bp(noise(d), 1200, 4000) * shape(d, 0.01, 0.1)
        out.append((i * (d + 0.18), x * shape(d, 0.015, 0.12), 1.0))
    total = n * 0.55 + 0.3
    return fin(room(place(total, *out), 0.7, 0.2), 0.85, 2.0)


def owl(k):
    """hoo … hoo-hoo hooo: soft round tones near 400 Hz with breath, the last one long"""
    base = [380, 340, 420][k]
    notes = [(0, 0.28, 1.0), (0.55, 0.14, 0.8), (0.75, 0.14, 0.85), (1.0, 0.6, 1.0)] if k != 1 else [(0, 0.5, 1.0), (0.8, 0.7, 0.9)]
    parts = []
    for at, d, g in notes:
        f = glide([(0, base * 0.96), (d * 0.3, base), (d, base * 0.93)], d)
        v = tone(f, d, (1, 0.12, 0.04), vib=0.004, vib_hz=6) + 0.06 * ms.lp(noise(d), 900)
        parts.append((at, v * shape(d, 0.06, 0.12), g))
    return fin(room(place(2.0, *parts), 1.0, 0.25), 0.7, 1.1, 0.2)


def pigeon(k):
    """a coo: a low throaty tone pulsing in amplitude, a rise then a fall"""
    d = 0.9 + 0.15 * k
    f = glide([(0, 300), (0.25, 360 + 20 * k), (0.5, 330), (d, 270)], d)
    am = 0.55 + 0.45 * np.sin(2 * np.pi * 26 * t(d)) ** 2
    v = tone(f, d, (1, 0.35, 0.12)) * am * shape(d, 0.08, 0.2)
    return fin(ms.lp(v, 1400), 0.75, 1.3, 0.15)


def parrot(k):
    """a squawk: noisy, bright, the pitch jumping"""
    d = 0.35 + 0.08 * k
    f = glide([(0, 1400), (0.05, 2100 + 200 * k), (0.2, 1700), (d, 1200)], d)
    buzz = tone(f, d, (1, 0.8, 0.6, 0.45, 0.3), vib=0.05, vib_hz=55)
    x = ms.bp(buzz + 0.6 * noise(d) * 0.3, 1200, 5500) * shape(d, 0.01, 0.08)
    return fin(room(ms.lp(x, 9000, 2), 0.5, 0.12), 0.85, 1.2)


def hawk(k):
    """kee-eeeer: a high scream falling, rough"""
    d = 1.1 + 0.2 * k
    f = glide([(0, 2300), (0.08, 2900), (d * 0.6, 2500), (d, 1700)], d)
    x = tone(f, d, (1, 0.45, 0.2), vib=0.02, vib_hz=31) + 0.15 * ms.bp(noise(d), 2000, 5000)
    return fin(room(x * shape(d, 0.03, 0.3), 1.2, 0.3), 0.75, 0.6, 0.2)


def heron(k):
    """a croak: a low rasp, a few pulses"""
    d = 0.45 + 0.1 * k
    f = glide([(0, 190), (d, 150)], d)
    pulses = (np.sin(2 * np.pi * 24 * t(d)) > -0.2).astype(float)
    x = tone(f, d, tuple(0.9 ** i for i in range(14))) * ms.lp(pulses, 120)
    return fin(ms.bp(x, 150, 2500) * shape(d, 0.01, 0.1), 0.85, 2.2)


def wings(k):
    """a bird bursting into the air: wingbeats, a soft whump each, slowing"""
    parts, at = [], 0.0
    gap = 0.07 + 0.02 * k
    for i in range(7 + k):
        d = 0.06
        beat = ms.bp(noise(d), 300, 2500) * shape(d, 0.008, 0.04)
        parts.append((at, beat, 1.0 - i * 0.08))
        at += gap + i * 0.008
    return fin(place(at + 0.1, *parts), 0.7, 1.2)


# ------------------------------------------------------------------------------------------------ calls (synth)
def howl(k, coyote=False):
    """a wolf's howl: a pure, breathy voice rising, holding, sliding down; coyotes yip first and howl higher"""
    parts = []
    at = 0.0
    if coyote:
        for i in range(4 + k):
            d = 0.11
            f = glide([(0, 700 + 40 * i), (d, 1050 + 30 * i)], d)
            parts.append((at, tone(f, d, (1, 0.4, 0.15)) * shape(d, 0.01, 0.05), 0.7))
            at += 0.16 + 0.03 * (i % 2)
    d = [2.8, 2.2, 3.2][k] * (0.6 if coyote else 1.0)
    b = (560 if coyote else 360) + 20 * k
    f = glide([(0, b), (0.35, b * 1.45), (d * 0.7, b * 1.4), (d, b * 0.85)], d)
    v = tone(f, d, (1, 0.28, 0.1, 0.04), vib=0.008, vib_hz=5.5) + 0.05 * ms.bp(noise(d), 400, 2000)
    parts.append((at, v * shape(d, 0.25, 0.6, hold=d * 0.75), 1.0))
    total = at + d + 0.2
    return fin(room(place(total, *parts), 1.6, 0.45), 0.8, 1.2, 0.3)


def hiss(d, lo, hi, swell=0.25):
    x = ms.bp(noise(d), lo, hi)
    return x * shape(d, swell, 0.25)


def snake_hiss(k):
    return fin(hiss(1.0 + 0.3 * k, 2500, 9000, 0.15) * (1 + 0.15 * np.sin(2 * np.pi * 3 * t(1.0 + 0.3 * k))), 0.7, 1.2)


def rattle(k):
    d = 1.2 + 0.2 * k
    rate = 48 + 6 * k
    clicks = np.zeros(int(d * SR))
    for i in range(int(d * rate)):
        a = int((i / rate + rng.uniform(0, 0.002)) * SR)
        clicks[a:a + 30] += rng.standard_normal(min(30, len(clicks) - a)) * np.exp(-np.arange(min(30, len(clicks) - a)) / 6)
    return fin(ms.hp(clicks, 2500) * shape(d, 0.05, 0.2), 0.75, 1.5)


def gator_hiss(k):
    d = 1.2 + 0.2 * k
    x = hiss(d, 500, 4000, 0.2) + 0.4 * ms.lp(noise(d), 200) * shape(d, 0.2, 0.3)
    return fin(x, 0.8, 1.4)


def squirrel(k):
    """a chatter: a fast run of dry, high clicks"""
    d = 0.7 + 0.15 * k
    rate = 16 + 3 * k
    out = np.zeros(int(d * SR))
    for i in range(int(d * rate)):
        a = int(i / rate * SR)
        c = chirp(0.025, 5200, 3800) + 0.3 * ms.hp(noise(0.025), 3000)
        n = min(len(c), len(out) - a)
        out[a:a + n] += c[:n] * (0.7 + 0.3 * rng.random())
    return fin(out * shape(d, 0.01, 0.15), 0.7, 1.4)


def deer_snort(k):
    d = 0.3 + 0.05 * k
    x = ms.bp(noise(d), 250, 2200) * shape(d, 0.005, 0.18) * (1 + 0.5 * np.sin(2 * np.pi * 40 * t(d)))
    return fin(room(x, 0.5, 0.15), 0.85, 2.0)


def deer_bleat(k):
    d = 0.35 + 0.05 * k
    f = glide([(0, 560 + 40 * k), (d, 430)], d)
    x = ms.bp(tone(f, d, tuple(0.8 ** i for i in range(10)), vib=0.03, vib_hz=12), 500, 3500) * shape(d, 0.02, 0.1)
    return fin(room(x, 0.6, 0.2), 0.75, 1.6)


def horse_whinny(k):
    """a whinny: a high, shaking cry falling away, a snort at the end"""
    d = 1.3 + 0.2 * k
    f = glide([(0, 850), (0.15, 1300 + 60 * k), (0.6, 1150), (d, 520)], d)
    vib = 0.02 + 0.06 * (t(d) / d)
    tt = t(d)
    ff = f * (1 + vib * np.sin(2 * np.pi * 11 * tt))
    ph = 2 * np.pi * np.cumsum(ff) / SR
    v = sum(a * np.sin((i + 1) * ph) for i, a in enumerate((1, 0.7, 0.45, 0.3, 0.2, 0.1)))
    v = ms.bp(v, 500, 5000) * shape(d, 0.04, 0.3)
    sn = deer_snort(0) * 0.8
    return fin(room(place(d + 0.5, (0, v, 1.0), (d - 0.05, sn, 0.6)), 0.8, 0.25), 0.85, 1.6)


def horse_snort(k):
    d = 0.5
    x = ms.bp(noise(d), 150, 1800) * shape(d, 0.01, 0.25) * (1 + 0.8 * np.sin(2 * np.pi * (28 + 6 * k) * t(d)))
    return fin(x, 0.85, 2.0)


# ------------------------------------------------------------------------------------------------ calls (recorded)
DOG_BARKS = [("ad-dog-1.wav", 1.48, 0.75), ("ad-dog-2.wav", 0.31, 0.45), ("ad-dog-3.wav", 1.06, 0.61),
             ("ad-dog-5.wav", 0.28, 0.42), ("ad-dog-6.wav", 3.23, 0.39), ("ad-dog-6.wav", 4.04, 0.54)]


def dog_bark(k, small=False, far=False):
    src, a, d = DOG_BARKS[k + (3 if small else 0)]
    x = seg(load(src), a - 0.02, d + 0.12)
    if small:
        x = pitch(x, 1.3)
    if far:
        x = ms.lp(x, 1500, 2)
        x = room(x, 1.4, 0.6)
    return fin(x, 0.9, 1.3, 0.06)


def cat_meow(k):
    x = trim(load("bb-cat-meow-%d.wav" % (k + 1)))
    return fin(x, 0.8, 1.1, 0.08)


def from_rec(src, k=1.0, lp=0.0, hp=0.0, length=0.0, peak=0.9, drive=1.5, rm=0.0):
    x = trim(load(src))
    if length:
        x = x[:int(length * SR)]
    x = pitch(x, k)
    if lp:
        x = ms.lp(x, lp, 2)
    if hp:
        x = ms.hp(x, hp, 1)
    if rm:
        x = room(x, rm, 0.25)
    return fin(x, peak, drive, 0.08)


def growl(n, k, rm=0.4):
    return from_rec("boa-growl-%d.wav" % n, k, lp=3500, rm=rm)


def roar(srcs, k, under=None):
    a = trim(load(srcs))
    x = pitch(a, k)
    if under:
        g = pitch(trim(load(under)), 0.8)[:len(x)]
        g = fade(g, 0.01, min(0.3, len(g) / SR / 2))
        x = lay((x, 1.0), (ms.lp(g, 600, 2), 0.5))
    return fin(room(ms.lp(x, 4000, 2), 1.0, 0.3), 0.92, 1.8, 0.2)


def chatter(k):
    """a monkey's chatter: three or four quick high calls"""
    parts, at = [], 0.0
    for i in range(3 + k):
        c = pitch(trim(load("cr-cute-0%d.wav" % (1 + (i + k) % 4))), 1.55 + 0.1 * (i % 2))
        parts.append((at, c, 0.9 - 0.1 * i))
        at += len(c) / SR * 0.7
    return fin(room(place(at + 0.3, *parts), 0.6, 0.2), 0.85, 1.6)


# ------------------------------------------------------------------------------------------------ things
def can_kick(k):
    """the foot catches it (a dull tap and the can's ring) and it skitters away clattering"""
    hit = trim(load(["bb-can-flick.wav", "bb-can-tap.wav", "bb-can-flick.wav"][k]))[:int(0.25 * SR)]
    clat = trim(load("bb-can-clatter-%d.wav" % (k + 1)))
    thud = ms.lp(trim(load("ki-impactSoft_medium_000.wav")), 900)[:int(0.12 * SR)]
    return fin(place(0.15 + len(clat) / SR + 0.1, (0, hit, 1.0), (0, thud, 0.35), (0.09 + 0.03 * k, clat, 0.8)), 0.9, 1.5, 0.1)


CUES = {}
def add(name, fn, n=1):
    CUES[name] = lambda fn=fn: fn(0)
    for i in range(1, n):
        CUES["%s_%d" % (name, i + 1)] = lambda fn=fn, i=i: fn(i)


def impact(srcs, k=1.0, lp=0.0, hp=0.0, length=0.35, grit=None, ric=None):
    def f(i):
        x = trim(load(srcs[i % len(srcs)]))[:int(length * SR)]
        x = pitch(x, k * (1 + 0.05 * (i - 1)))
        if lp:
            x = ms.lp(x, lp, 2)
        if hp:
            x = ms.hp(x, hp, 1)
        parts = [(0, x, 1.0)]
        if grit:
            g = trim(load(grit[i % len(grit)]))[:int(0.25 * SR)]
            parts.append((0.005, ms.hp(g, 1500, 1), 0.45))
        if ric and i == 2:
            r = trim(load(ric))
            parts.append((0.03, r, 0.5))
        total = max(len(p[1]) for p in parts) / SR + 0.05
        return fin(place(total, *parts), 0.9, 1.6, 0.05)
    return f


# the animals
add("bird_chirp", songbird, 3)
add("crow_caw", crow, 3)
add("owl_hoot", owl, 3)
add("pigeon_coo", pigeon, 2)
add("parrot_squawk", parrot, 3)
add("hawk_cry", hawk, 2)
add("heron_croak", heron, 2)
add("wing_flap", wings, 3)
add("wolf_howl", lambda k: howl(k), 3)
add("coyote_howl", lambda k: howl(k, True), 2)
add("snake_hiss", snake_hiss, 2)
add("snake_rattle", rattle, 2)
add("gator_hiss", gator_hiss, 2)
add("squirrel_chatter", squirrel, 2)
add("deer_snort", deer_snort, 2)
add("deer_bleat", deer_bleat, 2)
add("horse_whinny", horse_whinny, 2)
add("horse_snort", horse_snort, 2)
add("dog_bark", lambda k: dog_bark(k), 3)
add("dog_bark_small", lambda k: dog_bark(k, small=True), 3)
add("dog_far", lambda k: dog_bark(k, far=True), 3)
add("dog_growl", lambda k: growl(k + 1, 1.35, 0.2), 2)
add("cat_meow", cat_meow, 3)
add("cat_hiss", lambda k: fin(hiss(0.7, 1800, 7000, 0.03) * (1 + 0.3 * np.sin(2 * np.pi * 30 * t(0.7))), 0.75, 1.8), 1)
add("big_cat_growl", lambda k: growl(k + 1, 0.95), 3)
add("big_cat_scream", lambda k: from_rec("cr-scream-0%d.wav" % (k + 1), 0.82, lp=5000, rm=1.0), 2)
add("fox_scream", lambda k: from_rec("cr-scream-0%d.wav" % (k + 1), 1.18, lp=7000, rm=0.8, peak=0.8), 2)
add("bear_roar", lambda k: roar(["cr-roar-04.wav", "cr-roar-06.wav", "cr-roar-02.wav"][k], 0.72, "boa-growl-1.wav"), 3)
add("bear_huff", lambda k: from_rec("cr-grunt-0%d.wav" % (k + 2), 0.62, lp=1800, rm=0.3), 2)
add("gator_bellow", lambda k: roar(["cr-roar-05.wav", "cr-roar-04.wav"][k], 0.5, "boa-growl-2.wav"), 2)
add("boar_grunt", lambda k: from_rec("cr-grunt-0%d.wav" % (k + 1), 0.82, lp=2500, length=0.5), 3)
add("raccoon_chitter", lambda k: from_rec("cr-cute-0%d.wav" % (k + 1), 1.4, rm=0.3, peak=0.75), 2)
add("monkey_chatter", chatter, 3)
add("monkey_screech", lambda k: from_rec("cr-scream-0%d.wav" % (k + 1), 1.35, rm=0.9, peak=0.85), 2)
add("animal_hurt", lambda k: from_rec("cr-hurt-0%d.wav" % (k + 1), 0.9, lp=6000, rm=0.3), 3)
add("rabbit_thump", lambda k: fin(ms.lp(trim(load("ki-impactSoft_medium_00%d.wav" % k)), 700, 2)[:int(0.2 * SR)], 0.8, 1.5), 2)
add("splash_small", lambda k: from_rec("splash-0%d.wav" % (k + 1), 1.1, peak=0.75), 3)

# loose things
add("can_kick", can_kick, 3)
add("can_roll", lambda k: from_rec("bb-can-roll-%d.wav" % (k + 1), 1.0, peak=0.7, length=1.6), 2)
add("can_land", lambda k: from_rec(["bb-can-drop.wav", "bb-can-tap.wav"][k], 1.0, peak=0.8), 2)
add("bottle_clink", lambda k: from_rec(["bfh-glass-hit-01.wav", "bfh-glass-hit-02.wav", "ki-impactGlass_light_000.wav"][k], 1.0, peak=0.75), 3)
add("glass_break", lambda k: from_rec("bfh-glass-breaking-0%d.wav" % (k + 1), 1.0, peak=0.9), 3)
add("box_thud", lambda k: from_rec(["ki-impactPlank_medium_000.wav", "ki-impactPlank_medium_001.wav", "bfh-wood-hit-01.wav"][k], 0.95, peak=0.85), 3)
add("metal_clang", lambda k: from_rec(["bfh-metal-hit-01.wav", "bfh-metal-hit-02.wav", "ki-impactTin_medium_000.wav"][k], 1.0, peak=0.85), 3)
add("bag_rustle", lambda k: from_rec("bb-rustle.wav", 1.0 + 0.1 * k, length=0.9, peak=0.6), 2)

# bullet impacts
add("impact_concrete", impact(["bfh-rock-hit-01.wav", "bfh-hit-01.wav", "bfh-hit-02.wav"], 1.4, hp=300, length=0.25, grit=["mud-01.wav", "mud-02.wav"], ric="wf-ric-1.wav"), 3)
add("impact_metal", impact(["bfh-metal-hit-03.wav", "bfh-metal-hit-04.wav", "ki-impactMetal_light_000.wav"], 1.2, length=0.5, ric="wf-ric-2.wav"), 3)
add("impact_wood", impact(["bfh-wood-hit-02.wav", "bfh-wood-hit-03.wav", "ki-impactWood_light_000.wav"], 1.15, length=0.3), 3)
add("impact_dirt", impact(["mud-03.wav", "mud-04.wav", "mud-05.wav"], 1.2, lp=5000, length=0.3), 3)
add("impact_water", impact(["splash-04.wav", "splash-05.wav", "splash-06.wav"], 1.4, length=0.45), 3)
add("impact_glass", impact(["bfh-glass-hit-01.wav", "bfh-glass-hit-02.wav", "ki-impactGlass_light_000.wav"], 1.2, length=0.4), 3)
add("impact_flesh", impact(["wf-flesh-1.wav", "wf-flesh-2.wav", "ki-impactSoft_medium_001.wav"], 1.0, lp=3000, length=0.25), 3)
add("ricochet", lambda k: from_rec("wf-ric-%d.wav" % (k + 1), 1.0, peak=0.75), 2)


# the wind in the leaves
def skitter(k):
    """a gust sends dry leaves over the ground: crisp grains, thinning out"""
    d = 0.9 + 0.2 * k
    out = np.zeros(int(d * SR))
    # clusters of a few crackles (a leaf tumbling, catching, tumbling), thinning as the gust passes
    for c in range(int(14 + 4 * k)):
        at = rng.uniform(0, d - 0.1) ** 1.4 / d ** 0.4
        for i in range(int(rng.integers(2, 6))):
            a = int((at + i * rng.uniform(0.012, 0.04)) * SR)
            n = int(rng.uniform(0.002, 0.008) * SR)
            g = ms.bp(rng.standard_normal(n), 1200, 7000) * np.exp(-np.arange(n) / (n / 4)) * rng.uniform(0.3, 1.0)
            m = max(0, min(n, len(out) - a))
            out[a:a + m] += g[:m]
    bed = ms.bp(noise(d), 300, 2500) * 0.03
    return fin((out + bed) * shape(d, 0.05, 0.4), 0.55, 1.1, 0.1)


def canopy():
    """a canopy in the wind, 10 s seamless: a broad rustle swelling and easing with the gusts, leaf grains on top"""
    d = 10.3
    gust = ms.lp(noise(d), 0.4, 2)
    gust = 0.5 + 0.5 * gust / np.max(np.abs(gust))
    bed = ms.bp(noise(d), 500, 6000) * (0.25 + 0.75 * gust)
    grains = np.zeros(int(d * SR))
    for i in range(1400):
        a = int(rng.uniform(0, d - 0.02) * SR)
        n = int(rng.uniform(0.003, 0.01) * SR)
        g = ms.bp(rng.standard_normal(n), 2500, 10000) * np.exp(-np.arange(n) / (n / 3))
        grains[a:a + n] += g * gust[a] * rng.uniform(0.2, 1.0)
    x = ms.lp(bed * 0.6 + grains * 0.5, 7000, 2)
    return ms.seamless(ms.finish(x, peak=0.6, drive=1.0), 300)


add("leaves_skitter", skitter, 3)
CUES["leaves_wind"] = canopy


def crickets():
    """a summer night: crickets chirping in pulses, several at different pitches, 10 s seamless"""
    d = 10.3
    x = np.zeros(int(d * SR))
    for c in range(6):
        f = rng.uniform(4200, 5600)
        rate = rng.uniform(2.2, 3.6)
        level = rng.uniform(0.2, 1.0)
        car = np.sin(2 * np.pi * f * t(d))
        pulse = (np.sin(2 * np.pi * 30 * t(d)) > 0.3) * (np.sin(2 * np.pi * rate * t(d) + rng.uniform(0, 6)) > 0.55)
        x += car * ms.lp(pulse.astype(float), 300) * level
    x += ms.lp(noise(d), 700, 2) * 0.15       # the night air under them
    return ms.seamless(ms.finish(x, peak=0.35, drive=1.0), 300)


def birds_day():
    """a daytime bed: song from several birds near and far over 12 s"""
    d = 12.3
    parts = []
    for i in range(14):
        k = int(rng.integers(0, 3))
        s = songbird(k + 3 * (i % 4))
        far = rng.random() < 0.6
        if far:
            s = ms.lp(s, 3000, 1)
        parts.append((rng.uniform(0, d - 1.2), s, 0.25 if far else 0.6))
    air = ms.lp(noise(d), 900, 2) * 0.06
    return ms.seamless(ms.finish(place(d, *parts) + air, peak=0.45, drive=0.3), 300)


CUES["crickets"] = crickets
CUES["birds_day"] = birds_day


# the car
def tyre_gravel():
    """tyres on gravel and dirt, a loop: the recorded slide's grit without the squeal, and a low rumble"""
    x = load("fs529225-skid-gravel.wav")
    g = x[int(0.3 * SR): int(3.6 * SR)]
    g = ms.hp(g, 200, 1)
    r = ms.lp(noise(len(g) / SR), 120, 2) * 0.6
    y = np.concatenate([g, g[::-1]])
    r = np.concatenate([r, r[::-1]])
    return ms.seamless(ms.finish(y + r * 0.5, peak=0.7, drive=1.2), 200)


def crash(k, big=True):
    """a car into something: the body's crunch, metal falling, glass on the bigger ones"""
    parts = [(0, pitch(trim(load(["bfh-metal-falling-01.wav", "bfh-metal-falling-02.wav"][k % 2])), 0.85 if big else 1.0), 1.0),
             (0, ms.lp(rs.thump(0.5, 60), 300), 0.8 if big else 0.4),
             (0.005, trim(load("bfh-metal-hit-0%d.wav" % (k + 1))), 0.7)]
    if big:
        parts.append((0.04, trim(load("bfh-glass-breaking-0%d.wav" % (k + 2))), 0.45))
    total = max(len(p[1]) for p in parts) / SR + 0.1
    return fin(place(total, *parts), 0.95, 1.8, 0.2)


CUES["tyre_gravel"] = tyre_gravel
add("car_crash", lambda k: crash(k), 2)
add("car_bump", lambda k: crash(k, False), 2)
add("glass_tinkle", lambda k: from_rec("bfh-glass-breaking-0%d.wav" % (k + 3), 1.2, hp=1500, peak=0.6), 2)


def shell(k):
    """a spent case hitting the ground: a bright brass ting, a second bounce, a little roll"""
    a = pitch(trim(load("ki-impactTin_medium_00%d.wav" % (k % 2))), 2.1 + 0.15 * k)[:int(0.18 * SR)]
    b = a[:int(0.08 * SR)] * 0.5
    return fin(ms.hp(place(0.4, (0, a, 1.0), (0.11 + 0.03 * k, b, 0.6), (0.2 + 0.02 * k, b[:int(0.04 * SR)], 0.3)), 1500, 1), 0.6, 1.2, 0.05)


add("shell_drop", shell, 3)

# engines: four more voices so a quad bike, a city bus, an electric hatch and a chopper don't share an engine with a
# sports car (scripts/audio/engine_bank.gd VEHICLES); built from the game's own engine loops, seamless
def game_loop(name):
    import soundfile as sf
    x, sr = sf.read(os.path.join(HERE, "..", "audio", "sfx", name + ".wav"))
    return x / max(np.max(np.abs(x)), 1e-6)


def loop2(x, seconds=2.0):
    """a seamless loop of `seconds` out of a looping source (tiled, then crossfaded)"""
    n = int(seconds * SR) + int(0.15 * SR)
    y = np.tile(x, int(np.ceil(n / len(x))) + 1)[:n]
    return ms.seamless(y, 150)


def engine_small():
    """a small four: the street engine up a fifth, thinned and buzzier"""
    x = pitch(game_loop("engine"), 1.42)
    x = ms.hp(x, 260, 1) + 0.25 * np.tanh(4 * ms.bp(x, 900, 3500))
    return ms.finish(loop2(x), peak=0.8, drive=1.6)


def engine_truck():
    """a big diesel: the diesel loop down a fourth, heavy, with the turbo's faint whistle"""
    x = pitch(game_loop("engine_diesel"), 0.74)
    x = ms.lp(x, 1800, 2)
    d = len(x) / SR
    whistle = np.sin(2 * np.pi * 2300 * t(d)) * 0.02
    return ms.finish(loop2(x + whistle[:len(x)]), peak=0.85, drive=1.3)


def engine_electric():
    """an electric drive: the motor's whine and its inverter's harmonics over a soft road hum, no combustion"""
    d = 2.0
    tt = t(d)
    f = 420.0
    x = 0.5 * np.sin(2 * np.pi * f * tt) + 0.22 * np.sin(2 * np.pi * f * 3 * tt) + 0.1 * np.sin(2 * np.pi * f * 5.02 * tt)
    x += 0.05 * np.sin(2 * np.pi * 1750 * tt) + 0.12 * ms.lp(noise(d), 300, 2)
    x *= 1 + 0.04 * np.sin(2 * np.pi * 3 * tt)
    return ms.seamless(ms.finish(np.concatenate([x, x[:int(0.15 * SR)]]), peak=0.55, drive=1.0), 150)


def engine_vtwin():
    """a big V-twin: the V8 down, lumpy — the uneven firing as a loping pulse"""
    x = pitch(game_loop("engine_v8"), 0.8)
    d = len(x) / SR
    lope = 0.6 + 0.4 * (np.sin(2 * np.pi * 9.0 * t(d)) > 0.2) * (1 + 0.5 * (np.sin(2 * np.pi * 4.5 * t(d)) > 0))
    x = ms.lp(x * ms.lp(lope, 60, 1)[:len(x)], 3000, 2)
    return ms.finish(loop2(x), peak=0.85, drive=1.6)


def engine_v12():
    """a V12: the super loop smoother and higher, a second bank a hair off for the shimmer"""
    a = game_loop("engine_super")
    x = pitch(a, 1.12)
    y = pitch(a, 1.125)[:len(x)]
    return ms.finish(loop2(0.6 * x[:len(y)] + 0.5 * y), peak=0.85, drive=1.2)


CUES["engine_small"] = engine_small
CUES["engine_truck"] = engine_truck
CUES["engine_electric"] = engine_electric
CUES["engine_vtwin"] = engine_vtwin
CUES["engine_v12"] = engine_v12


# vehicle damage (owner, Jan 1 15:20): a tyre going, a car catching fire
def tyre_pop(k):
    """a tyre bursting: a hard crack, then the air rushing out and the rubber flapping"""
    crack = ms.bp(noise(0.05), 300, 6000) * shape(0.05, 0.001, 0.04)
    thump = ms.lp(noise(0.12), 180, 2) * shape(0.12, 0.002, 0.1)
    d = 0.7 + 0.15 * k
    rush = ms.bp(noise(d), 800, 5000) * shape(d, 0.01, 0.5) * np.exp(-t(d) * 3.0)
    flap = ms.lp(noise(0.5), 400, 1) * (np.sin(2 * np.pi * 14 * t(0.5)) > 0.3) * np.exp(-t(0.5) * 5)
    return fin(room(place(d + 0.1, (0, crack, 1.0), (0, thump, 1.2), (0.03, rush, 0.5), (0.05, flap, 0.35)), 0.4, 0.2), 0.95, 2.0)


def fire_catch(k):
    """fuel catching: a soft low whoomph, the flames' roar swelling and a crackle in it"""
    d = 1.6
    whoomph = ms.lp(noise(d), 160 + 40 * k, 2) * shape(d, 0.08, 1.0) * np.exp(-t(d) * 1.2)
    roar = ms.bp(noise(d), 200, 1800) * shape(d, 0.3, 0.8) * 0.5
    crackle = np.zeros(int(d * SR))
    for i in range(60):
        a = int(rng.uniform(0.2, d - 0.02) * SR)
        n = int(rng.uniform(0.002, 0.006) * SR)
        crackle[a:a + n] += ms.hp(rng.standard_normal(n), 2000, 1) * rng.uniform(0.2, 0.8)
    return fin(room(whoomph * 1.4 + roar + crackle * 0.4, 0.8, 0.25), 0.9, 1.6, 0.3)


add("tyre_pop", tyre_pop, 3)
add("fire_catch", fire_catch, 2)


if __name__ == "__main__":
    for n in sys.argv[1:] or list(CUES):
        x = CUES[n]()
        ms.write(n, x)
        print("world sfx", n, "%.2fs" % (len(x) / SR))
