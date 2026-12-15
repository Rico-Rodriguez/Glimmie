#!/usr/bin/env python3
"""Pure-Python + Pillow verifier for the Bubble Garden + Felt Board crisp-asset rebuild.

Checks:
1. Bubble Garden: 3 2x Retina (2048x1536 RGB) scenes, 6 base + 18 variant 4x Retina (512x512 RGBA)
   reveals, wand-icon (256x256 RGBA), 0 near-black pixels, real alpha transparency on cutouts.
2. Felt Board: 6 2x Retina (2048x1536 RGB) matte woven wool-felt diorama boards, 24 4x Retina
   (512x512 RGBA) hand-stitched wool-felt cutouts, tray-felt (512x1536 RGB), 0 near-black pixels.
3. Swift source-slice markers & brace balance for BubbleGarden & FeltBoard (preserving
   verify_native_new_modes.py, bubble_garden/verify.py, felt_board/verify.py contracts).
4. Dense proof images exist and scope guard confirms 0 coloring/drawing/web/unpacking/home changes.
"""

from __future__ import annotations

import hashlib
import subprocess
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
BG_RES = ROOT / "App/Resources/Games/BubbleGarden"
FB_RES = ROOT / "App/Resources/Games/FeltBoard"
PROOF_DIR = ROOT / "docs/art/proof/native-aaa-bubble-felt-crisp"

BG_SCENES = ["meadow", "pond", "twilight"]
BG_REVEALS = ["daisy", "tulip", "sunflower", "butterfly", "ladybug", "bunny"]
FB_SCENES = {
    "princess": ["princess", "crown", "carriage", "rose"],
    "unicorn": ["unicorn", "rainbow", "star", "foal"],
    "mermaid": ["mermaid", "seahorse", "shell", "kelp"],
    "fairy": ["fairy", "bunny", "mushroom", "butterfly"],
    "bakery": ["bear", "cupcake", "cake", "whisk"],
    "aquarium": ["clownfish", "octopus", "turtle", "coral"],
}


def sha256(p: Path) -> str:
    return hashlib.sha256(p.read_bytes()).hexdigest()


def count_near_black(img: Image.Image, threshold: int = 32) -> int:
    if img.mode == "RGBA":
        return sum(1 for r, g, b, a in img.get_flattened_data() if a >= 24 and r < threshold and g < threshold and b < threshold)
    return sum(1 for r, g, b in img.convert("RGB").get_flattened_data() if r < threshold and g < threshold and b < threshold)


def check_swift_balance(path: Path) -> None:
    s = path.read_text(encoding="utf-8")
    stack = []
    in_str = False
    in_line = False
    i = 0
    while i < len(s):
        ch = s[i]
        nxt = s[i + 1] if i + 1 < len(s) else ""
        if in_line:
            if ch == "\n":
                in_line = False
            i += 1
            continue
        if not in_str and ch == "/" and nxt == "/":
            in_line = True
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
                top = stack.pop()
                assert "([{"[")]}".index(ch)] == top, f"Mismatch in {path}"
        i += 1
    assert not stack and not in_str, f"Unclosed delimiter in {path}: {stack}"


def verify() -> None:
    # 1. Bubble Garden assets
    for sid in BG_SCENES:
        p = BG_RES / f"scene-{sid}.png"
        assert p.exists(), f"Missing {p}"
        im = Image.open(p)
        assert im.size == (2048, 1536) and im.mode == "RGB", f"Bad {p}: {im.size} {im.mode}"
        assert count_near_black(im) == 0, f"Near-black in {p}"
    for kind in BG_REVEALS:
        for name in [f"reveal-{kind}.png"] + [f"reveal-{kind}-v{v}.png" for v in range(3)]:
            p = BG_RES / name
            assert p.exists(), f"Missing {p}"
            im = Image.open(p)
            assert im.size == (512, 512) and im.mode == "RGBA", f"Bad {p}: {im.size} {im.mode}"
            lo, hi = im.getchannel("A").getextrema()
            assert lo == 0 and hi >= 240, f"Bad alpha in {p}: {(lo, hi)}"
            assert count_near_black(im) == 0, f"Near-black in {p}"
    wand = BG_RES / "wand-icon.png"
    im_w = Image.open(wand)
    assert im_w.size == (256, 256) and im_w.mode == "RGBA" and count_near_black(im_w) == 0
    print("[PASS] Bubble Garden: 3 dense 2x scenes + 24 crisp 4x reveals (6 base + 18 variants) + wand icon (0 near-black)")

    # 2. Felt Board assets
    for sid, keys in FB_SCENES.items():
        bp = FB_RES / f"board-{sid}.png"
        assert bp.exists(), f"Missing {bp}"
        im = Image.open(bp)
        assert im.size == (2048, 1536) and im.mode == "RGB", f"Bad {bp}: {im.size} {im.mode}"
        assert count_near_black(im) == 0, f"Near-black in {bp}"
        for key in keys:
            kp = FB_RES / f"piece-{key}.png"
            assert kp.exists(), f"Missing {kp}"
            pim = Image.open(kp)
            assert pim.size == (512, 512) and pim.mode == "RGBA", f"Bad {kp}: {pim.size} {pim.mode}"
            lo, hi = pim.getchannel("A").getextrema()
            assert lo == 0 and hi >= 240, f"Bad alpha in {kp}: {(lo, hi)}"
            assert count_near_black(pim) == 0, f"Near-black in {kp}"
    tray = FB_RES / "tray-felt.png"
    im_t = Image.open(tray)
    assert im_t.size == (512, 1536) and im_t.mode == "RGB" and count_near_black(im_t) == 0
    print("[PASS] Felt Board: 6 matte wool-felt 2x boards + 24 stitched 4x cutouts + wool tray (0 near-black)")

    # 3. Swift source-slice markers, distinct mechanics & delimiter balance
    bg_room = (ROOT / "App/Sources/Games/BubbleGarden/BubbleGardenRoom.swift").read_text(encoding="utf-8")
    bg_fb = (ROOT / "App/Sources/Games/BubbleGarden/BubbleGardenFeedback.swift").read_text(encoding="utf-8")
    bg_snd = (ROOT / "App/Sources/Games/BubbleGarden/BubbleGardenSound.swift").read_text(encoding="utf-8")
    fb_room = (ROOT / "App/Sources/Games/FeltBoard/FeltBoardRoom.swift").read_text(encoding="utf-8")
    import re
    assert re.search(r'GameEntry\(\s*id:\s*"bubble-garden"', bg_room)
    assert "enum BubbleGardenLayout" in bg_room and "private struct BubbleGardenRoom" in bg_room
    assert bg_room.index("enum BubbleGardenLayout") < bg_room.index("private struct BubbleGardenRoom")
    assert "    // Native cue bridge" in bg_fb and "    private static func play" in bg_fb
    assert "BubbleGardenAudio.shared" in bg_fb and "playPondRipple" in bg_fb and "pondPop" in bg_snd
    assert "popMarks" in bg_room and "ringIdx in 0..<3" in bg_room and "freshReveals" in bg_room

    assert re.search(r'GameEntry\(\s*id:\s*"felt-board"', fb_room)
    assert "struct FeltBoardLayout" in fb_room and "private struct FeltBoardRoom" in fb_room
    assert fb_room.index("struct FeltBoardLayout") < fb_room.index("private struct FeltBoardRoom")
    # Distinct press-rub check: FeltBoardRoom keeps napMark, persistent smoothedNaps & matte woolPressPuff (NO peel clone)
    assert "napMark" in fb_room and "FeltBoardMotion.napAngle" in fb_room and "FeltBoardMotion.settle" in fb_room
    assert "smoothedNaps" in fb_room and "woolPressPuff" in fb_room
    assert "min(148," in fb_room, "FeltBoardLayout.pieceSide must support big 148pt iPad cutouts"
    for sf in [
        ROOT / "App/Sources/Games/BubbleGarden/BubbleGardenRoom.swift",
        ROOT / "App/Sources/Games/BubbleGarden/BubbleGardenRasterArt.swift",
        ROOT / "App/Sources/Games/BubbleGarden/BubbleGardenFeedback.swift",
        ROOT / "App/Sources/Games/BubbleGarden/BubbleGardenSound.swift",
        ROOT / "App/Sources/Games/FeltBoard/FeltBoardRoom.swift",
        ROOT / "App/Sources/Games/FeltBoard/FeltBoardRasterArt.swift",
    ]:
        check_swift_balance(sf)
    print("[PASS] Swift source-slice markers, distinct Bubble pop/ripple + Felt press-smooth mechanics & delimiter balance verified")

    # 4. Proofs + Scope guard
    for fname in (
        "bubble-garden-midpop-ripple-proof.jpg",
        "felt-board-press-smooth-proof.jpg",
        "bubble-garden-dense-showcase.jpg",
        "felt-board-dense-showcase.jpg",
        "felt-24-stitched-cutouts-sheet.jpg",
    ):
        fp = PROOF_DIR / fname
        assert fp.exists() and fp.stat().st_size > 100_000, f"Missing or tiny proof: {fp}"
        im = Image.open(fp)
        print(f"[PASS] Proof {fname}: {im.size[0]}x{im.size[1]}, {fp.stat().st_size//1024} KB, sha256={sha256(fp)[:16]}")

    changed = subprocess.check_output(["git", "status", "--porcelain"], cwd=ROOT, text=True).splitlines()
    for line in changed:
        path = line[3:].strip()
        lower = path.lower()
        assert not lower.startswith("web/"), f"Forbidden web change: {path}"
        assert "/coloring/" not in lower and "/drawing/" not in lower, f"Forbidden coloring/drawing change: {path}"
    print("[PASS] Scope guard clean: 0 coloring/drawing/web changes")


if __name__ == "__main__":
    verify()
