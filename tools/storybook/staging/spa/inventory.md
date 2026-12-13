# Spa repo-exact inventory — origin/main d782279 (v1.0.374, verified Dec 12, 2026, read-only via SSH mothership-wsl)

Repo: `Rico-Rodriguez/Glimmie`, `origin/main` =
`d782279467e6fb0802a6fb1e780c11280da974bf` (Feather source: Glimmie 1.0.374;
Fairies flat merged). Spa queue is AFTER Garden (`astra/garden-flat`
`03cc8b9`), Aquarium (`astra/aquarium-flat` `6357e7a`), and Salon
(`astra/salon-flat`, staged alongside this branch on the same base). No
`astra/spa-flat` branch existed before this staging commit. Re-verify every
value below against the branch base when signaled; code wins over this file
and over the production manifest.

## Source files (origin/main)

| File | Lines | Role |
|---|---|---|
| `App/Sources/Games/Spa/SpaSim.swift` | 2656 | `SGeo`, kinds (category/bomb/foam/mask/toy/tool/wish), `SpaSave`, sim |
| `App/Sources/Games/Spa/SpaPaint.swift` | 1925 | `SpaPainter` (tub/girl/water/foam/mask), `ThingPainter`, `ToolPainter`, icons |
| `App/Sources/Games/Spa/SpaGame.swift` | 784 | `SpaGame`, `SpaSFX` (21), view/dock/trays, tile |
| `App/Sources/Games/Spa/SpaFinds.swift` | 325 | `SpaFind` (8) stickers, 100x100 centered |
| `Tests/SpaTests.swift` | 415 | 19 gameplay tests; must pass unmodified |

Shipped flat patterns on origin/main: `tools/storybook/{bakery,tidy,dressup,
petvet,fairies}_flat.py`, bundled `App/Resources/Games/Storybook/
storybook-{bakery,tidy,dressup,petvet,fairies,girl}.json` (+ plates),
`Tests/{Bakery,Tidy,DressUp,PetVet,Fairies}FlatTests.swift`. No spa
converter, runtime, bundled manifest, or `SpaFlatTests` exists yet. Existing
illustrated atlas: `App/Resources/Games/Spa/sprites/atlas.json` (schema
`glimmie.sprite-atlas.v1`, designHeight 834, artBox 600x660, canvas
1200x1200; duck/golden-duck/turtle/whale rigs) — legacy art the flat lane
replaces and the wholesale fallback. Design doc:
`docs/art/glimmie-storybook-design.md` — Bubble Spa chapter Heeler Sky
`#74B3E0`, wash `#DCEEFB`, story navy `#2E4057`, zero black ink, two-plane
shading.

## Enums / coverage mapping (41/41 queue)

- Girl hero 1: shared girl + spa towel turban seated at the left tub end;
  tub-front + water occlude the lower body. Staged `hero/` (8 pairs: 6
  expressions happy/zen/surprised/sneeze/giggle/cozy as feature swaps on the
  identical body, overlay-cucumbers-on-eyes, spa-swimsuit flat-lay).
  `SpaExpression` order in code: happy zen surprised sneeze giggle cozy.
- Backdrop 1: `backdrop/plate-spa-sky.png` (1536x1152 kit plate reuse).
- Tub set 6: tub-back, tub-front, claw-foot, faucet, mirror, wall-shelf
  (`tub/` 6 pairs).
- `ToyKind` 5 (order): duck boat whale turtle goldenDuck. Half sizes
  42x36 / 48x44 / 52x32 / 42x24 / 44x42; densities 0.42/0.32/0.50/0.62/0.40.
  Staged `toys/toy-<kind>` x5 (+ golden-record.json).
- `BombKind` 7 (order): rose sunshine ocean mint galaxy rainbow yuzu
  (yuzu is treasure `spa/yuzuBomb`). Staged `bombs/bomb-<kind>` x7 +
  bomb-base. Repo candy tints in code; delivered fills are Sunlit
  equivalents — tint in code to chapter values (manifest `bomb_tints_repo`).
- `MaskKind` 4 (Int order): cucumber strawberry honey blueberry. Staged
  `masks/mask-<kind>` x4 (authored faceless; generated face-bleed cells
  rejected in production, not staged). Repo tints #9CD98F/#FF9EBC/#FFD166/
  #9BB8FF; coverage grid maskCols 20 x maskRows 16 over maskRect.
- Tools 9: soap, sponge (FoamTint cloud/berry/lavender/mint), shower,
  mask, cucumbers, towel, sheepTowel, mist, wand (`SpaTool` cases; dock ids
  bomb_<kind>, soap, sponge_<FoamTint>, shower, mask_<kind>, cucumbers,
  towel, sheepTowel, mist, toy_<kind>, wand). Staged `tools/tool-*` x9.
  `SpaCategory` 4: fizz wash pamper toys. `SpaWish` 6: bathBomb foamHair
  cucumbers whaleToy cozyTowel faceMask.
- `SpaFind` 8 (order): rainbowBath bubbleCrown sneezeGiggle cucumberZen
  strawberryMask whaleFountain starPopper cozyWrap. Staged `finds/find-*` x8.
- Code shapes extra: water-surface, bubble-cluster, foam-cluster,
  steam-curl, sparkle (`code/` 5 pairs + code-records.json).
- Totals: manifest 54 assets; queue 1+1+6+5+7+4+9+8 = 41/41. Extras:
  6 expressions, cucumber overlay, swimsuit, bomb-base, 5 code shapes.

## Geometry pins (SGeo / call sites)

Stage 1024x834. Tub x 122...862, tubBottom 624, lipY 448, fullY 468,
floorY 678, water columns 148 x colW 5. Handle (836,308), spout (808,384),
plugRing (842,448), drain (802,618), mirror (528,108,220x224),
wishBubbleCenter (446,168). Doll: scale 0.78, origin (48,75.4), body
x 200...372, chinY 408; doll-coord head (300,290) rx140 ry134, eyes
(238,326)/(362,326), nose (300,362), mouth (300,388), maskRect
(158,196,284x232). Foam anchors clamp around crown/cheeks/chin, never eyes
(`SGeo.clampFoamAnchor`).

## Paint order (manifest + SpaPainter, origin/main)

Backdrop plate -> wall-shelf/mirror -> tub-back -> girl (+mask/cucumber/
sheep/foam overlays) -> water-surface -> toys/bombs in water -> foam/bubble
clusters -> tub-front -> claw-feet -> faucet -> held tool; steam/drops/
hearts/pops/hints per `SpaPainter.draw`. Preserve exactly; flat art swaps
inside painters only.

## Save / ids (do not change)

Game id `spa` (`SpaSim.gameID`), file `spa.json` (`SpaStorage.file`) via
`GameStorage`. `SpaSave` CodingKeys exactly: vol, warm, soap, foam, toys,
cucumbersOn, sheepTowelOn, sheepTowelTint, maskCov, maskKind, activeWish,
wishCompletedCount, selectedCategory, waterTintHex, waterTintAlpha,
foamTintHex, foamPuffs, starsPopped. Legacy decode defaults
(`decodeIfPresent` fallbacks) must keep working; old saves decode.
Treasure id `spa/yuzuBomb`. Sounds: 21 `SpaSFX` wav in
`App/Resources/Games/Spa/` — untouched.
