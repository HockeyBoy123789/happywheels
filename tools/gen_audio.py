#!/usr/bin/env python3
"""Synthesize the game's sound effects with the Python standard library only.

All sounds are original procedural noise/tone designs. Run from the project root:
    python3 tools/gen_audio.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "audio"
OUT.mkdir(parents=True, exist_ok=True)
random.seed(7)


def write(name: str, samples: list[float], gain: float = 0.9) -> None:
    peak = max(1e-6, max(abs(s) for s in samples))
    norm = gain / peak
    frames = bytearray()
    for s in samples:
        v = int(max(-1.0, min(1.0, s * norm)) * 32767)
        frames += struct.pack("<h", v)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(bytes(frames))
    print(f"  {name}.wav  {len(samples)/RATE:.2f}s")


def env(t: float, dur: float, attack: float = 0.005, curve: float = 3.0) -> float:
    a = min(1.0, t / max(1e-6, attack))
    d = max(0.0, 1.0 - t / dur)
    return a * (d ** curve)


def lowpass(samples: list[float], alpha: float) -> list[float]:
    out, prev = [], 0.0
    for s in samples:
        prev += alpha * (s - prev)
        out.append(prev)
    return out


def engine() -> None:
    dur = 1.0  # integer-second loop, harmonics land exactly on the loop point
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        am = 0.72 + 0.28 * math.sin(2 * math.pi * 9 * t) * math.sin(2 * math.pi * 4 * t)
        s = (
            math.sin(2 * math.pi * 55 * t) * 0.55
            + math.sin(2 * math.pi * 110 * t) * 0.30
            + math.sin(2 * math.pi * 165 * t) * 0.16
            + math.sin(2 * math.pi * 220 * t) * 0.10
            + math.sin(2 * math.pi * 330 * t) * 0.05
        )
        out.append(s * am)
    write("engine", out, 0.8)


def splat() -> None:
    dur = 0.42
    n = int(RATE * dur)
    raw = []
    prev = 0.0
    for i in range(n):
        t = i / RATE
        noise = random.uniform(-1, 1)
        prev += 0.35 * (noise - prev)
        thump = math.sin(2 * math.pi * (90 - 60 * t / dur) * t) * math.exp(-t * 18)
        raw.append((prev * 1.5 + thump) * env(t, dur, 0.002, 2.2))
    write("splat", raw, 0.95)


def whoosh() -> None:
    dur = 0.55
    n = int(RATE * dur)
    raw, prev = [], 0.0
    for i in range(n):
        t = i / RATE
        noise = random.uniform(-1, 1)
        prev += 0.10 * (noise - prev)
        sweep = 1.0 - abs(1.0 - 2.0 * t / dur)
        raw.append(prev * (0.4 + sweep) * env(t, dur, 0.02, 1.6))
    write("whoosh", lowpass(raw, 0.55), 0.85)


def crash() -> None:
    dur = 0.9
    n = int(RATE * dur)
    raw, prev = [], 0.0
    for i in range(n):
        t = i / RATE
        noise = random.uniform(-1, 1)
        prev += 0.28 * (noise - prev)
        ring = (
            math.sin(2 * math.pi * 187 * t) * 0.35
            + math.sin(2 * math.pi * 431 * t) * 0.22
            + math.sin(2 * math.pi * 719 * t) * 0.12
        )
        raw.append((prev * 1.4 + ring) * env(t, dur, 0.001, 1.8))
    write("crash", raw, 0.95)


def cannon() -> None:
    dur = 0.8
    n = int(RATE * dur)
    raw, prev = [], 0.0
    for i in range(n):
        t = i / RATE
        noise = random.uniform(-1, 1)
        prev += 0.20 * (noise - prev)
        boom = math.sin(2 * math.pi * (110 - 70 * t / dur) * t) * math.exp(-t * 9)
        raw.append((prev * 2.0 + boom * 1.2) * env(t, dur, 0.001, 1.5))
    write("cannon", raw, 0.95)


def explosion() -> None:
    dur = 1.35
    n = int(RATE * dur)
    raw, prev = [], 0.0
    for i in range(n):
        t = i / RATE
        noise = random.uniform(-1, 1)
        prev += 0.12 * (noise - prev)
        sub = math.sin(2 * math.pi * (70 - 40 * t / dur) * t) * math.exp(-t * 4)
        crack = random.uniform(-1, 1) * math.exp(-t * 30) * 0.5
        raw.append((prev * 2.2 + sub * 0.9 + crack) * env(t, dur, 0.001, 1.2))
    write("explosion", lowpass(raw, 0.8), 0.98)


def win() -> None:
    dur = 1.4
    n = int(RATE * dur)
    notes = [523.25, 659.25, 783.99, 1046.5]
    out = []
    for i in range(n):
        t = i / RATE
        s = 0.0
        for j, f in enumerate(notes):
            start = j * 0.13
            if t >= start:
                tt = t - start
                s += math.sin(2 * math.pi * f * tt) * math.exp(-tt * 2.4) * 0.5
                s += math.sin(2 * math.pi * f * 2 * tt) * math.exp(-tt * 4.5) * 0.12
        out.append(s * env(t, dur, 0.004, 0.6))
    write("win", out, 0.8)


def click() -> None:
    dur = 0.09
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        out.append(math.sin(2 * math.pi * 1400 * t) * env(t, dur, 0.001, 2.0))
    write("click", out, 0.6)


def music() -> None:
    """Dark 16-second ambient loop. All partials complete whole cycles so the
    file loops without a click."""
    dur = 16.0
    n = int(RATE * dur)
    out = []
    # D minor drone: D2, A2, D3, F3 (rounded to whole cycles over the loop).
    partials = [
        (73.4375, 0.42), (110.0, 0.26), (146.875, 0.20), (174.625, 0.12),
        (220.0, 0.07), (293.75, 0.045),
    ]
    pings = [(0.0, 587.5), (4.0, 440.0), (8.0, 493.75), (12.0, 392.0)]
    for i in range(n):
        t = i / RATE
        trem = 0.72 + 0.28 * math.sin(2 * math.pi * 0.25 * t) * math.sin(2 * math.pi * 0.125 * t)
        s = 0.0
        for f, amp in partials:
            s += math.sin(2 * math.pi * f * t) * amp
        s *= trem
        for start, f in pings:
            if t >= start:
                tt = t - start
                if tt < 3.6:
                    s += math.sin(2 * math.pi * f * tt) * math.exp(-tt * 1.15) * 0.10
        out.append(s)
    write("music", out, 0.55)


if __name__ == "__main__":
    print("generating audio into", OUT)
    for fn in (engine, splat, whoosh, crash, cannon, explosion, win, click, music):
        fn()
    print("done")
