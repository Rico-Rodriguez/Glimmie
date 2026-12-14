"""Run existing portable new-mode verification on WSL using cached Swift 6."""
import os
import re
import struct
import subprocess
import tempfile
import wave
from pathlib import Path

import verify_native_new_modes as audit


def inspect_seat_audio():
    names = ("clink", "tink", "tok", "thud", "click", "pat", "plunk")
    folder = audit.ROOT / "App/Resources/Games/Tidy"
    peaks = []
    for name in names:
        with wave.open(str(folder / (name + ".wav")), "rb") as clip:
            assert clip.getsampwidth() == 2
            data = clip.readframes(clip.getnframes())
        peak = max(abs(value) for (value,) in struct.iter_unpack("<h", data))
        assert 0 < peak < 32767, (name, peak)
        peaks.append(peak)
    print(f"{len(peaks)} material seat PCM clips; largest stored peak {max(peaks)}/32767 (not mixed playback)",flush=True)


def include_durability(args, scratch):
    # The earlier reusable suite uses an explicit test allowlist. Add only
    # the newly scoped Unpacking recovery suite to its temporary test runner.
    name = "UnpackingDurabilityTests"
    native = audit.TESTS / (name + ".swift")
    code = native.read_text(encoding="utf-8").replace("@testable import Glimmie", "")
    methods = re.findall(r"func (test\w+)\(", code)
    if not methods:
        raise RuntimeError("No new Unpacking durability cases found")
    candidate = scratch / native.name
    candidate.write_text(code, encoding="utf-8")
    runner = scratch / "main.swift"
    text = runner.read_text(encoding="utf-8")
    tail = "])\n"
    if not text.endswith(tail):
        raise RuntimeError("Review prior test-runner insertion boundary")
    cases = ", ".join(f'("{method}", {name}.{method})' for method in methods)
    runner.write_text(text[:-len(tail)] + f",\ntestCase([{cases}])\n" + tail, encoding="utf-8")
    where = args.index("-o")
    return [*args[:where], str(candidate), *args[where:]]


def main():
    inspect_seat_audio()
    run = subprocess.run
    with tempfile.TemporaryDirectory(prefix="unpacking2-verify-") as folder:
        scratch = Path(folder).resolve()
        repo = audit.ROOT
        base = [
            "docker", "run", "--rm", "--pull=never", "--network", "none",
            "--user", f"{os.getuid()}:{os.getgid()}",
            "-v", f"{repo}:{repo}:ro", "-v", f"{scratch}:{scratch}:rw",
            "-w", str(repo), "-e", f"HOME={scratch}", "swift:6.0",
        ]

        def command(args, *pos, **kw):
            if args[0] == "swiftc":
                if "-whole-module-optimization" in args:
                    args = include_durability(args,scratch)
                return run([*base, *args], *pos, **kw)
            if Path(args[0]) == scratch / "check":
                # Same userspace as compilation and unique scratch data for
                # temporary Documents, fixture state and suite recovery paths.
                return run([*base, *args], *pos, **kw)
            return run(args, *pos, **kw)

        subprocess.run = command
        try:
            audit.parse()
            audit.run(scratch)
        finally:
            subprocess.run = run


if __name__ == "__main__":
    main()
