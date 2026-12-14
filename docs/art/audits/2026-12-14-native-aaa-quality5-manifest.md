# Native Quality Pass 5: verification and exact manifest

- Model: `gpt-6.3-astra`; branch: `astra/native-aaa-quality5`.
- Base: `712a048d466d8d5b66c5d6df8d7856f9974eb6ea`. App and tests: `1818e09aca3626ebb1307fec77bcbc0a42571886`. Host proof: `e00d50d52fee9b7a6d72cf51a7b2aa1db00ff268`.
- Eleven app/test paths, two proof paths and this manifest: fourteen total. Only four concrete defects fixed, no product changes to other modes or shared code.

| Area | Source defect and disposition |
| --- | --- |
| Unpacking | A fast drag arriving as touch down + up could tap the item instead of moving it. Route a release at least 14 points away through the existing move/seat path. The new host-executed case checks no duplicate tap, final support and a saved settled target even before animation completes. |
| Aquarium | Gesture interruption, modal entry or navigation could leave decor held or produce release-like behavior. Cancel without drop or Return, restore the original decor position and clear gesture state. Existing valid release, art and dock remain. |
| Spa | Interruption could leave a tool/thing attached or let stale release apply it. Restore a dragged thing to its origin, clear active tool and carry state, and skip release effects/application. Existing valid drops and room art unchanged. |
| Potion Lab | The rack and mixed brew could be altered before a failed write. Build and write a complete candidate first; publish/animate only after success. A failed write retains the old rack and brew and reports a clear message. Existing confirmation and payout journaling retained. |

## Host results and limits

- Cached WSL Swift 6: `python3 -B tools/verify_unpacking2_host.py` executed **113/113 portable XCTest**, 0 failures, 79 Swift files parsed. One new Unpacking case executed; the Aquarium, Spa and Potion-specific XCTest methods were added but did not execute in that project-extraction harness. The integrator separately syntax-parsed station files. Source checks do not establish Apple app behavior, background callbacks or on-device filesystem guarantees.
- Storybook **11/11** via `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`; source whitespace clean. No audio assets changed or physical audio/haptic checks performed.
- `python3 -B tools/render_quality5_aquarium_host.py --check` verifies the source castle/gesture fixture. Without `--check` builds the evidence sheet via ffmpeg/librsvg.
- `docs/art/proof/native-aaa-quality5/aquarium-cancel-host.jpg`, 1784 × 1060, 202,942 bytes, SHA-256 `ca85391f25431c2a49ca37f76ba5287331d3a27f4a1274262db5e92452f3ddc5`. Original source reef, tank and castle, actual fitted stage/proportional room planes and test coordinates, zero-inset boxes at true relative landscape 1024 × 768 and 667 × 375 points. Castle is drawn at its protected x=340 sand position throughout; dashed hand path/Return marker are explanatory, not a held frame or new UI. Native glyphs, chrome and transient animation omitted. Not an iOS screenshot.
- Real-device gates: reproduce the canceled Aquarium/Spa gestures in-app, including background/book and normal endings; force and retry a Potion save failure, check no overwritten creation or payout duplicate; release seated Unpacking props quickly on actual phone and iPad and verify taps/drag/assist still distinct. Check safe areas, comprehension, VoiceOver/Switch Control, physical feedback and X05. No device rendering, 60 fps or measured latency claims.

## Exact changed paths

```text
M	App/Sources/Games/Aquarium/AquariumGame.swift
M	App/Sources/Games/Aquarium/AquariumSim.swift
M	App/Sources/Games/PotionLab/PotionGame.swift
M	App/Sources/Games/PotionLab/PotionSim.swift
M	App/Sources/Games/Spa/SpaGame.swift
M	App/Sources/Games/Spa/SpaSim.swift
M	App/Sources/Games/Tidy/UnpackingWorld.swift
M	Tests/AquariumTests.swift
M	Tests/PotionLabTests.swift
M	Tests/SpaTests.swift
M	Tests/UnpackingDurabilityTests.swift
A	docs/art/audits/2026-12-14-native-aaa-quality5-manifest.md
A	docs/art/proof/native-aaa-quality5/aquarium-cancel-host.jpg
A	tools/render_quality5_aquarium_host.py
```
