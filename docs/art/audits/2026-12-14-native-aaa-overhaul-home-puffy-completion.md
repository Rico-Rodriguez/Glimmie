# Home + Puffy — filled doorways and contact timing

- Model: GPT-6.3 Astra (`gpt-6.3-astra`).
- Branch: `astra/native-aaa-overhaul-home-puffy`; continuation base `2e3c90c50439c7e670dcf576b6d561d91978f4a2`. The preceding bridge kept its own historical proof/manifest.
- Verification freeze: `1a15df548f6469710cddd74e7023c242ba41625c`. Home art and proof: `e9955e4`.
- Scope: Home entrance visuals and Puffy feedback/motion only. No other game mode was edited. Home still links to its existing catalog, including the retained Coloring route; the Coloring implementation and content are untouched.

## Home: the visible room picture is production art

Each of the 18 routes gets a distinct canonical pictogram, drawn directly into the door Canvas instead of a separate room-icon view. First page: Puffy album, Dress Up dress, Pet Vet puppy. The remaining routes retain existing ordering after those featured doors, three per page, without adding a text requirement or changing the Home route/return logic. The sign is centered in the arch: side 46% of the door width and center at 66% of the door height. Existing paging and reward-state semantics remain.

- `docs/art/proof/native-aaa-overhaul-home-puffy/village-home-host.jpg` (1776×924, 169,811 bytes, SHA-256 `504f0ed190a7725a0ea71582807ed2ba36fe4f69a93cf0bbd2a2cb9d32ef1d5b`): key first page at actual 1024×768 iPad and 667×375 iPhone SE landscape point-box proportions.
- `docs/art/proof/native-aaa-overhaul-home-puffy/village-door-pages-host.jpg` (1435×1382, 318,352 bytes, SHA-256 `e7221aacc4a3def6786dfcb2e46ba1b49498bbfff634916e09153da2a199d072`): all six phone pages ordered and numbered with evidence-only labels outside the viewport.
- Reproduce with `python3 -B tools/render_overhaul_home_host.py` on a host with FFmpeg/librsvg. `--check` executes the source replay contract without rewriting evidence. Uses all 188 background/door/mascot rows and 180 native pictogram rows. Exact artwork and source points in zero-inset reference boxes; toolbar contents omitted, arrow glyphs approximated. Both JPGs are **host source replay, not iOS screenshots**.

## Puffy: audible release and terminal press stay separate

A non-reduced physical release requiring more than 2pt of final correction now glides for 80–210ms based on distance before the terminal press/return cue; very small corrections remain immediate. In the 60pt-correction/100pt-sticker fixture, modeled departure is 16ms and terminal impact about 188ms after release. This is source scheduling, not device measurement. Synthetic visible adhesive release may emit one light impact only when the app schedules at least 75ms of subsequent travel; ordinary direct detachment does not add that impact. Under-detached release still cancels without moving the sticker or fabricating a sticky signal. The sticker save/undo data is unchanged. Previous production Moonlit Library proof is a static settled pose, not evidence of the revised animation or hardware cue.

## Verification

- `python3 -B tools/verify_home_village_host.py`: **2/2** executable Swift checks. `python3 -B tools/puffy_stickers/verify.py --docker`: **50/50** executable focused Swift tests with Apple seams, covering separated cue deduplication and timing; not additive to overlapping broad suites.
- `python3 -B tools/verify_unpacking2_host.py`: **124/124 passed; 85 Swift sources parsed**. Final source proof guard passed. The Apple-only test comparing the actual SwiftUI route registry against the native art table was syntax-checked, not run as Apple XCTest. Host independently checked equality with all 18 IDs from the Home route test fixture.
- Storybook **11/11**. Whitespace check passed. No Apple build/device accessibility, dark/bright contrast in venue, child testing, measured touch/audio/haptics, 60fps or X05 claim.

## Exact continuation paths (14, including this document)

```text
M App/Sources/Drawer/HomeVillage.swift
M App/Sources/Drawer/HomeVillageLayout.swift
A App/Sources/Drawer/VillageDoorIcons.swift
M App/Sources/Games/PuffyStickers/PuffyStickerFeedback.swift
M App/Sources/Games/PuffyStickers/PuffyStickerMotion.swift
M App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift
A docs/art/audits/2026-12-14-native-aaa-overhaul-home-puffy-completion.md
A docs/art/proof/native-aaa-overhaul-home-puffy/village-door-pages-host.jpg
M docs/art/proof/native-aaa-overhaul-home-puffy/village-home-host.jpg
A Tests/HomeVillageIconTests.swift
M Tests/HomeVillageLayoutTests.swift
M Tests/PuffyStickerFeedbackTests.swift
M Tests/PuffyStickerMotionTests.swift
M tools/render_overhaul_home_host.py
```
