# Salon repo-exact inventory — origin/main d782279 (v1.0.374, verified Dec 12, 2026, read-only via SSH mothership-wsl)

Repo: `Rico-Rodriguez/Glimmie`, `origin/main` =
`d782279467e6fb0802a6fb1e780c11280da974bf` (Feather source: Glimmie 1.0.374;
Fairies flat merged). Salon queue is AFTER Garden (`astra/garden-flat`
`03cc8b9`) and Aquarium (`astra/aquarium-flat` `6357e7a`), both one staging
commit on this base. No `astra/salon-flat` branch existed before this staging
commit. Re-verify every value below against the branch base when signaled;
code wins over this file and over the production manifest.

## Source files (origin/main)

| File | Lines | Role |
|---|---|---|
| `App/Sources/Games/Salon/SalonGame.swift` | 1180 | `SalonGame.id = "salon"`, `SalonStore` (current/photos), portraits/photo wall, tile, trays |
| `App/Sources/Games/Salon/SalonWorld.swift` | 1198 | `SalonWorld` layout/tools/carry, `SalonVisit`, `SalonSFX` (15), doll defaults |
| `App/Sources/Games/Salon/SalonHair.swift` | 1646 | `SalonBody`, `HairSim` 70-lock strand sim, `HairClip.Kind` (14), ties, save structs |
| `App/Sources/Games/Salon/SalonPaint.swift` | 1349 | `HairPainter`, `ClientPainter`, `SalonFurniture` (chair/cape), `ClipPainter` |
| `App/Sources/Games/Salon/SalonArt.swift` | 811 | `SalonTool` (12) + tip anchors, `SalonToolArt`, `SalonRoom` backdrop |
| `App/Sources/Games/Salon/SalonStage.swift` | 292 | stage draw, held tool/clip, particles, demo moments |
| `App/Sources/Games/Salon/SalonFinds.swift` | 360 | `SalonFind` (6) stickers |
| `App/Sources/Games/Salon/SalonIllustrations.swift` | 92 | illustrated-sprite lookup helpers |
| `Tests/SalonTests.swift` | 463 | 21 gameplay tests; must pass unmodified |

Shipped flat patterns on origin/main: `tools/storybook/{bakery,tidy,dressup,
petvet,fairies}_flat.py`, bundled `App/Resources/Games/Storybook/
storybook-{bakery,tidy,dressup,petvet,fairies,girl}.json` (+ plates),
`Tests/{Bakery,Tidy,DressUp,PetVet,Fairies}FlatTests.swift`. No salon
converter, runtime, bundled manifest, or `SalonFlatTests` exists yet.
Existing illustrated atlas: `App/Resources/Games/Salon/sprites/atlas.json`
(schema `glimmie.sprite-atlas.v1`, designHeight 834, artBox 600x660, canvas
1200x1200, 41 sprites) — this is the legacy art the flat lane replaces and
the wholesale fallback. Design doc: `docs/art/glimmie-storybook-design.md` —
Salon chapter Dusty Berry `#D4829C`, wash `#F6DEE6`, story navy `#2E4057`,
zero black ink, two-plane shading.

## Enums / coverage mapping (47/47 queue)

- Client hero 1: the live client is the shared DressUp doll `Look` seated in
  the chair (face-redesign girl, merged v1.0.367) under the strand sim.
  Staged `client/` (16 pairs: hero, hero-hairref, head, skin, 6 full
  expressions, 6 feature swaps) is reference/fallback art authored in doll
  coords — it must NOT replace the saved look/identity wholesale.
- Room 8: berry plate / wallpaper / wainscot / floor + pendant / vanity
  mirror / counter-ledge / bottles (left+right). Staged `room/` (7 pairs +
  wallpaper-tile, room-plate-berry PNG) and `backdrop/` (6 PNG: berry plate,
  window/shelf/rug cutouts, floor shadow, sunbeam overlay).
- Chair 3: chair-back / chair-front / chair-base (`chair/` 3 pairs).
- `SalonTool` 12 (order): comb shampoo shower towel dryer straightener
  curler scissors dye glitter grow clips. Staged `tools/tool-<kind>` x12
  (+ tool-star-dryer, tool-scissor-half extras; fx-foam-bubbles/mound,
  fx-sparkles, fx-water-drops; filler plant/heart-frame/towel-rail/rug/
  stool/hairtie-bow). Tip anchors (100-box) are in manifest
  `tool_tip_anchors_100box` and `SalonTool.tip` in code — code wins.
- Clips 15: `HairClip.Kind` 14 (bow flower star heart butterfly pearl daisy
  ribbon daenggi royalDaenggi pastelBow heartJewel leaf twig) + scrunchie.
  Staged `clips/clip-<kind>` x15. Clip bounds/tint roles in `ClipPainter`
  (tinted vs base layers in the legacy atlas).
- Cape/hair 2 queue: cape + hair-texture (`cape-hair/` 12 pairs incl.
  hair-back-mass, fringe, side-l/r, 6 state locks dry/wet/curly/straight/
  tangled/glossy reference). Hair itself stays the live strand sim; the
  flat replacement is the painter (manifest `hair_strand_sim_replacement`).
- `SalonFind` 6 (order): firstCut rainbowStylist bubbleWash updoArtist
  sparkleCrown salonStar. Staged `finds/find-<kind>` x6.
- Totals: manifest 86 assets; queue 1+8+3+12+15+2+6 = 47/47. Extras beyond
  queue: star-dryer, scissor-half, client-skin, 6 expressions + 6 features,
  6 hair state locks, fx/filler props x10, backdrop cutouts.

## Geometry pins (SalonBody / SalonWorld / call sites)

Design height 834 (`DesignCanvas`), art space 600 wide. `SalonWorld.k` 1.02,
headY 298, defaultCenterX 487. `SalonBody`: head center (300,287), rx 142,
ry 137, floorY 752, capeBottom 720, bodyDepth 70; hairline
(300+128s, 232+70|s|^3); capeTop piecewise (436 flat |x-300|<=34, then
0.6/2.4 slopes). Chair rect x115 y408 w370 h306, base 212,698,176x66
(manifest repo_readonly; re-verify in `SalonFurniture`). Strand sim: seg 14,
maxFree 30, kinds back/nape/side/fringe, yaw turn, pony/braid/bun ties.
Held tool scale 1.3 about tip, carried clip scale k*1.15 (SalonStage).

## Paint order (SalonStage.draw, origin/main)

Room backdrop (`SalonRoom`) -> floor shadow -> chair-base -> portrait
(chair-back -> back/nape hair -> client head/cape -> side/fringe hair ->
clips/ties -> foam/flakes; chair-front arms over cape sides) -> tie cues ->
particles/bits -> held tool/clip (front, see-through over hair). Preserve
exactly; flat art swaps inside painters only.

## Save / ids (do not change)

Game id `salon` (`SalonGame.id`). Files via `GameStorage`: `current.json`
(`SalonVisit`) and `photos.json` (`[SalonVisit]`, max 30) under game `salon`;
reads DressUp `current.json` look (game `dressup`) — never write it.
`SalonVisit` fields: id, look, hair, cape, hat, saved. `HairSim.Save`:
recipe, strands, clips, ties, flakes, layout (3), yaw; `HairRecipe`: seed,
color, length, fringe, curl, tangle; `HairClip`: kind, color, strand, node,
dx, dy, tilt, hx, hy. Legacy layout migration (layout != 3 keeps recipe
only) must keep working. Sounds: 15 `SalonSFX` wav in
`App/Resources/Games/Salon/` — untouched.
