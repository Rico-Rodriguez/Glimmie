# Native Unpacking — hinged carton pickup verification

- Model: GPT-6.3 Astra (`gpt-6.3-astra`); branch `astra/native-aaa-overhaul-unpacking`.
- Continuation base `68836b759b4978c30ec4a433a44834362a757b26`. Tested source and proof checkpoint `ffad9b8ff81627da439808fdb508620380257510` (20:56:56 UTC commit time).
- Native Unpacking only; no main, Classic/Shuffle, other game modes, Drawing, Coloring or Web edits.

## What changed

- Closed boxes retain the taped cardboard art. After contact opens one, real rear/side/front flaps hinge open and the genuine next queued item becomes visible above the opaque front lip. The preview reads `remaining.first` and does not reserve or duplicate an item. The actual object can be taken before animation finishes. Reduced Motion goes immediately to the open presentation only for an actually opened box.
- A single tap on the closed box opens it without taking the first item. A new tap stages the actual visible item, or a drag can open, pick up and seat the same item even when only the down/up platform samples arrive. Once taken, the queue shows the next object. Pickup transfers ownership once; cancelling retains a staged item and an invalid drop does not delete it. Undo/reopen preserves the exact prior boxed-versus-staged IDs in the tested save path.
- The source fixture uses Rainy Entryway's carton at (154,642) with its real boot/umbrella queue and physical boot tray. At hinge **0.45** the boot peek is inside the carton and behind the lip. Phone previews show held boots and the next actual umbrella, then the boots seated at (435,678.5), foot y724. No change to seat materials or new waveform recorded.

## Test and proof boundaries

- Actual portable Swift: `python3 -B tools/verify_unpacking2_host.py` **126/126** at the frozen source (includes **10/10** Unpacking durability; not additive), **85** Swift files parsed. Both new model cases cover open/peek ownership and cold Undo, and the coalesced one-contact seat. Cached Swift 6 frontend separately parsed all **5** changed Swift paths. Two exact extracted carton geometry cases passed in lane validation (not native SwiftUI rendering or Apple XCTest).
- `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`: **11/11**. `git diff --check` clean.
- `python3 -B tools/render_unpacking_carton_host.py --check` replays source/geometry without replacing proof. Drop `--check` to regenerate with FFmpeg/librsvg. Source replay mechanically reads carton polygon coordinates, palette, original room/prop artwork and the existing support geometry.
- `docs/art/proof/native-aaa-overhaul-unpacking/carton-transfer-host.jpg`: **1454×940**, **173,925 B**, SHA-256 `3be4a11554b055ed03f712b7ca95362ef3b48f59a2602427f7b1ad117ff852fd`. Three static poses, equal-scale nominal zero-inset **1024×768 iPad** and **667×375 iPhone SE**. Native toolbar glyphs, live shadows and physical feedback not certified; **host source replay, not iOS screenshots**.
- Apple build/UI and device accessibility, real interruption/hard-kill behavior, frame rate, touch latency, haptic/audio timing and X05 remain unverified.

## Exact continuation paths (8, including manifest)

```text
A App/Sources/Games/Tidy/UnpackingCartonArt.swift
M App/Sources/Games/Tidy/UnpackingView.swift
M App/Sources/Games/Tidy/UnpackingWorld.swift
A docs/art/audits/2026-12-14-native-aaa-overhaul-unpacking-carton-manifest.md
A docs/art/proof/native-aaa-overhaul-unpacking/carton-transfer-host.jpg
A Tests/UnpackingCartonArtTests.swift
M Tests/UnpackingDurabilityTests.swift
A tools/render_unpacking_carton_host.py
```
