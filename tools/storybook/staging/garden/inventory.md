# Garden repo-exact inventory — origin/main 07bc608 (verified Dec 12, 2026, read-only via SSH mothership-wsl)

Repo: `Rico-Rodriguez/Glimmie`, `origin/main` = `07bc608b0583a7e7f4373a60a0d15f2f26f680cc`
(Merge PR #88, PetVet flat merged; Fairies staging is `origin/astra/fairies-flat`
`5aab3de`, one staging commit on this base). Garden queue is AFTER Fairies.
No `astra/garden-flat` branch exists yet; coordinator creates/signals it.
Re-verify every value below against the branch base when signaled; code wins.

## Source files (origin/main)

| File | Lines | Role |
|---|---|---|
| `App/Sources/Games/Garden/GardenModel.swift` | 940 | enums, SpeciesCatalog, DecorKind, Weather, GardenSave, GGeo |
| `App/Sources/Games/Garden/GardenPlants.swift` | 1354 | `GardenPlants.draw/drawHybrid/drawCrop/drawHybridIcon/drawRoots/drawWeed`, crop/bouquet icons |
| `App/Sources/Games/Garden/GardenScene.swift` | 2873 | `GardenPainter` (backdrop/world/farmstand), `GardenDecorPainter`, critters, tools |
| `App/Sources/Games/Garden/GardenFinds.swift` | 944 | `GardenFind` 15, `GVisitorKind` 7, `GardenVisitorPainter` |
| `App/Sources/Games/Garden/GardenFarmstand.swift` | 409 | wrap/ribbon/lid ×5, order kinds, matcher/scoring/generator |
| `App/Sources/Games/Garden/GardenGame.swift` | 1318 | tile icon (300×300), dock/trays, station/season icons, hybrid almanac |
| `App/Sources/Games/Garden/GardenSim.swift` | — | sim, save load/store (`garden` / `garden.json`), critters, picnic, treehouse |
| `Tests/GardenTests.swift` | — | 30+ gameplay tests; must pass unmodified |

Shipped flat patterns on origin/main: `tools/storybook/{bakery,tidy,dressup,petvet}_flat.py`,
bundled `App/Resources/Games/Storybook/storybook-{bakery,tidy,dressup,petvet}.json`
(+ plates), `Tests/{Bakery,Tidy,DressUp,PetVet}FlatTests.swift`. No garden converter,
runtime, bundled manifest, or `GardenFlatTests` exists yet. Design doc:
`docs/art/glimmie-storybook-design.md` — Garden chapter Eucalyptus Sage `#8CB88E`,
wash `#DDF0DE`, story navy `#2E4057`, zero black ink, two-plane shading.

## Enums / coverage mapping (58/58 queue)

- `PlantKind` 8 (order): sunflower tulip daisy lavender carrot tomato strawberry
  pumpkin. Heights 232/138/116/132/90/186/72/88. Staged `plants/plant_<kind>` ×8.
- `HybridKind` 6: starlightRose cottonSunflower moonberryTulip rainbowLavender
  crystalPumpkin sparkleBerryVine. Heights 152/236/148/146/96/174.
  Staged `hybrids/hybrid_<kind>` ×6.
- `DecorKind` 12: pinwheel lantern mushroom flamingo birdbath birdhouse bunny flag
  crystal rainbow unicorn lotus. Sizes 70×150, 50×150, 76×70, 70×140, 104×96,
  64×170, 60×76, 70×140, crystal 84×76 (`TreasureArt.crystalSize`), rainbow
  150×86, unicorn 110×140, lotus 88×112 (treasure icon 116×116). Last four are
  treasures `garden/crystal|rainbow|unicorn|lotus` (prices 8/12/15/10 in
  `App/Sources/Shared/Treasures.swift`). Staged `decor/decor_<kind>` ×12.
  Note: manifest `design_size` is null for crystal/rainbow/unicorn — pin repo
  sizes above; lotus design 88×112 matches repo.
- `GVisitorKind` 7: bunny frog snail hedgehog bluebird owl hummingbird.
  flies: bluebird/owl/hummingbird. behind: bunny/hedgehog/owl.
  stickerHeight 78/40/34/60/42/64/50. Staged `visitors/visitor_<kind>` ×7.
- `GardenTool`: shovel, can, seeds(PlantKind), decor(DecorKind) — dock slots
  shovel/can/seeds/decor. Staged `tools-farmstand/tool_shovel|tool_can|
  tool_seedPacket|tool_decorTray` (seeds/decor dock+tray icons; per-kind seed
  packet = tint set, decor tray items = decor art).
- Farmstand: `FarmstandOrderKind` bouquet/jamJar/farmBasket;
  `WrapPaperStyle` kraft blushGingham mintStripes starryLavender buttercupDots;
  `BouquetRibbonColor` berryPink butterYellow skyBlue lilac mint;
  `JamLidColor` strawberryGingham apricotGingham blueberryGingham
  lavenderGingham mintGingham. Staged `farmstand_bouquet|jamJar|basket|
  wrapPaper|ribbon` ×5; wrap/ribbon/lid/seed-packet per-kind = tint sets in
  manifest `farmstand_tint_sets` (no per-kind sprites, by design).
  Tools+farmstand queue = 9.
- Backdrop 1: `backdrop/plate-garden-backyard.png` 2048×1536 (+ sage-kit plate
  1536×1152 reuse, `backdrop-composition.json`). `GardenSeason` spring/summer/
  autumn/winter × `Weather` sun/rain/wind/night = code tint overlays, no plates.
- `GardenFind` 15: pinkSunflower blueTulip glowDaisy pinkLavender purpleCarrot
  goldTomato whiteStrawberry giantPumpkin + bunny frog snail hedgehog bluebird
  owl hummingbird. No finds sprites staged: 8 tint-only (manifest `finds[]`
  tints) + 7 visitor reuse. `finds/` source folder is empty by design.
- Extras (not queue): growth_sprout/seedling/bud, scene_fence, scene_soilBed,
  critter_butterfly/ladybug/bee/worm, code fx/wish ×7
  (fx_heart/leaf/moon/raindrop/sparkle/sun, wish_flower).
- Totals: 51 sliced PNG+SVG pairs (plants 8+growth 3, hybrids 6, decor 12,
  visitors 7+critters 4, tools 4+farmstand 5, scene 2) + 7 code pairs =
  58 SVGs, all parse; 2 backdrop plates; 15 sheets. Queue 8+6+12+7+9+1+15=58/58.

## Geometry pins (GGeo / call sites)

Stage 1024×834. Bed x 52…820, soilY 524, bedBottom 606, plotX
[116,244,372,500,628,756], fenceTopY 408, yardY 496, yard x 64…956,
sun (192,154), treehouse (874,396), bench (842,572,164×18), fireflyJar
(862,570), vase (916,570), flowerCrownSpot (974,566), lawnY 614,
basket (132,756), picnic (854,696) 158×74, returnBadge (932,740), trayY 636,
dockY = `GameChromeLayout.dockY`, dock homes x 371/465/559/653 at dockY.
Farmstand: counterTopY 486, counter (78,486,868×146), customerSeat (236,468),
orderBubble (242,246), craftCenter (548,438), craftDropZone (408,230,280×266),
spritzHome (734,392), plungerTopY 292 travel 92, serveBell (854,428) r52,
bouquet slots (−44,−74)/(0,−92)/(44,−74), basket slots (−60,−16)/(0,−26)/(60,−16),
wrap swatches x 344+48i y562, ribbon x 612+48i y562, lid x 436+56i y562.
Tile icon 300×300: mound, sunflower at (108,256) scale 0.82 bend −0.06,
can at (224,176) rot −0.22 scale 0.78, sparkles (244,66) r18 / (56,74) r12.
Seated farmstand customer scale: hummingbird 1.55, snail/frog 1.45, else 1.25.
Wish-bubble crop scale 0.62 (pumpkin 0.56, carrot rot 0.35).

## Paint order (GardenPainter.drawWorld, origin/main)

Backdrop (sky→hills→fence→backLawn→frontLawn→atmosphere, full-bleed) →
decor (not held) → visitors behind/non-flying → benchAndVase → bedBackRim →
soil → worm → plants → visitors front/non-flying → cedarBedFrame →
frontGrass → picnicBlanket (+critters) → particles back → flyers → bugs
(butterfly/ladybug/bee) → visitors flying → surprisePops → decor held →
basket → particles front → nightGlow → hints → dragOverlays → carried tool.
Farmstand station replaces world via `drawScene` switch on `sim.station`
(bed/farmstand). Preserve exactly; flat art swaps inside painters only.

## Save / ids (do not change)

Game id `garden` (`GardenSim.gameID`), file `garden.json` via
`GameStorage.load/save/saveAsync(GardenSave.self, game:file:)`.
`GardenSave` CodingKeys: plots, soil, wet, weeds, decor, basket, weather,
bouquet, discoveredHybrids, treehouseStage, picnicFeedCount, season,
caughtFireflies, harvestInventory, farmstandServedCount, activeOrder,
savedDraft, crownColors, sharedProduce. Legacy migration + broken-plot
self-heal must keep working. Treasure ids `garden/crystal|rainbow|unicorn|lotus`.
Sounds: 18 `GardenSFX` wav in `App/Resources/Games/Garden/` — untouched.
