# PetVet flat wiring brief — astra/petvet-flat

Staged Dec 11, 2026 by the Muse coordinator for Dot/GPT-6.3 Astra (primary
executor). Main at staging time is v1.0.345 (Bakery flat shipped). This folder
is staging only: nothing here is in the app build. `project.yml` builds
`App/Sources`, `App/Resources/Games`, `App/Resources/Sounds`,
`App/Resources/Fonts`, `App/Resources/Assets.xcassets`, and `Tests` — so
`tools/storybook/staging/petvet/` cannot affect the app until you wire it.

## Branch rules (non-negotiable)

- Work only on `astra/petvet-flat`. Never commit to `main`, never merge,
  never tag, never release, never open/merge a PR unless the coordinator
  tells you to. The coordinator reviews, verifies tests independently,
  merges, and releases.
- PR-ready commits: small, titled, each leaving the tree buildable. Suggested
  split: (1) converter + bundled manifest/plates, (2) runtime + call-site
  wiring, (3) tests + README. Do not squash the staging commit away; the
  coordinator may ask you to drop `tools/storybook/staging/petvet/` in a
  final commit once the bundled manifest exists — only on coordinator say-so.
- Do not touch other games, chrome, or shared systems except the minimal
  shared helpers PetVet needs. If a shared helper must change, say why in the
  commit message and keep DressUp/Tidy/Bakery behavior identical.
- Design source of truth: `docs/art/glimmie-storybook-design.md`. Pipeline
  contract: `tools/storybook/README.md`. Shipped patterns to mirror:
  `tools/storybook/bakery_flat.py` + `App/Sources/Games/Bakery/BakeryFlat.swift`
  (closest: baked-face expression swaps, tintRole, plates, fallback),
  `tools/storybook/tidy_flat.py` + `App/Sources/Games/Tidy/TidyFlat.swift`
  (room plates + composition shapes), `tools/storybook/dressup_flat.py` +
  `App/Sources/Games/DressUp/DressUpFlat.swift` (pet normalization to
  600x660, `build_pet`).

## Goal

Replace PetVet's drawn art with the staged Sunlit Storybook flat art on every
surface, changing only what things are drawn with:

- 16 patients, 20 tools, 29 props, 2 rooms (exam/lobby), 8 finds stickers,
  expression face swaps, drawer tile icon.
- Gameplay, ids, geometry, anchors, tool tips, save file, sounds, coins,
  sticker unlocks, and treasure hooks byte-identical in behavior.
- Wholesale fallback to the current art if the flat manifest or a plate is
  missing/invalid (Bakery/Tidy/DressUp pattern).

Non-goals: no new ailments/tools/patients, no gameplay or balance changes,
no chrome/SF-symbol work, no regenerating art. If an asset is defective
beyond the known list below, report it to the coordinator instead of
redrawing it.

## What is staged here

`manifest.json` is the production manifest verbatim (98 assets, per-asset
anchor/tint/QA/defects). `LOG.md` is the production log. Asset folders hold
transparent PNG + traced SVG pairs unless noted:

| Folder | Count | Contents |
|---|---|---|
| `patients/` | 16 pairs | puppy kitty bunny piglet panda fox hamster lamb bear duckling frog mouse koala penguin unicorn fawn (repo `petvet.json` order; reused DressUp pets, same species/front sitting pose) |
| `tools/` | 20 pairs | sponge shower towel tweezers swab bandage thermometer syrup tissue toothbrush icepack comb cream stethoscope wrap brush treat bow spray feather (`VetTool` order) |
| `props/` | 29 pairs + 6 room-prop pairs | repo props: mud bubbles thorn scrape scrapeClean bandage bug bugGreen bugPink leaf leafGold leafRed rash swelling bump cast swirl drip rednose chill tear medal seat bow0 bow1 bow2 bow3 bow4 bow5; room props (extra, not in repo): exam_table clinic_sign shelf_jars plant poster_paw scale_platform |
| `finds/` | 8 pairs | firstHeal sparkleBath gentleDoctor sweetTooth tummyHero bowStylist clinicStar superVet (`PetVetFind` order), 400x400 badge SVGs |
| `code/` | 19 pairs | eyes_open eyes_sparkle eyes_sad eyes_tired eyes_blink eyes_happy eyes_wince; mouth_smile mouth_grin mouth_frown mouth_wavy mouth_ouch mouth_o mouth_yum mouth_wide; cheeks heart heart_cross sparkle |
| `rooms/` | 2 PNG + JSON | `exam.png`, `lobby.png` (2800x1668 raster plates, design 1400x834), `rooms-composition.json` (shape/rect spec per room) |
| `sheets/` | 10 PNG | patients/tools/props/finds-code on cream + mint, placement-exam, placement-lobby — visual reference and acceptance comparison |

Queue accounting (85/85): 16 patients + 20 tools + 10 ailments + 31
props/rooms + 8 finds. Ailments have no separate assets; they render as
overlay props (mapping below). The 19 code shapes and 6 room props are
extras beyond the 85, so the manifest lists 98 assets. Do not double-count.

Not staged (coordinator retains, ask if truly needed): raw generation pages
and prompts, 1 rejected cell, production scripts. Everything needed to wire
is in this folder plus the repo.

SVG notes: patient/tool/prop SVGs are vtracer output (grouped
`<g id="part-...">` fills, relative path commands, width/height = PNG size,
no viewBox). Code/finds SVGs are authored (viewBox; ellipse/circle/rect/path
elements, stroke shapes, `transform` groups in finds, fill-opacity in
cheeks). Reuse the existing converter helpers (`dressup_flat.load_svg`,
`parse_path`, `ellipse_subs`, `transform_subs`, `emit_path`, `make_parts`;
`bakery_flat.load_svg`/`sample_cover`/`face_anchors`) — the bundled manifest
must contain only M/C/Z path data `StorybookPathParser` can parse, with
stroke width/opacity preserved. Preserve paint order exactly; never sort or
regroup parts. PNGs are for cover-color sampling and sheet rendering, not
for shipping (except room plates).

## Target architecture (mirror Bakery)

1. Converter `tools/storybook/petvet_flat.py` with `build` / `validate` /
   `sheet` subcommands like `bakery_flat.py`:
   `build --petvet tools/storybook/staging/petvet --repo-petvet-json App/Resources/Games/PetVet/petvet.json --out-manifest App/Resources/Games/Storybook/storybook-petvet.json --out-plate-dir App/Resources/Games/Storybook`.
   It reads the staged SVGs/PNGs + `manifest.json` + `rooms-composition.json`
   and the repo `petvet.json` (geometry source of truth), and emits one
   bundled manifest (schema `glimmie.storybook-petvet.v1`) plus
   `petvet-exam.png` / `petvet-lobby.png` plates next to it.
2. Runtime `App/Sources/Games/PetVet/PetVetFlat.swift`: decodable manifest,
   `validationErrors()` mirroring the converter, paths parsed once at load,
   plate images cached, `isAvailable`, draw entry points returning `Bool`
   (false = caller paints old art). Load via
   `GameFiles.url("storybook-petvet", "json", game: "Storybook")`.
3. Wire call sites (below) behind the flat check with old-art fallback.
4. Tests `Tests/PetVetFlatTests.swift` (below) + a PetVet section in
   `tools/storybook/README.md` with the exact commands.
5. `sheet` renders patients (every VetFace state), tools, props, finds, and
   both rooms from the bundled manifest — eyeball against `sheets/` before
   declaring done.

Manifest item shape: follow Bakery (`category`, `coverage`, `art`,
`artRect`, `repo`, `fit`, `anchor`, `parts[]` with `d/fill/stroke/
strokeWidth/opacity/bbox/tintRole?`, `face?` for patients) plus whatever
PetVet needs pinned: patient canvas, anchors, per-patient eye/mouth, tool
tips/tints, room plates + composition shapes, finds. Pin repo values in the
manifest and assert them in Swift validation, like Bakery pins palette/meta.

## Repo geometry (pin these; do not re-derive from art)

- Patient canvas 600x660. Room design 1400x834. Exam stage: `VetLayout.k =
  0.86`, bottomMargin 50, patient centered horizontally, feet baseline at
  patient y=640 (bounce/shadow math in `PetVetExam.draw` assumes it).
- Anchors (`VetAnchors.all`, must match `petvet.json`): forehead (300,168),
  headL (190,205), headR (410,205), cheekL (196,322), cheekR (404,322),
  nose (300,308), mouth (300,334), chest (300,412), tummy (300,500),
  sideL (200,455), sideR (400,455), pawL (222,505), pawR (378,505),
  lowL (252,560), lowR (348,560), footL (226,604), footR (374,604).
- Per-patient repo eye (left-eye center; right eye mirrors at 600-x) and
  mouth, from `petvet.json`: puppy (238,270)/(300,334), kitty
  (238,270)/(300,330), bunny (238,272)/(300,326), piglet (236,262)/(300,350),
  panda (238,272)/(300,334), fox (238,268)/(300,334), hamster
  (236,266)/(300,326), lamb (240,272)/(300,326), bear (238,268)/(300,334),
  duckling (236,262)/(300,320), frog (226,176)/(300,322), mouse
  (240,268)/(300,326), koala (232,268)/(300,352), penguin (244,272)/(300,324),
  unicorn (238,274)/(300,334), fawn (238,270)/(300,334).
- Patients: normalize each staged SVG into 600x660 exactly like
  `dressup_flat.build_pet` (scale `min(540/w, 540/h)`, center x=300, feet
  y=640). Same species art already ships in DressUp at this normalization;
  PetVet patients must read at the same scale. Do not stretch to the old
  animal bbox (old bboxes vary; anchors are the contract, not the bbox).
- Tools: native box 140x140 (`VetToolPicture` fits 140x140; held tool side
  168/176, tip math uses `VetToolArt.tip`). Map flat tool art into the old
  tool's exact union bbox in 140x140 (Bakery `repo` rect + fit pattern) so
  tips land where gameplay expects. Pin tip + tint per tool from
  `petvet.json`: sponge (70,106) #FDF2CC, shower (36,96) #DCEEFB, towel
  (70,80) #FCE5DA, tweezers (38,122) #F4EBD9, swab (72,14) #DCF2EC, bandage
  (70,70) #FCE8D2, thermometer (71,120) #F9DCD9, syrup (66,76) #E3E8F8,
  tissue (72,22) #DCEEFB, toothbrush (30,34) #DCF2EC, icepack (70,82)
  #DCEEFB, comb (70,96) #FCE8D2, cream (112,78) #FCE5DA, stethoscope
  (80,114) #E3E8F8, wrap (60,72) #F4EBD9, brush (50,48) #E3E8F8, treat
  (70,72) #FDF2CC, bow (70,70) #F9DCD9, spray (30,30) #DCF2EC, feather
  (110,26) #FCE5DA. Verify against `petvet.json` at build time; the JSON
  wins if this list and the JSON ever disagree, and the converter must fail
  loudly on mismatch rather than silently using either.
- Props: centered on (0,0) in patient units; `VetDraw.prop` translates to
  the anchor point, rotates, scales. Map flat prop art into the old prop's
  exact union bbox centered on 0,0 (e.g. seat old bbox [-150,-110]..[150,130],
  chill [-194,-82]..[194,30.2] — chill is wide, keep it wide). Call-site
  scales stay as-is (mud 0.85, thorn 0.75, bandage keepsake 0.68, scrape/
  scrapeClean 0.8, rednose ~0.9, swelling 0.8/0.45, bug variants 0.58, rash
  0.75, swirl 0.85/0.55 rotating, bump 0.8/0.5, leaf variants 0.8, drip ~0.7,
  chill 1.0 at (300,262), bubbles 0.3-0.65 at mouth+(30,12), medal 1.3 at
  room (470,120) patient coords, stickers at saved x/y/scale/rotation).
  `VetPropPicture` default units=120; lobby seat units=320 in a 280x280
  frame; thought-bubble icons 52x52; ailment chip icon 28x28.
- Finds: drawn centered in 100x100 (-50...50) via `PetVetFind.drawSticker`.
  Map each 400x400 badge into that square (contain, centered).
- Rooms: `VetDraw.room` fills the view with the 1400x834 design, cropping
  sides (scale = max). Plates are 2800x1668 (2x). Keep the same crop math.
  Composition rects are [x1,y1,x2,y2] in design coords in
  `rooms-composition.json` (note: corner pairs, not [x,y,w,h] — convert
  deliberately and pin in tests). Exam: rug ellipse, poster_paw, shelf_jars,
  clinic_sign, plant, scale_platform, exam_table [320,570]-[1080,800]
  (patient feet ~y560 design in the placement proof; in game the patient is
  placed by `VetLayout`, not by the plate — the plate must not fight the
  patient/shadow/tool shelves; check placement-exam sheet). Lobby: rug,
  clinic_sign, poster_paw, plant, shelf_jars, three seats — but in game the
  lobby seats are live views (`VetSeat`: seat prop 280x280, patient
  240x264 offset y=-110, frame 250x420, horizontal scroll). The lobby plate
  already has seats baked in at fixed positions, which will NOT align with
  the scrolling seat row. Resolve this: either ship a lobby plate without
  baked seats (recompose from composition shapes minus seats — the shapes
  and room-prop SVGs are staged for exactly this) and keep live seat props,
  or keep baked seats only if you prove alignment at every scroll offset
  (you cannot). Default: recompose lobby plate without seats, draw flat
  `seat` prop live in `VetSeat`. Same check for exam_table vs live patient:
  table is background furniture, patient draws over it — that one is fine
  baked, but verify feet/table contact in the sheet.

## Expression face-swap (the hard part; Bakery pattern, stricter)

Patients have baked faces (navy oval eyes + catch-dot, small mouth, some
with snout/beak/big nose). Every `VetFace` must read correctly:

- Eyes: open sparkle sad tired blink happy wince. Mouths: smile grin frown
  wavy ouch o yum wide. `VetFace` presets: calm open/smile, sad
  sad/frown+brows, poorly tired/wavy+brows, ouch wince/ouch, giggle
  happy/grin, yum happy/yum, wow sparkle/grin, oh open/o, brushing
  open/wide, sneeze wince/o, blinkSmile blink/smile. Exam also forces
  eyes=open while a tool is held (unless healed) and blinks every 3.7s;
  lobby uses sad/poorly/giggle; tile icon uses wow.
- Converter: per patient, detect the baked eye pair and mouth in the staged
  art (Bakery `face_anchors` approach: symmetric dark subpath pair; panda
  eyes sit in navy patches — cover = patch color, ink = cream), map through
  the 600x660 normalization, sample cover/mouthCover colors from the PNG
  (`sample_cover`), and store `face {eyes: [rect, rect], mouth: rect,
  cover, ink, mouthCover}` in patient coords. Fail the build if any patient
  has no detected pair — never guess silently.
- Runtime: draw patient, then cover the baked eyes and baked mouth with
  cover ellipses (union of baked rect and the repo-anchor target area, so
  nothing peeks), then draw `eyes_<state>` centered on the repo eye pair
  (left = animal.eye, right = (600-eye.x, eye.y); pair width = spacing
  600-2*eye.x) and `mouth_<state>` centered on animal.mouth. Unlike Bakery
  (which skips cover for baked open/smile), PetVet covers and redraws for
  every state including open/smile, because look-offset eye tracking
  (`look` ±6/±5, applied to open/sad/sparkle in old code) and blink must
  move the drawn eyes, not leave baked ones behind. Apply `look` to the
  expression pair only, same states as old code.
- Code-shape geometry: eyes SVGs are 248x120, eye centers x=62/186 (spacing
  124), center y≈62; scale so spacing matches the repo pair spacing per
  patient (frog spacing 148, penguin 112, most 124). Mouths are 160x100,
  centered; scale to a width consistent with old mouths (~70-90 patient
  units; pin per-state scale in the converter and prove on the sheet).
  Cheeks are 300x80, centers x=55/245; place at cheekL/cheekR anchors
  (196,322)/(404,322) replacing old blush, under the expression shapes.
- Brows: old code draws animal brows when `face.brows` (sad/poorly).
  `eyes_sad` already includes brow slashes; `eyes_tired` does not. For
  brows=true with tired (poorly), draw brow slashes (reuse the eyes_sad
  brow paths or author equivalent navy strokes in the converter) above the
  eyes. Do not double-draw brows for sad.
- Species care: duckling/penguin beaks, piglet snout, koala big nose, frog
  wide smile + nostril dots, unicorn horn/forelock. Mouth cover must erase
  only the mouth line, never the beak/snout/nose. If a generic cover ellipse
  would eat the beak/snout, shrink/offset the mouth cover per species in the
  converter (explicit table, like Bakery `MOUTH_FRAC`) and prove it on the
  sheet. Nose anchor (300,308) and rednose/drip overlays must still sit on
  the nose.
- Atlas path: today `VetPatientPainter.draw` first tries a sprite rig
  (`SpriteAtlas.petVet` for puppy/kitty/bunny/fox, DressUp atlas for
  unicorn) and only then vector. Flat replaces both: when flat is
  available, all 16 patients draw flat; atlas/vector remain only as the
  fallback when flat is unavailable. Do not delete atlas assets or old
  `petvet.json` — fallback needs them.

## Paint order (preserve exactly)

Exam canvas, back to front: room plate → floor shadow ellipse + puddle →
patient flat body (with breathing/bounce/lean/shiver/healed-hop transforms
unchanged) → overlay: saved stickers (bow0-5/bandage at saved transforms,
peel offset/scale), ailment spot props (`drawSpots` scales/opacities/
rotation above), on-fur FX (`VetFX.drawOnFur`) → cheeks → face cover +
eyes/brows/mouth → top: drip/chill/bubbles (`drawFaceTop`) → target rings/
mouth cue/guide arc/progress arcs → medal (healed, <3.5s) → particles
(prop/sparkle/heart/drop/confetti) → in-room FX → held tool view (SwiftUI
overlay, tip-anchored, rotation, see-through over patient) → shelves/tabs/
chrome. Lobby: room plate → scrolling seats (seat prop, then patient +
stickers, thought bubble / happy badge, healed hearts) → top bar/sign.
Tile icon: puppy wow + bandage/bow0 stickers, stethoscope overlay.
Finds: badge art only, centered 100x100.

Ailment → overlay prop mapping (icon + spot): mud→mud, thorns→thorn,
scrape→scrape (+scrapeClean under, bandage keepsake when healed), cold→drip
(+rednose, chill), toothache→swelling, fleas→bug/bugGreen/bugPink by spot
id % 3, rash→rash, tummy→swirl, sprain→bump (+cast via `VetFX.drawWrap`
when healed — wrap FX stays code, verify it reads over flat art),
leaves→leaf/leafGold/leafRed by spot id % 3. Thought-bubble/chip icons use
`VetAilment.icon` (mud thorn scrape drip swelling bug rash swirl bump leaf).

## Tint and state rules

- No runtime recolor identity like Bakery flavors: patients/tools/props keep
  traced colors. `tintRole` in the manifest is informational (fur family,
  dominant fill) unless a call site actually tints. Do not invent tinting.
  Pre-tinted variants stay distinct ids: bug/bugGreen/bugPink,
  leaf/leafGold/leafRed, bow0-bow5 (bow tool cycles bowColor 0-5).
- Tool `tint` hexes above are shelf/chrome accents; keep using repo values.
- Treasure hooks stay code over flat art: heartScope medallion on
  stethoscope tip (`petvet/heartScope`), bowBandage accent on bandage prop
  and bandage tool (`petvet/bowBandage`), including `VetFX.drawWrap` bow.
  Verify both owned/unowned renders.
- Opacity/state: spot props fade with progress exactly as `drawSpots` does;
  scrapeClean under scrape; swelling shrinks stage 0→1; swirl rotates and
  dims stage 1; healed keepsakes (bandage/cast) persist; stickers cap 12,
  peelable; medal fades. FX (lather, shower, bubbles, wrap, hearts,
  sparkles, confetti) stay code — recolor only if a hex is near-black or
  candy (`#FF8FB8` family) and note it; do not redesign FX.
- Reduce Motion / pause behavior: PetVet animation is exam-driven; do not
  add new idle animation. Blink/bob/breathe timings unchanged.

## Fallback requirement

- If `storybook-petvet.json` is missing/invalid, any plate is missing, or
  validation fails: every PetVet surface (lobby, exam, tile, finds, props,
  tools) falls back wholesale to current art (atlas/vector/code). No
  half-flat states: e.g. flat patient with old props is a bug.
- Per-item fallback only inside a valid manifest is not acceptable for
  coverage items; validation must guarantee all coverage ids exist, so a
  missing item means the whole system is unavailable. Extras (room props,
  heart/heart_cross/sparkle code shapes) may be unused, like Bakery extras.
- Test seam like Bakery: `init?(validating:)` so tests can prove invalid
  manifests are rejected.

## Save-key / gameplay preservation (do not change)

- Save: `GameStorage` game id `petvet`, file `clinic.json`,
  `VetClinicSave {healed, stickers, visits}`; `VetVisit/VetSpot/VetSticker`
  Codable shapes and CodingKeys unchanged (old saves must decode).
- Ids: animal ids/order, `VetTool` raw values, `VetAilment` raw values,
  prop names (incl. bow0-bow5, bug/leaf variants), `PetVetFind` raw values
  (sticker ids), treasure ids `petvet/heartScope` / `petvet/bowBandage`,
  game id `petvet`, heal reward 5 coins, unlock rules
  (`visitUnlocks`, bowStylist on bow placement).
- Rules: steps/actions/reach/shower reach, spots/places, syrup
  prerequisite, towel/tissue allowances, auto-tool boosts, tool grouping
  (exam/washBandage/pamper shelves), sounds (`VetSFX` files unchanged).
- If you must touch `PetVetModel.swift` at all, justify it; the expected
  diff there is zero.

## Known defects (accepted; do not block on, do not silently "fix" by redraw)

- cast reads slightly boot-like; chill/tear/bubbles pale on cream (fine on
  mint/fur — verify bubbles over mouth and chill over face still read).
- eyes_sad brows read stern; mouth_ouch is a wide-grin variant (verify ouch
  face still reads as ouch with wince eyes).
- Patients: unicorn oat body, mouse/koala sky-grey, panda navy patches,
  tiny catch-dots on piglet/koala/mouse, frog nostril dots.
- Sprite sources ~160-290px; SVG is primary. Stethoscope was generated
  split and recomposited — verify U + disc join at held-tool size.
- Room plates: shelf_jars overlaps the window in both rooms (placement
  sheets show it); clinic_sign is a heart-cross badge, not text. Accepted
  unless coordinator says otherwise.
- `tear` prop and `heart`/`heart_cross`/`sparkle` code shapes may end up
  bundled-unused (no current call site draws tear; hearts/sparkles are FX
  code). That is fine — list unused extras in the README section like
  Bakery does. Do not invent call sites to use them.

## Tests to add (`Tests/PetVetFlatTests.swift`, mirror BakeryFlatTests)

- Manifest loads + validates; schema id; coverage sets exactly: 16 patients
  (repo order), 20 tools (`VetTool.allCases`), 29 props (repo prop keys),
  8 finds (`PetVetFind.allCases`), 7 eyes + 8 mouths + cheeks; plates
  exactly {exam, lobby} and both images resolve.
- Geometry pinned: patient canvas [600,660], room design [1400,834],
  anchors equal `VetAnchors.all`, per-patient eye/mouth equal `petvet.json`,
  tool tips/tints equal `petvet.json`, prop repo rects centered on 0,0
  (seat/chill exceptions pinned explicitly), finds rect [-50,-50,100,100].
- Every part: non-empty, path parses (`StorybookPathParser`), no near-black
  fill/stroke (`Color.isNearBlack(storybookHex:)`), anchor/fit values sane.
- Face anchors: every patient has face rects inside 600x660, left eye before
  right, mouth below eyes (frog excepted only if data says so — frog eyes
  y=176, mouth y=322, still below), cover/ink/mouthCover are valid hex,
  panda ink is cream.
- Fallback: invalid manifest (bad schema, missing coverage id, missing
  plate) rejected by `init?(validating:)`; `PetVetFlat.isAvailable` true
  with bundled assets.
- Save/gameplay untouched: existing `PetVetTests` all pass unmodified
  (do not edit them to make flat pass; if one must change, flag it).
- Render smoke (ImageRenderer, like Bakery): lobby seat, exam patient with
  spots+stickers, every patient x every VetFace preset, every tool, every
  find, both rooms — non-nil images. Assert `PetVetFlat.isAvailable` first
  so smoke cannot silently pass on fallback art.

## Acceptance criteria

1. Converter build/validate/sheet run clean from a fresh checkout of the
   branch; bundled manifest + plates committed; README section added.
2. All PetVet surfaces draw flat art: lobby (16 seats, thought bubbles,
   sign), exam (patient, spots, stickers, shelves, held tool, medal, FX),
   drawer tile, sticker book finds. No old vector/atlas patient, tool,
   prop, room, or find visible when flat is available.
3. Every VetFace state on every patient reads correctly on the sheet: no
   baked eye/mouth peeking, no double face, beak/snout/nose intact, brows
   correct, look-offset and blink work.
4. Geometry unchanged: anchors, tips, seat/patient frames, room crop,
   sticker transforms, target rings land where they did before.
5. Fallback proven by tests; old saves decode; `PetVetTests` green
   unmodified; full test suite green (coordinator re-runs independently —
   report your exact test command and count).
6. No near-black, no candy-pink/lilac residue in new art paths; palette
   matches `docs/art/glimmie-storybook-design.md` (mint chapter).
7. Diff scoped to PetVet + converter + bundled assets + tests + README.
   Staging folder untouched unless coordinator asks to drop it.

## Coordinator verification (what will be run on your branch)

Independent full test suite + converter validate/sheet re-run, sheet vs
`sheets/` visual comparison (patients/faces, placement), fallback spot
check, save-compat check, diff-scope audit, then merge + release by the
coordinator only. Report back: commits, files changed, test command +
count, sheet location, any asset defect you found beyond the known list,
and anything you could not access or had to assume.
