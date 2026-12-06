#!/usr/bin/env python3
"""Synthesises the per-class engine loops (owner list Dec 5, "Sound: tyres and engines"): audio/sfx/engine_v8.wav (muscle:
low uneven burble), engine_super.wav (supercar: high, smooth, an intake whine), engine_bike.wav (a buzzy twin), engine_diesel.wav
(trucks and armour: slow clatter). The saloon / street class keeps engine.wav. Loops are periodic (whole cycles over the loop),
deterministic, 44.1 kHz mono 16-bit.   Run from godot-world-fracture/:  python3 tools/audio/make_engine_banks.py
then  godot --headless --import"""
import os, wave
import numpy as np

SR = 44100
rng = np.random.default_rng(11)
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "audio", "sfx")
N = SR * 2

def save(name, x):
    x = x / max(np.max(np.abs(x)), 1e-9) * 0.8
    p = os.path.join(OUT, name)
    with wave.open(p, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
    print(p, os.path.getsize(p) // 1024, "KB")

def band_noise(lo, hi):
    spec = np.fft.rfft(rng.standard_normal(N))
    f = np.fft.rfftfreq(N, 1.0 / SR)
    spec *= (f >= lo) & (f <= hi)
    x = np.fft.irfft(spec, N)
    return x / np.max(np.abs(x))

def pulses(rate_hz, jitter, decay_ms, ring_hz, ring_amp=0.5):
    """a firing pulse train: one thump + a short ring per cylinder event, `jitter` of the spacing random (uneven idle)"""
    out = np.zeros(N)
    count = int(rate_hz * N / SR)
    m = int(decay_ms / 1000 * SR * 6)
    k = np.arange(m)
    env = np.exp(-k / (decay_ms / 1000 * SR))
    for i in range(count):
        at = int((i + rng.uniform(-jitter, jitter)) * N / count) % N
        thump = np.sin(2 * np.pi * ring_hz * k / SR) * env
        click = band_noise(200, 2500)[:m] * env * 0.4
        idx = (k + at) % N
        out[idx] += thump * ring_amp + click
    return out

def v8():
    out = pulses(40, 0.22, 22, 70, 1.0)                  # 8 cylinders at idle: 40 events a second, uneven (the burble)
    out += 0.25 * band_noise(60, 400)
    return out

def supercar():
    t = np.arange(N) / SR
    base = 150.0
    out = sum(np.sin(2 * np.pi * base * h * t + h) / h ** 0.8 for h in range(1, 14))      # a smooth rich harmonic stack
    out += 0.5 * np.sin(2 * np.pi * 2400 * t) * (0.6 + 0.4 * np.sin(2 * np.pi * 3 * t))  # the intake whine
    out += 0.12 * band_noise(800, 5000)
    return out

def bike():
    t = np.arange(N) / SR
    base = 120.0
    saw = sum(np.sin(2 * np.pi * base * h * t) / h for h in range(1, 22))
    out = saw * (0.8 + 0.2 * np.sin(2 * np.pi * 6 * t)) + 0.2 * band_noise(1500, 7000)
    return out

def diesel():
    out = pulses(14, 0.08, 38, 52, 1.0)                  # slow heavy pulses, a clatter on top
    out += 0.35 * pulses(14, 0.08, 6, 900, 0.5)
    out += 0.2 * band_noise(40, 300)
    return out

if __name__ == "__main__":
    save("engine_v8.wav", v8())
    save("engine_super.wav", supercar())
    save("engine_bike.wav", bike())
    save("engine_diesel.wav", diesel())
