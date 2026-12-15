# Puffy Princess Studio: three mannequins, larger wardrobe, and reusable scene transfers

- Model: GPT-6.3 Astra (`gpt-6.3-astra`).
- Branch `astra/native-aaa-puffy-irl-dense`; exact continuation base `0b2ba602e5a5aa04ed6e32fede23d4bd8b50a7b4` (previous Studio source `1408faa` plus its original proof manifest). Implementation/proof freeze `42cdfa9c01b4ec597003ac47495e95d10a7c0e38` independently verified at origin; this manifest is the only addition after it. No merge, main or other room work.

## Concrete changes

- Rose is a third original mannequin choice alongside Sun and Moon, with a new transparent base and separate dressing art. Each mannequin keeps the twelve existing wardrobe choices plus six new real die-cuts: IDs 12–17 for dress, crown, hair, shoes, wand and necklace. The registered anchor for each family stays fixed, old IDs remain intact, and each outfit keeps at most one variant in each of six families. These are Studio assets only, not new legacy board IDs or a modification of the usual 20-piece sticker sheet.
- The iPad uses all 18 in a 3×6 wardrobe (66pt tiles in the modeled 1024×768 landscape case); the modeled 667×375 iPhone SE uses 2 columns with 12 on page 1 and the actual six on page 2 (46pt tiles), with a 44pt pictorial page button. It does not claim that 18 remain simultaneously visible on the small phone.
- Pictorial destination cards select Sun Castle, Moon Castle, Fern Brook or Bonbon Salon. The separate destination stage shows the same composite in its stock well for a real peel. Changing destination presentation does not clear the committed origin item; the new position commits only on a valid drop. Cancel preserves the original. A reused princess remains the same model UUID, and return opens the same six-piece outfit. A second independent princess can exist without evicting or merging the first one. Forest and salon use their existing actual rich plate art; the castle play courtyard remains simpler. No princess is baked into these play plates.

## Reproducible source replay

- `docs/art/proof/native-aaa-puffy-irl-dense/princess-studio-expanded-host.jpg`, 1690×2500, 435534 bytes, SHA-256 `f6e5e53465ae86b1625142b454febec9a7096ed669b819ad4d634c7ec9a10418`.
- Run `python3 -B tools/render_puffy_princess_studio_expanded_host.py --check` with Pillow and cached Docker Swift 6 in WSL (omit flag to re-emit the JPG). Runs the production pure Store, layout/grip and strip math with minimal platform stubs. It uses the same completed Rose (12, 15, 14, 17, 16, 13) through all four destination calls and retrieval; distinct Moon UUID and its Fern placement survive the retrieval. Twelve whole-viewport fixtures on the sheet show actual Rose wardrobe, a .57 sample of the original-anchor peel with the same transparent face and backing, two doll poses settled in Fern, the same six layers back in Studio, and that same Rose in Bonbon and Castle. Moon Castle is executed by the model fixture, not a pictured output.
- Hosts render actual PNGs and native registration/ordering; some UI glyphs and hardware shadows are omitted. Photos are not iOS or Apple builds. The manually arranged legal fixture characters are never written into an existing user's save or added by opening a scene.

## Verification

- Scoped portable Swift 6: **64/64** passed. Eight modified Swift source/test files separately passed explicit Swift 6 frontend parsing. Python catalog/Storybook **18/18** passed; scoped proof check and Git diff whitespace check passed. No whole-repository final broad suite claimed.
- Apple build/typecheck, native rendered captures, actual touch/peel, physical audio/haptic timing, VoiceOver/Switch and X05 remain unverified.

## Exact continuation paths

32 source/proof paths at the freeze plus this manifest (33 total).

```
A  App/Resources/Games/PuffyContent/stages/moon-court/wardrobe/12.png
A  App/Resources/Games/PuffyContent/stages/moon-court/wardrobe/13.png
A  App/Resources/Games/PuffyContent/stages/moon-court/wardrobe/14.png
A  App/Resources/Games/PuffyContent/stages/moon-court/wardrobe/15.png
A  App/Resources/Games/PuffyContent/stages/moon-court/wardrobe/16.png
A  App/Resources/Games/PuffyContent/stages/moon-court/wardrobe/17.png
A  App/Resources/Games/PuffyContent/stages/rose-court/base.png
A  App/Resources/Games/PuffyContent/stages/rose-court/dressing.png
A  App/Resources/Games/PuffyContent/stages/rose-court/wardrobe/12.png
A  App/Resources/Games/PuffyContent/stages/rose-court/wardrobe/13.png
A  App/Resources/Games/PuffyContent/stages/rose-court/wardrobe/14.png
A  App/Resources/Games/PuffyContent/stages/rose-court/wardrobe/15.png
A  App/Resources/Games/PuffyContent/stages/rose-court/wardrobe/16.png
A  App/Resources/Games/PuffyContent/stages/rose-court/wardrobe/17.png
A  App/Resources/Games/PuffyContent/stages/sun-court/wardrobe/12.png
A  App/Resources/Games/PuffyContent/stages/sun-court/wardrobe/13.png
A  App/Resources/Games/PuffyContent/stages/sun-court/wardrobe/14.png
A  App/Resources/Games/PuffyContent/stages/sun-court/wardrobe/15.png
A  App/Resources/Games/PuffyContent/stages/sun-court/wardrobe/16.png
A  App/Resources/Games/PuffyContent/stages/sun-court/wardrobe/17.png
M  App/Sources/Games/PuffyStickers/PuffyPrincessComposite.swift
M  App/Sources/Games/PuffyStickers/PuffyPrincessPlayGeometry.swift
M  App/Sources/Games/PuffyStickers/PuffyPrincessStore.swift
M  App/Sources/Games/PuffyStickers/PuffyPrincessStudio.swift
M  App/Sources/Games/PuffyStickers/PuffyStickerRoom.swift
M  App/Sources/Games/PuffyStickers/PuffyStickerStore.swift
M  Tests/PuffyPrincessPlayGeometryTests.swift
M  Tests/PuffyPrincessStoreTests.swift
A  docs/art/proof/native-aaa-puffy-irl-dense/princess-studio-expanded-host.jpg
A  tools/puffy_content/studio_wardrobes.py
M  tools/puffy_content/test_catalog.py
A  tools/render_puffy_princess_studio_expanded_host.py
A  docs/art/audits/2026-12-14-native-aaa-puffy-princess-studio-expanded-manifest.md
```
