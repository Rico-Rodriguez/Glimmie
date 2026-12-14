"""Parse Window Fog Swift, then execute portable tests using the cached Swift 6 Docker image.

Run from a WSL checkout: python3 -B tools/window_fog/verify.py
Use --feedback-only during isolated feedback iteration. App playback/rendering
is not exercised by this platform-independent runner.
"""
import re
import subprocess
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
room = root / "App/Sources/Games/WindowFog"
test_root = root / "Tests"
all_tests = sorted(test_root.glob("WindowFog*Tests.swift"))
docker = ["docker", "run", "--rm", "--pull=never", "-i", "--network", "none",
          "-v", f"{root}:/src:ro", "-w", "/src", "swift:6.0"]
subprocess.run(docker + ["swiftc", "-frontend", "-parse", *(
    str(p.relative_to(root)) for p in sorted(room.glob("*.swift")) + all_tests
)], check=True)


def read(path):
    return path.read_text(encoding="utf-8")


feedback = read(room / "WindowFogFeedback.swift")
stub_boundary = "    // Native cue bridge"
if stub_boundary not in feedback:
    raise RuntimeError("Review Window Fog audio playback bridge before running on Linux")
parts = ["import Foundation\nimport XCTest",
         feedback.split(stub_boundary, 1)[0].replace(
             "WindowFogFeedback.playCue", "{ _ in }") + "}"]
portable = [test_root / "WindowFogFeedbackTests.swift"]

if "--feedback-only" not in sys.argv:
    storage = read(root / "App/Sources/Shared/GameStorage.swift")
    boundary = "/// Files bundled"
    if boundary not in storage:
        raise RuntimeError("Review GameStorage host boundary")
    model = read(room / "WindowFogStore.swift")
    parts.extend([storage.split(boundary, 1)[0],
                  model.replace("import Combine", "").replace(": ObservableObject", "")
                  .replace("@Published ", "")])
    portable.append(test_root / "WindowFogStoreTests.swift")

suites = []
for path in portable:
    code = read(path).replace("@testable import Glimmie", "")
    suite = re.search(r"final class (\w+): XCTestCase", code).group(1)
    methods = re.findall(r"func (test\w+)\(", code)
    if not methods:
        raise RuntimeError(f"No tests selected in {path}")
    suites.append("testCase([" + ", ".join(f'("{m}", {suite}.{m})' for m in methods) + "])")
    parts.append(code)
parts.append("XCTMain([" + ", ".join(suites) + "])")
subprocess.run(docker + ["swift", "-"], input="\n".join(parts).encode(), check=True)
