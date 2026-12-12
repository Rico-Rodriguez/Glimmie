# Storybook production pipeline

The machine that turns Sunlit Storybook generations into tintable,
animatable SwiftUI part stacks. Design source of truth:
`docs/art/glimmie-storybook-design.md`. Prompt source of truth:
`prompt_template_v2.md` in this folder.

## Flow

1. **Generate** (outside this folder): local Ideogram 4.6 bulk, NB3 Flow
   heroes only, Flux Kontext identity/expression variants. Cutout subjects
   on plain cream `#FDF8EE`; sprite pages as 3x3 grids; backdrops full-frame
   (ship as raster PNG, never traced).
2. **Key / slice**: `storybook_pipeline.py cutout|slice` — edge-aware cream
   keying (candidate tolerance <= ~20; NB3 vignette/JPEG noise), enclosed
   pale detail preserved, fringe decontaminated by un-multiplying the
   background. Sprite pages slice row-major into transparent PNGs.
3. **Trace**: `storybook_pipeline.py trace [--palette-locked]` — vtracer
   `color_precision=6, layer_difference=16, filter_speckle=8,
   max_colors=24, path_precision=0`, or the palette-locked 15-color option
   (`palette.json` -> `vtracerPalette15`). Alpha is hardened before tracing
   so fringe does not become a cream outline path.
4. **Group**: name the traced paths into parts (id + class in the SVG).
   Paint order is document order and is frequently non-contiguous
   (hair-back, face, dress-main, hair-top) — never sort or regroup.
   Stacked silhouettes that must not peek out during transforms get a
   `<clipPath>` rect (the girl's hair clip). Expression feature groups are
   separate `<g id="expr-<name>">` overlays traced from Kontext variants of
   the identical body; correction transforms on the group are preserved.
5. **Manifest**: `storybook_pipeline.py manifest grouped.svg out.json
   --expressions expressions.svg` emits `glimmie.storybook-parts.v1`:
   per part `id, role, fill, fillToken, paletteDistance, paintOrder, bbox,
   anchor, visibility, tintRole?, clip?, transform?, d`. The cream `bg`
   path is dropped. Bundled manifests live in
   `App/Resources/Games/Storybook/` and are parsed at runtime by
   `App/Sources/Shared/StorybookCharacter.swift` (M/C/Z path parser, no
   third-party SVG renderer). `emit-swift` produces generated Swift data
   for targets that cannot ship resources.
6. **QA gates**: `storybook_pipeline.py qa <manifest.json|png...>` —
   schema, duplicate ids, paint-order monotonicity, near-black detection
   (zero black ink; story navy passes), palette distance vs
   `palette.json` tokens, path parseability, transparency and dominant
   colors for PNGs. `sheet` renders a composite contact sheet from the
   manifest paths themselves (every expression + a tint variant) — check
   it visually before shipping.

## Runtime contract (StorybookCharacter.swift)

- `StorybookCharacterView(manifest:expression:tints:hiddenPartIDs:...)`:
  part visibility by expression, fill tint binding by `tintRole`,
  `scaleEffect(y:)` blink/wink about each eye part's anchor, hair sway
  `rotationEffect` about the hair anchor with clip regions applied,
  idle blink/sway that stops under Reduce Motion or when paused.
- `StorybookGirlView` loads the bundled girl manifest; if it is missing or
  invalid it renders nothing, so host surfaces keep their existing art as
  the fallback.

## First character

`sources/storybook-girl-grouped.svg` (19 named parts) +
`sources/storybook-girl-expressions.svg` (closed/laugh/surprised feature
groups) -> `App/Resources/Games/Storybook/storybook-girl.json` (38 parts).
Regenerate with the manifest command above; a unit test pins the bundled
JSON to the sources. Known gap: the Dec 11 "surprised" features drifted to
white sclera + lashes (pre-v2 prompt); they are in the manifest but not
exposed in the UI until regenerated under template v2.

## Tests

`python3 tools/storybook/test_storybook_pipeline.py` (no vtracer needed).
Tracing itself needs `pip install -r tools/storybook/requirements.txt`.

## DressUp flat manifest

`dressup_flat.py` converts the Dec 11 production assets (character-wardrobe
wave 1+2, dressup-pets, backdrops-queue) into the bundled
`App/Resources/Games/Storybook/storybook-dressup.json`
(`glimmie.storybook-dressup.v1`: 222 items placed on the girl 1024 canvas,
20 pets on the 600x660 pet canvas, body underlayer) plus 16 composed
backdrop PNGs (`bg_*.png`, one per DressUp bg id). Runtime:
`App/Sources/Games/DressUp/DressUpFlat.swift` — the shared girl is the
DressUp model; old vector art in dressup.json is the fallback (and still
draws the 12 procedural Hanbok/jewel-fairy pieces and pet wear).

    python3 tools/storybook/dressup_flat.py build --wave1 DIR --wave2 DIR \
        --pets DIR --backdrops DIR \
        --dressup-json App/Resources/Games/DressUp/dressup.json \
        --girl-json App/Resources/Games/Storybook/storybook-girl.json \
        --out-manifest App/Resources/Games/Storybook/storybook-dressup.json \
        --out-bg-dir App/Resources/Games/Storybook
    python3 tools/storybook/dressup_flat.py validate \
        App/Resources/Games/Storybook/storybook-dressup.json \
        --dressup-json App/Resources/Games/DressUp/dressup.json
    python3 tools/storybook/dressup_flat.py sheet \
        App/Resources/Games/Storybook/storybook-dressup.json \
        --out-dir /tmp/sheets --bg-dir App/Resources/Games/Storybook

## Tidy / Unpacking flat manifest

`tidy_flat.py` converts the Dec 11 Tidy production assets (65 union item
kinds + 7 fillers traced SVG, 12 scene plates + 7 front layers, 6 room
plates) into the bundled `App/Resources/Games/Storybook/storybook-tidy.json`
(`glimmie.storybook-tidy.v1`) plus `tidy-scene-*.png` / `tidy-room-*.png`
plates next to it. Items scale-to-fill their exact repo rect around the
bottom-center rest anchor (the book-aspect fix: front-cover art fills the
34x140 spine slot); body-color parts carry a tintRole so strict
books/crayons/socks/blocks keep palette color identity. Scene/room
composition shapes and room surface rects/restY are recorded in the
manifest as SwiftUI-Shape-ready specs. Runtime:
`App/Sources/Games/Tidy/TidyFlat.swift`; old vector art is the fallback.

    python3 tools/storybook/tidy_flat.py build --tidy DIR \
        --out-manifest App/Resources/Games/Storybook/storybook-tidy.json \
        --out-plate-dir App/Resources/Games/Storybook
    python3 tools/storybook/tidy_flat.py validate \
        App/Resources/Games/Storybook/storybook-tidy.json \
        --plate-dir App/Resources/Games/Storybook
    python3 tools/storybook/tidy_flat.py sheet \
        App/Resources/Games/Storybook/storybook-tidy.json \
        --out-dir /tmp/sheets --plate-dir App/Resources/Games/Storybook

## Bakery flat manifest

`bakery_flat.py` converts the Dec 11 Bakery production assets (8 customers,
37 toppings + 5 code sprinkle bits, treats/kitchen props, oven/counter/
window traced SVG, raster awning + apricot backdrop plate, eyes/mouth/cheeks
code shapes) into the bundled
`App/Resources/Games/Storybook/storybook-bakery.json`
(`glimmie.storybook-bakery.v1`: 111 traced repo sprites + 14 extras) plus
`bakery-backdrop.png` / `bakery-awning.png` plates next to it. Each item
maps into the old sprite's exact union bbox in its native coordinate space
(toppings centered 0,0, customers 400x440, treats 600 stage, counter tile
1200x260), so call-site geometry, orders and saves are unchanged; tintRole
parts recolor with the call site's flavor/frosting/liner/candy RGB.
Customers carry face anchors for expression swaps over their baked faces.
Runtime: `App/Sources/Games/Bakery/BakeryFlat.swift`; old vector art (and
the staged customer atlas) is the fallback.

    python3 tools/storybook/bakery_flat.py build --bakery DIR \
        --repo-bakery-json App/Resources/Games/Bakery/bakery.json \
        --out-manifest App/Resources/Games/Storybook/storybook-bakery.json \
        --out-plate-dir App/Resources/Games/Storybook
    python3 tools/storybook/bakery_flat.py validate \
        App/Resources/Games/Storybook/storybook-bakery.json \
        --plate-dir App/Resources/Games/Storybook
    python3 tools/storybook/bakery_flat.py sheet \
        App/Resources/Games/Storybook/storybook-bakery.json \
        --out-dir /tmp/sheets --plate-dir App/Resources/Games/Storybook
