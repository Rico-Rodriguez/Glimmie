# Native Quality Pass 10: verification and exact manifest

- Model `gpt-6.3-astra`; branch `astra/native-aaa-quality10`.
- Requested base `3f3c462e7341d3bece309dd169ee93d5c65641f1`; final app `789bca8b761099c251174c19eaac77713d5ed0c7`; proof commit `32e4534c671dac90c5f4f870d702e8ac3bb72b07` precedes independent final Tidy change. Twelve changed paths including manifest.

| Area | What was fixed |
| --- | --- |
| Drawer | Only first valid release per Drawer appearance may claim navigation and its tile feedback; neighboring or stale releases do not route twice. No layout or route-identity redesign. |
| Aquarium | Held decor position now follows the newest input sample before a Canvas frame. Initial pickup preserves the grip, then blends by travel to the normal offset. Existing sway remains frame-timed; prior release and cancellation protections retained. |
| Potion Lab | A wish-serving checkpoint writes jar consumption, next wish and one payout receipt before transformation/audio/visible rack changes. Save failure keeps the same jar/wish for retry and tells the caregiver. Nonwish reusable tasting stays unchanged. |
| Tidy Classic | Hover, preview and snap now use final lifted finger aim and the same reach, rather than a stale animated prop near a slot. A quick move away cannot falsely reserve the slot; existing compatibility/reach remain. |
| Garden, Ice Cream, Pizza | Reviewed for scope, no product edits or additional performance claims. |

## Verification and proof

- Exact final app on cached Linux Swift 6 (WSL Docker), `python3 -B tools/verify_unpacking2_host.py`: **117/117 portable XCTest**, 0 failures, 79 Swift files parsed. Includes new Drawer gate case. Lane **3/3** targeted Tidy production-world regressions with platform seams and extracted Aquarium anchor logic were checked separately. Full Aquarium product test, Potion Apple test, real Drawer lifecycle and Apple application were not run. Windows Storybook **11/11** (`py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`). Whitespace clean from requested base through final app.
- WSL `python3 -B tools/render_quality10_aquarium_host.py --check` asserts proof coordinates (602,600) → (560,500) against the production helper and new integration test source; without the flag it renders via ffmpeg/librsvg.
- `docs/art/proof/native-aaa-quality10/aquarium-direct-contact-host.jpg`, 1784 × 1060, 202,295 bytes, SHA-256 `65ec75ab73ec2d4da9ce160bb9844bbad4d7bbb87729f880ce71dab4e69de603`: original reef, console and castle assets in true relative iPad 1024 × 768 and compact iPhone SE 667 × 375 no-inset point boxes. Fitted native stage and correctly continued room colors; explanatory touch/anchor dots, not a live gesture. Native chrome, sways and unrelated tank contents omitted. **Not iOS screenshots or measured latency.**
- Open device gates: interrupted and coalesced gestures at various event rates, actual short phone and iPad viewport with native chrome/VoiceOver/Switch Control, rapid neighboring drawer releases, Potion low-storage/cold re-open and exactly-once reward, touch-to-render/audio/haptics, 60 fps and X05. No Apple runtime or hardware metrics.

## Exact changed paths

```text
M	App/Sources/Drawer/DrawerView.swift
M	App/Sources/Games/Aquarium/AquariumSim.swift
M	App/Sources/Games/PotionLab/PotionGame.swift
M	App/Sources/Games/PotionLab/PotionSim.swift
M	App/Sources/Games/Tidy/TidyWorld.swift
M	Tests/AquariumTests.swift
M	Tests/DrawerLayoutTests.swift
M	Tests/PotionLabTests.swift
M	Tests/TidyTests.swift
A	docs/art/proof/native-aaa-quality10/aquarium-direct-contact-host.jpg
A	tools/render_quality10_aquarium_host.py
A	docs/art/audits/2026-12-14-native-aaa-quality10-manifest.md
```
