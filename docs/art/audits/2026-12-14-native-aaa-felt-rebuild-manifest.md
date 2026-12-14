# Felt Rebuild: verification and exact manifest

- Model selected: `gpt-6.3-astra`; branch `astra/native-aaa-felt-rebuild`.
- Base: `87c3b537d9815381b25f5ed819b1d934574e8ebb`. App and tests: `43e7781aa81ea4985397fc3ae63170dc6c9e4522`. Nine app/test paths, two proof paths, this manifest: twelve total.

## What changed

The existing six felt scenes use the same original geometry, with cached matte fiber paths and tonal stitches on both boards and cutouts. Four permanent colored material swatches replace the stock silhouettes. In the board, pressing an unoccupied spot previews a fresh cutout; an accepted release copies the chosen material. Rubbing near a seated cutout smooths it without lifting it; moving widely follows the contact into an allowed placement, with forgiving bounds. No peel, backing, consumed stock, or return-to-sheet path.

The placement cap remains bounded at 32 per board without eviction. Durable stable IDs separate copied material from instance identity. Legacy active/undo layouts migrate without remapping their original cutouts, and transactional writes do not replace the prior composition or undo history on failure. Cancellation leaves the prior saved view; the unsaved contact itself is transient. Only a gentle fabric press/sweep pair is routed, bounded per contact; the opaque palette and separate top rail do not fade out.

## Independent host checks and proof

- WSL cached Swift 6: `python3 -B tools/felt_board/verify.py`, **8/8** executed, zero failures. Covers motion math, press/sweep deduplication, bounded procedural PCM, independent reusable IDs and stacking, legacy migration/undo, capacity, write-failure rollback and corruption recovery. Two original Apple-only Art/Room tests were parsed only; SwiftUI/AVFoundation was not executed.
- WSL inherited wider harness `python3 -B tools/verify_unpacking2_host.py`: **111/111** on the integrated source, 79 Swift files parsed; this overlaps the focused tests and is not an additional 111 Felt cases. Windows Storybook **11/11**, `git diff --check 87c3b53..43e7781` clean.
- `python3 -B tools/felt_board/render_rebuild_host.py --check` matches source board and palette dimensions, press/smooth pose values and the retained command table. Without `--check`: ffmpeg/librsvg emits `docs/art/proof/native-aaa-felt-rebuild/press-and-smooth-host.jpg` (1787 × 1042, 308,562 bytes, SHA-256 `0c7f22c68075a12d0427b4a508b242b15536a3f0ba9b9c38ccfca7d0b613482e`). The panels show selected Princess positions, recognizable cloth weave and the same crown pressed and smoothed, exact relative zero-inset landscape point boxes 1024 × 768 and 667 × 375. The 59-point top rail reserves space; native glyphs omitted. Cloth compositing is a host vector replay, not a SwiftUI raster or contact recording; selected positions are fixtures.
- No Apple app build, current phone/iPad runtime, force-quit lifecycle, physical haptic/audio listening, VoiceOver/Switch Control, gesture sequencing, 60 fps measurement or X05. Test both devices with Reduce Motion and accessibility; confirm no accidental duplicate or move, action discoverability, reversibility at capacity and storage failure, and one accepted contact response on hardware.

## Exact paths

```text
M	App/Sources/Games/FeltBoard/FeltBoardArt.swift
M	App/Sources/Games/FeltBoard/FeltBoardFeedback.swift
M	App/Sources/Games/FeltBoard/FeltBoardMotion.swift
M	App/Sources/Games/FeltBoard/FeltBoardRoom.swift
M	App/Sources/Games/FeltBoard/FeltBoardSound.swift
M	App/Sources/Games/FeltBoard/FeltBoardStore.swift
M	Tests/FeltBoardFeedbackTests.swift
M	Tests/FeltBoardMotionTests.swift
M	Tests/FeltBoardStoreTests.swift
A	docs/art/audits/2026-12-14-native-aaa-felt-rebuild-manifest.md
A	docs/art/proof/native-aaa-felt-rebuild/press-and-smooth-host.jpg
A	tools/felt_board/render_rebuild_host.py
```
