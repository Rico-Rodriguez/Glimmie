# Puffy IRL dense: focused spread and physical sheet

- Model: GPT-6.3 Astra (`gpt-6.3-astra`).
- Branch: `astra/native-aaa-puffy-irl-dense`. Continuation base `3095b0313d5a40991e9bbc4374a0478b35aeab86`; source and proof `ff3045118f7b774923fdf918b8f29b1073b52653` verified at origin. The continuation was not merged. This manifest adds only itself after that checkpoint.
- Coverage: only the native Puffy room/contact, existing castle, forest and salon production art, source generators, focused test and proof. No catalog IDs, placement schema, drawing, coloring, web, Water Paint or Window Fog changed.

## Visible behavior

Dense boards start focused, with a pinned pictorial sheet control. The folded stage no longer reserves stock width. Opening the sheet puts 20 large die-cuts and a playable stage on the same viewport; explicitly folding it again restores the larger projection. Non-dense stock still uses its earlier layout. The folded state does not insert a saved edit; placements reproject from their existing normalized centers, and the folded screen cannot accidentally hit stock. Explicit Return to Sheet first commits through the existing store, then opens its stock slot rather than drawing a flight between two coordinate spaces. Preparing to change the layout cancels active contact and clears transient effects; Apple multitouch behavior remains unverified.

The fitted court uses all of its 4:3 art, not a cropped princess. At nominal zero-inset 1024×768 iPad and 667×375 iPhone SE safe boxes, the closed sheet gives court art **935×701.25pt** (91.3% of safe height) and **500×375pt** (100%). The left control rail and aspect-fit fill still exist; this is not literal 100%-width court artwork. Forest and salon use full-width aspect-fill in this state (peripheral cropping depends on aspect ratio). The opened sheet reserves **440 / 284pt** and has die-cut drawing sides of **103.88 / 65.66pt** respectively. The same six original garment positions plus the scene's unicorn are visible on the new Sun Court palette, with raised/rim shading represented by baked die-cut artwork. It is still illustrated art, not measured physical embossing or a claim of parity with the reference photos.

## Reproducible evidence

- `py -3.10 -B -X utf8 tools/render_puffy_dense_focus_host.py --check` checks source bindings, texture inventory, layout integers and replays eight matched nominal viewport fixtures. Without `--check` writes `docs/art/proof/native-aaa-puffy-irl-dense/puffy-dense-focus-host.jpg`, 1760×1635, 353294 bytes, SHA-256 `15ab0a8f491a8a996b1828ae43441f2ad918407350b87709fffe90cdd3d6a13d`.
- The sheet uses production PNGs, a static canonical six-piece placement and a source geometry model. The separate gloss tile is an enlarged, unedited app asset on paper, not a cropped princess used in place of a full stage. Includes Sun Court focused, Bonbon Salon sheet open, Fern Brook and Bonbon Salon focused. Native toolbar glyphs and transient interactions are omitted. No iOS screenshots, live safe-area tests, or hardware data.
- Ordered source PNG fingerprints (SHA-256 of concatenated per-PNG SHA-256 binary digests, scene then authored slot order): Sun Court `9564afcad41e0cf862402d5bb50458333e273d7632d0b7162ccf895d0591f0bd`; Fern Brook `dc0bb95da9a85fc2b7c4abf0032613a7b6c71cf0d7c82973e35b1ab3d891c85a`; Bonbon Salon `5ee560908258257f96f2a47df3a7dcad42cbe07c9a44820331bff9420a6a1a57`.

## Tests and open device gates

- Linux Swift 6 portable: 133/133 broad (`python3 -B tools/verify_unpacking2_host.py`, 89 Swift syntax parses); focused 56/56 (`python3 -B tools/puffy_stickers/verify.py --docker`, overlapping), including one new production-layout test covering normalized canvas placement in both modes and absence of stock contacts while folded.
- Python catalog + Storybook 17/17; proof check and Git whitespace check passed.
- Apple/Xcode UI validation, physical touch or peel feel, audio/haptic timing, 60 fps and X05 remain open.

## Exact changed paths since 3095b03

91 at the source/proof checkpoint plus this manifest (92 total for this continuation).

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
M  App/Resources/Games/PuffyContent/moon-court/bow-slippers.png
M  App/Resources/Games/PuffyContent/moon-court/cloud-curls.png
M  App/Resources/Games/PuffyContent/moon-court/comet-wand.png
M  App/Resources/Games/PuffyContent/moon-court/gem-brooch.png
M  App/Resources/Games/PuffyContent/moon-court/glass-carriage.png
M  App/Resources/Games/PuffyContent/moon-court/heart-pendant.png
M  App/Resources/Games/PuffyContent/moon-court/love-letter.png
M  App/Resources/Games/PuffyContent/moon-court/moon-tiara.png
M  App/Resources/Games/PuffyContent/moon-court/palace-cat.png
M  App/Resources/Games/PuffyContent/moon-court/pearl-pendant.png
M  App/Resources/Games/PuffyContent/moon-court/pegasus-friend.png
M  App/Resources/Games/PuffyContent/moon-court/petal-braids.png
M  App/Resources/Games/PuffyContent/moon-court/rose-bouquet.png
M  App/Resources/Games/PuffyContent/moon-court/rose-gown.png
M  App/Resources/Games/PuffyContent/moon-court/royal-cake.png
M  App/Resources/Games/PuffyContent/moon-court/scene.png
M  App/Resources/Games/PuffyContent/moon-court/star-gown.png
M  App/Resources/Games/PuffyContent/moon-court/star-slippers.png
M  App/Resources/Games/PuffyContent/moon-court/sun-tiara.png
M  App/Resources/Games/PuffyContent/moon-court/tulip-wand.png
M  App/Resources/Games/PuffyContent/moon-court/velvet-bow.png
M  App/Resources/Games/PuffyContent/sun-court/bow-slippers.png
M  App/Resources/Games/PuffyContent/sun-court/cloud-curls.png
M  App/Resources/Games/PuffyContent/sun-court/comet-wand.png
M  App/Resources/Games/PuffyContent/sun-court/gem-brooch.png
M  App/Resources/Games/PuffyContent/sun-court/glass-carriage.png
M  App/Resources/Games/PuffyContent/sun-court/heart-pendant.png
M  App/Resources/Games/PuffyContent/sun-court/love-letter.png
M  App/Resources/Games/PuffyContent/sun-court/moon-tiara.png
M  App/Resources/Games/PuffyContent/sun-court/palace-cat.png
M  App/Resources/Games/PuffyContent/sun-court/pearl-pendant.png
M  App/Resources/Games/PuffyContent/sun-court/pegasus-friend.png
M  App/Resources/Games/PuffyContent/sun-court/petal-braids.png
M  App/Resources/Games/PuffyContent/sun-court/rose-bouquet.png
M  App/Resources/Games/PuffyContent/sun-court/rose-gown.png
M  App/Resources/Games/PuffyContent/sun-court/royal-cake.png
M  App/Resources/Games/PuffyContent/sun-court/scene.png
M  App/Resources/Games/PuffyContent/sun-court/star-gown.png
M  App/Resources/Games/PuffyContent/sun-court/star-slippers.png
M  App/Resources/Games/PuffyContent/sun-court/sun-tiara.png
M  App/Resources/Games/PuffyContent/sun-court/tulip-wand.png
M  App/Resources/Games/PuffyContent/sun-court/velvet-bow.png
M  App/Sources/Games/PuffyStickers/PuffyStickerContact.swift
M  App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift
M  Tests/PuffyContactTests.swift
A  docs/art/proof/native-aaa-puffy-irl-dense/puffy-dense-focus-host.jpg
M  tools/puffy_content/dense_woods_salon.py
M  tools/puffy_content/mannequin.py
A  tools/render_puffy_dense_focus_host.py
A  docs/art/audits/2026-12-14-native-aaa-puffy-irl-dense-focus-manifest.md
```
