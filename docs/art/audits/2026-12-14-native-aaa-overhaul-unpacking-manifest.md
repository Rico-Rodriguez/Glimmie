# Native Unpacking overhaul — verification and manifest

- Model: GPT-6.3 Astra (`gpt-6.3-astra`).
- Branch: `astra/native-aaa-overhaul-unpacking`; base `28261922ed9da9aba4d4de3e50e67658d7c06906`.
- First tested source + proof checkpoint: `27056c61c316099e0c143cc66ce2b0ab562965fc` (20:39:07 UTC commit time).
- Native Unpacking only. Shared Tidy files have Unpacking-only drawing, picker and completion reaction hunks. Classic/Shuffle behavior, Home, Puffy, Drawing, Coloring and Web are unchanged.

## What changed

- **Rainy Entryway:** new original glass-door room, shelves, bench, mud tray and umbrella stand. Three new hand-authored props: boots, umbrella and rain hat. Two boxes of four items each. Boots and umbrella prefer their correctly drawn dedicated tray/stand at support y724; compatible plain floor at y748 remains available. In production world tests boots resolve from (435,700) to (435,678.5), umbrella from (697,690) to (697,662); the umbrella does not use the boot-only target.
- **Reading Nook:** new original dusk window, soft window seat and shelves. Three new hand-authored props: pop-up book, fox cushion and moon bookend; two boxes of four items each. Cushion resolves from (724,510) to (724,501.5) on the y547 seat. Earlier Bedroom's staged state survives play in the new room.
- **Picker and assistance:** Unpacking now has ten rooms and 48 prop types (six new). Its illustrated cards are arranged 4+4+2 without shrinking individual cards or fading the Unpacking panel. While carrying a new-room item, a single packing picture labels the compatible destination but does not prescribe a specific landing point. The accepted contact still gets its pad, and the two new rooms use their own pictorial completion reactions. Existing low-pressure navigation, receipt path, reversible room reset and other rooms remain; existing varied material-seat sound is retained, with no new waveform or measured hardware timing.
- **Durability:** portable Rainy Entryway test resets, serializes, recreates the store and restores the prior seats via Undo; Nook test checks accepted support plus save isolation. This is model reload/recovery, not physical iOS hard-kill proof.

## Verification and proof

- Exact WSL `python3 -B tools/verify_unpacking2_host.py`: **124/124 portable Swift tests, 83 Swift files parsed**, including both new executable durability tests; Unpacking durability group **8/8** (included in broad, not additive). All **11 changed Swift files** separately parsed using cached Swift 6 frontend. Two new Apple-art tests were syntax-checked, not executed as Apple XCTest; old catalog-count/compatibility test was strengthened.
- `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`: **11/11**. `git diff --check`: clean.
- `python3 -B tools/render_overhaul_unpacking_host.py --check`: validates source into four viewport fixtures; without `--check` regenerates the image with FFmpeg/librsvg. Uses all 156 original authored native rows, exact room/object drawing source and source plane math, selected legally seated props plus the actual rain-boot tray label.
- `docs/art/proof/native-aaa-overhaul-unpacking/unpacking-storyrooms-host.jpg`: **1596×1608**, **242,908 B**, SHA-256 `dd77fb68a58ed2e75f63ff3a9226f2e9fda3a571cc78c783ebd1ee316bd70896`. Exact relative point scale in nominal zero-inset landscape **iPad 1024×768** and **iPhone SE 667×375**. The rainy phone boots are shown held in an illustrative position before a chosen tray seat; extra props, crates, native toolbar glyphs and live effects are intentionally omitted. **Host source replay, not iOS screenshots.**
- Apple build/device accessibility, actual touch/playtest, device hard kill, audio/haptic timing, 60 fps and X05 remain unverified.

## Exact changed paths (14, including this manifest)

```text
M App/Sources/Games/Tidy/TidyFlat.swift
M App/Sources/Games/Tidy/TidyGame.swift
A App/Sources/Games/Tidy/UnpackingCozyRoomsArt.swift
M App/Sources/Games/Tidy/UnpackingItems.swift
M App/Sources/Games/Tidy/UnpackingModel.swift
M App/Sources/Games/Tidy/UnpackingRooms.swift
M App/Sources/Games/Tidy/UnpackingView.swift
M App/Sources/Games/Tidy/UnpackingWorld.swift
A docs/art/audits/2026-12-14-native-aaa-overhaul-unpacking-manifest.md
A docs/art/proof/native-aaa-overhaul-unpacking/unpacking-storyrooms-host.jpg
M Tests/TidyTests.swift
A Tests/UnpackingCozyArtTests.swift
M Tests/UnpackingDurabilityTests.swift
A tools/render_overhaul_unpacking_host.py
```
