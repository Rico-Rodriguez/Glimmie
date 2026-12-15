#!/usr/bin/env python3
"""Synthesizes tactile Unpacking-specific foley WAVs into App/Resources/Games/Tidy/.

Pure Python standard library (zero external dependencies).
Preserves every existing Classic Tidy WAV and calm.m4a untouched.
Run from repo root: python3 tools/unpacking/build_sounds.py
"""
import math
import os
import random
import struct
import wave

SR = 44100
OUT = "App/Resources/Games/Tidy"
os.makedirs(OUT, exist_ok=True)
rng = random.Random(2026)


def t_(dur):
    n = int(SR * dur)
    return [i / SR for i in range(n)]


def env_val(t, attack, decay):
    att = min(1.0, t / max(attack, 1e-4))
    dec = math.exp(-max(0.0, t - attack) / decay)
    return att * dec


def noise(dur):
    return [rng.uniform(-1.0, 1.0) for _ in range(int(SR * dur))]


def lowpass(x, alpha):
    y = []
    s = 0.0
    for v in x:
        s += alpha * (v - s)
        y.append(s)
    return y


def highpass(x, alpha):
    lp = lowpass(x, alpha)
    return [a - b for a, b in zip(x, lp)]


def bandpass(x, lo_alpha, hi_alpha):
    return lowpass(highpass(x, lo_alpha), hi_alpha)


def sweep(ts, f0, f1, dur):
    out = []
    phase = 0.0
    inv_dur = 1.0 / max(dur, 1e-4)
    two_pi_sr = 2.0 * math.pi / SR
    for t in ts:
        f = f0 + (f1 - f0) * min(1.0, t * inv_dur)
        phase += f * two_pi_sr
        out.append(math.sin(phase))
    return out


def partials(ts, f, parts):
    out = [0.0] * len(ts)
    for ratio, amp, dec in parts:
        w = 2.0 * math.pi * f * ratio
        inv_dec = 1.0 / dec
        for i, t in enumerate(ts):
            out[i] += amp * math.sin(w * t) * math.exp(-t * inv_dec)
    return out


def write_wav(name, x, gain=0.72):
    peak = max(1e-9, max(abs(v) for v in x))
    scale = gain / peak
    xs = [v * scale for v in x]
    fade = min(len(xs) // 6, int(SR * 0.005))
    if fade > 1:
        for i in range(fade):
            k = i / (fade - 1)
            xs[i] *= k
            xs[-1 - i] *= k
    pcm = [int(max(-0.96, min(0.96, v)) * 32767) for v in xs]
    path = os.path.join(OUT, f"{name}.wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(struct.pack(f"<{len(pcm)}h", *pcm))
    return path, max(abs(v) for v in pcm)


def main():
    results = []

    # 1. tape_peel: crisp adhesive fiber rip + gentle rising papery zip
    dur = 0.34
    ts = t_(dur)
    raw = noise(dur)
    rb = bandpass(raw, 0.08, 0.42)
    hi = highpass(raw, 0.32)
    snap_ts = [max(0.0, t - 0.25) for t in ts]
    snap_sw = sweep(snap_ts, 1200.0, 520.0, 0.04)
    tape = []
    for i, t in enumerate(ts):
        u = min(1.0, max(0.0, t / dur))
        rip_mod = 0.55 + 0.45 * math.sin(2.0 * math.pi * (48.0 + 70.0 * u) * t)
        body_env = (math.sin(math.pi * u) ** 0.75) * math.exp(-max(0.0, t - 0.22) / 0.06)
        v = (0.75 * rb[i] * rip_mod + 0.35 * hi[i] * (0.35 + 0.65 * u)) * body_env
        if t >= 0.25:
            v += snap_sw[i] * env_val(t - 0.25, 0.002, 0.018) * 0.25
        tape.append(v)
    results.append(write_wav("tape_peel", tape, gain=0.66))

    # 2. box_flap: hollow warm cardboard flap creak & open spring pop
    dur = 0.24
    ts = t_(dur)
    sw = sweep(ts, 240.0, 118.0, 0.09)
    hr = partials(ts, 310.0, [(1.0, 0.5, 0.045), (1.62, 0.32, 0.03), (2.4, 0.18, 0.02)])
    fb = bandpass(noise(dur), 0.04, 0.22)
    flap = [
        sw[i] * env_val(t, 0.004, 0.055) * 0.85
        + hr[i] * env_val(t, 0.003, 0.09)
        + fb[i] * env_val(t, 0.012, 0.065) * 0.55
        for i, t in enumerate(ts)
    ]
    results.append(write_wav("box_flap", flap, gain=0.70))

    # 3. tissue_rustle: soft airy crinkling packing tissue paper as item lifts out
    dur = 0.28
    ts = t_(dur)
    r1 = bandpass(noise(dur), 0.14, 0.52)
    r2 = bandpass(noise(dur), 0.05, 0.25)
    tissue = []
    for i, t in enumerate(ts):
        u = min(1.0, max(0.0, t / dur))
        lfo = 0.45 + 0.55 * abs(math.sin(2.0 * math.pi * 19.0 * t + 0.4 * math.sin(2.0 * math.pi * 6.0 * t)))
        soft = math.sin(math.pi * u) ** 1.2
        tissue.append((r1[i] * lfo + r2[i] * 0.35) * soft)
    results.append(write_wav("tissue_rustle", tissue, gain=0.56))

    # 4. suitcase_latch: charming twin brass clasp click + soft leather lid sigh
    dur = 0.26
    ts = t_(dur)
    out = [0.0] * len(ts)
    for offset, pitch in ((0.0, 2150.0), (0.075, 2420.0)):
        idx = int(offset * SR)
        tt = ts[: len(ts) - idx]
        clasp = partials(tt, pitch, [(1.0, 1.0, 0.028), (1.58, 0.55, 0.018), (2.8, 0.3, 0.012)])
        hi_n = highpass(noise(len(tt) / SR), 0.28)
        for j, t in enumerate(tt):
            c = clasp[j] + 0.35 * hi_n[j] * env_val(t, 0.0005, 0.006)
            out[idx + j] += c * env_val(t, 0.001, 0.06) * 0.75
    lid_n = bandpass(noise(dur), 0.03, 0.16)
    for i, t in enumerate(ts):
        if t >= 0.10:
            out[i] += lid_n[i] * env_val(t - 0.10, 0.015, 0.07) * 0.4
    results.append(write_wav("suitcase_latch", out, gain=0.66))

    # 5. box_fold: satisfying flat cardboard tuck + delicate marimba twinkle
    dur = 0.38
    ts = t_(dur)
    sw = sweep(ts, 280.0, 140.0, 0.08)
    bn = bandpass(noise(dur), 0.04, 0.24)
    out = [
        sw[i] * env_val(t, 0.005, 0.05) * 0.65 + bn[i] * env_val(t, 0.008, 0.06) * 0.42
        for i, t in enumerate(ts)
    ]
    for offset, freq, dec in ((0.08, 1046.5, 0.18), (0.15, 1318.5, 0.20)):
        idx = int(offset * SR)
        tt = ts[: len(ts) - idx]
        tw = partials(tt, freq, [(1.0, 0.5, 0.14), (2.0, 0.2, 0.08)])
        for j, t in enumerate(tt):
            out[idx + j] += tw[j] * env_val(t, 0.003, dec) * 0.45
    results.append(write_wav("box_fold", out, gain=0.66))

    # 6. bounce_gentle: cozy, warm wooden-pillow gentle bounce (forgiving, never harsh!)
    dur = 0.22
    ts = t_(dur)
    sw = sweep(ts, 310.0, 440.0, 0.11)
    sub = partials(ts, 220.0, [(1.0, 0.6, 0.06), (2.0, 0.18, 0.03)])
    bounce = [
        sw[i] * env_val(t, 0.008, 0.075) * 0.72 + sub[i] * env_val(t, 0.005, 0.08)
        for i, t in enumerate(ts)
    ]
    results.append(write_wav("bounce_gentle", bounce, gain=0.54))

    # 7. wardrobe_open: warm oak cabinet brass catch click + gentle wooden hinge swing
    dur = 0.30
    ts = t_(dur)
    catch_p = partials(ts, 1680.0, [(1.0, 0.85, 0.022), (1.48, 0.42, 0.015)])
    knock_sw = sweep(ts, 260.0, 145.0, 0.065)
    swing_ts = [max(0.0, t - 0.055) for t in ts]
    hinge_sw = sweep(swing_ts, 390.0, 520.0, 0.18)
    air_n = bandpass(noise(dur), 0.03, 0.18)
    ward = []
    for i, t in enumerate(ts):
        v = (
            catch_p[i] * env_val(t, 0.001, 0.032) * 0.58
            + knock_sw[i] * env_val(t, 0.003, 0.042) * 0.68
        )
        if t >= 0.055:
            v += hinge_sw[i] * env_val(t - 0.055, 0.02, 0.12) * 0.24
        if t >= 0.04:
            v += air_n[i] * env_val(t - 0.04, 0.025, 0.12) * 0.36
        ward.append(v)
    results.append(write_wav("wardrobe_open", ward, gain=0.66))

    for path, peak in results:
        print(f"wrote {path} (peak {peak}/32767)")


if __name__ == "__main__":
    main()
