# Puffy Boards + Unpacking: verification and exact manifest

- Selected model: `gpt-6.3-astra`; branch `astra/native-aaa-puffy-boards`.
- Base `9446bfd002a9b508aaffd9664fd61d5a683f0c17`; app/content `3ae7542ce3245c68a86a39b480c6409abdb66090`; source replay `612db5caf9eb17dd9e96f5acde4675399a4ba62a`.
- 39 paths at replay, 40 including this manifest. Only Puffy and Unpacking, no other game or release files.

## Changed behavior

- **Puffy:** Princess Garden / Rose Court and Unicorn Cloud / Cloud Pasture are independent new boards with 12 original raster cutouts each, included in the native chooser using explicit spoken labels. Existing 12 boards and their legacy slot/ID mappings are retained. New pages use the same full usable book geometry, full-bleed art draw and banked sheet; no new generalized layout or tactile engine.
- **Unpacking:** staging replaces a hovering glow/bob with a stable seated packing-felt mat and shows the actual staged object in the separated Next rail. Requesting the placement still uses the prior assist path. Reduce Motion uses a static temporary rejected-drop surface cue. No new room inventory, creation save changes or modification to Classic/Shuffle.

## Host verification and visual proof

- Independent WSL cached Swift 6 host `python3 -B tools/verify_unpacking2_host.py`: **113/113** portable cases, zero failures, 79 Swift files parsed. The integrator's **45/45 focused** run overlaps this wider suite; numbers are not additive. Apple views and UIKit-specific raster tests were not executed.
- Windows `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline tools.puffy_content.test_catalog`: **16/16** (11 Storybook, 5 catalog). Catalog validates uniqueness, full PNG decode/alpha and suggested piece separation as host data, not runtime.
- `py -3.10 -B tools/render_puffy_boards_host.py --check`: 14 boards, 168 cutouts, 182 distinct decoded PNGs total with opaque 1800×1350 boards and 384×384 alpha cutouts. 26 PNGs are new. `py -3.10 -B tools/render_unpacking_polish_host.py --check` checks two existing-room viewport projections and production sprites. `git diff --check 9446bfd..612db5c` clean. Run either renderer without `--check` to regenerate.
- `docs/art/proof/native-aaa-puffy-boards/puffy-boards-host.jpg`, 1688 × 1680, 195,733 bytes, SHA-256 `dbc001275b4dfd0cbb13938b6b5d400c1ae8bd097f3c5e3cad1631887548ed3a`: authentic original Princess and Unicorn PNGs, same selected hero/bank placement on both viewport sizes, aspect-fill art, alpha silhouettes; actual system controls not drawn.
- `docs/art/proof/native-aaa-puffy-boards/unpacking-polish-host.jpg`, 1780 × 1010, 159,737 bytes, SHA-256 `e365d4eb7153d300c79c15083f9ec383ca1d30e5d5bdd18f90183685e38e63c2`: shipped Korean Kitchen and the rice cooker laid over the source mat, with corresponding rail object. Host composes the real atlas layers without native tint and omits boxes, other controls, animation and some decoration.
- Both use equal relative landscape point boxes, iPad 1024 × 768 and compact iPhone SE 667 × 375, assuming zero insets. Static source replay only. No current Apple screenshots, Apple build, physical audio/haptics or claims of frame pacing, touch latency, safe-area/accessibility behavior, alpha cleanliness on hardware or X05. On device, check new chooser names and all three banks, both viewport crops, stored earlier boards, seated-object visual alignment and rejected drops/assisted placement.

## Exact changed paths

```text
M	App/Resources/Games/PuffyContent/catalog.json
A	App/Resources/Games/PuffyContent/princess-garden/court-songbird.png
A	App/Resources/Games/PuffyContent/princess-garden/garden-boot.png
A	App/Resources/Games/PuffyContent/princess-garden/garden-friend.png
A	App/Resources/Games/PuffyContent/princess-garden/jam-tart.png
A	App/Resources/Games/PuffyContent/princess-garden/lace-parasol.png
A	App/Resources/Games/PuffyContent/princess-garden/orchard-key.png
A	App/Resources/Games/PuffyContent/princess-garden/ribbon-goose.png
A	App/Resources/Games/PuffyContent/princess-garden/rose-basket.png
A	App/Resources/Games/PuffyContent/princess-garden/rose-princess.png
A	App/Resources/Games/PuffyContent/princess-garden/scene.png
A	App/Resources/Games/PuffyContent/princess-garden/sweet-pea.png
A	App/Resources/Games/PuffyContent/princess-garden/tea-cup.png
A	App/Resources/Games/PuffyContent/princess-garden/watering-ewer.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/cloud-cookie.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/cloud-pinwheel.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/cloud-satchel.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/cloud-sheep.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/golden-horseshoe.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/hill-bell.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/moon-plum.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/pasture-picnic.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/puff-cloud.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/scene.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/sky-kite.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/sleepy-unicorn.png
A	App/Resources/Games/PuffyContent/unicorn-cloud/sunbeam-unicorn.png
M	App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift
M	App/Sources/Games/PuffyStickers/PuffyStickerStore.swift
M	App/Sources/Games/Tidy/UnpackingView.swift
M	Tests/PuffyRasterArtTests.swift
M	Tests/PuffyStickerStoreTests.swift
A	docs/art/proof/native-aaa-puffy-boards/puffy-boards-host.jpg
A	docs/art/proof/native-aaa-puffy-boards/unpacking-polish-host.jpg
M	tools/puffy_content/build.py
M	tools/puffy_content/test_catalog.py
A	tools/puffy_content/variants.py
A	tools/render_puffy_boards_host.py
A	tools/render_unpacking_polish_host.py
A	docs/art/audits/2026-12-14-native-aaa-puffy-boards-manifest.md
```
