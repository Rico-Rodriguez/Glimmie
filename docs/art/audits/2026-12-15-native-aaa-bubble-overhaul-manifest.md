# Bubble Garden AAA Complete Overhaul — Manifest

- **Branch:** `astra/native-aaa-bubble-overhaul` (branched from `origin/main` `14a20f2c4ddfa7ce160594688986addd6921f57d`; never touched `main`, never merged, never released)
- **Model Governance:** Orchestrator (Neon Medium planner + Hydrogen High executor; never Carbon)
- **Scope:** Bubble Garden ONLY (`App/Sources/Games/BubbleGarden/*`, `App/Resources/Games/BubbleGarden/*`, `Tests/BubbleGarden*Tests.swift`, `tools/bubble_garden/*`, `docs/art/proof/native-aaa-bubble-overhaul/*`, and this manifest). Zero touches to WaterPaint, Drawing, Coloring pages, Web, FeltBoard, WindowFog, PuffyStickers, Unpacking, Shared, or `project.yml`.
- **Verification Honesty:** Host-rendered `HOST RENDER` proofs and pure-Python asset/contract/scope verification ran locally on Linux; macOS Xcode release build (`ipa`) and iPad Simulator unit tests (`tests`) ran via GitHub Actions `build-ipa.yml` with `run_tests=true`.

## 1. Cohesive Flat Bluey Storybook Art & Grounded Props
- **`scene-twilight.png` (`2048×1536` RGB):** Replaced flat geometric SVG twilight scene with dense Bluey picture-book dusk pergola illustration featuring glowing pastel paper lanterns, lush layered trees & hydrangeas, stepping-stone meadow path, fireflies, starry crescent-moon sky, and bottom-right lily pond matching `BubbleGardenLayout.isOverPond`. Zero near-black pixels (`RGB < 32`).
- **`soap-bottle.png` (`512×512` RGBA):** Turquoise-and-cream striped soap jar seated solidly on a round honey-wood garden coaster saucer with brimming frothy suds at the yellow mouth, clean border alpha matting, zero halo, grounded with cast meadow shadow in bottom-left grass.
- **`bubble-wand.png` (`512×512` RGBA) & `wand-icon.png` (`256×256` RGBA):** Chunky coral-handle wand with golden star collar and turquoise/buttercup hoop (`hoop_cx=0.5005, hoop_cy=0.3002, hoop_inner_r=0.1727`) with verified 100% transparent interior (`alpha == 0`) so live animated rainbow soap meniscus renders inside the hollow ring.

## 2. Real Soap-Bubble Physics Simulation (`BubbleGardenMotion.swift`, `BubbleGardenRoom.swift`)
- **Sticky Wand Dipping:** Dragging wand into `bottleMouth` or tapping the bottle recharges `wand.film = 1.0`, pulses frothy suds, and forms a stretching viscous soap tether (`stickyTether`) until snapping past `tetherSnapDistance` with shimmering release droplets.
- **Blow / Grow + Teardrop Neck + Quadrupole Wobble:** Moving the dipped wand smoothly inflates a trailing teardrop bubble (`BubbleGrowing`, `BubbleContour.points`) with quadrupole (`cos 2θ`) + hexapole (`cos 3θ`) surface oscillation; flicking or reaching `maxRadius` pinches off into buoyant free flight with damped harmonic wobble (`omega ∝ 1/sqrt(radius)`).
- **Air Currents & Breeze Gusts:** Scene-tuned 2-octave curl currents (`BubbleWindField`: warm meadow cross-breeze, cool pond mist eddy, gentle twilight lantern thermals) plus swipe breeze gusts (`BubbleAirGust`) and ambient pollen wisps.
- **Coalescence Merge & Swipe-Through Split:** Overlapping bubbles merge with area conservation (`r = hypot(r1, r2)`), momentum conservation, collision-axis slosh, golden merge flash, and secondary inner iridescence ring; fast swipes cleave larger bubbles into two bouncing wobbling twins with `splitCooldown` & `mergeCooldown` preventing instant re-merge.
- **Pop Spray, 3-Ring Pond Ripple & Grounded Meadow Creations:** Tap pops emit 16–22 gravity-arcing radial mist droplets + 6 retracting soap-film snap arcs + 3-ring pond water ripple & splash crown when over water (`isOverPond`). Ground creations (`daisy`, `tulip`, `sunflower`, `ladybug`, `bunny`) are clamped strictly onto meadow grass outside the soap bottle and outside pond/lagoon water (`seatedRevealCenter`, sorted back-to-front with cast ground shadows and grass collars), while `butterfly` flutters naturally in upper garden air.
- **4/5-Year-Old Friendly Separated Chrome & Protected Creations:** 59pt solid cream top rail (`Home`, `Garden Picker`, `Undo`, `New Patch / Restore Saved Garden`), zero fading chrome, zero text overlays, and full `BubbleGardenStore` corruption protection preserved.

## 3. Procedural Soap-and-Water Foley & Haptics (`BubbleGardenSound.swift`, `BubbleGardenFeedback.swift`)
- 11 distinct 24 kHz procedural PCM cues: `.dip`, `.dipRelease`, `.blow`, `.move`, `.breeze`, `.merge`, `.split`, `.popSmall`, `.pop`, `.popBig`, `.pondPop` paired with `.soft`, `.light`, and `.rigid` haptics through `BubbleGardenFeedback` and `Sound`.

## 4. Host-Rendered Visual Proofs (`docs/art/proof/native-aaa-bubble-overhaul/`)
- `bubble-garden-sequence-host-render.jpg` (`HOST RENDER`) — 4-frame physics sequence (Sticky Dip & Blow/Grow/Wobble -> Drift & Merge -> Swipe Split -> Pop Droplet Spray + 3-Ring Pond Ripple + Seated Blooms) + 1:1 macro crops.
- `bubble-garden-3scenes-host-render.jpg` (`HOST RENDER`) — All 3 gardens across iPad (`1024×768 pt`) and iPhone SE (`667×375 pt`) viewports.
