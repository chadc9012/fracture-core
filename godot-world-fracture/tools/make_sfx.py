#!/usr/bin/env python3
"""World Fracture's sound effects, rebuilt (owner's phone test, Nov 9: "audio sucks").

The first set were single synthesized tones: the guns rang like a "pew", the engine was a bare sawtooth buzz and the
explosion a ringing note. These are layered the way recorded effects are: a gunshot is a supersonic crack, the powder's
body, a low thump in the chest and the street's slapback echo; an explosion is a crack over a long low rumble; the engine
is a firing pulse with its harmonics, intake noise and a little wander, looped seamlessly.

Writes audio/sfx/<name>.wav (mono, 24 kHz, 16-bit) for every sound in SOUNDS; the .import files stay as they are.
Usage: python3 tools/make_sfx.py [name ...]
"""
import os, sys, wave
import numpy as np

SR = 24000
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio", "sfx")
rng = np.random.default_rng(7)


def t(d):
    return np.arange(int(d * SR)) / SR


def noise(d):
    return rng.standard_normal(int(d * SR))


def onepole_lp(x, fc):
    from scipy.signal import lfilter
    a = np.exp(-2 * np.pi * fc / SR)
    return lfilter([1 - a], [1, -a], x)


def lp(x, fc, order=2):
    for _ in range(order):
        x = onepole_lp(x, fc)
    return x


def hp(x, fc, order=1):
    return x - lp(x, fc, order)


def bp(x, lo, hi):
    return lp(hp(x, lo, 2), hi, 2)


def env(d, attack, decay, curve=1.0):
    tt = t(d)
    a = np.clip(tt / max(attack, 1e-4), 0, 1)
    return a * np.exp(-tt / decay) ** curve


def pad(x, d):
    n = int(d * SR)
    return np.pad(x, (0, max(0, n - len(x))))[:n]


def mix(d, *parts):
    out = np.zeros(int(d * SR))
    for start, x, g in parts:
        s = int(start * SR)
        e = min(len(out), s + len(x))
        out[s:e] += x[: e - s] * g
    return out


def sweep(d, f0, f1, decay):
    tt = t(d)
    f = f1 + (f0 - f1) * np.exp(-tt / (d * 0.25))
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-tt / decay)


def echo(x, delays, gains, damp=2500):
    y = x.copy()
    for dl, g in zip(delays, gains):
        s = int(dl * SR)
        if s < len(y):
            y[s:] += lp(x, damp)[: len(y) - s] * g
    return y


def finish(x, peak=0.89, drive=1.6):
    x = x / (np.max(np.abs(x)) + 1e-9)
    x = np.tanh(x * drive) / np.tanh(drive)
    fade = min(len(x), int(0.01 * SR))
    x[-fade:] *= np.linspace(1, 0, fade)
    return x * peak


def gun(d, crack=1.0, body=1.0, body_decay=0.045, thump=1.0, thump_f=(140, 48), thump_decay=0.09, tail=0.5,
        tail_decay=0.25, bright=6000, slap=(0.09, 0.19), mech=0.35, sub=0.8):
    # Nov 11 (owner: "should feel like call of duty fort nite"): a harder transient, a sub kick you feel, the action's
    # metal clack right after the shot, and a wider street tail (two slapbacks and a long low decay off the towers)
    c = hp(noise(0.012), 2500) * env(0.012, 0.0003, 0.0025)
    c2 = hp(noise(0.004), 5000) * env(0.004, 0.0001, 0.0008)
    b = bp(noise(d), 180, bright) * env(d, 0.0008, body_decay)
    th = sweep(d, thump_f[0], thump_f[1], thump_decay)
    sb = sweep(d, 70, 38, thump_decay * 0.8)
    tl = lp(noise(d), 1800) * env(d, 0.01, tail_decay) * 0.6
    mk = (bp(noise(0.05), 2200, 6500) * env(0.05, 0.0002, 0.006) + np.sin(2 * np.pi * 3100 * t(0.05)) * env(0.05, 0.0002, 0.01) * 0.4)
    x = mix(d, (0, c, crack), (0, c2, crack * 0.6), (0, b, body), (0, th, thump), (0, sb, sub), (0.004, tl, tail), (0.045, mk, mech))
    return echo(x, slap, [0.32, 0.16], 2200) + lp(noise(d), 500) * env(d, 0.06, tail_decay * 1.4) * 0.12 * tail


def metal(f, d=0.5, dec=0.12):
    # a struck steel part: inharmonic partials over a noise strike
    tt = t(d)
    x = sum(np.sin(2 * np.pi * f * k * tt + k) * g for k, g in [(1, 1.0), (2.76, 0.5), (5.4, 0.3), (8.9, 0.15)])
    return x * env(d, 0.0003, dec) + bp(noise(d), f, f * 4) * env(d, 0.0002, 0.006)


def tank_cannon(d=3.2):
    crack = hp(noise(0.03), 1200) * env(0.03, 0.0002, 0.005)
    boom = sweep(d, 75, 24, 0.5)
    chest = sweep(d, 140, 45, 0.12)
    rumble = lp(noise(d), 220, 3) * env(d, 0.01, 0.9)
    blast = bp(noise(d), 120, 2500) * env(d, 0.001, 0.12)
    ring = metal(310, d, 0.35) * 0.25
    x = mix(d, (0, crack, 1.2), (0, boom, 1.8), (0, chest, 1.2), (0, rumble, 2.4), (0, blast, 1.4), (0.01, ring, 1.0))
    return echo(x, (0.32, 0.71, 1.2), (0.32, 0.18, 0.09), 700)


def tank_reload(d=1.0):
    return mix(d, (0.0, metal(520, 0.4, 0.05), 0.6), (0.18, metal(380, 0.5, 0.08), 0.8), (0.55, metal(240, 0.45, 0.06), 1.0),
               (0.55, sweep(0.3, 140, 60, 0.05), 1.0), (0.62, bp(noise(0.2), 1500, 6000) * env(0.2, 0.0005, 0.01), 0.5))


def missile_launch(d=1.6):
    tt = t(d)
    pop = sweep(d, 160, 50, 0.06)
    hiss = bp(noise(d), 900, 8000) * env(d, 0.02, 0.6)
    # the motor's roar rising in pitch as it leaves
    f = 300 + 900 * (tt / d) ** 1.5
    body = bp(noise(d), 200, 1600) * env(d, 0.04, 0.7)
    tone = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(d, 0.05, 0.5) * 0.15
    return mix(d, (0, pop, 1.2), (0, hiss, 1.0), (0, body, 1.1), (0, tone, 1.0))


def car_explode(d=2.4):
    x = explosion(d) * 1.0
    glass = sum(np.sin(2 * np.pi * rng.uniform(3500, 7000) * t(0.3)) * env(0.3, 0.0002, 0.04) for _ in range(6))
    parts = [(0, x, 1.0)]
    for i in range(10):
        parts.append((0.12 + rng.uniform(0, 1.2), metal(rng.uniform(250, 900), 0.4, 0.05), 0.25))
    parts.append((0.08, glass, 0.4))
    return mix(d, *parts)


def hitmarker(d=0.07):
    # the crosshair's tick: a short bright click with a little body
    return np.sin(2 * np.pi * 2900 * t(d)) * env(d, 0.0003, 0.012) + hp(noise(d), 4000) * env(d, 0.0002, 0.004) * 0.6


def hitmarker_head(d=0.35):
    tt = t(d)
    ding = np.sin(2 * np.pi * 2350 * tt) + 0.6 * np.sin(2 * np.pi * 3525 * tt) + 0.25 * np.sin(2 * np.pi * 4700 * tt)
    return ding * env(d, 0.0005, 0.08) + hitmarker(d) * 0.7


def kill_confirm(d=0.5):
    thunk = sweep(d, 200, 70, 0.05)
    chime = sum(np.sin(2 * np.pi * f * t(d)) * g for f, g in [(1320, 1.0), (1980, 0.5)]) * env(d, 0.01, 0.12)
    chime2 = np.sin(2 * np.pi * 2640 * t(d)) * env(d, 0.01, 0.1)
    return mix(d, (0, thunk, 1.0), (0, chime, 0.5), (0.07, chime2, 0.45))


def zap(d, f0, f1, buzz=0.4):
    tt = t(d)
    f = f1 + (f0 - f1) * np.exp(-tt / (d * 0.3))
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sign(np.sin(ph)) * 0.35 + np.sin(ph * 2.01) * 0.4
    tone = lp(tone, 5000) * env(d, 0.002, d * 0.35)
    return tone + bp(noise(d), 800, 7000) * env(d, 0.001, 0.03) * buzz


def engine_loop(d=2.0, rpm_hz=46.0):
    # a whole number of firing cycles so the loop has no seam; harmonics with a slow wander, a growl, intake hiss
    cycles = round(d * rpm_hz)
    f = cycles / d
    tt = t(d)
    wob = 1 + 0.012 * np.sin(2 * np.pi * (1 / d) * tt) + 0.006 * np.sin(2 * np.pi * (3 / d) * tt)
    ph = 2 * np.pi * f * np.cumsum(wob) / SR
    ph *= (2 * np.pi * cycles) / ph[-1] if ph[-1] else 1
    x = np.zeros_like(tt)
    for k, g in [(0.5, 0.55), (1, 1.0), (1.5, 0.35), (2, 0.6), (3, 0.35), (4, 0.22), (6, 0.12)]:
        x += g * np.sin(ph * k + k)
    pulse = 0.5 + 0.5 * np.sin(ph) ** 8          # each firing a little punch
    x *= 0.65 + 0.35 * pulse
    hiss = bp(np.tile(noise(d / 4), 4)[: len(tt)], 300, 2400) * 0.18
    x = lp(x, 1600, 2) + hiss
    return x


def step(d=0.16):
    thud = sweep(d, 160, 70, 0.025)
    grit = bp(noise(d), 600, 4500) * env(d, 0.0005, 0.012)
    scuff = bp(noise(d), 1500, 6000) * env(d, 0.02, 0.03) * 0.25
    return mix(d, (0, thud, 1.0), (0, grit, 0.55), (0.01, scuff, 1.0))


def step_on(kind, d=0.2):
    """a footstep on a surface: the heel's thud and the surface's own texture (owner, Nov 22: "walking running")"""
    if kind == "grass":    # soft thud, a swish of blades
        thud = sweep(d, 120, 60, 0.03) * 0.7
        tex = bp(noise(d), 1200, 6500) * env(d, 0.008, 0.05) * 0.55
        return mix(d, (0, thud, 1.0), (0, tex, 1.0))
    if kind == "dirt":     # duller heel, a crunch of grit
        thud = sweep(d, 130, 55, 0.03)
        tex = bp(noise(d), 500, 3000) * env(d, 0.002, 0.035) * (0.5 + 0.5 * (rng.random(int(d * SR)) > 0.7))
        return mix(d, (0, thud, 1.0), (0, tex, 0.7))
    if kind == "sand":     # a sliding hiss, almost no heel
        thud = sweep(d, 110, 50, 0.02) * 0.4
        tex = bp(noise(d), 800, 5000) * env(d, 0.02, 0.07) * 0.6
        return mix(d, (0, thud, 1.0), (0.005, tex, 1.0))
    if kind == "snow":     # the squeak and crunch of packed snow
        tex = bp(noise(d), 1500, 7000) * env(d, 0.01, 0.06) * (0.4 + 0.6 * (rng.random(int(d * SR)) > 0.55))
        squeak = np.sin(2 * np.pi * (900 + 400 * t(d) / d) * t(d)) * env(d, 0.02, 0.04) * 0.08
        return mix(d, (0, sweep(d, 100, 55, 0.02) * 0.5, 1.0), (0, tex, 0.9), (0.01, squeak, 1.0))
    if kind == "water":    # a splash: a low plop and the spray
        plop = sweep(d, 260, 90, 0.04) * 0.6
        spray = bp(noise(d), 1800, 8000) * env(d, 0.004, 0.09) * 0.7
        return mix(d, (0, plop, 1.0), (0.01, spray, 1.0))
    return step(d)


def seamless(x, ms=150):
    """a loop's end crossfaded into its start (equal power) so it wraps without a click"""
    f = int(ms / 1000 * SR)
    x = x.copy()
    x[:f] = x[:f] * np.sin(np.linspace(0, np.pi / 2, f)) + x[-f:] * np.cos(np.linspace(0, np.pi / 2, f))
    return x[:-f]


def hit(d=0.18, ping=0.0):
    thw = bp(noise(d), 400, 3500) * env(d, 0.0005, 0.02)
    punch = sweep(d, 220, 90, 0.035)
    x = mix(d, (0, thw, 1.0), (0, punch, 0.8))
    if ping:
        x += np.sin(2 * np.pi * 2400 * t(d)) * env(d, 0.001, 0.06) * ping
    return x


def explosion(d=1.8):
    crack = hp(noise(0.03), 1500) * env(0.03, 0.0005, 0.006)
    boom = sweep(d, 90, 32, 0.35)
    rumble = lp(noise(d), 260, 3) * env(d, 0.004, 0.5)
    debris = bp(noise(d), 1500, 6000) * env(d, 0.05, 0.25) * (0.4 + 0.6 * (rng.random(int(d * SR)) > 0.985))
    x = mix(d, (0, crack, 1.0), (0, boom, 1.4), (0, rumble, 2.2), (0.06, debris, 0.35))
    return echo(x, (0.21, 0.43), (0.25, 0.12), 900)


def reload(d=0.65):
    def clack(f, dec=0.012):
        return bp(noise(0.08), f * 0.6, f * 1.8) * env(0.08, 0.0003, dec) + np.sin(2 * np.pi * f * t(0.08)) * env(0.08, 0.0003, 0.02) * 0.3
    return mix(d, (0.0, clack(2600), 1.0), (0.24, clack(1500, 0.02), 0.7), (0.48, clack(3200), 1.0), (0.5, clack(1900), 0.6))


def dry(d=0.12):
    return bp(noise(d), 2000, 7000) * env(d, 0.0003, 0.008)


def land(d=0.25):
    return mix(d, (0, sweep(d, 120, 50, 0.05), 1.0), (0, bp(noise(d), 400, 3000) * env(d, 0.001, 0.03), 0.6))


def tennis_hit(d=0.16):
    """a racket on a tennis ball (Dec 6, tennis_view.gd): the strings' hollow "pock" — a short tuned knock near 1.1 kHz
    with a felt-soft click and a little body from the frame — not a gunshot's crack"""
    tt = t(d)
    knock = np.sin(2 * np.pi * 1080 * tt + 2.2 * np.sin(2 * np.pi * 540 * tt)) * np.exp(-tt / 0.018)
    body = np.sin(2 * np.pi * 330 * tt) * np.exp(-tt / 0.03) * 0.45
    click = bp(noise(d), 2500, 7000) * env(d, 0.0005, 0.004) * 0.6
    return finish(lp(knock + body + click, 6000, 1), peak=0.8, drive=1.2)


def tennis_bounce(d=0.12):
    """the ball off a hard court: a duller, lower pock with the court's slap under it"""
    tt = t(d)
    knock = np.sin(2 * np.pi * 620 * tt) * np.exp(-tt / 0.014)
    slap = lp(noise(d), 1800, 2) * env(d, 0.0005, 0.012) * 0.9
    return finish(knock * 0.7 + slap, peak=0.6, drive=1.1)


def trophy(d=1.1):
    """a trophy popping (Dec 25, trophy_popup.gd): a soft bright two-note chime over a short shimmer, like a console's"""
    tt = t(d)
    def bell(f, start, decay):
        on = (tt >= start).astype(float)
        u = np.maximum(tt - start, 0)
        return on * (np.sin(2 * np.pi * f * u) + 0.4 * np.sin(2 * np.pi * f * 2.76 * u) * np.exp(-u / (decay * 0.4))) * np.exp(-u / decay)
    tone = bell(1046.5, 0.0, 0.35) * 0.6 + bell(1568.0, 0.11, 0.55) * 0.7
    shimmer = bp(noise(d), 6000, 12000) * env(d, 0.05, 0.4) * 0.08
    return finish(tone + shimmer, peak=0.6)


def gym_rack(d=0.35):
    """the bar locking out and settling (Dec 25, workout_view.gd): a dull steel clank with a short ring"""
    tt = t(d)
    ring = (np.sin(2 * np.pi * 410 * tt) + 0.6 * np.sin(2 * np.pi * 1130 * tt)) * np.exp(-tt / 0.09)
    knock = lp(noise(d), 900, 2) * env(d, 0.001, 0.03)
    return finish(ring * 0.5 + knock, peak=0.7)


def gym_bag(d=0.25):
    """a glove into a heavy bag: a deep padded thud, the leather's slap and the chain's jingle"""
    tt = t(d)
    thud = np.sin(2 * np.pi * 75 * tt + 2.0 * np.exp(-tt / 0.02)) * np.exp(-tt / 0.05)
    slap = bp(noise(d), 700, 3500) * env(d, 0.0008, 0.015) * 0.8
    jingle = bp(noise(d), 4000, 9000) * env(d, 0.02, 0.1) * 0.12
    return finish(thud + slap + jingle, peak=0.85, drive=1.2)


def volley_hit(d=0.2):
    """forearms or a palm on a beach volleyball (Dec 6, volley_view.gd): a low hollow leather "thup" — a pumped ball's
    resonance near 260 Hz, the skin's slap on top; a spike gets it louder in the view"""
    tt = t(d)
    shell = np.sin(2 * np.pi * 255 * tt + 1.4 * np.sin(2 * np.pi * 128 * tt)) * np.exp(-tt / 0.035)
    slap = bp(noise(d), 900, 4200) * env(d, 0.0008, 0.012) * 0.9
    return finish(lp(shell + slap, 5000, 1), peak=0.8, drive=1.3)


def volley_sand(d=0.3):
    """the ball into the sand: a soft dull thump and the grains thrown up, no bounce"""
    tt = t(d)
    thump = np.sin(2 * np.pi * 110 * tt) * np.exp(-tt / 0.03)
    grains = bp(noise(d), 1500, 7000) * env(d, 0.004, 0.12) * 0.35
    return finish(thump + lp(noise(d), 600, 2) * env(d, 0.001, 0.04) * 0.7 + grains, peak=0.65)


SOUNDS = {
    "trophy": trophy,
    "gym_rack": gym_rack,
    "gym_bag": gym_bag,
    "volley_hit": volley_hit,
    "volley_sand": volley_sand,
    "tennis_hit": tennis_hit,
    "tennis_bounce": tennis_bounce,
    "rifle": lambda: finish(gun(0.55)),
    "smg": lambda: finish(gun(0.4, crack=0.9, body=0.9, body_decay=0.03, thump=0.7, thump_f=(170, 60), tail=0.35, tail_decay=0.16)),
    "lmg": lambda: finish(gun(0.6, body=1.1, body_decay=0.05, thump=1.2, thump_f=(130, 45), tail=0.55)),
    "sidearm": lambda: finish(gun(0.5, crack=1.2, body=0.9, body_decay=0.035, thump=0.9, thump_f=(180, 70), tail=0.45, bright=7000)),
    "sniper": lambda: finish(gun(1.2, crack=1.4, body=1.2, body_decay=0.07, thump=1.6, thump_f=(110, 38), thump_decay=0.16, tail=0.9, tail_decay=0.45, slap=(0.14, 0.31))),
    "shotgun": lambda: finish(gun(0.9, crack=0.8, body=1.5, body_decay=0.09, thump=1.5, thump_f=(120, 40), thump_decay=0.14, tail=0.8, tail_decay=0.35, bright=4500)),
    "heavy": lambda: finish(gun(1.1, crack=1.0, body=1.4, body_decay=0.1, thump=2.0, thump_f=(90, 30), thump_decay=0.2, tail=1.0, tail_decay=0.5, bright=3500)),
    "launcher": lambda: finish(mix(1.0, (0, bp(noise(1.0), 300, 3000) * env(1.0, 0.02, 0.25), 0.8), (0, gun(1.0, crack=0.5, body=0.8, thump=1.2, thump_f=(100, 40), tail=0.6), 1.0))),
    "fusion": lambda: finish(mix(0.5, (0, zap(0.5, 1800, 300), 1.0), (0, gun(0.5, crack=0.4, body=0.5, thump=0.8, tail=0.4), 0.6)), drive=1.3),
    "explosion": lambda: finish(explosion(), drive=2.0),
    "step": lambda: finish(step(), peak=0.7, drive=1.2),
    "land": lambda: finish(land(), peak=0.75),
    # the grapple: a cable whip and a rising reel
    "grapple": lambda: finish(mix(0.6, (0, bp(noise(0.12), 1500, 7000) * env(0.12, 0.002, 0.05), 0.9), (0.05, sweep(0.5, 180, 720, 0.4) * 0.6, 0.7)), peak=0.8),
    "hit": lambda: finish(hit(), peak=0.8),
    # close combat (Nov 22): a swing's whoosh, the heavy's longer one, a fist / blade landing, the guard taking a blow, the parry's ring
    "swing": lambda: finish(bp(noise(0.22), 500, 4200) * env(0.22, 0.06, 0.08) * 0.9, peak=0.6),
    "swing_heavy": lambda: finish(mix(0.4, (0, bp(noise(0.4), 250, 2200) * env(0.4, 0.14, 0.12), 1.0), (0.1, lp(noise(0.3), 300) * env(0.3, 0.05, 0.1), 0.6)), peak=0.7),
    "punch": lambda: finish(mix(0.25, (0, lp(noise(0.25), 900) * env(0.25, 0.002, 0.05), 1.0), (0, sweep(0.25, 160, 55, 0.08), 1.2), (0, hit(0.12), 0.5)), peak=0.85, drive=1.8),
    "block": lambda: finish(mix(0.3, (0, metal(420, 0.3, 0.06), 0.7), (0, lp(noise(0.3), 1200) * env(0.3, 0.002, 0.05), 0.8)), peak=0.75),
    "parry": lambda: finish(mix(0.9, (0, metal(1250, 0.9, 0.35), 0.9), (0, metal(1870, 0.9, 0.25), 0.6), (0, bp(noise(0.9), 3000, 9000) * env(0.9, 0.001, 0.04), 0.7)), peak=0.85),
    "headshot": lambda: finish(hit(0.3, ping=0.6), peak=0.85),
    "reload": lambda: finish(reload(), peak=0.75, drive=1.2),
    "dry": lambda: finish(dry(), peak=0.6),
    "engine": lambda: seamless(finish(engine_loop(), peak=0.6, drive=1.4)),
    # footsteps by surface (Nov 22; operator_player.gd picks by the region's land cover)
    "step_grass": lambda: finish(step_on("grass"), peak=0.55, drive=1.1),
    "step_dirt": lambda: finish(step_on("dirt"), peak=0.65, drive=1.2),
    "step_sand": lambda: finish(step_on("sand"), peak=0.55, drive=1.1),
    "step_snow": lambda: finish(step_on("snow"), peak=0.6, drive=1.1),
    "step_water": lambda: finish(step_on("water", 0.3), peak=0.65, drive=1.1),
    # combat details (asset catalog §5, Nov 10): a bolt on an energy shield, the shield collapsing, cover breaking up
    "shield": lambda: finish(mix(0.22, (0, zap(0.22, 2400, 1600, buzz=0.2), 0.8), (0, hit(0.12, ping=0.8), 0.5)), peak=0.7),
    "shield_break": lambda: finish(mix(0.7, (0, zap(0.7, 2600, 180, buzz=0.7), 1.0), (0, bp(noise(0.7), 2000, 8000) * env(0.7, 0.003, 0.18), 0.6)), peak=0.85, drive=1.5),
    # the nitrous firing: a hiss that swells into a rushing roar (Nov 11, the garage's nitrous)
    "nitro": lambda: finish(mix(1.2, (0, bp(noise(1.2), 1200, 9000) * env(1.2, 0.05, 0.5), 1.0), (0, lp(noise(1.2), 600) * env(1.2, 0.15, 0.6), 0.8)), peak=0.8, drive=1.3),
    # police pursuit (Nov 11, street racing life): the siren loop on the units' approach
    "siren": lambda: seamless(finish(siren(), peak=0.45, drive=1.1)),
    "alarm": lambda: finish(alarm(), peak=0.6, drive=1.4),
    "level_up": lambda: finish(level_up(), peak=0.55, drive=1.1),
    # parked cars (Nov 11, "some should be locked from owner"): a locked car's alarm when its door is tried, the chirp
    # when a car's locks open
    # a burning car (fx/burnt.gd, Nov 15): low roar under crackles and pops, made to loop
    "fire": lambda: finish(fire_loop(), peak=0.7, drive=1.2),
    "rain": lambda: finish(rain_loop(), peak=0.6, drive=1.1),
    "thunder": lambda: finish(thunder(), peak=0.9, drive=1.5),
    "car_alarm": lambda: finish(car_alarm(), peak=0.4, drive=1.0),
    "car_chirp": lambda: finish(car_chirp(), peak=0.7, drive=1.1),
    # Nov 11 (owner: "Work on the tanks shooting missiles gun shooting audio ... should feel like call of duty fort nite"):
    # the Goliath's cannon, its breech, the missile pod, a big blast, a car going up, and the hit / head / kill confirms
    "tank_cannon": lambda: finish(tank_cannon(), drive=2.4),
    "tank_reload": lambda: finish(tank_reload(), peak=0.7, drive=1.3),
    "missile_launch": lambda: finish(missile_launch(), peak=0.85, drive=1.6),
    "explosion_big": lambda: finish(mix(3.4, (0, explosion(3.4), 1.0), (0, tank_cannon(3.4), 0.5)), drive=2.4),
    "car_explode": lambda: finish(car_explode(), drive=2.0),
    "hitmarker": lambda: finish(hitmarker(), peak=0.7, drive=1.2),
    "hitmarker_head": lambda: finish(hitmarker_head(), peak=0.75, drive=1.2),
    "kill_confirm": lambda: finish(kill_confirm(), peak=0.75, drive=1.3),
    "debris": lambda: finish(mix(0.9, (0, lp(noise(0.9), 1800) * env(0.9, 0.004, 0.35), 1.0), (0, hit(0.2), 0.8), (0.08, lp(noise(0.5), 900) * env(0.5, 0.01, 0.2), 0.6), (0.21, bp(noise(0.3), 300, 2500) * env(0.3, 0.002, 0.08), 0.5)), peak=0.85, drive=1.4),
}


def level_up(d=1.1):
    """an ability's level rising (abilities.gd): a bright four-note climb, bell partials, a shimmer over the top note"""
    tt = t(d)
    x = np.zeros_like(tt)
    for i, f0 in enumerate((523.25, 659.25, 783.99, 1046.5)):
        s0 = i * 0.09
        m = tt >= s0
        u = tt[m] - s0
        env = np.exp(-u * (5.0 if i < 3 else 2.2)) * np.clip(u / 0.004, 0, 1)
        x[m] += (np.sin(2 * np.pi * f0 * u) + 0.35 * np.sin(2 * np.pi * f0 * 2.76 * u) * np.exp(-u * 9)
                 + 0.2 * np.sin(2 * np.pi * f0 * 5.4 * u) * np.exp(-u * 16)) * env * (0.7 if i < 3 else 1.0)
    shimmer = bp(np.random.default_rng(5).standard_normal(len(tt)), 5000, 9000) * np.exp(-np.maximum(tt - 0.27, 0) * 5) * (tt > 0.27)
    return x + shimmer * 0.15


def alarm(d=1.6):
    """a base klaxon (patrol.gd, ops_layer.gd): two hard square-ish blasts, a low growl under each, with room ring"""
    tt = t(d)
    x = np.zeros_like(tt)
    for s0 in (0.0, 0.8):
        m = (tt >= s0) & (tt < s0 + 0.62)
        u = tt[m] - s0
        f = 420 + 40 * np.minimum(u / 0.08, 1.0)
        ph = 2 * np.pi * np.cumsum(f) / SR
        tone = np.tanh(3.0 * np.sin(ph)) + 0.35 * np.tanh(3.0 * np.sin(ph * 0.5))
        x[m] = tone * np.clip(u / 0.01, 0, 1) * np.clip((0.62 - u) / 0.04, 0, 1)
    x = bp(x, 180, 3500)
    # the hangar's slapback
    echo = np.zeros_like(x)
    k = int(0.11 * SR)
    echo[k:] = x[:-k] * 0.35
    return x + lp(echo, 1800)


def siren(d=2.0):
    # a police wail that loops: the pitch rises and falls once over the loop (phase-continuous so it loops cleanly)
    tt = t(d)
    f = 820 + 460 * (0.5 - 0.5 * np.cos(2 * np.pi * tt / d))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) + 0.35 * np.sin(2 * ph) + 0.15 * np.sin(3 * ph)
    return lp(x, 3200) * 0.5


def fire_loop(d=4.0):
    n = int(d * SR)
    roar = lp(noise(d), 260, 2) * 1.3 + bp(noise(d), 300, 1400) * 0.25
    roar *= 0.75 + 0.25 * np.sin(2 * np.pi * 0.7 * t(d)) * np.sin(2 * np.pi * 0.31 * t(d) + 1.0)
    crack = np.zeros(n)
    for _ in range(140):
        i = int(rng.uniform(0, n - 800))
        L = int(rng.uniform(60, 600))
        b = bp(noise(L / SR), 1800, 7000)
        crack[i:i + len(b)] += b * np.exp(-np.arange(len(b)) / (L * 0.2)) * rng.uniform(0.3, 1.0)
    x = roar + crack * 0.9
    # crossfade the ends so the loop has no seam
    f = int(0.25 * SR)
    w = np.linspace(0, 1, f)
    x[:f] = x[:f] * w + x[-f:] * (1 - w)
    return x[:-f]


def rain_loop(d=6.0):
    """Steady rain (weather, Nov 28): a broad hiss of drops, a soft low wash under it and a scatter of nearer patters;
    the ends crossfade so it wraps without a seam."""
    n = int(d * SR)
    hiss = bp(noise(d), 1200, 7500) * 0.55
    wash = lp(noise(d), 400, 2) * 0.6
    wash *= 0.85 + 0.15 * np.sin(2 * np.pi * 0.23 * t(d))
    patter = np.zeros(n)
    for _ in range(1400):
        i = int(rng.uniform(0, n - 400))
        L = int(rng.uniform(40, 260))
        b = bp(noise(L / SR), 2500, 9000)
        patter[i:i + len(b)] += b * np.exp(-np.arange(len(b)) / (L * 0.15)) * rng.uniform(0.1, 0.6)
    x = hiss + wash + patter * 0.5
    f = int(0.4 * SR)
    w = np.linspace(0, 1, f)
    x[:f] = x[:f] * w + x[-f:] * (1 - w)
    return x[:-f]


def thunder(d=5.0):
    """A thunderclap after a strike (weather, Nov 28): a sharp crack, then a long rolling rumble that breaks up as it
    dies away."""
    crack = hp(noise(0.25), 900) * env(0.25, 0.002, 0.08)
    rumble = lp(noise(d), 120, 2) * 2.4 + lp(noise(d), 380, 2) * 0.6
    roll = np.clip(0.6 + 0.4 * np.sin(2 * np.pi * 1.3 * t(d)) * np.sin(2 * np.pi * 0.47 * t(d) + 0.8), 0.2, 1.0)
    shape = env(d, 0.06, 1.6, 0.8)
    return mix(d, (0.0, crack, 0.9), (0.03, rumble * roll * shape, 1.0))


def car_alarm(d=2.4):
    # the classic pattern: a fast two-tone warble, then a rising whoop, square-ish through a small horn speaker
    tt = t(d)
    warble = np.where((tt * 9.0) % 1.0 < 0.5, 1650.0, 1150.0)
    whoop = 900 + 1300 * ((tt - 1.2) / 0.6 % 1.0)
    f = np.where(tt < 1.2, warble, whoop)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.tanh(3.0 * np.sin(ph)) * 0.6
    x = bp(x, 500, 4200)
    return x * np.clip(np.minimum(tt / 0.01, (d - tt) / 0.05), 0, 1)


def car_chirp(d=0.32):
    tt = t(d)
    x = np.zeros_like(tt)
    for s0 in (0.0, 0.16):
        m = (tt >= s0) & (tt < s0 + 0.09)
        x[m] = np.tanh(2.5 * np.sin(2 * np.pi * 2300 * (tt[m] - s0))) * np.exp(-(tt[m] - s0) * 18)
    return bp(x, 600, 5000) * 0.8


def write(name, x):
    x = np.clip(x, -1, 1)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


## the shots get two more takes each (name_2, name_3): Audio.sfx picks one at random so a burst never repeats a sample
VARIANTS = ["gym_rack", "gym_bag", "volley_hit", "volley_sand", "tennis_hit", "tennis_bounce", "step", "step_grass", "step_dirt", "step_sand", "step_snow", "step_water", "rifle", "smg", "lmg", "sidearm", "sniper", "shotgun", "heavy", "explosion", "hit", "tank_cannon"]

## the loops this file doesn't synthesize (jet, hover, rotor, wind, water came from the older set): `--seam` crossfades
## their ends in place so they wrap without a click
LOOP_FILES = ["jet", "hover", "rotor", "wind"]      # water: now recorded (make_recorded_sfx.py)


def seam_existing():
    for n in LOOP_FILES:
        with wave.open(os.path.join(OUT, n + ".wav")) as w:
            assert w.getframerate() == SR, n
            x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float64) / 32767
        write(n, seamless(x))
        print("seamless", n)


## cues tools/make_recorded_sfx.py builds from CC0 recordings: a plain run here leaves them alone (name one to rebuild
## its synth version on purpose)
RECORDED = ["explosion", "explosion_2", "explosion_3", "explosion_big", "car_explode", "tyre_skid", "tyre_roll",
            "rifle", "smg", "lmg", "sidearm", "sniper", "shotgun", "heavy", "rain", "water", "waterfall",
            "step", "step_grass", "step_dirt", "step_sand", "step_snow", "step_water", "punch", "reload", "land", "door",
            "engine", "gun_mech", "gun_mech_2", "gun_mech_3", "ladder_step", "ladder_step_2", "ladder_step_3", "ladder_grab", "ladder_slide"]


if __name__ == "__main__":
    if sys.argv[1:] == ["--seam"]:
        seam_existing()
        sys.exit(0)
    names = sys.argv[1:] or [n for n in SOUNDS if n not in RECORDED]
    for n in names:
        write(n, SOUNDS[n]())
        print("sfx", n)
        if n in VARIANTS and not sys.argv[1:] and n in RECORDED:
            continue
        if n in VARIANTS:
            for k in (2, 3):
                rng = np.random.default_rng(7 + k * 101 + len(n))
                globals()["rng"] = rng
                write("%s_%d" % (n, k), SOUNDS[n]())
                print("sfx", "%s_%d" % (n, k))
            rng = np.random.default_rng(7)
            globals()["rng"] = rng
