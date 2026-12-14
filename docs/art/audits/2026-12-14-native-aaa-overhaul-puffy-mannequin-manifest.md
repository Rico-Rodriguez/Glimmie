# Puffy princess mannequin courts — verification and changed-file manifest

- Model: GPT-6.3 Astra (`gpt-6.3-astra`).
- Branch: `astra/native-aaa-overhaul-puffy-mannequin`. Named base: `28261922ed9da9aba4d4de3e50e67658d7c06906`.
- First tested source + proof checkpoint: `c6b46ed34334fdc9c097b95fd85247c4a47e291a` (20:32:52 UTC commit time).
- Scope: existing native Puffy Sticker room and scoped asset/catalog/portable tooling only. No Home, Drawing, Coloring, Web, or other play-room edits.

## What changed and why

Sun Court and Moon Court bring a large princess mannequin, original companion unicorn plate art and 12 glossy wearables each (two styles for each of hair, crown, dress, shoes, wand and necklace). All 26 new production PNG payloads are distinct: two 1800×1350 scenery plates and 24 individual 384×384 RGBA cutouts. Global catalog now contains 16 boards, 192 stickers and 208 PNGs. This lane adds only these two boards to the named base.

- The court art and drag/snap coordinates share one centered 4:3 fit rect in the main play area. Solid surrounding tint and fixed control/physical sheet rails remain in the full viewport. The art itself occupies roughly 75% of the zero-inset iPad width/height instead of cropping the mannequin or unicorn; the reference phone board fills the available height.
- Each wearable has a forgiving, role-specific ellipse in the original 1200×900 design coordinates. A detached near-body release uses the exact authored center and neutral rotation; releasing elsewhere preserves a free placement. A light sheet tap takes the selected item out to one of 12 distinct loose homes without silently dressing the mannequin. Explicit accessibility fit reaches the same body zones. Paired wardrobe styles may layer; editing one does not evict the other.
- Scene saves are independent. The resolved pose records an ordinary placement; scale is relative to that board's fit so a saved garment lands at the same body zone on phone or tablet. Earlier free-play boards keep their old tap/assist behavior and cutout content. The visual proof demonstrates settled placement, not peel, tactile strength, body contact latency, or live haptic sequencing.

## Verification and proof

- Exact integrated WSL command `python3 -B tools/verify_unpacking2_host.py`: **126/126** portable Swift tests, **83** source/test files parsed. The initial interim failure was legacy tap tests using non-mannequin geometry for the two new boards; final keeps that test for the legacy boards, proves fitting-projector math separately, and separates actual loose homes by row and side.
- All 8 changed Swift source/test files also passed the integration Swift 6 frontend syntax check. This is parsing, not Apple type checking.
- `python3 -B tools/puffy_stickers/verify.py --docker`: **52/52** focused executable Swift checks (overlap broad; not additive). Covers source body-zone match/miss, neutral transform, cross-device projection and existing save/return/undo semantics. Apple-coupled raster assertions were not executed on this host.
- `python3 -B -m unittest tools.puffy_content.test_catalog`: **6/6** catalog/asset checks. Windows `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`: **11/11**. Whitespace check clean.
- `python3 -B tools/render_puffy_mannequin_host.py --check` decodes all new PNGs, validates their unique hashes and alpha, and checks assets against the source role-anchor and shared-fit rules. Drop `--check` for Pillow render.
- `docs/art/proof/native-aaa-overhaul-puffy-mannequin/mannequin-courts-host.jpg` **1668×1664**, **264,374 B**, SHA-256 `426c2cc7f60b9d1019d6200cbe45c867d5b4cf28c5ae7175e6879c8625edba9d`. Both new boards, both distinct dressed fixtures with six real overlay PNGs, and first bank alpha-cutout sheet; equal point scales at nominal zero-inset **1024×768 iPad** and **667×375 iPhone SE**. Live control glyphs omitted. **Host source replay, not iOS screenshots.**
- Apple build/device accessibility, feel on iPhone/iPad, hard-kill replay, touch latency, haptic/audio timing, 60 fps and X05 remain unverified.

## Exact changed paths (43, including this manifest)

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
A docs/art/proof/native-aaa-overhaul-puffy-mannequin/mannequin-courts-host.jpg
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
