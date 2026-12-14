# Native Quality Pass 3: proof and exact path manifest

- Selected model: `gpt-6.3-astra`.
- Branch: `astra/native-aaa-quality3`.
- Audited base: `6799e8341a0017e02be224a97de3e71127dfc265`.
- App and test freeze: `4c41d672b2c023ea3938aa97a1d220ce95779431`; host proof integrated at `b4533b443e4c6570a2035098c516f21542b2b602`.
- Seventeen paths before this manifest; eighteen including it. Subsequent notes in the ranked audit do not add paths.

## Independent checks

- Cached Linux Swift 6 Docker, WSL: `python3 -B tools/verify_unpacking2_host.py` executed **112 portable XCTest cases, zero failures**. Uses extracted model logic and temporary isolated fixtures, repository read-only in the container. This includes the added Unpacking durability case. It does not run the entire app, the Apple-only UI suites, individual new Aquarium/Garden/Pizza/Spa XCTest cases, or the native Water Paint/Window Fog gesture callback ordering. Those remain review/device gates.
- Windows: `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline` **11/11**. `git diff --check 6799e83..b4533b4` clean.
- WSL: `python3 -B tools/render_quality3_paint_host.py --check` confirms the two geometry fixtures and the 323 committed + 264 provisional cell example. Without `--check`, recreate the JPEG using ffmpeg with librsvg.
- `docs/art/proof/native-aaa-quality3/paint-interrupt-host.jpg` (1787 × 1044, 139,443 bytes, SHA-256 `7411d20c521dc874ceb5dfb7aac45e6ff99b48f5a6ef130f418da40ac061e04b`). Native Unicorn vector layers and normalized cell masks, drawn at equal landscape point scale 1024 × 768 and 667 × 375 with the 60-point left tool rail reserved. Panels distinguish saved, preview and interrupted states. This static host replay is **not** iOS, Apple gesture execution, disk verification, measured safe areas, actual chrome, haptics, audibility or frame timing.

## Aquarium Apple CI follow-up

- Apple run 49332352132 reported one failure in 803 tests: the quick-release fixture supplied raw finger x = 560 while asking for carried art x = 560. The production FingerLift mapping intentionally places the art 42 points left (100 × 0.42) and 100 points up at this interior contact; the observed x = 518 matches that mapping.
- Corrected the fixture input to (602, 600), retained its expected x = 560 and added y = 500. It still releases away from the prior Return hover without sending a move or a frame tick, and asserts the decor stays in the tank and is released. Production behavior is unchanged.
- Executed the original Swift FingerLift point and inverse functions in a Linux Swift 6 container with the production bounds (top 122, bottom 834, width 1024). They confirm both the observed old (518, 500) and corrected (560, 500) art anchors. This is a geometry check, not a rerun of Apple XCTest.

## Exact changed paths

```text
M	App/Sources/Games/Aquarium/AquariumSim.swift
M	App/Sources/Games/BubbleGarden/BubbleGardenRoom.swift
M	App/Sources/Games/Garden/GardenSim.swift
M	App/Sources/Games/Pizza/PizzaSim.swift
M	App/Sources/Games/Spa/SpaGame.swift
M	App/Sources/Games/Tidy/UnpackingView.swift
M	App/Sources/Games/Tidy/UnpackingWorld.swift
M	App/Sources/Games/WaterPaint/WaterPaintRoom.swift
M	App/Sources/Games/WindowFog/WindowFogRoom.swift
M	Tests/AquariumTests.swift
M	Tests/GardenTests.swift
M	Tests/PizzaTests.swift
M	Tests/SpaTests.swift
M	Tests/UnpackingDurabilityTests.swift
A	docs/art/audits/2026-12-14-native-aaa-quality3-manifest.md
A	docs/art/audits/2026-12-14-native-aaa-quality3-ranked-audit.md
A	docs/art/proof/native-aaa-quality3/paint-interrupt-host.jpg
A	tools/render_quality3_paint_host.py
```
