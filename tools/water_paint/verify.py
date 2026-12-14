"""Parse Water Paint and run production store/mask and cue rules on offline Swift 6."""
import re
import subprocess
from pathlib import Path

root = Path(__file__).resolve().parents[2]
room = root / "App/Sources/Games/WaterPaint"
tests = root / "Tests"
docker = ["docker", "run", "--rm", "--pull=never", "-i", "--network", "none",
          "-v", f"{root}:/src:ro", "-w", "/src", "swift:6.0"]


def read(path):
    return path.read_text(encoding="utf-8")


def prefix(path, boundary):
    source = read(path)
    if boundary not in source:
        raise RuntimeError(f"Review host boundary: {path.name} / {boundary}")
    return source.split(boundary, 1)[0]


subprocess.run(docker + ["swiftc", "-frontend", "-parse", *(
    str(p.relative_to(root)) for p in sorted(room.glob("*.swift"))
    + sorted(tests.glob("WaterPaint*Tests.swift")) + [tests / "RevealContourTests.swift"]
)], check=True)
feedback = prefix(room / "WaterPaintFeedback.swift", "    // Reuse the short Aquarium")
storage = prefix(root / "App/Sources/Shared/GameStorage.swift", "/// Files bundled")
model = read(room / "WaterPaintStore.swift")
parts = ["import Foundation\nimport XCTest", storage,
         feedback.replace("WaterPaintFeedback.playCue", "{ _ in }") + "}",
         model.replace("import Combine", "").replace(": ObservableObject", "").replace("@Published ", "")]
parts.append(read(room / "RevealContour.swift"))
suites = []
for name in ("WaterPaintStore", "WaterPaintFeedback", "RevealContour"):
    code = read(tests / f"{name}Tests.swift").replace("@testable import Glimmie", "")
    suite = re.search(r"final class (\w+): XCTestCase", code).group(1)
    methods = re.findall(r"func (test\w+)\(", code)
    if not methods:
        raise RuntimeError(f"No tests selected: {suite}")
    suites.append("testCase([" + ", ".join(f'("{m}", {suite}.{m})' for m in methods) + "])")
    parts.append(code)
parts.append("XCTMain([" + ", ".join(suites) + "])")
subprocess.run(docker + ["swift", "-"], input="\n".join(parts).encode(), check=True)
