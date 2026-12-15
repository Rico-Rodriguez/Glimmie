#!/usr/bin/env python3
"""Pure-Python + Pillow verifier for the Bubble Garden AAA physics & art overhaul.

Validates:
1. All Bubble Garden raster assets (2x scenes, 4x reveals, grounded soap-bottle,
   hollow-hoop bubble-wand with alpha==0 interior, tilted wand-icon) + zero near-black.
2. Swift delimiter balance, portable source-slice markers, pure Foundation boundaries
   for BubbleGardenLayout and BubbleGardenMotion, and iOS 16 API compatibility.
3. Both HOST RENDER sequence & 3-scene viewport proofs exist cleanly.
4. Strict Bubble Garden scope guard (zero changes to WaterPaint, Drawing, Coloring,
   Web, FeltBoard, WindowFog, PuffyStickers, Unpacking, Shared, or project.yml).
"""
from __future__ import annotations

import hashlib
import re
import subprocess
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
RES = ROOT / "App/Resources/Games/BubbleGarden"
SRC = ROOT / "App/Sources/Games/BubbleGarden"
TESTS = ROOT / "Tests"
PROOFS = ROOT / "docs/art/proof/native-aaa-bubble-overhaul"

ALLOWED_PREFIXES = (
    "App/Sources/Games/BubbleGarden/",
    "App/Resources/Games/BubbleGarden/",
    "Tests/BubbleGarden",
    "tools/bubble_garden/",
    "docs/art/proof/native-aaa-bubble-overhaul/",
    "docs/art/audits/2026-12-15-native-aaa-bubble-overhaul-manifest.md",
)


def sha256(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def count_near_black(img: Image.Image, threshold: int = 32) -> int:
    if img.mode == "RGBA":
        return sum(1 for r, g, b, a in img.get_flattened_data() if a >= 24 and r < threshold and g < threshold and b < threshold)
    return sum(1 for r, g, b in img.convert("RGB").get_flattened_data() if r < threshold and g < threshold and b < threshold)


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
                assert "([{"[")]}".index(ch)] == top, f"Delimiter mismatch {top!r} vs {ch!r} in {path.name}"
        i += 1
    assert not stack and not in_str and in_block == 0, f"Unclosed state in {path.name}: stack={stack} str={in_str} block={in_block}"


def verify() -> None:
    # 1. Assets
    for sid in ("meadow", "pond", "twilight"):
        p = RES / f"scene-{sid}.png"
        assert p.exists(), f"Missing {p}"
        im = Image.open(p)
        assert im.size == (2048, 1536) and im.mode == "RGB", f"Bad {p}: {im.size} {im.mode}"
        assert count_near_black(im) == 0, f"Near-black pixels in {p}"

    for kind in ("daisy", "tulip", "sunflower", "butterfly", "ladybug", "bunny"):
        for name in [f"reveal-{kind}.png"] + [f"reveal-{kind}-v{v}.png" for v in range(3)]:
            p = RES / name
            assert p.exists(), f"Missing {p}"
            im = Image.open(p)
            assert im.size == (512, 512) and im.mode == "RGBA", f"Bad {p}: {im.size} {im.mode}"
            lo, hi = im.getchannel("A").getextrema()
            assert lo == 0 and hi >= 240, f"Bad alpha in {p}: {(lo, hi)}"
            assert count_near_black(im) == 0, f"Near-black pixels in {p}"

    bottle = Image.open(RES / "soap-bottle.png")
    assert bottle.size == (512, 512) and bottle.mode == "RGBA"
    assert bottle.getchannel("A").getextrema()[0] == 0 and bottle.getchannel("A").getextrema()[1] >= 250
    assert count_near_black(bottle) == 0

    wand = Image.open(RES / "bubble-wand.png")
    assert wand.size == (512, 512) and wand.mode == "RGBA"
    assert count_near_black(wand) == 0
    hoop_center_px = wand.getpixel((int(round(0.5005 * 512)), int(round(0.3002 * 512))))
    assert hoop_center_px[3] == 0, f"Hollow wand hoop center must be transparent (alpha=0), got {hoop_center_px}"

    wicon = Image.open(RES / "wand-icon.png")
    assert wicon.size == (256, 256) and wicon.mode == "RGBA"
    assert count_near_black(wicon) == 0
    print("[PASS] Assets: 3 scenes (2048x1536), 24 reveals (512x512), soap-bottle, hollow bubble-wand, wand-icon (0 near-black)")

    # 2. Swift source contracts & iOS 16 compatibility
    swift_files = sorted(SRC.glob("*.swift")) + sorted(TESTS.glob("BubbleGarden*Tests.swift"))
    for sf in swift_files:
        check_swift_balance(sf)
        text = sf.read_text(encoding="utf-8")
        assert "@Observable" not in text, f"Forbidden iOS 17 @Observable in {sf.name}"
        assert ".sensoryFeedback" not in text, f"Forbidden iOS 17 .sensoryFeedback in {sf.name}"
        assert ".symbolEffect" not in text, f"Forbidden iOS 17 .symbolEffect in {sf.name}"
        assert not re.search(r"\.onChange\s*\(\s*of:[^)]+\)\s*\{\s*\}", text), f"Zero-arg iOS 17 onChange in {sf.name}"

    room_text = (SRC / "BubbleGardenRoom.swift").read_text(encoding="utf-8")
    assert re.search(r'GameEntry\(\s*id:\s*"bubble-garden"', room_text)
    assert "enum BubbleGardenLayout" in room_text and "private struct BubbleGardenRoom" in room_text
    layout_slice = room_text[room_text.index("enum BubbleGardenLayout"):room_text.index("private struct BubbleGardenRoom")]
    for forbidden in ("Color", "GraphicsContext", "Path(", "UIImage", "Image("):
        assert forbidden not in layout_slice, f"BubbleGardenLayout must stay pure Foundation (found {forbidden})"
    for req in ("bottleFrame", "bottleMouthCenter", "wandHoopRadius", "wandRestPosition", "seatedRevealCenter", "groundHorizonY"):
        assert req in layout_slice, f"Missing {req} in BubbleGardenLayout"

    motion_text = (SRC / "BubbleGardenMotion.swift").read_text(encoding="utf-8")
    assert motion_text.splitlines()[0] == "import Foundation"
    assert "import SwiftUI" not in motion_text and "import UIKit" not in motion_text and "import CoreGraphics" not in motion_text
    for sym in ("BubbleGardenSim", "BubbleWindField", "BubbleContour", "BubbleGardenMetrics"):
        assert sym in motion_text, f"Missing {sym} in BubbleGardenMotion.swift"

    fb_text = (SRC / "BubbleGardenFeedback.swift").read_text(encoding="utf-8")
    assert fb_text.splitlines()[0] == "import Foundation"
    assert "    // Native cue bridge" in fb_text and "    private static func playContact" in fb_text
    fb_head = fb_text.split("    // Native cue bridge", 1)[0]
    assert "Sound." not in fb_head and "BubbleGardenAudio" not in fb_head

    snd_text = (SRC / "BubbleGardenSound.swift").read_text(encoding="utf-8")
    assert "final class BubbleGardenAudio" in snd_text
    for cue in ("dip", "dipRelease", "blow", "move", "breeze", "merge", "split", "popSmall", "pop", "popBig", "pondPop"):
        assert f"case .{cue}" in snd_text or cue in snd_text

    print("[PASS] Swift contracts: delimiter balance, pure Foundation slices, iOS 16 API safety, all physics & sound cues")

    # 3. HOST RENDER proofs
    for fname in ("bubble-garden-sequence-host-render.jpg", "bubble-garden-3scenes-host-render.jpg"):
        fp = PROOFS / fname
        assert fp.exists() and fp.stat().st_size > 100_000, f"Missing/small proof: {fp}"
        im = Image.open(fp)
        print(f"[PASS] Proof {fname}: {im.size[0]}x{im.size[1]}, {fp.stat().st_size // 1024} KB, sha256={sha256(fp)[:16]}")

    # 4. Strict scope guard
    branch = subprocess.check_output(["git", "branch", "--show-current"], cwd=ROOT, text=True).strip()
    assert branch == "astra/native-aaa-bubble-overhaul", f"Wrong branch: {branch}"
    porcelain = subprocess.check_output(["git", "status", "--porcelain"], cwd=ROOT, text=True).splitlines()
    for line in porcelain:
        path = line[3:].strip().split(" -> ")[-1]
        assert any(path.startswith(pref) for pref in ALLOWED_PREFIXES), f"Out-of-scope file changed: {path}"
    diff_files = subprocess.check_output(["git", "diff", "--name-only", "origin/main"], cwd=ROOT, text=True).splitlines()
    for path in diff_files:
        assert any(path.startswith(pref) for pref in ALLOWED_PREFIXES), f"Out-of-scope diff vs origin/main: {path}"
    print("[PASS] Scope guard clean: 100% Bubble Garden files only on astra/native-aaa-bubble-overhaul")


if __name__ == "__main__":
    verify()
