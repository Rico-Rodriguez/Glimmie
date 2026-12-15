# Princess Studio: physical wardrobe and edge-to-edge play

- GPT-6.3 Astra (`gpt-6.3-astra`); branch `astra/native-aaa-puffy-irl-dense`. Continuation base `492713d2636355d378b12be27336cc7f871a0fb9`. Product/proof freeze `400d783533a5f0e8bb5f5aeb902a66f5103aea74`, verified at origin. Manifest-only after the checkpoint. No merge, other mode, or Water/Fog work in this pass.

## Concrete changes

The wardrobe's actual die-cut can lift from its anchored cell, peel with the real strip solver, and track the original grip after detachment. The accepting body shape uses the appropriate piece-family fit zone and accepts a forgiving finger or lifted center. A partial or rejected drop leaves the last outfit unchanged. Lifting an installed garment to the wardrobe strips only that piece from the same stable princess and shows the same stock ID again. Existing semantic tap access remains. Stage 1 still fits its composition around separately anchored wardrobe controls.

Stage 2 fills the raw viewport with centered 4:3 aspect-fill; wardrobe rail/contact safety does not reduce the painted background. The nominal iPad rectangle is [0, 0, 1024, 768]. The nominal iPhone SE artwork rectangle is [0, −62.625, 667, 500.25] behind its 667×375 viewport, so ambiance can crop at the top and bottom rather than letterbox. Stored normalized centers map to the independent expanded safe rectangle: [86, 6, 716.96, 756] iPad, [64, 6, 492, 363] phone. Full sprite bounds clamp away from the controls. The original separate gown → whole-princess transfer → landed scene → same outfit back workflow still uses its separate protected archive and leaves an independent companion placed.

## Proof and tests

`docs/art/proof/native-aaa-puffy-irl-dense/princess-studio-physical-host.jpg` is a 1690×2500 host source replay, 512685 bytes, SHA-256 `41eb5cc4346488d544783a665e921658274557fb9dd790ea56a77c1cc776ae57`. Reproduce with `python3 -B tools/render_puffy_princess_physical_host.py --check` in WSL with Pillow and cached Swift 6 Docker; without the flag it regenerates the JPG. The proof runs production drop and contact geometry against the exact fit/drop/restock ID and production model; it preserves the same UUID on return and a second independent saved outfit. The four original stages remain visible across the six paired phone/iPad panels, including a curled stock gown, fitted gown, same gown restocked, then the whole peel, full-bleed two-token scene and redesign. The software draws production PNG alpha and actual Swift strip results; the dashed fit outline and shadows are host approximations, native glyphs and physical motion omitted.

Actual scoped Linux Swift 6 **67/67** passed; all five modified Swift files separately passed explicit frontend syntax parsing. Python catalog + Storybook **18/18**, host fixture `--check`, and Git whitespace gate passed. No broader final suite claimed. On a brand-new wardrobe followed by a failed first wear save, the draft creation can already have succeeded; that leaves an empty draft rather than losing existing designs. This is not device-level lifecycle verification.

No iOS screenshots, Apple runtime/accessibility, measured grip/haptic/audio latency, 60 fps, or X05 claim. Stage 1 intentionally remains fitted, and Stage 2 intentionally crops only peripheral artwork where device proportions differ.

## Exact continuation paths

8 source/proof paths plus this manifest (9 total).

```
A  App/Sources/Games/PuffyStickers/PuffyPrincessGarmentDrop.swift
M  App/Sources/Games/PuffyStickers/PuffyPrincessPlayGeometry.swift
M  App/Sources/Games/PuffyStickers/PuffyPrincessStudio.swift
A  Tests/PuffyPrincessGarmentDropTests.swift
M  Tests/PuffyPrincessPlayGeometryTests.swift
A  docs/art/proof/native-aaa-puffy-irl-dense/princess-studio-physical-host.jpg
M  tools/puffy_stickers/verify.py
A  tools/render_puffy_princess_physical_host.py
A  docs/art/audits/2026-12-14-native-aaa-puffy-princess-studio-physical-manifest.md
```
