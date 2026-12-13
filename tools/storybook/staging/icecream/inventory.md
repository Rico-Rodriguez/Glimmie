# IceCream repo inventory — verified Dec 12, 2026

Read-only against `origin/main`
`b0b3ff8cbdbba880f974c33350aa699f91abb367` (v1.0.396, Spa merged) via SSH
mothership-wsl. Re-verify against your branch base before pinning; if a value
here disagrees with the code, the code wins and the converter must fail
loudly, not silently pick one.

## Sources

| File | Lines | Role |
|---|---|---|
| `App/Sources/Games/IceCream/IceCreamModel.swift` | 566 | enums, orders, save, sounds |
| `App/Sources/Games/IceCream/IceCreamSim.swift` | 1198 | `ICGeo`, `IceSim` (`gameID = "icecream"`), held/particles |
| `App/Sources/Games/IceCream/IceCreamScene.swift` | 939 | `ICMap`, `ICScene.drawBackdrop` / `ICScene.draw`, held-item drawing |
| `App/Sources/Games/IceCream/IceCreamTreatArt.swift` | 1141 | `ICArt.drawBuild`, `drawBingsuChunk`, `drawRuns` |
| `App/Sources/Games/IceCream/IceCreamGame.swift` | 1409 | `IceCreamGame`, `IceCreamTileIcon`, `IceCreamView`, customer layer, dock |
| `App/Sources/Games/IceCream/IceCreamBuild.swift` | 410 | build state / sample builds |
| `App/Sources/Games/IceCream/IceCreamBlender.swift` | 673 | smoothie station |
| `App/Sources/Games/IceCream/IceCreamSoft.swift` | 350 | soft-serve station |
| `App/Sources/Games/IceCream/IceCreamFinds.swift` | 313 | `IceCreamFind`, sticker drawing (100x100, centered) |
| `Tests/IceCreamTests.swift` | 549 | existing tests — must pass unmodified |

Sounds: 22 `.wav` in `App/Resources/Games/IceCream/` (`IceSFX`, 22 cases).
No treasure id found in IceCream sources at staging.

## Enums (repo-exact order)

- `ICStation`: scoop, soft, smoothie, bingsu
- `ICKind`: scoops, soft, smoothie, bingsu
- `ICFlavor` (Int): vanilla `#FFF0C9`, chocolate `#8C5536`, strawberry
  `#FFA2BE`, mint `#AEEBD2`, blueberry `#A9B8F6`, mango `#FFC55C`
  (+ `bits` colors per flavor; mango bits nil)
- `ICSoft` (Int, left to right): vanilla `#FFF6DE`, chocolate `#9A6040`,
  twist (`#FFF6DE`/`#9A6040`), strawberry `#FFB3C9`
- `ICBase`: waffle, choco, cup, glass, bowl — floor -8/-8/-46/-132/-26,
  rim half-width 46/46/52/50/64, depth 146/146/70/168/76;
  `parlorBases` = waffle/choco/cup
- `ICTopping`: sprinkles, chocoSauce, berrySauce, whip, cherry, wafer,
  straw, redBean, mangoCubes, strawberries, injeolmi, condensedMilk.
  Sets: parlor = first 7; smoothie = whip/cherry/sprinkles/straw;
  bingsu = redBean/mangoCubes/strawberries/injeolmi/condensedMilk.
  Sauce colors: chocoSauce `#5A2F1F`, berrySauce `#E0305E`,
  condensedMilk `#FFF6DF`
- `ICFruit` (Int): strawberry, banana, blueberry, mango, kiwi, ice —
  radius 19/17/10/16/18/16, juice colors + strengths in code
  (blueberry handful = 4, others 1)
- `ICBingsuHero` (Int): redBean, mango, strawberry, injeolmi
  (maps to redBean/mangoCubes/strawberries/injeolmi toppings)
- `IceCreamFind`: scoopMaster, swirlStar, smoothiePop, bingsuSnow,
  rainbowSundae, happyParlor
- `IceSFX` (22): scrape, plop, clink, lever, soft, blend, chop, plunk,
  pour, shake, sauce, whip, boing, crunch, bell, nom, yay, slurp, drip,
  tub, glass, door
- Customers: `BakeryPalette.customers` (8: bunny, kitty, bear, puppy,
  panda, fox, piggy, frog) via shared `BakeryCustomerSprite`
  (eyes/mouth expression state), scale 0.62 at (879,372)

## Geometry (`ICGeo`, design points)

- counterY 662, standX 600, nozzle (600,304), dockY 740
- window (748,150,262x372), serveBell (774,520), customer (879,372)
  scale 0.62, handOff (868,492)
- Scoop tubs 2x3 centers x 112/240/368, y 432/548; tubRX 56, tubRY 21;
  dipper well (476,598)
- Soft lever buttons x 162/262/362/462, y 232, r 48
  (vanilla/chocolate/twist/strawberry left to right)
- Bingsu: snowNozzle (600,310), snowButton (454,196) r 42,
  snowChamber (536,112,128x162), snowIceTray (48,556,280x112)
- Blender: jarHome (154,566), jarH 270, jarBottomHW 56, jarTopHW 80,
  blendButton (154,616), fruit bins 2x3 x 298/392/486, y 326/446,
  milkHome (444,584)

## Save

`ICSave` = hearts, served only. File `shop.json` via `GameStorage`,
game id `icecream`. Nothing else persists — do not add keys.
