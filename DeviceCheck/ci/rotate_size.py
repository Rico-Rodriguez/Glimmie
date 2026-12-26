from pathlib import Path
import os
import subprocess

out = Path(os.environ["GITHUB_WORKSPACE"]) / "out" / "small"
shot = out / "fair-after-rotate-attempt.png"
width = subprocess.check_output(["sips", "-g", "pixelWidth", str(shot)], text=True).strip().split()[-1]
height = subprocess.check_output(["sips", "-g", "pixelHeight", str(shot)], text=True).strip().split()[-1]
(out / "rotate-size.txt").write_text(f"{width}x{height}\n", encoding="utf-8")
print("rotate screenshot", width, height)
