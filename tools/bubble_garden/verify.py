"""Run portable Bubble Garden XCTests in cached, offline Swift 6 Docker.

Usage (Linux/WSL): python3 -B tools/bubble_garden/verify.py
Add --feedback-only to run during isolated feedback iteration.
All room Swift sources are parsed; UIKit rendering/playback is not executed.
"""
import re
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
room = root / "App/Sources/Games/BubbleGarden"
tests = root / "Tests"
docker = ["docker", "run", "--rm", "--pull=never", "-i", "--network", "none",
          "-v", f"{root}:/src:ro", "-w", "/src", "swift:6.0"]
subprocess.run(docker + ["swiftc", "-frontend", "-parse", *(
    str(p.relative_to(root)) for p in sorted(room.glob("*.swift")) + sorted(tests.glob("BubbleGarden*Tests.swift"))
)], check=True)


def read(path):
    return path.read_text(encoding="utf-8")


def before(text, marker):
    if marker not in text:
        raise RuntimeError(f"Review portable Swift boundary: {marker!r}")
    return text.split(marker, 1)[0]


feedback = before(read(room / "BubbleGardenFeedback.swift"), "    // Native cue bridge")
parts = ["import Foundation\nimport XCTest",
         feedback.replace("BubbleGardenFeedback.playContact", "{ _ in }") + "}"]
names = ["Feedback"]

if "--feedback-only" not in sys.argv:
    parts.extend([
        before(read(root / "App/Sources/Shared/GameStorage.swift"), "/// Files bundled"),
        read(room / "BubbleGardenStore.swift").replace("import Combine", "")
        .replace(": ObservableObject", "").replace("@Published ", ""),
        read(room / "BubbleGardenMotion.swift")
    ])
    names.extend(["Store", "Motion"])

suites = []
for name in names:
    code = read(tests / f"BubbleGarden{name}Tests.swift").replace("@testable import Glimmie", "")
    suite = re.search(r"final class (\w+): XCTestCase", code).group(1)
    methods = re.findall(r"func (test\w+)\(", code)
    if not methods:
        raise RuntimeError(f"No tests selected for {name}")
    suites.append("testCase([" + ", ".join(f'("{m}", {suite}.{m})' for m in methods) + "])")
    parts.append(code)
parts.append("XCTMain([" + ", ".join(suites) + "])")
subprocess.run(docker + ["swift", "-"], input="\n".join(parts).encode(), check=True)
