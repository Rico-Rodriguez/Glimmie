# Puffy Stickers v2 • device review

The v2 branch is `astra/native-aaa-puffy-v2`, starting from `7bc9cf4`. Rico rejected v1.0.475 on device. The next acceptance step is a new iOS build and playtest.

## What changed

The previous room scaled a fixed book into the middle of a landscape canvas. V2 lays out contacts in device points and extends the art behind the safe margins. The board and dock occupy the full height. On the modeled 844 × 390 phone, a 47-point inset on each side and a 21-point bottom inset leave about 710 points of scenery across the physical display. The four dock targets are about 74 points each. On the modeled 1194 × 834 tablet, scenery uses 1026 points and the dock uses 168.

The princess castle, unicorn meadow, fairy forest, mermaid lagoon, salon, bakery, forest, aquarium, garden and spa each have 20 reusable pieces. The 200 slots use 94 distinct designs, some shared across settings. The dock advances in groups of four so the stickers stay large. The character tab opens the illustrated scene grid. The right arrow advances to the next setting. Tapping a sticker places it or selects it. Turning, resizing and returning also have one-finger controls.

The edge under the finger determines the curl direction. Holding for 160 ms starts a partial peel. A moving cylinder projects the face and underside in 22 strips, with the trailing edge pinned until release. The transient lift has its own observation path. The shape animates separately from the finger position. A two-finger transform follows the midpoint. Pressing a piece triggers a squash, spring, ring and nine glints. Reduce Motion keeps the physical placement and removes the visual flourish.

Foley is synthesized once per clip off the gesture thread. The lift combines uneven adhesive grains with paper friction, the release a short hollow snap, and the press a lower cushion with a quiet bell tail. Audio honors the shared mute and interruption policy. Haptics use the app's rate-limited soft and light impacts.

## Host viewport previews

| Sample | Viewport |
| --- | --- |
| [Castle and first dock](art/proof/puffy-v2-castle-phone.svg) | 844 × 390 |
| [Unicorn meadow](art/proof/puffy-v2-unicorn-ipad.svg) | 1194 × 834 |
| [Mermaid mid-peel](art/proof/puffy-v2-mermaid-peel-ipad.svg) | 1194 × 834 |
| [Fairy forest with nine pieces](art/proof/puffy-v2-fairy-phone.svg) | 932 × 430 |

A temporary Swift path recorder executed the production illustration functions for all ten backgrounds and all 94 faces and silhouettes. The samples reconstruct the viewport, dock, artwork positions, button glyphs, shadows and crease in SVG. They are static host mockups. They do not measure native rendering, touch latency, sound or animation. The older v1 proof files describe the rejected layout.

## Host checks

Run `wsl.exe -e python3 tools/puffy_stickers/verify.py --docker` at the worktree root, or `python3 tools/puffy_stickers/verify.py` on Linux with Swift installed. The Swift 6.0 container mounts the checkout read-only. The runner parses the 11 mode files and 6 test files, then executes the Foundation portions of the XCTest sources with publication attributes removed and playback injected.

| XCTest group | Passed |
| --- | ---: |
| Contacts, overlap, pinch and handoff | 8 |
| Feedback ordering and cancellation | 3 |
| Curl, grip, reduced motion and landing | 6 |
| Viewport, paging and all 200 returns | 3 |
| Audio envelopes and PCM data | 3 |
| Save, recovery, validation and v1 migration | 7 |
| **Total** | **30** |

Zero portable failures. One additional drawer-route test needs the native app, for 31 sticker tests in the target. Swift parsing and the host recorder cannot type-check the real Apple frameworks. No Xcode, simulator, Instruments or device was available on the Windows host.

## Save compatibility

The three v1 pages retain their first eight IDs and normalized placements. The v2 reader validates legacy boards before upgrading in memory. The next successful edit writes version 2 using the existing atomic primary and previous copy. A failed edit leaves the last settled board intact. V2 starts on the princess page and remembers subsequent page choices separately. The dock display order can change without changing IDs. The older app cannot read v2 records. Preserve a copy before any downgrade testing.

The host test fills all 200 slots on disk, starts a peel, reopens the store before release, restocks one piece and reopens again. This checks the persistence boundary. It does not reproduce a hard kill on iOS. The full board is saved synchronously when an edit commits. Check release latency with a populated book.

## Native acceptance checks for Muse and Rico

1. Build the app and run the native suite. Check the drawer route, recent game, VoiceOver, Reduce Motion, and return to Drawing. No changes to shared code, Drawing, coloring, CI or project configuration are part of this branch.
2. Install over v1.0.475 with a populated board. Find the original three pages, inspect paint order, and verify transformations after changing devices or orientation. Kill after a release, during a peel and after a return. Reopen each time.
3. On an iPhone with a cutout and on iPad, compare the viewport with the rejected screenshot. Verify no blank margins or clipping, safe controls, all five dock groups, and access to every scene without reading.
4. Have a child pick up a character by its edge, hold, drag, release, peel it again and put it back. Try a fast flick, pinch, twist, handoff, stacked stickers, sheet changes and interrupted gestures. Confirm the return selects its original group and slot.
5. Listen for adhesive texture, the snap and a gentle landing on device speakers. Check mute, interruptions, rapid repeated pickups and supported haptics. Judge the curl and VFX in motion.
6. Profile cold entry, first pickup, sustained dragging, the bend, and commit with Instruments. Check 16.7 ms frame pacing at 60 Hz and compare real finger position with the sticker. Device results and Rico's acceptance remain open.
