# UNPACKING DENSIFY Overhaul — Source & Asset Manifest

- **Branch:** `astra/native-aaa-overhaul-unpacking-dense` (off `main` `50ac45b`; never merged to `main`)
- **Scope:** Native Unpacking (`App/Sources/Games/Tidy/`, `App/Resources/Games/Tidy/`, synced 6 legacy plates in `App/Resources/Games/Storybook/`, `Tests/`, `tools/unpacking/`, `docs/art/`). **Zero Coloring, Drawing, Home, or Web changes.**
- **Status / Honesty Note:** Host-rendered proofs & Python/Pillow verification only — Xcode / iOS Simulator build, live device touch latency, audio/haptics, and AAA acceptance are **unverified on this Linux VM** and remain gated by Rico's device verdict.

## What Changed

1. **10 Dense 2× Retina (`2048×1668` RGB) Flat Bluey Picture-Book Room Plates (`tools/unpacking/dense_rooms.py`):**
   - Replaced sterile box-furniture plates with warm, richly detailed flat picture-book interiors rendered via headless Chromium SVG → 2× PNG (`2048×1668`, 0 near-black pixels, warm cocoa ink `#6E4E39`/`#8D6B53`).
   - Added layered patterned wallpapers, crown molding, beadboard wainscoting, woodgrain floor planks, fringed braided oval and striped runner rugs, ruffled curtains with tiebacks, quilted throws, tufted cushions, hanging kitchen utensils, clawfoot bubble bathtub & shower curtain, pegboard garden tools & stacked terracotta pots, attic timber rafters, trailing vines, and warm sunbeams.
   - Preserved 1:1 alignment to every `SurfaceZone` `rect`, `restY`, and `floorY = 748` across all 10 rooms, and synced the 6 legacy rooms (`bedroom`, `koreanKitchen`, `livingRoom`, `artNook`, `fairyPlayroom`, `starlightBalcony`) to `App/Resources/Games/Storybook/tidy-room-*.png`.

2. **177 Crisp 4×–5× Retina RGBA Item Cutouts (`tools/unpacking/dense_items.py` → `App/Resources/Games/Tidy/unpacking-items/`):**
   - Hand-authored flat Bluey picture-book SVG illustrations for **all 52 `UnpackingItemKind`s** (all 34 Unpacking treasures + all 18 classic Tidy props) plus every exact `(kind, color)` variant used across the 10 rooms (`52` base + `125` colorway sprites = `177` RGBA PNGs at 4×–5× logical resolution, 0 near-black pixels).
   - Wired `UnpackingItemSpriteCache` in `App/Sources/Games/Tidy/UnpackingItems.swift` to load `Games/Tidy/unpacking-items/<kind>-c<color>.png` (fallback `<kind>.png`, fallback `TidyFlat` / `drawLegacy`) while preserving live `drawLitGlow`, `drawInteractSparkle`, and interactive tilt motion.

3. **Densified Room Rosters + Protected Creations (`App/Sources/Games/Tidy/UnpackingRooms.swift`):**
   - Appended 4–6 curated room-authentic items per room, expanding total unpackable seated props from **110 → 166** (**14–18 props per room**):
     - `bedroom`: 18 • `cozyWardrobe`: 16 • `bathroom`: 14 • `koreanKitchen`: 18 • `livingRoom`: 18
     - `artNook`: 18 • `fairyPlayroom`: 18 • `starlightBalcony`: 16 • `gardenShed`: 14 • `readingLoft`: 16
   - Preserved **110/110** existing item IDs, all room IDs, all container IDs, and all `SurfaceZone` rects so existing saved rooms restore cleanly with protected creations intact.
   - Updated room item-count bounds in `Tests/TidyTests.swift`, `Tests/TidyFlatTests.swift`, and `Tests/UnpackingOverhaulTests.swift`.

## Dense Host Rendered Proofs (`docs/art/proof/native-aaa-overhaul-unpacking-dense/`)

- `checkpoint1-dense-rooms-sample.jpg` — 4 packed hero rooms (`bedroom`, `cozyWardrobe`, `koreanKitchen`, `readingLoft`) seated with 16–18 crisp 4× sprites each, plus 1:1 native-resolution crispness crops (zero upscaling/pixelation).
- `all-10-dense-rooms-packed.jpg` — All 10 dense rooms packed with all 166 seated props.
- `all-52-crisp-items-sheet.jpg` — Full gallery of all 52 crisp 4×–5× Retina flat Bluey picture-book item cutouts.
