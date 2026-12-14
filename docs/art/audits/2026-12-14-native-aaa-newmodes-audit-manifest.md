# Glimmie native new modes • integration audit and proof manifest

14 December 2026 · `astra/native-aaa-newmodes-audit` · **X05 and device gates OPEN**

The base is `9fe7b0fd8d9c8159e297ee818874c1f40a0f85b1` (v1.0.498). The last code and test commit is `aa601d79f7e82de414af4f653269f52eee7b8cd1`. The following commit adds only this manifest. No version bump, asset replacement or release action.

## What changed and how to check it

The drawer has 18 games. Its compact layout previously stopped trying after 13, the size of the rewards list. It now accounts for the ledge below each picture, uses a 64 pt minimum for compact fit and falls back to scrolling when needed. The return target looks up the full drawer. The tests now exercise the actual drawer count, including a 568 × 230 pt available area. The existing explicit registry array and rewards membership are unchanged.

I traced the entries from `GameRegistry.drawerEntries` through the root view. Unpacking uses the box and teddy Tidy Up tile, which opens the eight-room picture picker in Unpacking by default. Classic Tidy remains available there. The five standalone games have their own pictures. The Bubble Garden tile now draws the game's sunflower. Recognizability to a nonreader needs observation.

| Route | Defect and fix | Creation behavior to verify on device |
| --- | --- | --- |
| Unpacking · `tidy` | Helper, progress and completion controls covered wall or floor targets. A persistent row reserves physical space. Inverse touch mapping follows the field, and thumbnails preserve proportions and light state. A failed move or an interrupted lift preserves the prior stacking order. Invalid or duplicated placements in active and parked saves now trigger storage recovery. | Move a lit object, miss a shelf, reopen, re-unpack and bring the old layout back. Check `unpacking.json`, including both active and parked layouts. |
| Puffy · `puffy-stickers` | The chooser allowed the third row to overflow. Card sizing now accounts for all rows and the close control. Legacy slots use the face's complete alpha, including backing and details. Selecting an existing piece via accessibility has press feedback. | Check all 12 pages of `board.json`, old saves, order, interrupted peel, bank changes, move and return to sheet. Reposition and restock provide reversal. There is no general undo stack. |
| Water Paint · `water-paint` | Tools covered the picture and leaving then re-entering could paint a connecting line. A 60 pt side rail separates controls. Re-entry breaks interpolation within a single history entry. | Verify across seven plates in `scenes.json`. Test 24-entry undo/redo, quick dabs, and leaving with a stroke in progress. |
| Window Fog · `window-fog` | Wipe assistance now scans bounded cells and finds the final gaps. Restore and undo have distinct icons. Both reveal games keep the subject proportional, extend full-width background bands and check save failure before leaving. | Wipe, undo the last change, re-fog, draw again and swap the preserved picture in `windows.json` for each window. |
| Bubble Garden · `bubble-garden` | A wrapped spawn index could stack a new bubble on a survivor. Prefer a clear origin, otherwise the largest available gap. Give feedback on first drag and accessible moves. | Pop, undo, refill and swap in `garden.json`. Each plot holds up to 32 discoveries without evicting earlier ones. Loose bubbles are transient. |
| Felt Board · `felt-board` | Rapid peel could be masked by the preceding sound. A new peel can interrupt a tail. Pressing a placed piece gives feedback. Successful undo clears stale selection and landing state. | Move, layer, return and undo the last change across all six scenes in `boards.json`. Reopen and compare order. |

### Feedback and compilation

- Unpacking uses Tidy material sounds, item impacts and a whoosh with reset undo. Puffy uses generated lift, release, press and return cues. Felt uses generated peel, rub and press audio with impacts at contact boundaries.
- Water and fog now use short splish or blub sounds for separate fast contacts inside the longer swish cooldown. Bubble blow, move and pop use puff, bloop and pop with impacts. Standalone navigation and successful history controls also have cues.
- Deliberate guards remain for mute, inactive play, duplicate or stale contacts, empty edits and rate limits. Continuous rubs and animation frames do not request repeated impacts. Host tests exercise event selection and PCM data. Only hardware can establish audibility, feel and timing.
- Split long expressions in save collection, validation, migration, assist scans, synthesis and tests. One repeat compile measured 537 ms at the Unpacking room array. Explicit types on each room isolated its initializer. The final portable run emitted no warnings at the 500 ms threshold. This is a diagnostic sample, not a build-time guarantee.

## Host evidence

Run from the repository root with Swift 6.0.3 on x86_64 Linux, Python 3 and Pillow.

```sh
python3 -B tools/verify_native_new_modes.py
python3 -B -m unittest tools.test_native_new_mode_assets tools.puffy_content.test_catalog
python3 -B tools/render_water_paint_host.py --check
python3 -B tools/window_fog/render_host.py --check
python3 -B tools/bubble_garden/render_host.py --check
python3 -B tools/felt_board/render_host.py --check
git diff --check 9fe7b0f HEAD
```

| Check | Observed result | Boundary |
| --- | --- | --- |
| Swift parser | 78 source and test files parsed | Syntax only for Apple UI and player code. |
| Portable Swift XCTest | 95 passed, 0 failures. Includes contact and motion logic, temporary storage and recovery, history, migration, geometry and cue sequences. | Compiles extracted logic in Swift 5 language mode. The harness supplies stand-ins for Apple frameworks, rewards and players, derives drawer IDs from source and uses fixtures for other entries. It does not run the app or the full Xcode target. |
| Layout arithmetic | All authored Unpacking drop rectangles clear the rail at 568 × 320, 724 × 354, 1024 × 748 and 1194 × 790 pt. Contact transforms round-trip. Reveal geometry, drawer, Puffy, Bubble and Felt have separate layout cases. | Assertions cover model coordinates. Safe areas, hit testing, actual clipping and readability remain open. |
| Python resources and catalog | 8 passed. Decoded 12 Puffy 1800 × 1350 scenes and 144 unique 384 × 384 cutouts. Checked alpha, inventory, placement clearance, Tidy manifests, plate aspect and layered character files. Checked 30 WAV files for complete, varying sample data and a nonempty Tidy music file. | Six Unpacking rooms use bundled plates and two use paths. Music playback, OS symbol availability, final app bundle lookup and SwiftUI masks need Apple testing. |
| Four existing host check scripts | Paint 7 dry/wet plates and 806/6912 cells. Fog 3 plates and 938/6912 cells. Bubble 3 settings, 6 reveals and 139 rows. Felt 6 boards, 24 pieces and 287 rows including 80 stitches. | These exercise existing content and replay fixtures. They do not render the revised views. |

## Open device and X05 gates

1. Generate the native project and run the full GlimmieTests target with Xcode. Check compile diagnostics in SwiftUI bodies. Run the new ImageRenderer mask comparison for a PNG and three legacy shapes, then inspect all 144 slots, curled backs and thumbnails.
2. Use a short phone, a wide phone with cutouts and an iPad in both landscape orientations. Check the drawer with a nonreader, persistent chrome, reach to corners, no clipped cards, no overlap with completion actions, VoiceOver, Switch Control and Reduce Motion.
3. Inspect wide Unpacking rooms carefully. Props compensate for independent horizontal and vertical scaling, but the room background and furniture still follow the authored drop zones and can appear wider on phones. Paint and fog retain normalized mask coordinates, so compare prior partial saves against the re-proportioned subjects and inspect the brush footprint near edges.
4. Cold-launch from existing saves, interrupt gestures, switch apps, terminate after settled edits, and repeat undo and recovery on disposable fixtures. Include low storage and corrupt primary and backup files. An abrupt kill before a pending save completes can lose the newest edit. Host reloads do not establish iOS lifecycle behavior.
5. Listen and feel on supported hardware with mute on and off, rapid contacts, route changes and interruptions. Capture frame pacing, touch latency and memory under sustained play on phone and iPad. No device capture, performance trace, 60 fps result or child playtest is claimed.

## Exact changed files

45 paths including this document. The diff contains 26 native sources, 16 test files, two host tools and one manifest. The branch leaves main, coloring pages, drawing mode and web code untouched.

```text
M	App/Sources/Drawer/DrawerView.swift
M	App/Sources/Games/BubbleGarden/BubbleGardenFeedback.swift
M	App/Sources/Games/BubbleGarden/BubbleGardenRoom.swift
M	App/Sources/Games/BubbleGarden/BubbleGardenStore.swift
M	App/Sources/Games/FeltBoard/FeltBoardFeedback.swift
M	App/Sources/Games/FeltBoard/FeltBoardRoom.swift
M	App/Sources/Games/FeltBoard/FeltBoardSound.swift
A	App/Sources/Games/PlayControlFeedback.swift
M	App/Sources/Games/PuffyStickers/PuffyStickerArt.swift
M	App/Sources/Games/PuffyStickers/PuffyStickerContact.swift
M	App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift
M	App/Sources/Games/PuffyStickers/PuffyStickerSound.swift
M	App/Sources/Games/PuffyStickers/PuffyStickerStore.swift
M	App/Sources/Games/Tidy/UnpackingModel.swift
M	App/Sources/Games/Tidy/UnpackingRooms.swift
M	App/Sources/Games/Tidy/UnpackingView.swift
M	App/Sources/Games/Tidy/UnpackingWorld.swift
A	App/Sources/Games/WaterPaint/RevealPlateLayout.swift
M	App/Sources/Games/WaterPaint/WaterPaintArt.swift
M	App/Sources/Games/WaterPaint/WaterPaintFeedback.swift
M	App/Sources/Games/WaterPaint/WaterPaintRoom.swift
M	App/Sources/Games/WaterPaint/WaterPaintStore.swift
M	App/Sources/Games/WindowFog/WindowFogArt.swift
M	App/Sources/Games/WindowFog/WindowFogFeedback.swift
M	App/Sources/Games/WindowFog/WindowFogRoom.swift
M	App/Sources/Games/WindowFog/WindowFogStore.swift
M	Tests/BubbleGardenFeedbackTests.swift
M	Tests/BubbleGardenRoomTests.swift
M	Tests/DrawerLayoutTests.swift
M	Tests/FeltBoardFeedbackTests.swift
M	Tests/FeltBoardStoreTests.swift
M	Tests/PuffyRasterArtTests.swift
M	Tests/PuffyStickerRoomTests.swift
M	Tests/PuffyStickerSoundTests.swift
A	Tests/RevealPlateLayoutTests.swift
M	Tests/TidyTests.swift
A	Tests/UnpackingRecoveryTests.swift
M	Tests/UnpackingViewportTests.swift
M	Tests/WaterPaintFeedbackTests.swift
M	Tests/WaterPaintStoreTests.swift
M	Tests/WindowFogFeedbackTests.swift
M	Tests/WindowFogStoreTests.swift
A	docs/art/audits/2026-12-14-native-aaa-newmodes-audit-manifest.md
A	tools/test_native_new_mode_assets.py
A	tools/verify_native_new_modes.py
```
