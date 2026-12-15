# Bubble Garden + Felt Board Crisp-Asset Complete Rebuild — Manifest (Checkpoint 2)

- **Branch:** `astra/native-aaa-overhaul-bubble-felt-crisp` (built cleanly atop `5d41cd6` off `main` `50ac45b`; never touched `main`, not merged)
- **Scope:** Native `BubbleGarden` + `FeltBoard` assets, Swift raster loaders/views/audio/VFX, tools, and real-viewport host proofs only. **Zero Coloring, Drawing, Home, Unpacking, or Web changes.**
- **Status / Honesty Note:** Host-rendered real-viewport proofs & Python/Pillow + source-contract verification ran locally on Linux; macOS Xcode build + iPad Simulator XCTest verification is dispatched via GitHub Actions (`build-ipa.yml`, `run_tests=true`). Device touch/audio/haptics feel and AAA acceptance remain gated on Rico's device verdict.

## 1. Bubble Garden AAA Complete Overhaul (Bluey Picture-Book Density + Distinct Pop/Ripple)
- **3 Dense, Saturated 2× Retina (`2048×1536` RGB) Flat Bluey Picture-Book Gardens** (`tools/bubble_garden/build_aaa_assets.py` → `App/Resources/Games/BubbleGarden/scene-{meadow,pond,twilight}.png`):
  - **Sunlit Cottage Meadow**, **Cedar Bridge Lotus Pond**, and **Firefly Lantern Twilight** — full-viewport edge-to-edge saturated gouache art with rich botanical density, each integrating a painted bottom-right water-lily pond aligned to `BubbleGardenLayout.isOverPond` so pond pops ripple on real painted water. Zero near-black pixels (`RGB < 32`).
- **24 Crisp 4× Retina (`512×512` RGBA) Big Hero Reveal Cutouts + Iridescent Wand Icon (`256×256` RGBA)**:
  - All 6 canonical kinds (`daisy`, `tulip`, `sunflower`, `butterfly`, `ladybug`, `bunny`) × **3 joyful colorway variants (`v0`, `v1`, `v2`)** plus base fallbacks, clean flood-fill alpha matting & stray-fragment cleanup, zero near-black pixels.
- **Distinct Bubble Physics, VFX, Sound & Haptics (`BubbleGardenRoom.swift`, `BubbleGardenSound.swift`, `BubbleGardenFeedback.swift`)**:
  - **Dedicated Procedural Soap-Bubble & Pond-Ripple Audio (`BubbleGardenSound.swift` / `BubbleGardenAudio`)**: airy wand breath shimmer (`.blow`), buoyant liquid wobble (`.move`), elastic soap-film pop + crystal droplet ping (`.pop`), and distinct upward water-plop + concentric pond-bell harmonic (`.pondPop`). Distinct `.light` pop vs `.soft` blow/move haptics.
  - **Multi-Pop Concurrent Burst & 3-Ring Pond Ripple VFX (`popMarks`)**: up to 8 concurrent bursts with iridescent dual soap-film snap rings, 12 shimmering soap mist droplets with gravity arc, 4 sparkle stars, and over the pond: **3 staggered concentric expanding water-ripple rings + 6 arching water-crown splash droplets**.
  - **Big Heroes (`radius * 2.32` ≈ 125pt on iPad)** with elastic bloom-in scale animation (`freshReveals`) and buoyant living iridescent `BubbleGlass` (`BubbleGardenMotion.floatingOffset`).
  - `BubbleGardenStore` (`garden.json`, `version == 1`, protected creations, non-evicting refill/restore/undo), `BubbleGardenLayout`, and separated top control rail preserved 100%.

## 2. Felt Board AAA Complete Overhaul (Fundamentally Distinct Matte Wool-Felt Press-and-Smooth Craft)
- **6 Dense, Saturated 2× Retina (`2048×1536` RGB) Layered Matte Wool-Felt Diorama Boards** (`tools/felt_board/build_aaa_assets.py` → `App/Resources/Games/FeltBoard/board-{princess,unicorn,mermaid,fairy,bakery,aquarium}.png`):
  - Multi-scale heathered wool-fiber texture + soft 2mm matte cloth-ply depth shadows + hand-sewn blanket/running embroidery stitches filling every board edge-to-edge (quilted rose castle hall with draped curtains & potted rose topiaries; 6-band stitched rainbow meadow & pasture fence; 4-tier scalloped lagoon with branching coral reef & giant pearl clam grotto; ancient oak & polka-dot toadstool cottage glade; striped patisserie with scalloped awning, tied curtains, chalkboard menu & stocked pastry shelves; kelp forest & sunken treasure chest aquarium). Strictly matte, zero glossy shine, zero near-black pixels.
- **24 Big, Expressive 4× Retina (`512×512` RGBA) Hand-Stitched Wool-Felt Appliqué Cutouts + Oatmeal Wool Tray (`tray-felt.png`)**:
  - All 24 canonical piece keys (`princess..coral`) crafted with real heathered wool fibers, organic scissor-cut fuzzy wool edges, layered felt appliqué patches, contrasting running/blanket stitches, and matte 2mm cloth-ply shadows (zero glossy vinyl rim, zero puffy-sticker clone look).
- **Bigger Heroes + Deepened Press-and-Smooth Mechanics (`FeltBoardRoom.swift`, `FeltBoardSound.swift`, `FeltBoardFeedback.swift`)**:
  - **Big Cutouts**: `FeltBoardLayout.pieceSide` enlarged to **`min(148, max(58, size.height * 0.245))`** (148pt chunky wool heroes on iPad, +54% linear / 2.38× area vs `5d41cd6`) with spacious reusable oatmeal wool swatch tray (`trayWidth` up to 176pt; **ZERO empty sticker-peel silhouettes**).
  - **Distinct Press-and-Smooth Tactile VFX**: enhanced directional combed wool `napMark` (matte fingertip wool depression + 9 alternating stitched fiber rows masked strictly inside the RGBA cutout), **persistent smoothed-nap memory (`smoothedNaps`, 2.4s)**, and **soft matte wool press-down compression VFX (`woolPressPuff`: stitched dashed matte ring + 8 soft cream/oatmeal wool-lint motes)** — zero glossy sparkles or plastic snap.
  - Distinct low-pass wool brush (`.rub`) and muffled fabric press (`.press`) foley (`FeltBoardSound`) + cushioned `.soft` press haptic (`FeltBoardFeedback`) and `FeltBoardStore` (protected creations, `boards.json`, `version == 2`, undo) preserved 100%.

## Fresh Real-Viewport Host Sample Proofs (`docs/art/proof/native-aaa-bubble-felt-crisp/`)
- `bubble-garden-midpop-ripple-proof.jpg` — Dedicated Bubble Garden mid-pop & 3-ring pond-ripple VFX proof at iPad (`1024×768 pt`) and iPhone (`667×375 pt`) viewports + close-up crops.
- `felt-board-press-smooth-proof.jpg` — Dedicated Felt Board tactile press-and-smooth wool craft proof at iPad (`1024×768 pt`) and iPhone (`667×375 pt`) viewports showing big 148pt cutouts, active combed nap, matte wool press puff, reusable wool tray, and 1:1 macro wool weave/stitch crops.
- `bubble-garden-dense-showcase.jpg` — Full 3-garden showcase with big hero reveals, buoyant iridescent bubbles, pond ripples, and 1:1 native crispness crops.
- `felt-board-dense-showcase.jpg` — Full 6-board matte wool-felt showcase with big 148pt cutouts, reusable swatch tray, combed nap marks, and 1:1 weave & stitch crops.
- `felt-24-stitched-cutouts-sheet.jpg` — Complete gallery of all 24 hand-stitched matte wool-felt cutouts.
