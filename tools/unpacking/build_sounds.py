#!/usr/bin/env python3
"""Synthesizes tactile Unpacking-specific foley WAVs into App/Resources/Games/Tidy/.

Preserves every existing Classic Tidy WAV and calm.m4a untouched.
Run from repo root: python3 tools/unpacking/build_sounds.py
"""
import os
import wave
import numpy as np

SR = 44100
OUT = "App/Resources/Games/Tidy"
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(2026)


def t_(dur):
    return np.arange(int(SR * dur)) / SR


def env(t, attack, decay):
    return np.minimum(1.0, t / max(attack, 1e-4)) * np.exp(-np.maximum(0.0, t - attack) / decay)


def noise(dur):
    return rng.uniform(-1.0, 1.0, int(SR * dur))


def lowpass(x, alpha):
    y = np.empty_like(x)
    s = 0.0
    for i, v in enumerate(x):
        s += alpha * (v - s)
        y[i] = s
    return y


def highpass(x, alpha):
    return x - lowpass(x, alpha)


def bandpass(x, lo_alpha, hi_alpha):
    return lowpass(highpass(x, lo_alpha), hi_alpha)


def sweep(t, f0, f1, dur):
    f = f0 + (f1 - f0) * np.minimum(1.0, t / max(dur, 1e-4))
    return np.sin(2.0 * np.pi * np.cumsum(f) / SR)


def partials(t, f, parts):
    out = np.zeros_like(t)
    for ratio, amp, dec in parts:
        out += amp * np.sin(2.0 * np.pi * f * ratio * t) * np.exp(-t / dec)
    return out


def write_wav(name, x, gain=0.72):
    x = np.asarray(x, dtype=np.float64)
    peak = max(1e-9, float(np.abs(x).max()))
    x = (x / peak) * gain
    fade = min(len(x) // 6, int(SR * 0.005))
    if fade > 1:
        x[:fade] *= np.linspace(0.0, 1.0, fade)
        x[-fade:] *= np.linspace(1.0, 0.0, fade)
    pcm = (np.clip(x, -0.96, 0.96) * 32767).astype("<i2")
    path = os.path.join(OUT, f"{name}.wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    return path, int(np.abs(pcm).max())


def main():
    results = []

    # 1. tape_peel: crisp adhesive fiber rip + gentle rising papery zip
    dur = 0.34
    t = t_(dur)
    raw = noise(dur)
    # Fine adhesive micro-rips (rapid amplitude modulation) + papery band
    rip_mod = 0.55 + 0.45 * np.sin(2 * np.pi * (48 + 70 * (t / dur)) * t)
    rip_band = bandpass(raw, 0.08, 0.42) * rip_mod
    crisp_hi = highpass(raw, 0.32) * (0.35 + 0.65 * (t / dur))
    body_env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 0.75 * np.exp(-np.maximum(0, t - 0.22) / 0.06)
    tape = (0.75 * rip_band + 0.35 * crisp_hi) * body_env
    # Tiny clean snap at the very end when tape frees
    snap_t = np.maximum(0.0, t - 0.25)
    snap = (t >= 0.25) * sweep(snap_t, 1200, 520, 0.04) * env(snap_t, 0.002, 0.018) * 0.25
    results.append(write_wav("tape_peel", tape + snap, gain=0.66))

    # 2. box_flap: hollow warm cardboard flap creak & open spring pop
    dur = 0.24
    t = t_(dur)
    cardboard_thump = sweep(t, 240, 118, 0.09) * env(t, 0.004, 0.055) * 0.85
    hollow_res = partials(t, 310, [(1.0, 0.5, 0.045), (1.62, 0.32, 0.03), (2.4, 0.18, 0.02)]) * env(t, 0.003, 0.09)
    flap_brush = bandpass(noise(dur), 0.04, 0.22) * env(t, 0.012, 0.065) * 0.55
    results.append(write_wav("box_flap", cardboard_thump + hollow_res + flap_brush, gain=0.70))

    # 3. tissue_rustle: soft airy crinkling packing tissue paper as item lifts out
    dur = 0.28
    t = t_(dur)
    raw = noise(dur)
    crinkle_lfo = (0.45 + 0.55 * np.abs(np.sin(2 * np.pi * 19 * t + 0.4 * np.sin(2 * np.pi * 6 * t))))
    rustle = bandpass(raw, 0.14, 0.52) * crinkle_lfo
    airy = bandpass(noise(dur), 0.05, 0.25) * 0.35
    soft_env = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.2
    results.append(write_wav("tissue_rustle", (rustle + airy) * soft_env, gain=0.56))

    # 4. suitcase_latch: charming twin brass clasp click + soft leather lid sigh
    dur = 0.26
    t = t_(dur)
    out = np.zeros_like(t)
    for offset, pitch in ((0.0, 2150.0), (0.075, 2420.0)):
        idx = int(offset * SR)
        tt = t[: len(t) - idx]
        clasp = partials(tt, pitch, [(1.0, 1.0, 0.028), (1.58, 0.55, 0.018), (2.8, 0.3, 0.012)])
        clasp += 0.35 * highpass(noise(len(tt) / SR), 0.28) * env(tt, 0.0005, 0.006)
        out[idx:] += clasp * env(tt, 0.001, 0.06) * 0.75
    lid_whoosh = bandpass(noise(dur), 0.03, 0.16) * (t >= 0.10) * env(np.maximum(0, t - 0.10), 0.015, 0.07) * 0.4
    results.append(write_wav("suitcase_latch", out + lid_whoosh, gain=0.66))

    # 5. box_fold: satisfying flat cardboard tuck + delicate marimba twinkle
    dur = 0.38
    t = t_(dur)
    tuck = sweep(t, 280, 140, 0.08) * env(t, 0.005, 0.05) * 0.65
    tuck += bandpass(noise(dur), 0.04, 0.24) * env(t, 0.008, 0.06) * 0.42
    idx = int(0.08 * SR)
    tt = t[: len(t) - idx]
    twinkle = partials(tt, 1046.5, [(1.0, 0.5, 0.14), (2.0, 0.2, 0.08)]) * env(tt, 0.003, 0.18)
    idx2 = int(0.15 * SR)
    tt2 = t[: len(t) - idx2]
    twinkle2 = partials(tt2, 1318.5, [(1.0, 0.45, 0.16), (2.0, 0.18, 0.09)]) * env(tt2, 0.003, 0.20)
    out = tuck.copy()
    out[idx:] += twinkle * 0.45
    out[idx2:] += twinkle2 * 0.45
    results.append(write_wav("box_fold", out, gain=0.66))

    # 6. bounce_gentle: cozy, warm wooden-pillow gentle bounce (forgiving, never harsh!)
    dur = 0.22
    t = t_(dur)
    soft_boop = sweep(t, 310, 440, 0.11) * env(t, 0.008, 0.075) * 0.72
    warm_sub = partials(t, 220, [(1.0, 0.6, 0.06), (2.0, 0.18, 0.03)]) * env(t, 0.005, 0.08)
    results.append(write_wav("bounce_gentle", soft_boop + warm_sub, gain=0.54))

    for path, peak in results:
        print(f"wrote {path} (peak {peak}/32767)")


if __name__ == "__main__":
    main()
