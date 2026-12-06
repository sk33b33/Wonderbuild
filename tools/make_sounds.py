#!/usr/bin/env python3
"""Generates WonderBuild's sound effects from scratch (sine/noise synthesis).

Every sound is made by this script, so there are no third-party licences.
Run from the repository root:  python3 tools/make_sounds.py
Output: assets/audio/sfx/*.wav (16-bit mono, 44.1 kHz). Deterministic (fixed seed).
Sounds are soft and short on purpose: nothing harsh, even for "try again".
"""
import math
import os
import struct
import wave

import numpy as np

RATE = 44100
OUT = os.path.join("assets", "audio", "sfx")
rng = np.random.default_rng(7)


def t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def env(n, attack=0.005, decay=0.15):
    """Fast attack, exponential decay."""
    x = np.arange(n) / RATE
    a = np.clip(x / max(attack, 1e-4), 0, 1)
    return a * np.exp(-x / decay)


def tone(freq, seconds, decay=0.15, harmonics=(1.0, 0.3, 0.1), attack=0.005):
    x = t(seconds)
    s = sum(h * np.sin(2 * math.pi * freq * (i + 1) * x) for i, h in enumerate(harmonics))
    return s * env(len(x), attack, decay)


def glide(f0, f1, seconds, decay=0.2):
    x = t(seconds)
    freq = np.geomspace(f0, f1, len(x))
    phase = 2 * math.pi * np.cumsum(freq) / RATE
    return (np.sin(phase) + 0.2 * np.sin(2 * phase)) * env(len(x), 0.01, decay)


def knock(freq, seconds=0.12):
    """Soft wooden knock: low sine plus a short filtered noise tick."""
    x = t(seconds)
    body = np.sin(2 * math.pi * freq * x) * env(len(x), 0.002, 0.04)
    noise = rng.standard_normal(len(x))
    noise = np.convolve(noise, np.ones(12) / 12, mode="same") * env(len(x), 0.001, 0.008)
    return body + 0.5 * noise


def mix(*parts):
    n = max(len(p) for _, p in parts)
    out = np.zeros(n)
    for offset, p in parts:
        start = int(offset * RATE)
        end = min(n, start + len(p))
        if start < n:
            out[start:end] += p[: end - start]
    return out


def pad(sound, seconds):
    return np.concatenate([sound, np.zeros(int(seconds * RATE))])


def write(name, sound, peak=0.7, fade_out=True):
    sound = np.asarray(sound, dtype=float)
    sound = sound / max(np.max(np.abs(sound)), 1e-9) * peak
    if fade_out:  # loops must not fade, or they click
        fade = min(len(sound), int(0.01 * RATE))
        sound[-fade:] *= np.linspace(1, 0, fade)
    data = (sound * 32767).astype("<i2").tobytes()
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data)
    print(f"{name}.wav  {len(sound) / RATE:.2f} s")


def cart_loop():
    """Soft motor purr, exactly 1 s so it loops without a click."""
    x = t(1.0)
    base = 55.0  # whole cycles in 1 s
    s = np.sin(2 * math.pi * base * x) + 0.4 * np.sin(2 * math.pi * base * 2 * x) + 0.15 * np.sin(2 * math.pi * base * 3 * x)
    wobble = 0.75 + 0.25 * np.sin(2 * math.pi * 8 * x)  # 8 putts per second
    return s * wobble


def main():
    os.makedirs(OUT, exist_ok=True)
    write("ui_click", knock(900, 0.06), 0.45)
    write("place", knock(220, 0.16), 0.7)
    write("snap", mix((0, knock(260, 0.1)), (0.05, tone(1318.5, 0.2, 0.06, (1.0, 0.2)))), 0.7)
    write("remove", glide(520, 260, 0.18, 0.06), 0.5)
    write("blocked", mix((0, tone(330, 0.2, 0.07, (1.0, 0.4))), (0.09, tone(294, 0.22, 0.08, (1.0, 0.4)))), 0.45)
    write("undo", glide(700, 420, 0.16, 0.07), 0.5)
    write("redo", glide(420, 700, 0.16, 0.07), 0.5)
    write("test_start", mix((0, tone(523.3, 0.25, 0.08)), (0.09, tone(784.0, 0.35, 0.12))), 0.6)
    write("test_stop", mix((0, tone(784.0, 0.25, 0.08)), (0.09, tone(523.3, 0.35, 0.12))), 0.5)
    notes = [523.3, 659.3, 784.0, 1046.5]
    write("success", pad(mix(*[(i * 0.11, tone(f, 0.9, 0.3, (1.0, 0.35, 0.12, 0.05))) for i, f in enumerate(notes)]), 0.1), 0.7)
    write("try_again", mix((0, tone(440.0, 0.5, 0.18, (1.0, 0.25))), (0.16, tone(392.0, 0.6, 0.22, (1.0, 0.25)))), 0.5)
    write("unlock", pad(mix(*[(i * 0.08, tone(f, 0.7, 0.2, (1.0, 0.5, 0.2))) for i, f in enumerate([784.0, 987.8, 1174.7, 1568.0])]), 0.1), 0.6)
    write("visitor_cheer", mix(*[(i * 0.07, glide(f, f * 1.5, 0.2, 0.08)) for i, f in enumerate([600, 750, 900])]), 0.45)
    write("cart_loop", cart_loop(), 0.4, fade_out=False)


if __name__ == "__main__":
    main()
