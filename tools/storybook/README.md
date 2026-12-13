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

## Garden flat art

Run from the repository root with Python 3.10+ and the storybook
dependencies (including Pillow). No new art generation or tracing is needed.

```sh
python -B tools/storybook/garden_flat.py build --garden tools/storybook/staging/garden --out-manifest App/Resources/Games/Storybook/storybook-garden.json --out-plate-dir App/Resources/Games/Storybook
python -B tools/storybook/garden_flat.py validate App/Resources/Games/Storybook/storybook-garden.json
python -B tools/storybook/garden_flat.py sheet App/Resources/Games/Storybook/storybook-garden.json --out-dir build/garden-sheets
python -B tools/storybook/test_storybook_pipeline.py
```

The app loads 56 ordered vector stacks (624 parts), the 15 sticker
recipes and one 2048×1536 backyard plate together. The converter pins the
Swift sizes and state tables. `GardenFlat` checks coverage, paint, geometry,
path bounds, plate decoding and size before publishing its single cache.
Any failure keeps all Garden surfaces on their original painters. The
flower wish's lower petals reach source y=102 on its nominal 100-unit
canvas; fit the actual bounds instead of cropping them.

- **Growth:** shared sprout, seedling and bud meet at heights 16, 25
  and 36. At 50% the whole plant starts at 36 and eases into its ripe
  size by 95%. For flowers, register the head at the simulation height
  by stretching only the lower stem. The carrot trace ends at the
  shoulder: the existing tapered root is painted once, behind the soil
  or with the lifting top, and included in harvested icons and finds.
  Live special colors and selected farmstand colors remain game state.
- **Composition:** use the full-bleed backyard, not the alternate sage
  kit. A cloud in plate space covers the printed sun; the live sun and
  moon use the original anchor. Seasonal washes and the oak canopy,
  clouds, gusts, rain, night and firefly state are layered over the same
  plate. The staged fence is an isolated section and the soil single
  cannot follow moving soil columns. Neither is bundled: continuous
  fence posts, the live cutaway bed, treehouse, bench, vase, picnic
  cloth and farmstand counter remain code-drawn. The props use timber,
  cocoa, sky, sage and rose in the flat chapter. The charged-bloom
  aura uses berry instead of candy pink; saved colors and FX timing stay live.
- **Attachment:** clip the rotor and waving flag apart from their
  stationary poles, and anchor rotation at the hub and wave at the
  hoist. Visitors keep their baked faces and a species-specific crown
  registration. Bee and butterfly bodies still travel and tilt but their
  traced wings do not flap independently. Keep the owl facial discs
  and critter eye rings as supplied. The basket and wrapped bouquet
  use the vessel layers, not their decorative example harvest, so a
  draft shows only its actual contents. The staged heart and sparkle
  are available in the bundle but the animated effects keep their
  original geometry.

Compare the 11 sheets in `build/garden-sheets/` with
`tools/storybook/staging/garden/sheets/`. The converter renders the
bundled paths in placement studies, not screenshots. Check
`growth-boundaries` for transitions, `pollen-anchors` for head contact,
`decor-pull` for carrot and pole motion, and `seasons` for all 16
season/weather pairs. The iPad simulator's `GardenFlatTests` exercises
the actual SwiftUI painters; its `garden-proof-*` XCTest attachments
include all four seasonal grids, the three live drafts, growth,
visitor/crown/wish, decor/tool and sticker/tile composites.
## Aquarium flat reef

From the repo root, Python 3.10+ with Pillow and `resvg-py` (sheet only):

    python3 tools/storybook/aquarium_flat.py build
    python3 tools/storybook/aquarium_flat.py validate
    python3 tools/storybook/aquarium_flat.py sheet --out-dir build/aquarium-sheets
    python3 tools/storybook/test_storybook_pipeline.py

The only source is `tools/storybook/staging/aquarium/`. The converter preserves
SVG paint order, emitting 69 path stacks, 17 find bindings and three named PNGs
beside `App/Resources/Games/Storybook/storybook-aquarium.json`. It checks the
live Swift enums and geometry. Betta (100×22), guppy (62×13) and axolotl
(96×30) use Swift body heights, not the staged 50/30/34. The same bounds apply
to their rare counterparts. Model sizes include koiBridge 168×84 and
rainbowCoral's saved raw value remains coral2. No shared TreasureArt changes.

`AquariumFlat` accepts the complete chapter or none of it: malformed geometry,
coverage, paint, paths or a missing/wrong-sized plate retains the legacy
painters. A contain fit uses the ink bounds, not transparent margins. Resting
decor and hidden finds use a bottom-center anchor on the simulated sand.
Clams and the seahorse clue compensate for their existing elevated tap centers
in paint space only. Reef day/night plates cross-fade with the original light
switch; a narrow sand lip follows AGeo.sand and night glow remains procedural.

Fish faces use per-trace eye/mouth part indices, splitting independent compound
subpaths only when needed. Sleep skips both eye ink and its highlights before
placing eye_closed. Gulp skips traced mouths before mouth_o; missing tiny
resting smiles use mouth_smile. There is no skin-color patch over a tinted
body. Variants 1/2 change marked fill roles; rares use their own traces.
The hoop and net are fitted to the center of the opening, not the handle.
Complementary hard cuts at local y=0 and +14 respectively put the swimmer or
caught fish between back and front passes. The shaker cap stays at the food
origin. Submarine and drawer are code-drawn; there is no approved art for
either. The tray uses tools/egg; the three egg palettes use code/egg_* with
clipped species hints, wobble and tap cracks. Unused extras: mint plate,
reference PNG sprites and comparison sheets, code eye_open and cheeks
(the traces keep the resting faces). No raw production art is needed.

Persisted game **aquarium**, file **aquarium.json**. Keys:
`fish, decor, moss, night, pump, eggs`; decoder also accepts legacy `algae`.
Fish: `kind, variant, growthStage, growthBites, grewUp`. Decor:
`kind, x, flip`. Eggs: `x, taps, palette, species`. Retired objects still
self-heal in AquaSave. No model, simulation or reef behavior changes.

Inspect `tank-day.png` and `tank-night.png` at 1024×834, plus `inventory.png`,
`fish.png`, `rare.png`, `fish-expressions.png` and `rare-expressions.png`.
These are converter studies, not simulator captures. AquariumFlatTests also
attaches actual SwiftUI images for day, night, sand contact and the
tray/tile/finds to the iPad XCTest result bundle.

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
## Bubble Spa flat art

From the root with Python 3.10+ and Pillow 9.1+:

```sh
python -B tools/storybook/spa_flat.py build --spa tools/storybook/staging/spa --out-manifest App/Resources/Games/Storybook/storybook-spa.json --out-plate-dir App/Resources/Games/Storybook
python -B tools/storybook/spa_flat.py validate App/Resources/Games/Storybook/storybook-spa.json --plate-dir App/Resources/Games/Storybook
python -B tools/storybook/spa_flat.py sheet App/Resources/Games/Storybook/storybook-spa.json --plate-dir App/Resources/Games/Storybook --out-dir build/spa-sheets
python -B tools/storybook/test_storybook_pipeline.py
```

The Spa bundle has 53 vector entries (323 parts) and one sky plate.
The converter checks SpaSim geometry and enum order before converting the
authored paths and traces. SpaFlat validates the whole set, parses paths
once and checks the plate dimensions before any game, drawer, tray, wish
or sticker painter can opt in. Keep the legacy paintings for fallback.
The swimsuit flat lay and bomb-base are inventory extras, not worn or
spawned. The sample's baked girl, nose, cheeks, dress and towel are not
shipped as another doll. Six expression swaps contribute eyes and mouths,
raised brows for surprise, and sneeze spray. Her saved DressUp head, skin,
hair, beauty passes and bob stay live, including the reflection. A blink
replaces the eyes, never stacks another pair. Masks intersect the actual
face and only the covered cells, with eye and mouth cutouts. The wrap
uses the garment portion of cozyWrap. The sheep towel and foam retain
their selected tints.

The sky plate is mirrored to clear the arched mirror and cropped at the
floor seam. Separate faucet pieces register the turn and spout; the
staged combined pose had the handle below the spout. The apron has an
open-topped viewing window so its lip cannot cut through floating toys.
Water clips to the live 148-column surface, with individual dye columns
and submerged wash. The old sim still drives bubble lifetimes, steam,
drain, stream, foam, motion and bomb shrink. Code FX use sky, paper,
buttercup and rose in place of candy pastels. The saved colors are not
remapped. Held tools map two measured source contacts to the lifted tip
and actual finger. The soap pump follows the moving nozzle, the mask
uses the brush without the jar, and the shower uses live spray rather
than the two static drops hanging from its handle.

Compare the nine registration studies under `build/spa-sheets` to
`tools/storybook/staging/spa/sheets`. These are not screenshots: they
use a fixed DressUp bob, simplified mask coverage, fog, foam and pool
levels. The simulator's `SpaFlatTests` attach the actual components at
game size (including all six moods, partial/full masks, held tools,
mirrored faces, trays and sticker book art) to the test result. Review
those captures before approving face and grip changes. The staged toy
SVGs lost the PNG catch-dots, the duck eyes have different trace inks,
and small shower holes and wand bubbles were simplified. No replacement
art was drawn. Cream-on-cream contrast should be judged on sky wash.

<<<<<<< HEAD
## Coloring flat stickers and tools

From the repository root with Python 3.10+ and Pillow 9.1+:

```sh
python -B tools/storybook/coloring_flat.py build --coloring tools/storybook/staging/coloring --out-manifest App/Resources/Games/Storybook/storybook-coloring.json --out-plate-dir App/Resources/Games/Storybook
python -B tools/storybook/coloring_flat.py validate App/Resources/Games/Storybook/storybook-coloring.json --plate-dir App/Resources/Games/Storybook
python -B tools/storybook/coloring_flat.py sheet App/Resources/Games/Storybook/storybook-coloring.json --plate-dir App/Resources/Games/Storybook --out-dir build/coloring-sheets
python -B tools/storybook/test_storybook_pipeline.py
```

The bundle is 26 stickers, 10 tools, three explicit stamp tools, three
impressions, one twinkle (43 entries, 322 paths) and the Buttercup plate.
The unstaged filler palette is unused. The converter checks Swift enum
order and dimensions before conversion. The app caches every centered
path and the 1536x1152 plate together or falls back to the existing
illustrations and painters together. Studio alone gets the plate under
the opaque sketchbook surround; it never enters the paper or exports.
The drawer/book emblem keeps its independent palette but uses the flat
brush. The six ColoringFind drawings are independent illustrations,
not sticker or tool calls. No pages, saved coordinates, gallery code,
treasure checks or PaintColors change.

The 100-unit sticker box reserves room for an 11-unit outer keyline
and 8-unit white die cut under the same paths in Canvas and CGContext.
The original tray padding, scale/rotation and page clipping stay live.
The traces lost catchlights and both butterfly eyes. The converter
samples those features from the paired source PNGs, unifies eye ink
(including a sage facet on the kitten), and seals the unicorn's keyed-out
white face with its own silhouette. The SVGs still simplify some details
such as glitter speckles and animal blush. No staged art is regenerated.
Selected paint drives only registered tool paths (paint and shade);
very light paint gets a thin keyline. Rainbow, eraser, sticker sheet and
stickers stay fixed. Cycle uses the generic stamper; the stamp selector
and rubber masks share centered paths. The brush still controls spacing,
rotation, tooth and pigment. Twinkle timing and ownership stay in code.

Compare `build/coloring-sheets/{faces-tray,studio,tools-stamps,placed-min,
placed-base,placed-rotated,placed-max}.png` with the staged references.
These are path studies at design scale, not screenshots: placement uses
a 640-point paper width, the studio is a composition study, and selected
outlines are illustrative. The iPad suite's ColoringFlatTests also attach
the production studio, tray, flattened picture, tools and stamp impressions.
Rico's review of the animal samples is required before merging.
=======
## PotionLab flat art

From the repo root (Python 3 + Pillow and the shared Storybook converter dependencies):

```sh
python -B tools/storybook/potionlab_flat.py build --potionlab tools/storybook/staging/potionlab --out-manifest App/Resources/Games/Storybook/storybook-potionlab.json --out-plate-dir App/Resources/Games/Storybook
python -B tools/storybook/potionlab_flat.py validate App/Resources/Games/Storybook/storybook-potionlab.json
python -B tools/storybook/potionlab_flat.py sheet App/Resources/Games/Storybook/storybook-potionlab.json --out-dir build/potionlab-sheets
```

The 61 ordered part stacks use category-qualified keys: `creatures/dragon`
and `finds/dragon` are distinct, as are bottle and code hearts/drops.
The converter checks the source pins; Swift independently compares them
with PotionGeometry and enum order. Both 2048×1668 room plates and all
paths must load together, or every surface uses its pre-flat painter.
The baked arches, sunbeam, fairy-light strings and timber share the
same worktop line. Only the light pulse and aura are code overlays.

- Feet are the live pose origin. The four original SVGs have separate
  eye, catch-dot and mouth subpaths; remove these, including only the
  mouth subpath of the kitty's shared paw layer, before placing the
  staged expression glyphs in source coordinates. Keep the authored
  cheek planes. No shared character rigs or atlases were changed.
- The glass hole clips the live wave surface and original fluid grid,
  extending up the translucent throat to the opening. The swirl, splash,
  posture, heat, flame, drain, rare flash and owned tool decorations
  remain state-driven. Lifted/air art shares the dock art at the original
  simulation positions. No new hand or drag offset.
- Replace each bottle's fixed stopper, interior and stripe with its
  traced silhouette clipped at the mouth, the original outline ink,
  live fill and a separate cork. Normalize only broad shoulders to fit
  five slots. The transformed outline supplies the world-horizontal
  fill plane, including while tipped. Stand posts stretch between the
  two fixed shelf contacts. Rainbow/wild use chapter bands; other live
  colors stay state-selected. Finds retain the staged sticker tints.
- Unused: surplus fillers, raw periwinkle kit, cutout PNGs and standalone
  cheeks (the traces already include blush). Paper replaces pure white
  in code highlights. Storybook glyphs replace candy-gradient effects.

Compare `build/potionlab-sheets/{expressions,cauldron,stand,tile-finds}.png`
and the eight `room-*.png` composites against staging/potionlab/sheets.
These are registration studies, not screenshots: fixed waves, simplified
paddle pose, controls, dock and grip. Run PotionLabFlatTests on the iPad
simulator for the real painters. The eight PNG attachments use the
`potionlab-proof-` prefix. Review all expressions in the room and held
ingredients before merge; face/head changes require Rico's visual approval.
## IceCream flat parlor

Run from the repository root with Python 3.10+ and Pillow 9.1+:

```sh
python -B tools/storybook/icecream_flat.py build --icecream tools/storybook/staging/icecream --out-manifest App/Resources/Games/Storybook/storybook-icecream.json --out-plate-dir App/Resources/Games/Storybook
python -B tools/storybook/icecream_flat.py validate App/Resources/Games/Storybook/storybook-icecream.json --plate-dir App/Resources/Games/Storybook
python -B tools/storybook/icecream_flat.py sheet App/Resources/Games/Storybook/storybook-icecream.json --plate-dir App/Resources/Games/Storybook --out-dir build/icecream-sheets
python -B tools/storybook/test_storybook_pipeline.py
```

The converter checks the Swift enums, geometry and state colors against
the staged inventory. It preserves source paint order, groups and ink bounds
in 67 vector entries (386 parts) and copies only the 1536×1152 composed
parlor plate. `IceCreamFlat` validates the entire schema, coverage, paint,
plate and registration before any painter opts in. A rejected kit uses the
old room, treats, tools, drawer and finds together. The studio paths are
parsed once, not per animation frame.

Only painters change. The cabinet replaces both baked tub rows and follows
the live levels and dipper marks. The soft machine splits its panel from
its base so the four levers and nozzle line up with the sim. A cropped
blender motor sits below the live jar and bins. The shaver keeps the hopper
above the blade and follows the actual snow fill, press and falling stream.
The staged jars, taps and bowls are not duplicate controls.

The two base contacts (rim and stand) take precedence over a sprite's
aspect ratio. The front wall occludes the scoop bottom and rope. Soft
serve uses the actual two-color rope, not the diagonal twist sprite, to
keep growth, spin and tier colors. Snow backs the traced pile with its
live profile; toppings, sauce, whip and sprinkles follow sim positions.
The opaque smoothie glass clips liquid layers and the straw to its bowl
and leaves the stem clear. Dipper bowl and milk spout are registered to
their working tips. Small loose pieces ride the dipper during a drag;
pouring tools put the traced topping on a dispenser with its outlet at
the sim tip. Scatter uses the chapter colors instead of the old candy
palette; selected flavor, fruit, sauce and blend colors stay live.

The shop still uses `BakeryCustomerSprite` for both renderers. The
staged customer copies, prebaked flavor examples, local expression/FX
shapes and raw awning/plate are reference extras, not a second face,
static treat or second awning. No shared customer art, hit areas, timing
or save fields change.

Compare `build/icecream-sheets` to the staged sheets: four `station_*`
registration studies, customers (open/happy), flavors-fruit, orders-docks,
toppings, held and tile-finds. They use fixed samples, not the game loop.
`IceCreamFlatTests` attaches game-size iPad simulator component images
to the test result, including four resting and four active stations,
two shared-customer grids, treat combinations and the tile/finds.
Review the game-size grip and window samples before merge. Judge pale
snow/cream on the parlor, not white. The shared Bakery traces have known
eye-dot and face-registration limitations; the reference studies are
not replacements for checking the actual shared renderer.

## Pizza flat art

Run from the repository root with Python 3.10+ and Pillow 9.1+:

```sh
python -B tools/storybook/pizza_flat.py build --pizza tools/storybook/staging/pizza --out-manifest App/Resources/Games/Storybook/storybook-pizza.json --out-plate-dir App/Resources/Games/Storybook
python -B tools/storybook/pizza_flat.py validate App/Resources/Games/Storybook/storybook-pizza.json --plate-dir App/Resources/Games/Storybook
python -B tools/storybook/pizza_flat.py sheet App/Resources/Games/Storybook/storybook-pizza.json --plate-dir App/Resources/Games/Storybook --out-dir build/pizza-sheets
python -B tools/storybook/test_storybook_pipeline.py
```

The 36 coverage entries share 40 bundled vector items (405 parts) and one
2048×1668 plate. `PizzaFlat` loads everything once. Invalid geometry, art,
registration, colors, paths, tint roles, IDs or missing plate reject the
whole bundle; all surfaces then use their legacy painters. The eight
customers use the existing live `BakeryArt.drawCustomer` path in either
mode, not duplicate staged sprites. The held topping is the selected
topping. The FX heart is called `heartFX` to avoid a crust ID collision.

The canopy mirrors just the right side of the wall. Crop the landscape
inside its left pane for the live opening, so the pizzeria shows only
one window. Repeat the traced timber to the right of the board. Isolate
the board's 440-point inner crop around (390,411) and center its 246-point
radius on (430,408). Register the oven semicircle with 402/346 scale at
(512,430), extend the straight jambs, then clip the fire, logs, moving
pizza and halo to the live arch. The simulated slide does not hit a
baked-in bottom sill. Gold oven and star cutter honor existing ownership.

Disc and rim follow the live 96 radii, not a static pizza image. All
384 source samples are checked against the Swift profiles at load.
The sauce and melted cheese bitmaps keep their 96×96 input fields,
160×160 sampling and alpha. Shreds use buttercup and cream with sage
corn flecks. The only change in `PizzaSim.swift` is inside the existing
`ShredLayer.add` raster painter. The tool tips, scales and angles remain
live: stretch the ladle and cutter shafts below the working heads, not
the heads themselves. Bowls fit the 124×80 design ellipse. Flour, steam,
hearts, heat, shadows and guides use paper, sky, berry, apricot, cocoa
and buttercup instead of legacy gloss, black and candy ink.

The composition already includes the awning. Do not additionally ship
the raw wall, awning/window cutouts or copied customers. The flour sack,
sauce pool and cheese pile are inventory references only. The latter two
must not cover live grid state. The staged kitty crust includes a
face-cue group; omit it under the no-faces-on-food rule. The SVG traces
simplify the PNG wood grain, herb flecks and pepperoni speckles. No
source art was redrawn.

Compare `build/pizza-sheets/{counter,oven,crusts,tools,trays-tile-finds}.png`
with `tools/storybook/staging/pizza/sheets/`. These are registration
studies, not gameplay captures. The repeated topping positions, filled
sauce, cheese and action props are illustrative. For approval, inspect
the twelve `pizza-*` XCTest attachments from `PizzaFlatTests`: they use
the real two canvases and production controls at 1:1, including the eight
live customers in four moods, every crust, in-hand tools, treasure
variants, sliced pizza and both oven slide and baking. Coordinator/Rico
visual review is required before merge.
>>>>>>> origin/main
