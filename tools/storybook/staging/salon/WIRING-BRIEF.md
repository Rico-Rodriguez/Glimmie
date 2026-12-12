# Salon flat wiring brief — astra/salon-flat

Staged Dec 12, 2026 by the Muse coordinator for Dot/GPT-6.3 Astra High
(primary executor). **Queue: Salon is AFTER Garden and Aquarium**
(`astra/garden-flat`, `astra/aquarium-flat`; Fairies/PetVet/face/chrome
already merged). Do not start, push, or open anything until the coordinator
signals Salon's turn and confirms the branch base — Garden/Aquarium wiring
may land first and move shared helpers. This folder is staging only: nothing
here is in the app build. `project.yml` builds `App/Sources`,
`App/Resources/Games`, `App/Resources/Sounds`, `App/Resources/Fonts`,
`App/Resources/Assets.xcassets`, and `Tests` — so
`tools/storybook/staging/salon/` cannot affect the app until you wire it.

Repo state at staging: `origin/main`
`d782279467e6fb0802a6fb1e780c11280da974bf` (v1.0.374) verified read-only via
SSH mothership-wsl Dec 12. Salon sources (`SalonGame/SalonWorld/SalonHair/
SalonPaint/SalonArt/SalonStage/SalonFinds/SalonIllustrations`,
`Tests/SalonTests.swift`) inventoried in `inventory.md` next to this brief —
re-verify geometry/enums against your branch base before pinning; if a value
below disagrees with the code, the code wins and the converter must fail
loudly, not silently pick one.

## Branch rules (non-negotiable)

- Work only on `astra/salon-flat`, and only after the coordinator signal.
  Never commit to `main`, never merge, never tag, never release, never
  open/merge a PR unless the coordinator tells you to. The coordinator
  reviews, verifies tests independently, merges, and releases.
- Executor model: GPT-6.3 Astra High (Dot / Work surface). Report the model
  you actually ran in your final report. Do not settle for a lower
  model/thread; if 6.3 High is unavailable, stop and report.
- PR-ready commits: small, titled, each leaving the tree buildable.
  Suggested split: (1) converter + bundled manifest/plate, (2) runtime +
  call-site wiring, (3) tests + README. Do not squash the staging commit
  away; the coordinator may ask you to drop `tools/storybook/staging/salon/`
  in a final commit once the bundled manifest exists — only on coordinator
  say-so.
- Do not touch other games, chrome, or shared systems except the minimal
  shared helpers Salon needs. The client is the shared DressUp girl: never
  change shared girl/face art, DressUp look decoding, or `storybook-girl`
  assets for Salon; keep DressUp/Tidy/Bakery/PetVet/Fairies/Garden/Aquarium
  behavior identical. If a shared helper must change, say why in the commit
  message.
- Design source of truth: `docs/art/glimmie-storybook-design.md` (Salon
  chapter: Dusty Berry `#D4829C`, wash `#F6DEE6`; story navy `#2E4057`,
  zero black ink, two-plane shading). Pipeline contract:
  `tools/storybook/README.md`. Shipped patterns to mirror:
  `tools/storybook/bakery_flat.py` + `App/Sources/Games/Bakery/BakeryFlat.swift`
  (tintRole, plates, fallback, sheet), `tools/storybook/petvet_flat.py` +
  PetVet runtime (most recent; staging-source converter), `tidy_flat.py` +
  `TidyFlat.swift`, `dressup_flat.py` + `DressUpFlat.swift`,
  `fairies_flat.py` (character-adjacent fit/mask lessons).

## Goal

Replace Salon's drawn candy-vector / watercolor art with the staged Sunlit
Storybook flat art on every surface, changing only what things are drawn
with:

- Room (berry plate/wallpaper/wainscot/floor, pendant, vanity mirror,
  counter shelf, bottles), chair back/front/base, cape, flat strand-hair
  painter, 12 tools (+ star-dryer/scissor-half states), 15 clips/scrunchie,
  drawer tile icon, tool dock/trays (dye/glitter/clip trays), photo wall
  portraits, 6 finds stickers, FX/filler props where geometry matches.
- Gameplay, ids, geometry, anchors, hit areas, save files, sounds, coins,
  sticker unlocks byte-identical in behavior. The 70-lock Verlet strand sim,
  dye/glitter per-point color, curl/wet/tangle/gloss state, pony/braid/bun
  ties, yaw turn, foam/flakes, and cut pieces are sim state — only the
  painter changes (manifest `hair_strand_sim_replacement`).
- Wholesale fallback to the current art (legacy atlas + painters) if the
  flat manifest or plate is missing/invalid (Bakery/Tidy/DressUp/PetVet/
  Fairies pattern). No half-flat states.

Non-goals: no new tools/clips/finds, no gameplay or balance changes, no
chrome/SF-symbol work, no regenerating art, no replacing the client's
identity/look. If an asset is defective beyond the known list below, report
it to the coordinator instead of redrawing it.

## What is staged here

`manifest.json` is the production manifest verbatim (86 assets, per-asset
anchor/size/fills/parts/paint_order/QA, plus `coverage`,
`hair_strand_sim_replacement`, `dye_palette_sunlit`,
`tool_tip_anchors_100box`, `defects`). `LOG.md` is the production log,
`inventory.md` the repo-exact inventory, `slice-trace-report.json` the
slice/trace provenance. Asset folders hold transparent PNG + traced SVG
pairs unless noted:

| Folder | Count | Contents |
|---|---|---|
| `client/` | 16 pairs | client-hero, client-hero-hairref, client-head, client-skin, client-expr-* x6, features-* x6 (reference/fallback; live client stays the DressUp look) |
| `room/` | 7 pairs + 3 PNG | pendant, bottles-left/right, counter-ledge, vanity-mirror, wainscot, floor + wallpaper, wallpaper-tile, room-plate-berry |
| `backdrop/` | 6 PNG | plate-salon-berry, window-unit/shelf-arch/rug cutouts, floor-shadow, sunbeam-overlay |
| `chair/` | 3 pairs | chair-back, chair-front, chair-base |
| `tools/` | 24 pairs | tool-* x12 (`SalonTool` order) + tool-star-dryer, tool-scissor-half, fx-* x4, filler-* x6 |
| `clips/` | 15 pairs | clip-* x14 (`HairClip.Kind` order) + clip-scrunchie |
| `cape-hair/` | 12 pairs | cape, hair-texture, hair-back-mass, hair-fringe, hair-side-l/r, hair-lock-{dry,wet,curly,straight,tangled,glossy} |
| `finds/` | 6 pairs | find-firstCut/rainbowStylist/bubbleWash/updoArtist/sparkleCrown/salonStar (`SalonFind` order) |
| `sheets/` | 6 PNG | room-chair-client + tools-clips on berry/cream, raw-pages, placement-proof — visual reference and acceptance comparison |

Queue accounting (47/47): client 1 + room 8 + chair 3 + tools 12 + clips 15
+ cape/hair 2 + finds 6. Extras beyond queue: star-dryer, scissor-half,
client-skin, expressions/features x12, hair state locks x6, fx/filler x10,
backdrop cutouts. Tint-only surfaces with no sprite, by design: dye colors
x14 + rainbow + natural (per-point sim color, `dye_palette_sunlit`), cape
colors, clip tinted layers, glitter colors — state colors drawn exactly.

Not staged (coordinator retains, ask if truly needed): raw generation
pages/prompts (8 units), production scripts, rejected cells (duplicate
pearl, split royalDaenggi medallion). Everything needed to wire is in this
folder plus the repo.

SVG notes: tool/clip/room/chair SVGs are vtracer output (grouped parts by
fill in paint order, relative path commands, width/height = PNG size, no
viewBox); client/cape/hair/finds are authored code shapes. Reuse the
existing converter helpers (`dressup_flat.load_svg`, `parse_path`,
`ellipse_subs`, `transform_subs`, `emit_path`, `make_parts`;
`bakery_flat.load_svg`/`sample_cover`) — the bundled manifest must contain
only M/C/Z path data `StorybookPathParser` can parse, with stroke
width/opacity preserved. Preserve paint order exactly; never sort or
regroup parts (clip/cape/tool tinting depends on fill-grouped parts). PNGs
are for cover-color sampling and sheet rendering, not for shipping (except
the backdrop plate). Manifest anchors are bottom-center rest anchors — pin
repo geometry from the code (below), not from the manifest anchor field
alone. Tool tip anchors: manifest `tool_tip_anchors_100box` must match
`SalonTool.tip`; fail the build if they disagree.

## Target architecture (mirror Bakery/PetVet/Fairies)

1. Converter `tools/storybook/salon_flat.py` with `build` / `validate` /
   `sheet` subcommands like `petvet_flat.py`:
   `build --salon tools/storybook/staging/salon --out-manifest App/Resources/Games/Storybook/storybook-salon.json --out-plate-dir App/Resources/Games/Storybook`.
   Salon geometry lives in Swift (`SalonBody`, `SalonWorld`, `SalonTool.tip`,
   clip bounds), so the converter pins the Swift values below in a table and
   the Swift runtime asserts them in validation. It reads the staged
   SVGs/PNGs + `manifest.json` and emits one bundled manifest (schema
   `glimmie.storybook-salon.v1`) plus the berry plate next to it.
2. Runtime `App/Sources/Games/Salon/SalonFlat.swift`: decodable manifest,
   `validationErrors()` mirroring the converter, paths parsed once at load,
   plate image cached, `isAvailable`, draw entry points returning `Bool`
   (false = caller paints old art). Load via
   `GameFiles.url("storybook-salon", "json", game: "Storybook")`.
3. Wire call sites (below) behind the flat check with old-art fallback.
   Expected shape: `SalonRoom`, `SalonFurniture` (chair/cape),
   `HairPainter` (flat ribbons), `SalonToolArt`, `ClipPainter`, finds/tile/
   tray/portrait entry points try flat first; sim/geometry/hit-testing
   untouched.
4. Tests `Tests/SalonFlatTests.swift` (below) + a Salon section in
   `tools/storybook/README.md` with the exact commands.
5. `sheet` renders: room+chair+client composites (front/back/side yaw,
   cape colors), hair states (dry/wet/curly/straight/tangled/glossy, dye
   x14 + rainbow, pony/braid/bun, foam, glitter), every tool dock + held at
   finger with tip contact, every clip in hair + carried, trays, tile,
   photo-wall portrait, finds x6 — eyeball against `sheets/` (incl.
   placement-proof) before declaring done.

Manifest item shape: follow Bakery (`category`, `coverage`, `art`,
`artRect`, `repo`, `fit`, `anchor`, `parts[]` with
`d/fill/stroke/strokeWidth/opacity/bbox/tintRole?/clip?`) plus whatever
Salon needs pinned: tool tip anchors, clip bounds/tint roles, chair/cape/
head geometry, dye palette, plate. Pin repo values in the manifest and
assert them in Swift validation, like Bakery pins palette/meta.

## The character/hair problem (read first; this is the hard part)

- **Identity**: the live client is the saved DressUp `Look` (shared girl,
  face-redesign approved) seated in the chair. Staged `client-hero` etc.
  were authored pre-wiring in doll coords as reference/fallback. Do NOT
  swap the live face/head/skin for staged client art, and do not double-draw
  features over the live face. Flat Salon changes the room/chair/cape/hair
  painter/tools/clips around the same girl. Any face/head/hand-adjacent
  change needs sample sheets first and Rico's visual approval before merge
  (coordinator gate) — tests alone never approve a face.
- **Strand hair**: keep the sim exactly (70 locks, back/nape/side/fringe,
  physics, per-point dye/glitter, curl/wet/tangle/gloss, ties, yaw).
  Replace only the glaze: each lock draws as a flat two-plane ribbon (base
  fill = per-point color palette-snapped, shade plane 0.82x on the shadow
  side, cream gloss stripe only when gloss is high; no gradient/texture/
  gloss wash, no `hair-texture` glaze, no `client-skin` glaze). Wet =
  darker 0.82x + sky droplets, curly = spring ribbon, dye snaps to
  `dye_palette_sunlit`, rainbow = per-lock palette cycle, natural = DressUp
  hair palette. Saved per-point colors are state: draw them exactly (snap
  only the painter's shading, never rewrite save data). Locks must root on
  the scalp and frame the face with no floating, helmet cap, or see-through
  gaps at front/side/back yaw — prove all three yaws on the sheet.
- **Cape/chair fit**: cape sits ON the shoulders (capeTop piecewise,
  capeBottom 720), tintable primary/shade with cream collar fixed; chair-
  back behind hair, chair-front arms over cape sides when facing front,
  chair-base on the floor (floorY 752). Nothing floating, sinking, or
  offset; layer order deliberate and proven on the sheet.
- **Held tool / hand fit**: tools draw at the finger with tip contact
  (`SalonTool.tip`, scale 1.3, dryer/shower orientation rules, see-through
  over hair, scissors open/flash with scissor-half). The grip end must read
  held by the hand/finger, never floating beside it; tip must land where
  the old tip landed or wash/cut/dye visuals drift. Carried clips/scrunchie
  (scale k*1.15, FingerLift) and in-hair clips (strand/node anchor, tilt,
  holds-hair) must sit IN the hair at the saved anchor, tinted layer exact.
- **Expressions**: blink/laugh/surprised/wink/closed come from the live
  look/expression system; staged features-* are reference for palette/read
  only unless the coordinator approves a feature swap with samples.

Normalization: contain-fit each single into its pinned repo rect (room/
chair/tool/clip bounds from code), bottom-center anchored for rest props,
centered for icons/trays/finds. Call-site scales stay as-is everywhere;
only the art inside painters changes.

## Repo geometry (pin these; do not re-derive from art)

- Stage design height 834, art space 600 wide. `SalonWorld.k` 1.02, headY
  298, defaultCenterX 487. `SalonBody`: head center (300,287), rx 142,
  ry 137, floorY 752, capeBottom 720, bodyDepth 70, hairline
  (300+128s, 232+70|s|^3), capeTop 436 flat |x-300|<=34 then 0.6/2.4 slopes.
- Chair rect x115 y408 w370 h306, base 212,698,176x66 (re-verify in
  `SalonFurniture`; code wins). Legacy atlas designHeight 834, artBox
  600x660, canvas 1200x1200.
- Tools: `SalonTool` order comb shampoo shower towel dryer straightener
  curler scissors dye glitter grow clips; tips in code + manifest
  `tool_tip_anchors_100box` (must agree). Held scale 1.3 about tip;
  carried clip scale k*1.15.
- Clips: `HairClip.Kind` order bow flower star heart butterfly pearl daisy
  ribbon daenggi royalDaenggi pastelBow heartJewel leaf twig + scrunchie;
  bounds/tint roles in `ClipPainter` (pearl/daisy/royalDaenggi/leaf/twig
  base-only, rest tinted). Ties pony/braid/bun.
- Finds stickers centered in the old sticker box (pin from
  `SalonFind.stickers`). Tile icon geometry pin from `SalonGame` tile code.
- Backdrop plate: plate-salon-berry (berry wash `#F6DEE6` chapter), scale-
  to-fill full-bleed behind the stage (crop, do not letterbox). Room
  components (wallpaper/wainscot/floor/mirror/counter/bottles/pendant) must
  align to `SalonRoom` rects at floorY/center — if plate + components fight,
  keep code room in storybook palette for that surface and list it; half-
  broken is not acceptable, code fallback per-surface is.

## Paint order (preserve exactly)

Room backdrop -> floor shadow -> chair-base -> chair-back -> back/nape hair
-> client head/cape -> side/fringe hair -> clips/ties -> foam/flakes ->
chair-front arms over cape (front yaw) -> tie cues -> particles/bits ->
held tool/clip front (see-through over hair). Photo-wall portraits and tile
reuse the same portrait painter at their scales. Icons/trays: dock tools,
dye/glitter/clip trays, finds — flat art in old icon boxes, centered.

## Tint and state rules

- Room/chair/tool/clip singles keep traced colors; do not recolor by old
  candy hexes. `tintRole` only for: cape primary/shade, clip tinted layers,
  scrunchie, tool-dye bristles, dye/glitter tray swatches. Everything else
  informational.
- State colors stay exactly as saved/selected: per-point hair dye/glitter,
  cape color index, clip color index, dye/glitter selection, hat. Only the
  painter/art changes. Recolor code FX (foam, sparkles, drops, steam) only
  where a hex is near-black or candy-family, and note it; staged fx-* may
  replace Salon-local FX shapes where geometry matches.
- State that must survive flat art: strand physics/yaw/ties/clips-in-hair,
  wet/curl/tangle/gloss, foam/flakes, cut pieces + floor pile, dye/rainbow,
  grow, camera/photo wall (30), turn steps, hints/drag overlays.
- Reduce Motion / pause: animation is sim-driven; do not add new idle
  animation. Blink/hop timings unchanged.

## Fallback requirement

- If `storybook-salon.json` is missing/invalid, the plate is missing, or
  validation fails: every Salon surface (room, chair, cape, hair painter,
  tools, clips, tile, trays, portraits, finds) falls back wholesale to
  current art. No half-flat states: e.g. flat room with watercolor hair, or
  flat tools with candy clips, is a bug.
- Per-item fallback only inside a valid manifest is not acceptable for
  coverage items; validation must guarantee all coverage ids exist, so a
  missing item means the whole system is unavailable. Extras (fx/filler,
  backdrop cutouts, client reference art, surplus state locks) may be
  unused, like Bakery extras — list them in the README.
- Test seam like Bakery: `init?(validating:)` so tests can prove invalid
  manifests are rejected.

## Save-key / gameplay preservation (do not change)

- Save: game id `salon`, files `current.json` (`SalonVisit`: id, look,
  hair, cape, hat, saved) and `photos.json` (`[SalonVisit]`, max 30) via
  `GameStorage`; DressUp look read from game `dressup` `current.json`,
  never written. `HairSim.Save`: recipe, strands, clips, ties, flakes,
  layout (3), yaw; `HairRecipe`: seed, color, length, fringe, curl, tangle;
  `HairClip`: kind, color, strand, node, dx, dy, tilt, hx, hy. Legacy
  layout migration must keep working; old saves/photos decode and render.
- Ids: `SalonTool`, `HairClip.Kind`, `HairTie.Style`, `SalonFind`,
  `SalonSFX` (15) raw values, game id `salon`, sound names.
- Rules: strand sim, tool effects, dye/glitter/grow, clip/tie gathering,
  camera/photo wall, coins/stars, sounds.
- If you must touch `SalonHair.swift` / `SalonWorld.swift` sim logic at
  all, justify it; expected diff there is painter-only or zero.

## Known defects and gaps (accepted; do not block on, do not silently "fix" by redraw)

- counter-ledge is a thick perspective slab; repo fits it into a height-30
  shelf rect (stretch-flattens) — prove shelf read on sheet, report if it
  reads broken. bottles-left has 6 bottles (prompt 3), wide group, stretch-
  fits the repo rect. chair-base pole shortened in production, still
  stretch-fits 176x66. clip-pearl thin/small in cell (240x55) — scale up at
  wiring within clip bounds. cape shade plane hard vertical split (two-
  plane by design), one cape dot clipped at shade edge. tool-scissor-half
  cropped to a true half (one blade + ring) — scissors open/flash must not
  double-draw the full tool-scissors.
- client-hero-hairref fringe reads helmet-like — static fallback/reference
  only; strand sim is the primary hair, never ship the hairref as hair.
- No flat hand staged: held-tool grip is finger-anchored code presentation;
  prove grip/tip fit on sheet (sample-before-merge gate). No faces on
  tools/clips/room/chair (correct — do not add faces/eyes).
- Near-black fraction 0.0 on sliced assets per manifest; no text/gradients/
  watercolor/gloss in staged art.

## Tests to add (`Tests/SalonFlatTests.swift`, mirror Bakery/PetVet/FairiesFlatTests)

- Manifest loads + validates; schema id; coverage sets exactly: room 8,
  chair 3, tools 12 (`SalonTool.allCases` order) + star-dryer/scissor-half,
  clips 15 (`HairClip.Kind.allCases` + scrunchie), cape/hair, finds 6
  (`SalonFind.allCases`), dye palette x14; plate exactly {berry} and image
  resolves.
- Geometry pinned: stage/design height, SalonBody head/floor/cape, chair
  rect/base, tool tips (manifest == code), clip bounds, tile geometry.
- Every part: non-empty, path parses (`StorybookPathParser`), no near-black
  fill/stroke (`Color.isNearBlack(storybookHex:)`), anchor/fit/clip values
  sane; tintRole parts present for cape/clips/scrunchie/dye bristles.
- Fallback: invalid manifest (bad schema, missing coverage id, missing
  plate) rejected by `init?(validating:)`; `SalonFlat.isAvailable` true
  with bundled assets.
- Save/gameplay untouched: existing `SalonTests` all pass unmodified (do
  not edit them to make flat pass; if one must change, flag it).
- Render smoke (ImageRenderer, like Bakery): room+chair+client front/back/
  side, hair states + dye/rainbow + ties, every tool held, every clip in
  hair, trays, tile, portrait, every find — non-nil images. Assert
  `SalonFlat.isAvailable` first so smoke cannot silently pass on fallback.

## Acceptance criteria

1. Converter build/validate/sheet run clean from a fresh checkout of the
   branch; bundled manifest + plate committed; README section added
   (including unused-extras list and room/plate, hair-ribbon, held-tool
   decisions).
2. All Salon surfaces draw flat art: room, chair, cape, strand hair, tools,
   clips, dock/trays, tile, photo wall, sticker-book finds. No old candy-
   vector/watercolor room/chair/tool/clip/find visible when flat is
   available (live girl identity + code FX in storybook palette excepted).
3. Hair roots/framing, cape/chair fit, held-tool grip/tip, clip-in-hair
   anchors read correctly on the sheet at game size, all yaws/states.
4. Geometry unchanged: head/cape/floor, chair, tool tips, clip bounds,
   tile land where they did before.
5. Fallback proven by tests; old saves/photos decode; `SalonTests` green
   unmodified; full test suite green — report EXACT counts
   (passed/failed/total) and the exact test command, never approximations.
6. No near-black, no candy residue in new art paths (saved/selected state
   colors excepted); palette matches `docs/art/glimmie-storybook-design.md`
   (Dusty Berry chapter).
7. Diff scoped to Salon + converter + bundled assets + tests + README.
   Staging folder untouched unless coordinator asks to drop it.

## Coordinator verification (what will be run on your branch)

Independent full test suite + converter validate/sheet re-run, sheet vs
`sheets/` visual comparison (client/hair/cape/chair composites all yaws,
held tools, clips in hair), fallback spot check, save-compat check,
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
  floating, sinking, or offset — cape on shoulders, chair on floor, clips
  in hair, held tool gripped with tip contact, hair rooted on the scalp.
  Any character-adjacent element (cape, clip, scrunchie, hat, held tool)
  must read as attached to the body, never floating beside or behind it;
  layer order (behind/in-front of head/body) must be deliberate and proven
  on the sheet.
- **Toddler 4/5 cute**: target user is 4-5 years old. Big readable shapes,
  cute faces where faces belong, no uncanny/cheap reads at game size. If it
  reads cheap, cluttered, or off-model at actual game size, it is not
  done — report with sheet instead of shipping.
- **Sample sheets before merge**: for any character/hand change (face,
  head, hair framing, cape fit, held-tool grip), the visual proof sheet
  (game-size composites, not just isolated sprites on cream) is a merge
  gate — coordinator reviews sheets and Rico approves face/head samples
  before merge; do not call the lane done without them.
