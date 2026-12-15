#!/usr/bin/env python3
"""Synthesize 4 warm storybook WAV audio cues (22050 Hz mono 16-bit PCM) into App/Resources/Games/Home/."""
from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "App/Resources/Games/Home"
RATE = 22_050


def _write_wav(path: Path, samples: list[int]) -> None:
    if samples:
        samples[0] = 0
        samples[-1] = 0
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(RATE)
        wf.writeframes(struct.pack(f"<{len(samples)}h", *samples))


def _clamp16(v: float) -> int:
    return max(-32767, min(32767, int(round(v * 32767))))


def make_door_wav() -> list[int]:
    """Warm wooden latch click + sunny C5-E5-G5 marimba arpeggio (~0.26s)."""
    dur = 0.26
    n = int(dur * RATE)
    notes = [(0.0, 523.25), (0.045, 659.25), (0.090, 783.99)]
    out: list[int] = []
    for i in range(n):
        t = i / RATE
        fade = min(1.0, t / 0.008) * min(1.0, (n - 1 - i) / 360.0)
        # Soft wood latch tap at t=0..0.025
        latch = math.sin(2 * math.pi * 240 * t) * math.exp(-140 * t) * 0.14
        chime = 0.0
        for onset, freq in notes:
            dt = t - onset
            if dt >= 0:
                env = min(1.0, dt / 0.006) * math.exp(-18 * dt)
                chime += (math.sin(2 * math.pi * freq * dt) + 0.18 * math.sin(4 * math.pi * freq * dt)) * env * 0.18
        out.append(_clamp16((latch + chime) * fade))
    return out


def make_lane_wav() -> list[int]:
    """Soft airy storybook page-turn swoosh + warm two-note chime (~0.22s)."""
    dur = 0.22
    n = int(dur * RATE)
    rng = random.Random(1024)
    lp1 = 0.0
    lp2 = 0.0
    alpha = 1.0 - math.exp(-2 * math.pi * 680 / RATE)
    out: list[int] = []
    for i in range(n):
        t = i / RATE
        u = t / dur
        fade = min(1.0, t / 0.010) * min(1.0, (n - 1 - i) / 320.0)
        noise = rng.uniform(-1.0, 1.0)
        lp1 += alpha * (noise - lp1)
        lp2 += alpha * (lp1 - lp2)
        swoosh = lp2 * math.sin(math.pi * u) * 0.22
        tone = math.sin(2 * math.pi * (440 + 180 * u) * t) * math.exp(-14 * t) * 0.12
        out.append(_clamp16((swoosh + tone) * fade))
    return out


def make_mascot_wav() -> list[int]:
    """Cheerful playful two-hop puppy boing (~0.24s)."""
    dur = 0.24
    n = int(dur * RATE)
    out: list[int] = []
    for i in range(n):
        t = i / RATE
        fade = min(1.0, t / 0.008) * min(1.0, (n - 1 - i) / 320.0)
        v = 0.0
        for onset, f0, f1 in ((0.0, 420.0, 620.0), (0.095, 540.0, 820.0)):
            dt = t - onset
            if 0 <= dt < 0.11:
                freq = f0 + (f1 - f0) * min(1.0, dt / 0.06)
                env = min(1.0, dt / 0.006) * math.exp(-26 * dt)
                v += math.sin(2 * math.pi * freq * dt) * env * 0.26
        out.append(_clamp16(v * fade))
    return out


def make_picker_wav() -> list[int]:
    """Crisp wooden shelf knock + light sparkle (~0.18s)."""
    dur = 0.18
    n = int(dur * RATE)
    out: list[int] = []
    for i in range(n):
        t = i / RATE
        fade = min(1.0, t / 0.006) * min(1.0, (n - 1 - i) / 280.0)
        knock = math.sin(2 * math.pi * (280 - 90 * min(1.0, t / 0.03)) * t) * math.exp(-75 * t) * 0.24
        spark = math.sin(2 * math.pi * 880 * max(0.0, t - 0.025)) * math.exp(-24 * max(0.0, t - 0.025)) * (0.14 if t >= 0.025 else 0.0)
        out.append(_clamp16((knock + spark) * fade))
    return out


def main() -> None:
    clips = {
        "home_door.wav": make_door_wav(),
        "home_lane.wav": make_lane_wav(),
        "home_mascot.wav": make_mascot_wav(),
        "home_picker.wav": make_picker_wav(),
    }
    for name, samples in clips.items():
        p = OUT / name
        _write_wav(p, samples)
        peak = max(abs(s) for s in samples)
        print(f"Wrote {p.name}: {len(samples)} frames, peak={peak}")


if __name__ == "__main__":
    main()
