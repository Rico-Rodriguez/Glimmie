"""Run the platform-independent puffy sticker XCTests with Swift 6 on Linux.

This parses the native files first. The interpreter then sees only the core,
with SwiftUI's UnitPoint replaced by a pair of scalars, publication attributes
stripped, and audio playback injected by tests. No checkout files are written.
"""
import re
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
game = root / "App/Sources/Games/PuffyStickers"
tests = sorted((root / "Tests").glob("Puffy*Tests.swift"))
docker = ["docker", "run", "--rm", "-i", "--network", "none",
          "-v", f"{root}:/src:ro", "-w", "/src", "swift:6.0"] if "--docker" in sys.argv else []
files = sorted(game.glob("*.swift")) + tests
subprocess.run(docker + ["swiftc", "-frontend", "-parse",
                         *(p.relative_to(root).as_posix() for p in files)], cwd=root, check=True)


def source(name):
    return (game / f"PuffySticker{name}.swift").read_text(encoding="utf-8")


def before(text, marker):
    if marker not in text:
        raise RuntimeError(f"Host boundary moved, review {marker!r}")
    return text.split(marker, 1)[0]


storage = (root / "App/Sources/Shared/GameStorage.swift").read_text(encoding="utf-8")
parts = [
    "import Foundation\nimport XCTest\nstruct UnitPoint { let x: CGFloat; let y: CGFloat }",
    before(storage, "/// Files bundled"),
    source("Store").replace("import Combine", "").replace(": ObservableObject", "").replace("@Published ", ""),
    source("Contact"),
    before(source("Motion"), "private struct PuffyPeelWindow"),
    before(source("Feedback"), "    // Sound owns").replace("PuffyStickerFeedback.playContact", "{ _ in }") + "}",
    before(source("Sound"), "// Playback"),
]
suites = []
for path in tests:
    code = path.read_text(encoding="utf-8")
    if path.name == "PuffyStickerRoomTests.swift":
        # GameRegistry constructs SwiftUI game entries and needs the real app target.
        code, removed = re.subn(r"    func testStandaloneDrawerRoute.*?\n    }\n", "", code, flags=re.S)
        if removed != 1:
            raise RuntimeError("Review the drawer-route test exclusion")
    suite = re.search(r"final class (\w+): XCTestCase", code).group(1)
    methods = re.findall(r"func (test\w+)\(", code)
    entries = ", ".join(f'("{name}", {suite}.{name})' for name in methods)
    suites.append("testCase([" + entries + "])")
    parts.append(code)
parts.append("XCTMain([" + ", ".join(suites) + "])")
program = "\n".join(parts)
for line in ("import SwiftUI", "import AVFoundation", "@testable import Glimmie"):
    program = program.replace(line, "")
subprocess.run(docker + ["swift", "-"], input=program.encode(), cwd=root, check=True)
