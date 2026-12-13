# PotionLab repo inventory — verified Dec 12, 2026

Read-only against `origin/main`
`7a6ed2c1fe7a8020e479b58a9e4df8aa6088c891` (v1.0.399) via SSH
mothership-wsl. Re-verify against your branch base before pinning; if a
value here disagrees with the code, the code wins and the converter must
fail loudly, not silently pick one.

## Sources

| File | Lines | Role |
|---|---|---|
| `App/Sources/Games/PotionLab/PotionModel.swift` | 829 | `PotionGeometry`, enums, `PotionSave`, `PotionBottle` |
| `App/Sources/Games/PotionLab/PotionSim.swift` | 1844 | `PotionSim` (`gameID = "potionlab"`), liquid/mix sim |
| `App/Sources/Games/PotionLab/PotionPaint.swift` | 1725 | `PotionPaint.drawStage` + room/creature/cauldron/tool painters |
| `App/Sources/Games/PotionLab/PotionGame.swift` | 820 | `PotionGame`, `PotionTileIcon`, `PotionSFX` (29), view/dock |
| `App/Sources/Games/PotionLab/PotionFinds.swift` | 66 | `PotionFind` stickers (10 kinds + 2 unicorn) |
| `Tests/PotionLabTests.swift` | 452 | existing tests — must pass unmodified |

Sounds: 29 `.wav` in `App/Resources/Games/PotionLab/` (`PotionSFX`, 29
cases). Legacy creature atlas rigs (dragon/frog watercolor) under
`App/Resources/Games/PotionLab/sprites/` are the fallback art.

## Enums (repo-exact order)

- `LabCreature`: unicorn, dragon, kitty, frog (expressions
  calm/blink/happy/sparkle/open_mouth/ouch; artBox 600x660)
- `PIngredient`: fairyRose, mermaidWave, starGlitter, rainbowMane,
  frostFlake, bubbleBerry, dragonChili, sleepyLavender
- `PBottleShape` (Int): round, tall, heart, star, drop, square, diamond
  (mouth -62, bottom 58, cork -78 in bottle-local space)
- `PotionKind`: love, mermaid, frost, moonlight, dream, dragon, galaxy,
  golden, rainbow, wild (10, not 11)
- `PMagic`: love, bubble, fire, glow, sparkle, frost, rainbow, sleepy
- `TransformationEffect`: bubbleFloat, rainbow, dragonFire, frostCrown,
  sleepyCloud, love, galaxy, moonlight, golden, mermaid, wild
- `BurnerLevel` (Int): off 0, simmer 1, boil 2
- Finds: `PotionKind` raw values x10 + `rainbowUnicorn`,
  `floatingUnicorn` = 12 stickers (`PotionFind.stickers`)
- `PotionSFX` (29): glug, splash, plop, drip, tink, clink, cork, pop,
  bloop, fizz, frost, chime, magic, poof, heart, boing, hiccup, shakeOff,
  yawn, shake, knob, click, whoosh, gurgle, tap, boil, sizzle, fire, stir

## Geometry (`PotionGeometry`, 1024x834 design frame)

- Cauldron center (540,432), radius 138, neck half-width 88, rimY 250,
  glass thickness 8, bottomY 570, pourTarget (540,204)
- Creature feet (185,567), scale 0.34, cushion (185,572), drop zone
  (18,118,328x484), switcher (185,638), water reset (332,570)
- tableY 620, burner (540,604), dial (398,610) r 28, valve (668,570),
  basin (694,590,48x32), drain mouth (718,576), bottle fill (704,300)
- Tasting stand: capacity 5, bottle scale 0.72, slots (824,404),
  (924,404), (794,536), (874,536), (954,536); shelves y 446 / 578
- Ingredient dock: dockY = `GameChromeLayout.dockY`, pitch 94, centered
- Liquid grid: origin (380,236), cell 8, 40x44

## Save

`PotionSave` keys (CodingKeys, do not change): bottles, nextID, volume,
pr, pg, pb, pa, doses, lightsOn, heat, made, ingredients, creature,
moonlit, creatureWish, mixProgress. File `potionlab.json` via
`GameStorage`, game id `potionlab`. Old saves must decode; do not add
or rename keys.
