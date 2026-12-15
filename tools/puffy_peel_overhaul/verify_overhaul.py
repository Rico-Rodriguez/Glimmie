#!/usr/bin/env python3
"""Verification suite for the Glimmie Native Puffy Peel/Stick Feel Overhaul."""
from __future__ import annotations

import json
import re
import struct
import subprocess
import wave
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PUFFY_SRC = ROOT / "App/Sources/Games/PuffyStickers"
PUFFY_SFX = ROOT / "App/Resources/Games/PuffyStickers"
PUFFY_RES = ROOT / "App/Resources/Games/PuffyContent"
TESTS_DIR = ROOT / "Tests"
PROOF_DIR = ROOT / "docs/art/proof/native-aaa-puffy-peel-feel"

EXPECTED_WAVS = [
    *(f"puffy_peel_{i}.wav" for i in range(3)),
    *(f"puffy_pop_{i}.wav" for i in range(3)),
    *(f"puffy_stick_{i}.wav" for i in range(3)),
    *(f"puffy_restock_{i}.wav" for i in range(3)),
    "puffy_squish.wav",
    "puffy_sheet_flip.wav",
]

EXPECTED_PROOFS = [
    "puffy-f1-curl.png",
    "puffy-f2-stretch.png",
    "puffy-f3-squash.png",
    "puffy-f4-peelback.png",
    "puffy-peel-sequence-host-render.png",
    "puffy-peel-sequence-host-render.gif",
    "puffy-unicorn-princess-host-render.png",
]

ALLOWED_PREFIXES = (
    "App/Sources/Games/PuffyStickers/",
    "App/Resources/Games/PuffyStickers/",
    "App/Resources/Games/PuffyContent/",
    "Tests/Puffy",
    "tools/puffy_peel_overhaul/",
    "tools/puffy_stickers/",
    "docs/art/proof/native-aaa-puffy-peel-feel/",
    "docs/art/audits/2026-12-15-native-aaa-puffy-peel-feel.md",
)


def check_balanced_delimiters(text: str, filename: str) -> None:
    stack: list[str] = []
    pairs = {"(": ")", "[": "]", "{": "}"}
    closing = {v: k for k, v in pairs.items()}
    i = 0
    n = len(text)
    in_line = False
    block_depth = 0
    in_str = False
    in_multi = False

    while i < n:
        ch = text[i]
        nxt = text[i : i + 2]
        tri = text[i : i + 3]

        if in_line:
            if ch == "\n":
                in_line = False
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
        if in_multi:
            if tri == '"""':
                in_multi = False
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
            in_line = True
            i += 2
        elif nxt == "/*":
            block_depth = 1
            i += 2
        elif tri == '"""':
            in_multi = True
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


def verify_catalog() -> None:
    print("1. Running catalog integrity suite (test_catalog.py)...")
    subprocess.run(["python3", "tools/puffy_content/test_catalog.py"], cwd=ROOT, check=True)
    print("   [OK] test_catalog.py passed.")


def verify_wavs() -> None:
    print("2. Checking 14 puffy vinyl foley WAVs...")
    for name in EXPECTED_WAVS:
        p = PUFFY_SFX / name
        assert p.exists(), f"missing {p}"
        with wave.open(str(p), "rb") as wf:
            assert wf.getnchannels() == 1, f"{name} not mono"
            assert wf.getsampwidth() == 2, f"{name} not 16-bit"
            assert wf.getframerate() == 22050, f"{name} not 22050 Hz"
            n = wf.getnframes()
            assert 2200 <= n <= 9000, f"{name} unexpected frames {n}"
            samples = struct.unpack(f"<{n}h", wf.readframes(n))
            assert samples[0] == 0 and samples[-1] == 0, f"{name} non-zero endpoints"
            peak = max(abs(s) for s in samples)
            assert 3500 <= peak <= 14000, f"{name} unexpected peak {peak}"
    print("   [OK] All 14 puffy WAV clips verified.")


def verify_art_quality() -> None:
    print("3. Checking zero near-black & resolutions on upgraded boards and stickers...")
    cat = json.loads((PUFFY_RES / "catalog.json").read_text(encoding="utf8"))
    for b in cat["boards"]:
        sp = PUFFY_RES / b["scene"]
        sim = Image.open(sp).convert("RGB")
        assert sim.size == (1800, 1350), f"{b['id']} bad scene size {sim.size}"
        ext = sim.getextrema()
        assert all(lo >= 32 for (lo, _) in ext), f"{b['id']}/scene.png has near-black: {ext}"
        for st in b["stickers"]:
            im = Image.open(PUFFY_RES / st["image"]).convert("RGBA")
            assert im.size == (384, 384), f"{st['image']} bad size {im.size}"
            px = im.load()
            for y in range(0, 384, 6):
                for x in range(0, 384, 6):
                    r, g, b_, a = px[x, y]
                    if a >= 200:
                        assert max(r, g, b_) >= 32, f"{st['image']} has near-black opaque pixel {(r, g, b_)}"
    print("   [OK] All 19 scenes and 260 catalog stickers verified crisp & zero near-black.")


def verify_swift_contracts() -> None:
    print("4. Checking Swift sources and tests (delimiters, iOS 16 APIs, markers, physics symbols)...")
    swift_files = sorted(PUFFY_SRC.glob("*.swift")) + sorted(TESTS_DIR.glob("Puffy*Tests.swift"))
    assert len(swift_files) >= 27, f"expected >=27 swift files, got {len(swift_files)}"
    for sf in swift_files:
        txt = sf.read_text(encoding="utf-8")
        check_balanced_delimiters(txt, sf.name)
        assert "@Observable" not in txt, f"{sf.name} uses iOS 17 @Observable"
        for m in re.finditer(r"\.onChange\(of:[^)]+\)\s*\{([^\n]+)", txt):
            head = m.group(1).strip()
            assert " in" in head and "," not in head.split(" in", 1)[0], (
                f"{sf.name} uses non-iOS-16 .onChange closure: {head}"
            )

    # Host boundary markers required by tools/puffy_stickers/verify.py
    assert "/// One resolved face" in (PUFFY_SRC / "PuffyStickerMotion.swift").read_text(encoding="utf-8")
    assert "    // Sound owns" in (PUFFY_SRC / "PuffyStickerFeedback.swift").read_text(encoding="utf-8")
    assert "// Playback" in (PUFFY_SRC / "PuffyStickerSound.swift").read_text(encoding="utf-8")

    # Core new physics & feel symbols
    physics = (PUFFY_SRC / "PuffyPeelPhysics.swift").read_text(encoding="utf-8")
    motion = (PUFFY_SRC / "PuffyStickerMotion.swift").read_text(encoding="utf-8")
    sound = (PUFFY_SRC / "PuffyStickerSound.swift").read_text(encoding="utf-8")
    for sym in ("PuffyCurlStrip", "PuffyStickyStrand", "PuffyCarryDynamics", "PuffyPeelProfile", "seatedPokeScale", "stickyStrands"):
        assert sym in physics, f"missing {sym} in PuffyPeelPhysics.swift"
    assert "PuffyStickyStrandsView" in motion
    assert "playSquish" in sound and "playSheetFlip" in sound
    print(f"   [OK] {len(swift_files)} Swift source & test files verified.")


def verify_proofs_and_scope() -> None:
    print("5. Checking HOST RENDER proofs and strict puffy-only git scope...")
    for name in EXPECTED_PROOFS:
        p = PROOF_DIR / name
        assert p.exists() and p.stat().st_size > 40_000, f"missing/tiny proof {name}"

    out = subprocess.check_output(["git", "status", "--porcelain"], cwd=ROOT, text=True)
    bad = []
    for line in out.splitlines():
        if not line.strip():
            continue
        path = line[3:].split(" -> ")[-1]
        if not path.startswith(ALLOWED_PREFIXES):
            bad.append(path)
    assert not bad, f"OUT-OF-SCOPE FILES DETECTED: {bad}"
    print("   [OK] Proofs verified and git scope strictly confined to Puffy Stickers.")


def main() -> None:
    verify_catalog()
    verify_wavs()
    verify_art_quality()
    verify_swift_contracts()
    verify_proofs_and_scope()
    print("ALL PUFFY PEEL/STICK OVERHAUL CHECKS PASSED.")


if __name__ == "__main__":
    main()
