#!/usr/bin/env python3
"""Comprehensive local verification suite for Felt Board AAA fabric overhaul."""
from __future__ import annotations

import re
import struct
import wave
from pathlib import Path

from PIL import Image, ImageStat

ROOT = Path(__file__).resolve().parents[2]
RES_DIR = ROOT / "App/Resources/Games/FeltBoard"
SRC_DIR = ROOT / "App/Sources/Games/FeltBoard"
TEST_DIR = ROOT / "Tests"
PROOF_DIR = ROOT / "docs/art/proof/native-aaa-felt-overhaul"

EXPECTED_SCENES = {
    "princess": ["princess", "crown", "carriage", "rose", "knight_cat", "castle_banner", "tea_teapot", "songbird"],
    "unicorn": ["unicorn", "rainbow", "star", "foal", "fluffy_cloud", "sun_felt", "flower_tuft", "pine_tree"],
    "mermaid": ["mermaid", "seahorse", "shell", "kelp", "starfish", "whale_baby", "jellyfish", "treasure_chest"],
    "fairy": ["fairy", "bunny", "mushroom", "butterfly", "hedgehog", "lantern", "fern_bush", "fox_cub"],
    "bakery": ["bear", "cupcake", "cake", "whisk", "croissant", "teapot_bakery", "cookie_star", "berry_pie"],
    "aquarium": ["clownfish", "octopus", "turtle", "coral", "angelfish", "crab", "sand_castle", "anemone"],
}
EXPECTED_WAVS = ["felt_pick.wav", "felt_lift.wav", "felt_smooth.wav", "felt_press.wav", "felt_seat.wav", "felt_tuck.wav"]


def check_no_near_black_rgb(im: Image.Image, label: str) -> None:
    extrema = im.convert("RGB").getextrema()
    assert all(lo >= 32 for (lo, _) in extrema), f"{label} contains near-black pixels: extrema={extrema}"


def verify_png_assets() -> None:
    print("Checking PNG assets in", RES_DIR)
    # 1. Tray and nap tile
    tray = Image.open(RES_DIR / "tray-felt.png")
    assert tray.size == (512, 1536) and tray.mode == "RGB", f"tray bad size/mode: {tray.size} {tray.mode}"
    check_no_near_black_rgb(tray, "tray-felt.png")

    nap = Image.open(RES_DIR / "wool-nap-tile.png")
    assert nap.size == (256, 256) and nap.mode == "RGBA", f"nap tile bad size/mode: {nap.size} {nap.mode}"

    # 2. Six 2x boards
    for sid in EXPECTED_SCENES:
        p = RES_DIR / f"board-{sid}.png"
        assert p.exists(), f"missing {p}"
        im = Image.open(p)
        assert im.size == (2048, 1536) and im.mode == "RGB", f"{p.name} bad size/mode: {im.size} {im.mode}"
        check_no_near_black_rgb(im, p.name)
        st = ImageStat.Stat(im)
        assert max(st.stddev) > 14.0, f"{p.name} unexpectedly flat: {st.stddev}"

    # 3. Forty-eight 4x fuzzy cutouts
    all_keys = [k for ks in EXPECTED_SCENES.values() for k in ks]
    assert len(all_keys) == 48 and len(set(all_keys)) == 48
    for key in all_keys:
        p = RES_DIR / f"piece-{key}.png"
        assert p.exists(), f"missing {p}"
        im = Image.open(p)
        assert im.size == (512, 512) and im.mode == "RGBA", f"{p.name} bad size/mode: {im.size} {im.mode}"
        a_hist = im.split()[3].histogram()
        opaque = sum(a_hist[235:])
        halo = sum(a_hist[12:235])
        assert opaque > 18000, f"{p.name} too small opaque area: {opaque}"
        assert halo > 1800, f"{p.name} lacks fuzzy fibrous edge halo: {halo}"
        # Check opaque interior pixels for zero near-black
        px = im.load()
        min_lum = 999
        for y in range(0, 512, 2):
            for x in range(0, 512, 2):
                r, g, b, a = px[x, y]
                if a >= 200:
                    min_lum = min(min_lum, max(r, g, b))
        assert min_lum >= 40, f"{p.name} opaque pixel near-black maxRGB={min_lum}"

    print("  [OK] 6 boards, tray, nap tile, and 48 fuzzy cutouts verified.")


def verify_wav_audio() -> None:
    print("Checking WAV audio in", RES_DIR)
    for name in EXPECTED_WAVS:
        p = RES_DIR / name
        assert p.exists(), f"missing {p}"
        with wave.open(str(p), "rb") as wf:
            assert wf.getnchannels() == 1, f"{name} not mono"
            assert wf.getsampwidth() == 2, f"{name} not 16-bit"
            assert wf.getframerate() == 22050, f"{name} not 22050 Hz"
            n = wf.getnframes()
            assert 2200 <= n <= 12000, f"{name} unexpected frames {n}"
            samples = struct.unpack(f"<{n}h", wf.readframes(n))
            assert samples[0] == 0 and samples[-1] == 0, f"{name} non-zero endpoints"
            peak = max(abs(s) for s in samples)
            assert 2500 < peak < 14000, f"{name} unexpected peak {peak}"
    print("  [OK] All 6 bespoke wool WAV clips verified.")


def check_balanced_delimiters(text: str, filename: str) -> None:
    """Rough Swift-aware delimiter balance check ignoring comments and string literals."""
    stack: list[str] = []
    pairs = {"(": ")", "[": "]", "{": "}"}
    closing = {v: k for k, v in pairs.items()}
    i = 0
    n = len(text)
    in_line_comment = False
    block_depth = 0
    in_str = False
    in_multi_str = False

    while i < n:
        ch = text[i]
        nxt = text[i : i + 2]
        tri = text[i : i + 3]

        if in_line_comment:
            if ch == "\n":
                in_line_comment = False
            i += 1
            continue
        if block_depth > 0:
            if nxt == "/*":
                block_depth += 1
                i += 2
            elif nxt == "*/":
                block_depth -= 1
                i += 2
            else:
                i += 1
            continue
        if in_multi_str:
            if tri == '"""':
                in_multi_str = False
                i += 3
            else:
                i += 1
            continue
        if in_str:
            if ch == "\\":
                i += 2
            elif ch == '"':
                in_str = False
                i += 1
            else:
                i += 1
            continue

        if nxt == "//":
            in_line_comment = True
            i += 2
        elif nxt == "/*":
            block_depth = 1
            i += 2
        elif tri == '"""':
            in_multi_str = True
            i += 3
        elif ch == '"':
            in_str = True
            i += 1
        elif ch in pairs:
            stack.append(ch)
            i += 1
        elif ch in closing:
            assert stack and stack[-1] == closing[ch], f"{filename} mismatched {ch} at idx {i}"
            stack.pop()
            i += 1
        else:
            i += 1
    assert not stack, f"{filename} unclosed delimiters: {stack}"


def verify_swift_contracts() -> None:
    print("Checking Swift source and test contracts...")
    swift_files = sorted(SRC_DIR.glob("*.swift")) + sorted(TEST_DIR.glob("FeltBoard*Tests.swift"))
    assert len(swift_files) == 13, f"expected 8 source + 5 test swift files, got {len(swift_files)}"

    for sf in swift_files:
        txt = sf.read_text(encoding="utf-8")
        check_balanced_delimiters(txt, sf.name)
        assert "@Observable" not in txt, f"{sf.name} uses iOS 17 @Observable"
        # Check no iOS 17 zero-arg or 2-arg onChange
        for m in re.finditer(r"\.onChange\(of:[^)]+\)\s*\{([^\n]+)", txt):
            body_head = m.group(1).strip()
            assert " in" in body_head and "," not in body_head.split(" in", 1)[0], (
                f"{sf.name} uses non-iOS-16 .onChange closure signature: {body_head}"
            )

    store_txt = (SRC_DIR / "FeltBoardStore.swift").read_text(encoding="utf-8")
    art_txt = (SRC_DIR / "FeltBoardArt.swift").read_text(encoding="utf-8")
    room_txt = (SRC_DIR / "FeltBoardRoom.swift").read_text(encoding="utf-8")
    physics_txt = (SRC_DIR / "FeltBoardClothPhysics.swift").read_text(encoding="utf-8")

    for sid, keys in EXPECTED_SCENES.items():
        for k in keys:
            assert f'"{k}"' in store_txt, f"missing {k} in FeltBoardStore.swift"
            assert f'"{k}"' in art_txt, f"missing {k} in FeltBoardArt.swift"

    # Zero Puffy sticker curl/peel clones in Swift code (comments excluded)
    code_only = "\n".join(
        line.split("//", 1)[0] for line in (room_txt + "\n" + physics_txt).splitlines()
    )
    for forbidden in ("PuffyRoll", "PuffyLift", "adhesive", "peelBack", "stickerSheet"):
        assert forbidden not in code_only, f"forbidden clone token {forbidden}"

    print("  [OK] 13 Swift source & test files verified (iOS 16 APIs, 48 keys, delimiters, zero sticker-clone).")


def verify_host_proofs() -> None:
    print("Checking HOST RENDER proofs in", PROOF_DIR)
    required = [
        "felt-f1.png", "felt-f2.png", "felt-f3.png", "felt-f4.png",
        "felt-sequence.png", "felt-sequence.gif", "felt-6-boards-showcase.png",
    ]
    for name in required:
        p = PROOF_DIR / name
        assert p.exists() and p.stat().st_size > 50_000, f"missing/tiny proof {name}"
    print("  [OK] All 7 labeled HOST RENDER proof artifacts verified.")


def main() -> None:
    verify_png_assets()
    verify_wav_audio()
    verify_swift_contracts()
    verify_host_proofs()
    print("ALL FELT BOARD OVERHAUL CHECKS PASSED.")


if __name__ == "__main__":
    main()
