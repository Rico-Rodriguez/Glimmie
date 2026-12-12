# Aquarium flat wiring brief — astra/aquarium-flat

Staged Dec 12, 2026 by the Muse coordinator for Dot/GPT-6.3 Astra High
(primary executor). **Queue: Aquarium is AFTER Fairies and Garden**
(`astra/fairies-flat`, `astra/garden-flat`; PetVet/Face/Chrome already
merged). This folder is staging only: nothing here is in the app build.
`project.yml` builds `App/Sources`, `App/Resources/Games`,
`App/Resources/Sounds`, `App/Resources/Fonts`,
`App/Resources/Assets.xcassets`, and `Tests` — so
`tools/storybook/staging/aquarium/` cannot affect the app until you
wire it.

Aquarium sources (`AquariumModel/Fish/Decor/Finds/Scene/Game/Sim/
ReefBehavior`, `Tests/AquariumTests.swift`) are inventoried in
`inventory.md` next to this brief — re-verify geometry/enums against
your branch base before pinning; if a value below disagrees with the
code, the code wins and the converter must fail loudly, not silently
pick one.

## Branch rules (non-negotiable)

- Work only on `astra/aquarium-flat`. Never commit to `main`, never
  merge, never tag, never release, never open/merge a PR unless the
  coordinator tells you to. The coordinator reviews, verifies tests
  independently, merges, and releases.
- Executor model: GPT-6.3 Astra High (Dot / Work surface). Do not settle
  for a lower model/thread; if 6.3 High is unavailable, stop and report.
- PR-ready commits: small, titled, each leaving the tree buildable.
  Suggested split: (1) converter + bundled manifest/plates, (2) runtime
  + call-site wiring, (3) tests + README. Do not squash the staging
  commit away; the coordinator may ask you to drop
  `tools/storybook/staging/aquarium/` in a final commit once the bundled
  manifest exists — only on coordinator say-so.
- Do not touch other games, chrome, or shared systems except the minimal
  shared helpers Aquarium needs. Sanctioned cross-game surface: treasure
  decor (crystal/rainbowCoral/unicorn via shared `TreasureArt`) — swap
  only the Aquarium draw call, never change `TreasureArt` art/sizes for
  the shop or other games (Garden also uses crystal/unicorn). If a
  shared helper must change, say why in the commit message and keep
  DressUp/Tidy/Bakery/PetVet/Fairies/Garden behavior identical.
- Design source of truth: `docs/art/glimmie-storybook-design.md`
  (Aquarium chapter: Veranda Mint `#8EC7BA`; story navy `#2E4057`, zero
  black ink, two-plane shading). Pipeline contract:
  `tools/storybook/README.md`. Shipped patterns to mirror:
  `tools/storybook/bakery_flat.py` + `App/Sources/Games/Bakery/BakeryFlat.swift`
  (tintRole, plates, fallback, sheet), `tools/storybook/petvet_flat.py`
  + PetVet runtime (most recent; staging-source converter),
  `tidy_flat.py` + `TidyFlat.swift` (plates + front-layer clip splits —
  hoop/net back-front), `dressup_flat.py` + `DressUpFlat.swift`
  (normalization, SVG helpers).

## Goal

Replace Aquarium's drawn candy-vector art with the staged Sunlit
Storybook flat art on every surface, changing only what things are
drawn with:

- 11 fish (+ 11 rare variants, + variant tints 1/2 per kind), 16 decor
  (incl. 3 treasures), 5 visitors, 4 hidden spots, 7 tools, 3 egg
  palettes, backdrop plates (room-console, reef-tank, reef-tank-night),
  drawer tile icon, dock icons, fish/decor tray + catalog icons,
  sticker-book finds (17 `AquaFind`), expression/FX code shapes.
- Gameplay, ids, geometry, anchors, hit areas, save file, sounds,
  coins, sticker unlocks, and treasure hooks byte-identical in behavior.
- Wholesale fallback to the current art if the flat manifest or plates
  are missing/invalid (Bakery/Tidy/DressUp/PetVet pattern).

Non-goals: no new fish/decor/visitors/tools, no gameplay or balance
changes, no chrome/SF-symbol work, no regenerating art. If an asset is
defective beyond the known list below, report it to the coordinator
instead of redrawing it.

## What is staged here

`manifest.json` is the production manifest verbatim (per-asset
anchor/size/design_size/fills/parts/QA, `coverage`, `rare_variants`,
`hidden_extra`, `code_shapes`, `backdrop`, `defects`). `LOG.md` is the
production log, `inventory.md` the repo-exact inventory,
`slice-trace-report.json` + `defects.json` the provenance. Asset
folders hold transparent PNG + traced SVG pairs unless noted:

| Folder | Count | Contents |
|---|---|---|
| `fish/` | 11 pairs | goldfish/clownfish/angelfish/tetra/puffer/betta/guppy/seahorse/axolotl/seaBunny/narwhal (`FishKind` order) |
| `rare/` | 11 pairs | galaxyGoldfish/blueClownfish/goldenAngelfish/pinkTetra/mintPuffer/opalBetta/goldenGuppy/tealSeahorse/starlightAxolotl/lavenderSeaBunny/pastelNarwhal (`AquaFind` rare order) |
| `decor/` | 16 pairs | castle/chest/diver/bubbler/ship/rock/seaweed/coral/anemone/grass/shell/starfish/crystal/rainbowCoral/unicorn/koiBridge (`AquaDecorKind` order; faceless) |
| `visitors/` | 5 pairs | crab/octopus/jellyfish/turtle/babyFish (`AVisitorKind` order) |
| `tools/` | 7 pairs | food/wiper/hoop/net/egg/fish/decor |
| `hidden/` | 4 pairs | hermitCrab/glowSeahorse/starfish/sunkenPearl (`AquaHiddenSpotKind` order) |
| `code/` | 15 pairs | eye_open/eye_closed/eye_happy, mouth_o/mouth_smile, cheeks, bubble, sparkle, heart, flake, pearlPellet, mossPatch, egg_pinkSpeckle/egg_mintSwirl/egg_lilacStar |
| `backdrop/` | 4 PNG + JSON | room-console (2048x1668), reef-tank + reef-tank-night (1864x1148), plate-aquarium-mint, composition.json |
| `sheets/` | 13 PNG | fish/rare/decor/visitors-hidden/tools-code/pages on cream + mint wash, placement-proof-tank — visual reference and acceptance comparison |

Queue accounting (56/56 repo-exact): 11 fish + 11 rare + 16 decor +
5 visitors + 7 tools + 4 hidden + 2 backdrop surfaces (room-console +
reef-tank; night tint + mint plate extra). Code shapes x15 extra.
Tint-only surfaces with no sprite, by design: fish variant colors 1/2
(`FishColors` per kind — map to tintRole parts or palette-family tints,
never exact candy hexes), moss patches, glass/night overlays, water
bands, bubbles/FX motion (code, storybook palette).

Not staged (coordinator retains, ask if truly needed): raw generation
pages/prompts (8 units), production scripts, rejected fillers (white
goldfish, singing clam, rock arch, coin pile, submarine, drawer).
Everything needed to wire is in this folder plus the repo. In
particular there is NO flat submarine or drawer dock art: the `sub`
and `drawer` dock icons stay code-drawn in storybook palette (report
on the sheet how they read next to flat food/wiper/hoop/net).

SVG notes: fish/rare/decor/visitor/tool/hidden SVGs are vtracer output
(grouped parts by fill in paint order, relative path commands,
width/height = PNG size, no viewBox). Code SVGs are authored shapes.
Reuse the existing converter helpers (`dressup_flat.load_svg`,
`parse_path`, `ellipse_subs`, `transform_subs`, `emit_path`,
`make_parts`; `bakery_flat.load_svg`/`sample_cover`) — the bundled
manifest must contain only M/C/Z path data `StorybookPathParser` can
parse, with stroke width/opacity preserved. Preserve paint order
exactly; never sort or regroup parts (rare/variant tinting depends on
fill-grouped parts). PNGs are for cover-color sampling and sheet
rendering, not for shipping (except backdrop plates). Anchors: fish/
visitors/tools center (0.5,0.5), flip-x for facing; decor/hidden
bottom-center (0.5,1.0) rest on sand — pin repo geometry from
`inventory.md`/`AGeo`, contain-fit where aspect differs (known list).

## Wiring requirements

- Converter `tools/storybook/aquarium_flat.py` with build/validate/sheet
  subcommands mirroring `bakery_flat.py`/`petvet_flat.py`; bundled
  manifest schema `glimmie.storybook-aquarium.v1` + plates under
  `App/Resources/Games/Aquarium/` (or the shipped games' exact layout —
  mirror, do not invent). README section in `tools/storybook/README.md`
  with exact commands.
- Runtime `AquariumFlat` (mirror BakeryFlat/PetVet runtime): manifest
  load + `init?(validating:)` rejecting bad schema/missing coverage/
  missing plates; `isAvailable`; wholesale fallback to current painters.
- Every surface flat when available: tank scene (backdrop, decor,
  fish, visitors, hidden spots, eggs, moss, gifts, wishes), night mode
  (reef-tank-night + glow), dock (food/wiper/hoop/net flat; sub/drawer
  code in palette), fish/decor trays + catalog, drawer tile icon,
  sticker-book finds (rare fish + visitors + pearl), tool drag states.
  No old candy-vector fish/decor/visitor/tool/find visible when flat is
  available (code scene props/FX in storybook palette excepted).
- States read correctly: growth baby/kid/adult scale, facing flip-x,
  gulp (mouth_o), sleeping (eye_closed, nest/sleep-bed), puffer puff,
  variant tints 1/2 + rare art, decor flip/sway/bubbles/chest-open,
  visitor arriving/staying/leaving + poked react, hidden asleep/awake
  pop, egg palettes, hoop pass-through and net scoop depth.
- Baked eyes/mouths: fish art has baked navy-oval eye + mouth. Sleeping
  and gulp must not double-draw: cover/swap with code eye_closed/
  mouth_o shapes aligned to the baked features (prove alignment on the
  sheet per kind), or suppress the baked part via tintRole/part
  selection if the converter can isolate it — decide, document in
  README, prove on sheet. Same for visitor/hidden expressions if any.
- Hoop/net back-front split at wiring (Tidy front-layer pattern): fish
  pass through hoop / into net with correct depth, no seam at game size.
- Geometry unchanged: `AGeo` tank/hood/rim/water/bottom/drawer, fish
  sizes, decor sizes/hit areas/anchors (swimThrough/hideout/sleepBed),
  visitor reach/scale, dock slot spots, tile geometry land where they
  did before.

## Save-key / gameplay preservation (do not change)

- Save: game id, save file name, and every CodingKey exactly as in
  `AquariumModel.swift`/`AquariumSim.swift` at your branch base —
  enumerate them in the README section and pin them in tests. Legacy
  migration + self-heal must keep working; old saves decode.
- Ids: `FishKind`, `AquaDecorKind`, `AVisitorKind`,
  `AquaHiddenSpotKind`, `AquaFind`, `AquaEggPalette`, `AquaTool`,
  treasure ids, sound names (21 `AquaSFX`) raw values unchanged.
- Rules: swim/feed/growth/egg/visitor/hidden-spot/gift/wish logic,
  coins/stars, sounds. Expected diff in `AquariumModel.swift` /
  `AquariumSim.swift` / `AquariumReefBehavior.swift` is zero; justify
  any touch.

## Known defects and gaps (accepted; do not block on, do not silently "fix" by redraw)

- Puffer far-eye sliver; axolotl/seaBunny/narwhal two-eye 3/4 view vs
  side view of other fish. Wire as-is, prove at game size (swim +
  tray + sticker), report with sheet if it reads wrong; no eye paint-over.
- babyFish oversized eye, dot mouth; hermitCrab snail-like, no claws.
- Decor tool icon plain blocky castle; hoop magnifier-ish handle; net
  mesh pale on cream (fine on mint/water — prove on tank, not cream).
- Aspect vs repo slots: starfish square vs 60x36, ship square-ish vs
  230x150, seaweed shorter than 90x250 — contain-fit, bottom-center
  anchor, prove no float/sink on sand.
- koiBridge model 168x84 vs TreasureArt 148x96 — manifest/model size
  wins for Aquarium; do not resize TreasureArt.
- Rare tints hue-rotated toward palette family, not exact `AquaRare`
  hexes (repo hex in manifest); lavenderSeaBunny mostly cream,
  opalBetta all-pink. Accepted; do not re-tint to candy hexes.
- Reef-tank hard two-plane water band at 42% (flat by design);
  room-console tank spans 46-978 of 1024 stage.
- Visitor design sizes estimated from stickerScale/reach; fish span =
  length+tailLength. Re-verify against code; code wins.
- Near-black fraction 0.0 on sliced assets per manifest; no text/
  gradients/watercolor/gloss; decor/tools faceless (correct).

## Tests to add (`Tests/AquariumFlatTests.swift`, mirror Bakery/PetVetFlatTests)

- Manifest loads + validates; schema id; coverage sets exactly:
  11 fish (`FishKind.allCases` order), 11 rare, 16 decor, 5 visitors,
  7 tools, 4 hidden, 3 egg palettes, 15 code shapes, 17 finds;
  plates exactly {room-console, reef-tank, reef-tank-night} (plus mint
  plate if bundled) and images resolve.
- Geometry pinned: stage [1024,834], `AGeo` tank/hood/rim/water/
  bottom/drawer, fish sizes, decor sizes (incl. treasure sizes),
  visitor scale/reach, dock slots, tile geometry.
- Every part: non-empty, path parses (`StorybookPathParser`), no
  near-black fill/stroke (`Color.isNearBlack(storybookHex:)`),
  anchor/fit/clip values sane; tintRole parts present for variant/rare
  tinting.
- Fallback: invalid manifest (bad schema, missing coverage id, missing
  plate) rejected by `init?(validating:)`; `AquariumFlat.isAvailable`
  true with bundled assets.
- Save/gameplay untouched: existing `AquariumTests` all pass unmodified
  (do not edit them to make flat pass; if one must change, flag it).
- Render smoke (ImageRenderer, like Bakery): tank scene day + night
  (all fish kinds, decor, visitors, hidden, eggs), dock, trays, tile,
  every find — non-nil images. Assert `AquariumFlat.isAvailable` first
  so smoke cannot silently pass on fallback art.

## Acceptance criteria

1. Converter build/validate/sheet run clean from a fresh checkout of
   the branch; bundled manifest + plates committed; README section
   added (including unused-extras list and eye/mouth swap, hoop/net
   split, sub/drawer code-icon, night-mode decisions).
2. All Aquarium surfaces draw flat art as listed above; no old
   candy-vector art visible when flat is available (code props/FX in
   palette excepted).
3. States read correctly on the sheet: growth, facing, gulp, sleep,
   puff, variants/rare, decor flip/sway, visitors, hidden, eggs,
   hoop/net depth — no double eye/mouth, no seams/misalignments.
4. Geometry unchanged (tank, sizes, hit areas, anchors, dock, tile).
5. Fallback proven by tests; old saves decode; `AquariumTests` green
   unmodified; full test suite green — report EXACT counts
   (passed/failed/total) and the exact test command, never approximations.
6. No near-black, no candy residue in new art paths; palette matches
   `docs/art/glimmie-storybook-design.md` (Veranda Mint chapter).
7. Diff scoped to Aquarium + converter + bundled assets + tests +
   README. Staging folder untouched unless coordinator asks to drop it.

## Coordinator verification (what will be run on your branch)

Independent full test suite + converter validate/sheet re-run, sheet vs
`sheets/` visual comparison (fish states, tank day/night composites,
hoop/net depth, dock incl. sub/drawer), fallback spot check,
save-compat check, diff-scope audit, then merge + release by the
coordinator only. Report back: commits pushed with hashes, files
changed, exact test command + counts, visual sheet paths, any asset
defect beyond the known list, and anything you could not access or
had to assume. Then STOP — do not merge/release/PR.

## Quality bar (Rico verdict Dec 12 12:07 HST — non-negotiable)

Shipped surfaces were judged cheap: clothes floating, wings behind the
head, weird hands, Bakery cheap. A separate refinement lane owns fixing
shipped games; THIS lane must not ship the same defects:

- **Anchor/fit quality bar**: every sprite sits ON its anchor with no
  floating, sinking, or offset — decor/hidden resting on sand, fish
  centered on swim anchor with eye/mouth swaps aligned to the baked
  features, hoop/net depth correct around the fish body, dock tools
  centered in slots. Any character-adjacent element (visitor, hidden
  critter, held/carried item) must read as attached, never floating
  beside or behind the body; layer order must be deliberate and
  proven on the sheet.
- **Toddler 4/5 cute**: target user is 4-5 years old. Big readable
  shapes, cute faces where faces belong, no uncanny/cheap reads at
  game size. If it reads cheap, cluttered, or off-model at actual
  game size, it is not done — report with sheet instead of shipping.
- **Sample sheets before merge**: for any character-adjacent change,
  the visual proof sheet (game-size tank composites day + night, not
  just isolated sprites on cream) is a merge gate — coordinator
  reviews sheets before merge; do not call the lane done without them.
