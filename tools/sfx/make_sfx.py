"""Glimmie SFX pass (Dec 15, 2026): layered-synthesis replacement sounds.

Run:  python3 tools/sfx/make_sfx.py
Deps: python3 + numpy only. Deterministic (seeded) — same output every run.

Design rules (toddler-safe):
  * 22050 Hz mono 16-bit WAV, matching the existing game-folder assets.
  * Every clip is low-passed (smooth FFT rolloff above ~5.5 kHz) so there
    are no harsh highs; peaks are capped per-slot to the loudness contract
    the Swift players already assume (Puffy bundled peaks stay in the
    documented 0.18-0.30 band; see PuffyStickerSound.swift).
  * Layered synthesis only: filtered-noise beds + resonant chirps/bells +
    transient clicks. No bare sine beeps.

Outputs:
  In place (same filenames the code already loads):
    App/Resources/Games/PuffyStickers/puffy_{peel,pop,stick,restock}_*.wav,
    puffy_squish.wav, puffy_sheet_flip.wav
    App/Resources/Games/WindowFog/{fog_wipe,bead_drip,breath_fog}.wav
    App/Resources/Games/Home/home_picker.wav
  New (bundled via the Games folder resource, not yet wired in code):
    App/Resources/Games/PuffyStickers/puffy_princess_snap.wav
    App/Resources/Games/BubbleGarden/bubble_pop_{0..4}.wav, bubble_sparkle.wav
"""
import math, os, struct, wave
import numpy as np

SR = 22050
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
PUFFY = os.path.join(ROOT, "App/Resources/Games/PuffyStickers")
FOG = os.path.join(ROOT, "App/Resources/Games/WindowFog")
HOME = os.path.join(ROOT, "App/Resources/Games/Home")
BUBBLE = os.path.join(ROOT, "App/Resources/Games/BubbleGarden")
for d in (PUFFY, FOG, HOME, BUBBLE):
    os.makedirs(d, exist_ok=True)

# ---------------------------------------------------------------- helpers
def fft_shape(x, fn):
    """Apply a smooth frequency-domain response fn(freqs)->gain."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X * fn(f), len(x))

def lowpass(x, fc=5500.0):
    return fft_shape(x, lambda f: 1.0 / np.sqrt(1.0 + (f / fc) ** 4))

def bandpass(x, lo, hi):
    return fft_shape(x, lambda f: (f > lo) * 1.0 / np.sqrt(1.0 + (np.maximum(f, 1) / hi) ** 4)
                     * 1.0 / np.sqrt(1.0 + (lo / np.maximum(f, 1)) ** 4))

def noise(rng, n):
    return rng.uniform(-1.0, 1.0, n)

def chirp(f0, f1, dur, curve="exp"):
    n = int(SR * dur)
    t = np.arange(n) / SR
    if curve == "exp":
        f = f0 * (f1 / f0) ** (t / dur)
    else:
        f = f0 + (f1 - f0) * (t / dur)
    phase = 2 * math.pi * np.cumsum(f) / SR
    return np.sin(phase), t

def bell(freq, dur, decay, partials=((1.0, 1.0), (2.76, 0.28), (5.40, 0.07))):
    n = int(SR * dur)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for mult, amp in partials:
        out += amp * np.sin(2 * math.pi * freq * mult * t) * np.exp(-t * decay / mult)
    return out

def adsr_env(n, attack=0.004, release=0.03):
    env = np.ones(n)
    a = max(1, int(SR * attack)); r = max(1, int(SR * release))
    env[:a] = np.linspace(0, 1, a)
    env[-r:] *= np.linspace(1, 0, r)
    return env

def place(dst, src, at_s):
    i = int(at_s * SR)
    end = min(len(dst), i + len(src))
    if end > i:
        dst[i:end] += src[:end - i]
    return dst

def finish(x, peak, dur):
    """Soft-limit, toddler lowpass, normalize to peak, edge fades, quantize."""
    x = np.tanh(x * 1.15) / np.tanh(1.15)
    x = lowpass(x, 5500.0)
    n = int(SR * dur)
    x = x[:n] if len(x) >= n else np.pad(x, (0, n - len(x)))
    p = np.max(np.abs(x))
    if p > 1e-9:
        x = x * (peak / p)
    x = x * adsr_env(len(x), 0.003, 0.025)
    return np.clip(x, -1, 1)

def write(folder, name, x):
    pcm = (x * 32767).astype(np.int16)
    path = os.path.join(folder, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("wrote", os.path.relpath(path, ROOT), f"{len(pcm)/SR:.2f}s peak {np.max(np.abs(x)):.3f}")

# ---------------------------------------------------------------- puffy
def peel(seed, tune):
    rng = np.random.default_rng(seed)
    dur = 0.35
    n = int(SR * dur)
    t = np.arange(n) / SR
    # Bed: warm band-limited rub whose centre rises slightly as the sticker lifts.
    bed = bandpass(noise(rng, n), 380, 2400) * (0.55 + 0.45 * np.sin(math.pi * t / dur))
    # Tack grains: many tiny banded bursts, thinning out toward the release.
    grains = np.zeros(n)
    pos = 0.004
    while pos < dur - 0.05:
        gl = rng.uniform(0.003, 0.009)
        gn = int(SR * gl)
        centre = rng.uniform(850, 2300) * tune
        burst = bandpass(noise(rng, gn + 512), centre * 0.6, centre * 1.5)[:gn]
        burst *= np.exp(-np.arange(gn) / (SR * 0.0022)) * rng.uniform(0.5, 1.0)
        grains = place(grains, burst, pos)
        pos += rng.uniform(0.006, 0.020) * (1.15 - 0.55 * pos / dur)
    # A soft low body so the peel does not read as pure hiss.
    body, _ = chirp(210 * tune, 150 * tune, dur)
    body *= 0.16 * np.sin(math.pi * t / dur)
    return finish(bed * 0.85 + grains * 1.15 + body, 0.24, dur)

def release_pop(seed, tune):
    rng = np.random.default_rng(seed)
    dur = 0.13
    n = int(SR * dur)
    # Suction: quick downward chirp, then the lip lets go with a click + blip up.
    suc, _ = chirp(520 * tune, 190 * tune, 0.045)
    suc *= np.linspace(0.3, 1.0, len(suc)) * 0.55
    blip, _ = chirp(300 * tune, 640 * tune, 0.07)
    blip *= np.exp(-np.arange(len(blip)) / (SR * 0.016)) * 0.8
    click = bandpass(noise(rng, int(SR * 0.006)), 900, 4200) * np.exp(-np.arange(int(SR * 0.006)) / (SR * 0.0012))
    out = np.zeros(n)
    out = place(out, suc, 0.0); out = place(out, blip, 0.045); out = place(out, click * 0.9, 0.045)
    return finish(out, 0.23, dur)

def stick_pop(seed, tune):
    rng = np.random.default_rng(seed)
    dur = 0.20
    n = int(SR * dur)
    thump, t = chirp(265 * tune, 96 * tune, dur)
    thump *= np.exp(-t * 16) * 0.95
    pad, t2 = chirp(150 * tune, 110 * tune, dur)  # soft body under the thump
    pad *= np.exp(-t2 * 22) * 0.4
    click = bandpass(noise(rng, int(SR * 0.005)), 700, 3800) * np.exp(-np.arange(int(SR * 0.005)) / (SR * 0.001))
    air = lowpass(noise(rng, n), 700) * np.exp(-np.arange(n) / (SR * 0.03)) * 0.25
    out = thump + pad + air
    out = place(out, click * 0.7, 0.0)
    return finish(out, 0.29, dur)

def restock(seed):
    rng = np.random.default_rng(seed)
    dur = 0.22
    n = int(SR * dur)
    t = np.arange(n) / SR
    paper = bandpass(noise(rng, n), 750, 2900)
    swells = 0.35 + 0.65 * np.abs(np.sin(math.pi * 2.6 * t / dur + 0.4)) ** 1.5
    settle, _ = chirp(190, 150, 0.07)
    settle *= np.exp(-np.arange(len(settle)) / (SR * 0.02)) * 0.3
    out = place(paper * swells * 0.9, settle, 0.13)
    return finish(out, 0.21, dur)

def squish():
    dur = 0.16
    n = int(SR * dur)
    blip, t = chirp(430, 175, dur)
    blip *= np.exp(-t * 11) * 0.85
    body, _ = chirp(95, 70, dur)
    body *= np.exp(-t * 13) * 0.5
    rng = np.random.default_rng(41)
    air = lowpass(noise(rng, n), 500) * np.exp(-np.arange(n) / (SR * 0.025)) * 0.2
    return finish(blip + body + air, 0.24, dur)

def sheet_flip():
    rng = np.random.default_rng(97)
    dur = 0.18
    n = int(SR * dur)
    t = np.arange(n) / SR
    sweep = bandpass(noise(rng, n), 550, 2100) * np.sin(math.pi * t / dur) ** 1.4
    edge = bandpass(noise(rng, int(SR * 0.012)), 1000, 3400) * 0.5
    out = place(sweep, edge, dur - 0.03)
    return finish(out, 0.19, dur)

def princess_snap():
    dur = 0.50
    out = np.zeros(int(SR * dur))
    out = place(out, bell(1318.51, 0.34, 13) * 0.75, 0.0)    # E6
    out = place(out, bell(1760.00, 0.36, 12) * 0.65, 0.075)  # A6
    out = place(out, bell(659.25, 0.30, 16) * 0.22, 0.0)     # warm E5 body
    return finish(out, 0.22, dur)

# ---------------------------------------------------------------- bubble
LADDER = [659.25, 783.99, 880.00, 1046.50, 1174.66]  # first 5 of BubbleGardenSound.pentatonicLadder
def bubble_pop(freq, seed):
    rng = np.random.default_rng(seed)
    dur = 0.16
    n = int(SR * dur)
    burst, t = chirp(freq * 1.55, freq * 0.82, dur)
    burst *= np.exp(-t * 26) * 0.9
    harm = np.sin(2 * math.pi * freq * 2.02 * t) * np.exp(-t * 40) * 0.22
    click = bandpass(noise(rng, int(SR * 0.004)), freq, freq * 3.2) * np.exp(-np.arange(int(SR * 0.004)) / (SR * 0.0009))
    out = burst + harm
    out = place(out, click * 0.8, 0.0)
    return finish(out, 0.32, dur)

def bubble_sparkle():
    dur = 0.60
    out = np.zeros(int(SR * dur))
    for i, f in enumerate([1318.51, 1567.98, 1760.00, 2093.00]):
        out = place(out, bell(f, 0.30, 15) * (0.5 - i * 0.06), i * 0.055)
    rng = np.random.default_rng(7)
    shimmer = bandpass(noise(rng, len(out)), 2600, 5200) * 0.10 * np.sin(math.pi * np.arange(len(out)) / len(out))
    return finish(out + shimmer, 0.22, dur)

# ---------------------------------------------------------------- fog
def fog_squeak(seed):
    rng = np.random.default_rng(seed)
    dur = 0.30
    n = int(SR * dur)
    t = np.arange(n) / SR
    # Narrow-band stick-slip sweep: sine with vibrato + a thin noise band on top.
    f = 1450 - 480 * (t / dur) + 55 * np.sin(2 * math.pi * 23 * t)
    tone_ = np.sin(2 * math.pi * np.cumsum(f) / SR) * 0.6
    band = bandpass(noise(rng, n), 900, 2100) * 0.5
    env = (np.sin(math.pi * t / dur) ** 1.2) * (0.75 + 0.25 * np.sin(2 * math.pi * 7 * t))
    return finish((tone_ + band) * env, 0.42, dur)

def droplet_plip(seed):
    rng = np.random.default_rng(seed)
    dur = 0.20
    n = int(SR * dur)
    drop, t = chirp(1150, 620, dur)
    drop *= np.exp(-t * 19) * 0.9
    ring = bell(2349, 0.16, 26) * 0.18  # faint crystalline ring (D7 partial, kept low)
    out = place(drop.copy(), ring, 0.0)
    return finish(out, 0.50, dur)

def mist_shimmer(seed):
    rng = np.random.default_rng(seed)
    dur = 0.62
    n = int(SR * dur)
    t = np.arange(n) / SR
    mist = bandpass(noise(rng, n), 500, 2600)
    swell = np.sin(math.pi * t / dur) ** 1.6
    return finish(mist * swell * 0.9, 0.40, dur)

# ---------------------------------------------------------------- home
def home_tap():
    rng = np.random.default_rng(3)
    dur = 0.12
    n = int(SR * dur)
    t = np.arange(n) / SR
    knock = np.sin(2 * math.pi * 830 * t) * np.exp(-t * 55) * 0.85
    knock += np.sin(2 * math.pi * 2240 * t) * np.exp(-t * 95) * 0.28
    click = bandpass(noise(rng, int(SR * 0.004)), 900, 3600) * np.exp(-np.arange(int(SR * 0.004)) / (SR * 0.001))
    out = place(knock, click * 0.6, 0.0)
    return finish(out, 0.24, dur)

# ---------------------------------------------------------------- main
if __name__ == "__main__":
    for i, (seed, tune) in enumerate([(11, 1.0), (23, 0.94), (37, 1.06)]):
        write(PUFFY, f"puffy_peel_{i}", peel(seed, tune))
        write(PUFFY, f"puffy_pop_{i}", release_pop(seed + 100, tune))
        write(PUFFY, f"puffy_stick_{i}", stick_pop(seed + 200, tune))
        write(PUFFY, f"puffy_restock_{i}", restock(seed + 300))
    write(PUFFY, "puffy_squish", squish())
    write(PUFFY, "puffy_sheet_flip", sheet_flip())
    write(PUFFY, "puffy_princess_snap", princess_snap())
    for i, f in enumerate(LADDER):
        write(BUBBLE, f"bubble_pop_{i}", bubble_pop(f, 500 + i))
    write(BUBBLE, "bubble_sparkle", bubble_sparkle())
    write(FOG, "fog_wipe", fog_squeak(61))
    write(FOG, "bead_drip", droplet_plip(71))
    write(FOG, "breath_fog", mist_shimmer(83))
    write(HOME, "home_picker", home_tap())
    print("done")
