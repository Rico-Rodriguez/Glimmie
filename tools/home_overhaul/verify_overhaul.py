#!/usr/bin/env python3
"""Comprehensive local verifier for the Native Glimmie Home & Room Picker overhaul.

Checks:
1. All 28 Home PNGs (dimensions, mode, zero near-black RGB<32, transparent corners,
   bottom-seated pixels in bottom 6% of height, non-flat variance).
2. All 4 Home WAVs (22050 Hz mono 16-bit PCM, zero-crossing endpoints, healthy peak).
3. Swift source delimiter balance, iOS 16 compatibility (no 0/2-arg .onChange), and
   pure-Foundation boundaries on HomeNeighborhood.swift and HomeVillageLayout.swift.
4. All 5 labeled HOST RENDER proofs exist and are non-empty.
5. Strict git diff scope guard against base commit 5fe0d133.
"""
from __future__ import annotations

import re
import struct
import subprocess
import wave
from pathlib import Path
from PIL import Image, ImageStat

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / "App/Resources/Games/Home"
SRC = ROOT / "App/Sources/Drawer"
TESTS = ROOT / "Tests"
PROOFS = ROOT / "docs/art/proof/native-aaa-home-picker-overhaul"

BASE_REF = "5fe0d133"
LANES = ("meadow", "terrace", "market", "creek")
ROOMS = (
    "puffy-stickers", "felt-board", "bubble-garden", "window-fog",
    "dressup", "salon", "fairies", "coloring", "tidy",
    "bakery", "icecream", "pizza", "potionlab",
    "petvet", "garden", "aquarium", "spa",
)
MASCOT_POSES = ("awake", "blink", "wave")
WAVS = ("home_door.wav", "home_lane.wav", "home_mascot.wav", "home_picker.wav")
PROOF_FILES = (
    "home-early-sample-host-render.png",
    "home-overview-host-render.png",
    "home-4-lanes-host-render.png",
    "home-picker-host-render.png",
    "home-before-after-host-render.png",
)

ALLOWED_PREFIXES = (
    "App/Sources/Drawer/",
    "App/Resources/Games/Home/",
    "Tests/HomeVillage",
    "Tests/DrawerLayoutTests.swift",
    "tools/home_overhaul/",
    "docs/art/proof/native-aaa-home-picker-overhaul/",
    "docs/art/audits/2026-12-15-native-aaa-home-picker-overhaul.md",
)


def count_near_black(im: Image.Image, threshold: int = 32) -> int:
    if im.mode == "RGBA":
        return sum(1 for r, g, b, a in im.getdata() if a >= 24 and r < threshold and g < threshold and b < threshold)
    return sum(1 for r, g, b in im.convert("RGB").getdata() if r < threshold and g < threshold and b < threshold)


def verify_pngs() -> None:
    assert len(ROOMS) == 17 and len(set(ROOMS)) == 17
    for lane in LANES:
        bg = Image.open(RES / f"bg-{lane}.png")
        assert bg.size == (2048, 1536) and bg.mode == "RGB", f"Bad bg-{lane}: {bg.size} {bg.mode}"
        assert count_near_black(bg) == 0, f"Near-black in bg-{lane}.png"
        assert max(ImageStat.Stat(bg).stddev) > 12.0, f"bg-{lane}.png too flat"

        tab = Image.open(RES / f"tab-{lane}.png")
        assert tab.size == (256, 256) and tab.mode == "RGBA", f"Bad tab-{lane}: {tab.size} {tab.mode}"
        lo, hi = tab.getchannel("A").getextrema()
        assert lo == 0 and hi >= 245, f"Bad alpha in tab-{lane}.png"
        assert count_near_black(tab) == 0, f"Near-black in tab-{lane}.png"

    for rid in ROOMS:
        p = RES / f"cottage-{rid}.png"
        assert p.exists(), f"Missing {p}"
        im = Image.open(p)
        assert im.size == (512, 640) and im.mode == "RGBA", f"Bad {p.name}: {im.size} {im.mode}"
        alpha = im.getchannel("A")
        assert alpha.getpixel((0, 0)) == 0 and alpha.getpixel((511, 0)) == 0, f"{p.name} corners not transparent"
        lo, hi = alpha.getextrema()
        assert lo == 0 and hi >= 250, f"Bad alpha in {p.name}"
        assert count_near_black(im) == 0, f"Near-black in {p.name}"
        # Bottom-seated check: bottom 6% of height (y=601..639) must contain solid opaque pixels
        bottom_band = alpha.crop((0, 601, 512, 640))
        bottom_opaque = sum(bottom_band.histogram()[200:])
        assert bottom_opaque > 250, f"{p.name} floats above bottom baseline (opaque={bottom_opaque})"

    for pose in MASCOT_POSES:
        p = RES / f"mascot-{pose}.png"
        assert p.exists(), f"Missing {p}"
        im = Image.open(p)
        assert im.size == (512, 512) and im.mode == "RGBA", f"Bad {p.name}: {im.size} {im.mode}"
        alpha = im.getchannel("A")
        assert alpha.getpixel((0, 0)) == 0 and alpha.getpixel((511, 0)) == 0
        assert count_near_black(im) == 0, f"Near-black in {p.name}"
        bottom_band = alpha.crop((0, 476, 512, 512))
        bottom_opaque = sum(bottom_band.histogram()[200:])
        assert bottom_opaque > 200, f"{p.name} floats above bottom baseline"

    print("  [OK] 28 Home PNGs verified (4 backdrops, 17 cottages, 3 mascot poses, 4 tabs).")


def verify_wavs() -> None:
    for name in WAVS:
        p = RES / name
        assert p.exists(), f"Missing {p}"
        with wave.open(str(p), "rb") as wf:
            assert wf.getnchannels() == 1
            assert wf.getsampwidth() == 2
            assert wf.getframerate() == 22050
            n = wf.getnframes()
            assert 2000 <= n <= 12000, f"{name} unexpected length {n}"
            samples = struct.unpack(f"<{n}h", wf.readframes(n))
            assert samples[0] == 0 and samples[-1] == 0, f"{name} non-zero endpoints"
            peak = max(abs(s) for s in samples)
            assert 2000 < peak < 20000, f"{name} unexpected peak {peak}"
    print("  [OK] 4 Home WAV audio clips verified.")


def check_swift_balance(path: Path) -> None:
    s = path.read_text(encoding="utf-8")
    stack: list[str] = []
    in_str = False
    in_line = False
    in_block = 0
    i = 0
    while i < len(s):
        ch = s[i]
        nxt = s[i + 1] if i + 1 < len(s) else ""
        if in_line:
            if ch == "\n":
                in_line = False
            i += 1
            continue
        if in_block > 0:
            if ch == "/" and nxt == "*":
                in_block += 1
                i += 2
                continue
            if ch == "*" and nxt == "/":
                in_block -= 1
                i += 2
                continue
            i += 1
            continue
        if not in_str and ch == "/" and nxt == "/":
            in_line = True
            i += 2
            continue
        if not in_str and ch == "/" and nxt == "*":
            in_block += 1
            i += 2
            continue
        if ch == '"' and (i == 0 or s[i - 1] != "\\"):
            in_str = not in_str
            i += 1
            continue
        if not in_str:
            if ch in "([{":
                stack.append(ch)
            elif ch in ")]}":
                assert stack, f"Extra closing {ch!r} in {path.name}"
                top = stack.pop()
                assert "([{"[")]}".index(ch)] == top, f"Mismatch {top!r} vs {ch!r} in {path.name}"
        i += 1
    assert not stack and not in_str and in_block == 0, f"Unclosed delimiters in {path.name}: {stack}"


def verify_swift() -> None:
    drawer_files = sorted(SRC.glob("*.swift"))
    test_files = [
        TESTS / "HomeVillageLayoutTests.swift",
        TESTS / "HomeVillageIconTests.swift",
        TESTS / "HomeVillageArtTests.swift",
        TESTS / "DrawerLayoutTests.swift",
    ]
    for path in drawer_files + test_files:
        assert path.exists(), f"Missing {path}"
        check_swift_balance(path)
        txt = path.read_text(encoding="utf-8")
        assert ".onChange(of:" not in txt or not re.search(r"\.onChange\(of:[^)]+\)\s*\{\s*(?:\{|_,\s*\w+|\w+,\s*\w+\s+in)", txt), (
            f"iOS 17 .onChange syntax found in {path.name}"
        )
        assert "ContentUnavailableView" not in txt and ".symbolEffect" not in txt

    for pure in ("HomeNeighborhood.swift", "HomeVillageLayout.swift"):
        txt = (SRC / pure).read_text(encoding="utf-8")
        assert "import SwiftUI" not in txt and "import UIKit" not in txt, f"{pure} must stay pure Foundation/CoreGraphics"

    print(f"  [OK] {len(drawer_files)} Drawer Swift files + {len(test_files)} test files verified.")


def verify_proofs() -> None:
    for name in PROOF_FILES:
        p = PROOFS / name
        assert p.exists() and p.stat().st_size > 20_000, f"Missing or tiny proof: {p}"
        im = Image.open(p)
        assert im.width >= 1600 and im.height >= 900, f"Low-res proof {p.name}: {im.size}"
    print(f"  [OK] All {len(PROOF_FILES)} HOST RENDER proof PNGs verified.")


def verify_scope() -> None:
    # Include both committed diff from base and untracked/working-tree files
    diff_out = subprocess.check_output(["git", "diff", "--name-only", BASE_REF], cwd=ROOT, text=True).splitlines()
    status_out = subprocess.check_output(["git", "status", "--porcelain"], cwd=ROOT, text=True).splitlines()
    untracked = [line[3:].strip() for line in status_out if line.startswith("?? ")]
    changed = sorted(set(diff_out + untracked))
    assert changed, "No changed files detected!"
    bad = [p for p in changed if not p.startswith(ALLOWED_PREFIXES)]
    assert not bad, f"Strict scope violation! Unexpected modified files: {bad}"
    print(f"  [OK] Strict scope guard passed ({len(changed)} files strictly inside Home/Picker scope).")


def main() -> None:
    print("Running Home & Picker overhaul verification...")
    verify_pngs()
    verify_wavs()
    verify_swift()
    verify_proofs()
    verify_scope()
    print("ALL LOCAL HOME/PICKER OVERHAUL CHECKS PASSED.")


if __name__ == "__main__":
    main()
