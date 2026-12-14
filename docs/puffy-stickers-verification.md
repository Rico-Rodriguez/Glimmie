# Puffy Stickers • verification and handoff

Branch `astra/native-aaa-puffy-stickers` continues `b98ca0c` and `b722146` from `dd4c656`. The fetched main reference at handover was `2a4904d`. This branch has not been merged or tested together with main.

## What a child can do

Open the bunny book in the drawer. The fox, crown and comb tabs lead to independent forest, palace and salon spreads. Eight reusable pieces live on each sheet. Drag a piece by any part of its target, or tap it to send it to a suggested spot. A near miss within 22 book units snaps to that spot. Other drops keep the chosen position subject to edge clearance. Twist or pinch with two fingers, or tap a placed piece for turn, size and return controls. Dragging onto the sheet returns that piece to its own outline. There is no erase or clear-all control.

The board remains unchanged until a valid edit succeeds. Only the open tab is a preference. Coordinates, transform and paint order use the existing version 1 board and synchronous GameStorage commit, with its previous copy and damaged-copy protection. No writes run during a drag. An interrupted contact should leave the last committed board intact. The synchronous save can still affect release latency and needs device profiling.

## Evidence on the Windows host

Run `wsl.exe -e python3 tools/puffy_stickers/verify.py --docker` at the worktree root with the local Swift 6.0 Docker image. On Linux with Swift installed, use `python3 tools/puffy_stickers/verify.py`. The container mounts the checkout read-only and runs without network access.

| Check | Result |
| --- | --- |
| Swift frontend parse | 9 mode sources and 6 test files passed |
| Contact, peel, snap, overlap, pinch and handoff | 8 passed |
| Contact feedback ordering and cancellation | 3 passed |
| Peel and settle math | 3 passed |
| Sheet spacing and edge clearance | 1 passed |
| Waveform bounds and PCM headers | 2 passed |
| Board validation, failed writes, recovery and reopening | 5 passed |
| Portable XCTest total | **22 passed, 0 failures** |
| Native drawer route | 1 pending on iOS, 23 sticker tests in the target |

The runner extracts the production Foundation logic and the XCTest methods. It strips Combine publication, supplies a two-scalar UnitPoint, and uses injected feedback without the player. It excludes the SwiftUI drawer test. The full-book fixture writes all 24 pieces using GameStorage, reopens from disk during an uncommitted peel, commits a return and reads the other pages back. This exercises persistence without killing an iOS process.

The parser does not resolve Apple SDK types. This host has no Xcode, simulator or physical iOS device. No claim of native build success, measured frame rate, haptic quality or child usability follows from these checks.

## Art review

- [Forest sheet, mid-peel and finished spread](art/proof/puffy-forest.svg)
- [Finished palace spread](art/proof/puffy-princess.svg)
- [Finished salon spread](art/proof/puffy-salon.svg)

These five host frames use the Swift artwork functions with a temporary SVG path recorder and the book's slot and suggested coordinates. The book surround, crease, half-peel transform, shadows and compositing were reconstructed for the study. The controls, selection ring and transient effects are outside the study. These are static artwork samples. Capture actual iOS frames for comparison.

## Open gates for Muse and Rico

1. Build and run the full native scheme in CI. Include the drawer-route test, check the drawer with 14 tiles, recent chapter, focus return and the unchanged 13-entry collectible catalog. Open Drawing and return home.
2. On a small landscape iPhone and iPad, have a nonreader find the book and switch spreads. Watch the first peel and the first attempt to return a piece without coaching. Check that controls stay outside the art and that silhouettes read as vacant.
3. Catch an ear, peel slowly, flick quickly, cross the center fold and release near every page edge. Try a symmetric pinch, a twist across 180 degrees, either finger lifting first, adjacent pieces and exact overlaps. Try taps and the tray return. Verify no accidental return in the gutter.
4. Force-quit after a placement, after a return and while a piece is lifted. Reopen all spreads and compare positions, scale, angle, stacking order and sheet vacancies. Interrupt a peel with backgrounding and a tab change. Verify no stale sound, delayed placement or lost piece.
5. Check VoiceOver actions, Reduce Motion, mute, audio interruption, repeated presses and haptics on supported hardware. Listen for an adhesive pull, small release, low cushioned press and quiet restock. Check timing during short and long moves.
6. Profile cold entry, first lift and sustained full-page drag in Instruments. Check for missed 16.7 ms frames at 60 Hz, first-use audio stalls and save latency on release. The floating sticker observes per-frame motion separately. Static art uses equatable vector views. Measure before judging feel or quality.

## File inventory

The continuation from `b722146` changes 18 files. The complete lane from `dd4c656` changes 23. No shared files changed during this continuation.

| Directory | Files changed since handover |
| --- | --- |
| `App/Sources/Games/PuffyStickers/` | `PuffyStickerArt.swift`, `PuffyStickerContact.swift`, `PuffyStickerFeedback.swift`, `PuffyStickerGame.swift`, `PuffyStickerMotion.swift`, `PuffyStickerRoom.swift`, `PuffyStickerSound.swift`, `PuffyStickerTouch.swift` |
| `Tests/` | `PuffyContactTests.swift`, `PuffyStickerFeedbackTests.swift`, `PuffyStickerRoomTests.swift`, `PuffyStickerSoundTests.swift`, `PuffyStickerStoreTests.swift` |
| `docs/art/proof/` | `puffy-forest.svg`, `puffy-princess.svg`, `puffy-salon.svg` |
| `tools/puffy_stickers/` | `verify.py` |
| `docs/` | `puffy-stickers-verification.md` |

The other five files were inherited unchanged from the checkpoints. They are `App/Sources/Games/PuffyStickers/PuffyStickerStore.swift`, `Tests/PuffyStickerMotionTests.swift` and the three shared routing files `App/Sources/Drawer/DrawerView.swift`, `App/Sources/Drawer/GameRegistry.swift` and `App/Sources/Drawer/GlimmieApp.swift`. Drawing, shared sound and storage, the web tree, project configuration and CI are unchanged.
