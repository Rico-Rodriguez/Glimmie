# Puffy Sticker: expanded stock and richer placed spreads

- Model: GPT-6.3 Astra (`gpt-6.3-astra`).
- Branch: `astra/native-aaa-puffy-irl-dense`. Continuation base `b1813f84484eef56b69a2333c90577170960684f`. Source/proof checkpoint `88c2de03ff9f6091301eaa29abf5a40b615e4c3a` independently verified at origin. No merge; manifest is the only addition after this checkpoint.
- The native pictorial stock button opens a separate sheet, not an enlarged crop of the old split. Its 9pt-margin stock plane selects the maximum pitch among candidate grids, centers partial rows, and uses 98% of pitch to draw each die-cut. It shows all 20 physical slots on dense pages. Placed pieces show silhouettes of their existing cutouts; an already-placed item cannot be placed again. The underlying scene is hidden from hit testing and accessibility while the sheet is modal. Return-to-board and side-by-side direct drag remain separate pictorial actions.
- At nominal iPad 1024×768 and iPhone SE 667×375, both have 5 columns × 4 rows with **180.32 / 87.22pt** art sides, up from **103.88 / 65.66pt** in the still-available split. Choosing a stock item uses the existing normalized suggested board location and existing store transaction; only a successful commit closes the sheet and starts the peel/travel/settle replay at actual stock size and origin. This tap is not automatic mannequin fit; direct drag/body zones and explicit semantic fitting remain supported.

## Source art and visual proof

- Fern Brook gains a boardwalk, mail nook and bench in the baked backdrop. Bonbon Salon gains a pouf and work trolley and a more detailed rug. Actual forest/salon die-cut PNGs carry more conspicuous shine and lighting detail. No catalog IDs, slot order, saved placement data, or seed layouts changed.
- The proof uses ten deliberate legal fixture placements per forest and salon; these are not pre-populated saves. The court pose uses the original matching normalized art anchors in chronological order: gown, shoes, hair, necklace, wand, crown. The dress art has a brighter rim, a baked underside and shoulder/pleat highlights. The unicorn is part of the scene rather than a fitted item.
- `docs/art/proof/native-aaa-puffy-irl-dense/puffy-dense-expanded-host.jpg` (1790×1948, 422197 bytes, SHA-256 `c87066735dd7e22b34b73793a5df1ee3d69e8b49e1f2c743aad8863750e66bb3`). The full open sheet, dressed Sun Court, and settled Fern and Bonbon are shown at both modeled landscape proportions with no crop insert. Run `py -3.10 -B -X utf8 tools/render_puffy_dense_expanded_host.py --check` to check geometry/art or omit `--check` to regenerate. Toolbar glyphs are omitted; the native layered shadow's offset and alpha are reproduced with an approximate Gaussian; not iOS or hardware screenshots.
- Ordered production PNG fingerprints (SHA-256 of concatenated binary PNG digests, scene followed by catalog slots): Sun Court `0ce007483dde1dfb49ea2ca92ef48e5de1b6f41fd33fac55d7c581a3651096fe`; Fern Brook `aaec97c94a5740919b6c77aa4aa92857f0a725ca9609652acd09509dee3d2ded`; Bonbon Salon `9976f134082d0fd6dbd0569167c41569b198684f73e5a76d14582f55ae02976a`.

## Verification and limits

- Linux Swift 6 broad portable 134/134 with 89 files parsed; focused Puffy 57/57 (overlap). All three changed Swift files also passed explicit Swift 6 frontend parsing. The new production-layout regression checks modal stock pitch and centers over modeled viewports. Python catalog/Storybook 17/17; proof check and Git whitespace check passed.
- No main, other game, drawing, coloring, web, or other branch touched. The visual change can be evaluated from the host sheet; texture acceptance, Apple build and actual iOS accessibility, drag/peel feel, audio/haptic sync, 60fps and X05 remain unverified.

## Exact continuation paths

53 source/proof paths at the checkpoint plus this manifest (54 total).

```
M  App/Resources/Games/PuffyContent/bonbon-salon/apricot-shampoo.png
M  App/Resources/Games/PuffyContent/bonbon-salon/bow-hair-dryer.png
M  App/Resources/Games/PuffyContent/bonbon-salon/button-stylist.png
M  App/Resources/Games/PuffyContent/bonbon-salon/cinnamon-kitten.png
M  App/Resources/Games/PuffyContent/bonbon-salon/jelly-polish.png
M  App/Resources/Games/PuffyContent/bonbon-salon/lavender-cream.png
M  App/Resources/Games/PuffyContent/bonbon-salon/lilac-hair-bow.png
M  App/Resources/Games/PuffyContent/bonbon-salon/makeup-compact.png
M  App/Resources/Games/PuffyContent/bonbon-salon/mint-hand-mirror.png
M  App/Resources/Games/PuffyContent/bonbon-salon/peach-guest.png
M  App/Resources/Games/PuffyContent/bonbon-salon/peach-polish.png
M  App/Resources/Games/PuffyContent/bonbon-salon/peppermint-puppy.png
M  App/Resources/Games/PuffyContent/bonbon-salon/pink-comb.png
M  App/Resources/Games/PuffyContent/bonbon-salon/powder-puff.png
M  App/Resources/Games/PuffyContent/bonbon-salon/ribbon-brush.png
M  App/Resources/Games/PuffyContent/bonbon-salon/ribbon-perfume.png
M  App/Resources/Games/PuffyContent/bonbon-salon/rose-hair-bow.png
M  App/Resources/Games/PuffyContent/bonbon-salon/scene.png
M  App/Resources/Games/PuffyContent/bonbon-salon/star-perfume.png
M  App/Resources/Games/PuffyContent/bonbon-salon/tea-mug.png
M  App/Resources/Games/PuffyContent/bonbon-salon/vanity-flowers.png
M  App/Resources/Games/PuffyContent/fern-brook/acorn-owl.png
M  App/Resources/Games/PuffyContent/fern-brook/acorn.png
M  App/Resources/Games/PuffyContent/fern-brook/bramble-fox.png
M  App/Resources/Games/PuffyContent/fern-brook/brook-otter.png
M  App/Resources/Games/PuffyContent/fern-brook/camp-lantern.png
M  App/Resources/Games/PuffyContent/fern-brook/cloud-bunny.png
M  App/Resources/Games/PuffyContent/fern-brook/dapple-badger.png
M  App/Resources/Games/PuffyContent/fern-brook/fern-fawn.png
M  App/Resources/Games/PuffyContent/fern-brook/fern-frond.png
M  App/Resources/Games/PuffyContent/fern-brook/fly-agaric.png
M  App/Resources/Games/PuffyContent/fern-brook/golden-beetle.png
M  App/Resources/Games/PuffyContent/fern-brook/hazel-mouse.png
M  App/Resources/Games/PuffyContent/fern-brook/honey-bear.png
M  App/Resources/Games/PuffyContent/fern-brook/lantern-moth.png
M  App/Resources/Games/PuffyContent/fern-brook/mint-frog.png
M  App/Resources/Games/PuffyContent/fern-brook/moss-stone.png
M  App/Resources/Games/PuffyContent/fern-brook/pear-basket.png
M  App/Resources/Games/PuffyContent/fern-brook/pine-sprig.png
M  App/Resources/Games/PuffyContent/fern-brook/rose-snail.png
M  App/Resources/Games/PuffyContent/fern-brook/scene.png
M  App/Resources/Games/PuffyContent/fern-brook/wild-strawberry.png
M  App/Resources/Games/PuffyContent/moon-court/rose-gown.png
M  App/Resources/Games/PuffyContent/moon-court/star-gown.png
M  App/Resources/Games/PuffyContent/sun-court/rose-gown.png
M  App/Resources/Games/PuffyContent/sun-court/star-gown.png
M  App/Sources/Games/PuffyStickers/PuffyStickerContact.swift
M  App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift
M  Tests/PuffyContactTests.swift
A  docs/art/proof/native-aaa-puffy-irl-dense/puffy-dense-expanded-host.jpg
M  tools/puffy_content/dense_woods_salon.py
M  tools/puffy_content/mannequin.py
A  tools/render_puffy_dense_expanded_host.py
A  docs/art/audits/2026-12-14-native-aaa-puffy-irl-dense-spread-manifest.md
```
