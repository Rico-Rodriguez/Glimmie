#!/usr/bin/env python3
"""Synthesize bespoke glossy puffy-vinyl sticker foley WAV clips (22050 Hz, 16-bit mono PCM).

Outputs 14 click-free studio-crafted clips in App/Resources/Games/PuffyStickers/:
  - puffy_peel_{0,1,2}.wav:    Accelerating tacky vinyl micro-adhesive crackle ticks (0.24s)
  - puffy_pop_{0,1,2}.wav:     Crisp sticky-stretch suction snap-pop release (0.12s)
  - puffy_stick_{0,1,2}.wav:   Plush 3D foam-cushion press/squash thock + rebound (0.26s)
  - puffy_restock_{0,1,2}.wav: Glossy laminated vinyl-sheet slide + flush die-cut seat (0.20s)
  - puffy_squish.wav:          Cute tactile foam-pillow poke squish bounce (0.13s)
  - puffy_sheet_flip.wav:      Crisp laminated sticker-book page turn swoosh (0.15s)

All clips have samples[0] == 0, samples[-1] == 0, raised-cosine >= 10ms fade-in/out,
and peak amplitude strictly within 3500..14000.
"""
from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "App/Resources/Games/PuffyStickers"
RATE = 22050
TAU = 2.0 * math.pi


def bandpass_onepole(samples: list[float], low_hz: float, high_hz: float) -> list[float]:
    dt = 1.0 / RATE
    rc_hp = 1.0 / (TAU * max(20.0, low_hz))
    alpha_hp = rc_hp / (rc_hp + dt)
    alpha_lp = 1.0 - math.exp(-TAU * high_hz * dt)

    hp_in = 0.0
    hp_out = 0.0
    lp1 = 0.0
    lp2 = 0.0
    out: list[float] = []
    for x in samples:
        hp = alpha_hp * (hp_out + x - hp_in)
        hp_in = x
        hp_out = hp
        lp1 += alpha_lp * (hp - lp1)
        lp2 += alpha_lp * (lp1 - lp2)
        out.append(lp2)
    return out


def lowpass_twopole(samples: list[float], cutoff_hz: float) -> list[float]:
    alpha = 1.0 - math.exp(-TAU * cutoff_hz / RATE)
    lp1 = 0.0
    lp2 = 0.0
    out: list[float] = []
    for x in samples:
        lp1 += alpha * (x - lp1)
        lp2 += alpha * (lp1 - lp2)
        out.append(lp2)
    return out


def white_noise(seed: int, count: int) -> list[float]:
    rng = random.Random(seed)
    return [rng.uniform(-1.0, 1.0) for _ in range(count)]


def normalize_and_fade(raw: list[float], target_peak: int, fade_ms: float = 11.0) -> list[int]:
    n = len(raw)
    fade_samples = max(int(RATE * fade_ms / 1000.0), 225)
    faded = list(raw)
    for i in range(n):
        rin = min(1.0, i / fade_samples)
        rout = min(1.0, (n - 1 - i) / fade_samples)
        env_in = 0.5 - 0.5 * math.cos(math.pi * rin)
        env_out = 0.5 - 0.5 * math.cos(math.pi * rout)
        faded[i] *= env_in * env_out

    peak = max((abs(v) for v in faded), default=1e-9)
    scale = target_peak / max(peak, 1e-9)
    ints = [max(-32767, min(32767, int(round(v * scale)))) for v in faded]
    if ints:
        ints[0] = 0
        ints[-1] = 0
    return ints


def build_peel(variant: int) -> list[int]:
    """0.24s accelerating tacky vinyl micro-adhesive crackle ticks + pliable vinyl flex bed."""
    dur = 0.24
    n = int(RATE * dur)
    rng = random.Random(1010 + variant * 137)
    tuning = [1.0, 0.945, 1.062][variant]

    w1 = white_noise(2000 + variant, n)
    w2 = white_noise(3000 + variant, n)
    crackle_band = bandpass_onepole(w1, 1200.0, 4800.0)
    flex_bed = bandpass_onepole(w2, 240.0, 920.0)

    raw = [0.0] * n
    # Schedule accelerating tacky micro-tear bursts across the peel arc
    t_tick = 0.014
    while t_tick < dur - 0.022:
        u = t_tick / dur
        idx = int(t_tick * RATE)
        amp = (0.45 + 0.55 * rng.random()) * (0.55 + 0.45 * math.sin(math.pi * u))
        hz = (1550.0 + 1850.0 * rng.random() + 650.0 * u) * tuning
        decay = 420.0 + 240.0 * rng.random()
        span = min(n - idx, int(0.016 * RATE))
        for k in range(span):
            dt = k / RATE
            env = amp * min(1.0, dt * 1500.0) * math.exp(-dt * decay)
            raw[idx + k] += (math.sin(TAU * hz * dt) * 0.55 + crackle_band[idx + k] * 1.45) * env
        step = (0.012 - 0.0068 * (u ** 0.8)) * (0.72 + 0.56 * rng.random())
        t_tick += max(0.0032, step)

    for i in range(n):
        u = i / max(1, n - 1)
        bed_env = 0.36 + 0.64 * math.sin(math.pi * u)
        raw[i] += flex_bed[i] * 0.42 * bed_env + crackle_band[i] * 0.22 * bed_env

    return normalize_and_fade(raw, target_peak=7600, fade_ms=11.0)


def build_pop(variant: int) -> list[int]:
    """0.12s crisp sticky-stretch suction snap-pop release."""
    dur = 0.12
    n = int(RATE * dur)
    tuning = [1.0, 0.93, 1.075][variant]
    air = bandpass_onepole(white_noise(4000 + variant, n), 950.0, 3800.0)
    raw = []
    for i in range(n):
        t = i / RATE
        # Quick suction chirp upward then resonant pop lip
        phase1 = (240.0 * t + 360.0 * (1.0 - math.exp(-t * 95.0)) / 95.0) * tuning
        lip = math.sin(TAU * phase1) * min(1.0, t * 750.0) * math.exp(-t * 62.0)
        # Secondary cavity suction overtone at ~8ms
        t2 = max(0.0, t - 0.007 * tuning)
        phase2 = (410.0 * t2 - 150.0 * (1.0 - math.exp(-t2 * 85.0)) / 85.0) * tuning
        hollow = math.sin(TAU * phase2) * min(1.0, t2 * 600.0) * math.exp(-t2 * 78.0)
        tack = air[i] * 0.62 * math.exp(-t * 88.0)
        raw.append(0.62 * lip + 0.36 * hollow + tack)
    return normalize_and_fade(raw, target_peak=7200, fade_ms=10.5)


def build_stick(variant: int) -> list[int]:
    """0.26s plush 3D foam-cushion press/squash thock + squeezed-air puff + foam rebound."""
    dur = 0.26
    n = int(RATE * dur)
    tuning = [1.0, 0.935, 1.065][variant]
    noise = white_noise(5000 + variant, n)
    air_puff = lowpass_twopole(noise, 560.0)
    vinyl_seal = bandpass_onepole(white_noise(5500 + variant, n), 750.0, 2200.0)
    raw = []
    for i in range(n):
        t = i / RATE
        # Plush cushion body thock (118 -> 215 Hz downward sweep)
        c1 = (118.0 * t + 145.0 * (1.0 - math.exp(-t * 85.0)) / 85.0) * tuning
        body = math.sin(TAU * c1) * min(1.0, t * 680.0) * math.exp(-t * 34.0)
        # Warm vinyl surface pat
        c2 = (212.0 * t + 95.0 * (1.0 - math.exp(-t * 95.0)) / 95.0) * tuning
        pad = math.sin(TAU * c2) * min(1.0, t * 620.0) * math.exp(-t * 52.0)
        # Squeezed-air puff from under the puffy foam sticker
        air = air_puff[i] * 0.78 * math.exp(-t * 30.0) + vinyl_seal[i] * 0.28 * math.exp(-t * 80.0)
        # Elastic foam cushion rebound ~44ms after impact
        tr = max(0.0, t - 0.044 * tuning)
        cr = (158.0 * tr + 75.0 * (1.0 - math.exp(-tr * 85.0)) / 85.0) * tuning
        rebound = math.sin(TAU * cr) * min(1.0, tr * 480.0) * math.exp(-tr * 40.0)
        raw.append(body * 0.72 + pad * 0.30 + air + rebound * 0.22)
    return normalize_and_fade(raw, target_peak=9800, fade_ms=11.0)


def build_restock(variant: int) -> list[int]:
    """0.20s glossy laminated vinyl-sheet slide + flush die-cut seat."""
    dur = 0.20
    n = int(RATE * dur)
    tuning = [1.0, 0.94, 1.06][variant]
    gloss = bandpass_onepole(white_noise(6000 + variant, n), 700.0, 2900.0)
    paper = lowpass_twopole(white_noise(6500 + variant, n), 480.0)
    raw = []
    for i in range(n):
        t = i / RATE
        u = i / max(1, n - 1)
        slide = (gloss[i] * 0.56 + paper[i] * 0.62) * math.sin(math.pi * math.sqrt(u))
        seat = math.sin(TAU * 185.0 * tuning * t) * min(1.0, t * 500.0) * math.exp(-t * 48.0) * 0.42
        ts = max(0.0, t - 0.036 * tuning)
        click = math.sin(TAU * 255.0 * tuning * ts) * min(1.0, ts * 560.0) * math.exp(-ts * 58.0) * 0.24
        raw.append(slide + seat + click)
    return normalize_and_fade(raw, target_peak=6400, fade_ms=11.0)


def build_squish() -> list[int]:
    """0.13s cute tactile foam-pillow poke squish bounce."""
    dur = 0.13
    n = int(RATE * dur)
    puff = lowpass_twopole(white_noise(7000, n), 460.0)
    raw = []
    for i in range(n):
        t = i / RATE
        # Gentle upward-then-downward pillowy boop
        freq = 148.0 + 62.0 * math.sin(math.pi * min(1.0, t / 0.07))
        boop = math.sin(TAU * freq * t) * min(1.0, t * 420.0) * math.exp(-t * 28.0)
        raw.append(boop * 0.68 + puff[i] * 0.45 * math.exp(-t * 36.0))
    return normalize_and_fade(raw, target_peak=7000, fade_ms=11.0)


def build_sheet_flip() -> list[int]:
    """0.15s crisp laminated sticker-book page turn swoosh."""
    dur = 0.15
    n = int(RATE * dur)
    laminate = bandpass_onepole(white_noise(8000, n), 680.0, 3200.0)
    body = lowpass_twopole(white_noise(8500, n), 520.0)
    raw = []
    for i in range(n):
        t = i / RATE
        u = i / max(1, n - 1)
        env = (u ** 0.65) * ((1.0 - u) ** 1.1) * 2.5
        raw.append((laminate[i] * 0.72 + body[i] * 0.55) * env)
    return normalize_and_fade(raw, target_peak=5800, fade_ms=12.0)


def write_wav(path: Path, samples: list[int]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(RATE)
        wf.writeframes(struct.pack(f"<{len(samples)}h", *samples))


def main() -> None:
    clips: dict[str, list[int]] = {}
    for v in range(3):
        clips[f"puffy_peel_{v}.wav"] = build_peel(v)
        clips[f"puffy_pop_{v}.wav"] = build_pop(v)
        clips[f"puffy_stick_{v}.wav"] = build_stick(v)
        clips[f"puffy_restock_{v}.wav"] = build_restock(v)
    clips["puffy_squish.wav"] = build_squish()
    clips["puffy_sheet_flip.wav"] = build_sheet_flip()

    for name, samples in clips.items():
        dest = OUT / name
        write_wav(dest, samples)
        peak = max(abs(s) for s in samples)
        assert samples[0] == 0 and samples[-1] == 0, f"{name} non-zero endpoint"
        assert 3500 <= peak <= 14000, f"{name} peak out of range: {peak}"
        print(f"Wrote {dest.relative_to(ROOT)} ({len(samples)} samples, {len(samples)/RATE:.3f}s, peak={peak})")


if __name__ == "__main__":
    main()
