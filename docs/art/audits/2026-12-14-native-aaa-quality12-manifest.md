# Native Quality 12 — evidence and changed-file manifest

- Model: GPT-6.3 Astra (`gpt-6.3-astra`). Branch: `astra/native-aaa-quality12`.
- Named base: `65cbf7de0ea6c7e6e9e817146344ecb57b51de71`.
- App/test freeze: `c47a69d518df124bec71f1ce4878c8fe84912735`.
- Proof freeze with identical app/test sources: `923e37cffdec06aff1f30642e87af4c3ba633b7a`.
- Scope: native Home picker, Salon, Pet Vet, and Ice Cream changed. Bakery audited and left unchanged: its existing tasting cue ends before the final cheer. No changes to room art, save formats or award rules.

## Audited changes and checks

| Surface | Source defect and change | Evidence boundary |
| --- | --- | --- |
| Home picker | Recent chapter repeated the same picture as the regular grid with no mark distinguishing replay. The existing button now has a pinned, solid clockwise arrow badge; it adds no new target, preserves the spoken replay label and leaves the 48/60-point button geometry intact. | One new layout test executed in the portable suite; host proof of dimensions and visual distinction. No proof of real header fit/child discoverability. |
| Salon | Shampoo/towel fast swipes could end between display ticks with the final tip untreated. Valid final wet-tool contact now uses the standard tool path before gesture state is cleared; discarded/nonmatching paths still do not apply. | Native XCTest regression added, not run here. Physical hit accuracy and timing remain unmeasured. |
| Ice Cream | Long bell displaced the tasting handoff; the last smoothie slurp overlapped the final cheer. Existing 0.450 s dish clink at gain 0.56 now starts at serve, taste beats stay at 1.05/1.65/2.25 s, and cheers at gain 0.72 start at 2.60 s solid / 2.92 s smoothie. The nominal 0.600 s slurp ends 0.07 s before the smoothie cheer. | Source WAV durations cross-checked by lane owner; added native timing case not executed as XCTest here. Schedule is nominal, not Apple audio recording or measured mix. |
| Pet Vet | Last treatment stacked working/step/audio feedback with the visit cue; partial multi-step contact could also stack step cues. A full heal uses one dedicated cue at 0.58, and nonfinal compound contacts get at most one treatment cue. Reduce Motion shows a steady medal without pop-in scale or spin. | Extracted production cue selector exercised by owner, 1/1; native XCTest itself not run here. No claim on Apple audio/haptics or VFX playback. |
| Bakery | Audited completion audio retained: existing short bites are separate from the cheer, and there is no duplicate serving cue fix needed in this pass. | Read-only inspection, no changed files or new run. |

## Reproduce / limits

- On Windows/WSL from the isolated repository root, `python3 -B tools/verify_unpacking2_host.py`: **123/123** real portable Swift tests passed; **81** source/test files parsed. The new Drawer calculation is part of these 123. This command uses the existing Linux Swift 6 harness and bounded native seams, not an Apple build/test. The separately added Salon, Ice Cream, and Pet Vet XCTest methods were not run as native XCTest.
- `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`: **11/11** passed. `git diff --check` clean.
- `python3 -B tools/render_quality12_replay_host.py --check` verifies Swift layout markers and executes artifact geometry with shipped puppy paths. Drop `--check` to render via FFmpeg/librsvg. Image `docs/art/proof/native-aaa-quality12/home-replay-host.jpg`, 1776×914 pixels, 137,997 bytes, SHA-256 `983760470d0b2930dbed93ec2fa37e6afe24968617587296c7b9e713943530b5`.
- Host art excerpt: nominal zero-inset landscape iPad **1024×768 pt** and iPhone SE **667×375 pt** point boxes; regular/compact replay targets **60/48 pt** and badges **22/17 pt**. Original puppy art is real; icon extras and rest of grid/chrome deliberately omitted, tile horizontally centered as an isolation fixture, arrow is a vector proxy (not Apple's SF glyph). This is not a SwiftUI/iOS screenshot, safe-area test, or child playtest.
- Apple build and on-device layouts, accessibility, soundtrack mix, haptic/touch timing, 60 fps and X05 profiling remain open. No runtime parity or native-feel claim from the image/host runs.

## Exact paths (13 including this manifest)

```text
M App/Sources/Drawer/DrawerView.swift
M App/Sources/Games/IceCream/IceCreamGame.swift
M App/Sources/Games/IceCream/IceCreamModel.swift
M App/Sources/Games/PetVet/PetVetExam.swift
M App/Sources/Games/PetVet/PetVetModel.swift
M App/Sources/Games/Salon/SalonWorld.swift
M Tests/DrawerLayoutTests.swift
M Tests/IceCreamTests.swift
M Tests/PetVetTests.swift
M Tests/SalonTests.swift
A docs/art/audits/2026-12-14-native-aaa-quality12-manifest.md
A docs/art/proof/native-aaa-quality12/home-replay-host.jpg
A tools/render_quality12_replay_host.py
```
