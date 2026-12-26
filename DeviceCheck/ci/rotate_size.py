from pathlib import Path
import os
import subprocess
import sys

try:
    from PIL import Image
except Exception:
    subprocess.check_call([sys.executable, "-m", "pip", "install", "pillow"])
    from PIL import Image

out = Path(os.environ["GITHUB_WORKSPACE"]) / "out" / "small"
image = Image.open(out / "fair-after-rotate-attempt.png")
(out / "rotate-size.txt").write_text(f"{image.size[0]}x{image.size[1]}\n", encoding="utf-8")
print("rotate screenshot", image.size)
