# New Modes Identity: verification and exact changed paths

- Model: `gpt-6.3-astra`; branch: `astra/native-aaa-modes-identity`.
- Base: `9446bfd002a9b508aaffd9664fd61d5a683f0c17`; tested app: `3e4c588e7547e9728f6a34ec41c21f449bdb7f23`; proof: `12cd8e79ff01b0d85d82b399d9e735ece15c7ae4`.
- Scope: seven app, two test, two proof and one manifest path, twelve total. No existing asset or save schema replacement.

| Mode | Distinct identity | Save/accessibility boundary |
| --- | --- | --- |
| Water Paint | Provisional capillary ring and paper glint at the latest advancing brush sample; exact underlying registered dry/wet art; existing swish. | Existing 60-point side rail, viewport and mask persistence remain. Wet edge is presentation state removed on leave/release/cancel. Reduced motion suppresses the diffuse ring. |
| Window Fog | Warm framed glass and sill with fixed reflections and tracked condensation; separate low-gain glass squeak instead of shared paint swish. | Tap/drag normalize against the inset pane; the retained mask and cosmetic re-mist remain separate. Existing 59-point rail and save semantics unchanged. |
| Bubble Garden | Full interaction target while the centered membrane inflates; flower/critter/no-reveal pop tint with five short droplet accents; original puff/pop audio. | Existing zero-distance input, separate controls and protected plots remain. Reduced Motion skips the decorative inflate/burst. Full plots stay non-destructive. |

## Proof and checks

- **114/114 portable Swift XCTest cases**, no failures, 79 Swift source/test files parsed, Windows + WSL Swift 6 cached container. This inherited host harness includes the new pane and inflation arithmetic. It compiles extracted logic with temporary fixture state; it does not run SwiftUI, app audio, Apple gestures or the full native build. The prior branch base passed 112; external Apple tests not run.
- **11/11 Storybook** via `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`. Whitespace clean from base to proof. Portable command: `python3 -B tools/verify_unpacking2_host.py` in WSL from repository root.
- `python3 -B tools/render_modes_identity_host.py --check` checks source vector counts and two explicit viewport sizes; without `--check` it renders the source fixture with ffmpeg/librsvg. `docs/art/proof/native-aaa-modes-identity/three-modes-host.jpg`: 1320 × 2040, 222,709 bytes, SHA-256 `217adb4bb61ebf21e56e90bbc4f1bda74fcd3b32ff4813c124915eb4cc19a6b6`.
- The six panels use true relative landscape points (iPad 1024 × 768, iPhone SE 667 × 375, uniformly reduced on the sheet, zero-inset assumptions), original Unicorn/Fog Bunny/Meadow art, production mask/rail dimensions and static representative wet, glass and bubble states. Native icons, actual SwiftUI antialias/compositing, timed gestures, sound, hardware response and lifecycle events are not captured. Static wet glint direction and sample contact positions are selected fixture values.
- Device gates: check navigation legibility and inset pane hit mapping, gesture leave/re-entry and abort, persisted layers, physical phone/iPad safe areas, audio isolation and Reduce Motion, VoiceOver/Switch Control, touch latency/60 fps and X05. No Apple device/simulator access or physical measurements established.

## Paths

```text
M	App/Sources/Games/BubbleGarden/BubbleGardenMotion.swift
M	App/Sources/Games/BubbleGarden/BubbleGardenRoom.swift
M	App/Sources/Games/WaterPaint/WaterPaintContactFX.swift
M	App/Sources/Games/WaterPaint/WaterPaintRoom.swift
M	App/Sources/Games/WindowFog/WindowFogDetails.swift
M	App/Sources/Games/WindowFog/WindowFogFeedback.swift
M	App/Sources/Games/WindowFog/WindowFogRoom.swift
M	Tests/BubbleGardenMotionTests.swift
M	Tests/WindowFogDetailsTests.swift
A	docs/art/audits/2026-12-14-native-aaa-modes-identity-manifest.md
A	docs/art/proof/native-aaa-modes-identity/three-modes-host.jpg
A	tools/render_modes_identity_host.py
```
