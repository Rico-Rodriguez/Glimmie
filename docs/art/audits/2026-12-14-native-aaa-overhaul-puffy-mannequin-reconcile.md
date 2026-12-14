# Puffy mannequin courts and Moonlit Library — reconcile verification

- Model: GPT-6.3 Astra (`gpt-6.3-astra`); branch `astra/native-aaa-overhaul-puffy-mannequin`.
- Exact merge commit: `0deb028045465ed2ec63a9c8b732612fa6b2f20f`. Parents: existing mannequin branch `eadfecea670ac1df302c791af241e8ebc8f6eacf` and named `origin/main` `5d1f045951e824a96622dff354766e468d73a757`. No writes to main. The prior mannequin manifest records its original branch-only checkpoint.
- Eight shared files needed conflict resolution: catalog, Contact/Room/Store, two native raster/store test files and two Python fixture/build files. Union brings in the named main as-is outside the agreed Puffy difference; no additional Home or other play-mode changes relative to that parent.

## Preservation and checks

- **17 boards / 204 catalog stickers / 221 PNGs**. Compared both parents to the merged Git tree directly: no removed or changed board that existed in either parent, no changed or missing PNG blob in the union, and no unexpected extras. The ordered 15-board main prefix is preserved; Sun/Moon Courts follow it.
- Moonlit Library remains free-play and retains its page-specific **2.10×** enlargement ceiling; prior boards keep **1.65×**, and courts use separate normalized size scales derived from the fitted 4:3 panel. Explicit accessibility body fit and near-body placement still use the original fitted pose; other releases stay free. Partial non-detached releases cancel without a move/return/save across the merged catalog. The native feedback merge keeps distinct adhesive/press timing and does not imply tactile confirmation was measured.
- Exact merged Swift 6 host commands: `python3 -B tools/verify_unpacking2_host.py` **131/131** with **88 Swift files parsed**; `python3 -B tools/puffy_stickers/verify.py --docker` **54/54** (overlaps broad). Includes projector and snap, partial peel, page limits, legacy slot/order migration and board save/reload with Linux seams. Apple-only raster XCTest was not executed.
- Python `python3 -B -m unittest tools.puffy_content.test_catalog` **6/6**; Storybook suite **11/11**. Whitespace check clean. This is not Apple build/device/X05 verification.

## New merged-state proof

`docs/art/proof/native-aaa-overhaul-puffy-mannequin/puffy-reconciled-host.jpg`: **1672×808**, **192,711 B**, SHA-256 `f8baa333ceada93b406a93e790eaca5cd62dd9420e4f3dc771cb5d754090e552`. It replays actual merged raster source, not an old flattened screenshot: Moonlit reader/bunny and two complete six-piece dressed court fixtures, their first-bank cutout holes, nominal equal-scale landscape **1024×768 iPad** and **667×375 iPhone SE** point boxes. Native chrome, actual device safe areas, contact/animation/feedback timing, Apple hardware and 60 fps are not shown. **Host source proof, not iOS screenshots.**

Regenerate from the merged source via `python3 -B docs/art/proof/native-aaa-overhaul-puffy-mannequin/render_reconciled_host.py` with Python/Pillow, or use `--check` for read-only validation. Fresh isolated court replay was byte-identical to the initial `mannequin-courts-host.jpg` (**264,374 B**, SHA-256 `426c2cc7f60b9d1019d6200cbe45c867d5b4cf28c5ae7175e6879c8625edba9d`). The Moonlit rendering guard passed independently. The combined picture shows the three scenes in the same merged catalog, not a measured animation or a new game-state reset.

## Exact difference from named main (46 paths, including this proof-only follow-up)

```text
M App/Resources/Games/PuffyContent/catalog.json
A App/Resources/Games/PuffyContent/moon-court/bow-slippers.png
A App/Resources/Games/PuffyContent/moon-court/cloud-curls.png
A App/Resources/Games/PuffyContent/moon-court/comet-wand.png
A App/Resources/Games/PuffyContent/moon-court/heart-pendant.png
A App/Resources/Games/PuffyContent/moon-court/moon-tiara.png
A App/Resources/Games/PuffyContent/moon-court/pearl-pendant.png
A App/Resources/Games/PuffyContent/moon-court/petal-braids.png
A App/Resources/Games/PuffyContent/moon-court/rose-gown.png
A App/Resources/Games/PuffyContent/moon-court/scene.png
A App/Resources/Games/PuffyContent/moon-court/star-gown.png
A App/Resources/Games/PuffyContent/moon-court/star-slippers.png
A App/Resources/Games/PuffyContent/moon-court/sun-tiara.png
A App/Resources/Games/PuffyContent/moon-court/tulip-wand.png
A App/Resources/Games/PuffyContent/sun-court/bow-slippers.png
A App/Resources/Games/PuffyContent/sun-court/cloud-curls.png
A App/Resources/Games/PuffyContent/sun-court/comet-wand.png
A App/Resources/Games/PuffyContent/sun-court/heart-pendant.png
A App/Resources/Games/PuffyContent/sun-court/moon-tiara.png
A App/Resources/Games/PuffyContent/sun-court/pearl-pendant.png
A App/Resources/Games/PuffyContent/sun-court/petal-braids.png
A App/Resources/Games/PuffyContent/sun-court/rose-gown.png
A App/Resources/Games/PuffyContent/sun-court/scene.png
A App/Resources/Games/PuffyContent/sun-court/star-gown.png
A App/Resources/Games/PuffyContent/sun-court/star-slippers.png
A App/Resources/Games/PuffyContent/sun-court/sun-tiara.png
A App/Resources/Games/PuffyContent/sun-court/tulip-wand.png
A App/Sources/Games/PuffyStickers/PuffyMannequinSnap.swift
M App/Sources/Games/PuffyStickers/PuffyStickerContact.swift
M App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift
M App/Sources/Games/PuffyStickers/PuffyStickerStore.swift
A docs/art/audits/2026-12-14-native-aaa-overhaul-puffy-mannequin-manifest.md
A docs/art/audits/2026-12-14-native-aaa-overhaul-puffy-mannequin-reconcile.md
A docs/art/proof/native-aaa-overhaul-puffy-mannequin/mannequin-courts-host.jpg
A docs/art/proof/native-aaa-overhaul-puffy-mannequin/puffy-reconciled-host.jpg
A docs/art/proof/native-aaa-overhaul-puffy-mannequin/render_reconciled_host.py
M Tests/PuffyContactTests.swift
A Tests/PuffyMannequinSnapTests.swift
M Tests/PuffyRasterArtTests.swift
M Tests/PuffyStickerStoreTests.swift
M tools/puffy_content/build.py
A tools/puffy_content/mannequin.py
M tools/puffy_content/test_catalog.py
M tools/puffy_stickers/verify.py
A tools/render_puffy_mannequin_host.py
M tools/verify_native_new_modes.py
```
