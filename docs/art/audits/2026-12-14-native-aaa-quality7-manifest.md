# Quality Pass 7: Puffy contact and Felt fabric

- Model: `gpt-6.3-astra`; branch `astra/native-aaa-quality7`.
- Base `f8ae3c9743b82087b61c854a692c735f72abc218`; app/tests `a0a6f228d7b74d1946d5b7c0b60c95757e5662ce`; artifact freeze `bfded835bc00308cbad31aae4e9a0935e3e93c2e`. Sixteen frozen paths plus this manifest, seventeen total.

| Mode | Defect fixed and limits |
| --- | --- |
| Puffy | Fixed-width slices could span the fold reversal and obscure the adhesive underside. Explicit crease, crest and lip vertices keep face/back classification on the correct interval. A coalesced valid release that first crosses lift at the final sample can display a brief 135 ms anchored replay from the original position/scale before travel. It does not replay an already-visible lift or animate under Reduce Motion. Real save success still gates the terminal effect. Selected generated gains: lift .38, adhesive release .34, press .44, return .28; one active haptic kind, seating. No UI layout, asset pack, landing squash program or save format replacement. |
| Felt | Smoothing a settled cutout used center compression. The contact now follows an off-center grip and stays clipped to its matte fabric silhouette; press and rub use local strands and different radii instead of shrinking the whole art. Does not change durable moves, swatches, pause behavior, saved crops or sound assets. |

## Verified and still open

- Independent exact app via WSL cached Swift 6 Docker: `python3 -B tools/verify_unpacking2_host.py`, **118/118 portable XCTest**, 0 failures, **79 Swift files parsed**. Focused real Swift results supplied by integrator were **48/48 Puffy and 9/9 Felt**, overlapping broader results. These compile extracted contact math, motion, cue/PCM and save logic with platform seams. Windows Storybook **11/11** (`py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`) and whitespace check from base through proof clean.
- `py -3.10 -B tools/render_quality7_puffy_host.py --check` validates domain constants and catalog assets; omit `--check` to render with Pillow. `python3 -B tools/felt_board/render_quality7_felt_host.py --check` verifies source nap recipe; omit to render with ffmpeg/librsvg.
- `docs/art/proof/native-aaa-quality7/puffy-contact-host.jpg`: 1784 × 1040, 165,635 bytes, SHA-256 `ffc5c9d3315f77de9ef4f356737e3e51c178dbe8ac7b2d1a85e82f047686300d`. Actual Princess Garden PNGs in the native sheet/board projection, captured as a mathematical .57-progress curl with .42 side grip and zero pull, plus an authored settled placement. It is not a recording of replay timing or final adhesion.
- `docs/art/proof/native-aaa-quality7/felt-contact-host.jpg`: 1787 × 1042, 314,911 bytes, SHA-256 `45994b8ff7ff087f12abb0b4e9da3f5617231d0f0c652b80cdf7d87cc5373097`. Original Princess cloth vectors and native swatch layout; representative contact at UV (.65,.40), small press and wider rub marks. Both sheets use equal relative 1024 × 768 iPad and 667 × 375 iPhone SE point boxes without real insets; system UI omitted.
- **No Apple runtime or hardware claim.** Test brief/slow crooked drags, coalesced release, cancel/invalid drop, the rendered underside under actual SwiftUI compositing, crown overlap/reversal, Reduce Motion and VoiceOver/Switch Control. Check real sound, tactile timing, press haptic count under audio interruption, frame pacing, touch latency and X05 on physical Apple devices.

## Exact changed paths

```text
M	App/Sources/Games/FeltBoard/FeltBoardMotion.swift
M	App/Sources/Games/FeltBoard/FeltBoardRoom.swift
M	App/Sources/Games/PuffyStickers/PuffyStickerContact.swift
M	App/Sources/Games/PuffyStickers/PuffyStickerFeedback.swift
M	App/Sources/Games/PuffyStickers/PuffyStickerMotion.swift
M	App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift
M	App/Sources/Games/PuffyStickers/PuffyStickerSound.swift
M	Tests/FeltBoardMotionTests.swift
M	Tests/PuffyContactTests.swift
M	Tests/PuffyStickerFeedbackTests.swift
M	Tests/PuffyStickerMotionTests.swift
M	Tests/PuffyStickerSoundTests.swift
A	docs/art/proof/native-aaa-quality7/felt-contact-host.jpg
A	docs/art/proof/native-aaa-quality7/puffy-contact-host.jpg
A	tools/felt_board/render_quality7_felt_host.py
A	tools/render_quality7_puffy_host.py
A	docs/art/audits/2026-12-14-native-aaa-quality7-manifest.md
```
