# Two-stage Puffy Princess Studio

Model: GPT-6.3 Astra (`gpt-6.3-astra`). Branch `astra/native-aaa-puffy-irl-dense`, continuation base `c50dfcebb79c8c7b3ccef26bc6c076e891481866`. Source/proof checkpoint: `1408faa48adac958e07c1b037b666c18a1c1e2e5` independently verified at origin. This manifest is the only change after that checkpoint. No merge, main, Water Paint, Window Fog or other mode work.

## Actual two-stage behavior

Sun/Moon Court lead into the separate wardrobe. One mannequin has six categories with two real die-cuts each, twelve visible wardrobe tiles in responsive 3×4 or 2×6. Dressing occupies the native 4:3 fit and keeps the original art anchors. The layer compositor crops the 1200×900 transparent design at (280,120,640,640), yielding a 960×960 RGBA surface from the actual base and chosen hair, dress, shoes, wand, jewelry and crown. Background/chrome never enter that composite.

Transfer shows the whole design as a single sticker in a stock well, uses a sampled partial curl/adhesive backing, and seats by the same projected play layout. The new garden stage backgrounds do not contain the mannequin; placed princesses are distinct independently saved identities. Returning a placed princess to the studio retains that UUID and exact outfit and leaves other actors seated. Protected existing game data remains separate from the Studio archive; the model tests verify write failure, reload, Undo and reversible placement. Full square cutouts are constrained by the final bounds check.

## Proof and test coverage

`docs/art/proof/native-aaa-puffy-irl-dense/princess-studio-host.jpg` is a 1540×1680, 299478-byte host source replay (SHA-256 `e0616d66a7941fbff157d26e481e1ee997d2a9b4f7214a8a1ce20c338970a827`). Run `python3 -B tools/render_puffy_princess_studio_host.py --check` from the repository with Pillow and a cached Docker Swift 6 image. The fixture compiles actual Store, PlayGeometry, Grip and Motion helpers. It verifies that Rose and Pearl have distinct UUIDs, that the same Rose ID has the same six pieces after landing and return, and that Pearl stays on the play scene. Then it replays the two iPad 1024×768/iPhone SE 667×375 nominal point ratios for mid-dress with all twelve real pieces at right, original-anchor .57 composite peel, two manually staged designs landed on Sun's clear garden, and same-design restored dressing. Native PNGs and exact registration/stacking are used; Pillow is a host approximation of SwiftUI compositing and shadows/glyphs are omitted. The regular 20-piece expanded stock belongs to the broader Puffy book, not this wardrobe's 12 pieces.

Actual scoped Swift 6 focused 62/62 passed, including 3 new model methods and 2 new geometry methods. Python 18/18, including Studio's six image resources' dimensions and transparency. Focused Swift frontend syntax parsing and Git whitespace check passed. Final broad test not run; earlier changing geometry runs are not final-pass evidence.

No device overlay, Xcode runtime, touch feel, Apple accessibility, audio quality, haptic timing, 60 fps, or X05 claimed. The open garden play mat is visibly simpler than the dressing-room illustration; visual acceptance is not implied by portable checks.

## Exact continuation paths

20 source/proof changes plus this manifest, 21 total.

```
A  App/Resources/Games/PuffyContent/stages/moon-court/base.png
A  App/Resources/Games/PuffyContent/stages/moon-court/dressing.png
A  App/Resources/Games/PuffyContent/stages/moon-court/stage.png
A  App/Resources/Games/PuffyContent/stages/sun-court/base.png
A  App/Resources/Games/PuffyContent/stages/sun-court/dressing.png
A  App/Resources/Games/PuffyContent/stages/sun-court/stage.png
A  App/Sources/Games/PuffyStickers/PuffyPrincessComposite.swift
A  App/Sources/Games/PuffyStickers/PuffyPrincessPlayGeometry.swift
A  App/Sources/Games/PuffyStickers/PuffyPrincessStore.swift
A  App/Sources/Games/PuffyStickers/PuffyPrincessStudio.swift
M  App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift
A  Tests/PuffyPrincessPlayGeometryTests.swift
A  Tests/PuffyPrincessStoreTests.swift
A  docs/art/proof/native-aaa-puffy-irl-dense/princess-studio-host.jpg
M  tools/puffy_content/mannequin.py
A  tools/puffy_content/princess_stage_art.py
M  tools/puffy_content/test_catalog.py
M  tools/puffy_stickers/verify.py
A  tools/render_puffy_princess_studio_host.py
M  tools/verify_native_new_modes.py
A  docs/art/audits/2026-12-14-native-aaa-puffy-princess-studio-manifest.md
```
