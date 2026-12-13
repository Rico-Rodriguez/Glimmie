# IceCream flat wiring brief — astra/icecream-flat

Staged Dec 12, 2026 by the Muse coordinator for Dot/GPT-6.3 Astra High
(primary executor). **Queue: IceCream is AFTER Spa** (Spa merged in
v1.0.396; queue after IceCream: PotionLab, Pizza, Coloring
stickers/tools). Do not start, push, or open anything until the
coordinator signals IceCream's turn and confirms the branch base —
earlier wiring may land first and move shared helpers. This folder is
staging only: nothing here is in the app build. `project.yml` builds
`App/Sources`, `App/Resources/Games`, `App/Resources/Sounds`,
`App/Resources/Fonts`, `App/Resources/Assets.xcassets`, and `Tests` — so
`tools/storybook/staging/icecream/` cannot affect the app until you wire
it.

Repo state at staging: `origin/main`
`b0b3ff8cbdbba880f974c33350aa699f91abb367` (v1.0.396) verified read-only
via SSH mothership-wsl Dec 12. IceCream sources
(`IceCreamModel/Sim/Scene/TreatArt/Game/Build/Blender/Soft/Finds`,
`Tests/IceCreamTests.swift`) inventoried in `inventory.md` next to this
brief — re-verify geometry/enums against your branch base before pinning;
if a value below disagrees with the code, the code wins and the converter
must fail loudly, not silently pick one.

## Branch rules (non-negotiable)

- Work only on `astra/icecream-flat`, and only after the coordinator
  signal. Never commit to `main`, never merge, never tag, never release,
  never open/merge a PR unless the coordinator tells you to. The
  coordinator reviews, verifies tests independently, merges, and
  releases.
- Executor model: GPT-6.3 Astra High (Dot / Work surface). Report the
  model you actually ran in your final report. Do not settle for a lower
  model/thread; if 6.3 High is unavailable, stop and report.
- PR-ready commits: small, titled, each leaving the tree buildable.
  Suggested split: (1) converter + bundled manifest/plate, (2) runtime +
  call-site wiring, (3) tests + README. Do not squash the staging commit
  away; the coordinator may ask you to drop
  `tools/storybook/staging/icecream/` in a final commit once the bundled
  manifest exists — only on coordinator say-so.
- Do not touch other games, chrome, or shared systems except the minimal
  shared helpers IceCream needs. Customers are the shared Bakery
  customers (`BakeryPalette.customers` + `BakeryCustomerSprite`): never
  change shared customer/face art or Bakery behavior for IceCream; keep
  DressUp/Tidy/Bakery/PetVet/Fairies/Garden/Aquarium/Salon/Spa behavior
  identical. If a shared helper must change, say why in the commit
  message.
- Design source of truth: `docs/art/glimmie-storybook-design.md` (Ice
  Cream chapter: Heeler Sky `#74B3E0`, wash `#DCEEFB`; story navy
  `#2E4057`, zero black ink, two-plane shading). Pipeline contract:
  `tools/storybook/README.md`. Shipped patterns to mirror:
  `tools/storybook/bakery_flat.py` + `App/Sources/Games/Bakery/BakeryFlat.swift`
  (tintRole, plates, fallback, sheet — closest cousin: shared customers,
  order card, dock), `tools/storybook/spa_flat.py` + Spa runtime (most
  recent), `tools/storybook/petvet_flat.py` + PetVet runtime
  (staging-source converter), `tidy_flat.py` + `TidyFlat.swift` (plates +
  front-layer clip splits).

## Goal

Replace IceCream's drawn candy-vector art with the staged Sunlit
Storybook flat art on every surface, changing only what things are drawn
with:

- Backdrop parlor plate + awning, 4 station machines (scoop cabinet,
  soft-serve, smoothie blender, bingsu shaver), counter/window/bell,
  5 bases, scoop + soft-swirl + snow-mound tint shapes in all flavor
  tints, 12 toppings, 6 blender fruits, dipper tool, customer in the
  serving window (shared Bakery sprite, expression state), order card
  picture, station dock/trays, held items, drawer tile icon, 6 finds
  stickers.
- Gameplay, ids, geometry, anchors, hit areas, save file, sounds, coins,
  sticker unlocks byte-identical in behavior. Orders, scoop/soft/
  smoothie/bingsu sim state, particles, pours, physics are sim state —
  only the painter changes.
- Wholesale fallback to the current art (legacy painters) if the flat
  manifest or plate is missing/invalid (Bakery/Tidy/DressUp/PetVet/
  Fairies/Spa pattern). No half-flat states.

Non-goals: no new stations/flavors/toppings/fruit/finds, no gameplay or
balance changes, no chrome/SF-symbol work, no regenerating art, no
replacing the customers' identity. If an asset is defective beyond the
known list below, report it to the coordinator instead of redrawing it.

## What is staged here

`manifest.json` is the production manifest verbatim (31 sliced assets
with per-asset anchor/design size/fills/parts/QA, 13 tint assets,
customers, finds, code shapes, backdrop, `repo_exact`
enums/geometry, defects, QA). `LOG.md` is the production log,
`inventory.md` the repo-exact inventory, `slice-trace-report.json` the
slice/trace provenance. Asset folders hold transparent PNG + traced SVG
pairs unless noted:

| Folder | Count | Contents |
|---|---|---|
| `stations/` | 4 pairs | station_scoop/soft/smoothie/bingsu (`ICStation` order, hero machines) |
| `bases/` | 5 pairs | base_waffle/choco/cup/glass/bowl (`ICBase` order) |
| `flavors/` | 13 pairs + JSON | scoop_<flavor> x6 + swirl_<flavor> x6 + swirl_twist, tints.json |
| `shapes/` | 4 pairs | shape_scoop, shape_softSwirl, shape_snowMound, tool_dipper |
| `toppings/` | 12 pairs | top_sprinkles/chocoSauce/berrySauce/whip/cherry/wafer/straw/redBean/mangoCubes/strawberries/injeolmi/condensedMilk (`ICTopping` order) |
| `fruit/` | 6 pairs | fruit_strawberry/banana/blueberry/mango/kiwi/ice (`ICFruit` order) |
| `customers/` | 8 pairs | cust_bunny/kitty/bear/puppy/panda/fox/piggy/frog (Bakery reuse, copied verbatim) |
| `backdrop/` | 3 PNG + JSON | parlor-sky (1536x1152 composition), plate-icecream-sky, awning-two-tone-cutout, composition.json |
| `code/` | 9 pairs | eyes_open/happy, mouth_smile/open, cheeks, sparkle, snowflake, sprinkle_bit, heart_badge |
| `finds/` | 6 pairs | find_scoopMaster/swirlStar/smoothiePop/bingsuSnow/rainbowSundae/happyParlor (`IceCreamFind` order) |
| `sheets/` | 9 PNG | treats / stations-customers / flavors-finds / pages, cream + sky, placement-proof — visual reference and acceptance comparison |

Queue accounting (48/48): stations 4 + bases 5 + flavors 6 tint +
toppings 12 + fruit 6 + customers 8 reuse + backdrop 1 + finds 6.
Extras beyond queue: 3 tint shapes + dipper, 9 code shapes, awning +
raw plate. Tint-only surfaces with no sprite, by design: soft-serve
rope stream + twist, smoothie liquid/layers, sauce/whip runs, snow
fall, sprinkle scatter, tub flavor surfaces — state colors drawn per
tint rules below.

Not staged (coordinator retains, ask if truly needed): raw generation
pages/prompts (7 units), production scripts. Everything needed to wire
is in this folder plus the repo.

SVG notes: station/base/topping/fruit/shape SVGs are vtracer output
(grouped parts by fill in paint order); flavor tint SVGs are single-path
tint shapes; customer SVGs are Bakery copies; finds/code are authored
code shapes. Reuse the existing converter helpers
(`dressup_flat.load_svg`, `parse_path`, `ellipse_subs`, `transform_subs`,
`emit_path`, `make_parts`; `bakery_flat.load_svg`/`sample_cover`) — the
bundled manifest must contain only M/C/Z path data
`StorybookPathParser` can parse, with stroke width/opacity preserved.
Preserve paint order exactly; never sort or regroup parts (tinting
depends on fill-grouped parts). PNGs are for cover-color sampling and
sheet rendering, not for shipping (except the backdrop plate). Pin repo
geometry from the code (below), not from manifest anchors alone.

## Target architecture (mirror Bakery/Spa/PetVet)

1. Converter `tools/storybook/icecream_flat.py` with `build` /
   `validate` / `sheet` subcommands like `spa_flat.py`:
   `build --icecream tools/storybook/staging/icecream --out-manifest App/Resources/Games/Storybook/storybook-icecream.json --out-plate-dir App/Resources/Games/Storybook`.
   IceCream geometry lives in Swift (`ICGeo`, `ICBase` floor/rim/depth,
   `ICFruit` radius), so the converter pins the Swift values below in a
   table and the Swift runtime asserts them in validation. It reads the
   staged SVGs/PNGs + `manifest.json` and emits one bundled manifest
   (schema `glimmie.storybook-icecream.v1`) plus the parlor plate next
   to it.
2. Runtime `App/Sources/Games/IceCream/IceCreamFlat.swift`: decodable
   manifest, `validationErrors()` mirroring the converter, paths parsed
   once at load, plate image cached, `isAvailable`, draw entry points
   returning `Bool` (false = caller paints old art). Load via
   `GameFiles.url("storybook-icecream", "json", game: "Storybook")`.
3. Wire call sites (below) behind the flat check with old-art fallback.
   Expected shape: `ICScene.drawBackdrop` / `ICScene.draw` (backdrop,
   station machine, counter, window), `ICArt.drawBuild` (base, scoops/
   swirl/snow, toppings, order-card picture), held-item drawing
   (dipper, topping, fruit, milk, jar), blender/soft station painters,
   tile/finds entry points try flat first; sim/geometry/hit-testing
   untouched.
4. Tests `Tests/IceCreamFlatTests.swift` (below) + an IceCream section
   in `tools/storybook/README.md` with the exact commands.
5. `sheet` renders: all 4 stations at game size with customer in window,
   every base with 1-2 scoops / soft swirl / smoothie / bingsu hero
   builds, every flavor scoop + swirl, every topping seated on a treat,
   every fruit in bin + falling, order cards for all 4 kinds, dock/
   trays, held dipper/topping/fruit, tile, finds x6 — eyeball against
   `sheets/` (incl. placement-proof, sky wash) before declaring done.

Manifest item shape: follow Bakery (`category`, `coverage`, `art`,
`artRect`, `repo`, `fit`, `anchor`, `parts[]` with
`d/fill/stroke/strokeWidth/opacity/bbox/tintRole?/clip?`) plus whatever
IceCream needs pinned: ICGeo points, ICBase floor/rim/depth, flavor/
soft/fruit/sauce tint tables, plate. Pin repo values in the manifest
and assert them in Swift validation, like Bakery pins palette/meta.

## The treat/customer problem (read first; this is the hard part)

- **Treat assembly**: the treat is sim-built, not a sprite. Base rim is
  the anchor: manifest base design sizes are waffle/choco 92x146, cup
  104x70, glass 100x168, bowl 128x76, top-center anchored at the build
  anchor with `ICBase.floor` -8/-8/-46/-132/-26, rim half-width
  46/46/52/50/64, depth 146/146/70/168/76. Scoops (r 44 in order
  picture; sim radii vary), soft rope, snow mound, smoothie layers must
  sit IN/ON the base rim — never floating above it, never sinking
  through it, never wider than the rim reads. Toppings seat on the top
  surface: sauce/whip drape over the scoop top, cherry/wafer/straw
  planted in the treat (wafer/straw angle from sim stick state),
  bingsu chunks rest on the snow dome, sprinkles land on the surface.
  Held dipper/topping/fruit gripped at the finger with working-end
  contact (dipper in tub, sauce pour landing on treat) — never floating
  beside the hand. Note: `sheets/placement-proof.png` is compositional
  only and shows a scoop floating above its cone — that is exactly the
  defect to avoid; repo anchors win over the proof.
- **Station machines**: staged machines are whole sprites; interactive
  parts are NOT split (scoop tubs 2x3 at x 112/240/368 y 432/548
  r 56x21, soft levers x 162/262/362/462 y 232 r 48, blender jar
  (154,566) h 270 + bins 2x3 x 298/392/486 y 326/446 + milk (444,584),
  bingsu chamber (536,112,128x162) + nozzle (600,310) + button
  (454,196) r 42, soft nozzle (600,304), dipper well (476,598)). Split
  or overlay interactive parts at wiring so tubs show live flavor/level/
  dipper marks, levers pull in `ICSoft` order with exact colors, jar
  shows live fruit/liquid level, snow falls from the nozzle onto the
  bowl. A pretty machine with dead/wrong interactive parts is a bug.
  Machines bottom-anchor on counterY 662; treat stand (600, counter),
  dockY 740.
- **Customer**: shared Bakery customer at (879,372) scale 0.62 inside
  window (748,150,262x372), handOff (868,492), serveBell (774,520).
  Expression state (eyes/mouth) stays live — never double-draw features
  over the sprite, never swap the customer identity. Staged `cust_*`
  are Bakery copies for reference/sheet; wire through the existing
  `BakeryCustomerSprite` path unless the converter pattern requires
  bundling, and say which in the README. Any face/head-adjacent change
  needs sample sheets first and Rico's visual approval before merge
  (coordinator gate) — tests alone never approve a face.
- **Order card**: `ICOrder.picture()` builds a sample `ICBuild` — the
  card must draw the same flat treat assembly as the counter, at card
  size, readable for a 4-year-old: base, flavors, topping all legible.

Normalization: contain-fit each single into its pinned repo rect
(station design sizes scoop 432x284 / soft 604x280 / smoothie 340x330 /
bingsu 420x340 per manifest, base sizes above, fruit 2x `ICFruit.radius`),
center-anchored for toppings/fruit/dipper, bottom-anchored for
stations, top-center (rim) for bases, bottom-center for scoop/swirl/
snow tint shapes. Call-site scales stay as-is everywhere; only the art
inside painters changes.

## Repo geometry (pin these; do not re-derive from art)

- `ICGeo`: counterY 662, standX 600, nozzle (600,304), dockY 740,
  window (748,150,262x372), serveBell (774,520), customer (879,372)
  scale 0.62, handOff (868,492), tubs 2x3 x 112/240/368 y 432/548
  r 56x21, well (476,598), softButtons x 162/262/362/462 y 232 r 48,
  snowNozzle (600,310), snowButton (454,196) r 42,
  snowChamber (536,112,128x162), snowIceTray (48,556,280x112),
  jarHome (154,566) jarH 270 jarBottomHW 56 jarTopHW 80,
  blendButton (154,616), bins 2x3 x 298/392/486 y 326/446,
  milkHome (444,584). Stage size pin from `ICMap`/scene code.
- Enums/orders/tints: see `inventory.md` (ICStation/ICKind/ICFlavor/
  ICSoft/ICBase/ICTopping + sets/ICFruit/ICBingsuHero/IceCreamFind/
  IceSFX, all repo-exact).
- Finds stickers centered in 100x100 (pin from
  `IceCreamFind.drawSticker`). Tile icon geometry pin from
  `IceCreamTileIcon`.
- Backdrop plate: parlor-sky 1536x1152 (Heeler Sky wash `#DCEEFB`
  chapter, awning strip top 184px per composition.json), scale-to-fill
  full-bleed behind the stage (crop, do not letterbox). Counter,
  window frame, bell stay code/flat layers above the plate per
  composition paint order; prove readability on the sheet.

## Paint order (preserve exactly)

Backdrop plate + awning -> window/customer -> station machine (with
interactive parts) -> counter front -> treat (base -> scoops/swirl/
snow/smoothie layers -> sauce/whip runs -> toppings/chunks/sprinkles)
-> held item/dipper -> particles (snow, splash, sparkle, steam) per
`ICScene.draw`. Order card, dock/trays, tile, finds: flat art in old
boxes, centered.

## Tint and state rules

- Station/base/topping/fruit/customer singles keep traced/authored
  colors; do not recolor by old candy hexes. `tintRole` only for:
  scoop/swirl/snow shapes (flavor fills vanilla `#FFF0C9`, chocolate
  `#8C5536`, strawberry `#FFA2BE`, mint `#AEEBD2`, blueberry `#A9B8F6`,
  mango `#FFC55C`; soft vanilla `#FFF6DE`, chocolate `#9A6040`, twist
  two-tone, strawberry `#FFB3C9`), tub flavor surfaces, smoothie liquid
  (live `ICPaint` blend), sauce runs (choco `#5A2F1F`, berry `#E0305E`,
  condensed milk `#FFF6DF`).
- State colors stay exactly as selected where they are player state:
  chosen flavors, blend color, order contents, customer + expression.
  Only the painter/art changes. Recolor code FX (sparkles, snow,
  splashes, hearts) only where a hex is near-black or candy-family, and
  note it; staged code shapes may replace IceCream-local FX where
  geometry matches.
- State that must survive flat art: orders + stars, scoop stacking,
  soft rope growth, blender fruit/liquid/blend, bingsu snow level +
  chunks, toppings seated/held, serving hand-off, hearts/served count,
  sticker unlocks, hints/drag.
- Reduce Motion / pause: animation is sim-driven; do not add new idle
  animation. Bob/blink/particle timings unchanged.

## Fallback requirement

- If `storybook-icecream.json` is missing/invalid, the plate is
  missing, or validation fails: every IceCream surface (backdrop,
  stations, bases, scoops/swirls/snow, toppings, fruit, dipper, dock/
  trays, order card, tile, finds) falls back wholesale to current art.
  No half-flat states: e.g. flat station with candy treat, or flat
  treat with candy toppings, is a bug. (Shared Bakery customer sprite
  is already flat-era art and stays either way.)
- Per-item fallback only inside a valid manifest is not acceptable for
  coverage items; validation must guarantee all coverage ids exist, so a
  missing item means the whole system is unavailable. Extras (surplus
  code shapes, raw plate/awning if parlor-sky ships) may be unused, like
  Bakery extras — list them in the README.
- Test seam like Bakery: `init?(validating:)` so tests can prove
  invalid manifests are rejected.

## Save-key / gameplay preservation (do not change)

- Save: game id `icecream`, file `shop.json` via `GameStorage`;
  `ICSave` = hearts, served only. Old saves decode; do not add keys.
- Ids: `ICStation`, `ICKind`, `ICFlavor`, `ICSoft`, `ICBase`,
  `ICTopping`, `ICFruit`, `ICBingsuHero`, `IceCreamFind`, `IceSFX`
  (22) raw values, game id `icecream`, sound names, dock ids.
- Rules: orders/stars, scoop/soft/smoothie/bingsu sim, coins/hearts,
  sounds, sticker earning (`IceCreamFind.earned`).
- If you must touch sim logic files at all, justify it; expected diff
  there is painter-only or zero.

## Known defects and gaps (accepted; do not block on, do not silently "fix" by redraw)

- `swirl_twist` is a hard diagonal two-tone split; repo twist is a
  two-tone rope stream — wiring may prefer the code rope (tinted flat)
  over the tint sprite; prove twist reads as twist on the sheet either
  way and list the decision in the README.
- Vanilla / condensedMilk / whip / snowMound near-cream: low contrast on
  cream, correct on sky/parlor — prove on sky wash + placement proof,
  not cream. `fruit_mango` has a soft two-tone blend (mild gradient
  feel) vs strict two-plane.
- `station_soft` levers read as taps; 4 flavors present but lever colors
  cream/apricot/berry/cream are not exact `ICSoft` order — interactive
  lever overlays at wiring must carry exact order/colors (above).
  `station_scoop` tubs are bowls behind glass, tub flavor colors
  approximate — live tub overlays must carry exact flavor/level.
- Interactive parts (tubs/levers/jar/nozzle) not split in staged art —
  split/overlay at wiring (above). `base_glass` solid pale sky (not
  transparent) for flat readability — smoothie liquid must still read
  inside it; prove on sheet.
- Placement proof is compositional, not repo-exact layout; plate is
  1536x1152 vs design canvas, counter layer still code at wiring.
- No faces on machines/food/objects (correct); customers navy oval eyes
  + single catch-dot, no lashes/sclera/anime. Near-black fraction 0.0
  on all 31 sliced assets per manifest; no text/watercolor/gloss.

## Tests to add (`Tests/IceCreamFlatTests.swift`, mirror Bakery/SpaFlatTests)

- Manifest loads + validates; schema id; coverage sets exactly:
  stations 4 (`ICStation.allCases` order), bases 5 (`ICBase.allCases`),
  flavor tints 6 (`ICFlavor.allCases`) scoop+swirl + twist, soft tints
  4 (`ICSoft.allCases`), toppings 12 (`ICTopping.allCases`), fruit 6
  (`ICFruit.allCases`), shapes 3 + dipper, customers 8, code shapes 9,
  finds 6 (`IceCreamFind.allCases`); plate exactly {parlor-sky} and
  image resolves.
- Geometry pinned: ICGeo counter/window/customer/tubs/softButtons/
  snowChamber/jar/bins, ICBase floor/rim/depth, ICFruit radii, tile.
- Every part: non-empty, path parses (`StorybookPathParser`), no
  near-black fill/stroke (`Color.isNearBlack(storybookHex:)`),
  anchor/fit/clip values sane; tintRole parts present for scoop/swirl/
  snow shapes.
- Fallback: invalid manifest (bad schema, missing coverage id, missing
  plate) rejected by `init?(validating:)`; `IceCreamFlat.isAvailable`
  true with bundled assets.
- Save/gameplay untouched: existing `IceCreamTests` all pass unmodified
  (do not edit them to make flat pass; if one must change, flag it).
- Render smoke (ImageRenderer, like Bakery): 4 stations with customer,
  every base build (scoops/soft/smoothie/bingsu), every topping seated,
  order cards x4 kinds, dock, tile, every find — non-nil images. Assert
  `IceCreamFlat.isAvailable` first so smoke cannot silently pass on
  fallback.

## Acceptance criteria

1. Converter build/validate/sheet run clean from a fresh checkout of the
   branch; bundled manifest + plate committed; README section added
   (including unused-extras list and twist-rope, interactive-part
   split/overlay, customer-sprite, glass-liquid decisions).
2. All IceCream surfaces draw flat art: backdrop, stations, counter/
   window, bases, scoops/swirls/snow, toppings, fruit, dipper, dock/
   trays, order card, tile, sticker-book finds. No old candy-vector
   machine/base/topping/fruit/find visible when flat is available
   (shared customer + code FX in storybook palette excepted).
3. Treat assembly (base rim seating, topping contact, held grip),
   station interactive parts (tubs/levers/jar/nozzle live state),
   customer-in-window fit read correctly on the sheet at game size.
4. Geometry unchanged: ICGeo counter/window/tubs/levers/jar/bins, base
   floor/rim/depth, dock, tile land where they did before.
5. Fallback proven by tests; old saves decode; `IceCreamTests` green
   unmodified; full test suite green — report EXACT counts
   (passed/failed/total) and the exact test command, never
   approximations.
6. No near-black, no candy residue in new art paths (selected state
   colors excepted); palette matches
   `docs/art/glimmie-storybook-design.md` (Heeler Sky chapter).
7. Diff scoped to IceCream + converter + bundled assets + tests +
   README. Staging folder untouched unless coordinator asks to drop it.

## Coordinator verification (what will be run on your branch)

Independent full test suite + converter validate/sheet re-run, sheet vs
`sheets/` visual comparison (stations, treat builds, order cards, held
items), fallback spot check, save-compat check, diff-scope audit, then
merge + release by the coordinator only. Report back: model (GPT-6.3
Astra High), commits pushed with hashes, files changed, exact test
command + counts, visual sheet paths, any asset defect beyond the known
list, and anything you could not access or had to assume. Then STOP —
do not merge/release/PR.

## Quality bar (Rico verdict Dec 12 12:07 HST — non-negotiable)

Shipped surfaces were judged cheap: clothes floating, wings behind the
head, weird hands, Bakery cheap. A separate refinement lane owns fixing
shipped games; THIS lane must not ship the same defects:

- **Anchor/fit quality bar**: every sprite sits ON its anchor with no
  floating, sinking, or offset — scoops/swirl/snow seated in the base
  rim, toppings planted on the treat, machines grounded on the counter,
  customer framed in the window, held dipper/fruit/topping gripped with
  contact. Any character-adjacent element must read as attached, never
  floating beside or behind; layer order (behind/in-front of
  counter/window/treat) must be deliberate and proven on the sheet.
- **Toddler 4/5 cute**: target user is 4-5 years old. Big readable
  shapes, cute faces where faces belong (customers only — never on
  food/machines), no uncanny/cheap reads at game size. If it reads
  cheap, cluttered, or off-model at actual game size, it is not done —
  report with sheet instead of shipping.
- **Sample sheets before merge**: for any character/hand change
  (customer fit/expression, held-item grip), the visual proof sheet
  (game-size station + treat composites, not just isolated sprites on
  cream) is a merge gate — coordinator reviews sheets and Rico approves
  face/head samples before merge; do not call the lane done without
  them.
