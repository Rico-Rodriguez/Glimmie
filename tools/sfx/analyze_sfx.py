"""Measure Glimmie SFX WAVs: duration, peak/RMS loudness, spectral shape.

Usage:
  python3 tools/sfx/analyze_sfx.py <dir> [<dir> ...] [--svg out.svg]

Spectral centroid and the >6 kHz energy share are the harshness proxy used
in place of a listening check: high centroid + high HF share = thin/harsh.
Requires numpy only.
"""
import math, os, sys, wave
import numpy as np

def load(path):
    w = wave.open(path)
    n, sr, ch = w.getnframes(), w.getframerate(), w.getnchannels()
    raw = w.readframes(n); w.close()
    x = np.frombuffer(raw, dtype=np.int16).astype(np.float64) / 32768.0
    if ch > 1:
        x = x.reshape(-1, ch)[:, 0]
    return x, sr

def stats(x, sr):
    peak = float(np.max(np.abs(x))) if len(x) else 0.0
    rms = float(np.sqrt(np.mean(x * x))) if len(x) else 0.0
    X = np.abs(np.fft.rfft(x * np.hanning(len(x)))) if len(x) else np.array([0.0])
    f = np.fft.rfftfreq(len(x), 1 / sr) if len(x) else np.array([0.0])
    tot = X.sum()
    cent = float((f * X).sum() / tot) if tot > 0 else 0.0
    hf = float(X[f > 6000].sum() / tot) if tot > 0 else 0.0
    db = lambda v: f"{20*math.log10(v):.1f}" if v > 1e-9 else "-inf"
    return peak, db(peak), db(rms), cent, hf

def spectrogram_svg(x, sr, width=260, height=64):
    # 90 time bins x 24 log-freq bins (120 Hz .. sr/2), blue intensity rects.
    bins_t, bins_f = 56, 20
    frame = 512
    cols = []
    step = max(1, (len(x) - frame) // bins_t) if len(x) > frame else 1
    edges = np.logspace(math.log10(120), math.log10(sr / 2), bins_f + 1)
    for i in range(bins_t):
        seg = x[i * step: i * step + frame]
        if len(seg) < frame:
            seg = np.pad(seg, (0, frame - len(seg)))
        X = np.abs(np.fft.rfft(seg * np.hanning(frame)))
        fr = np.fft.rfftfreq(frame, 1 / sr)
        col = []
        for b in range(bins_f):
            m = (fr >= edges[b]) & (fr < edges[b + 1])
            col.append(float(X[m].max()) if m.any() else 0.0)
        cols.append(col)
    peak = max(max(c) for c in cols) or 1.0
    cw, chh = width / bins_t, height / bins_f
    rects = []
    for i, col in enumerate(cols):
        for b, v in enumerate(col):
            a = (v / peak) ** 0.6
            if a > 0.12:
                y = height - (b + 1) * chh
                rects.append(f'<rect x="{i*cw:.1f}" y="{y:.1f}" width="{cw+0.6:.1f}" height="{chh+0.6:.1f}" fill="#3b6ea5" fill-opacity="{a:.2f}"/>')
    return "".join(rects)

def waveform_svg(x, width=260, height=36):
    bins = 130
    pts = []
    for i in range(bins):
        seg = x[i * len(x) // bins:(i + 1) * len(x) // bins]
        v = float(np.max(np.abs(seg))) if len(seg) else 0.0
        pts.append(f"{i*width/bins:.1f},{height/2 - v*height/2:.1f}")
        pts.append(f"{i*width/bins:.1f},{height/2 + v*height/2:.1f}")
    return f'<polyline points="{" ".join(pts)}" fill="none" stroke="#444" stroke-width="1"/>'

def main():
    svg_path = None
    argv = sys.argv[1:]
    if "--svg" in argv:
        i = argv.index("--svg"); svg_path = argv[i + 1]; argv = argv[:i] + argv[i + 2:]
    args = argv
    files = []
    for d in args:
        for f in sorted(os.listdir(d)):
            if f.endswith(".wav"):
                files.append(os.path.join(d, f))
    print("| file | dur | size | peak | RMS | centroid | HF>6k |")
    print("|---|---|---|---|---|---|---|")
    panels = []
    for path in files:
        x, sr = load(path)
        peak, peakdb, rmsdb, cent, hf = stats(x, sr)
        name = os.path.basename(path)
        print(f"| {name} | {len(x)/sr:.2f}s | {os.path.getsize(path)}B | {peak:.3f} ({peakdb} dBFS) | {rmsdb} dBFS | {cent:.0f} Hz | {hf*100:.1f}% |")
        if svg_path:
            panels.append((name, x, sr))
    if svg_path:
        W, H = 560, 118
        parts = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H*len(panels)}" font-family="monospace" font-size="11">']
        for i, (name, x, sr) in enumerate(panels):
            y = i * H
            parts.append(f'<g transform="translate(0,{y})"><text x="4" y="14">{name}</text>')
            parts.append(f'<g transform="translate(4,20)">{waveform_svg(x)}</g>')
            parts.append(f'<g transform="translate(4,60)">{spectrogram_svg(x, sr)}</g></g>')
        parts.append("</svg>")
        with open(svg_path, "w") as fh:
            fh.write("\n".join(parts))
        print(f"\ncontact sheet: {svg_path} ({len(panels)} panels)")

if __name__ == "__main__":
    main()
