# Native Glimmie Home & Room Picker Complete Overhaul

- **Branch:** `astra/native-aaa-home-picker-overhaul` (branched cleanly from `main` `5fe0d133`, Glimmie v1.0.579 with Felt Board overhaul included).
- **Governance:** Never merged to `main`, never released.
- **Scope:** Home & Picker ONLY (`App/Sources/Drawer/*`, `App/Resources/Games/Home/*`, `Tests/HomeVillage*.swift`, `Tests/DrawerLayoutTests.swift`, `tools/home_overhaul/*`, `docs/art/proof/native-aaa-home-picker-overhaul/*`, and this audit). Zero changes to Coloring, Drawing, Watercolor/WaterPaint, Web, or other rooms. `GameRegistry.drawerEntries` keeps exact 17 live rooms (`water-paint` remains removed).

## 1. Full-Viewport Illustrated Bluey Storybook Home (`HomeNeighborhood.swift`, `HomeVillage.swift`)
- Replaced the empty sky + 3 repetitive doors + floating arrows with **4 cohesive illustrated Australian storybook neighborhoods** partitioning all 17 live rooms 1:1:
  1. **Craft Meadow (`meadow` — Default Landing):** `puffy-stickers`, `felt-board`, `bubble-garden`, `window-fog`
  2. **Fairy Terrace (`terrace`):** `dressup`, `salon`, `fairies`, `coloring`, `tidy`
  3. **Treats Market (`market`):** `bakery`, `icecream`, `pizza`, `potionlab`
  4. **Critter Creek (`creek`):** `petvet`, `garden`, `aquarium`, `spa`
- **28 High-Res Crisp Flat Storybook PNGs (`App/Resources/Games/Home/`):**
  - 4 layered `2048×1536` RGB neighborhood backdrops (`bg-*.png`) rendered via Playwright + headless Chromium SVG2 + warm uncoated paper-grain (`tools/home_overhaul/`), sharing a unified horizontal promenade band (`y = 69.7%..90%`) and path-anchored filling (`backdropPathAnchorY = 0.74`).
  - 17 bespoke `512×640` RGBA cottages (`cottage-*.png`) with distinct rooflines, scalloped awnings, flowerboxes, oversized pictorial nonreader emblems, transparent cut-out backgrounds (zero halo), and bottom doorsteps anchored flush at `y = 634/640`.
  - 3 seated Australian storybook puppy mascot poses (`mascot-awake.png`, `mascot-blink.png`, `mascot-wave.png` at `512×512` RGBA, bottom paws anchored at `y = 502/512`).
  - 4 razor-sharp `256×256` RGBA neighborhood tab emblems (`tab-*.png`).
  - Zero near-black opaque pixels (`RGB < 32`) anywhere in the Home art catalog.

## 2. Separated Permanent Chrome & Big Pictorial All-Worlds Shelf (`DrawerView.swift`, `HomeRoomPicker.swift`)
- **Separated Top Rail (`HomeChromeBar`):** Permanent solid cream control bar (`74 pt` iPad, `58 pt` compact phone) cleanly separated above the full-viewport scene — zero fading chrome, zero mystery menus, zero floating navigation arrows over scenery. Houses Sound mute, Village/Shelf toggle, 4 pictorial neighborhood medallions (with unseen reward star pips), recent-room medallion, Treasure Shop (`CoinCounter` + gift badge), and Sticker Book.
- **Big Pictorial All-Worlds Picture Shelf (`HomeRoomPicker.swift`, `ShelfGridLayout`):** Tap the grid button to view all 17 cottages seated firmly on honey-oak wooden shelf planks (4 color-coded neighborhood rows `[4, 5, 4, 4]` on iPad with leading lane emblem bookmarks; 3 compact shelf rows `[6, 6, 5]` on compact landscape phones) with zero scrolling on either form factor.
- **Grounded Props & Protected Creations:** Every cottage doorstep, shelf card, and puppy mascot has grounded contact shadows/planks; nothing floats. Preserves `@AppStorage("drawer.recentInScopeChapter")`, `StickerBookView`, `TreasureShopView`, `DrawerFocus`, `DrawerLayout`, `DrawerBackground`, and adds safe `@AppStorage("home.selectedNeighborhood")` persistence plus 4 bundled Home WAV cues (`home_door.wav`, `home_lane.wav`, `home_mascot.wav`, `home_picker.wav`).

## 3. Verification Honesty & Visual Proofs (`HOST RENDER`)
> [!NOTE]
> All proof images in `docs/art/proof/native-aaa-home-picker-overhaul/` are explicitly labeled **HOST RENDER (Not an iOS screenshot)** rendered on Linux via `tools/home_overhaul/render_home_host.py` mirroring `HomeVillageLayout` + `ShelfGridLayout` formulas. Native iOS compilation and XCTest execution are verified on macOS via GitHub Actions `build-ipa.yml` (`run_tests=true`). Physical iPad/iPhone touch & audio/haptic playtesting remains recommended before merge.

- Early visible sample: [`home-early-sample-host-render.png`](../proof/native-aaa-home-picker-overhaul/home-early-sample-host-render.png)
- Overview (iPad + iPhone SE + Wave + Tabs): [`home-overview-host-render.png`](../proof/native-aaa-home-picker-overhaul/home-overview-host-render.png)
- All 4 storybook neighborhoods (17 cottages): [`home-4-lanes-host-render.png`](../proof/native-aaa-home-picker-overhaul/home-4-lanes-host-render.png)
- All-Worlds Picture Shelf Picker: [`home-picker-host-render.png`](../proof/native-aaa-home-picker-overhaul/home-picker-host-render.png)
- Before vs After comparison: [`home-before-after-host-render.png`](../proof/native-aaa-home-picker-overhaul/home-before-after-host-render.png)
