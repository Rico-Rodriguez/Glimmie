# Puffy IRL dense sheets — evidence and changed-file manifest

- Model: GPT-6.3 Astra (`gpt-6.3-astra`); branch `astra/native-aaa-puffy-irl-dense`.
- Base: `50ac45b146e135d95b24ade1917f8cfcdfe657c0`. First tested source plus three proof states: `0325a5cb82a0fdd33c9bd2462364959ea22bd89c` (21:37:25 UTC commit time).
- Native Puffy only. No changes to Home, other play areas, Drawing, Coloring, Web or any main ref.

## Source changes and visible quality gap

- **20 physical cutouts at once on each of four sheets:** Sun Court, Moon Court, new Fern Brook, and new Bonbon Salon. Each sheet uses a four-column × five-row paper layout with irregular source alpha silhouettes, glossy/puffed art details and a physically matching silhouette left behind after pickup. Each cutout is individually draggable; bank arrows disappear on dense sheets. Earlier smaller sheets retain banked layout.
- **Dressed states and rich boards:** new layered fern/stream/forest scene with woodland faces and props, and illustrated salon with framed mirrors, furniture and themed styling cutouts. Both castle scenes add authored hair/château framing and eight new prop identities each; the six wearable body-zone roles still seat via preserved source anchors.
- **Protected IDs:** 19 playable boards, 260 sticker slots and 279 catalog PNGs. Comparing committed catalog objects: every prior sticker record and slot ID remains intact; new slots append to the courts, with both courts' scenery PNGs intentionally updated. Existing body-fit geometry, settled placement, cancel behavior and native feedback are retained; no new haptic/audio device result.
- **Visible residual, not merely an untested possibility:** the wide packed dock plus left tool rail leaves only a centered **495×371.25 pt** Sun Court art panel inside the nominal **1024×768 pt** iPad and **318×238.5 pt** in the **667×375 pt** phone. The dressed princess stays visually small and the court is clearly letterboxed compared with the physical-reference goal. Forest and salon art fill their respective scenery panes, not the dock. This is not an acceptance or full-viewport castle claim.

## Verification and proof

- Exact WSL broad `python3 -B tools/verify_unpacking2_host.py`: **132/132**, **89 Swift files parsed**. Focused `python3 -B tools/puffy_stickers/verify.py --docker`: **55/55** with overlap. Tests cover bounded unique slot positions, pickup/actual physical indices, older storage consistency, existing placement/partial peel. All **6 changed Swift files** also passed separate cached Swift frontend syntax; Apple-coupled raster tests are not executed here.
- `python3 -B -m unittest tools.puffy_content.test_catalog`: **6/6** catalog/PNG checks. `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`: **11/11**. `git diff --check` clean.
- `python3 -B tools/render_puffy_irl_dense_host.py --check` checks the production slot constants, scene images, source transparent cutouts and six point-box renders. Omit `--check` to regenerate using Python/Pillow.
- `docs/art/proof/native-aaa-puffy-irl-dense/puffy-dense-host.jpg`: **1788×1040**, **288,736 B**, SHA-256 `bb5fc17b2c6a418351018f9e2bf37272e2e9a06d8c0535c0f33fa2f0152771ea`. Three genuine states in equal relative scale: full Bonbon die-cut sheet, dressed Sun Court plus unicorn (and a labeled inspection crop), and Fern Brook with four actual cutout props placed low along the path/banks. Five rows, four columns; paper pitches **106/67pt**, rendered sticker square sides **103.88/65.66pt** on nominal zero-inset iPad/SE. Stock plus silhouette masks use native source alpha. This is **host source replay, not iOS screenshots**.
- Apple build/accessibility, device playtest and safe areas, live peeling/touch latency, audio/haptic timing, 60 fps and X05 are unverified. No claim of matching the physical-reference quality bar.

## Exact changed paths (74, including this manifest)

```text
A App/Resources/Games/PuffyContent/bonbon-salon/apricot-shampoo.png
A App/Resources/Games/PuffyContent/bonbon-salon/bow-hair-dryer.png
A App/Resources/Games/PuffyContent/bonbon-salon/button-stylist.png
A App/Resources/Games/PuffyContent/bonbon-salon/cinnamon-kitten.png
A App/Resources/Games/PuffyContent/bonbon-salon/jelly-polish.png
A App/Resources/Games/PuffyContent/bonbon-salon/lavender-cream.png
A App/Resources/Games/PuffyContent/bonbon-salon/lilac-hair-bow.png
A App/Resources/Games/PuffyContent/bonbon-salon/makeup-compact.png
A App/Resources/Games/PuffyContent/bonbon-salon/mint-hand-mirror.png
A App/Resources/Games/PuffyContent/bonbon-salon/peach-guest.png
A App/Resources/Games/PuffyContent/bonbon-salon/peach-polish.png
A App/Resources/Games/PuffyContent/bonbon-salon/peppermint-puppy.png
A App/Resources/Games/PuffyContent/bonbon-salon/pink-comb.png
A App/Resources/Games/PuffyContent/bonbon-salon/powder-puff.png
A App/Resources/Games/PuffyContent/bonbon-salon/ribbon-brush.png
A App/Resources/Games/PuffyContent/bonbon-salon/ribbon-perfume.png
A App/Resources/Games/PuffyContent/bonbon-salon/rose-hair-bow.png
A App/Resources/Games/PuffyContent/bonbon-salon/scene.png
A App/Resources/Games/PuffyContent/bonbon-salon/star-perfume.png
A App/Resources/Games/PuffyContent/bonbon-salon/tea-mug.png
A App/Resources/Games/PuffyContent/bonbon-salon/vanity-flowers.png
M App/Resources/Games/PuffyContent/catalog.json
A App/Resources/Games/PuffyContent/fern-brook/acorn-owl.png
A App/Resources/Games/PuffyContent/fern-brook/acorn.png
A App/Resources/Games/PuffyContent/fern-brook/bramble-fox.png
A App/Resources/Games/PuffyContent/fern-brook/brook-otter.png
A App/Resources/Games/PuffyContent/fern-brook/camp-lantern.png
A App/Resources/Games/PuffyContent/fern-brook/cloud-bunny.png
A App/Resources/Games/PuffyContent/fern-brook/dapple-badger.png
A App/Resources/Games/PuffyContent/fern-brook/fern-fawn.png
A App/Resources/Games/PuffyContent/fern-brook/fern-frond.png
A App/Resources/Games/PuffyContent/fern-brook/fly-agaric.png
A App/Resources/Games/PuffyContent/fern-brook/golden-beetle.png
A App/Resources/Games/PuffyContent/fern-brook/hazel-mouse.png
A App/Resources/Games/PuffyContent/fern-brook/honey-bear.png
A App/Resources/Games/PuffyContent/fern-brook/lantern-moth.png
A App/Resources/Games/PuffyContent/fern-brook/mint-frog.png
A App/Resources/Games/PuffyContent/fern-brook/moss-stone.png
A App/Resources/Games/PuffyContent/fern-brook/pear-basket.png
A App/Resources/Games/PuffyContent/fern-brook/pine-sprig.png
A App/Resources/Games/PuffyContent/fern-brook/rose-snail.png
A App/Resources/Games/PuffyContent/fern-brook/scene.png
A App/Resources/Games/PuffyContent/fern-brook/wild-strawberry.png
A App/Resources/Games/PuffyContent/moon-court/gem-brooch.png
A App/Resources/Games/PuffyContent/moon-court/glass-carriage.png
A App/Resources/Games/PuffyContent/moon-court/love-letter.png
A App/Resources/Games/PuffyContent/moon-court/palace-cat.png
A App/Resources/Games/PuffyContent/moon-court/pegasus-friend.png
A App/Resources/Games/PuffyContent/moon-court/rose-bouquet.png
A App/Resources/Games/PuffyContent/moon-court/royal-cake.png
M App/Resources/Games/PuffyContent/moon-court/scene.png
A App/Resources/Games/PuffyContent/moon-court/velvet-bow.png
A App/Resources/Games/PuffyContent/sun-court/gem-brooch.png
A App/Resources/Games/PuffyContent/sun-court/glass-carriage.png
A App/Resources/Games/PuffyContent/sun-court/love-letter.png
A App/Resources/Games/PuffyContent/sun-court/palace-cat.png
A App/Resources/Games/PuffyContent/sun-court/pegasus-friend.png
A App/Resources/Games/PuffyContent/sun-court/rose-bouquet.png
A App/Resources/Games/PuffyContent/sun-court/royal-cake.png
M App/Resources/Games/PuffyContent/sun-court/scene.png
A App/Resources/Games/PuffyContent/sun-court/velvet-bow.png
M App/Sources/Games/PuffyStickers/PuffyStickerContact.swift
M App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift
M App/Sources/Games/PuffyStickers/PuffyStickerStore.swift
A docs/art/audits/2026-12-14-native-aaa-puffy-irl-dense-manifest.md
A docs/art/proof/native-aaa-puffy-irl-dense/puffy-dense-host.jpg
M Tests/PuffyContactTests.swift
M Tests/PuffyRasterArtTests.swift
M Tests/PuffyStickerStoreTests.swift
M tools/puffy_content/build.py
A tools/puffy_content/dense_woods_salon.py
M tools/puffy_content/mannequin.py
M tools/puffy_content/test_catalog.py
A tools/render_puffy_irl_dense_host.py
```
