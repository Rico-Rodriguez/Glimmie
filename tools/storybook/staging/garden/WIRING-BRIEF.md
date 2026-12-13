# Garden flat wiring brief — astra/garden-flat

Staged Dec 12, 2026 by the Muse coordinator for Dot/GPT-6.3 Astra High
(primary executor). **Queue: Garden is AFTER Fairies** (`astra/fairies-flat`
staging `5aab3de` on `origin/main` `07bc608`; PetVet flat already merged).
Do not start, push, or open anything until the coordinator signals Garden's
turn and confirms the branch base — Fairies wiring may land first and move
shared helpers. This folder is staging only: nothing here is in the app
build. `project.yml` builds `App/Sources`, `App/Resources/Games`,
`App/Resources/Sounds`, `App/Resources/Fonts`,
`App/Resources/Assets.xcassets`, and `Tests` — so
`tools/storybook/staging/garden/` cannot affect the app until you wire it.

Repo state at staging: `origin/main` `07bc608b0583a7e7f4373a60a0d15f2f26f680cc`
verified read-only via SSH mothership-wsl Dec 12. Garden sources
(`GardenModel/GardenPlants/GardenScene/GardenFinds/GardenFarmstand/
GardenGame/GardenSim`, `Tests/GardenTests.swift`) inventoried in
`inventory.md` next to this brief — re-verify geometry/enums against your
branch base before pinning; if a value below disagrees with the code, the
code wins and the converter must fail loudly, not silently pick one.

## Branch rules (non-negotiable)

- Work only on `astra/garden-flat`, and only after the coordinator signal.
  Never commit to `main`, never merge, never tag, never release, never
  open/merge a PR unless the coordinator tells you to. The coordinator
  reviews, verifies tests independently, merges, and releases.
- Executor model: GPT-6.3 Astra High (Dot / Work surface). Do not settle
  for a lower model/thread; if 6.3 High is unavailable, stop and report.
- PR-ready commits: small, titled, each leaving the tree buildable.
  Suggested split: (1) converter + bundled manifest/plate, (2) runtime +
  call-site wiring, (3) tests + README. Do not squash the staging commit
  away; the coordinator may ask you to drop
  `tools/storybook/staging/garden/` in a final commit once the bundled
  manifest exists — only on coordinator say-so.
- Do not touch other games, chrome, or shared systems except the minimal
  shared helpers Garden needs. The one sanctioned cross-game surface is
  treasure decor (crystal/rainbow/unicorn/lotus, shared `TreasureArt` in
  `App/Sources/Shared/Treasures.swift` + `TreasureArtExtras.swift`): swap
  only the Garden draw call (`GardenDecorPainter`), never change
  `TreasureArt` art/sizes for the shop or other games (Aquarium also uses
  crystal/unicorn sizes). If a shared helper must change, say why in the
  commit message and keep DressUp/Tidy/Bakery/PetVet/Fairies behavior
  identical.
- Design source of truth: `docs/art/glimmie-storybook-design.md` (Garden
  chapter: Eucalyptus Sage `#8CB88E`, wash `#DDF0DE`; story navy `#2E4057`,
  zero black ink, two-plane shading). Pipeline contract:
  `tools/storybook/README.md`. Shipped patterns to mirror:
  `tools/storybook/bakery_flat.py` + `App/Sources/Games/Bakery/BakeryFlat.swift`
  (tintRole, plates, fallback, sheet), `tools/storybook/petvet_flat.py` +
  PetVet runtime (most recent; staging-source converter), `tidy_flat.py` +
  `TidyFlat.swift` (plates + front-layer clip splits — soil/bed front),
  `dressup_flat.py` + `DressUpFlat.swift` (normalization, SVG helpers).

## Goal

Replace Garden's drawn candy-vector art with the staged Sunlit Storybook
flat art on every surface, changing only what things are drawn with:

- 8 plants, 6 hybrids, 12 decor (incl. 4 treasures), 7 visitors, 4 tools,
  5 farmstand vessels (bouquet/jamJar/basket/wrapPaper/ribbon + tint sets),
  growth stages, critters (butterfly/ladybug/bee/worm), backdrop plate,
  drawer tile icon, dock/tray/station/season icons, hybrid almanac icons,
  wish-bubble crops, basket/vase/picnic/farmstand stock crops, 15 finds
  stickers (tint/reuse), expression-free FX/wish code shapes.
- Gameplay, ids, geometry, anchors, hit areas, save file, sounds, coins,
  sticker unlocks, and treasure hooks byte-identical in behavior.
- Wholesale fallback to the current art if the flat manifest or plate is
  missing/invalid (Bakery/Tidy/DressUp/PetVet pattern).

Non-goals: no new plants/hybrids/decor/visitors/tools/orders, no gameplay
or balance changes, no chrome/SF-symbol work, no regenerating art. If an
asset is defective beyond the known list below, report it to the
coordinator instead of redrawing it.

## What is staged here

`manifest.json` is the production manifest verbatim (51 sliced assets,
per-asset anchor/size/design_size/fills/parts/paint_order/QA, plus
`coverage`, `finds[]` tint/reuse table, `farmstand_tint_sets`, `backdrop`
block). `LOG.md` is the production log, `inventory.md` the repo-exact
inventory, `slice-trace-report.json` the slice/trace provenance. Asset
folders hold transparent PNG + traced SVG pairs unless noted:

| Folder | Count | Contents |
|---|---|---|
| `plants/` | 11 pairs | plant_sunflower/tulip/daisy/lavender/carrot/tomato/strawberry/pumpkin (`PlantKind` order) + growth_sprout/seedling/bud (shared growth stages) |
| `hybrids/` | 6 pairs | hybrid_starlightRose/cottonSunflower/moonberryTulip/rainbowLavender/crystalPumpkin/sparkleBerryVine (`HybridKind` order) |
| `decor/` | 12 pairs | decor_pinwheel/lantern/mushroom/flamingo/birdbath/birdhouse/bunny/flag/crystal/rainbow/unicorn/lotus (`DecorKind` order; faceless statues incl. flamingo/unicorn/bunny) |
| `visitors/` | 11 pairs | visitor_bunny/frog/snail/hedgehog/bluebird/owl/hummingbird (`GVisitorKind` order) + critter_butterfly/ladybug/bee/worm (extras) |
| `tools-farmstand/` | 9 pairs | tool_shovel/can/seedPacket/decorTray + farmstand_bouquet/jamJar/basket/wrapPaper/ribbon |
| `backdrop/` | 2 PNG + 2 pairs + JSON | plate-garden-backyard (2048×1536), plate-garden-sage-kit (1536×1152 reuse), scene_fence, scene_soilBed, backdrop-composition.json |
| `code/` | 7 pairs | fx_heart/leaf/moon/raindrop/sparkle/sun, wish_flower (authored shapes) |
| `sheets/` | 15 PNG | plants/hybrids/decor/tools/visitors on cream + eucalyptus, sheet-pages-cream, raw-1/2, zoom-qa, proof-garden-scene — visual reference and acceptance comparison |

Queue accounting (58/58): 8 plants + 6 hybrids + 12 decor + 7 visitors +
9 tools/farmstand + 1 backdrop + 15 finds (tint/reuse, no sprites).
Extras beyond queue: growth ×3, scene ×2, critters ×4, code ×7, sage-kit
plate. Sliced total 51 pairs + 7 code pairs = 58 SVGs, all parse.
Tint-only surfaces with no sprite, by design: finds rare-plant tints ×8,
wrapPaper ×5 / ribbon ×5 / jamLid ×5 / seedPackets ×8 (manifest
`farmstand_tint_sets`), `GardenSeason` ×4 × `Weather` ×4 (code overlays),
special-variant bloom colors, packet/seed colors.

Not staged (coordinator retains, ask if truly needed): raw generation
pages/prompts (19 units), production scripts, rejected cells (none).
Everything needed to wire is in this folder plus the repo.

SVG notes: plant/hybrid/decor/visitor/critter/tool/farmstand/scene SVGs
are vtracer output (grouped parts by fill in paint order, relative path
commands, width/height = PNG size, no viewBox). Code SVGs are authored
shapes. Reuse the existing converter helpers (`dressup_flat.load_svg`,
`parse_path`, `ellipse_subs`, `transform_subs`, `emit_path`, `make_parts`;
`bakery_flat.load_svg`/`sample_cover`) — the bundled manifest must contain
only M/C/Z path data `StorybookPathParser` can parse, with stroke
width/opacity preserved. Preserve paint order exactly; never sort or
regroup parts (finds/farmstand tinting depends on fill-grouped parts).
PNGs are for cover-color sampling and sheet rendering, not for shipping
(except the backdrop plate). Manifest anchors are bottom-center rest
anchors (plants/hybrids: plot base; visitors: feet/perch) — pin repo
geometry from the code (below), not from the manifest anchor field alone.
Manifest `design_size` matches repo heights/sizes where present; it is
null for growth/critters/tools/farmstand/scene and decor
crystal/rainbow/unicorn — pin those from repo geometry/call sites.

## Target architecture (mirror Bakery/PetVet)

1. Converter `tools/storybook/garden_flat.py` with `build` / `validate` /
   `sheet` subcommands like `petvet_flat.py`:
   `build --garden tools/storybook/staging/garden --out-manifest App/Resources/Games/Storybook/storybook-garden.json --out-plate-dir App/Resources/Games/Storybook`.
   Garden has no repo JSON (geometry lives in Swift: `GGeo`, `PlantKind`/
   `HybridKind` heights, `DecorKind.size`, `GVisitorKind.stickerHeight`),
   so the converter pins the Swift values below in a table and the Swift
   runtime asserts them in validation; there is no `--repo-*-json` input.
   It reads the staged SVGs/PNGs + `manifest.json` and emits one bundled
   manifest (schema `glimmie.storybook-garden.v1`) plus
   `garden-backyard.png` plate next to it.
2. Runtime `App/Sources/Games/Garden/GardenFlat.swift`: decodable
   manifest, `validationErrors()` mirroring the converter, paths parsed
   once at load, plate image cached, `isAvailable`, draw entry points
   returning `Bool` (false = caller paints old art). Load via
   `GameFiles.url("storybook-garden", "json", game: "Storybook")`.
3. Wire call sites (below) behind the flat check with old-art fallback.
   Expected shape: `GardenPlants.draw/drawHybrid/drawCrop/drawHybridIcon`,
   `GardenVisitorPainter.draw/drawSeatedCustomer/drawPicnicCritter`,
   `GardenDecorPainter.draw`, `GardenPainter` backdrop/tool/farmstand/
   critter entry points try flat first; sim/geometry/hit-testing untouched.
4. Tests `Tests/GardenFlatTests.swift` (below) + a Garden section in
   `tools/storybook/README.md` with the exact commands.
5. `sheet` renders: every plant/hybrid at sprout/seedling/bud/growing/
   ripe/giant/special, every decor (lantern lit/unlit, pinwheel/flag
   poses), every visitor + critter (facing both ways, seated customer,
   picnic, wish bubble), tools dock/carried, farmstand bouquet/jam/basket
   in every wrap/ribbon/lid tint, finds ×15, tile, bed scene + farmstand
   scene composites — eyeball against `sheets/` (incl.
   proof-garden-scene) before declaring done.

Manifest item shape: follow Bakery (`category`, `coverage`, `art`,
`artRect`, `repo`, `fit`, `anchor`, `parts[]` with
`d/fill/stroke/strokeWidth/opacity/bbox/tintRole?/clip?`) plus whatever
Garden needs pinned: plant/hybrid dest rects by height, growth-stage
mapping, decor repo sizes, visitor stickerHeights, finds base+tint table,
farmstand tint sets, GGeo points, plate. Pin repo values in the manifest
and assert them in Swift validation, like Bakery pins palette/meta.

## The growth/state problem (read first; this is the hard part)

Each plant/hybrid single is a ripe whole-plant stack. The old
`GardenPlants.draw` composes stem/leaves/head from live state:

- **Growth**: `plant.growth` 0…1, `stemHeight`, sprout phase, bud/open,
  droop (thirst: scaleY 0.90/scaleX 1.04, bend +0.24 sag, leafSag 0.34),
  bend clamp ±0.95, pop scale, pull lift −42·pull (carrot pull-up), roots
  while pulling, giant factor, special variant (`variant >= 100`,
  `Plant.specialVariant`) recoloring bloom/fruit. Solve by stages, not by
  stretching one sprite: growth_sprout → growth_seedling → growth_bud
  (shared, bottom-center, scaled by growth) → ripe single scaled
  0.3–0.95 growing → ripe at design height → giant scaled by repo giant
  factor (manifest `growth_states` per asset). Pin stage thresholds in
  the converter from old `draw`/sprout code; prove no size pop at stage
  boundaries on the sheet (all 14 species × stages). Bend/droop/pop/pull
  transforms at call sites remain (rotate/scale about plot base); do not
  fake stem bend by shearing the sprite if it reads broken — report with
  sheet. Carrot: ripe single includes root; pull must reveal root/roots
  (`drawRoots`) without double root — clip or offset per old carrotTop/
  carrotRoot split, prove mid-pull on sheet. Pumpkin/strawberry/tomato
  are ground/vine crops: bottom-center anchor, no stem lift.
- **Special/finds tint**: special variant and finds rare plants recolor
  bloom/fruit parts only, stem/leaves untinted. Converter marks
  bloom/fruit parts `tintRole` per species (dominant non-green fills;
  fail build if a species has no tintable part — never guess silently).
  Finds tints (manifest): pinkSunflower `#D4829C`, blueTulip `#74B3E0`,
  glowDaisy `#8EC7BA`, pinkLavender `#D4829C`, purpleCarrot `#8E9ED6`,
  goldTomato `#F4CF65`, whiteStrawberry `#FDF8EE`, giantPumpkin `#F2A45A`
  (+ giant scale). In-bed special color comes from repo
  `PlantKind.specialColor`/`bloom(variant)` state — draw saved/state
  colors exactly; finds sticker uses manifest tint. White strawberry on
  cream sticker background needs its shade plane to carry the read —
  prove on sheet.
- **Harvest/crops**: `drawCrop`, bouquet stems, basket/vase/picnic/
  farmstand stock, wish-bubble crop (scale 0.62, pumpkin 0.56), almanac
  hybrid icons (`drawHybridIcon` head-only scales 0.64–0.85) all reuse
  the ripe single contain-fit into the old crop/icon boxes, centered;
  hybrid icon may crop to head region via pinned clip rect per hybrid —
  prove almanac + wish bubble on sheet. Harvest mechanics
  (pullUp/snipStem/shakeVine/waterPuff), yield counts, pollen orb/anchor
  (`sim.head/pollenAnchor`) unchanged — flat head must land where old
  head landed at ripe height or pollination visuals drift; pin dest
  rects by design height, not PNG canvas.
- **Visitors/critters**: singles bake face/cheeks; facing flip
  (`facing < 0` scaleX −1), walk/hop/fly bob, poke react, flower crown
  (`drawFlowerCrown`, crownColors state), wish bubble, picnic critter,
  seated farmstand customer (scale hummingbird 1.55, snail/frog 1.45,
  else 1.25) remain call-site transforms/overlays. No expression swaps
  needed (no mood system); do not redraw eyes/cheeks over baked face.
  Critters: butterfly flap/perch, bee flight + pollen orb, ladybug,
  worm peek/wiggle are sim-driven transforms over the single; wing flap
  on butterfly/bee is lost on baked wings — bob/tilt remain, do not fake
  flap by scaling whole critter. Buried surprises (worm/ladybug/
  mysteryBulb/coins) keep old pop presentation with flat worm/ladybug.
- **Decor state**: pinwheel spin, lantern lit/night flicker glow,
  birdbath water, birdhouse peek, flag wind wave, lotus/crystal night
  glow are live state over a static single. Default: flat single +
  code glow/water/peek overlays in storybook palette; pinwheel/flag
  rotation applies to whole single only if pivot pinned at hub/hoist —
  else keep code motion element over flat base, decide on sheet, list in
  README. Held decor (drag, tilt, squash scale 1∓) and shadow
  (width 0.9·size.width) unchanged.
- **Farmstand state**: draft items (≤3), wrap/ribbon/lid selection,
  dew spritz, jam press progress/plunger, celebration stars/coins are
  state. Flat bouquet/jamJar/basket/wrapPaper/ribbon are vessels:
  tint wrap/ribbon/lid parts by selected style (repo hexes in
  `GardenFarmstand.swift` are state colors — draw exactly, see tint
  rules), live harvest items draw over/inside at pinned slots
  (bouquet/basket slot offsets below), jam fill color from draft
  (`jamColor`), press/plunger/bell/sparkles stay code. Order bubble
  badge icons (`drawOrderKindBadgeIcon`) use flat vessel art contain-fit.

Normalization: contain-fit each single by repo design height/size into a
pinned dest rect, bottom-center anchored (plants/hybrids/decor/visitors),
centered for icons/crops. Sprite sources are large for plants/visitors
(single pages, up to ~762×929) and ~145–321px for page-sliced
hybrids/decor/tools; SVG is primary. Call-site scales stay as-is
everywhere; only the art inside painters changes.

## Repo geometry (pin these; do not re-derive from art)

- Stage 1024×834 (`GameChromeLayout`). `GGeo`: bed x 52…820, soilY 524,
  bedBottom 606, plotX [116,244,372,500,628,756], fenceTopY 408, yardY
  496, yard x 64…956, sun (192,154), treehouse (874,396), bench
  (842,572,164×18), fireflyJar (862,570), vase (916,570),
  flowerCrownSpot (974,566), lawnY 614, basket (132,756), picnic
  (854,696) 158×74, returnBadge (932,740), trayY 636, dockY
  `GameChromeLayout.dockY`, dock homes x 371/465/559/653 at dockY
  (shovel/can/seeds/decor).
- Plant heights: sunflower 232, tulip 138, daisy 116, lavender 132,
  carrot 90, tomato 186, strawberry 72, pumpkin 88. Reach: sunflower 48,
  tomato 54, pumpkin 64 (others default in code — pin from code).
  Hybrid heights: starlightRose 152, cottonSunflower 236, moonberryTulip
  148, rainbowLavender 146, crystalPumpkin 96, sparkleBerryVine 174.
  Manifest design widths: plants 96/88/88/88/88/108/88/128, hybrids
  96/112/96/96/136/112 (same order) — dest rect = design w×h unless code
  reach/box disagrees, then code wins.
- Decor sizes: pinwheel 70×150, lantern 50×150, mushroom 76×70, flamingo
  70×140, birdbath 104×96, birdhouse 64×170, bunny 60×76, flag 70×140,
  crystal 84×76, rainbow 150×86, unicorn 110×140, lotus 88×112.
  Treasure prices 8/12/15/10 (crystal/rainbow/unicorn/lotus) unchanged.
- Visitors: stickerHeight bunny 78, frog 40, snail 34, hedgehog 60,
  bluebird 42, owl 64, hummingbird 50; flies bluebird/owl/hummingbird;
  behind bunny/hedgehog/owl; wish bunny→carrot, hedgehog→pumpkin,
  hummingbird→anyFlower, frog/snail→raindrop, bluebird→birdhouse decor,
  owl→moon. Seated customer scale 1.55/1.45/1.25 (above). Finds stickers
  centered in old sticker box (pin from `GardenFind.stickers`).
- Farmstand: counterTopY 486, counter (78,486,868×146), customerSeat
  (236,468), orderBubble (242,246), craftCenter (548,438), craftDropZone
  (408,230,280×266), spritzHome (734,392), plungerTopY 292 travel 92,
  serveBell (854,428) r52, bouquet slots (−44,−74)/(0,−92)/(44,−74),
  basket slots (−60,−16)/(0,−26)/(60,−16), wrap swatches x 344+48i y562,
  ribbon x 612+48i y562, lid x 436+56i y562 (i 0…4).
- Tile icon: 300×300 space, mound quad control (150,194), sunflower
  (108,256) scale 0.82 bend −0.06, can (224,176) rot −0.22 scale 0.78,
  sparkles (244,66) r18 lemon / (56,74) r12 white. Flat tile = plate-free
  composite: flat sunflower + flat can + code mound/sparkles in storybook
  palette (or `fx_sparkle`), same geometry.
- Backdrop plate: plate-garden-backyard 2048×1536 (4:3), horizon ~55%,
  scale-to-fill full-bleed behind 1024×834 stage (crop, do not letterbox).
  Sage-kit plate is an alternate/reuse — bundle only the backyard plate
  unless sheet proves kit plate better; list choice in README. Seasons/
  weather/night have no plates: plate + code tint/atmosphere overlays
  (season palettes, sun/moon, rain/wind/night, rainbow, fireflies) —
  prove spring/summer/autumn/winter × sun/rain/wind/night readability;
  if plate fights a season (e.g. winter snow, night), keep code backdrop
  for that state in storybook palette and list it — half-broken is not
  acceptable, code fallback per-state is.

## Paint order (preserve exactly)

Bed station, back to front (`GardenPainter.drawBackdrop` + `drawWorld`):
backdrop (plate or code sky→hills→fence→lawns→atmosphere; treehouse/
bench/vase/jar code scene props in storybook palette — no flat treehouse
staged) → decor not held → visitors behind/non-flying → benchAndVase →
bedBackRim → soil (flat scene_soilBed may dress bed front only if it
aligns to bed x 52…820/soilY 524/bedBottom 606 without hiding soil
state: wet/dry, mounds, weeds, surprises, roots — soil state stays code;
scene_fence may dress fence line at fenceTopY 408 only if it tiles/
aligns without fighting gate/treehouse, else unused, list in README) →
worm → plants (growth stage art + pollen/hints) → visitors front/
non-flying → cedarBedFrame → frontGrass → picnic blanket + critters +
snacks → particles back → flyers → bugs → visitors flying → surprise
pops → decor held → basket (+contents) → particles front → night glow
(lantern/lotus/crystal/fireflies) → hints → drag overlays → carried tool
(flat tool art at toolP/tilt/load; seeds tool shows packet tinted by
selected kind, decor tool shows selected decor art).

Farmstand station (`drawFarmstand`): backdrop → counter/studio code
scene in storybook palette → seated customer (flat visitor) → order
bubble (flat badge + requirement crops) → craft vessel (flat bouquet/
jam/basket + live items + tint) → swatch rows (flat wrap/ribbon/lid
chips tinted) → spritz/plunger/serve bell (code + flat accents) →
celebration/particles. Station switch (`GardenStation` bed/farmstand)
and station/season button icons flat where art exists, else code in
palette.

Icons/trays: dock icons, seed tray (packet per kind, tint set), decor
tray (decor art), farmstand stock tiles (crop art), hybrid almanac
(parent plant icons + hybrid head icons), season icons (code/`fx_sun`/
`fx_raindrop`/`fx_leaf`/`fx_moon` where geometry matches) — all flat art
in old icon boxes, centered. Finds stickers as pinned above.

## Tint and state rules

- Plant/hybrid/decor/visitor/critter/tool singles keep traced colors.
  Do not recolor by old candy hexes (`PlantKind.packet`, hybrid
  primaryColor candy, decor gradients); singles already carry storybook
  colors. `tintRole` only for: special/finds bloom-fruit parts, seed
  packet per kind, wrapPaper/ribbon/jamLid parts, brush-like accents if
  any. Everything else informational.
- State colors stay exactly as saved/selected: wrap/ribbon/lid repo
  hexes, jam fill, special bloom, crownColors, season/weather overlays,
  night glow. Only vessel/art changes. Recolor code FX (particles,
  pollen, sparkles, rain, hearts) only where a hex is near-black or
  candy `#FF8FB8`-family, and note it; do not redesign FX. `fx_*`/
  `wish_flower` code shapes may replace Garden-local FX/wish shapes
  where geometry matches (wish bubble: plant/decor/raindrop/moon/flower).
- State that must survive flat art: growth/droop/bend/pop/pull/roots,
  giant/special, weeds, soil wet/dry/mounds, buried surprises,
  pollination carry/orb, harvest mechanics, basket/vase/picnic contents,
  visitor arrival/wish/poke/crown, critter picnic, treehouse stage,
  firefly jar, season/weather/night, decor held/lit/spin/water/peek,
  farmstand order/draft/press/celebration, hints/drag overlays.
- Reduce Motion / pause: animation is sim-driven; do not add new idle
  animation. Bob/blink-equivalent timings unchanged (butterfly/bee wing
  flap visual loss on baked wings is the one accepted motion change).

## Fallback requirement

- If `storybook-garden.json` is missing/invalid, the plate is missing,
  or validation fails: every Garden surface (bed, farmstand, tile, dock/
  trays, almanac, finds) falls back wholesale to current art. No
  half-flat states: e.g. flat plants with candy visitors, or flat bed
  with candy farmstand, is a bug.
- Per-item fallback only inside a valid manifest is not acceptable for
  coverage items; validation must guarantee all coverage ids exist, so a
  missing item means the whole system is unavailable. Extras (scene_fence/
  soilBed if declared unused, sage-kit plate, surplus code shapes) may be
  unused, like Bakery extras — list them in the README.
- Test seam like Bakery: `init?(validating:)` so tests can prove invalid
  manifests are rejected.

## Save-key / gameplay preservation (do not change)

- Save: `GameStorage` game id `garden`, file `garden.json`, `GardenSave`
  CodingKeys exactly: plots, soil, wet, weeds, decor, basket, weather,
  bouquet, discoveredHybrids, treehouseStage, picnicFeedCount, season,
  caughtFireflies, harvestInventory, farmstandServedCount, activeOrder,
  savedDraft, crownColors, sharedProduce. Legacy migration + broken-plot
  self-heal must keep working.
- Ids: `PlantKind`, `HybridKind`, `DecorKind`, `GVisitorKind`,
  `GardenFind`, `GardenSeason`, `Weather`, `GardenStation`,
  `WrapPaperStyle`, `BouquetRibbonColor`, `JamLidColor`,
  `FarmstandOrderKind`, `HarvestMechanic` raw values, game id `garden`,
  treasure ids `garden/crystal`, `garden/rainbow`, `garden/unicorn`,
  `garden/lotus`, sound names (18 `GardenSFX`).
- Rules: growth durations/yields/mechanics (`SpeciesCatalog`), special
  chance/variant, pollination/hybrid crosses + parents, visitor wishes/
  speeds, farmstand matching/scoring/order generation, treehouse/picnic
  progression, coins/stars, sounds.
- If you must touch `GardenModel.swift` / `GardenSim.swift` /
  `GardenFarmstand.swift` at all, justify it; expected diff there is zero.

## Known defects and gaps (accepted; do not block on, do not silently "fix" by redraw)

- **Owl facial discs**: visitor_owl navy eyes sit on cream facial discs
  (species marking, reads sclera-adjacent vs navy-oval + single catch-dot
  rule). Accepted as species marking; do not cover/redraw eyes. Prove
  owl at stickerHeight 64 + seated/flying scale on sheet; if it reads as
  sclera/anime at game size, report to coordinator with sheet — regen/
  eye-swap is a coordinator decision, not executor redraw.
- **Critter eye rings**: critter_bee/butterfly/ladybug eyes have cream
  rings (sclera-like) — regen/eye-swap candidate at wiring per manifest;
  critter_worm shows the same cream eye rings on sheet-visitors-cream
  (Dec 12 visual check; manifest omitted worm).
  Same rule: wire as-is, prove at game size (bugs layer, picnic, surprise
  pop), report with sheet if rings read as sclera; do not paint over.
  All 7 visitors are otherwise clean (navy oval + catch-dot).
- Tomato has 5 fruits, strawberry extra orange berries (yield count is
  sim state, art fruit count is decorative — do not tie harvest count to
  drawn fruit); hybrid_cottonSunflower reads pink daisy (tall 236 height
  + cotton petals carry it; almanac label-free icon must still read
  distinct from daisy — prove side by side); tool_decorTray items tiny
  (dock/tray icon only, decor tray itself uses decor art); carrot/
  lavender/strawberry traces 43–50 paths (foliage detail, perf: paths
  parsed once, no per-frame parse).
- Hummingbird wing slight soft edge; decor flamingo/unicorn/bunny are
  faceless statues (correct — do not add faces/eyes); seed packet
  faceless (correct). No faces on plants/decor/tools/farmstand.
- No flat treehouse/bench/vase/basket/picnic-blanket/counter art staged:
  those stay code in storybook palette. No season/weather/night plates.
  scene_fence/scene_soilBed alignment unproven (decide-on-sheet rule
  above). Growth stages are shared/generic (not per-species) — accepted.
- Near-black fraction 0.0 on all 51 sliced assets per manifest; no text/
  gradients/watercolor/gloss in staged art.

## Tests to add (`Tests/GardenFlatTests.swift`, mirror Bakery/PetVetFlatTests)

- Manifest loads + validates; schema id; coverage sets exactly: 8 plants
  (`PlantKind.allCases` order), 6 hybrids, 12 decor, 7 visitors, 4 tools,
  5 farmstand vessels, 3 growth, 4 critters, 15 finds (base+tint table,
  `GardenFind.allCases`), wrap/ribbon/lid tint sets ×5, code shapes ×7;
  plate exactly {backyard} and image resolves.
- Geometry pinned: stage [1024,834], GGeo bed/soil/plotX/fence/basket/
  picnic/returnBadge, farmstand counter/seat/bubble/craft/bell/slots/
  swatches, plant/hybrid heights, decor sizes (incl. treasure sizes),
  visitor stickerHeights, tile sunflower/can geometry.
- Every part: non-empty, path parses (`StorybookPathParser`), no
  near-black fill/stroke (`Color.isNearBlack(storybookHex:)`),
  anchor/fit/clip values sane; tintRole parts present for every
  special/finds species and wrap/ribbon/lid/packet.
- Fallback: invalid manifest (bad schema, missing coverage id, missing
  plate) rejected by `init?(validating:)`; `GardenFlat.isAvailable`
  true with bundled assets.
- Save/gameplay untouched: existing `GardenTests` all pass unmodified
  (do not edit them to make flat pass; if one must change, flag it).
- Render smoke (ImageRenderer, like Bakery): bed scene (all plots ripe +
  growing + giant + special, decor, visitors, critters), farmstand
  (bouquet/jam/basket drafts, seated customer), every plant/hybrid ×
  growth stage, every decor, every visitor/critter, tile, every find —
  non-nil images. Assert `GardenFlat.isAvailable` first so smoke cannot
  silently pass on fallback art.

## Acceptance criteria

1. Converter build/validate/sheet run clean from a fresh checkout of the
   branch; bundled manifest + plate committed; README section added
   (including unused-extras list and fence/soilBed/plate/season/
   pinwheel-flag motion decisions).
2. All Garden surfaces draw flat art: bed (backdrop, plants, decor,
   visitors, critters, tools), farmstand (customer, vessels, swatches,
   stock), dock/trays, almanac, drawer tile, sticker-book finds. No old
   candy-vector plant/decor/visitor/tool/vessel/find visible when flat
   is available (code scene props/soil state/FX in storybook palette
   excepted as specified).
3. Growth stages, giant/special tint, carrot pull, visitor facing/crown/
   wish, decor state overlays, farmstand tint+items read correctly on
   the sheet: no stage pop, no double root/face, head/pollen anchor
   alignment, owl discs + critter eye rings assessed at game size.
4. Geometry unchanged: plotX/soil, decor sizes/hit areas, visitor
   stickerHeights, farmstand slots/swatches/bell, tile geometry land
   where they did before.
5. Fallback proven by tests; old saves decode; `GardenTests` green
   unmodified; full test suite green (coordinator re-runs independently
   — report your exact test command and count).
6. No near-black, no candy-pink/lilac residue in new art paths (saved/
   selected state colors excepted); palette matches
   `docs/art/glimmie-storybook-design.md` (Eucalyptus Sage chapter).
7. Diff scoped to Garden + converter + bundled assets + tests + README.
   Staging folder untouched unless coordinator asks to drop it.

## Coordinator verification (what will be run on your branch)

Independent full test suite + converter validate/sheet re-run, sheet vs
`sheets/` visual comparison (growth stages, bed/farmstand composites,
owl/critter eyes at game size), fallback spot check, save-compat check,
diff-scope audit, then merge + release by the coordinator only. Report
back: commits, files changed, test command + count, sheet location, any
asset defect you found beyond the known list, and anything you could not
access or had to assume.

## Quality bar (Rico verdict Dec 12 12:07 HST — non-negotiable)

Shipped surfaces were judged cheap: clothes floating, wings behind the
head, weird hands, Bakery cheap. A separate refinement lane owns fixing
shipped games; THIS lane must not ship the same defects:

- **Anchor/fit quality bar**: every sprite sits ON its anchor with no
  floating, sinking, or offset — plants rooted in soil, decor resting
  on the bed, visitors' feet/perch contact, farmstand vessels in
  hands/on counter, wish bubbles attached to the wisher. Any
  character-adjacent element (visitor, customer, critter, worn/held
  item) must read as attached to the body, never floating beside or
  behind it; layer order (behind/in-front of head/body) must be
  deliberate and proven on the sheet.
- **Toddler 4/5 cute**: target user is 4-5 years old. Big readable
  shapes, cute faces where faces belong, no uncanny/cheap reads at
  game size. If it reads cheap, cluttered, or off-model at actual
  game size, it is not done — report with sheet instead of shipping.
- **Sample sheets before merge**: for any character-adjacent change,
  the visual proof sheet (game-size composites, not just isolated
  sprites on cream) is a merge gate — coordinator reviews sheets
  before merge; do not call the lane done without them.
