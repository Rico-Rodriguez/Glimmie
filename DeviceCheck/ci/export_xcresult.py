import os
import pathlib
import subprocess

root = pathlib.Path("Sugarwing/sim/Logs/Test")
out = pathlib.Path(os.environ["GITHUB_WORKSPACE"]) / "out" / "xcresult"
out.mkdir(parents=True, exist_ok=True)
results = list(root.glob("*.xcresult")) if root.exists() else []
(out / "found.txt").write_text("\n".join(str(p) for p in results), encoding="utf-8")
for index, result in enumerate(results):
    dest = out / f"attachments-{index}"
    dest.mkdir(exist_ok=True)
    commands = [
        ["xcrun", "xcresulttool", "export", "attachments", "--path", str(result), "--output-path", str(dest)],
        ["xcrun", "xcresulttool", "get", "--legacy", "--format", "json", "--path", str(result)],
    ]
    for cmd_index, cmd in enumerate(commands):
        proc = subprocess.run(cmd, capture_output=True, text=True)
        (dest / f"cmd-{cmd_index}.txt").write_text(proc.stdout + "\n" + proc.stderr, encoding="utf-8")
