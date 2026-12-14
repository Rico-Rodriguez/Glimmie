# Native Home + Puffy bridge — evidence and manifest

- Model: GPT-6.3 Astra (`gpt-6.3-astra`).
- Branch: `astra/native-aaa-overhaul-home-puffy`; named base `65cbf7de0ea6c7e6e9e817146344ecb57b51de71`.
- Source and proof freeze: `f26c47157bcb797b26fc0f234ac716dde0a63f88`.
- First tested bridge checkpoint: `c309a92df88a25b71867240ad555ddb12ab3189d` (20:05:54 UTC commit time). Both visibly new Home and Puffy artwork are in its ancestry; `f26c471` refreshed the proof with the final bunny anchor and added a guard against a second door/arrow while the first route departs.
- Native Home and Puffy Sticker only. Other registered rooms keep their existing IDs and implementations. Read-only overlap check with Quality 12 passed; no merge performed.

## What changed and where the checks stop

- **Home:** new Sunlit village backdrop, three large pictured doors at once (Puffy, Dress Up, Pet Vet first), clear Previous/Next arrows on separate side rails, a foreground mascot and opaque toolbar. Entry/return uses existing routes; returning to a room selects its village page and focuses its door. Host geometry checks cover unique routes and separate large targets. Native safe areas and interaction with the real toolbar, dynamic chapter icons, physical accessibility/focus, and child comprehension require iOS.
- **Puffy:** native Moonlit Library adds a new original board and 12 new PNG sticker cutouts (now 15 boards, 180 sticker artworks, 195 scene/cutout PNGs in the catalog). Reader and bunny appear large on the page within the wider **2.10×** board-specific scale limit; old boards retain the former **1.65×** cap. Partly peeled corners return without creating, moving, or re-sheeting a placement; full release uses the existing mesh and seated press. Old scene IDs and slot identities remain. Portable models cover early release, save reload and exact transforms previously committed; they do not measure finger-to-photon latency or establish lip curl, audio, haptic quality, or frame rate on device.

## Reproduce

- From the repository root in Windows/WSL, `python3 -B tools/verify_unpacking2_host.py`: **123/123 passed; 84 Swift source/test files parsed**. This is Linux Swift 6 with native seams, not Apple XCTest. Separately `python3 -B tools/verify_home_village_host.py`: **2/2**, and `python3 -B tools/puffy_stickers/verify.py --docker`: **49/49** (overlaps broad where the same tests are included).
- `python3 -B -m unittest tools.puffy_content.test_catalog`: **5/5**. `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`: **11/11**. `git diff --check` passed. Apple-only raster XCTest not run on host.
- `python3 -B tools/render_overhaul_home_host.py` and `python3 -B tools/render_overhaul_puffy_host.py` produce the two JPGs (both accept `--check` to exercise artifact validation without replacing the images). Both are explicitly labeled **host source replay, not iOS screenshots**, with matching relative point scales: landscape iPad 1024×768 pt, iPhone SE 667×375 pt, zero inset reference boxes.
- `village-home-host.jpg` 1776×924 px, 154,891 B, SHA-256 `4293fa7847966b309ad98a94265c906d2be9c1123a329e90675d5b1090183add`. Replays 188 drawing commands including repeated trims, foreground mascot, source door/rail geometry, and a nominal intact toolbar strip. Existing dynamic game icons and toolbar contents are intentionally not composited; the arrows use diagnostic line shapes, not SF Symbols.
- `moonlit-library-host.jpg` 1776×931 px, 162,280 B, SHA-256 `29ddc1ec71fcda0436f7652a6632e4d0952aa7d8d273130b248daa7641f3ba38`. Uses the production 1800×1350 scene, real 384×384 sticker cutouts and their alpha holes; first native sheet bank, suggested reader/bunny positions, settled rotation with no live interaction. Other controls omitted.
- Dedicated Apple build, on-device gestures/accessibility/audio/haptics/60 fps, lifecycle kill/relaunch and X05 are not verified.

## Exact changed paths (34, including this manifest)

```text
M App/Resources/Games/PuffyContent/catalog.json
A App/Resources/Games/PuffyContent/moonlit-library/book-stack.png
A App/Resources/Games/PuffyContent/moonlit-library/honey-mug.png
A App/Resources/Games/PuffyContent/moonlit-library/library-owl.png
A App/Resources/Games/PuffyContent/moonlit-library/moon-lantern.png
A App/Resources/Games/PuffyContent/moonlit-library/moon-reader.png
A App/Resources/Games/PuffyContent/moonlit-library/open-atlas.png
A App/Resources/Games/PuffyContent/moonlit-library/plum-teapot.png
A App/Resources/Games/PuffyContent/moonlit-library/reading-glasses.png
A App/Resources/Games/PuffyContent/moonlit-library/scene.png
A App/Resources/Games/PuffyContent/moonlit-library/sleeping-cat.png
A App/Resources/Games/PuffyContent/moonlit-library/star-clock.png
A App/Resources/Games/PuffyContent/moonlit-library/story-bunny.png
A App/Resources/Games/PuffyContent/moonlit-library/velvet-pillow.png
M App/Sources/Drawer/DrawerView.swift
A App/Sources/Drawer/HomeVillage.swift
A App/Sources/Drawer/HomeVillageLayout.swift
A App/Sources/Drawer/VillageHomeArt.swift
M App/Sources/Games/PuffyStickers/PuffyStickerContact.swift
M App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift
M App/Sources/Games/PuffyStickers/PuffyStickerStore.swift
A docs/art/audits/2026-12-14-native-aaa-overhaul-home-puffy-manifest.md
A docs/art/proof/native-aaa-overhaul-home-puffy/moonlit-library-host.jpg
A docs/art/proof/native-aaa-overhaul-home-puffy/village-home-host.jpg
A Tests/HomeVillageLayoutTests.swift
M Tests/PuffyContactTests.swift
M Tests/PuffyRasterArtTests.swift
M Tests/PuffyStickerStoreTests.swift
M tools/puffy_content/build.py
A tools/puffy_content/moonlit_library.py
M tools/puffy_content/test_catalog.py
A tools/render_overhaul_home_host.py
A tools/render_overhaul_puffy_host.py
A tools/verify_home_village_host.py
```
