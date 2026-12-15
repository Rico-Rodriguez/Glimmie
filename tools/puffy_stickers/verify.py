"""Run the platform-independent puffy sticker XCTests with Swift 6 on Linux.

This parses the native files first. The interpreter then sees only the core,
with publication attributes stripped and audio playback injected by tests. No checkout files are written.
"""
import re
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
game = root / "App/Sources/Games/PuffyStickers"
catalog = root / "App/Sources/Games/PuffyContent/PuffyContentCatalog.swift"
tests = sorted((root / "Tests").glob("Puffy*Tests.swift"))
docker = ["docker", "run", "--rm", "-i", "--network", "none",
          "-v", f"{root}:/src:ro", "-w", "/src", "swift:6.0"] if "--docker" in sys.argv else []
files = sorted(game.glob("*.swift")) + tests + [catalog]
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
    "import Foundation\nimport XCTest",
    catalog.read_text(encoding="utf-8"),
    before(storage, "/// Files bundled"),
    source("Store").replace("Bundle.main", 'Bundle(path: FileManager.default.currentDirectoryPath + "/App/Resources")!').replace("import Combine", "").replace(": ObservableObject", "").replace("@Published ", ""),
    source("Contact"),
    (game / "PuffyMannequinSnap.swift").read_text(encoding="utf-8"),
    (game / "PuffyPrincessPlayGeometry.swift").read_text(encoding="utf-8"),
    (game / "PuffyPrincessGarmentDrop.swift").read_text(encoding="utf-8"),
    (game / "PuffyPrincessStore.swift").read_text(encoding="utf-8").replace("import Combine", "").replace(": ObservableObject", "").replace("@Published ", ""),
    (game / "PuffyPeelPhysics.swift").read_text(encoding="utf-8"),
    before(source("Motion"), "/// One resolved face"),
    before(source("Feedback"), "    // Sound owns").replace("PuffyStickerFeedback.playContact", "{ _ in }") + "}",
    before(source("Sound"), "// Playback"),
]
suites = []
for path in tests:
    if path.name == "PuffyRasterArtTests.swift":
        # Parsed above; the raster suite exercises UIKit/CoreGraphics decoding
        # and the app's resource bundle, which the Linux runner cannot load.
        continue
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
