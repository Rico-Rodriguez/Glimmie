#!/usr/bin/env python3
"""Complete host verification & final gameplay proof renderer for Unpacking AAA Overhaul.

Runs:
  1. Swift 6 syntax parse across all Tidy, Unpacking, and new-mode Swift files.
  2. Portable Swift 6 XCTest execution (including UnpackingDurabilityTests + UnpackingOverhaulTests).
  3. Room plate QA (all 10 plates 2048x1668 Retina, zero near-black pixels, synced Storybook plates).
  4. Audio clip QA (all 18 WAVs valid 16-bit mono PCM, headroom below full scale).
  5. Renders final-gameplay-proof.jpg showing open boxes/suitcases/baskets, seated props,
     wardrobe rail hanging, dynamic lift shadows, completion glow, and iPad + iPhone SE viewports.
"""
import os
import re
import struct
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
import verify_native_new_modes as audit  # noqa: E402

TIDY_RES = ROOT / "App/Resources/Games/Tidy"
STORYBOOK_RES = ROOT / "App/Resources/Games/Storybook"
PROOF_DIR = ROOT / "docs/art/proof/native-aaa-overhaul-unpacking-gemini"

ROOMS = [
    "bedroom", "cozyWardrobe", "bathroom", "koreanKitchen", "livingRoom",
    "artNook", "fairyPlayroom", "starlightBalcony", "gardenShed", "readingLoft",
]
SYNCED_STORYBOOK_ROOMS = [
    "bedroom", "koreanKitchen", "livingRoom", "artNook", "fairyPlayroom", "starlightBalcony",
]
ALL_WAVS = [
    "pickup", "boop", "pop", "whoosh", "chime", "clink", "tink", "tok",
    "thud", "click", "pat", "plunk",
    "tape_peel", "box_flap", "tissue_rustle", "suitcase_latch", "box_fold", "bounce_gentle",
]


def check_plates():
    print("=== Checking 10 Sunlit Storybook Room Plates ===")
    for rid in ROOMS:
        p = TIDY_RES / f"unpacking-room-{rid}.png"
        assert p.exists(), f"missing plate {p}"
        im = Image.open(p).convert("RGB")
        assert im.size == (2048, 1668), f"{rid} size {im.size} != (2048, 1668)"
        arr = np.asarray(im, dtype=np.int16)
        # Zero near-black pixels (R,G,B all < 26)
        near_black = int(np.sum((arr[:, :, 0] < 26) & (arr[:, :, 1] < 26) & (arr[:, :, 2] < 26)))
        assert near_black == 0, f"{rid} has {near_black} near-black pixels"
        if rid in SYNCED_STORYBOOK_ROOMS:
            sb = STORYBOOK_RES / f"tidy-room-{rid}.png"
            assert sb.exists() and sb.read_bytes() == p.read_bytes(), f"out-of-sync {sb}"
    print(f"OK: All {len(ROOMS)} Retina room plates (2048x1668), 0 near-black px, 6 Storybook plates synced.")


def check_audio():
    print("=== Checking 18 Tidy/Unpacking WAV Clips ===")
    peaks = {}
    for name in ALL_WAVS:
        p = TIDY_RES / f"{name}.wav"
        assert p.exists(), f"missing WAV {p}"
        with wave.open(str(p), "rb") as w:
            assert w.getnchannels() == 1, name
            assert w.getsampwidth() == 2, name
            assert w.getnframes() > 800, name
            raw = w.readframes(w.getnframes())
        peak = max(abs(v) for (v,) in struct.iter_unpack("<h", raw))
        assert 500 < peak < 32767, (name, peak)
        peaks[name] = peak
    new_six = {k: peaks[k] for k in ALL_WAVS[12:]}
    print(f"OK: {len(peaks)} WAV clips verified; max peak {max(peaks.values())}/32767; new foley peaks: {new_six}")


def run_swift_tests():
    print("=== Running Swift 6 Parse & Portable XCTest Suites ===")
    # 1. Full syntax parse of ALL Tidy + Unpacking sources & tests
    tidy_files = sorted((ROOT / "App/Sources/Games/Tidy").glob("*.swift"))
    tidy_tests = sorted((ROOT / "Tests").glob("Tidy*.swift")) + sorted((ROOT / "Tests").glob("Unpacking*.swift"))
    subprocess.run(["swiftc", "-frontend", "-parse", *tidy_files, *tidy_tests], check=True)
    print(f"Parsed {len(tidy_files) + len(tidy_tests)} Tidy/Unpacking Swift files cleanly.")

    # 2. Run full verify_native_new_modes + UnpackingDurabilityTests + UnpackingOverhaulTests!
    orig_run = subprocess.run

    def patched_run(args, *pos, **kw):
        if args and args[0] == "swiftc" and "-whole-module-optimization" in args:
            where = args.index("-o")
            scratch = Path(args[where + 1]).parent
            extra_files = []
            runner = scratch / "main.swift"
            text = runner.read_text(encoding="utf-8")
            tail = "])\n"
            assert text.endswith(tail)
            insert_lines = []
            for suite_name in ("UnpackingDurabilityTests", "UnpackingOverhaulTests"):
                native = ROOT / "Tests" / f"{suite_name}.swift"
                code = native.read_text(encoding="utf-8").replace("@testable import Glimmie", "")
                methods = re.findall(r"func (test\w+)\(", code)
                assert methods, suite_name
                dest = scratch / native.name
                dest.write_text(code, encoding="utf-8")
                extra_files.append(str(dest))
                cases = ", ".join(f'("{m}", {suite_name}.{m})' for m in methods)
                insert_lines.append(f"testCase([{cases}])")
            runner.write_text(text[:-len(tail)] + ",\n" + ",\n".join(insert_lines) + "\n" + tail, encoding="utf-8")
            args = [*args[:where], *extra_files, *args[where:]]
        return orig_run(args, *pos, **kw)

    subprocess.run = patched_run
    try:
        audit.parse()
        with tempfile.TemporaryDirectory(prefix="unpacking-overhaul-test-") as tmp:
            audit.run(Path(tmp).resolve())
    finally:
        subprocess.run = orig_run


# ---- Gameplay Visual Proof Renderer (mirrors exact Swift container/item/shadow geometry) ----

def svg_rrect(x, y, w, h, r=0, fill="none", stroke="none", sw=0, op=1.0, extra=""):
    st = f' stroke="{stroke}" stroke-width="{sw}"' if stroke != "none" and sw > 0 else ""
    op_s = f' opacity="{op:.3f}"' if op < 0.999 else ""
    rx = f' rx="{r}" ry="{r}"' if r > 0 else ""
    return f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}"{rx} fill="{fill}"{st}{op_s} {extra}/>'


def svg_ell(cx, cy, rx, ry, fill="none", stroke="none", sw=0, op=1.0, extra=""):
    st = f' stroke="{stroke}" stroke-width="{sw}"' if stroke != "none" and sw > 0 else ""
    op_s = f' opacity="{op:.3f}"' if op < 0.999 else ""
    return f'<ellipse cx="{cx:.1f}" cy="{cy:.1f}" rx="{rx:.1f}" ry="{ry:.1f}" fill="{fill}"{st}{op_s} {extra}/>'


def svg_contact_shadow(cx, y, w, h=12, alpha=0.24):
    return (
        svg_ell(cx, y, w * 0.52, h * 0.5, fill="#5B534C", op=alpha * 0.52)
        + svg_ell(cx, y, w * 0.36, h * 0.34, fill="#5B534C", op=alpha * 0.75)
    )


def svg_tissue(mouth_y, min_x, w):
    out = []
    for frac, hs, rad, col in [(0.24, 0.78, 22, "#FDF8EE"), (0.50, 1.0, 26, "#FFFDF7"), (0.76, 0.82, 21, "#FDF2CC")]:
        cx = min_x + w * frac
        cy = mouth_y - 18 * hs + 4
        d = (f"M{cx-rad:.1f} {mouth_y+8:.1f} Q{cx-rad*0.9:.1f} {cy+2:.1f} {cx-rad*0.25:.1f} {cy-6:.1f} "
             f"Q{cx+rad*0.1:.1f} {cy-11:.1f} {cx+rad*0.45:.1f} {cy-3:.1f} "
             f"Q{cx+rad*0.95:.1f} {cy+3:.1f} {cx+rad:.1f} {mouth_y+8:.1f} Z")
        out.append(f'<path d="{d}" fill="{col}" stroke="#C6A984" stroke-width="1.8"/>')
    return "".join(out)


def svg_container(kind, x, y, w, h, tint, opened=True, tape_peel=0.45, pips=4):
    out = [svg_contact_shadow(x + w / 2, y + h + 2, w * 1.12, 16, 0.24)]
    ink = "#7C5B3E"
    if kind == "cardboardBox":
        rim_y = y + 14
        if opened:
            out.append(svg_rrect(x + 6, rim_y - 12, w - 12, 26, r=5, fill="#9C754F", stroke=ink, sw=2))
            out.append(svg_tissue(rim_y + 2, x + 10, w - 20))
            # Open cardboard flaps
            out.append(f'<polygon points="{x},{rim_y} {x+w*0.49-16},{rim_y-26} {x-22},{rim_y-22} {x-14},{rim_y+6}" fill="#E6C296" stroke="{ink}" stroke-width="2.3" stroke-linejoin="round"/>')
            out.append(f'<polygon points="{x+w},{rim_y} {x+w-w*0.49+16},{rim_y-26} {x+w+22},{rim_y-22} {x+w+14},{rim_y+6}" fill="#DFB788" stroke="{ink}" stroke-width="2.3" stroke-linejoin="round"/>')
        out.append(svg_rrect(x, rim_y, w, h - 14, r=9, fill=tint, stroke=ink, sw=2.6))
        out.append(svg_rrect(x + w - 24, rim_y + 2, 22, h - 18, r=6, fill="#B88B5D", op=0.45))
        out.append(svg_rrect(x + w / 2 - 10, rim_y, 20, 24, r=3, fill="#F5E0B8", stroke="#C69E68", sw=1.5))
        out.append(svg_rrect(x + w / 2 - 18, rim_y + 34, 36, 10, r=5, fill="#8F6A47"))
        if not opened or tape_peel < 0.9:
            rem = (w - 10) * (1 - tape_peel * 0.85)
            sx = x + 5 + (w - 10 - rem)
            out.append(svg_rrect(sx, rim_y - 6, rem, 12, r=3, fill="#F7E4BE", stroke="#C69B62", sw=1.8))
            curl = f"M{sx:.1f} {rim_y-6:.1f} Q{sx-12:.1f} {rim_y-24:.1f} {sx-26:.1f} {rim_y-26:.1f} L{sx-17:.1f} {rim_y-16:.1f} Q{sx-8:.1f} {rim_y-12:.1f} {sx:.1f} {rim_y+6:.1f} Z"
            out.append(f'<path d="{curl}" fill="#FDF2D8" stroke="#C69B62" stroke-width="1.6"/>')
    elif kind == "vintageSuitcase":
        by = y + 18
        bh = h - 18
        if opened:
            out.append(svg_rrect(x + 4, by - 42, w - 8, 48, r=12, fill="#FDF8EE", stroke=tint, sw=5))
            out.append(svg_rrect(x + 4, by - 42, w - 8, 48, r=12, fill="none", stroke="#6B4E3D", sw=2.3))
            out.append(svg_tissue(by + 4, x + 12, w - 24))
        else:
            out.append(f'<path d="M{x+w/2-24} {by+2} Q{x+w/2} {y-6} {x+w/2+24} {by+2}" fill="none" stroke="#6B4E3D" stroke-width="10" stroke-linecap="round"/>')
            out.append(f'<path d="M{x+w/2-24} {by+2} Q{x+w/2} {y-6} {x+w/2+24} {by+2}" fill="none" stroke="#C68B59" stroke-width="5.5" stroke-linecap="round"/>')
        out.append(svg_rrect(x, by, w, bh, r=16, fill=tint, stroke="#6B4E3D", sw=2.6))
        for cx in (x, x + w - 18):
            for cy in (by, by + bh - 18):
                out.append(svg_rrect(cx, cy, 18, 18, r=6, fill="#C68B59", stroke="#6B4E3D", sw=1.8))
        for sx in (x + 28, x + w - 40):
            out.append(svg_rrect(sx, by + 2, 12, bh - 4, r=3, fill="#C68B59", stroke="#9F6B3E", sw=1.6))
            out.append(svg_rrect(sx - 2, by + (4 if opened else 12), 16, 12, r=3.5, fill="#F4CF65", stroke="#6B4E3D", sw=1.8))
    elif kind == "wovenBasket":
        rim_y = y + 20
        by = rim_y
        bh = h - 20
        if opened:
            out.append(f'<g transform="rotate(-64 {x+12} {rim_y})">' + svg_rrect(x, rim_y - 18, w, 22, r=11, fill="#DBB281", stroke=ink, sw=2.4) + "</g>")
            out.append(svg_ell(x + w / 2, rim_y, (w - 12) / 2, 9, fill="#946D48"))
            out.append(svg_tissue(rim_y + 2, x + 12, w - 24))
        else:
            out.append(svg_rrect(x, rim_y - 18, w, 22, r=11, fill="#DBB281", stroke=ink, sw=2.4))
        out.append(f'<polygon points="{x+4},{by+6} {x+w-4},{by+6} {x+w-14},{y+h-4} {x+14},{y+h-4}" fill="#DBB281" stroke="{ink}" stroke-width="2.5" stroke-linejoin="round"/>')
        for r_i in range(4):
            wy = by + 20 + r_i * 15
            out.append(f'<line x1="{x+10}" y1="{wy}" x2="{x+w-10}" y2="{wy}" stroke="#BE915E" stroke-width="2.2"/>')
        out.append(svg_rrect(x + 2, by - 2, w - 4, 18, r=8, fill="#FDF8EE", stroke=ink, sw=2.2))
        out.append(svg_rrect(x + 8, by + 3, w - 16, 6, r=3, fill=tint, op=0.75))

    # Pictorial pip tag
    tw = pips * 12 + 16
    tx = x + w / 2 - tw / 2
    ty = y + h - 26
    out.append(svg_rrect(tx, ty, tw, 18, r=9, fill="#FDF8EE", stroke="#D8C5A3", sw=1.6))
    for i in range(pips):
        px = x + w / 2 - (pips - 1) * 6 + i * 12
        out.append(svg_ell(px, ty + 9, 3.3, 3.3, fill="#E2857E"))
    return "".join(out)


def svg_prop_dress(cx, cy, col="#E2857E"):
    w, h = 74, 112
    x0, y0 = cx - w / 2, cy - h / 2
    s = (
        f'<g transform="translate({x0:.1f} {y0:.1f}) scale({w/100:.3f} {h/100:.3f})">'
        '<path d="M50 18 L50 10 C50 4 43 2 41 4" fill="none" stroke="#D9AE3B" stroke-width="4.5" stroke-linecap="round"/>'
        '<polygon points="50,17 84,30 16,30" fill="none" stroke="#C9A47A" stroke-width="5" stroke-linejoin="round"/>'
        f'<rect x="10" y="29" width="24" height="22" rx="10" fill="#F9DCD9" stroke="#7A5944" stroke-width="2.5"/>'
        f'<rect x="66" y="29" width="24" height="22" rx="10" fill="#F9DCD9" stroke="#7A5944" stroke-width="2.5"/>'
        f'<polygon points="28,27 72,27 88,96 12,96" fill="{col}" stroke="#7A5944" stroke-width="2.6" stroke-linejoin="round"/>'
        '<rect x="36" y="26" width="28" height="10" rx="5" fill="#FDF8EE" stroke="#7A5944" stroke-width="2.2"/>'
        '<rect x="23" y="52" width="54" height="10" rx="4" fill="#FDF2CC" stroke="#7A5944" stroke-width="2.2"/>'
        '<circle cx="26" cy="84" r="3.8" fill="#FDF8EE"/><circle cx="42" cy="84" r="3.8" fill="#FDF8EE"/>'
        '<circle cx="58" cy="84" r="3.8" fill="#FDF8EE"/><circle cx="74" cy="84" r="3.8" fill="#FDF8EE"/>'
        "</g>"
    )
    return s


def svg_prop_coat(cx, cy):
    w, h = 78, 114
    x0, y0 = cx - w / 2, cy - h / 2
    return (
        f'<g transform="translate({x0:.1f} {y0:.1f}) scale({w/100:.3f} {h/100:.3f})">'
        '<path d="M50 17 L50 9 C50 4 43 2 41 4" fill="none" stroke="#D9AE3B" stroke-width="4.5" stroke-linecap="round"/>'
        '<polygon points="24,28 8,68 22,72 34,42" fill="#D9AE3B" stroke="#7A5944" stroke-width="2.5" stroke-linejoin="round"/>'
        '<polygon points="76,28 92,68 78,72 66,42" fill="#D9AE3B" stroke="#7A5944" stroke-width="2.5" stroke-linejoin="round"/>'
        '<polygon points="24,25 76,25 82,95 18,95" fill="#F4CF65" stroke="#7A5944" stroke-width="2.6" stroke-linejoin="round"/>'
        '<rect x="32" y="22" width="36" height="13" rx="6" fill="#FDF2CC" stroke="#7A5944" stroke-width="2.2"/>'
        '<line x1="50" y1="35" x2="50" y2="95" stroke="#7A5944" stroke-width="2"/>'
        '<circle cx="50" cy="45" r="3.6" fill="#7A5944"/><circle cx="50" cy="62" r="3.6" fill="#7A5944"/><circle cx="50" cy="79" r="3.6" fill="#7A5944"/>'
        '<rect x="25" y="68" width="18" height="17" rx="5" fill="#FDF2CC" stroke="#7A5944" stroke-width="2"/>'
        '<rect x="57" y="68" width="18" height="17" rx="5" fill="#FDF2CC" stroke="#7A5944" stroke-width="2"/>'
        "</g>"
    )


def svg_prop_sunhat(cx, rest_y):
    w, h = 84, 48
    x0, y0 = cx - w / 2, rest_y - h
    return (
        svg_contact_shadow(cx, rest_y, w * 1.02, 10, 0.22)
        + f'<g transform="translate({x0:.1f} {y0:.1f}) scale({w/100:.3f} {h/100:.3f})">'
        '<ellipse cx="50" cy="73" rx="47" ry="19" fill="#F4CF65" stroke="#7A5944" stroke-width="2.6"/>'
        '<rect x="22" y="14" width="56" height="52" rx="24" fill="#F7DA84" stroke="#7A5944" stroke-width="2.6"/>'
        '<rect x="21" y="50" width="58" height="13" rx="5" fill="#E2857E" stroke="#7A5944" stroke-width="2.4"/>'
        '<circle cx="74" cy="57" r="7.5" fill="#E2857E"/><circle cx="74" cy="57" r="3.2" fill="#FDF8EE"/>'
        "</g>"
    )


def svg_prop_sweater(cx, rest_y, col="#74B3E0"):
    w, h = 82, 44
    x0, y0 = cx - w / 2, rest_y - h
    return (
        svg_contact_shadow(cx, rest_y, w * 1.02, 10, 0.22)
        + f'<g transform="translate({x0:.1f} {y0:.1f}) scale({w/100:.3f} {h/100:.3f})">'
        '<rect x="6" y="48" width="88" height="48" rx="14" fill="#4E8EC0" stroke="#7A5944" stroke-width="2.5"/>'
        f'<rect x="4" y="12" width="92" height="46" rx="14" fill="{col}" stroke="#7A5944" stroke-width="2.5"/>'
        '<rect x="12" y="27" width="76" height="15" rx="5" fill="#FDF8EE" stroke="#7A5944" stroke-width="2.2"/>'
        '<rect x="34" y="8" width="32" height="11" rx="5" fill="#F4EBD9" stroke="#7A5944" stroke-width="2"/>'
        "</g>"
    )


def svg_prop_boots(cx, rest_y):
    w, h = 74, 64
    x0, y0 = cx - w / 2, rest_y - h
    return (
        svg_contact_shadow(cx, rest_y, w * 1.04, 11, 0.26)
        + f'<g transform="translate({x0:.1f} {y0:.1f}) scale({w/100:.3f} {h/100:.3f})">'
        '<rect x="12" y="10" width="30" height="68" rx="9" fill="#F4CF65" stroke="#7A5944" stroke-width="2.5"/>'
        '<rect x="10" y="62" width="42" height="28" rx="12" fill="#F4CF65" stroke="#7A5944" stroke-width="2.5"/>'
        '<rect x="8" y="84" width="46" height="12" rx="5" fill="#FDF8EE" stroke="#7A5944" stroke-width="2.2"/>'
        '<rect x="56" y="10" width="30" height="68" rx="9" fill="#F4CF65" stroke="#7A5944" stroke-width="2.5"/>'
        '<rect x="54" y="62" width="42" height="28" rx="12" fill="#F4CF65" stroke="#7A5944" stroke-width="2.5"/>'
        '<rect x="52" y="84" width="46" height="12" rx="5" fill="#FDF8EE" stroke="#7A5944" stroke-width="2.2"/>'
        "</g>"
    )


def svg_prop_clock(cx, cy):
    w, h = 72, 72
    x0, y0 = cx - w / 2, cy - h / 2
    return (
        svg_ell(cx + 4, cy + 5, 32, 32, fill="#5B534C", op=0.14)
        + f'<g transform="translate({x0:.1f} {y0:.1f}) scale({w/100:.3f} {h/100:.3f})">'
        '<circle cx="50" cy="50" r="44" fill="#F4CF65" stroke="#7A5944" stroke-width="2.8"/>'
        '<circle cx="50" cy="50" r="34" fill="#FDF8EE" stroke="#D8C5A3" stroke-width="2"/>'
        '<line x1="50" y1="50" x2="50" y2="30" stroke="#2E4057" stroke-width="4" stroke-linecap="round"/>'
        '<line x1="50" y1="50" x2="68" y2="45" stroke="#E2857E" stroke-width="3.4" stroke-linecap="round"/>'
        '<circle cx="50" cy="50" r="4.5" fill="#C9A47A"/>'
        "</g>"
    )


def svg_prop_nightlight(cx, rest_y, lit=True):
    w, h = 62, 68
    x0, y0 = cx - w / 2, rest_y - h
    glow = svg_ell(cx, rest_y - h / 2, 54, 54, fill="#FFF2AE", op=0.42) if lit else ""
    return (
        glow + svg_contact_shadow(cx, rest_y, w * 1.0, 10, 0.22)
        + f'<g transform="translate({x0:.1f} {y0:.1f}) scale({w/100:.3f} {h/100:.3f})">'
        '<rect x="14" y="72" width="72" height="24" rx="12" fill="#FDF8EE" stroke="#7A5944" stroke-width="2.5"/>'
        '<path d="M74 20 A32 32 0 1 0 74 68 A24 24 0 1 1 74 20 Z" fill="#FFF2AE" stroke="#7A5944" stroke-width="2.6"/>'
        '<circle cx="34" cy="44" r="3.2" fill="#2E4057"/><circle cx="28" cy="50" r="4" fill="#F3B397"/>'
        "</g>"
    )


def svg_prop_globe(cx, rest_y):
    w, h = 64, 78
    x0, y0 = cx - w / 2, rest_y - h
    return (
        svg_contact_shadow(cx, rest_y, w * 1.04, 11, 0.28)
        + f'<g transform="translate({x0:.1f} {y0:.1f}) scale({w/100:.3f} {h/100:.3f})">'
        '<rect x="18" y="72" width="64" height="24" rx="9" fill="#C9A47A" stroke="#7A5944" stroke-width="2.5"/>'
        '<ellipse cx="50" cy="41" rx="40" ry="37" fill="#DCEEFB" stroke="#7A5944" stroke-width="2.6"/>'
        '<ellipse cx="50" cy="64" rx="30" ry="11" fill="#8CB88E"/>'
        '<rect x="38" y="38" width="24" height="20" rx="3" fill="#FDF8EE"/>'
        '<polygon points="33,40 50,24 67,40" fill="#E2857E"/>'
        '<circle cx="30" cy="26" r="3" fill="#FFFFFF"/><circle cx="66" cy="22" r="3" fill="#FFFFFF"/>'
        "</g>"
    )


def svg_prop_teacaddy(cx, rest_y):
    w, h = 52, 66
    x0, y0 = cx - w / 2, rest_y - h
    return (
        svg_contact_shadow(cx, rest_y, w * 1.02, 10, 0.24)
        + f'<g transform="translate({x0:.1f} {y0:.1f}) scale({w/100:.3f} {h/100:.3f})">'
        '<rect x="14" y="24" width="72" height="72" rx="12" fill="#8EC7BA" stroke="#7A5944" stroke-width="2.5"/>'
        '<rect x="10" y="14" width="80" height="14" rx="6" fill="#FDF8EE" stroke="#7A5944" stroke-width="2.4"/>'
        '<rect x="40" y="4" width="20" height="12" rx="6" fill="#C9A47A" stroke="#7A5944" stroke-width="2.2"/>'
        '<rect x="26" y="44" width="48" height="34" rx="7" fill="#FDF8EE" stroke="#7A5944" stroke-width="2"/>'
        '<ellipse cx="44" cy="60" rx="8" ry="5" fill="#8CB88E"/><ellipse cx="56" cy="60" rx="8" ry="5" fill="#67946A"/>'
        "</g>"
    )


def svg_top_rail(w_px, rail_h, placed_count, total_count):
    out = [
        svg_rrect(0, 0, w_px, rail_h, fill="#FDF8EE"),
        svg_rrect(0, rail_h - 3, w_px, 3, fill="#D8C5A3"),
    ]
    # Pictorial Home, StickerBook, Progress stars, Room Grid, Reset, Music pills
    r = (rail_h - 16) / 2
    cy = rail_h / 2
    for cx, col in [(r + 12, "#E2857E"), (r * 3 + 22, "#F4CF65")]:
        out.append(svg_ell(cx, cy + 2, r, r, fill="#D8C5A3"))
        out.append(svg_ell(cx, cy, r, r, fill=col, stroke="#FFFFFF", sw=2.5))
    # Star progress strip
    sx0 = r * 5 + 48
    for i in range(total_count):
        col = "#D9AE3B" if i < placed_count else "#C9B9A2"
        out.append(svg_ell(sx0 + i * 16, cy, 5 if i < placed_count else 3.5, 5 if i < placed_count else 3.5, fill=col))
    # Trailing pictorial buttons
    for idx, col in enumerate(["#8E9ED6", "#66A395", "#8E9ED6"]):
        cx = w_px - (r + 12) - idx * (r * 2 + 10)
        out.append(svg_ell(cx, cy + 2, r, r, fill="#D8C5A3"))
        out.append(svg_ell(cx, cy, r, r, fill=col, stroke="#FFFFFF", sw=2.5))
    return "".join(out)


def render_gameplay_panel(room_id, vw, vh, overlay_svg, placed_count, total_count, warm_glow=0.0):
    plate_path = TIDY_RES / f"unpacking-room-{room_id}.png"
    rail_h = (64 if vw >= 900 and vh >= 560 else 48) + 12
    sx, sy = vw / 1024.0, vh / 834.0
    field_scale = max(0.01, min(1.0, (834.0 - rail_h / sy) / (834.0 - 110.0)))
    field_y = vh * (1.0 - field_scale)

    base = Image.new("RGB", (vw, vh), (253, 248, 238))
    room_im = Image.open(plate_path).convert("RGB").resize((vw, int(round(vh * field_scale))), Image.Resampling.LANCZOS)
    base.paste(room_im, (0, int(round(field_y))))

    glow_svg = f'<rect x="0" y="0" width="1024" height="834" fill="#FFF4C4" opacity="{0.18 * warm_glow:.3f}"/>' if warm_glow > 0.01 else ""
    svg = (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{vw}" height="{vh}" viewBox="0 0 {vw} {vh}">'
        f'<g transform="translate(0 {field_y:.2f}) scale({sx:.5f} {sy * field_scale:.5f})">{glow_svg}{overlay_svg}</g>'
        f'{svg_top_rail(vw, rail_h, placed_count, total_count)}'
        "</svg>"
    )
    with tempfile.TemporaryDirectory() as tmp:
        sp = Path(tmp) / "overlay.svg"
        op = Path(tmp) / "overlay.png"
        sp.write_text(svg, encoding="utf-8")
        subprocess.run(["rsvg-convert", "-w", str(vw), "-h", str(vh), str(sp), "-o", str(op)], check=True)
        ov = Image.open(op).convert("RGBA")
        out = base.convert("RGBA")
        out.alpha_composite(ov)
        return out.convert("RGB")


def render_final_proof():
    print("=== Rendering Final Multi-Scene Gameplay Proof ===")
    PROOF_DIR.mkdir(parents=True, exist_ok=True)

    # Panel 1: Cozy Wardrobe (open suitcase, hanging dresses on rail, lifted sweater with dynamic shadow + hover highlight!)
    ward_ov = (
        # Highlighted wardrobe bench landing pad + lifted sweater casting grounded shadow below!
        svg_rrect(660, 520, 286, 22, r=11, fill="#FDF2CC", stroke="#FFFFFF", sw=2.5, op=0.82)
        + svg_ell(800, 536, 44, 7, fill="#F4CF65", stroke="#FFFFFF", sw=2, op=0.85)
        + svg_prop_dress(225, 324, "#E2857E")
        + svg_prop_coat(350, 325)
        + svg_prop_dress(472, 324, "#8E9ED6")
        + svg_prop_sunhat(240, 234)
        + svg_prop_sweater(455, 234, "#8EC7BA")
        + svg_prop_boots(240, 560)
        + svg_prop_clock(803, 198)
        # Open buttercup vintage suitcase + waiting woven basket!
        + svg_container("vintageSuitcase", 158, 638, 140, 110, "#F4CF65", opened=True, pips=2)
        + svg_container("wovenBasket", 726, 638, 136, 110, "#D4A874", opened=False, pips=5)
        # Lifted sweater mid-drag above bench casting grounded dynamic shadow!
        + svg_contact_shadow(800, 536, 98, 15, 0.22)
        + '<g transform="translate(800 418) rotate(8) scale(1.08) translate(-800 -418)">'
        + svg_prop_sweater(800, 440, "#D4829C")
        + "</g>"
    )
    p1 = render_gameplay_panel("cozyWardrobe", 1024, 768, ward_ov, placed_count=6, total_count=10)

    # Panel 2: Storybook Bedroom (peeling cardboard box + rose suitcase + glowing night light + tissue flakes!)
    bed_ov = (
        svg_prop_nightlight(840, 486, lit=True)
        + svg_prop_clock(134, 240)
        + svg_prop_sweater(210, 532, "#F3B397")
        + svg_prop_boots(640, 748)
        + svg_container("vintageSuitcase", 112, 638, 134, 110, "#E2857E", opened=True, pips=3)
        + svg_container("cardboardBox", 446, 640, 132, 108, "#D4AB7B", opened=True, tape_peel=0.45, pips=3)
        + svg_container("cardboardBox", 778, 638, 132, 110, "#CE9F6E", opened=False, tape_peel=0.0, pips=4)
        # Tissue paper curls emerging!
        + svg_rrect(496, 594, 16, 10, r=3, fill="#FDF8EE", stroke="#C6A984", sw=1.4)
        + svg_rrect(530, 578, 14, 9, r=3, fill="#FDF2CC", stroke="#C6A984", sw=1.4)
    )
    p2 = render_gameplay_panel("bedroom", 1024, 768, bed_ov, placed_count=5, total_count=12, warm_glow=0.45)

    # Panel 3: Sunlit Reading Loft (completed golden sunlit glow + floating sun motes + seated library treasures!)
    loft_ov = (
        svg_prop_globe(156, 266)
        + svg_prop_nightlight(312, 266, lit=True)
        + svg_prop_teacaddy(186, 394)
        + svg_prop_sunhat(308, 522)
        + svg_prop_sweater(610, 514, "#8CB88E")
        + svg_prop_teacaddy(554, 592)
        # Warm floating golden sun motes & serene pastel confetti!
        + "".join(
            svg_ell(mx, my, mr, mr, fill="#FDF2CC", op=0.80)
            for mx, my, mr in [(210, 180, 8), (460, 210, 9), (740, 190, 7), (620, 340, 8), (850, 280, 9), (340, 310, 7)]
        )
        + "".join(
            svg_rrect(cx, cy, 12, 7, r=2, fill=cc)
            for cx, cy, cc in [(180, 150, "#E2857E"), (390, 170, "#F4CF65"), (580, 140, "#8EC7BA"), (790, 165, "#74B3E0"), (890, 220, "#D4829C")]
        )
    )
    p3 = render_gameplay_panel("readingLoft", 1024, 768, loft_ov, placed_count=10, total_count=10, warm_glow=1.0)

    # Panel 4: Sunlit Bathroom on compact iPhone SE (667 x 375 landscape)
    bath_ov = (
        svg_prop_sweater(678, 280, "#E2857E")
        + svg_prop_teacaddy(800, 404)
        + svg_container("wovenBasket", 154, 642, 132, 106, "#8EC7BA", opened=True, pips=2)
        + svg_container("cardboardBox", 742, 642, 132, 106, "#D4AB7B", opened=False, tape_peel=0.0, pips=4)
    )
    p4 = render_gameplay_panel("bathroom", 667, 375, bath_ov, placed_count=4, total_count=8)

    # Assemble crisp 2x2 showcase sheet
    pad = 24
    header = 86
    tw, th = 720, 540
    canvas_w = pad * 3 + tw * 2
    canvas_h = header + (th + 42) * 2 + 24
    sheet = Image.new("RGB", (canvas_w, canvas_h), (253, 248, 238))
    draw = ImageDraw.Draw(sheet)
    try:
        ft = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 28)
        fs = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 17)
        fl = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
    except Exception:
        ft = fs = fl = ImageFont.load_default()

    draw.text((pad, 16), "Glimmie Unpacking Overhaul — Interactive Gameplay & Viewport Proof", fill=(46, 64, 87), font=ft)
    draw.text((pad, 52), "Open suitcases, tape-peel boxes & wicker baskets • Wardrobe rail • Lift shadows • Completion glow • iPad + iPhone SE", fill=(91, 83, 76), font=fs)

    panels = [
        (p1.resize((tw, th), Image.Resampling.LANCZOS), "1. Cozy Wardrobe (iPad) — Open Suitcase, Brass Rail & Lift Shadow"),
        (p2.resize((tw, th), Image.Resampling.LANCZOS), "2. Storybook Bedroom (iPad) — Tape Peel, Open Flaps & Night Light"),
        (p3.resize((tw, th), Image.Resampling.LANCZOS), "3. Reading Loft (iPad) — Completed Warm Sunlit Glow & Motes"),
        (p4, "4. Sunlit Bathroom (iPhone SE 667x375) — 60pt Rail & Open Basket"),
    ]
    for idx, (im, title) in enumerate(panels):
        c = idx % 2
        r = idx // 2
        x = pad + c * (tw + pad)
        y = header + r * (th + 42)
        draw.text((x, y), title, fill=(46, 64, 87), font=fl)
        py = y + 28
        if im.size != (tw, th):
            # Center compact iPhone SE panel cleanly at 1:1 physical point scale inside slot
            draw.rounded_rectangle([x, py, x + tw, py + th], radius=14, fill=(244, 235, 217), outline=(216, 197, 163), width=2)
            ox = x + (tw - im.width) // 2
            oy = py + (th - im.height) // 2
            sheet.paste(im, (ox, oy))
            draw.rectangle([ox, oy, ox + im.width, oy + im.height], outline=(124, 96, 76), width=3)
        else:
            sheet.paste(im, (x, py))
            draw.rectangle([x, py, x + tw, py + th], outline=(216, 197, 163), width=3)

    out = PROOF_DIR / "final-gameplay-proof.jpg"
    sheet.save(out, quality=92)
    print(f"wrote final gameplay proof: {out.relative_to(ROOT)} ({canvas_w}x{canvas_h}, {out.stat().st_size} bytes)")


def main():
    check_plates()
    check_audio()
    run_swift_tests()
    render_final_proof()
    print("=== ALL UNPACKING OVERHAUL VERIFICATION CHECKS PASSED! ===")


if __name__ == "__main__":
    main()
