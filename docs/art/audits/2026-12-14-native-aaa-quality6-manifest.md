# Native Quality Pass 6: verification and exact manifest

- Model: `gpt-6.3-astra`; branch: `astra/native-aaa-quality6`.
- Starting ref: `cc84100b516d9d091c73ae7c5f94e5a12782d50d`; final app/tests: `bf9c7148aab31da0f9b7d7c928b0b030369564f6`; proof: `eeb1c91540d37412f06c4fccafd36ed80093df77`.
- Eight app/test paths, two proof paths and this manifest, eleven total. Excluded modes and shared code untouched.

| Mode | Source defect and fix |
| --- | --- |
| Unpacking | A shallow box-edge overlap rejected an otherwise clear floor drop. Preview and seating now share nearby clearance math (less than 28 design points), while rejecting a deep hit and preserving boxes. Host test verifies a real drop moves from requested x609 to x618, left edge 575 vs box edge 574, foot at 748. |
| Ice Cream | Bingsu used to evict early decorations at capacity. Keep existing decorations, add only what fits up to 48, and ignore the overflow of a full dish. |
| Dress Up | A runway timer could finish while hidden. Cancel on loss of active phase or view disappearance and guard completion while inactive; keep completed state intact, and suppress its decorative burst with Reduce Motion. |
| Garden | A canceled scene grab could trigger normal release behavior or leave decor/tools unlike their prior state. Restore provisional decor, release held inputs on interruptions and retain already worked progress such as a half press. No fake tap/drop/return. |

## Host verification and proof

- Exact app freeze via WSL `python3 -B tools/verify_unpacking2_host.py` (cached Swift 6 in Docker, temporary fixtures): **112/112 portable XCTest**, 0 failures, **79 Swift files parsed**. The new Slippers floor test executed; scoped Unpacking **5/5** overlaps these 112. The Garden owner additionally ran the extracted cancellation logic against stand-ins; this is not Apple XCTest. Two new Garden and one Ice Cream Apple-coupled XCTest methods not executed by the host. Win Storybook **11/11** (`py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`), whitespace clean from base through proof.
- WSL `python3 -B tools/render_quality6_unpacking_host.py --check` verifies exact floor test geometry and production layout constants; without `--check` renders with pillow and ffmpeg/librsvg. `docs/art/proof/native-aaa-quality6/unpacking-floor-seat-host.jpg` (1785 × 1060, 224,604 bytes, SHA-256 `a05471e79654d070226781518d248470557138db9d17c4312eaa7da4fc72e4fc`): original bedroom and layered untinted slipper art; simplified obstruction and annotated requested/accepted footprints, true relative zero-inset iPad 1024 × 768 and iPhone SE 667 × 375 point fixtures. Actual native UI, safe-area, audio, haptics and animation omitted; not an iOS screenshot.
- Device gates: execute Apple build and new cases; try edge and deep releases, verify live cue and final seating on iPad/phone, fill Bingsu, suspend/reopen runway and test Garden cancel amid queued touches. Check real low-storage/lifecycle paths, VoiceOver/Switch Control, touch latency, haptic/audio timing/feel, frame pacing and X05. No physical or 60 fps claim.

## Exact paths

```text
M	App/Sources/Games/DressUp/DressUpView.swift
M	App/Sources/Games/Garden/GardenGame.swift
M	App/Sources/Games/Garden/GardenSim.swift
M	App/Sources/Games/IceCream/IceCreamSim.swift
M	App/Sources/Games/Tidy/UnpackingWorld.swift
M	Tests/GardenTests.swift
M	Tests/IceCreamTests.swift
M	Tests/UnpackingDurabilityTests.swift
A	docs/art/audits/2026-12-14-native-aaa-quality6-manifest.md
A	docs/art/proof/native-aaa-quality6/unpacking-floor-seat-host.jpg
A	tools/render_quality6_unpacking_host.py
```
