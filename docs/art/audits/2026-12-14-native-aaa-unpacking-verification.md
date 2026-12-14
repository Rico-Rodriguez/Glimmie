# Native Unpacking verification

Model: GPT-6.3 Astra (`gpt-6.3-astra`). Branch: `astra/native-aaa-unpacking`. Base: `7bc9cf41b4464cf8d3fa984d6b85b2e1183819d5`. Verified source and proof: `83954bfd12902bfbba396cf0551e05086e1937c1`. See the [exact path manifest](2026-12-14-native-aaa-unpacking-manifest.md).

**Source and host evidence only.** No available Xcode runner or connected physical Apple device in this lane. No native build/XCTest, screenshots, measured frame pacing, touch latency, hardware haptic/audio timing, assistive device or process-kill claim.

## Scope and behavior

- **Eight rooms and 42 item kinds.** Existing bedroom, kitchen, playroom, art nook, living room and balcony remain. Bathroom and Garden Shed each add two boxes and eight pieces; six new kinds (folded towel, soap pump, bath sponge, watering can, seed packet, hand trowel). Native shapes share the surface/box geometry. The six existing Storybook PNG plates and their manifest remain required; the explicitly authored procedural additions do not disable the legacy flat-art validation. Room enum indices were appended so earlier reward identities do not shift.
- **Full viewport, usable-area input.** The Unpacking view projects the full 1024 × 834 world into the unobstructed viewport, with matching inverse mapping for contact; only bleed extends under the sensor inset. The 4×2 pictorial picker remains dedicated to Unpacking. Furniture/background fills the available proportions; new min-axis compensation preserves individual prop proportions about the supporting edge. No independent safe-area/SwiftUI capture was available. The trowel rests by its tip in the source fixture; a physically convincing laid-flat trowel pose remains visual follow-up, not a proved universal seating pass.
- **Direct drag, forgiving seat.** Sample-level movement and hover use the same lifted contact and stable grab offset. No simulation tick is required before the model position changes; regular draw cadence is *requested* at 60 Hz, not measured 60 fps. Final aimed zone wins, visible legal near-miss is fallback, and failed/cancelled holds restore the old arrangement or return to staging without a payment. Bluey-style/toddler fit remains a visual and real-play gate.
- **Contact feedback.** Seat squash transform leaves the authored bottom edge pinned; Reduce Motion presents the contact pose grounded without squash/lift. Existing material sound/haptics and mild ring/sparkle fire once on landing. Hardware timing, audio interruption and perceived softness were not measured.
- **Save protection.** Release enqueues a snapshot of the intended destination before settling, then normal land checkpoints. Lifecycle/disappearance drains writes. Starting another arrangement parks the existing one through one synchronous store transaction; a failed transaction leaves the previous layout selected. Returning swaps the two layouts; while one is parked another reset cannot evict it. Old profiles decode without the optional parked key. Receipt/earned stamp behavior stays single-award for the same room. Abrupt kill before queued landed write, full disk and overlapping interruption callbacks were not tested. Unseated loose/staged items need not preserve a transient pose; the uncommitted item can return to its original box.
- **Scope.** Gameplay edits are Unpacking only. Shared Tidy files contain narrow Unpacking cases/validation and picker wiring; no production changes to Classic/Shuffle rules, other room files, Sticker Book/Puffy, drawing/coloring or web.

## Host viewport calculations

Thirty independent round trips use six design points (corners, actual worktop/shelf/box anchors and an interior point) over five representative sizes. The scale is per axis, so hit-testing and seating must invert the same mapping. Sizes below are mathematical fixtures, not simulator/device safe-area readings.

| Usable width × height (pt) | x scale | y scale | Relative x/y room stretch | 72-unit hit region height before compensation |
|---|---:|---:|---:|---:|
| 1194 × 834 | 1.166 | 1.000 | 1.166 | 72.0 |
| 1024 × 768 | 1.000 | .921 | 1.086 | 66.3 |
| 667 × 375 | .651 | .450 | 1.449 | 32.4 |
| 724 × 354 | .707 | .424 | 1.666 | 30.6 |
| 568 × 320 (stress fixture) | .555 | .384 | 1.446 | 27.6 |

Buttons and picker have separate control scaling. Do not infer all direct room targets are physically 44 pt from the scale numbers. Recheck overlap, visual reach, tap assist and accessibility in both landscape safe-area orientations.

## Evidence files

- [Early bedroom viewport proportions](../proof/native-aaa-unpacking/unpacking-viewports-host.jpg), 1787 × 1000, 202800 bytes. The exact shipped bedroom plate and a closed-box source replay are composed at the true relative point dimensions of zero-inset iPad 1024 × 768 and iPhone SE 667 × 375. The empty-room proof is not a native capture and omits chrome, actual insets and motion.
- [Bathroom and Garden Shed](../proof/native-aaa-unpacking/unpacking-new-rooms-host.jpg), 1750 × 965, 189340 bytes. Source-authored procedural geometry and all six new props, seated at authored shelf/worktop heights; proof selects centers. Both scenes represent 1024 × 768 usable geometry. This is not a full UI, GPU/raster or gesture sample.
- Regenerate in the repository root with `python3 -B tools/render_unpacking_viewports.py` then `python3 -B tools/render_unpacking_new_rooms.py`. Requires FFmpeg with librsvg. The asset/source proofs use original art; omitted/approximated shadow and antialias are not net-new native assets.

## Apple acceptance still open

Use a genuine iOS simulator for build/XCTest and both small phone and iPad hardware for final touch. Record device, OS, viewport, scale, build SHA and setting. Exercise open box → finger lift → seated ledge → wrong-zone return, quick final-sample drop, pointer cancellation and immediate resume. Compare a shelf already occupied, stage selection under Safe Area/VoiceOver/Switch Control, Reduce Motion/audio/haptics, and hard kill before/after save and payout. Measure frame times and touch latency on hardware rather than counting TimelineView requests.

## Automated evidence

```sh
python -B tools/verify_native_access.py --revision 83954bfd12902bfbba396cf0551e05086e1937c1 --parse
python -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline
git diff --check 7bc9cf41b4464cf8d3fa984d6b85b2e1183819d5 83954bfd12902bfbba396cf0551e05086e1937c1
```

- 11/11 Storybook asset-pipeline tests passed; whitespace clean.
- Native host source guards and Swift structural comparison passed. The 12 changed Swift paths have no structural error nodes. The whole-tree scan has 38 inherited diagnostics unchanged from the verifier reference. This is not Swift compilation.
- Five new XCTest methods cover new authored fit/floor contact, round-trip projection, anchored contact squash, reduced motion/invalid pose, and cold serialized two-layout restore. Existing Unpacking cases also check eight-room counts, direct-sample position, interrupted hold restoration and final-sample persistence. These XCTest cases were **not executed** on the Windows/WSL host.
