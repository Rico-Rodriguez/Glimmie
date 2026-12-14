"""Execute the same production Home layout and XCTest on Swift Linux."""
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parents[1]
layout = (root / "App/Sources/Drawer/HomeVillageLayout.swift").read_text(encoding="utf-8")
tests = (root / "Tests/HomeVillageLayoutTests.swift").read_text(encoding="utf-8")
tests = tests.replace("@testable import Glimmie", "")
names = re.findall(r"    func (test\w+)\(", tests)
assert names
cases = ", ".join(f'("{name}", HomeVillageLayoutTests.{name})' for name in names)
program = layout + "\n" + tests + "\nXCTMain([testCase([" + cases + "])])\n"
subprocess.run(["docker", "run", "--rm", "--pull=never", "--network", "none",
                "-i", "swift:6.0", "swift", "-"], input=program.encode(), check=True)
