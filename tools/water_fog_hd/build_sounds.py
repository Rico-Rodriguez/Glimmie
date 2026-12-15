#!/usr/bin/env python3
"""Synthesize bespoke, toddler-friendly tactile foley WAVs for Water Paint Reveal
and Window Fog Drawing so the two rooms have unmistakably distinct audio feels.

Outputs:
  - App/Resources/Games/WaterPaint/{brush_dip,water_stroke,water_dab,reveal_bloom}.wav
  - App/Resources/Games/WindowFog/{glass_touch,fog_wipe,glass_dab,bead_drip,breath_fog}.wav

CI (build-ipa.yml) automatically converts these WAVs to CAF IMA4@22050.
"""
import math
import random
import struct
import wave
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WP_OUT = ROOT / "App/Resources/Games/WaterPaint"
WF_OUT = ROOT / "App/Resources/Games/WindowFog"
SR = 22050


def make_noise(n: int, seed: int) -> list[float]:
    rng = random.Random(seed)
    return [rng.uniform(-1.0, 1.0) for _ in range(n)]


def lowpass(xs: list[float], alpha: float) -> list[float]:
    out = [0.0] * len(xs)
    s = 0.0
    for i, v in enumerate(xs):
        s += alpha * (v - s)
        out[i] = s
    return out


def highpass(xs: list[float], alpha: float) -> list[float]:
    lp = lowpass(xs, alpha)
    return [a - b for a, b in zip(xs, lp)]


def bandpass(xs: list[float], lo: float, hi: float) -> list[float]:
    return lowpass(highpass(xs, lo), hi)


def write_wav(path: Path, samples: list[float], gain: float = 0.72):
    path.parent.mkdir(parents=True, exist_ok=True)
    peak = max((abs(s) for s in samples), default=1e-9)
    if peak < 1e-9:
        peak = 1.0
    scale = (32767.0 * gain) / peak
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        raw = bytearray()
        for s in samples:
            v = max(-32767, min(32767, int(round(s * scale))))
            raw += struct.pack("<h", v)
        wf.writeframes(bytes(raw))
    print(f"  wrote {path.relative_to(ROOT)} ({path.stat().st_size // 1024} KB, {len(samples)/SR:.2f}s)")


def env_ad(i: int, n: int, attack_s: float, decay_s: float) -> float:
    t = i / SR
    a = min(1.0, t / max(attack_s, 1e-4))
    d = math.exp(-max(0.0, t - attack_s) / max(decay_s, 1e-4))
    tail = min(1.0, (n - 1 - i) / max(1.0, 0.015 * SR))
    return a * d * tail


# ---- WATER PAINT FOLEY (soft wet bristles, watercolor bloom, liquid droplets) ----

def synth_brush_dip() -> list[float]:
    n = int(SR * 0.13)
    nz = bandpass(make_noise(n, 101), 0.08, 0.28)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 310.0 + 420.0 * min(1.0, t / 0.085)
        phase += math.tau * freq / SR
        e = env_ad(i, n, 0.008, 0.036)
        out.append((0.68 * math.sin(phase) + 0.32 * nz[i]) * e)
    return out


def synth_water_stroke() -> list[float]:
    n = int(SR * 0.40)
    nz = bandpass(make_noise(n, 102), 0.05, 0.24)
    shimmer = bandpass(make_noise(n, 103), 0.22, 0.55)
    out = []
    for i in range(n):
        t = i / SR
        swell = math.sin(math.pi * min(1.0, t / 0.40)) ** 0.75
        ripple = 0.78 + 0.22 * math.sin(math.tau * 7.5 * t)
        out.append((0.76 * nz[i] + 0.24 * shimmer[i]) * swell * ripple)
    return out


def synth_water_dab() -> list[float]:
    n = int(SR * 0.14)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 440.0 + 340.0 * (t / 0.14) ** 0.7
        phase += math.tau * freq / SR
        e = env_ad(i, n, 0.005, 0.042)
        out.append((0.82 * math.sin(phase) + 0.18 * math.sin(2.0 * phase)) * e)
    return out


def synth_reveal_bloom() -> list[float]:
    n = int(SR * 0.90)
    notes = [(0.00, 523.25), (0.09, 659.25), (0.18, 783.99), (0.28, 1046.50), (0.40, 1318.51)]
    out = [0.0] * n
    for start_s, freq in notes:
        s0 = int(start_s * SR)
        for i in range(s0, n):
            t = (i - s0) / SR
            e = min(1.0, t / 0.012) * math.exp(-t / 0.24)
            tone = (
                0.70 * math.sin(math.tau * freq * t)
                + 0.22 * math.sin(math.tau * freq * 2.0 * t) * math.exp(-t / 0.10)
                + 0.08 * math.sin(math.tau * freq * 3.0 * t) * math.exp(-t / 0.06)
            )
            out[i] += tone * e * 0.45
    # Add soft watery sparkle wash under the arpeggio
    nz = bandpass(make_noise(n, 104), 0.18, 0.45)
    for i in range(n):
        t = i / SR
        out[i] += 0.12 * nz[i] * math.sin(math.pi * t / 0.90)
    return out


# ---- WINDOW FOG FOLEY (cool damp glass touch, soft squeak wipe, bead drip, warm breath) ----

def synth_glass_touch() -> list[float]:
    n = int(SR * 0.09)
    nz = bandpass(make_noise(n, 201), 0.18, 0.48)
    out = []
    for i in range(n):
        t = i / SR
        e = env_ad(i, n, 0.004, 0.022)
        ping = math.sin(math.tau * 980.0 * t) * math.exp(-t / 0.016)
        out.append((0.55 * ping + 0.45 * nz[i]) * e)
    return out


def synth_fog_wipe() -> list[float]:
    n = int(SR * 0.36)
    nz = bandpass(make_noise(n, 202), 0.12, 0.34)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        swell = math.sin(math.pi * t / 0.36) ** 0.85
        # Gentle, warm rubbery-glass squeak glide (soft, never shrill!)
        freq = 620.0 + 160.0 * math.sin(math.pi * t / 0.36) + 35.0 * math.sin(math.tau * 11.0 * t)
        phase += math.tau * freq / SR
        squeak = 0.22 * math.sin(phase) * (math.sin(math.pi * t / 0.36) ** 1.6)
        out.append((0.68 * nz[i] + squeak) * swell)
    return out


def synth_glass_dab() -> list[float]:
    n = int(SR * 0.11)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        freq = 760.0 - 210.0 * (t / 0.11)
        phase += math.tau * freq / SR
        e = env_ad(i, n, 0.004, 0.028)
        out.append(math.sin(phase) * e)
    return out


def synth_bead_drip() -> list[float]:
    n = int(SR * 0.17)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        # Classic crystalline single water droplet pitch bend up
        freq = 540.0 + 780.0 * (min(1.0, t / 0.11) ** 1.4)
        phase += math.tau * freq / SR
        e = env_ad(i, n, 0.004, 0.040)
        out.append((0.88 * math.sin(phase) + 0.12 * math.sin(2.0 * phase)) * e)
    return out


def synth_breath_fog() -> list[float]:
    n = int(SR * 0.62)
    low = bandpass(make_noise(n, 205), 0.03, 0.14)
    mid = bandpass(make_noise(n, 206), 0.10, 0.28)
    out = []
    for i in range(n):
        t = i / SR
        # Warm soft "haaaah" breathy swell on cool glass
        swell = (min(1.0, t / 0.14) ** 0.9) * math.exp(-max(0.0, t - 0.18) / 0.22)
        tail = min(1.0, (n - 1 - i) / (0.04 * SR))
        out.append((0.62 * low[i] + 0.38 * mid[i]) * swell * tail)
    return out


def main():
    write_wav(WP_OUT / "brush_dip.wav", synth_brush_dip(), gain=0.68)
    write_wav(WP_OUT / "water_stroke.wav", synth_water_stroke(), gain=0.62)
    write_wav(WP_OUT / "water_dab.wav", synth_water_dab(), gain=0.68)
    write_wav(WP_OUT / "reveal_bloom.wav", synth_reveal_bloom(), gain=0.76)

    write_wav(WF_OUT / "glass_touch.wav", synth_glass_touch(), gain=0.64)
    write_wav(WF_OUT / "fog_wipe.wav", synth_fog_wipe(), gain=0.60)
    write_wav(WF_OUT / "glass_dab.wav", synth_glass_dab(), gain=0.64)
    write_wav(WF_OUT / "bead_drip.wav", synth_bead_drip(), gain=0.72)
    write_wav(WF_OUT / "breath_fog.wav", synth_breath_fog(), gain=0.66)


if __name__ == "__main__":
    main()
