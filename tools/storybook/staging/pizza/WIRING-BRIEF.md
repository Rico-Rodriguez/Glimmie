# Pizza flat wiring brief — astra/pizza-flat

Staged Dec 12, 2026 by the Muse coordinator for Dot/GPT-6.3 Astra High
(primary executor). **Queue: IceCream -> PotionLab -> Pizza -> Coloring
stickers/tools.** Work in that order (parallel subagents allowed, one
game per subagent, own branch/worktree each). This folder is staging
only: nothing here is in the app build. `project.yml` builds
`App/Sources`, `App/Resources/Games`, `App/Resources/Sounds`,
`App/Resources/Fonts`, `App/Resources/Assets.xcassets`, and `Tests` —
so `tools/storybook/staging/pizza/` cannot affect the app until you
wire it.

Repo state at staging: `origin/main`
`7a6ed2c1fe7a8020e479b58a9e4df8aa6088c891` (v1.0.399). Pizza sources
(`PizzaSim/Paint/Game/Finds`, `Tests/PizzaTests.swift`) inventoried in
`inventory.md` next to this brief — re-verify geometry/enums against
your branch base before pinning; if a value below disagrees with the
code, the code wins and the converter must fail loudly, not silently
pick one.

## Branch rules (non-negotiable)

- Work only on `astra/pizza-flat` in worktree `build/astra-pizza-flat`
  inside the repo (MCP workspace root requirement). Never commit to
  `main`, never merge, never tag, never release, never open/merge a
  PR unless the coordinator tells you to. The coordinator reviews,
  verifies tests independently, merges, and releases.
- Executor model: GPT-6.3 Astra High (Dot / Work surface), including
  every subagent. Report the model you actually ran. Do not settle
  for a lower model/thread; if 6.3 High is unavailable, stop and report.
- PR-ready commits: small, titled, each leaving the tree buildable.
  Suggested split: (1) converter + bundled manifest/plate, (2)
  runtime + call-site wiring, (3) tests + README. Do not squash the
  staging commit away; drop `tools/storybook/staging/pizza/` only on
  coordinator say-so.
- Do not touch other games, chrome, or shared systems except the
  minimal shared helpers Pizza needs. Customers are the shared Bakery
  customers (`BakeryPalette.customers` + shared sprite): never change
  shared customer/face art or Bakery behavior for Pizza. If a shared
  helper must change, say why in the commit message.
- Design source of truth: `docs/art/glimmie-storybook-design.md`
  (Pizza chapter: Terracotta Rose `#E2857E`, wash `#F9DCD9`, accent
  `#FFB26B`; story navy `#2E4057`, zero black ink, two-plane shading).
  Pipeline contract: `tools/storybook/README.md`. Shipped patterns to
  mirror: `tools/storybook/bakery_flat.py` + `BakeryFlat.swift`
  (closest cousin: shared customers, order card, dock),
  `tools/storybook/spa_flat.py` + Spa runtime (most recent),
  `petvet_flat.py` (staging-source converter), `tidy_flat.py` (plates
  + front-layer clip splits).

## Goal

Replace Pizza's drawn candy-vector art with the staged Sunlit
Storybook flat art on every surface, changing only what things are
drawn with:

- Backdrop pizzeria plate + awning, counter/board, wood-fire oven
  facade (interior fire/logs/pizza stay code), dough/sauce/cheese
  flat fills on the live grids, 10 toppings, 4 crust shapes, 5 tools
  (rolling pin, sauce ladle, cheese bowl, topping-in-hand, cutter +
  star-cutter/gold-oven treasure variants), customer in the window
  (shared Bakery sprite, expression state), order card picture, prep
  dock/trays, drawer tile icon, 6 finds stickers.
- Gameplay, ids, geometry, anchors, hit areas, save file, sounds,
  coins, sticker unlocks byte-identical in behavior. Dough radii,
  sauce/cheese grids, bake, slicing, orders are sim state — only the
  painter changes.
- Wholesale fallback to the current art (legacy painters) if the flat
  manifest or plate is missing/invalid
  (Bakery/Tidy/DressUp/PetVet/Fairies/Spa pattern). No half-flat states.

Non-goals: no new toppings/crusts/tools/finds, no gameplay or balance
changes, no chrome/SF-symbol work, no regenerating art, no replacing
the customers' identity. If an asset is defective beyond the known
list below, report it to the coordinator instead of redrawing it.

## What is staged here

`manifest.json` is the production manifest verbatim (22 assets, crusts,
code helpers, finds, customers, backdrop, `repo_geometry`,
`code_shape_spec`, `tool_poses`, defects, extras). `LOG.md` is the
production log, `inventory.md` the repo-exact inventory,
`slice-trace-report.json` + `build-rest-report.json` the provenance.
Asset folders hold transparent PNG + traced SVG pairs unless noted:

| Folder | Count | Contents |
|---|---|---|
| `toppings/` | 10 pairs | pepperoni/mushroom/olive/pepper/pineapple/basil/tomato/ham/goguma/cornCheese (`ToppingKind` order) |
| `tools/` | 9 pairs | rollingPin, sauceBrush (ladle), cheeseShaker (bowl), cutter + peel, sauceBowl, starCutter, cornCheeseBowl, flourSack extras |
| `props/` | 2 pairs | oven facade, counter (full-frame 1024x834 singles) |
| `code/` | 13 pairs | crust_round/heart/star/kitty, doughBall, cheesePile, saucePool, sparkle, heart, flame, steam, cheeseBubble, flourPuff |
| `customers/` | 8 pairs | cust_bunny/kitty/bear/puppy/panda/fox/piggy/frog (Bakery reuse, copied verbatim) |
| `finds/` | 6 pairs | firstPizza/doughTosser/woodFiredChef/cheesePull/threeStarPizzaiolo/masterChef (`PizzaFind` order) |
| `backdrop/` | 4 PNG | pizzeria-wall (2048x1668 composition), plate-pizza-terracotta, awning-two-tone-cutout, window-unit-cutout |
| `sheets/` | 15 PNG | toppings / tools / props-helpers / customers / code-finds / pages on cream + terracotta wash, placement proofs (backdrop/counter/oven) — visual reference and acceptance comparison |

Queue accounting (36/36): toppings 10 + crusts 4 code-shape + tools 5
+ oven/counter 2 + backdrop 1 + customers 8 reuse + finds 6. Extras
beyond queue: peel/sauceBowl/starCutter/cornCheeseBowl/flourSack,
doughBall/cheesePile/saucePool helpers, 6 code FX shapes. Tint-only
surfaces with no sprite, by design: dough/sauce/cheese grid fills,
bake tint/shrink, cheese strings/bubbles, flames — state colors drawn
per manifest `code_shape_spec` snap tables.

Not staged (coordinator retains, ask if truly needed): raw generation
pages/prompts (5 units), production scripts. Everything needed to
wire is in this folder plus the repo.

SVG notes: topping/tool/prop SVGs are vtracer output (grouped parts by
fill in paint order); crusts/finds/code are authored code shapes
(crust SVGs carry exact `CrustShape` profile formulas). Reuse the
existing converter helpers (`dressup_flat.load_svg`, `parse_path`,
`ellipse_subs`, `transform_subs`, `emit_path`, `make_parts`;
`bakery_flat.load_svg`/`sample_cover`) — the bundled manifest must
contain only M/C/Z path data `StorybookPathParser` can parse, with
stroke width/opacity preserved. Preserve paint order exactly; never
sort or regroup parts. PNGs are for cover-color sampling and sheet
rendering, not for shipping (except the backdrop plate). Pin repo
geometry from the code (below), not from manifest anchors alone.

## Target architecture (mirror Bakery/Spa/PetVet)

1. Converter `tools/storybook/pizza_flat.py` with `build` /
   `validate` / `sheet` subcommands like `spa_flat.py`:
   `build --pizza tools/storybook/staging/pizza --out-manifest App/Resources/Games/Storybook/storybook-pizza.json --out-plate-dir App/Resources/Games/Storybook`.
   Geometry lives in Swift (`PGeo`), so the converter pins the Swift
   values below in a table and the Swift runtime asserts them in
   validation. Emits one bundled manifest (schema
   `glimmie.storybook-pizza.v1`) plus the pizzeria plate next to it.
2. Runtime `App/Sources/Games/Pizza/PizzaFlat.swift`: decodable
   manifest, `validationErrors()` mirroring the converter, paths
   parsed once at load, plate cached, `isAvailable`, draw entry
   points returning `Bool` (false = caller paints old art). Load via
   `GameFiles.url("storybook-pizza", "json", game: "Storybook")`.
3. Wire call sites behind the flat check with old-art fallback.
   Expected shape: `PizzaPaint.draw` / `drawCounter` / `drawOven`
   (backdrop, counter, oven facade), `drawDisc`/`drawPlaced`
   (dough/sauce/cheese fills, toppings), `drawTool` /
   `drawActiveRollingPin` (held tools), `drawCustomer` / `drawCard`,
   tile/finds entry points try flat first; sim/geometry/hit-testing
   untouched.
4. Tests `Tests/PizzaFlatTests.swift` (below) + a Pizza section in
   `tools/storybook/README.md` with the exact commands.
5. `sheet` renders: counter + oven stages at game size with customer
   in window, every crust shape raw + baked, sauce/cheese kinds,
   every topping placed on a pizza, tools in hand poses, order cards,
   dock/trays, tile, finds x6 — eyeball against `sheets/` (incl.
   placement proofs, terracotta wash) before declaring done.

Manifest item shape: follow Bakery (`category`, `coverage`, `art`,
`artRect`, `repo`, `fit`, `anchor`, `parts[]` with
`d/fill/stroke/strokeWidth/opacity/bbox/tintRole?/clip?`) plus
whatever Pizza needs pinned: `PGeo` points, crust profiles, dough/
sauce/cheese snap fills, tool poses, plate. Pin repo values in the
manifest and assert them in Swift validation, like Bakery pins
palette/meta.

## The pizza/customer/tool problem (read first; this is the hard part)

- **Pizza assembly**: the pizza is sim-built, not a sprite. Dough
  disc (96 radii), sauce/cheese 96x96 grids, shreds, melt, bubbles,
  strings, cut grooves, slice lift stay code-manipulable; flat art
  supplies fills/parts only (manifest `code_shape_spec` is the spec:
  raw/baked dough + rim snaps, sauce snaps tomato `#E2857E/#C2655E`,
  garlic `#FDF8EE/#F4EBD9`, goguma `#F4CF65/#D9AE3B`, mozzarella
  `#F4CF65/#FDF2CC`, cornCheese kernels/parsley). Toppings seat ON
  the cheese surface at sim x/y/rot/scale — never floating above the
  pizza, never sunk through it; bake darken/shrink per kind in code
  (pepperoni/mushroom .92, basil .86, tomato .94), not baked in.
  Pizza center (430,408) maxR 218 rim 18 on board r 246: disc, rim,
  and board concentric, dough ball/rolling contact truthful.
- **Oven**: staged facade mouth is a geometric arch mask (bbox
  166,236-858,758) vs repo arch x 110-914 center (512,430) r 402 —
  scale facade to design, interior fire/logs/pizza/flames/halo stay
  code inside the mouth, pizza slide-in (ovenCenter (512,600) scale
  0.92 squash 0.5) must pass through the mouth, never clip the facade
  bricks. Gold-oven treasure arch variant preserved.
- **Customer**: shared Bakery customer at (882,214) scale 0.46 in the
  right-side window (w 190, top 104, sill 304), mouth (882,242),
  card (882,424). Expression state (eyes/mouth/chew) stays live —
  never double-draw features, never swap identity. Staged `cust_*`
  are Bakery copies for reference/sheet; wire through the existing
  shared sprite path unless the converter pattern requires bundling,
  and say which in the README. Note the plate's baked window is
  left-side; the game window is right-side code arch — composition
  must not show two windows (cover/offset decision on the sheet).
  Any face/head-adjacent change needs sample sheets first and Rico's
  visual approval before merge (coordinator gate).
- **Held tools**: rolling pin / ladle / cheese bowl / topping /
  cutter gripped at the finger tip with working-end contact (pin on
  dough, ladle sauce landing on disc, bowl shaking over pizza,
  cutter wheel on crust) at manifest `tool_poses` angles/scales —
  never floating beside the hand. Order card must draw the same flat
  pizza assembly at card size, readable for a 4-year-old.

Normalization: contain-fit each single into its pinned repo rect
(topping design sizes per manifest, tool design sizes in
`tool_poses`), center-anchored for toppings, tip-anchored for held
tools. Call-site scales stay as-is; only the art inside painters
changes.

## Repo geometry (pin these; do not re-derive from art)

- `PGeo`: center (430,408), maxR 218, rim 18, half 240, grid 96,
  customer (882,214), mouth (882,242), card (882,424), actionButton
  (882,598), dockY 740, design 1024x834, ovenCenter (512,600),
  ovenSquash 0.5, ovenScale 0.92, bakeTime 3.5. Oven arch/fire/logs
  and customer window in `inventory.md`.
- Enums/orders: see `inventory.md` (PizzaStep/CrustShape/SauceKind/
  CheeseKind/PrepTab/ToppingKind/PizzaTool/PizzaFind/PizzaSFX, all
  repo-exact).
- Finds stickers centered (pin from `PizzaFind.drawSticker`); tile
  icon geometry pin from `PizzaTileIcon` (300-box, R 110).
- Backdrop plate: pizzeria-wall 2048x1668 (Terracotta wash
  `#F9DCD9`), scale-to-fill full-bleed behind the stage (crop, do not
  letterbox). Counter/oven/window layers above the plate per paint
  order; prove no double-window on the sheet.

## Paint order (preserve exactly)

Backdrop plate + awning -> customer window/customer -> counter/board
-> dough shadow -> dough disc -> rim -> flour dust -> sauce bitmap ->
shreds -> melted cheese -> bubbles -> toppings -> leopard blisters
-> cut grooves -> held tool -> particles (flour/steam/hearts) ->
order card/dock/tile/finds in old boxes, centered. Oven step swaps
counter stage for oven facade + code interior. Match
`PizzaPaint.draw` order where it differs; prove on sheet.

## Tint and state rules

- Topping/tool/prop/customer singles keep traced/authored colors; do
  not recolor by old candy hexes. `tintRole` only for: dough/sauce/
  cheese fills (snap tables above, bake mix `smooth(0.18,1,bake)`),
  sauce pool in ladle (by `SauceKind`), cheese pile/shreds.
- State colors stay exactly as selected where they are player state:
  crust shape, sauce/cheese kinds, topping placement, bake level,
  order contents, customer + expression. Only the painter changes.
  Recolor code FX only where near-black/candy, and note it.
- State that must survive flat art: order + stars, dough radii/lumps,
  sauce/cheese grids, toppings placed, bake/slice state, hearts/
  pizzas count, sticker unlocks, treasure ownership.
- Reduce Motion / pause: animation is sim-driven; do not add new
  idle animation. Bob/chew/particle timings unchanged.

## Fallback requirement

- If `storybook-pizza.json` is missing/invalid, the plate is
  missing, or validation fails: every Pizza surface (backdrop,
  counter, oven, dough/sauce/cheese, toppings, tools, customer
  window frame, order card, dock, tile, finds) falls back wholesale
  to current art. No half-flat states: e.g. flat oven with candy
  pizza, or flat toppings on candy dough, is a bug. (Shared Bakery
  customer sprite is already flat-era art and stays either way.)
- Per-item fallback only inside a valid manifest is not acceptable
  for coverage items; validation must guarantee all coverage ids
  exist, so a missing item means the whole system is unavailable.
  Extras (peel/flourSack/sauceBowl, raw plate/awning/window cutouts
  if pizzeria-wall ships) may be unused — list them in the README.
- Test seam like Bakery: `init?(validating:)` so tests can prove
  invalid manifests are rejected.

## Save-key / gameplay preservation (do not change)

- Save: game id `pizza`, file `pizza.json` via `GameStorage`;
  `PizzaSave` = hearts, pizzas only. Old saves decode; do not add
  or rename keys.
- Ids: `PizzaStep`, `CrustShape`, `SauceKind`, `CheeseKind`,
  `PrepTab`, `ToppingKind`, `PizzaTool`, `PizzaFind`, `PizzaSFX`
  (20) raw values, game id `pizza`, sound names, treasure ids
  `pizza/goldOven` + `pizza/starCutter`.
- Rules: orders/stars/coins, dough/sauce/cheese/bake/slice sim,
  sounds, sticker earning (`PizzaFind` via StickerBook).
- If you must touch sim logic files at all, justify it; expected diff
  there is painter-only or zero.

## Known defects and gaps (accepted; do not block on, do not silently "fix" by redraw)

- Oven mouth mask vs repo arch (scale facade, interior code, above);
  oven face-bleed marks already inpainted in production. Counter
  board center ~390,417 vs repo 430,408 — offset at wiring, prove
  concentric on sheet.
- Cheese bowls round vs repo elliptical 124x80 (contain-fit/squash);
  ladle handle shorter than repo 236pt (scale at wiring); topping
  sprite sizes uniform (manifest design_size_pt governs).
- Finds/crusts authored code shapes, simpler than repo procedural
  stickers; backdrop awning squashed in composition; plate window
  left vs game window right (above).
- Placement proofs are compositional, not repo-exact layout.
- No faces on food/tools/oven (correct); customers navy oval eyes +
  single catch-dot, no lashes/sclera/anime. Near-black fraction 0.0
  on all 22 sliced assets per manifest; no text/watercolor/gloss.

## Tests to add (`Tests/PizzaFlatTests.swift`, mirror Bakery/SpaFlatTests)

- Manifest loads + validates; schema id; coverage sets exactly:
  toppings 10 (`ToppingKind.allCases` order), crusts 4
  (`CrustShape.allCases`), tools 5 (`PizzaTool` kinds) + extras,
  props oven/counter, code helpers, customers 8, finds 6
  (`PizzaFind.allCases`); plate exactly {pizzeria-wall} and image
  resolves.
- Geometry pinned: `PGeo` center/maxR/rim/customer/card/dock/oven,
  crust profiles, tool poses, tile.
- Every part: non-empty, path parses (`StorybookPathParser`), no
  near-black fill/stroke (`Color.isNearBlack(storybookHex:)`),
  anchor/fit/clip values sane; tintRole parts present for dough/
  sauce/cheese fills.
- Fallback: invalid manifest (bad schema, missing coverage id,
  missing plate) rejected by `init?(validating:)`; `isAvailable`
  true with bundled assets.
- Save/gameplay untouched: existing `PizzaTests` all pass unmodified
  (do not edit them to make flat pass; if one must change, flag it).
- Render smoke (ImageRenderer, like Bakery): counter + oven stages
  with customer, every crust raw/baked, every topping placed, tools
  in hand, order card, dock, tile, every find — non-nil images.
  Assert `isAvailable` first so smoke cannot silently pass on fallback.

## Acceptance criteria

1. Converter build/validate/sheet run clean from a fresh checkout of
   the branch; bundled manifest + plate committed; README section
   added (including unused-extras list and oven-mouth, counter-offset,
   double-window, customer-sprite decisions).
2. All Pizza surfaces draw flat art: backdrop, counter, oven, dough/
   sauce/cheese, toppings, tools, customer window, order card, dock,
   tile, sticker-book finds. No old candy-vector art visible when
   flat is available (shared customer + code FX in storybook palette
   excepted).
3. Pizza assembly (topping seating, bake read), oven slide-in,
   customer-in-window fit, held-tool grip read correctly on the sheet
   at game size.
4. Geometry unchanged: pizza center/board, oven arch, customer/card/
   dock/tile land where they did before.
5. Fallback proven by tests; old saves decode; `PizzaTests` green
   unmodified; full test suite green — report EXACT counts
   (passed/failed/total) and the exact test command, never
   approximations.
6. No near-black, no candy residue in new art paths (selected state
   colors excepted); palette matches
   `docs/art/glimmie-storybook-design.md` (Terracotta Rose chapter).
7. Diff scoped to Pizza + converter + bundled assets + tests +
   README. Staging folder untouched unless coordinator asks to drop it.

## Coordinator verification (what will be run on your branch)

Independent full test suite + converter validate/sheet re-run, sheet
vs `sheets/` visual comparison (stages, pizza builds, oven, held
tools), fallback spot check, save-compat check, diff-scope audit,
then merge + release by the coordinator only. Report back: model
(GPT-6.3 Astra High), commits pushed with hashes, files changed,
exact test command + counts, visual sheet paths, any asset defect
beyond the known list, and anything you could not access or had to
assume. Then STOP — do not merge/release/PR.

## Quality bar (Rico verdict Dec 12 12:07 HST — non-negotiable)

Shipped surfaces were judged cheap: clothes floating, wings behind
the head, weird hands, Bakery cheap. A separate refinement lane owns
fixing shipped games; THIS lane must not ship the same defects:

- **Anchor/fit quality bar**: every sprite sits ON its anchor with no
  floating, sinking, or offset — toppings planted on the cheese,
  dough centered on the board, pizza passing through the oven mouth,
  customer framed in the window, held tools gripped with working-end
  contact. Layer order (behind/in-front of counter/oven/window) must
  be deliberate and proven on the sheet.
- **Toddler 4/5 cute**: target user is 4-5 years old. Big readable
  shapes, cute faces where faces belong (customers only — never on
  food/oven/tools), no uncanny/cheap reads at game size. If it reads
  cheap, cluttered, or off-model at actual game size, it is not
  done — report with sheet instead of shipping.
- **Sample sheets before merge**: for any character/hand change
  (customer fit/expression, held-tool grip), the visual proof sheet
  (game-size stage + pizza composites, not just isolated sprites on
  cream) is a merge gate — coordinator reviews sheets and Rico
  approves face/head samples before merge; do not call the lane done
  without them.
