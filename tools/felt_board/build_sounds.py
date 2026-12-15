#!/usr/bin/env python3
"""Synthesize bespoke soft merino wool-felt foley WAV clips (22050 Hz, 16-bit mono PCM).

Produces 6 studio-crafted fabric audio cues in App/Resources/Games/FeltBoard/:
  - felt_pick.wav:   Soft warm wool-basket pickup brush (0.14s)
  - felt_lift.wav:   Gentle dry wool-from-wool separation sigh (0.18s)
  - felt_press.wav:  Cozy muffled fabric press/pat cushion thud (0.15s)
  - felt_smooth.wav: Velvety fabric-on-fabric rubbing rustle (0.28s)
  - felt_seat.wav:   Snug seated wool pat + warm muted low-mid bloom (0.24s)
  - felt_tuck.wav:   Gentle muffled cloth fold/tuck into wool tray (0.16s)

All clips are strictly low-passed / warm band-limited (zero plastic snap, zero sharp chime),
start and end smoothly at 0 (click-free >= 12ms ramps), and stay within safe Int16 bounds.
"""
from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "App/Resources/Games/FeltBoard"
RATE = 22050


def pink_noise_stream(seed: int, count: int) -> list[float]:
    """Generate warm pink-ish noise via Paul Kellet's 3-tap economy filter."""
    rng = random.Random(seed)
    b0 = b1 = b2 = 0.0
    out: list[float] = []
    for _ in range(count):
        white = rng.uniform(-1.0, 1.0)
        b0 = 0.99765 * b0 + white * 0.0990460
        b1 = 0.96300 * b1 + white * 0.2965164
        b2 = 0.57000 * b2 + white * 1.0526913
        pink = (b0 + b1 + b2 + white * 0.1848) * 0.22
        out.append(pink)
    return out


def bandpass_onepole(samples: list[float], low_hz: float, high_hz: float) -> list[float]:
    """Cascade gentle one-pole HPF and two-pole LPF for cozy wool character."""
    dt = 1.0 / RATE
    rc_hp = 1.0 / (2.0 * math.pi * max(20.0, low_hz))
    alpha_hp = rc_hp / (rc_hp + dt)
    alpha_lp = 1.0 - math.exp(-2.0 * math.pi * high_hz * dt)

    hp_prev_in = 0.0
    hp_prev_out = 0.0
    lp1 = 0.0
    lp2 = 0.0
    out: list[float] = []
    for x in samples:
        hp = alpha_hp * (hp_prev_out + x - hp_prev_in)
        hp_prev_in = x
        hp_prev_out = hp
        lp1 += alpha_lp * (hp - lp1)
        lp2 += alpha_lp * (lp1 - lp2)
        out.append(lp2)
    return out


def lowpass_twopole(samples: list[float], cutoff_hz: float) -> list[float]:
    alpha = 1.0 - math.exp(-2.0 * math.pi * cutoff_hz / RATE)
    lp1 = 0.0
    lp2 = 0.0
    out: list[float] = []
    for x in samples:
        lp1 += alpha * (x - lp1)
        lp2 += alpha * (lp1 - lp2)
        out.append(lp2)
    return out


def normalize_and_fade(raw: list[float], target_peak: int, fade_ms: float = 14.0) -> list[int]:
    n = len(raw)
    fade_samples = max(int(RATE * fade_ms / 1000.0), 265)
    faded = list(raw)
    for i in range(n):
        ramp_in = min(1.0, i / fade_samples)
        ramp_out = min(1.0, (n - 1 - i) / fade_samples)
        # Raised-cosine fade for ultra-clean click-free transitions
        env_in = 0.5 - 0.5 * math.cos(math.pi * ramp_in)
        env_out = 0.5 - 0.5 * math.cos(math.pi * ramp_out)
        faded[i] *= env_in * env_out

    peak = max((abs(v) for v in faded), default=1e-9)
    scale = target_peak / max(peak, 1e-9)
    ints = [max(-32767, min(32767, int(round(v * scale)))) for v in faded]
    if ints:
        ints[0] = 0
        ints[-1] = 0
    return ints


def build_felt_pick() -> list[int]:
    """0.14s soft warm wool-basket pickup brush."""
    dur = 0.14
    n = int(RATE * dur)
    pink = pink_noise_stream(101, n)
    brush = bandpass_onepole(pink, 260.0, 680.0)
    raw = []
    for i in range(n):
        t = i / RATE
        u = t / dur
        env = math.sin(math.pi * u) ** 1.15
        # Soft cushioned thumb touch body
        thump = math.sin(2.0 * math.pi * 155.0 * t) * math.exp(-32.0 * t) * 0.24
        raw.append(brush[i] * env * 1.1 + thump)
    return normalize_and_fade(raw, target_peak=5800)


def build_felt_lift() -> list[int]:
    """0.18s gentle dry wool-from-wool separation sigh."""
    dur = 0.18
    n = int(RATE * dur)
    pink = pink_noise_stream(202, n)
    low_wool = bandpass_onepole(pink, 220.0, 560.0)
    fiber_air = bandpass_onepole(pink_noise_stream(203, n), 440.0, 880.0)
    raw = []
    for i in range(n):
        t = i / RATE
        u = t / dur
        # Gentle swell as fibers softly unhook, then whisper off
        swell = (u ** 0.75) * ((1.0 - u) ** 1.35) * 3.1
        micro = 0.84 + 0.16 * math.sin(2.0 * math.pi * 42.0 * t)
        raw.append((low_wool[i] * 0.72 + fiber_air[i] * 0.45) * swell * micro)
    return normalize_and_fade(raw, target_peak=5400)


def build_felt_press() -> list[int]:
    """0.15s cozy muffled fabric press/pat thud."""
    dur = 0.15
    n = int(RATE * dur)
    pink = pink_noise_stream(303, n)
    muffled = lowpass_twopole(pink, 275.0)
    raw = []
    for i in range(n):
        t = i / RATE
        # Damped wool cushion resonance sweeping warmly downward 215 -> 135 Hz
        freq = 135.0 + 80.0 * math.exp(-26.0 * t)
        body = math.sin(2.0 * math.pi * freq * t) * math.exp(-29.0 * t)
        pat_noise = muffled[i] * math.exp(-22.0 * t)
        raw.append(body * 0.42 + pat_noise * 0.85)
    return normalize_and_fade(raw, target_peak=8600)


def build_felt_smooth() -> list[int]:
    """0.28s continuous velvety fabric-on-fabric rubbing rustle."""
    dur = 0.28
    n = int(RATE * dur)
    pink = pink_noise_stream(404, n)
    velvet = bandpass_onepole(pink, 210.0, 660.0)
    nap = bandpass_onepole(pink_noise_stream(405, n), 340.0, 840.0)
    raw = []
    for i in range(n):
        t = i / RATE
        u = t / dur
        env = math.sin(math.pi * u) ** 0.85
        # Organic woven wool-grain amplitude undulation
        grain = 0.78 + 0.14 * math.sin(2.0 * math.pi * 24.0 * t) + 0.08 * math.sin(2.0 * math.pi * 53.0 * t + 0.9)
        raw.append((velvet[i] * 0.78 + nap[i] * 0.34) * env * grain)
    return normalize_and_fade(raw, target_peak=4900, fade_ms=24.0)


def build_felt_seat() -> list[int]:
    """0.24s snug seated wool pat + very soft warm muted bloom."""
    dur = 0.24
    n = int(RATE * dur)
    pink = pink_noise_stream(505, n)
    pat = lowpass_twopole(pink, 300.0)
    raw = []
    for i in range(n):
        t = i / RATE
        # Cozy double soft wool settle + faint warm muted wood/felt bloom (392Hz & 523Hz)
        thud = math.sin(2.0 * math.pi * 165.0 * t) * math.exp(-25.0 * t) * 0.32
        wool = pat[i] * math.exp(-16.0 * t) * 0.72
        bloom_env = (min(1.0, t / 0.025)) * math.exp(-12.5 * max(0.0, t - 0.015))
        bloom = (
            math.sin(2.0 * math.pi * 392.0 * t) * 0.11
            + math.sin(2.0 * math.pi * 523.25 * t) * 0.07
        ) * bloom_env
        raw.append(thud + wool + bloom)
    return normalize_and_fade(raw, target_peak=7800, fade_ms=16.0)


def build_felt_tuck() -> list[int]:
    """0.16s gentle muffled cloth fold/tuck back into wool tray."""
    dur = 0.16
    n = int(RATE * dur)
    pink = pink_noise_stream(606, n)
    fold = bandpass_onepole(pink, 175.0, 480.0)
    raw = []
    for i in range(n):
        t = i / RATE
        u = t / dur
        env = math.sin(math.pi * u) ** 1.1
        # Soft falling muted wool note 195 -> 125 Hz
        freq = 195.0 - 70.0 * u
        cushion = math.sin(2.0 * math.pi * freq * t) * math.exp(-19.0 * t) * 0.28
        raw.append(fold[i] * env * 0.95 + cushion)
    return normalize_and_fade(raw, target_peak=5600)


def write_wav(path: Path, samples: list[int]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(RATE)
        wf.writeframes(struct.pack(f"<{len(samples)}h", *samples))


def main() -> None:
    clips = {
        "felt_pick.wav": build_felt_pick(),
        "felt_lift.wav": build_felt_lift(),
        "felt_press.wav": build_felt_press(),
        "felt_smooth.wav": build_felt_smooth(),
        "felt_seat.wav": build_felt_seat(),
        "felt_tuck.wav": build_felt_tuck(),
    }
    for name, samples in clips.items():
        dest = OUT / name
        write_wav(dest, samples)
        peak = max(abs(s) for s in samples)
        assert samples[0] == 0 and samples[-1] == 0, f"{name} non-zero endpoint"
        assert 2500 < peak < 14000, f"{name} unexpected peak {peak}"
        print(f"Wrote {dest.relative_to(ROOT)} ({len(samples)} samples, {len(samples)/RATE:.3f}s, peak={peak})")


if __name__ == "__main__":
    main()
