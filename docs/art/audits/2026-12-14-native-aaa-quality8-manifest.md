# Quality Pass 8: verification and exact manifest

- Model `gpt-6.3-astra`; branch `astra/native-aaa-quality8`.
- Starting ref `c447115081ca0a75439e8126e230ad1758cefc16`; app/test freeze `b486f5caa28cc2dc447a0b6d0d2a82804a7bcdec`; proof freeze `7924b87565f7f1fba23816fe4e10ed8e004f2ec9`.
- Twelve frozen paths plus this manifest, thirteen total. Integrator verified no intersection with the 40-path union of Quality5/6/7, and readable merge-tree checks for each exited 0 (no merge executed). No excluded product modes or main edits.

| Mode | Fixed source behavior |
| --- | --- |
| Unpacking | Room thumbnails now show already-unboxed staged pieces at their saved, clamped position, including a small matching mat, and reduce the corresponding box count. This is read-only projection; it does not rewrite room saves. |
| Bakery | Failed counter sale leaves the visible treat and prior hearts/archive alone; give an actionable retry message. Successful flow and existing transaction order unchanged. |
| Pet Vet | The shelf contact that lifted a tool keeps ownership even if a consumed treat’s lifted image disappears. Different-tool touch cannot move or end it. Cancellation clears contact without being interpreted as a new placement and keeps already completed care under the existing save path. |
| Salon | Accessories blend grip offset by actual drag distance, not event count. Same trajectory has the same lift regardless of delivery rate; tiny displacement keeps original grip and the ease reaches full lift at 40 design points. |

## Independent host verification

- Exact freeze WSL cached Swift 6: `python3 -B tools/verify_unpacking2_host.py`, **114/114 portable XCTest**, zero failures; **81 Swift files parsed**. This inherited suite runs extracted logic, not Apple framework, actual view, gesture or audio. Separately the lane owner/integrator executed the actual new Unpacking preview test against a temporary portable model; extracted Pet Vet and Bakery helpers were checked with stand-ins. Station Apple suite was not run. Windows Storybook **11/11** (`py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`). `git diff --check c447115..7924b87` clean.
- `py -3.10 -B tools/render_quality8_unpacking_host.py --check` confirms exact retained card dimensions (218 × 188 stage units), source renderer consumes staged/remaining values, and chosen saved cooker test anchor x220,y500 leaves four pieces in its box. Without `--check`, rebuild via Pillow.
- `docs/art/proof/native-aaa-quality8/unpacking-staged-preview-host.jpg`, 1780 × 1024 and 166,445 bytes, SHA-256 `0fdf649555430e01c7320b1972248625c1f095e49c159e59846bf4e35bdeecca`. Equal-scale zero-inset 1024 × 768 and 667 × 375 point boxes, actual room art, layered cooker, and a labeled magnified Kitchen thumbnail. The grid position, unrelated card contents, and open box are simplified and two untouched procedural rooms are placeholders in this diagram. Native chrome, tint and SwiftUI compositing are not captured. **Not iOS or hardware evidence.**
- Apple device gates: verify thumbnail/reopen match after navigation or kill, Bakery disk-failure/retry and single award, Pet Vet with overlapping touches and actual cancellation, and Salon at multiple device sampling rates; check small safe areas, VoiceOver/Switch Control, live audio/haptics, frame pacing and X05. No performance, perceptual or device-timing claim.

## Exact paths

```text
M	App/Sources/Games/Bakery/BakeryGame.swift
M	App/Sources/Games/Bakery/BakeryModel.swift
M	App/Sources/Games/PetVet/PetVetExam.swift
M	App/Sources/Games/Salon/SalonWorld.swift
A	App/Sources/Games/Tidy/UnpackingRoomPreview.swift
M	App/Sources/Games/Tidy/UnpackingView.swift
M	Tests/BakeryTests.swift
M	Tests/PetVetTests.swift
M	Tests/SalonTests.swift
A	Tests/UnpackingRoomPreviewTests.swift
A	docs/art/proof/native-aaa-quality8/unpacking-staged-preview-host.jpg
A	tools/render_quality8_unpacking_host.py
A	docs/art/audits/2026-12-14-native-aaa-quality8-manifest.md
```
