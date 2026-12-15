# UNPACKING DENSIFY Overhaul — Source & Asset Manifest

- **Branch:** `astra/native-aaa-overhaul-unpacking-dense` (reconciled with `origin/main` `cb2df6e` via merge commit `60d19b9`; never merged to `main`)
- **Scope:** Native Unpacking (`App/Sources/Games/Tidy/`, `App/Resources/Games/Tidy/`, synced 6 legacy plates in `App/Resources/Games/Storybook/`, `Tests/`, `tools/unpacking/`, `docs/art/`). **Zero Coloring, Drawing, Home, or Web changes.**
- **Status / Honesty Note:** Host-rendered proofs & Python/Pillow verification only — `swiftc`/Xcode is unavailable on this Linux VM, so Swift compile & unit tests run via GitHub Actions CI (`build-ipa.yml`, `run_tests=true`), and live device touch latency, audio/haptics, and AAA acceptance remain gated by Rico's device verdict.

## What Changed

1. **10 Dense 2× Retina (`2048×1668` RGB) Flat Bluey Picture-Book Room Plates (`tools/unpacking/dense_rooms.py`):**
   - Replaced sterile box-furniture plates with warm, richly detailed flat picture-book interiors rendered via headless Chromium SVG → 2× PNG (`2048×1668`, 0 near-black pixels, warm cocoa ink `#6E4E39`/`#8D6B53`).
   - Added layered patterned wallpapers, crown molding, beadboard wainscoting, woodgrain floor planks, fringed braided oval and striped runner rugs, ruffled curtains with tiebacks, quilted throws, tufted cushions, hanging kitchen utensils, clawfoot bubble bathtub & shower curtain, pegboard garden tools & stacked terracotta pots, attic timber rafters, trailing vines, and warm sunbeams.
   - **Checkpoint 2 saturation & storytelling pass:** Deepened global wood/brass/leaf/wallpaper saturation across all 10 rooms (e.g., diamond wallpaper + ceramic tile frieze + coral cafe valance in Korean Kitchen; richer petal-pink walls & sky gradient in Bedroom; warm golden shiplap + sky gradient + white picket fence + sage pegboard + potted floor plant in Garden Shed; deeper twilight + village lights on Starlight Balcony; warm sunbeam shaft & wall sconce in Reading Loft).
   - Preserved 1:1 alignment to every `SurfaceZone` `rect`, `restY`, and `floorY = 748` across all 10 rooms, and synced the 6 legacy rooms (`bedroom`, `koreanKitchen`, `livingRoom`, `artNook`, `fairyPlayroom`, `starlightBalcony`) to `App/Resources/Games/Storybook/tidy-room-*.png`.

2. **177 Crisp 4×–5× Retina RGBA Item Cutouts (`tools/unpacking/dense_items.py` → `App/Resources/Games/Tidy/unpacking-items/`):**
   - Hand-authored flat Bluey picture-book SVG illustrations for **all 52 `UnpackingItemKind`s** (all 34 Unpacking treasures + all 18 classic Tidy props) plus every exact `(kind, color)` variant used across the 10 rooms (`52` base + `125` colorway sprites = `177` RGBA PNGs at 4×–5× logical resolution, 0 near-black pixels).
   - Wired `UnpackingItemSpriteCache` in `App/Sources/Games/Tidy/UnpackingItems.swift` with `.interpolation(.high)`, per-kind interactive motion (watering-can tilt, alarm shake, plush hop+sway, story-globe snow swirl, desk-lamp warm light cone, sagging glowing fairy-light bulbs).

3. **Interactive Cozy Wardrobe Doors, Peeking Containers, Foley & Full Haptics (`UnpackingRooms.swift`, `UnpackingWorld.swift`, `UnpackingView.swift`, `TidyGame.swift`):**
   - Added animated shaker-paneled honey-oak double doors (`UnpackingRoomArt.drawWardrobeDoors`) over the Cozy Wardrobe armoire (`wardrobeDoorRect = 112, 148, 482, 428`) that swing open on tap, on dragging/dropping a garment into the armoire, or via VoiceOver accessibility action (`unpacking.wardrobeDoors`), and fold cleanly outward onto the outer stiles. Closed doors hide & shield interior surfaces; tapping folded door edges closes them again.
   - Synthesized bundled `App/Resources/Games/Tidy/wardrobe_open.wav` (`TidySFX.wardrobeOpen`) via pure-stdlib `tools/unpacking/build_sounds.py`.
   - Added peeking next-treasure rendering inside open cardboard boxes, vintage suitcases, and woven baskets (`drawPeekingItem`), heart shipping stamps, basket ribbon knots, and expanded pip tags (up to 9 dots) in both live gameplay and room-picker thumbnails.
   - Wired tactile haptics across pickup, hover-surface transitions (throttled), container open/pop/collapse, wardrobe open/close, gentle bounce-back, placed-item tap interactions, brass hanger clink on wardrobe rail, and room-completion celebration (`TidySound.shared.success()`).

4. **Densified Room Rosters + Protected Creations (`UnpackingModel.swift`, `UnpackingRooms.swift`, `Tests/`):**
   - Expanded total unpackable seated props from **110 → 166** (**14–18 props per room**), preserving **110/110** legacy item IDs, all room/container IDs, and all `SurfaceZone` rects.
   - Persisted optional `wardrobeOpen: Bool?` in `SavedUnpackingRoom` (backward-compatible with older saves), strengthened `UnpackingStore.update` so earned room completions are never clobbered on rearrangement, and preserved hold-to-reset + cold `undoReset()`.
   - Added `Tests/UnpackingWardrobeDoorTests.swift` alongside updated `Tests/TidyTests.swift`, `Tests/TidyFlatTests.swift`, and `Tests/UnpackingOverhaulTests.swift`.

## Dense Host Rendered Proofs (`docs/art/proof/native-aaa-overhaul-unpacking-dense/`)

- `checkpoint2-before-after-rooms.jpg` — Side-by-side BEFORE (`037154e`) vs AFTER saturation & storytelling enrichment on 3 hero rooms (`koreanKitchen`, `bedroom`, `gardenShed`).
- `checkpoint2-wardrobe-and-containers-sample.jpg` — Cozy Wardrobe interactive shaker oak doors (closed arrival vs wide-open hanging clothes & peeking open suitcase/basket at `1024×834` stage).
- `checkpoint1-dense-rooms-sample.jpg` — 4 packed hero rooms (`bedroom`, `cozyWardrobe`, `koreanKitchen`, `readingLoft`) seated with 16–18 crisp 4× sprites each, plus 1:1 native-resolution crispness crops.
- `all-10-dense-rooms-packed.jpg` — All 10 dense rooms packed with all 166 seated props.
- `all-52-crisp-items-sheet.jpg` — Full gallery of all 52 crisp 4×–5× Retina flat Bluey picture-book item cutouts.
