# Coloring stickers/tools flat wiring brief — astra/coloring-flat

Staged Dec 12, 2026 by the Muse coordinator for Dot/GPT-6.3 Astra High
(primary executor). **Queue: IceCream -> PotionLab -> Pizza -> Coloring
stickers/tools (last).** Work in that order (parallel subagents
allowed, one game per subagent, own branch/worktree each). This folder
is staging only: nothing here is in the app build. `project.yml`
builds `App/Sources`, `App/Resources/Games`, `App/Resources/Sounds`,
`App/Resources/Fonts`, `App/Resources/Assets.xcassets`, and `Tests` —
so `tools/storybook/staging/coloring/` cannot affect the app until
you wire it.

**HARD SCOPE — read first: stickers + tools ONLY. The 279 coloring
pages (`App/Resources/Games/Coloring/*.webp`, `pages.json`,
`mypages.json`, catalog/line-art/thumbnail pipeline, custom-page
conversion) are EXCLUDED pending Rico's restyle-or-keep decision. Do
not touch, restyle, rename, regenerate, or re-encode any page, and do
not change page ids, categories, or gallery behavior. If wiring seems
to require a page change, stop and report to the coordinator.**

Repo state at staging: `origin/main`
`7a6ed2c1fe7a8020e479b58a9e4df8aa6088c891` (v1.0.399). Coloring
sources inventoried in `inventory.md` next to this brief — re-verify
geometry/enums against your branch base before pinning; if a value
below disagrees with the code, the code wins and the converter must
fail loudly, not silently pick one.

## Branch rules (non-negotiable)

- Work only on `astra/coloring-flat` in worktree
  `build/astra-coloring-flat` inside the repo (MCP workspace root
  requirement). Never commit to `main`, never merge, never tag, never
  release, never open/merge a PR unless the coordinator tells you to.
  The coordinator reviews, verifies tests independently, merges, and
  releases.
- Executor model: GPT-6.3 Astra High (Dot / Work surface), including
  every subagent. Report the model you actually ran. Do not settle
  for a lower model/thread; if 6.3 High is unavailable, stop and report.
- PR-ready commits: small, titled, each leaving the tree buildable.
  Suggested split: (1) converter + bundled manifest/plate, (2)
  runtime + call-site wiring, (3) tests + README. Do not squash the
  staging commit away; drop `tools/storybook/staging/coloring/` only
  on coordinator say-so.
- Do not touch other games, chrome, shared systems, or the coloring
  pages/catalog/gallery except the minimal sticker/tool call sites.
  If a shared helper must change, say why in the commit message.
- Design source of truth: `docs/art/glimmie-storybook-design.md`
  (Coloring chapter: Buttercup `#F4CF65`, wash `#FDF2CC`, accent
  `#FFE07D`; story navy `#2E4057`, zero black ink, two-plane shading).
  Pipeline contract: `tools/storybook/README.md`. Shipped patterns to
  mirror: `tools/storybook/spa_flat.py` + Spa runtime (most recent),
  `tools/storybook/bakery_flat.py` + `BakeryFlat.swift` (tintRole,
  plates, fallback, sheet), `petvet_flat.py` (staging-source
  converter), `tidy_flat.py` (plates + clip splits).

## Goal

Replace Coloring's sticker/tool art with the staged Sunlit Storybook
flat art on every sticker/tool surface, changing only what things are
drawn with:

- 26 vector stickers (tray cells, placed on paper, selected/rotated/
  scaled states, die-cut border), 10 tool icons (tool column/dock
  tiles, selected state), 3 stamp-shape tool states (heart/star/
  sparkle; cycle follows `ColoringStampShape`), stamp impressions
  tinted to the selected color, studio backdrop plate (tool column /
  tray surround only — never behind the paper), drawer tile icon if
  it draws sticker/tool art (pin from code).
- Gameplay, ids, geometry, hit areas, saves/gallery, sounds, coins,
  sticker availability/treasure ownership byte-identical in behavior.
  Paper bitmap, brushes, fill, undo, placed-sticker transforms are
  sim state — only the painter changes. Coloring pages unchanged.
- Wholesale fallback to the current art (legacy vector sticker/tool
  painters) if the flat manifest or plate is missing/invalid
  (Bakery/Tidy/DressUp/PetVet/Fairies/Spa pattern). No half-flat
  states: flat stickers with legacy tools (or vice versa) is a bug.

Non-goals: no coloring pages (above), no new stickers/tools/finds, no
palette changes, no gameplay changes, no chrome/SF-symbol work beyond
the tool-icon surface, no regenerating art. `ColoringFind` sticker-
book art is out of scope unless it draws the staged stickers (pin
from code; if it does, wire through the same flat path and say so).
If an asset is defective beyond the known list below, report it to
the coordinator instead of redrawing it.

## What is staged here

`manifest.json` is the production manifest verbatim (44 assets:
26 stickers + 10 tools + 3 stamp states + 4 code shapes + 1 filler,
per-asset anchor/size/fills/parts/paint_order/QA, coverage, backdrop,
sheets). `LOG.md` is the production log, `inventory.md` the repo-exact
inventory, `slice-trace-report.json` + `code-report.json` +
`defects.json` the provenance. Asset folders hold transparent PNG +
traced SVG pairs unless noted:

| Folder | Count | Contents |
|---|---|---|
| `stickers/` | 26 pairs | sticker-unicorn/rainbow/star/heart/crown/sparkle/butterfly/flower/sun/moon/cloud/bow/kitty/bunny/puppy/paw/diamond/magicWand/cupcake/strawberry/lollipop/iceCream/balloon/musicNote/hanbokRibbon/fairyGem (`ColoringVectorSticker` order) |
| `tools/` | 13 pairs | tool-fill/marker/crayon/pencil/paint/glitter/rainbow/stamps/eraser/stickers (`ColoringTool` order) + tool-stamps-heart/star/sparkle states |
| `code/` | 4 pairs | stamp-heart/star/sparkle impressions, twinkle (single-fill tintable) |
| `backdrop/` | 1 PNG | plate-coloring-buttercup (1536x1152) |
| `sheets/` | 9 PNG | stickers / tools / code / pages on cream + buttercup wash, placement-proof-buttercup — visual reference and acceptance comparison |

Queue accounting (36/36): stickers 26 + tools 10. Extras beyond
queue: 3 stamp-shape states, 4 code shapes, buttercup plate. Not
staged (coordinator retains, ask if truly needed): raw generation
pages/prompts (5 units — these are sprite pages, NOT coloring pages),
production scripts, rejected pre-repair pages + filler-palette.
Everything needed to wire is in this folder plus the repo.

SVG notes: sticker/tool SVGs are vtracer output (grouped parts by
fill in paint order); code shapes are authored single-fill tintable
shapes. Reuse the existing converter helpers
(`dressup_flat.load_svg`, `parse_path`, `ellipse_subs`,
`transform_subs`, `emit_path`, `make_parts`;
`bakery_flat.load_svg`/`sample_cover`) — the bundled manifest must
contain only M/C/Z path data `StorybookPathParser` can parse, with
stroke width/opacity preserved. Preserve paint order exactly; never
sort or regroup parts (tinting depends on fill-grouped parts). PNGs
are for cover-color sampling and sheet rendering, not for shipping
(except the backdrop plate). Pin repo geometry from the code (below),
not from manifest anchors alone.

## Target architecture (mirror Bakery/Spa/PetVet)

1. Converter `tools/storybook/coloring_flat.py` with `build` /
   `validate` / `sheet` subcommands like `spa_flat.py`:
   `build --coloring tools/storybook/staging/coloring --out-manifest App/Resources/Games/Storybook/storybook-coloring.json --out-plate-dir App/Resources/Games/Storybook`.
   Geometry lives in Swift (sticker 100x100, tray 58pt, tool tile
   62pt pad 5), so the converter pins the Swift values below in a
   table and the Swift runtime asserts them in validation. Emits one
   bundled manifest (schema `glimmie.storybook-coloring.v1`) plus the
   buttercup plate next to it.
2. Runtime `App/Sources/Games/Coloring/ColoringFlat.swift`:
   decodable manifest, `validationErrors()` mirroring the converter,
   paths parsed once at load, plate cached, `isAvailable`, draw
   entry points returning `Bool` (false = caller paints old art).
   Load via `GameFiles.url("storybook-coloring", "json", game: "Storybook")`.
3. Wire call sites behind the flat check with old-art fallback.
   Expected shape: `ColoringVectorSticker.draw` / tray + placed-
   sticker rendering, `ColoringToolIcons` painters + tool column,
   stamp impression rendering, studio backdrop surround; paper/
   brushes/catalog/gallery untouched.
4. Tests `Tests/ColoringFlatTests.swift` (below) + a Coloring
   section in `tools/storybook/README.md` with the exact commands.
5. `sheet` renders: sticker tray at game size on buttercup wash,
   every sticker placed on paper at baseSize + min/max scale +
   rotated, tool column all 10 + selected states, stamp states +
   impressions in several PaintColors, backdrop surround with paper
   in place — eyeball against `sheets/` (incl. placement proof)
   before declaring done.

Manifest item shape: follow Bakery (`category`, `coverage`, `art`,
`artRect`, `repo`, `fit`, `anchor`, `parts[]` with
`d/fill/stroke/strokeWidth/opacity/bbox/tintRole?/clip?`) plus
whatever Coloring needs pinned: sticker/tool boxes, die-cut rule,
tint tables, plate. Pin repo values in the manifest and assert them
in Swift validation, like Bakery pins palette/meta.

## The sticker/tool problem (read first; this is the hard part)

- **Stickers**: 100x100 design square, die-cut border in code, tray
  58pt cells, placed baseSize 150 paper-px on 1600x1200, scale
  0.35-4, rotate pi/8 steps. Flat sticker must sit centered in its
  square with the die-cut hugging the silhouette (no floating inside
  an oversized die-cut, no clipped ears/wings/horn), read cute at
  tray size AND placed size, and survive rotation/scale without
  parts separating. White-on-white stickers (cloud/bunny/unicorn)
  rely on the code die-cut border for tray contrast — prove on
  buttercup wash + cream. Animal stickers (unicorn/kitty/bunny/
  puppy/butterfly) are character-adjacent: soft round big-eyed cute,
  navy oval eyes + single catch-dot, sample sheet is a merge gate
  and Rico approves face samples before merge (coordinator gate).
- **Tools**: 62pt tile, icon pad 5, 100x100 square. Fill/marker/
  crayon/pencil/paint/glitter/stamps icons recolor their tintable
  parts to the selected `PaintColor` (manifest tint notes) — the
  selected color must read instantly to a 4-year-old; rainbow/eraser/
  stickers tools fixed. Stamps icon follows `ColoringStampShape`
  (heart/star/sparkle/cycle states staged). Selected-tile state must
  not shift the icon anchor. No faces on tools (production repaired
  gen eye-dots; do not reintroduce).
- **Stamp impressions**: code shapes tinted to selected PaintColor,
  planted on the paper at stamp size/rotation — contact, no halo,
  no floating offset from the touch point.
- **Backdrop**: buttercup plate surrounds tool column/tray only;
  paper stays paper-white and untouched, plate never tints the page
  or placed stickers. If the current studio has no backdrop surface
  to replace, ship plate unused and list it in the README rather
  than inventing a surface.

Normalization: contain-fit each single into its pinned 100x100
square, center-anchored. Call-site scales stay as-is; only the art
inside painters changes.

## Repo geometry (pin these; do not re-derive from art)

- Stickers: 100x100 (-50...50), tray 58pt, placed baseSize 150 on
  1600x1200, scale 0.35-4, rotate pi/8 (pin exact from code).
- Tools: 62pt tile, pad 5, 100x100 (pin exact from code).
- Enums/orders: see `inventory.md` (`ColoringVectorSticker` 26,
  `ColoringTool` 10, `PaintBrush` 8, `ColoringStampShape` 4,
  `ColoringFind` 6, palette 24 — all repo-exact).
- Backdrop plate: plate-coloring-buttercup 1536x1152 (Buttercup wash
  `#FDF2CC`), scale-to-fill 1024x834, center clear for paper.

## Paint order (preserve exactly)

Backdrop surround -> paper (unchanged) -> paint layer (unchanged) ->
placed stickers in placement order (die-cut under sticker art) ->
selected-sticker handles (code) -> tool column/tray chrome (code) ->
tool/sticker icons centered in tiles/cells. Match current
StudioView order where it differs; prove on sheet.

## Tint and state rules

- Sticker singles keep traced/authored fixed palette; do not recolor
  by selected color. `tintRole` only for: tool tintable parts
  (fill/marker/crayon/pencil/paint/glitter/stamps -> selected
  PaintColor), stamp impressions, twinkle FX.
- `ColoringPalette` colors are player state (including near-black
  `0x111111` and white entries) — unchanged, exempt from zero-black-
  ink art rule; never snap or drop palette entries.
- State that must survive flat art: selected tool/color/stamp shape,
  placed stickers (id/transform/order), sticker availability +
  treasure ownership (`coloring/starStamp`, `coloring/rainbowBrush`),
  gallery/artwork, coins, finds.
- Reduce Motion / pause: no new idle animation; existing timings
  unchanged.

## Fallback requirement

- If `storybook-coloring.json` is missing/invalid, the plate is
  missing (when the backdrop surface is wired), or validation fails:
  every sticker/tool surface (tray, placed stickers, tool column,
  stamp states/impressions, backdrop surround) falls back wholesale
  to current art. No half-flat states. Coloring pages/paper are
  unaffected either way.
- Per-item fallback only inside a valid manifest is not acceptable
  for coverage items; validation must guarantee all 26 sticker + 10
  tool ids exist, so a missing item means the whole system is
  unavailable. Extras (twinkle, plate if unused) may be unused —
  list them in the README.
- Test seam like Bakery: `init?(validating:)` so tests can prove
  invalid manifests are rejected.

## Save-key / gameplay preservation (do not change)

- Game id `coloring`; gallery `gallery.json` (`[ColoringArtwork]`)
  via `GameStorage`; custom pages under
  `GameStorage.folder("coloring")/custom/`; placed stickers persist
  inside artwork/paper state. Do not add, rename, or migrate any
  keys/files; old galleries/artwork load unchanged.
- Ids: `ColoringVectorSticker`, `ColoringTool`, `PaintBrush`,
  `ColoringStampShape`, `ColoringFind` raw values, treasure ids
  `coloring/starStamp` / `coloring/rainbowBrush`, page/category ids
  (untouched), sound names.
- Rules: sticker availability, tool/brush behavior, stamp cycle,
  coins, finds earning.
- If you must touch sim/paper logic at all, justify it; expected
  diff there is painter-only or zero. Pages/catalog diff must be
  exactly zero — coordinator will audit it.

## Known defects and gaps (accepted; do not block on, do not silently "fix" by redraw)

- Cloud/bunny/unicorn white-on-white tray contrast relies on code
  die-cut border (prove on wash, above). Marker cap is a separate
  blob; rainbow trail tiny; fill/paint puddles inside bbox; stamps
  cycle near-duplicates stamps-heart.
- Gen eye-dots on iceCream sticker + sticker-sheet mini star/flower
  were neighbor-fill repaired pre-slice; verify no object faces
  remain at game size and report any survivor.
- Placement proof is compositional, not repo-exact layout.
- Animal stickers navy oval eyes + single catch-dot, no
  lashes/sclera/anime; objects/tools faceless. Near-black fraction
  0.0 on all 40 sliced assets per manifest; no text/watercolor/gloss.

## Tests to add (`Tests/ColoringFlatTests.swift`, mirror Bakery/SpaFlatTests)

- Manifest loads + validates; schema id; coverage sets exactly:
  stickers 26 (`ColoringVectorSticker.allCases` order), tools 10
  (`ColoringTool.allCases`), stamp states 3 + impressions 3, code
  shapes 4; plate exactly {plate-coloring-buttercup} (or documented
  unused) and image resolves.
- Geometry pinned: sticker 100x100/tray/baseSize/scale range, tool
  tile/pad, die-cut rule.
- Every part: non-empty, path parses (`StorybookPathParser`), no
  near-black fill/stroke (`Color.isNearBlack(storybookHex:)` —
  palette PaintColors exempt, they are not manifest art),
  anchor/fit/clip sane; tintRole parts present for tintable tools +
  stamp impressions.
- Fallback: invalid manifest (bad schema, missing coverage id,
  missing plate) rejected by `init?(validating:)`; `isAvailable`
  true with bundled assets.
- Save/gameplay/pages untouched: existing `ColoringTests` +
  `ColoringPuzzleTests` all pass unmodified (do not edit them to
  make flat pass; if one must change, flag it).
- Render smoke (ImageRenderer, like Bakery): tray, every sticker
  placed, tool column + selected, stamp states/impressions in
  several colors — non-nil images. Assert `isAvailable` first so
  smoke cannot silently pass on fallback.

## Acceptance criteria

1. Converter build/validate/sheet run clean from a fresh checkout of
   the branch; bundled manifest + plate committed; README section
   added (including unused-extras list and die-cut, tool-tint,
   backdrop decisions).
2. All sticker/tool surfaces draw flat art: tray, placed stickers,
   tool column, stamp states/impressions. No old watercolor/vector
   sticker/tool art visible when flat is available. Coloring pages
   byte-unchanged.
3. Sticker fit/die-cut, tool tint read, stamp contact read correctly
   on the sheet at game size (tray + placed + tool tile).
4. Geometry unchanged: tray cells, placed transforms, tool tiles
   land where they did before.
5. Fallback proven by tests; old galleries load; `ColoringTests` +
   `ColoringPuzzleTests` green unmodified; full test suite green —
   report EXACT counts (passed/failed/total) and the exact test
   command, never approximations.
6. No near-black, no candy residue in new art paths (selected
   PaintColors excepted); palette matches
   `docs/art/glimmie-storybook-design.md` (Buttercup chapter).
7. Diff scoped to Coloring stickers/tools + converter + bundled
   assets + tests + README; zero diff in pages/catalog/gallery.
   Staging folder untouched unless coordinator asks to drop it.

## Coordinator verification (what will be run on your branch)

Independent full test suite + converter validate/sheet re-run, sheet
vs `sheets/` visual comparison (tray, placed stickers, tools, stamps),
fallback spot check, gallery-compat check, diff-scope audit including
zero pages diff, then merge + release by the coordinator only.
Report back: model (GPT-6.3 Astra High), commits pushed with hashes,
files changed, exact test command + counts, visual sheet paths, any
asset defect beyond the known list, and anything you could not access
or had to assume. Then STOP — do not merge/release/PR.

## Quality bar (Rico verdict Dec 12 12:07 HST — non-negotiable)

Shipped surfaces were judged cheap: clothes floating, wings behind
the head, weird hands, Bakery cheap. A separate refinement lane owns
fixing shipped games; THIS lane must not ship the same defects:

- **Anchor/fit quality bar**: every sprite sits ON its anchor with no
  floating, sinking, or offset — stickers centered with die-cut
  hugging the silhouette, placed stickers planted on the paper, tool
  icons centered in tiles, stamp impressions at the touch point.
  Layer order (die-cut under art, stickers over paint, handles over
  stickers) must be deliberate and proven on the sheet.
- **Toddler 4/5 cute**: target user is 4-5 years old. Big readable
  shapes, soft round big-eyed cute animal stickers, no uncanny/cheap
  reads at tray size. If it reads cheap, cluttered, or off-model at
  actual game size, it is not done — report with sheet instead of
  shipping.
- **Sample sheets before merge**: for any character/hand change
  (animal sticker faces), the visual proof sheet (game-size tray +
  placed composites, not just isolated sprites on cream) is a merge
  gate — coordinator reviews sheets and Rico approves face/head
  samples before merge; do not call the lane done without them.
