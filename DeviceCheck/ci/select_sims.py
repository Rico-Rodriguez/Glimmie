import json
import os
import subprocess

raw = subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"])
data = json.loads(raw)["devices"]
phones = []
for runtime, devices in data.items():
    if "iOS" not in runtime:
        continue
    for device in devices:
        if device.get("isAvailable") and "iPhone" in device["name"]:
            phones.append((runtime, device["name"], device["udid"]))

print("PHONES")
for row in phones:
    print(" ", row)


def pick(pred):
    hits = [p for p in phones if pred(p[1])]
    ios18 = [p for p in hits if "iOS-18" in p[0] or "18-" in p[0]]
    pool = ios18 or hits
    return pool[0] if pool else None


small = pick(lambda n: "SE" in n) or pick(lambda n: "iPhone 16e" in n) or (phones[0] if phones else None)
large = (
    pick(lambda n: n == "iPhone 16 Pro")
    or pick(lambda n: "iPhone 16 Pro" in n and "Max" not in n)
    or pick(lambda n: "iPhone 16" in n)
    or small
)
if not small or not large:
    raise SystemExit("no iPhone simulator available")

with open(os.environ["GITHUB_ENV"], "a", encoding="utf-8") as handle:
    handle.write(f"SIM_SMALL={small[2]}\nSIM_LARGE={large[2]}\n")
    handle.write(f"SIM_SMALL_NAME={small[1]}\nSIM_LARGE_NAME={large[1]}\n")
print("SMALL", small)
print("LARGE", large)
for udid in (small[2], large[2]):
    subprocess.run(["xcrun", "simctl", "boot", udid], check=False)
