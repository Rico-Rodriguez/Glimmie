# PotionLab flat wiring brief — astra/potionlab-flat

Staged Dec 12, 2026 by the Muse coordinator for Dot/GPT-6.3 Astra High
(primary executor). **Queue: IceCream -> PotionLab -> Pizza -> Coloring
stickers/tools.** Work in that order (parallel subagents allowed, one
game per subagent, own branch/worktree each). This folder is staging
only: nothing here is in the app build. `project.yml` builds
`App/Sources`, `App/Resources/Games`, `App/Resources/Sounds`,
`App/Resources/Fonts`, `App/Resources/Assets.xcassets`, and `Tests` —
so `tools/storybook/staging/potionlab/` cannot affect the app until
you wire it.

Repo state at staging: `origin/main`
`7a6ed2c1fe7a8020e479b58a9e4df8aa6088c891` (v1.0.399). PotionLab
sources (`PotionModel/Sim/Paint/Game/Finds`,
`Tests/PotionLabTests.swift`) inventoried in `inventory.md` next to
this brief — re-verify geometry/enums against your branch base before
pinning; if a value below disagrees with the code, the code wins and
the converter must fail loudly, not silently pick one.

## Branch rules (non-negotiable)

- Work only on `astra/potionlab-flat` in worktree
  `build/astra-potionlab-flat` inside the repo (MCP workspace root
  requirement). Never commit to `main`, never merge, never tag, never
  release, never open/merge a PR unless the coordinator tells you to.
  The coordinator reviews, verifies tests independently, merges, and
  releases.
- Executor model: GPT-6.3 Astra High (Dot / Work surface), including
  every subagent. Report the model you actually ran. Do not settle
  for a lower model/thread; if 6.3 High is unavailable, stop and report.
- PR-ready commits: small, titled, each leaving the tree buildable.
  Suggested split: (1) converter + bundled manifest/plates, (2)
  runtime + call-site wiring, (3) tests + README. Do not squash the
  staging commit away; drop `tools/storybook/staging/potionlab/` only
  on coordinator say-so.
- Do not touch other games, chrome, or shared systems except the
  minimal shared helpers PotionLab needs. Creatures are PotionLab's
  own (not the shared girl/customers); never change shared
  girl/face/customer art or other games' behavior. If a shared helper
  must change, say why in the commit message.
- Design source of truth: `docs/art/glimmie-storybook-design.md`
  (Potions chapter: Periwinkle `#8E9ED6`, wash `#E3E8F8`, accent
  `#C9A6FF`; story navy `#2E4057`, zero black ink, two-plane shading).
  Pipeline contract: `tools/storybook/README.md`. Shipped patterns to
  mirror: `tools/storybook/spa_flat.py` + Spa runtime (most recent),
  `tools/storybook/bakery_flat.py` + `BakeryFlat.swift` (tintRole,
  plates, fallback, sheet), `petvet_flat.py` (staging-source
  converter + character fit), `fairies_flat.py` (character-adjacent
  fit/mask lessons).

## Goal

Replace PotionLab's drawn candy-vector / watercolor-atlas art with the
staged Sunlit Storybook flat art on every surface, changing only what
things are drawn with:

- Room backdrop (day + moonlit plates), arched windows, fairy lights,
  workbench; glass cauldron + burner/tripod/dial/valve/basin; 4
  creatures (unicorn/dragon/kitty/frog) with live expression states on
  the cushion; 8 ingredients (dock + held/dropped pieces + air
  pieces); 7 bottle shapes with live liquid fill/tint/cork on the
  tasting stand and in finds; paddle, water bucket, tasting stand;
  drawer tile icon; 12 finds stickers.
- Gameplay, ids, geometry, anchors, hit areas, save file, sounds,
  coins, sticker unlocks byte-identical in behavior. Liquid grid,
  mixing/doses, heat, transformation effects, wishes are sim state —
  only the painter changes.
- Wholesale fallback to the current art (legacy painters + atlas rigs)
  if the flat manifest or plates are missing/invalid
  (Bakery/Tidy/DressUp/PetVet/Fairies/Spa pattern). No half-flat states.

Non-goals: no new creatures/ingredients/bottles/kinds/finds, no
gameplay or balance changes, no chrome/SF-symbol work, no
regenerating art. If an asset is defective beyond the known list
below, report it to the coordinator instead of redrawing it.

## What is staged here

`manifest.json` is the production manifest verbatim (41 assets +
3 fillers + 20 code shapes + backdrop, per-asset
anchor/size/fills/parts/paint_order/QA, coverage, defects).
`LOG.md` is the production log, `inventory.md` the repo-exact
inventory, `slice-trace-report.json` + `build-rest-report.json` +
`defects.json` the provenance. Asset folders hold transparent PNG +
traced SVG pairs unless noted:

| Folder | Count | Contents |
|---|---|---|
| `creatures/` | 4 pairs | unicorn/dragon/kitty/frog (`LabCreature` order) |
| `ingredients/` | 8 pairs | fairyRose/mermaidWave/starGlitter/rainbowMane/frostFlake/bubbleBerry/dragonChili/sleepyLavender (`PIngredient` order) |
| `bottles/` | 7 pairs | round/tall/heart/star/drop/square/diamond (`PBottleShape` order) |
| `cauldron/` | 1 pair | glass cauldron |
| `tools/` | 9 pairs | paddle, burner, flameDial, drainValve, basin, tastingStand, tripod, cushion, waterBucket |
| `finds/` | 12 pairs | love/mermaid/frost/moonlight/dream/dragon/galaxy/golden/rainbow/wild (`PotionKind` order) + rainbowUnicorn/floatingUnicorn |
| `code/` | 20 pairs | eye_open/closed/happy/sparkle/wince, mouth_smile/grin/o/wavy, cheeks, bubble, sparkle, heart, flame, moon, drop, snowflake, rainbowArc, cloud, cork |
| `backdrop/` | 3 PNG + JSON | room-arches (2048x1668 day), room-arches-night (moonlit), plate-potionlab-periwinkle, composition.json |
| `sheets/` | 15 PNG | creatures-cauldron / ingredients / bottles / tools / finds / code / pages on cream + periwinkle wash, placement-proof-room — visual reference and acceptance comparison |

Queue accounting (33/33 repo-exact surfaces): creatures 4 +
ingredients 8 + bottles 7 + cauldron/room 2 + finds 12. Extras beyond
queue: 9 tools, 20 code shapes, moonlit backdrop variant. Not staged
(coordinator retains, ask if truly needed): raw generation
pages/prompts (8 units), production scripts, rejected fillers
(moon/corks/funnel). Everything needed to wire is in this folder plus
the repo.

SVG notes: creature/ingredient/bottle/tool SVGs are vtracer output
(grouped parts by fill in paint order); finds/code are authored code
shapes. Reuse the existing converter helpers
(`dressup_flat.load_svg`, `parse_path`, `ellipse_subs`,
`transform_subs`, `emit_path`, `make_parts`;
`bakery_flat.load_svg`/`sample_cover`) — the bundled manifest must
contain only M/C/Z path data `StorybookPathParser` can parse, with
stroke width/opacity preserved. Preserve paint order exactly; never
sort or regroup parts (tinting depends on fill-grouped parts). PNGs
are for cover-color sampling and sheet rendering, not for shipping
(except the backdrop plates). Pin repo geometry from the code (below),
not from manifest anchors alone.

## Target architecture (mirror Bakery/Spa/PetVet)

1. Converter `tools/storybook/potionlab_flat.py` with `build` /
   `validate` / `sheet` subcommands like `spa_flat.py`:
   `build --potionlab tools/storybook/staging/potionlab --out-manifest App/Resources/Games/Storybook/storybook-potionlab.json --out-plate-dir App/Resources/Games/Storybook`.
   Geometry lives in Swift (`PotionGeometry`), so the converter pins
   the Swift values below in a table and the Swift runtime asserts
   them in validation. Emits one bundled manifest (schema
   `glimmie.storybook-potionlab.v1`) plus day/night plates next to it.
2. Runtime `App/Sources/Games/PotionLab/PotionLabFlat.swift`:
   decodable manifest, `validationErrors()` mirroring the converter,
   paths parsed once at load, plates cached, `isAvailable`, draw
   entry points returning `Bool` (false = caller paints old art).
   Load via `GameFiles.url("storybook-potionlab", "json", game: "Storybook")`.
3. Wire call sites behind the flat check with old-art fallback.
   Expected shape: `PotionPaint.drawStage` (room plate day/night,
   cauldron, tools, stand), `drawCreature` (+ head overlays /
   expression swap), ingredient dock + held/air pieces, bottle
   painter (stand + finds), tile/finds entry points try flat first;
   sim/geometry/hit-testing untouched.
4. Tests `Tests/PotionLabFlatTests.swift` (below) + a PotionLab
   section in `tools/storybook/README.md` with the exact commands.
5. `sheet` renders: room day + moonlit at game size, cauldron with
   liquid levels + burner states, all 4 creatures x expression states
   on the cushion, every ingredient in dock + held, every bottle
   shape x fill levels/tints on the stand, tools in place, tile,
   finds x12 — eyeball against `sheets/` (incl. placement-proof-room,
   periwinkle wash) before declaring done.

Manifest item shape: follow Bakery (`category`, `coverage`, `art`,
`artRect`, `repo`, `fit`, `anchor`, `parts[]` with
`d/fill/stroke/strokeWidth/opacity/bbox/tintRole?/clip?`) plus
whatever PotionLab needs pinned: `PotionGeometry` points, bottle
mouth/bottom/cork, creature feet/scale, plates. Pin repo values in
the manifest and assert them in Swift validation, like Bakery pins
palette/meta.

## The creature/cauldron/bottle problem (read first; this is the hard part)

- **Creatures**: staged creatures have baked eyes/mouths. Live
  expression state (calm/blink/happy/sparkle/open_mouth/ouch) must
  swap via the staged `code/` eye/mouth/cheeks shapes seated exactly
  on the face — never double-draw features over baked ones, never
  floating beside the head. Mask/cover the baked features cleanly or
  prove on the sheet that the swap reads as one face. Feet anchor
  (185,567) scale 0.34 ON the cushion (185,572): no floating, no
  sinking, transformation effects (bubbleFloat/rainbow/dragonFire/
  frostCrown/sleepyCloud/love/galaxy/moonlight/golden/mermaid/wild)
  attached to the body, back/front effect layer order deliberate.
  Any face/head change needs sample sheets first and Rico's visual
  approval before merge (coordinator gate) — tests alone never
  approve a face.
- **Cauldron**: staged interior is opaque pale wash. The live liquid
  sim (level, color mix, bubbles, glitter) must draw over / mask the
  interior so level and color read truthfully inside the glass;
  rim/neck geometry (center (540,432) r 138, neck 88, rimY 250) is
  the anchor — liquid surface must meet the glass walls, never float
  or clip through. Paddle gripped with working end IN the liquid,
  burner flame under the cauldron, dial/valve/basin at their repo
  points with live state (heat level, drain).
- **Bottles**: staged liquid is a baked fill level with tintable
  region. Live fill (0...1), potion color/kind tint, sparkle, cork
  must be code-driven (clip + tintRole) at bottle-local mouth -62 /
  bottom 58 / cork -78; bottles bottom-anchor on stand shelves
  (slots/shelves in inventory) and in finds at scale 0.74 — never
  floating above the shelf. Rainbow/wild bands are code FX.
- **Ingredients**: dock icons, held piece at the finger, dropped/air
  pieces falling into the cauldron mouth — gripped/planted with
  contact, splash landing in the liquid, never floating beside the
  hand or cauldron.

Normalization: contain-fit each single into its pinned repo rect,
bottom-anchored for creatures/bottles/cauldron/tools on their
surfaces, center-anchored for ingredients/code shapes. Call-site
scales stay as-is everywhere; only the art inside painters changes.

## Repo geometry (pin these; do not re-derive from art)

- `PotionGeometry`: cauldron (540,432) r 138 neck 88 rimY 250 glass 8;
  creature feet (185,567) scale 0.34, cushion (185,572); tableY 620,
  burner (540,604), dial (398,610) r 28, valve (668,570), basin
  (694,590,48x32), bottleFill (704,300); stand slots (824,404),
  (924,404), (794,536), (874,536), (954,536), shelves 446/578, bottle
  scale 0.72; dock pitch 94 at `GameChromeLayout.dockY`; design
  1024x834. Full table in `inventory.md`.
- Enums/orders: see `inventory.md` (LabCreature/PIngredient/
  PBottleShape/PotionKind/PMagic/TransformationEffect/BurnerLevel/
  finds/PotionSFX, all repo-exact).
- Finds stickers centered (pin from `PotionFind.drawPotion` /
  `drawUnicorn`); tile icon geometry pin from `PotionTileIcon`.
- Backdrop plates: room-arches + room-arches-night 2048x1668 (design
  1024x834, Periwinkle wash `#E3E8F8`), scale-to-fill full-bleed
  behind the stage (crop, do not letterbox). Day/moonlit state
  (`lightsOn`/`moonlit`) picks the plate; fairy lights/ambient light
  stay code layers above per composition paint order.

## Paint order (preserve exactly)

Backdrop plate (day/night) -> arch windows/fairy lights -> cushion +
creature back effects -> creature -> creature front effects ->
tasting stand + bottles -> cauldron back glass -> liquid -> cauldron
front glass/rim -> paddle/held ingredient -> particles (bubbles,
glitter, drops, sparkles) -> dock/tile/finds in old boxes, centered.
Match `PotionPaint.drawStage` order where it differs; prove on sheet.

## Tint and state rules

- Creature/ingredient/tool singles keep traced/authored colors; do
  not recolor by old candy hexes. `tintRole` only for: bottle liquid
  (live potion color), cauldron liquid surface accents, finds bottle
  tints (hue-rotated Sunlit family in staged art — keep staged, do
  not re-tint to candy), code FX shapes.
- State colors stay exactly as selected where they are player state:
  liquid mix color, bottle contents, creature choice, heat, moonlit.
  Only the painter/art changes. Recolor code FX only where a hex is
  near-black or candy-family, and note it.
- State that must survive flat art: bottles on stand, liquid
  volume/color/doses, ingredients count, creature + wish, mix
  progress, heat, lights/moonlit, made count, sticker unlocks.
- Reduce Motion / pause: animation is sim-driven; do not add new
  idle animation. Blink/bob/particle timings unchanged.

## Fallback requirement

- If `storybook-potionlab.json` is missing/invalid, either plate is
  missing, or validation fails: every PotionLab surface (room,
  cauldron, creatures, ingredients, bottles, tools, dock, tile,
  finds) falls back wholesale to current art. No half-flat states:
  e.g. flat room with watercolor dragon, or flat creature with candy
  cauldron, is a bug.
- Per-item fallback only inside a valid manifest is not acceptable
  for coverage items; validation must guarantee all coverage ids
  exist, so a missing item means the whole system is unavailable.
  Extras (surplus code shapes, raw periwinkle plate if room plates
  ship) may be unused — list them in the README.
- Test seam like Bakery: `init?(validating:)` so tests can prove
  invalid manifests are rejected.

## Save-key / gameplay preservation (do not change)

- Save: game id `potionlab`, file `potionlab.json` via `GameStorage`;
  `PotionSave` CodingKeys exactly: bottles, nextID, volume, pr, pg,
  pb, pa, doses, lightsOn, heat, made, ingredients, creature,
  moonlit, creatureWish, mixProgress. Old saves decode; do not add
  or rename keys.
- Ids: `LabCreature`, `PIngredient`, `PBottleShape`, `PotionKind`,
  `PMagic`, `TransformationEffect`, `BurnerLevel`, finds ids,
  `PotionSFX` (29) raw values, game id `potionlab`, sound names.
- Rules: mixing/doses, transformation earning, coins, sounds,
  sticker earning (`PotionFind` ids via StickerBook).
- If you must touch sim logic files at all, justify it; expected diff
  there is painter-only or zero.

## Known defects and gaps (accepted; do not block on, do not silently "fix" by redraw)

- Baked creature eyes/mouths need code-shape swaps (above); dragon
  horizontal oval eyes, frog eye-bumps read as ears, unicorn mane
  small — prove cute at game size on the sheet, report if uncanny.
- Cauldron pale/low-contrast on wash, heart gem small, interior
  opaque (liquid masking at wiring, above). Bottle liquid baked
  level + per-shape color variance (clip/tint at wiring).
- bubbleBerry shows 4 berries; cushion domed vs flat repo cushion;
  stand back board top-only; valve wheel ship-like; backdrop patch
  seam faint x~545. Finds tints hue-rotated, rainbow bands code FX.
- Placement proof is compositional, not repo-exact layout.
- No faces on objects/tools (correct); creatures navy oval eyes +
  single catch-dot, no lashes/sclera/anime. Near-black fraction 0.0
  on all sliced assets per manifest; no text/watercolor/gloss.

## Tests to add (`Tests/PotionLabFlatTests.swift`, mirror Bakery/SpaFlatTests)

- Manifest loads + validates; schema id; coverage sets exactly:
  creatures 4 (`LabCreature.allCases` order), ingredients 8
  (`PIngredient.allCases`), bottles 7 (`PBottleShape.allCases`),
  cauldron 1, tools 9, code shapes 20, finds 12 (10 kinds +
  rainbowUnicorn/floatingUnicorn); plates exactly {room-arches,
  room-arches-night} and images resolve.
- Geometry pinned: cauldron center/radius/neck/rim, creature
  feet/scale, stand slots/shelves, dial/valve/basin, bottle
  mouth/bottom/cork, tile.
- Every part: non-empty, path parses (`StorybookPathParser`), no
  near-black fill/stroke (`Color.isNearBlack(storybookHex:)`),
  anchor/fit/clip values sane; tintRole parts present for bottle
  liquid.
- Fallback: invalid manifest (bad schema, missing coverage id,
  missing plate) rejected by `init?(validating:)`; `isAvailable`
  true with bundled assets.
- Save/gameplay untouched: existing `PotionLabTests` all pass
  unmodified (do not edit them to make flat pass; if one must
  change, flag it).
- Render smoke (ImageRenderer, like Bakery): room day + moonlit,
  cauldron liquid states, 4 creatures x expressions, dock, bottles
  x shapes/fills on stand, tile, every find — non-nil images. Assert
  `isAvailable` first so smoke cannot silently pass on fallback.

## Acceptance criteria

1. Converter build/validate/sheet run clean from a fresh checkout of
   the branch; bundled manifest + plates committed; README section
   added (including unused-extras list and creature-expression,
   cauldron-liquid, bottle-fill decisions).
2. All PotionLab surfaces draw flat art: room day/night, cauldron,
   creatures, ingredients, bottles, tools, dock, tile, sticker-book
   finds. No old candy/watercolor art visible when flat is available
   (code FX in storybook palette excepted).
3. Creature fit/expressions, cauldron liquid masking, bottle
   fill/seating, held-ingredient grip read correctly on the sheet at
   game size.
4. Geometry unchanged: cauldron/creature/stand/dock/tile land where
   they did before.
5. Fallback proven by tests; old saves decode; `PotionLabTests`
   green unmodified; full test suite green — report EXACT counts
   (passed/failed/total) and the exact test command, never
   approximations.
6. No near-black, no candy residue in new art paths (selected state
   colors excepted); palette matches
   `docs/art/glimmie-storybook-design.md` (Periwinkle chapter).
7. Diff scoped to PotionLab + converter + bundled assets + tests +
   README. Staging folder untouched unless coordinator asks to drop it.

## Coordinator verification (what will be run on your branch)

Independent full test suite + converter validate/sheet re-run, sheet
vs `sheets/` visual comparison (creatures/expressions, cauldron,
bottles, room day/night), fallback spot check, save-compat check,
diff-scope audit, then merge + release by the coordinator only.
Report back: model (GPT-6.3 Astra High), commits pushed with hashes,
files changed, exact test command + counts, visual sheet paths, any
asset defect beyond the known list, and anything you could not access
or had to assume. Then STOP — do not merge/release/PR.

## Quality bar (Rico verdict Dec 12 12:07 HST — non-negotiable)

Shipped surfaces were judged cheap: clothes floating, wings behind
the head, weird hands, Bakery cheap. A separate refinement lane owns
fixing shipped games; THIS lane must not ship the same defects:

- **Anchor/fit quality bar**: every sprite sits ON its anchor with no
  floating, sinking, or offset — creature feet on the cushion, eyes/
  mouth seated on the face, liquid meeting cauldron glass, bottles
  standing on shelves, held ingredient gripped with contact, paddle
  in the liquid. Layer order (behind/in-front of cauldron/creature/
  stand) must be deliberate and proven on the sheet.
- **Toddler 4/5 cute**: target user is 4-5 years old. Big readable
  shapes, soft round big-eyed cute creature faces, no uncanny/cheap
  reads at game size. If it reads cheap, cluttered, or off-model at
  actual game size, it is not done — report with sheet instead of
  shipping.
- **Sample sheets before merge**: for any character/hand change
  (creature face/expressions, held-item grip), the visual proof sheet
  (game-size room composites, not just isolated sprites on cream) is
  a merge gate — coordinator reviews sheets and Rico approves
  face/head samples before merge; do not call the lane done without
  them.
