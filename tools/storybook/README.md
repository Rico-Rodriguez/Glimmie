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

## PetVet flat manifest

`petvet_flat.py` takes `staging/petvet/` as source art and the shipped
`PetVet/petvet.json` as the authority for ids, anchors, tool tips, tints
and native drawing bounds. Run from the repository root with Python 3.10+
and Pillow 9.1+:

    python3 tools/storybook/petvet_flat.py build --petvet tools/storybook/staging/petvet \
        --repo-petvet-json App/Resources/Games/PetVet/petvet.json \
        --out-manifest App/Resources/Games/Storybook/storybook-petvet.json \
        --out-plate-dir App/Resources/Games/Storybook
    python3 tools/storybook/petvet_flat.py validate \
        App/Resources/Games/Storybook/storybook-petvet.json \
        --repo-petvet-json App/Resources/Games/PetVet/petvet.json \
        --plate-dir App/Resources/Games/Storybook
    python3 tools/storybook/petvet_flat.py sheet \
        App/Resources/Games/Storybook/storybook-petvet.json \
        --plate-dir App/Resources/Games/Storybook --out-dir build/petvet-sheets

The bundle contains `storybook-petvet.json` (`glimmie.storybook-petvet.v1`),
`petvet-exam.png` and `petvet-lobby.png`. The 98 vector entries comprise
16 patients, 20 tools, 29 props, 8 finds, 19 code shapes and 6 room props.
Category prefixes separate the bandage tool from the bandage prop.
`tear` is retained for repo coverage; `heart` and `sparkle` are unused
extras. The live lobby sign uses the supplied `heart_cross` glyph; the
traced sign's heart obscures its cross in source paint order. The exam's
baked badge is unchanged. Particle and wrap effects remain code. Tool tints are
shelf accents, not recolors; bow, leaf and bug variants keep their own ids.

`App/Sources/Games/PetVet/PetVetFlat.swift` validates the entire set
and caches both plates and parsed paths. Any missing or invalid required
art disables the set for all surfaces, including the drawer and finds;
keep the legacy JSON and sprite atlases for that fallback. A patient's
600×660 canvas has a centered, 540-unit maximum extent and feet at y=640.
`petvet_flat_faces.py` registers traced features before the live eyes and
mouth replace them, including in calm/open and tracking poses. Rooms keep
their 1400×834 center crop. The bare room kit was not staged, so the lobby
restores the wall and floor from the two staged interiors and keeps the
scrolling seats and pulsing sign live.

The exam plate uses the same room crop without the baked cabinet. The
original table trace now follows the fitted game stage, not the cropped
wall. Its top spans y≈728–777 on the 1024×834 stage; all 16 patients'
visible feet (y≈740–759) and the flat contact shadow (y≈732–758) sit on
that surface. The legacy shadow, animation pivot and puddle stay put.
The original room composition rect records the staged layout,
not the live table transform. Check the narrow and wide exam proofs as
well as `placement-exam.png`; the patient scale, anchors and hit tests
must not move to compensate for a background crop.

The exam alone reduces cheek size and opacity to 65% each. Two small
chill marks sit outside the eye pair; sky-shade rims keep them and the
mouth bubbles visible against pale fur. `petvet_tool_fit.py` aligns the
spoon bowl to (66,76) and the exposed cream to (112,78) in their 140-unit
tool frames. It also angles the existing brush and seats the toothpaste
on its bristles. These are art transforms, not changes to gameplay tips.
The staged brush and toothbrush still lack fine bristle detail.

Sparkle Bath uses mint shade and a navy rim on the five outer contours,
leaving the highlights clear. Super Vet repeats the supplied cross over
the terracotta heart in paper cream, so it remains visible at 100 points.

Compare `build/petvet-sheets/` with `tools/storybook/staging/petvet/sheets/`.
The four `petvet-faces-*.png` sheets show every patient in all 11 face
presets plus two look offsets. Check panda eye contrast, beak/snout edges,
exam table placement, the seat row, the held stethoscope, pale overlays,
tools, props and finds. The iOS suite includes
`PetVetFlatTests` for geometry, rejection of incomplete art, old clinic
saves, expression changes, treasure ownership and rendering.

## Fairies flat art

```sh
python -B tools/storybook/fairies_flat.py build --fairies tools/storybook/staging/fairies --out-manifest App/Resources/Games/Storybook/storybook-fairies.json --out-plate-dir App/Resources/Games/Storybook
python -B tools/storybook/fairies_flat.py validate App/Resources/Games/Storybook/storybook-fairies.json
python -B tools/storybook/fairies_flat.py sheet App/Resources/Games/Storybook/storybook-fairies.json --out-dir build/fairies-sheets
```

Use a Python environment with Pillow and the existing storybook converter
dependencies. The bundle has 128 vector items, 12 face registrations,
27 wing masks and one 1536×1152 berry plate. The runtime validates and
caches the entire set; if a required asset or the plate is missing or
invalid, all Fairies surfaces use the legacy art together.

The exposed wing mask is in the staged trace's art coordinates. A painted
fairy draws the visible wings first, applies the saved design under the
intersection of that mask and the canonical wing paths, then draws the
foreground body from the complementary mask. No saved point, span, hit
test, stamp budget or transform changed. Paint outside the visible wing
is still saved and editable in the salon; it does not cover the face,
clothes or background on a small fairy. The baked wings do not flap
independently. Check the dense before/after proof at actual compact scale.

The five stations retain their game anchors. Four have abutting front and
back cutlines; the dance platform is a single back layer. The bath splits
at the cup rim (local y = -10). The treat station uses the gap between
the chair and tabletop (y = -6), keeping the chair behind the fairy and
the tabletop in front of its feet, under the live treats. The carousel,
salon mirror, tea table, and live tea cup stay drawn in the game: the
staged props would overlap the riders, wing workspace or tea state.
`scene-chandelier` is live under the existing pulse; `tea-cupPlate` is
used as the compact hanbok tea prop, not as a replacement for the
animated cup. The wand uses the staged topper and angle-corrected shaft
with the original moving ribbon at its collar; the five staged ribbons
are used in the tray. The shell, night background, salon and tea rooms,
and tea/salon state animations remain code-drawn.

Unused extras include the three base wings (the per-kinds are used), the
split hair pieces, standalone emblems, `cheeks` (already baked), the
shelf arch and the three unused static scene props listed above. Code
effects stay live where they carry position or timing; the staged glow
is used for the wand. The staged defects listed in the wiring brief were
not redrawn. Compare `build/fairies-sheets/` against
`tools/storybook/staging/fairies/sheets/`; `FairiesFlatTests` also runs
actual SwiftUI renders, validates the whole bundle, and checks canonical
geometry, unchanged saves and mask containment.

## Salon flat art

```sh
python -B tools/storybook/salon_flat.py build --salon tools/storybook/staging/salon --out-manifest App/Resources/Games/Storybook/storybook-salon.json --out-plate-dir App/Resources/Games/Storybook
python -B tools/storybook/salon_flat.py validate App/Resources/Games/Storybook/storybook-salon.json
python -B tools/storybook/salon_flat.py sheet App/Resources/Games/Storybook/storybook-salon.json --out-dir build/salon-sheets
python -B tools/storybook/test_storybook_pipeline.py
```

The standalone `sheet` command renders `registration.png` (room, chair and
cape on the berry plate, without a client) and `tools-clips-finds.png`
(the actual vector registrations with active points marked). For the live
client and hair use the **real** `SalonFlatTests` simulator sheets, not a
static wig or a second implementation of the 70-lock simulation in Python.
On macOS after XcodeGen, with an available iPad simulator UDID:

```sh
xcodebuild test -project Glimmie.xcodeproj -scheme Glimmie -configuration Debug -destination "id=$UDID" -derivedDataPath testbuild CODE_SIGNING_ALLOWED=NO -resultBundlePath build/salon.xcresult
xcrun xcresulttool export attachments --path build/salon.xcresult --output-path build/salon-runtime-proofs
python -B tools/storybook/salon_flat.py sheet App/Resources/Games/Storybook/storybook-salon.json --out-dir build/salon-sheets --runtime-dir build/salon-runtime-proofs
```

Use fresh result and export paths. `--runtime-dir` accepts the XCTest
attachment manifest or the eight named PNGs from the review run and fails
if any is missing. Compare `stage` (1024×834), `yaw` (all six 60° steps),
`album` (drawer tile and saved portrait), `held` (navy working point, berry
finger), `clips` (worn and carried), `trays` (dock, finds, star dryer,
scissor articulation and swatches), `dyes` and `states` (dry, wet, curled,
straightened, tangled, gloss, ties, suds, glitter, rainbow) with
`tools/storybook/staging/salon/sheets/` before review. The live client and
finger fit require visual approval, not just a green test run.

The 47 coverage roles use 46 vectors including two tool states, one
1536×1152 plate, the saved DressUp client and dynamic strands. The bundle
validates as one unit. Missing plate, invalid paths, changed registrations
or incomplete coverage select the old atlas and painters for **all** surfaces.
The berry plate already includes wallpaper, skirting, floor, window and
sunbeam. Pin its skirting to the live floor, then use live mirror, shelf,
bottle, pendant and chair positions. Stretch the shallow shelf, bottle sets
and base to their prescribed boxes. Only the padded arms of the front
chair trace can overlap the cape. The skin bridge sits behind the live
face, under the cream collar; neither the shared face nor her look changes.

Ribbon panels follow the actual simulated guides and cut pieces. The base
keeps the exact saved RGB; the shadow alone maps known dye colors to the
Sunlit swatches, with per-strand palette cycling on rainbow. Wet darkens
the ribbon and adds sky drops. Glints require high gloss. Live cape, clips,
glitter and tray selections retain their original state colors. Dynamic
foam and water effects stay code-driven, with sky and cream replacing the
old candy glazes. Tools retain their 100-box tips, finger lift, 1.3 scale,
orientation rules and working translucency. A small live grab cue joins
shorter grips and lifted clips to the touch, without distorting the art
or moving the contact point. The two moving scissor halves
are mirrored about the pivot, clipping the neighboring ring remnant; never
stack the full scissor trace over them.

Unused references: the 16 client/feature pairs, static hair masses, locks
and texture, alternate wallpaper, duplicate room plate, backdrop cutouts,
FX and filler sprites. The separate floor/wainscot and full scissors are
validated for coverage but not painted twice. No staged art was redrawn.
