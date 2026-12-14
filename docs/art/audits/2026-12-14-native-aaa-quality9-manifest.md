# Quality Pass 9: wet paper, breath on glass, and bubble membrane

- Model `gpt-6.3-astra`; branch `astra/native-aaa-quality9`.
- Base `3f3c462e7341d3bece309dd169ee93d5c65641f1`; app/test freeze `a24d515ad24cdd864c426896f6861bd31496754d`; source proof `fb9af66b7a03a297ea17c7d4e3e240cc0a34b1ca`.
- Twelve code/test paths, two proof paths, this document: fifteen total. No unrelated game, save schema, artwork tables or release files changed.

| Mode | Source behavior |
| --- | --- |
| Water Paint | Up to nine distinct temporary moisture deposits at newly revealed contact points, spaced at least 10 points. They spread and dry within .86s while the underlying exact reveal remains. Reduce Motion skips this transient trail. No new brush mask or timer pressure. |
| Window Fog | Refog parks the former cleared pane via the existing protected store and immediately commits the new state. A .64s decorative breath cloud and thin rim spread from the lower pane only through previously clear cells. Another contact/history/navigation can stop the presentation. Reduced Motion changes the pane immediately. The existing glass wipe stays; refog has a short bundled puff at gain .14 plus one tactile request. No microphone or durable animation effects. |
| Bubble Garden | While held, the membrane compresses and stretches along the actual pull direction, up to 17% axial expansion and 10% across-axis compression, without changing the semantic hit region. Release drops the strain; existing pop/reveal rules and saved plots remain. The same quiet pop clip remains and actual pop is the sole tactile request in that interaction. |

## Independent host checks

- Exact corrected app via WSL cached Linux Swift 6: `python3 -B tools/verify_unpacking2_host.py`, **118/118 portable XCTest**, zero failures, **81 source/test files parsed**. The native Fog playback method was moved after the portable extraction boundary following an earlier host-only compile failure; no playback policy change from that relocation. Focused Bubble **12/12** and focused Fog **7/7** are overlapping evidence. Water damp trail's two new pure Swift cases ran separately **2/2**, not included in 118. These checks do not run SwiftUI, iOS gestures or app playback.
- Windows Storybook **11/11** (`py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`); whitespace clean from base through proof. WSL `python3 -B tools/render_quality9_material_host.py --check` verifies source constants, original vector data and equal-scale fixtures; run without `--check` to render via ffmpeg/librsvg.
- `docs/art/proof/native-aaa-quality9/material-contact-host.jpg`, 1320 × 2040, 216,226 bytes, SHA-256 `9b48a69e70c1051230a7b01539a7de0c0e31ad4215818f96c59dece71bef5618`. Source Unicorn, Fog Bunny and Meadow; representative deposits drying over unchanged reveal; masked breath snapshots at .27/.23s; held stretch with displacement (58,−38) points. Exact relative zero-inset landscape 1024 × 768 / 667 × 375 point boxes. The clip/gradient composition is a host recreation; native icons, interactions, sound and measured timings were not captured. **Not iOS screenshots.**
- Apple device gates: verify live wet trail and idle exit, real refog/wipe/cancel and protected parked pane, accidental-pop prevention and actual grab contact, Reduce Motion, real layout/accessibility, latency/audio/haptic timing, frame pacing and X05. No device or 60 fps claim.

## Exact paths

```text
M	App/Sources/Games/BubbleGarden/BubbleGardenFeedback.swift
M	App/Sources/Games/BubbleGarden/BubbleGardenMotion.swift
M	App/Sources/Games/BubbleGarden/BubbleGardenRoom.swift
M	App/Sources/Games/WaterPaint/WaterPaintContactFX.swift
A	App/Sources/Games/WaterPaint/WaterPaintDampTrail.swift
M	App/Sources/Games/WaterPaint/WaterPaintRoom.swift
M	App/Sources/Games/WindowFog/WindowFogDetails.swift
M	App/Sources/Games/WindowFog/WindowFogFeedback.swift
M	App/Sources/Games/WindowFog/WindowFogRoom.swift
M	Tests/BubbleGardenMotionTests.swift
A	Tests/WaterPaintDampTrailTests.swift
M	Tests/WindowFogDetailsTests.swift
A	docs/art/audits/2026-12-14-native-aaa-quality9-manifest.md
A	docs/art/proof/native-aaa-quality9/material-contact-host.jpg
A	tools/render_quality9_material_host.py
```
