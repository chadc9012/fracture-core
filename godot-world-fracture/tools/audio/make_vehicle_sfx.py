#!/usr/bin/env python3
"""Synthesises the vehicle / underwater sound effects (owner list Dec 5, "Sound: tyres and engines, aircraft, tanks, underwater"):
audio/sfx/tank_tread.wav (loop), backfire.wav, blowoff.wav, underwater.wav (loop). Deterministic (fixed seed). 44.1 kHz mono 16-bit.
Run from godot-world-fracture/:  python3 tools/audio/make_vehicle_sfx.py     then  godot --headless --import"""
import os, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(7)
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "audio", "sfx")

def circ_noise(n, lo, hi):
    """noise band-limited by FFT, so it is periodic over n samples (loops without a click)"""
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1.0 / SR)
    spec *= ((f >= lo) & (f <= hi)) * (1.0 / np.maximum(f, 20.0)) ** 0.5
    x = np.fft.irfft(spec, n)
    return x / np.max(np.abs(x))

def norm(x, peak=0.8):
    return x / max(np.max(np.abs(x)), 1e-9) * peak

def save(name, x):
    p = os.path.join(OUT, name)
    with wave.open(p, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    print(p, os.path.getsize(p) // 1024, "KB")

def tank_tread():
    n = SR * 2
    t = np.arange(n) / SR
    out = 0.55 * circ_noise(n, 30, 140)                       # the engine / track rumble
    out += 0.12 * circ_noise(n, 140, 600) * (0.7 + 0.3 * np.sin(2 * np.pi * 3 * t))
    clanks = 12                                               # track links slapping the road, 6 a second
    for k in range(clanks):
        at = int(k * n / clanks + rng.integers(-300, 300)) % n
        m = int(0.06 * SR)
        env = np.exp(-np.arange(m) / (0.012 * SR))
        burst = circ_noise(m, 300, 2400)[:m] * env * rng.uniform(0.35, 0.6)
        ring = np.sin(2 * np.pi * rng.uniform(180, 320) * np.arange(m) / SR) * env * 0.35
        idx = (np.arange(m) + at) % n
        out[idx] += burst + ring
    return norm(out)

def backfire():
    n = int(0.5 * SR)
    out = np.zeros(n)
    for at, amp in ((0.0, 1.0), (0.11, 0.55), (0.2, 0.35)):
        m = int(0.12 * SR)
        a = int(at * SR)
        env = np.exp(-np.arange(m) / (0.02 * SR))
        burst = circ_noise(m, 120, 3000)[:m] * env * amp
        thump = np.sin(2 * np.pi * 70 * np.arange(m) / SR) * env * amp * 0.8
        out[a:a + m] += burst + thump
    return norm(out)

def blowoff():
    n = int(0.9 * SR)
    t = np.arange(n) / SR
    hiss = circ_noise(n, 2500, 9000) * np.exp(-t / 0.28)
    flutter = (0.6 + 0.4 * np.sin(2 * np.pi * 38 * t)) * hiss
    whistle = np.sin(2 * np.pi * np.cumsum(5200 - 2400 * t / 0.9) / SR) * np.exp(-t / 0.2) * 0.18
    return norm(flutter * (1 - np.exp(-t / 0.01)) + whistle)

def underwater():
    n = SR * 4
    t = np.arange(n) / SR
    out = 0.7 * circ_noise(n, 25, 160) + 0.25 * circ_noise(n, 160, 500) * (0.6 + 0.4 * np.sin(2 * np.pi * 0.5 * t))
    for _ in range(14):                                       # bubbles: short rising chirps
        at = int(rng.uniform(0, 3.6) * SR)
        m = int(rng.uniform(0.05, 0.11) * SR)
        f0 = rng.uniform(250, 600)
        ph = np.cumsum(f0 * (1 + 2.2 * np.arange(m) / m) / SR) * 2 * np.pi
        out[at:at + m] += np.sin(ph) * np.exp(-np.arange(m) / (0.03 * SR)) * rng.uniform(0.15, 0.4)
    return norm(out, 0.7)

if __name__ == "__main__":
    save("tank_tread.wav", tank_tread())
    save("backfire.wav", backfire())
    save("blowoff.wav", blowoff())
    save("underwater.wav", underwater())
