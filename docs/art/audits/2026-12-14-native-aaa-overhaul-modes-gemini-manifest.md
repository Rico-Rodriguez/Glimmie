# Native four-mode visual and tactile overhaul — evidence and manifest

- Model: GPT-6.3 Astra (`gpt-6.3-astra`).
- Branch: `astra/native-aaa-overhaul-modes-gemini`. Named base: `28261922ed9da9aba4d4de3e50e67658d7c06906`.
- First tested art/source checkpoint: `b200d8c1077d0cafabe2e3556e1d6d5efd1c3420` (20:24:35 UTC commit time), with visibly new proof for all four scenes.
- Final art/source plus proof-only correction: `3367544b4aec3ac4ee499cafa06d5f0d2f230ee4`. Same gameplay source; host renderer now honors full-width path spans on both wide-phone and iPad plates.
- Scope: Water Paint, Window Fog, Bubble Garden, Felt only. Existing routing and unrelated rooms, Home, Puffy, Drawing, Coloring and Web are untouched.

## What is actually new

| Mode | Source and checked behavior | Evidence boundary |
| --- | --- | --- |
| Water Paint | Original Kingfisher at Willow Bridge uses registered dry/wet paths and joins the existing 4×2 scene chooser as scene eight. The live wet lip is teal on that scene; existing mask/undo still own edits. Swift test reveals and reloads Kingfisher, undoes it, and confirms Forest is unchanged. | Proof shows several grid strokes revealing the new bird and creek plus a static wet-lip ring. Native grid edges intentionally remain visible; no pressure, frame-rate or color-management measurement. |
| Window Fog | New dusk lantern bunny, recessed frame, brass latch and solid sill. Only the pane can be wiped; host pane math checks it stays inside and retains >83% of tested usable surface. The Wipe assist tile is more prominent, while new live traces are capped at 16 beads and use a 13-point sample spacing. Saved wipe/refog remains separate from transient droplets. | Proof shows a two-wipe static aperture with remaining native-material fog. The new transient trail and SwiftUI assist glyph aren't replayed. Grid-edge stair steps visible; no opacity or touch-latency measurement. |
| Bubble Garden | New lower-right pond, lily pads, stepping stones and readable loop-wand, over the retained Meadow backdrop. Wand drag aims a real bubble and rejects overlapping targets; tap retains direct blow. Pond locations get a small local ripple when popped. | Proof shows the new terrain and wand plus a representative default spawn, not a timed drag or splash. Geometry test covers aim threshold, unoccupied spacing, and pond bounds. No microphone or audio change. |
| Felt Board | Reauthored Princess quilt castle and Unicorn sewn river/rainbow boards preserve existing IDs and saves. The cloth contact darkens and combs its stitches in finger direction; material response is cosmetic, not a second placement/peel. | Proof shows the new Princess mat and reusable swatches with seated pieces; directional contact is verified separately in Swift math, not depicted as a timed gesture. |

## Verification

- Exact integrated pass: `python3 -B tools/verify_unpacking2_host.py` from the WSL repository root: **125/125** executable portable Swift tests, **82** Swift files parsed. This includes new Water reload/undo, Bubble aimed-spawn and Felt direction, plus revised Fog pane checks.
- All **16 changed Swift paths** were also separately parsed by the integration Swift 6 frontend (`swiftc -frontend -parse`), including `BubbleGardenVignette.swift`. Syntax only, not Apple type checking.
- Separately `python3 -B tools/bubble_garden/verify.py` **12/12**, `python3 -B tools/felt_board/verify.py` **10/10**, `python3 -B tools/window_fog/verify.py` **7/7** (overlap broad; not additive). Focused suites use native seams on Linux rather than Apple runtime. Water's focused model path also passed **6/6** in lane verification.
- `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`: **11/11**. `git diff --check`: clean.
- `python3 -B tools/render_overhaul_modes_host.py --check`: all eight reference boxes replayed without writing proof. Drop `--check` to render (FFmpeg/librsvg required). Final contact sheet: `docs/art/proof/native-aaa-overhaul-modes-gemini/modes-overhaul-host.jpg`, **1312×2710**, **333,796 B**, SHA-256 `3896277358ddef6b8a1b531ab7791c0cb8233c813cfbb707022ea1d4cd98cf6f`. Early checkpoint sheet sha `c7a0d5778a2c196ef4a078fdd5ac36a0a042c246d65fbf78776daa9089c5b1e6`.
- Both columns have the same relative point scale inside nominal zero-inset landscape iPad **1024×768 pt** and iPhone SE **667×375 pt** references. This is static original production art and geometry replay, **not an iOS screenshot**. Apple chrome is omitted except source artwork such as the Bubble wand. Apple build, physical iPad/iPhone interaction/accessibility/audio/haptics, actual lifecycle hard kill, 60 fps and X05 remain unverified.

## Exact changed paths (19, including this manifest)

```text
M App/Sources/Games/BubbleGarden/BubbleGardenRoom.swift
A App/Sources/Games/BubbleGarden/BubbleGardenVignette.swift
M App/Sources/Games/FeltBoard/FeltBoardArt.swift
M App/Sources/Games/FeltBoard/FeltBoardMotion.swift
M App/Sources/Games/FeltBoard/FeltBoardRoom.swift
M App/Sources/Games/WaterPaint/WaterPaintArt.swift
M App/Sources/Games/WaterPaint/WaterPaintContactFX.swift
M App/Sources/Games/WaterPaint/WaterPaintRoom.swift
M App/Sources/Games/WaterPaint/WaterPaintStore.swift
M App/Sources/Games/WindowFog/WindowFogArt.swift
M App/Sources/Games/WindowFog/WindowFogDetails.swift
M App/Sources/Games/WindowFog/WindowFogRoom.swift
A docs/art/audits/2026-12-14-native-aaa-overhaul-modes-gemini-manifest.md
A docs/art/proof/native-aaa-overhaul-modes-gemini/modes-overhaul-host.jpg
M Tests/BubbleGardenRoomTests.swift
M Tests/FeltBoardMotionTests.swift
M Tests/WaterPaintStoreTests.swift
M Tests/WindowFogDetailsTests.swift
A tools/render_overhaul_modes_host.py
```
