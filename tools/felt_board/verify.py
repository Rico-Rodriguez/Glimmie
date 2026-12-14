"""Parse native Felt Board Swift and execute portable XCTest with cached Swift 6 Docker."""
import re
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
room = root / "App/Sources/Games/FeltBoard"
tests = root / "Tests"
docker = ["docker", "run", "--rm", "--pull=never", "--network", "none", "-i",
          "-v", f"{root}:/src:ro", "-w", "/src", "swift:6.0"]
subprocess.run(docker + ["swiftc", "-frontend", "-parse", *(
    str(p.relative_to(root)) for p in sorted(room.glob("*.swift")) + sorted(tests.glob("FeltBoard*Tests.swift"))
)], check=True)


def read(path):
    return path.read_text(encoding="utf-8")


def before(text, marker):
    if marker not in text:
        raise RuntimeError(f"Review portable boundary {marker!r}")
    return text.split(marker, 1)[0]


feedback = before(read(room / "FeltBoardFeedback.swift"), "    // Native cue bridge.")
sound = before(read(room / "FeltBoardSound.swift"), "// Platform playback")
parts = ["import Foundation\nimport XCTest",
         feedback.replace("FeltBoardFeedback.playCue", "{ _ in }") + "}",
         sound.replace("import AVFoundation", "")]
names = ["Feedback"]
if "--feedback-only" not in sys.argv:
    parts.extend([
        before(read(root / "App/Sources/Shared/GameStorage.swift"), "/// Files bundled"),
        read(room / "FeltBoardStore.swift").replace("import Combine", "")
        .replace(": ObservableObject", "").replace("@Published ", ""),
        read(room / "FeltBoardMotion.swift")
    ])
    names.extend(["Store", "Motion"])

suites = []
for name in names:
    code = read(tests / f"FeltBoard{name}Tests.swift").replace("@testable import Glimmie", "")
    suite = re.search(r"final class (\w+): XCTestCase", code).group(1)
    methods = re.findall(r"func (test\w+)\(", code)
    if not methods:
        raise RuntimeError(f"No tests selected for {name}")
    suites.append("testCase([" + ", ".join(f'("{m}", {suite}.{m})' for m in methods) + "])")
    parts.append(code)
parts.append("XCTMain([" + ", ".join(suites) + "])")
subprocess.run(docker + ["swift", "-"], input="\n".join(parts).encode(), check=True)
