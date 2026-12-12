# Fairies flat wiring brief — astra/fairies-flat

Staged Dec 12, 2026 by the Muse coordinator for Dot/GPT-6.3 Astra (primary
executor). Fairies is the next queue game after PetVet (`astra/petvet-flat`
staging already exists; do not touch it). This folder is staging only:
nothing here is in the app build. `project.yml` builds `App/Sources`,
`App/Resources/Games`, `App/Resources/Sounds`, `App/Resources/Fonts`,
`App/Resources/Assets.xcassets`, and `Tests` — so
`tools/storybook/staging/fairies/` cannot affect the app until you wire it.

Repo state at staging: production read HEAD `126ae53`; Fairies sources
(`FairiesModel/FairiesArt/FairiesGame/FairiesSim/FairiesFinds`,
`Shared/PinnedFairyContract.swift`, `DressUp/PinnedFairyView.swift`) are
unchanged between `main` and `astra/petvet-flat` except an 11-line
`PinnedFairyContract` diff — re-verify geometry against your branch base
before pinning; if a value below disagrees with the code, the code wins and
the converter must fail loudly, not silently pick one.

## Branch rules (non-negotiable)

- Work only on `astra/fairies-flat`. Never commit to `main`, never merge,
  never tag, never release, never open/merge a PR unless the coordinator
  tells you to. The coordinator reviews, verifies tests independently,
  merges, and releases.
- PR-ready commits: small, titled, each leaving the tree buildable.
  Suggested split: (1) converter + bundled manifest/plate, (2) runtime +
  call-site wiring, (3) tests + README. Do not squash the staging commit
  away; the coordinator may ask you to drop
  `tools/storybook/staging/fairies/` in a final commit once the bundled
  manifest exists — only on coordinator say-so.
- Do not touch other games, chrome, or shared systems except the minimal
  shared helpers Fairies needs. The one sanctioned cross-game surface is
  the pinned-fairy companion in DressUp (below); keep that diff to the
  draw call. If a shared helper must change, say why in the commit message
  and keep DressUp/Tidy/Bakery/PetVet behavior identical.
- Design source of truth: `docs/art/glimmie-storybook-design.md` (Fairies
  chapter: Dusty Berry `#D4829C`, wash `#F6DEE6`, shade `#B2607A`; story
  navy `#2E4057`, zero black ink, two-plane shading). Pipeline contract:
  `tools/storybook/README.md`. Shipped patterns to mirror:
  `tools/storybook/bakery_flat.py` + `App/Sources/Games/Bakery/BakeryFlat.swift`
  (closest: baked-face expression swaps, tintRole, plates, fallback),
  `tools/storybook/tidy_flat.py` + `TidyFlat.swift` (plates + front-layer
  clip splits), `tools/storybook/dressup_flat.py` + `DressUpFlat.swift`
  (character normalization, hair back/front splits).

## Goal

Replace Fairies' drawn candy-vector art with the staged Sunlit Storybook
flat art on every surface, changing only what things are drawn with:

- 12 fairies (whole-body singles), 5 hair styles, 5 accessories, 12
  per-kind wing variants (+3 base shapes), 5 compact stations, 3 station
  icons, 4 scene props (salon mirror, tea table, carousel, chandelier),
  tea set (4 nectar teapots, 4 treats, cup/plate, serve bell), 8 wish
  icons + thought bubble, wand parts (5 toppers / 5 shafts / 5 ribbons),
  5 wing stamps, 4 salon tools, 4 sugar stars, 8 emblems, 6 finds
  stickers, expression/FX code shapes, berry backdrop plate, drawer tile
  icon, and the pinned-fairy companion in DressUp.
- Gameplay, ids, geometry, anchors, hit areas, save file, pinned-fairy
  defaults, sounds, coins, sticker unlocks, and treasure hooks
  byte-identical in behavior.
- Wholesale fallback to the current art if the flat manifest or plate is
  missing/invalid (Bakery/Tidy/DressUp pattern).

Non-goals: no new fairies/stations/tools/wishes, no gameplay or balance
changes, no chrome/SF-symbol work, no regenerating art. If an asset is
defective beyond the known list below, report it to the coordinator
instead of redrawing it.

## What is staged here

`manifest.json` is the production manifest verbatim (130 assets, per-asset
anchor/size/QA/defects, `repo_anchors` block). `LOG.md` is the production
log, `inventory.md` the repo-exact inventory. Asset folders hold
transparent PNG + traced SVG pairs unless noted:

| Folder | Count | Contents |
|---|---|---|
| `fairies/` | 12 pairs | heart star berry cloud ribbon moon melody peach dewdrop honey blossom silk (`FairyKind` order). Whole-body singles: hair, dress, wings, emblem, face, cheeks all baked in |
| `hair/` | 9 pairs | twinPuffs twinTails curls bob braidCrown + twinTails/bob back/front splits (brown reuse art except braidCrown; tint per kind, below) |
| `accessories/` | 5 pairs | bow crown flower starClip daenggiRibbon (`FairyAccessory` order) |
| `wings/` | 15 pairs | 12 per-kind tints (wing-heart … wing-silk) of 3 generated shapes + base wing-rounded/petal/butterfly |
| `stations/` | 9 pairs | 5 compact stations (cloudBed rainbowSwing teacupBath danceStage treatTable) + 4 scene props (scene-wingSalonMirror, scene-teaTableSurface, scene-carousel, scene-chandelier) |
| `tea/` | 10 pairs | teapot-rosePetal/moonberry/sunflowerHoney/jadeMint, treat-macaron/bungeoppang/berryTart/hwajeon, tea-cupPlate, tea-serveBell |
| `wish/` | 9 pairs | wish-snack/bubbles/swing/dance/sleep/carousel/wingSalon/pixieTea (`FairyWish` order) + wish-thoughtBubble |
| `extras/` | 39 pairs | stationIcon-stage/salon/teaTable; topper-×5, shaft-×5, ribbon-×5; stamp-dewdrop/star/heart/blossom/crescent; tool-brush/glitterBottle/wipeSponge/wandBuilder; sugarStar-sunbeam/pixieMint/rainbowPrism/cloudPearl; emblem-×8 (heart star cloud moon blossom dewdrop melody honeycomb — see gap below) |
| `finds/` | 6 pairs | find-firstFairy/wandMagic/musicChime/compactParty/rainbowCollection/silkFairy (`FairiesFind` order), 600×600 badge SVGs |
| `code/` | 14 pairs | eyes_open/closed/happy/sleepy, mouth_smile/open/o, cheeks, fx_bubble/glow/heart/note/petal/sparkle (authored, 120×120 viewBox) |
| `backdrop/` | 2 PNG | plate-fairies-berry (1536×1152 raster plate), shelf-arch-cutout (468×824 transparent) |
| `sheets/` | 11 PNG | fairies/parts/stations-tea-wish/extras-code-finds on cream + berry wash, placement-proof, salon-tea-proof, pages-raw — visual reference and acceptance comparison |

Queue accounting (61/61): 12 fairies + 5 hair + 5 accessories + 12 wings +
5 stations + 16 tea/wish (4 nectar + 4 treats + 8 wishes) + 6 finds. The
other 69 manifest assets are exact-repo-surface extras; the manifest lists
130 total. Do not double-count. Tint-only surfaces with no sprite, by
design: `WingBrushColor` ×8, glitter palette ×5, `TeaTransformKind` ×4
(code FX + scale), `FairyMood` ×5 (expression overlays),
`CompactTableTreatKind` ×3 (treat-macaron/bungeoppang + tea cup).

Not staged (coordinator retains, ask if truly needed): raw generation
pages and prompts, 4 rejected cells, production scripts. Everything
needed to wire is in this folder plus the repo.

SVG notes: fairy/hair/accessory/wing/station/tea/wish/extras SVGs are
vtracer output (grouped `<g id="part-…">` fills, relative path commands,
width/height = PNG size, no viewBox). Code/finds SVGs are authored
(viewBox; ellipse/circle/rect/line elements, stroke shapes, `transform`
groups, two clipPaths in finds). Reuse the existing converter helpers
(`dressup_flat.load_svg`, `parse_path`, `ellipse_subs`, `transform_subs`,
`emit_path`, `make_parts`; `bakery_flat.load_svg`/`sample_cover`/
`face_anchors`) — the bundled manifest must contain only M/C/Z path data
`StorybookPathParser` can parse, with stroke width/opacity preserved.
Preserve paint order exactly; never sort or regroup parts. PNGs are for
cover-color sampling and sheet rendering, not for shipping (except the
backdrop plate). Manifest anchors are mostly generic bottom-center rest
anchors — they are NOT repo anchors; pin repo geometry from the code
(below), not from the manifest anchor field.

## Target architecture (mirror Bakery)

1. Converter `tools/storybook/fairies_flat.py` with `build` / `validate` /
   `sheet` subcommands like `bakery_flat.py`:
   `build --fairies tools/storybook/staging/fairies --out-manifest App/Resources/Games/Storybook/storybook-fairies.json --out-plate-dir App/Resources/Games/Storybook`.
   Fairies has no repo JSON (geometry lives in Swift: `FGeo`,
   `CompactSpot`, `FairyWingPainter`), so the converter pins the Swift
   values below in a table and the Swift runtime asserts them in
   validation; there is no `--repo-*-json` input. It reads the staged
   SVGs/PNGs + `manifest.json` and emits one bundled manifest (schema
   `glimmie.storybook-fairies.v1`) plus `fairies-berry.png` plate next to
   it.
2. Runtime `App/Sources/Games/Fairies/FairiesFlat.swift`: decodable
   manifest, `validationErrors()` mirroring the converter, paths parsed
   once at load, plate image cached, `isAvailable`, draw entry points
   returning `Bool` (false = caller paints old art). Load via
   `GameFiles.url("storybook-fairies", "json", game: "Storybook")`.
3. Wire call sites (below) behind the flat check with old-art fallback.
   Expected shape: `FairiesArt.drawFairy` and the icon/scene draw
   functions try flat first; `FairyWingPainter` keeps owning wing-design
   geometry (strokes/glitter/stamps, hit-testing, canonical coords) and
   gains flat base-wing/wand/accessory/stamp drawing only where noted.
4. Tests `Tests/FairiesFlatTests.swift` (below) + a Fairies section in
   `tools/storybook/README.md` with the exact commands.
5. `sheet` renders all 12 fairies × every `FairyMood` + blink, accessories
   on-head, wings with a sample saved design, stations with a seated
   fairy (front-split proof), salon wing canvas, tea scene items, wand
   compositions (all topper/shaft/ribbon in tray + held), wish icons in
   bubble, finds, tile — eyeball against `sheets/` before declaring done.

Manifest item shape: follow Bakery (`category`, `coverage`, `art`,
`artRect`, `repo`, `fit`, `anchor`, `parts[]` with
`d/fill/stroke/strokeWidth/opacity/bbox/tintRole?/clip?`, `face?` for
fairies) plus whatever Fairies needs pinned: fairy local box, per-kind
face anchors + hair tint, wing canonical mapping, station front-split
cutlines, FGeo points, plate. Pin repo values in the manifest and assert
them in Swift validation, like Bakery pins palette/meta.

## The whole-fairy problem (read first; this is the hard part)

Each `fairy-<kind>` single bakes hair + dress + wings + emblem + face +
cheeks into one traced stack. The old `drawFairy` composes those layers
separately because four of them are live state:

- **Mood/blink**: `FairyMood` happy/giggle/sleepy/yum/celebrate + 4.4s
  blink cycle (`blinkCycle < 0.14`). Solve Bakery-style: converter
  detects the baked eye pair + mouth per fairy (symmetric dark subpath
  pair; fail the build if any fairy has no detected pair — never guess
  silently), samples skin cover color from the PNG, stores
  `face {eyes, mouth, cover}` in fairy-local coords. Runtime covers baked
  eyes+mouth and redraws `eyes_*`/`mouth_*` for every mood including
  happy/open (blink must move the drawn eyes, not leave baked ones).
  Mood map: happy = eyes_open + mouth_smile; giggle = eyes_happy +
  mouth_open; sleepy = eyes_sleepy (or eyes_closed) + mouth_o small;
  yum = eyes_open + mouth_smile (old yum adds eye sparkles — `fx_sparkle`
  tiny over eyes is optional, prove on sheet); celebrate = eyes_open +
  mouth_open. Blink overrides eyes to eyes_closed except sleepy/giggle
  (old code: sleepy lids and giggle arcs ignore blink). Cheeks are baked
  — do NOT redraw `cheeks` over them (double blush); `cheeks` is an
  unused extra unless a cover ellipse eats the baked cheek.
- **Wing design**: saved `FairyWingDesign` (strokes ≤2048 pts, glitter
  ≤90, stamps ≤12, canonical u/v coords) is clipped to the old
  upper+lower wing paths and mirrored per side. The baked wings in the
  single are smaller than the repo wing span (see normalization) and
  cannot flap separately. Default wiring: draw the whole fairy, then
  draw the saved design as an overlay clipped to the old wing paths at
  wingCenter (0,10), halfSpan 46×34 — i.e. keep `FairyWingPainter`'s
  design rendering, skip its base-wing fill/veins/outline when flat.
  Design strokes will extend past the baked wing silhouette onto the
  background where the old wing was bigger; prove on the sheet with a
  dense sample design. If that reads broken, stop and report to the
  coordinator with the sheet — do not shrink canonical coords (salon
  hit-testing and saved designs are the contract). Wing flap
  (`flutter`, rotate ±0.22·flap, scale 1±0.06·flap) is lost on the baked
  wing; the fairy's bob/lean/disco transforms at call sites remain.
  Do not fake flap by rotating the whole fairy.
- **Accessory**: overlay `acc-<id>` on top at the old on-head offsets
  (below), scaled to the new head (face-anchor-derived, ~1.2× old).
  Crown at (0,-44) will sit over the baked emblem — that is also true in
  old art (emblem drawn before accessory); keep the order.
- **Wand**: overlay composed wand (topper/shaft/ribbon) at the old
  tip/tail; the baked arms do not grip it, same as old art. Keep
  `drawWand` geometry (tip (40,-11), tail (20,20), scale 0.34 in
  `drawFairy`; salon scale 1.65; pinned scale 0.44).
- **Hair/emblem**: baked; the separate `hair-*` and `emblem-*` assets are
  NOT layered over the single (double hair/emblem). Hair assets serve the
  salon back silhouette (tinted per kind); emblems are UI extras (see
  gap: only 8 of 12 kinds have one).

Normalization: old fairy local box is x −46…46 (wing halfSpan), emblem
center y=−42, head center (0,−12) 48×42, feet y≈+39. Fairy singles are
~425–548 × 612–777 px (aspect ≈0.72–0.79), much taller relative to width
than the old 92×98 box. Contain-fit by height into y −56…+39 (emblem top
to feet, 95 units) and center x=0; width lands ~68–75, wings narrower
than repo span — accepted, hit areas and spot geometry do not change.
Pin the exact per-kind dest rect in the converter (from art bbox, not
PNG canvas) and prove feet/emblem/head alignment on the sheet at compact
scale 0.94, carousel 0.68, salon-wand/tea 1.65/1.72, tile 1.72, finds
0.44–0.88. Call-site scales stay as-is everywhere; only the art inside
`drawFairy` changes.

## Repo geometry (pin these; do not re-derive from art)

- Stage 1024×834 (`GameChromeLayout`). Compact center (512,406), size
  824×556. Carousel center (398,444). Chandelier center (512,244);
  compact chandelier anchor (512, 406−556·0.34+12) ≈ (512,229).
  Return drop Y 656, return badge (512,644).
- Compact spots (`CompactSpot.center` / `fairyOffset` / hitRadius 88):
  cloudBed (288,306)/(0,−14), rainbowSwing (736,302)/(0,+8), danceStage
  (512,404)/(0,−32), teacupBath (300,492)/(0,−18), treatTable
  (724,492)/(0,−26). Spot moods: cloudBed sleepy, rainbowSwing giggle,
  teacupBath happy, danceStage celebrate, treatTable yum. Seated fairy
  scale 0.94; roaming/dragged 0.96/1.18; carousel rider 0.68·depthScale
  (depthScale 0.82–1.10).
- Fairy local: wingCenter (0,10), wing halfSpan 46×34; head (0,−12)
  48×42; eyes (±9.5,−12); cheeks (±13,−7); mouth y≈−3.5; emblem (0,−42);
  wand tip (40,−11) tail (20,20) scale 0.34. Accessory on-head offsets
  (`drawAccessoryOnHead`, headScale 1; pinned 0.9): bow (18,−32) rot
  0.28 scale 0.72, crown (0,−44) 0.75, flower (−19,−30) 0.75, starClip
  (17,−27) 0.70, daenggiRibbon (20,−26) 0.75. Accessory icon scale
  1.15 (daenggiRibbon 1.05). Kind→hair: heart/cloud/honey twinPuffs,
  ribbon/peach/melody twinTails, star/moon curls, berry/dewdrop/blossom
  bob, silk braidCrown.
- Salon: mirror center (512,390), outer 772×504 r150, glass 712×448
  r132; wing center (512,400), halfSpan 248×184; wand center (512,396),
  wand-mode fairy (274,422) scale 1.65; back silhouette at wingCenter
  +(0,10) scale 1.55, head offset (0,−32). Canonical wing coords:
  u = |x−cx|/halfSpanW, v = (y−cy)/halfSpanH, hit-test vs old
  upper/lower paths — unchanged. Stamp radius on wing
  `max(4.2, minSpan·0.115·scale)`; tray stamp radius 16–17, cursor 22.
- Tea: fairy (332,342) scale 1.72; wish bubble (196,214); table center
  (512,504); cup (472,472); plate (648,486); teapot shelf rosePetal
  (742,242), moonberry (866,242), sunflowerHoney (742,356), jadeMint
  (866,356); dragged teapot/star/treat scale 1.38/1.4/1.4; pouring pot
  at cup+(86,−102). Tea arch rect (108,122,828×536) r120.
- Tile icon: 300×300 space, heart compact center (150,162) size 220,
  inner (150,164) size 170, heart fairy at (150,166) scale 1.72 with
  crown. Finds: centered 100×100 (−50…50). Wish bubble: thought bubble
  radius 31, center clamped x 195…829, y ≥172, icon centered in bubble.
- Station old-art extents (for dest rects, relative to spot center):
  cloudBed pillow/cloud/quilt ≈ x −70…70, y −55…45; rainbowSwing arch
  r≈64–80 about (0,+48), seat y +60…78; teacupBath cup x −78…78
  (handle left), y −26…42; danceStage platform x −74…74, y +4…48 (fairy
  dances above/behind, not seated in it); treatTable top ellipse
  144×38 at y −4…34, pedestal to y +52. Map each flat station into a
  pinned dest rect around its spot center (Bakery `repo` rect + fit
  pattern); the placement-proof sheet is scale reference only — its
  stations are oversized vs repo geometry and overlap; do not copy its
  layout.

## Paint order (preserve exactly)

Stage scene, back to front: backdrop (plate or code gradient + night
mode) → heart compact shell (code; see below) → carousel (treasure) →
spots in `CompactSpot.allCases` order, each: highlight/hover ring →
station back layer → seated fairy (cloudBed/rainbowSwing/teacupBath/
treatTable) → station front layer (quilt / swing seat / cup front +
bubbles / table + treats) → rainbow trails → roaming fairies sorted by y
(shadow, selection halo/pin star, fairy) → poppable bubbles → social
hearts → wish bubbles (thought bubble + wish icon) → chandelier
(treasure) → particles → dragged fairy + halo (unclipped, over shell).

Station front splits are required: a single flat station layer behind the
fairy puts feet over the quilt/cup/table (placement proof shows exactly
this failure). Converter emits each station twice with pinned clip rects
(Tidy front-layer pattern): back = art above cutline, front = art below
cutline, cutlines pinned per spot in fairy-seated coords (cloudBed quilt
top, rainbowSwing seat top, teacupBath cup rim, treatTable tabletop;
danceStage needs no split — platform only, fairy in front). Prove each
split on the sheet with a seated fairy; no visible seam, no double-drawn
band. Compact table treats + hanbok tea set draw over the table front,
state-driven as today. Carousel: flat `scene-carousel` may only be a
backdrop behind the live seats/riders/canopy code — riders, depth sort,
and hit areas (r60–68 at carouselCenter+(0,−24/+20)) stay live; if the
backdrop fights the live canopy, leave carousel code-drawn in storybook
palette and list `scene-carousel` unused. Same for `scene-chandelier`:
treasure-gated, halo/pulse code stays; flat art behind code sparkles or
unused — decide on the sheet, list the outcome in the README.

Salon scene: backdrop → mirror (code 772×504; `scene-wingSalonMirror` is
a narrow 112×219 vanity and cannot replace it — use as side prop only if
it does not fight the wing canvas, else unused) → flat `wing-<kind>`
base mapped to halfSpan 248×184 about (512,400) → saved design
strokes/glitter/stamps clipped to old wing paths (geometry unchanged) →
empty-design sparkle hints → back silhouette (tinted `hair-<style>` +
code dress/emblem/accessory in storybook palette; do NOT use the
front-facing single here) → falling glitter → particles → tool cursor
(flat tool art tinted where noted). Wand-builder mode: fairy single at
(274,422) scale 1.65 → wand trail → composed flat wand → particles.

Tea scene: backdrop → parlor arch (code; `shelf-arch-cutout` may dress
the teapot shelf if alignment proves out, else unused) → fairy single
1.72 → wish bubble (flat thought bubble + nectar/sugar/treat icons) →
teapot shelf (flat teapots) → tea table (`scene-teaTableSurface` mapped
to table center (512,504); it has cups/vase baked in — check they do not
collide with live cup (472,472)/plate (648,486); if they do, keep code
table in storybook palette and list the asset unused) → plate + plated
treat → live cup (fill level, sugar stars, tilt, sip lift are state:
`tea-cupPlate` is cup+saucer baked and cannot show fill — use it as
saucer/underlay under the code cup recolored to storybook palette, or
keep code cup+saucer; do not lose fill/sugar/tilt state) → pouring
teapot + stream (flat teapot, code stream) / dragged items → transform
celebration → particles.

Icons/trays: station icons, fairy rail (drawFairy 0.56/0.64), accessory
tray, salon tool tray (brush/glitter tinted by selection, stamp, wipe,
wand builder), wand tray (topper 0.65, shaft, ribbon), serve bell,
sugar-star dock, tea-treat dock — all flat art in the old icon boxes,
centered. Tile icon and finds as pinned above. Pinned fairy (DressUp):
flat single + design overlay + composed wand + accessory, same
`drawFairy` entry point if possible; fallback old companion art.

Backdrop plate: `plate-fairies-berry` (1536×1152, 4:3) behind the heart
compact shell on stage, scale-to-fill 1024×834 (crop top/bottom, floor
~83.5% per manifest). Night mode has no plate: keep code night gradient
(or plate under a navy overlay at pinned opacity — prove readability of
spots/fairies; default is code gradient at night). Salon/tea backdrops
stay code gradients in chapter palette (no plates staged). The heart
compact shell itself stays code (no flat shell asset staged) recolored
to Dusty Berry/storybook palette — no candy pink/lilac residue.

## Tint and state rules

- Fairy singles, stations, tea, wish, finds, toppers keep traced colors.
  Do not recolor by `FairyPalette` candy hexes; the singles already carry
  per-kind storybook colors. `tintRole` is only for: hair (main/shade
  fills → per-kind hair colors extracted by the converter from each
  single's dominant hair fill; braidCrown is already navy/berry for silk),
  brush tip + glitter bottle (selected brush/glitter color), stamp
  dominant fill (saved `tintHex` on wing; tray stamp uses kind accent),
  sugar-star sparkle accents if needed. Everything else informational.
- Wing base in salon is `wing-<kind>` traced colors; saved design colors
  (`WingBrushColor` base/shimmer hexes, glitter palette, stamp tints)
  are user data — draw them exactly as saved, candy hexes included.
  Same for tea liquid/highlight/pot/flower hexes and sugar-star fizz:
  state colors stay; only the vessel art changes. Recolor code FX
  (particles, bubbles, hearts, sparkles, trails) only where a hex is
  near-black or candy `#FF8FB8`-family, and note it; do not redesign FX.
  `fx_*` code shapes may replace Fairies-local FX shapes (social hearts,
  wish sparkles, transform glow/bubbles) where geometry matches.
- State that must survive flat art: night mode, disco party, spot react
  bounce, selection halo + pin star, drag halo + return badge, wish
  bubbles, carousel riders/depth, chandelier pulse, salon tool cursor +
  falling glitter, wand wave energy + trail, tea phases
  (awaitingPour/pouring/ready/sipping/transformed), cup fill/sugar/
  plated treat, transform kinds (glow aura, tinyShrink ×0.72,
  rainbowTrail, floatingBubbles), treasure variants (carousel,
  chandelier, hanbokTea table/cup/arch palette swap).
- Reduce Motion / pause: animation is sim-driven; do not add new idle
  animation. Bob/blink/flutter timings unchanged (flutter visual loss on
  baked wings noted above is the one accepted motion change).

## Fallback requirement

- If `storybook-fairies.json` is missing/invalid, the plate is missing,
  or validation fails: every Fairies surface (stage, salon, tea, tile,
  finds, trays/icons, pinned companion) falls back wholesale to current
  art. No half-flat states: e.g. flat fairy with old stations, or flat
  stage with candy salon, is a bug.
- Per-item fallback only inside a valid manifest is not acceptable for
  coverage items; validation must guarantee all coverage ids exist, so a
  missing item means the whole system is unavailable. Extras
  (emblems, base wing shapes, cheeks, shelf arch, scene props declared
  unused) may be unused, like Bakery extras — list them in the README.
- Test seam like Bakery: `init?(validating:)` so tests can prove invalid
  manifests are rejected.

## Save-key / gameplay preservation (do not change)

- Save: `GameStorage` game id `fairies`, file `fairies.json`,
  `FairiesSave` Codable keys exactly: befriended, spotOccupants,
  accessories, pinnedFairy, totalCatches, roamingFairies, wingDesigns,
  wands, teasServed. Legacy v1 migration must keep working.
- Pinned fairy: UserDefaults keys `glimmie.pinnedFairy` (legacy) and
  `glimmie.pinnedFairyLook`; `PinnedFairyLook` keys fairyID, accessoryID,
  wingDesign, wand; codec/resolve/mismatch-fallback behavior unchanged.
- Ids: `FairyKind`, `FairyHairStyle`, `FairyAccessory`, `CompactSpot`,
  `FairyStation`, `FairyWish`, `TeaNectar`, `FairyTeaTreatKind`,
  `SugarStarKind`, `TeaTransformKind`, `WingBrushColor`, `WingStampKind`,
  `WandTopper`, `WandShaft`, `WandRibbon`, `FairiesFind` raw values
  (sticker ids), game id `fairies`, treasure ids `fairies/carousel`,
  `fairies/chandelier`, `fairies/hanbokTea`.
- Rules: wing-design budgets (2048 stroke points / 90 glitter / 12
  stamps) and canonical mirroring/clamping, salon paint/wipe/undo,
  wand builder + wave, tea cycle/stars/coins (`Coins.reward(stars:)`),
  wishes/chats/party/night/drag, carousel seat assignment, sounds.
- If you must touch `FairiesModel.swift` / `FairiesSim.swift` at all,
  justify it; the expected diff there is zero.

## Known defects and gaps (accepted; do not block on, do not silently "fix" by redraw)

- Whole-fairy singles bake wings/hair/emblem/face: wing flap lost,
  design overlay may spill past baked wing silhouette (see above),
  accessory crown overlaps baked emblem. This is the central wiring
  risk; sheet proof with dense design + every accessory is mandatory.
- Emblem extras cover only 8/12 kinds (missing berry, ribbon, peach,
  silk/jokduri). No repo surface requires emblem icons (emblem is baked
  in the single; salon silhouette emblem stays code), so emblems are
  likely bundled-unused. Do not invent a surface to use them.
- `station-danceStage` stars hang below the platform (valance rendered
  as rim); `wish-dance` extra berry ball reads as note head at bubble
  size; `wish-carousel` umbrella-like; `stationIcon-salon` wings dark
  berry, small; `topper-butterflyCrystal` dragonfly-like with shaft
  stub; `topper-blossomCrown` 8 petals not 5; `tool-brush` tip navy
  (tint at wiring); bungeoppang dot is pastry marking, no face.
- Shaft art is a diagonal tapered wand stick and ribbon art is three
  baked streamers: composed wand must rotate shaft art onto the
  tip→tail axis and anchor ribbon streamers at the collar; tray icons
  use the art as-is. Sway animation of code ribbons is lost if baked
  streamers replace them — keep code ribbon sway over flat shaft/topper
  if the sheet shows the baked streamers reading stiff; either way list
  the choice in the README.
- `tea-cupPlate` cannot show cup fill/sugar state (see paint order);
  `scene-teaTableSurface` has baked cups/vase; `scene-wingSalonMirror`
  is far smaller than the repo mirror; `scene-carousel`/`chandelier`
  are static vs live riders/pulse. Each has a decide-on-sheet rule
  above; unused is an acceptable outcome, half-broken is not.
- No night-mode plate, no salon/tea plates, no flat heart-compact shell:
  those stay code in storybook palette. Hair reuse art is brown (tint
  per kind); hair-curls is a solid mass (back silhouette only).
  Wing-heart/wing-berry outer lobe pale on berry wash; shade lobe
  carries the read. Fairy emblems tiny above head in singles
  (cloud/dewdrop/honeycomb) — accepted at compact scale.
- Sprite sources ~95–374px for parts (fairies ~425–548×612–777); SVG is
  primary. Near-black fraction 0.0 on all sliced assets per manifest.

## Tests to add (`Tests/FairiesFlatTests.swift`, mirror BakeryFlatTests)

- Manifest loads + validates; schema id; coverage sets exactly: 12
  fairies (`FairyKind.allCases` order), 5 hair, 5 accessories, 12
  per-kind wings, 5 stations, 3 station icons, 4 teapots, 4 treats, 8
  wishes + thought bubble, 5 toppers / 5 shafts / 5 ribbons, 5 stamps,
  4 salon tools, 4 sugar stars, 6 finds (`FairiesFind.allCases`), eyes
  ×4 + mouths ×3; plate exactly {berry} and image resolves.
- Geometry pinned: stage [1024,834], compact center/size, spot
  centers/offsets/hitRadius, FGeo salon/tea points, wing halfSpans
  (46×34 fairy, 248×184 salon), accessory offsets, finds rect
  [−50,−50,100,100], tile fairy center/scale, station dest rects +
  front-split cutlines present for cloudBed/rainbowSwing/teacupBath/
  treatTable.
- Every part: non-empty, path parses (`StorybookPathParser`), no
  near-black fill/stroke (`Color.isNearBlack(storybookHex:)`),
  anchor/fit/clip values sane.
- Face anchors: every fairy has face rects inside its dest rect, left
  eye before right, mouth below eyes, cover is valid hex; hair tint per
  kind present and distinct from brown reuse base (except silk).
- Fallback: invalid manifest (bad schema, missing coverage id, missing
  plate) rejected by `init?(validating:)`; `FairiesFlat.isAvailable`
  true with bundled assets.
- Save/gameplay untouched: existing `FairiesTests` all pass unmodified
  (do not edit them to make flat pass; if one must change, flag it).
- Render smoke (ImageRenderer, like Bakery): stage with seated +
  roaming fairies, salon wing canvas with sample design, wand mode, tea
  scene, every fairy × every mood + blink, every accessory on-head,
  every station seated, tile, every find — non-nil images. Assert
  `FairiesFlat.isAvailable` first so smoke cannot silently pass on
  fallback art.

## Acceptance criteria

1. Converter build/validate/sheet run clean from a fresh checkout of the
   branch; bundled manifest + plate committed; README section added
   (including the unused-extras list and carousel/chandelier/mirror/
   tea-table/ribbon decisions).
2. All Fairies surfaces draw flat art: stage (shell, spots, fairies,
   wishes, treasures), salon (wing canvas + design, silhouette, tools,
   wand builder), tea (fairy, shelf, table, cup state, dock), trays/
   rails, drawer tile, sticker-book finds, pinned companion. No old
   candy-vector fairy, station, tea, wand, wish, or find visible when
   flat is available (code shell/mirror/arch/cup-state in storybook
   palette excepted as specified).
3. Every mood + blink on every fairy reads correctly on the sheet: no
   baked eye/mouth peeking, no double face/blush, accessory sits on the
   new head, saved wing design reads over the baked wing, station front
   splits seat the fairy correctly with no seam.
4. Geometry unchanged: spot centers/hit areas, wing canonical coords
   and salon hit-testing, wand tip/tail, tea shelf/cup/plate points,
   carousel/chandelier hit areas land where they did before.
5. Fallback proven by tests; old saves + pinned-fairy defaults decode;
   `FairiesTests` green unmodified; full test suite green (coordinator
   re-runs independently — report your exact test command and count).
6. No near-black, no candy-pink/lilac residue in new art paths (saved
   user design colors excepted); palette matches
   `docs/art/glimmie-storybook-design.md` (Dusty Berry chapter).
7. Diff scoped to Fairies + pinned-companion draw call + converter +
   bundled assets + tests + README. Staging folder untouched unless
   coordinator asks to drop it.

## Coordinator verification (what will be run on your branch)

Independent full test suite + converter validate/sheet re-run, sheet vs
`sheets/` visual comparison (fairies/moods, seated stations, salon
design overlay, tea), fallback spot check, save/pinned-compat check,
diff-scope audit, then merge + release by the coordinator only. Report
back: commits, files changed, test command + count, sheet location, any
asset defect you found beyond the known list, and anything you could not
access or had to assume.
