# Spa flat wiring brief — astra/spa-flat

Staged Dec 12, 2026 by the Muse coordinator for Dot/GPT-6.3 Astra High
(primary executor). **Queue: Spa is AFTER Garden, Aquarium, and Salon**
(`astra/garden-flat`, `astra/aquarium-flat`, `astra/salon-flat`;
Fairies/PetVet/face/chrome already merged). Do not start, push, or open
anything until the coordinator signals Spa's turn and confirms the branch
base — earlier wiring may land first and move shared helpers. This folder
is staging only: nothing here is in the app build. `project.yml` builds
`App/Sources`, `App/Resources/Games`, `App/Resources/Sounds`,
`App/Resources/Fonts`, `App/Resources/Assets.xcassets`, and `Tests` — so
`tools/storybook/staging/spa/` cannot affect the app until you wire it.

Repo state at staging: `origin/main`
`d782279467e6fb0802a6fb1e780c11280da974bf` (v1.0.374) verified read-only via
SSH mothership-wsl Dec 12. Spa sources (`SpaSim/SpaPaint/SpaGame/SpaFinds`,
`Tests/SpaTests.swift`) inventoried in `inventory.md` next to this brief —
re-verify geometry/enums against your branch base before pinning; if a value
below disagrees with the code, the code wins and the converter must fail
loudly, not silently pick one.

## Branch rules (non-negotiable)

- Work only on `astra/spa-flat`, and only after the coordinator signal.
  Never commit to `main`, never merge, never tag, never release, never
  open/merge a PR unless the coordinator tells you to. The coordinator
  reviews, verifies tests independently, merges, and releases.
- Executor model: GPT-6.3 Astra High (Dot / Work surface). Report the model
  you actually ran in your final report. Do not settle for a lower
  model/thread; if 6.3 High is unavailable, stop and report.
- PR-ready commits: small, titled, each leaving the tree buildable.
  Suggested split: (1) converter + bundled manifest/plate, (2) runtime +
  call-site wiring, (3) tests + README. Do not squash the staging commit
  away; the coordinator may ask you to drop `tools/storybook/staging/spa/`
  in a final commit once the bundled manifest exists — only on coordinator
  say-so.
- Do not touch other games, chrome, or shared systems except the minimal
  shared helpers Spa needs. The girl is the shared DressUp girl: never
  change shared girl/face art, DressUp look decoding, or `storybook-girl`
  assets for Spa; keep DressUp/Tidy/Bakery/PetVet/Fairies/Garden/Aquarium/
  Salon behavior identical. If a shared helper must change, say why in the
  commit message.
- Design source of truth: `docs/art/glimmie-storybook-design.md` (Bubble
  Spa chapter: Heeler Sky `#74B3E0`, wash `#DCEEFB`; story navy `#2E4057`,
  zero black ink, two-plane shading). Pipeline contract:
  `tools/storybook/README.md`. Shipped patterns to mirror:
  `tools/storybook/bakery_flat.py` + `App/Sources/Games/Bakery/BakeryFlat.swift`
  (tintRole, plates, fallback, sheet), `tools/storybook/petvet_flat.py` +
  PetVet runtime (most recent; staging-source converter), `tidy_flat.py` +
  `TidyFlat.swift` (plates + front-layer clip splits — tub front/water),
  `dressup_flat.py` + `DressUpFlat.swift`, `fairies_flat.py`
  (character-adjacent fit/mask lessons).

## Goal

Replace Spa's drawn candy-vector art with the staged Sunlit Storybook flat
art on every surface, changing only what things are drawn with:

- Backdrop plate, wall shelf/mirror, tub back/front + claw feet + faucet,
  girl expressions/overlays (mask, cucumbers, sheep towel, foam), water/
  foam/bubble/steam code shapes, 5 toys, 7 bath bombs (+ base), 4 masks,
  9 tools, drawer tile icon, category dock/trays, wish bubble, 8 finds
  stickers.
- Gameplay, ids, geometry, anchors, hit areas, save file, sounds, coins,
  sticker unlocks, treasure hook byte-identical in behavior. Water volume/
  warmth/soap/foam columns, mask coverage grid, toy/bomb physics, wishes
  are sim state — only the painter changes.
- Wholesale fallback to the current art (legacy atlas + painters) if the
  flat manifest or plate is missing/invalid (Bakery/Tidy/DressUp/PetVet/
  Fairies pattern). No half-flat states.

Non-goals: no new toys/bombs/masks/tools/wishes, no gameplay or balance
changes, no chrome/SF-symbol work, no regenerating art, no replacing the
girl's identity/look. If an asset is defective beyond the known list below,
report it to the coordinator instead of redrawing it.

## What is staged here

`manifest.json` is the production manifest verbatim (54 assets, per-asset
anchor/size/fills/parts/QA, plus `coverage`, `repo_reference` geometry/
tints/dock ids, `paint_order_global`). `LOG.md` is the production log,
`inventory.md` the repo-exact inventory, `slice-trace-report.json` the
slice/trace provenance. Asset folders hold transparent PNG + traced SVG
pairs unless noted:

| Folder | Count | Contents |
|---|---|---|
| `hero/` | 8 pairs | girl-spa-{happy,zen,surprised,sneeze,giggle,cozy}, overlay-cucumbers-on-eyes, spa-swimsuit |
| `backdrop/` | 1 PNG | plate-spa-sky (1536x1152) |
| `tub/` | 6 pairs | tub-back, tub-front, claw-foot, faucet, mirror, wall-shelf |
| `toys/` | 5 pairs + JSON | toy-duck/boat/whale/turtle/goldenDuck (`ToyKind` order), golden-record.json |
| `bombs/` | 8 pairs | bomb-rose/sunshine/ocean/mint/galaxy/rainbow/yuzu (`BombKind` order) + bomb-base |
| `masks/` | 4 pairs | mask-cucumber/strawberry/honey/blueberry (`MaskKind` order, faceless) |
| `tools/` | 9 pairs | tool-soap/sponge/shower/cucumbers/towel/sheepTowel/mist/wand/mask |
| `code/` | 5 pairs + JSON | water-surface, bubble-cluster, foam-cluster, steam-curl, sparkle, code-records.json |
| `finds/` | 8 pairs | find-rainbowBath/bubbleCrown/sneezeGiggle/cucumberZen/strawberryMask/whaleFountain/starPopper/cozyWrap (`SpaFind` order) |
| `sheets/` | 5 PNG | spa-items cream + sky wash, hero expressions, code-qa, placement-proof — visual reference and acceptance comparison |

Queue accounting (41/41): girl 1 + backdrop 1 + tub 6 + toys 5 + bombs 7 +
masks 4 + tools 9 + finds 8. Extras beyond queue: 6 expressions, cucumber
overlay, swimsuit, bomb-base, 5 code shapes. Tint-only surfaces with no
sprite, by design: sponge/foam tints x4, mask tints x4, water/foam tint
state, bomb fizz/dissolve states — state colors drawn per tint rules below.

Not staged (coordinator retains, ask if truly needed): raw generation
pages/prompts (2 units), production scripts, rejected face-bleed mask cells
(replaced by authored faceless masks). Everything needed to wire is in this
folder plus the repo.

SVG notes: toy/mask/tool/bomb-base SVGs are vtracer output (grouped parts
by fill in paint order, relative path commands, width/height = PNG size, no
viewBox); hero/tub/bombs/finds/code are authored code shapes. Reuse the
existing converter helpers (`dressup_flat.load_svg`, `parse_path`,
`ellipse_subs`, `transform_subs`, `emit_path`, `make_parts`;
`bakery_flat.load_svg`/`sample_cover`) — the bundled manifest must contain
only M/C/Z path data `StorybookPathParser` can parse, with stroke
width/opacity preserved. Preserve paint order exactly; never sort or
regroup parts (bomb/mask/foam tinting depends on fill-grouped parts). PNGs
are for cover-color sampling and sheet rendering, not for shipping (except
the backdrop plate). Pin repo geometry from the code (below), not from
manifest anchors alone.

## Target architecture (mirror Bakery/PetVet/Fairies)

1. Converter `tools/storybook/spa_flat.py` with `build` / `validate` /
   `sheet` subcommands like `petvet_flat.py`:
   `build --spa tools/storybook/staging/spa --out-manifest App/Resources/Games/Storybook/storybook-spa.json --out-plate-dir App/Resources/Games/Storybook`.
   Spa geometry lives in Swift (`SGeo`, kind half sizes, dock ids), so the
   converter pins the Swift values below in a table and the Swift runtime
   asserts them in validation. It reads the staged SVGs/PNGs +
   `manifest.json` and emits one bundled manifest (schema
   `glimmie.storybook-spa.v1`) plus the sky plate next to it.
2. Runtime `App/Sources/Games/Spa/SpaFlat.swift`: decodable manifest,
   `validationErrors()` mirroring the converter, paths parsed once at load,
   plate image cached, `isAvailable`, draw entry points returning `Bool`
   (false = caller paints old art). Load via
   `GameFiles.url("storybook-spa", "json", game: "Storybook")`.
3. Wire call sites (below) behind the flat check with old-art fallback.
   Expected shape: `SpaPainter` (backdrop/shelf/mirror/tub/girl/water/foam/
   mask), `ThingPainter` (toys/bombs), `ToolPainter` (held + dock),
   finds/tile/wish entry points try flat first; sim/geometry/hit-testing
   untouched.
4. Tests `Tests/SpaFlatTests.swift` (below) + a Spa section in
   `tools/storybook/README.md` with the exact commands.
5. `sheet` renders: full tub composites (empty/full water, foam, girl
   expressions x6, mask x4 coverage, cucumbers, sheep towel, cozy wrap),
   every toy/bomb floating + held + submerged, every tool dock + held,
   category trays, wish bubble, tile, finds x8 — eyeball against `sheets/`
   (incl. placement-proof, sky wash) before declaring done.

Manifest item shape: follow Bakery (`category`, `coverage`, `art`,
`artRect`, `repo`, `fit`, `anchor`, `parts[]` with
`d/fill/stroke/strokeWidth/opacity/bbox/tintRole?/clip?`) plus whatever
Spa needs pinned: SGeo points, toy half sizes, bomb/mask/foam tint tables,
dock ids, plate. Pin repo values in the manifest and assert them in Swift
validation, like Bakery pins palette/meta.

## The character/tub problem (read first; this is the hard part)

- **Identity**: the live girl is the saved DressUp `Look` (shared girl,
  face-redesign approved) seated at the left tub end (dollScale 0.78,
  chinY 408, lipY 448); tub-front + water occlude legs/dress hem so the
  standing pose reads seated. Staged `girl-spa-*` are feature swaps on the
  identical body — wire expressions as swaps/overlays aligned to the live
  face (eyes (238,326)/(362,326), nose (300,362), mouth (300,388) in doll
  coords), never double-draw eyes/mouth over baked/live features, and never
  swap the live face/head/skin wholesale. Any face/head/hand-adjacent
  change needs sample sheets first and Rico's visual approval before merge
  (coordinator gate) — tests alone never approve a face.
- **Face overlays fit**: mask coverage grid (20x16 over maskRect
  158,196,284x232) paints flat mask art clipped to covered cells only —
  mask must sit ON the face, never floating beside/behind the head, and
  must not cover eyes unless the sim state does. Cucumbers on eyes,
  sheep-towel hat, cozy towel wrap, foam puffs (clamped to crown/cheeks/
  chin, never eyes) likewise anchored to the head/body and proven on the
  sheet at game size.
- **Tub depth**: tub-back behind girl, water/toys/bombs/foam between girl
  and tub-front, claw feet on floorY 678, faucet at handle (836,308)/
  spout (808,384) with stream landing in the water. Toys/bombs float ON
  the water surface at sim positions (bob/density/submerged tint), never
  floating above it or sinking through the tub front. Held tool gripped at
  the finger with working-end contact (shower stream, sponge scrub, wand
  pop) — never floating beside the hand.
- **Water/foam state**: volume/warmth/soap/foam columns, water/foam tint
  state, bubbles/steam/sparkles stay code-driven over flat shapes; flat
  water-surface/foam/bubble clusters must track the live surface height
  (lipY 448 / fullY 468 / tubBottom 624), not a baked level.

Normalization: contain-fit each single into its pinned repo rect (toy half
sizes, tub/mirror/shelf rects, dock slots), center-anchored for toys/bombs/
tools, bottom-anchored for tub/feet. Call-site scales stay as-is
everywhere; only the art inside painters changes.

## Repo geometry (pin these; do not re-derive from art)

- Stage 1024x834. `SGeo`: tub x 122...862, tubBottom 624, lipY 448, fullY
  468, floorY 678, water columns 148 x colW 5, handle (836,308), spout
  (808,384), plugRing (842,448), drain (802,618), mirror (528,108,220x224),
  wishBubbleCenter (446,168).
- Doll: scale 0.78, origin (48,75.4), body x 200...372, chinY 408; doll-
  coord head (300,290) rx140 ry134, eyes (238,326)/(362,326), nose
  (300,362), mouth (300,388), maskRect (158,196,284x232), mask grid 20x16.
- Toys: `ToyKind` order duck boat whale turtle goldenDuck; half sizes
  42x36 / 48x44 / 52x32 / 42x24 / 44x42; densities 0.42/0.32/0.50/0.62/0.40.
- Bombs: `BombKind` order rose sunshine ocean mint galaxy rainbow yuzu
  (yuzu treasure `spa/yuzuBomb`). Masks: `MaskKind` cucumber strawberry
  honey blueberry. Foam tints cloud/berry/lavender/mint. Categories fizz/
  wash/pamper/toys; dock ids bomb_<kind>, soap, sponge_<FoamTint>, shower,
  mask_<kind>, cucumbers, towel, sheepTowel, mist, toy_<kind>, wand.
- Finds stickers centered in 100x100 (pin from `SpaFind.drawSticker`).
  Tile icon geometry pin from `SpaGame` tile code.
- Backdrop plate: plate-spa-sky 1536x1152 (Heeler Sky wash `#DCEEFB`
  chapter), scale-to-fill full-bleed behind the stage (crop, do not
  letterbox). Mirror fog, steam, night/warmth tints stay code overlays —
  prove readability on the sheet; if the plate fights a state, keep code
  backdrop for that state in storybook palette and list it.

## Paint order (preserve exactly)

Backdrop plate -> wall-shelf/mirror -> tub-back -> girl (+mask/cucumber/
sheep/foam overlays) -> water-surface -> toys/bombs in water -> foam/
bubble clusters -> tub-front -> claw-feet -> faucet -> held tool; steam/
drops/hearts/pops/hints per `SpaPainter.draw`. Wish bubble, category dock/
trays, tile, finds: flat art in old boxes, centered.

## Tint and state rules

- Toy/tub/tool singles keep traced/authored colors; do not recolor by old
  candy hexes. `tintRole` only for: bomb body (chapter tint values per
  manifest `bomb_tints_repo` note — delivered fills are Sunlit equivalents,
  tint in code to chapter values, never exact candy hexes), mask body,
  sponge/foam tint, sheep-towel tint, water/foam tint state.
- State colors stay exactly as saved/selected where they are player state:
  waterTint/foamTint hex+alpha, sheepTowelTint, mask kind/coverage,
  selected category, active wish. Only the painter/art changes. Recolor
  code FX (bubbles, steam, sparkles, hearts, drops) only where a hex is
  near-black or candy-family, and note it; staged code shapes may replace
  Spa-local FX where geometry matches.
- State that must survive flat art: water vol/warm/soap/foam, drain/fill,
  bomb fizz/shrink/dissolve + water dye, toy float/dive, mask coverage,
  cucumbers/sheep/cozy, wishes + completion, stars popped, hints/drag.
- Reduce Motion / pause: animation is sim-driven; do not add new idle
  animation. Bob/blink timings unchanged.

## Fallback requirement

- If `storybook-spa.json` is missing/invalid, the plate is missing, or
  validation fails: every Spa surface (backdrop, tub, girl overlays, water,
  toys, bombs, masks, tools, dock/trays, tile, wish, finds) falls back
  wholesale to current art. No half-flat states: e.g. flat tub with candy
  toys, or flat girl overlays with candy masks, is a bug.
- Per-item fallback only inside a valid manifest is not acceptable for
  coverage items; validation must guarantee all coverage ids exist, so a
  missing item means the whole system is unavailable. Extras (swimsuit,
  bomb-base if unused, surplus code shapes) may be unused, like Bakery
  extras — list them in the README.
- Test seam like Bakery: `init?(validating:)` so tests can prove invalid
  manifests are rejected.

## Save-key / gameplay preservation (do not change)

- Save: game id `spa`, file `spa.json` via `GameStorage`; `SpaSave`
  CodingKeys exactly: vol, warm, soap, foam, toys, cucumbersOn,
  sheepTowelOn, sheepTowelTint, maskCov, maskKind, activeWish,
  wishCompletedCount, selectedCategory, waterTintHex, waterTintAlpha,
  foamTintHex, foamPuffs, starsPopped. Legacy `decodeIfPresent` defaults
  must keep working; old saves decode.
- Ids: `SpaCategory`, `BombKind`, `FoamTint`, `MaskKind`, `ToyKind`,
  `SpaWish`, `SpaFind`, `SpaSFX` (21) raw values, game id `spa`, treasure
  id `spa/yuzuBomb`, sound names, dock ids.
- Rules: water/foam/mask/toy/bomb sim, wishes, coins/stars, sounds.
- If you must touch `SpaSim.swift` logic at all, justify it; expected diff
  there is painter-only or zero.

## Known defects and gaps (accepted; do not block on, do not silently "fix" by redraw)

- Cream tub / cozyWrap / bubbleCrown read low-contrast on cream — correct
  on the sky backdrop; prove on sky wash + placement proof, not cream.
- Generated mask cells had eyes on the mask blobs (face-bleed) — rejected
  in production; staged masks are authored faceless. Do not add faces/eyes
  to masks, bombs, tub, or tools (animal toys keep navy oval eyes +
  catch-dot, correct).
- goldenDuck is a gold tint of toy-duck (golden-record.json); prove it
  reads distinct from duck at game size in water + tray. Bomb shade plane
  is an inner crescent by design. Faucet/mirror/shelf are authored shapes —
  prove faucet stream alignment and mirror fog read on sheet.
- No flat hand staged: held-tool grip is finger-anchored code presentation;
  prove grip/contact on sheet (sample-before-merge gate). Swimsuit flat-lay
  is an optional garment extra — wire only if a surface already shows it,
  else list unused.
- Near-black fraction 0.0 on sliced assets per manifest; no text/gradients/
  watercolor/gloss in staged art.

## Tests to add (`Tests/SpaFlatTests.swift`, mirror Bakery/PetVet/FairiesFlatTests)

- Manifest loads + validates; schema id; coverage sets exactly: hero
  expressions 6, tub 6, toys 5 (`ToyKind.allCases` order), bombs 7
  (`BombKind.allCases`) + base, masks 4 (`MaskKind.allCases`), tools 9,
  code shapes 5, finds 8 (`SpaFind.allCases`), foam/mask/bomb tint tables;
  plate exactly {sky} and image resolves.
- Geometry pinned: stage [1024,834], SGeo tub/lip/full/floor/handle/spout/
  mirror/wish, doll scale/origin/head/maskRect, toy half sizes, tile.
- Every part: non-empty, path parses (`StorybookPathParser`), no near-black
  fill/stroke (`Color.isNearBlack(storybookHex:)`), anchor/fit/clip values
  sane; tintRole parts present for bombs/masks/sponge/sheep.
- Fallback: invalid manifest (bad schema, missing coverage id, missing
  plate) rejected by `init?(validating:)`; `SpaFlat.isAvailable` true with
  bundled assets.
- Save/gameplay untouched: existing `SpaTests` all pass unmodified (do not
  edit them to make flat pass; if one must change, flag it).
- Render smoke (ImageRenderer, like Bakery): tub composites empty/full,
  girl expressions + mask/cucumber/sheep/cozy, every toy/bomb, every tool
  held, dock/trays, wish, tile, every find — non-nil images. Assert
  `SpaFlat.isAvailable` first so smoke cannot silently pass on fallback.

## Acceptance criteria

1. Converter build/validate/sheet run clean from a fresh checkout of the
   branch; bundled manifest + plate committed; README section added
   (including unused-extras list and expression-swap, mask-clip, water-
   surface, held-tool decisions).
2. All Spa surfaces draw flat art: backdrop, shelf/mirror, tub, girl
   overlays, water/foam, toys, bombs, masks, tools, dock/trays, wish,
   tile, sticker-book finds. No old candy-vector tub/toy/bomb/mask/tool/
   find visible when flat is available (live girl identity + code FX in
   storybook palette excepted).
3. Expression alignment, mask/cucumber/sheep/cozy fit, tub depth, toy/bomb
   float, held-tool grip read correctly on the sheet at game size.
4. Geometry unchanged: SGeo tub/water/floor, doll seat, toy sizes, dock,
   tile land where they did before.
5. Fallback proven by tests; old saves decode; `SpaTests` green
   unmodified; full test suite green — report EXACT counts
   (passed/failed/total) and the exact test command, never approximations.
6. No near-black, no candy residue in new art paths (saved/selected state
   colors excepted); palette matches `docs/art/glimmie-storybook-design.md`
   (Heeler Sky chapter).
7. Diff scoped to Spa + converter + bundled assets + tests + README.
   Staging folder untouched unless coordinator asks to drop it.

## Coordinator verification (what will be run on your branch)

Independent full test suite + converter validate/sheet re-run, sheet vs
`sheets/` visual comparison (tub composites, expressions/overlays, toys/
bombs in water, held tools), fallback spot check, save-compat check,
diff-scope audit, then merge + release by the coordinator only. Report
back: model (GPT-6.3 Astra High), commits pushed with hashes, files
changed, exact test command + counts, visual sheet paths, any asset defect
beyond the known list, and anything you could not access or had to assume.
Then STOP — do not merge/release/PR.

## Quality bar (Rico verdict Dec 12 12:07 HST — non-negotiable)

Shipped surfaces were judged cheap: clothes floating, wings behind the
head, weird hands, Bakery cheap. A separate refinement lane owns fixing
shipped games; THIS lane must not ship the same defects:

- **Anchor/fit quality bar**: every sprite sits ON its anchor with no
  floating, sinking, or offset — girl seated in the tub, mask/cucumbers/
  sheep/cozy on the face/head/body, claw feet on the floor, toys/bombs on
  the water, held tool gripped with contact. Any character-adjacent element
  must read as attached to the body, never floating beside or behind it;
  layer order (behind/in-front of head/body/tub-front) must be deliberate
  and proven on the sheet.
- **Toddler 4/5 cute**: target user is 4-5 years old. Big readable shapes,
  cute faces where faces belong, no uncanny/cheap reads at game size. If it
  reads cheap, cluttered, or off-model at actual game size, it is not
  done — report with sheet instead of shipping.
- **Sample sheets before merge**: for any character/hand change (face,
  head, expression swap, mask/overlay fit, held-tool grip), the visual
  proof sheet (game-size tub composites, not just isolated sprites on
  cream) is a merge gate — coordinator reviews sheets and Rico approves
  face/head samples before merge; do not call the lane done without them.
