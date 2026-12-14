# Bubble Garden + Felt Board Crisp-Asset Complete Rebuild — Manifest

- **Branch:** `astra/native-aaa-overhaul-bubble-felt-crisp` (off `main` `50ac45b`; never touched `main`, not merged)
- **Scope:** Native `BubbleGarden` + `FeltBoard` assets, Swift raster loaders/views, tools, and proofs only. **Zero Coloring, Drawing, Home, Unpacking, or Web changes.**
- **Status / Honesty Note:** Host-rendered proofs & Python/Pillow + source-contract verification only — Xcode / iOS Simulator compilation, device touch/audio/haptics, and AAA acceptance remain unverified on this Linux VM and await Rico's device verdict.

## 1. Bubble Garden Crisp-Asset Complete Rebuild
- **3 Dense 2× Retina (`2048×1536` RGB) Flat Bluey Picture-Book Gardens** (`tools/bubble_garden/build_assets.py` → `App/Resources/Games/BubbleGarden/scene-{meadow,pond,twilight}.png`):
  - Sunlit Cottage Meadow, Cedar Bridge Lotus Pond, and Firefly Lantern Twilight — each integrating a painted water-lily pond pool aligned to `BubbleGardenLayout.isOverPond` so pond pop ripples land on real painted water.
- **24 Crisp 4× Retina (`512×512` RGBA) Reveal Cutouts + Wand Icon**:
  - All 6 canonical kinds (`daisy`, `tulip`, `sunflower`, `butterfly`, `ladybug`, `bunny`) × **3 colorway variants (`v0`, `v1`, `v2`)** plus base fallbacks and `wand-icon.png` (`256×256` RGBA). Zero near-black pixels.
- **Swift Integration (`BubbleGardenRasterArt.swift`, `BubbleGardenRoom.swift`)**:
  - Loads 2× scenes (`aspectFill`), 4× variant reveals (`aspectFit`), and wand icon with automatic fallback to `BubbleGardenArt` / `BubbleGardenVignette`.
  - Cycles `variant` `0...2` on new discoveries while keeping `BubbleGardenStore` (`garden.json`, `version == 1`, protected creations, non-evicting refill/restore/undo) and `BubbleGardenLayout` 100% unchanged.
  - Upgraded `BubbleGlass` to an angular iridescent pearlescent soap bubble with dual specular highlights and bottom caustic bounce.

## 2. Felt Board Crisp Matte Wool-Felt Complete Rebuild (Distinct Fabric Press-Rub, Zero Peel Clone)
- **6 Dense 2× Retina (`2048×1536` RGB) Woven Wool-Felt Diorama Boards** (`tools/felt_board/build_assets.py` → `App/Resources/Games/FeltBoard/board-{princess,unicorn,mermaid,fairy,bakery,aquarium}.png`):
  - Heathered matte wool-fiber cross-weave texture + visible hand-sewn blanket/running embroidery stitches (strictly matte, zero glossy/plastic shine, zero near-black pixels).
- **24 Crisp 4× Retina (`512×512` RGBA) Hand-Stitched Appliqué Cutouts + Oatmeal Wool Tray (`tray-felt.png`)**:
  - All 24 canonical piece keys (`princess..coral`) crafted with matte wool-fiber texture, subtle 2mm felt-ply matte thickness shadow, and stitched thread details.
- **Distinct Press-Rub Mechanics Preserved (`FeltBoardRasterArt.swift`, `FeltBoardRoom.swift`)**:
  - Reusable wool-felt swatch stock in tray (**NO empty sticker-peel silhouettes**), press-to-place matte compression settle (`FeltBoardMotion.settle`), directional combed wool `napMark` masked cleanly inside the RGBA cutout silhouette, and low-pass wool foley (`FeltBoardSound`, `FeltBoardFeedback`, `FeltBoardStore` untouched).

## Dense Host Rendered Proofs (`docs/art/proof/native-aaa-bubble-felt-crisp/`)
- `bubble-garden-dense-showcase.jpg` — All 3 dense gardens with varied 4× reveals, live iridescent soap bubbles, and 1:1 native-resolution crispness crops.
- `felt-board-dense-showcase.jpg` — All 6 matte woven wool-felt boards with pressed cutouts, reusable swatch tray, combed wool-nap rub marks, and 1:1 weave & stitch crops.
- `felt-24-stitched-cutouts-sheet.jpg` — Complete gallery of all 24 stitched 4× wool-felt appliqué cutouts.
