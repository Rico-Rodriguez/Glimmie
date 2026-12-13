# Pizza repo inventory — verified Dec 12, 2026

Read-only against `origin/main`
`7a6ed2c1fe7a8020e479b58a9e4df8aa6088c891` (v1.0.399) via SSH
mothership-wsl. Re-verify against your branch base before pinning; if a
value here disagrees with the code, the code wins and the converter must
fail loudly, not silently pick one.

## Sources

| File | Lines | Role |
|---|---|---|
| `App/Sources/Games/Pizza/PizzaSim.swift` | 2446 | `PGeo`, enums, `PizzaSave`, `PizzaSim` (`gameID = "pizza"`) |
| `App/Sources/Games/Pizza/PizzaPaint.swift` | 1799 | `PizzaPaint.draw` / drawCounter / drawOven / drawCustomer / drawCard / drawTool |
| `App/Sources/Games/Pizza/PizzaGame.swift` | 1294 | `PizzaGame`, `PizzaTileIcon`, `PizzaSFX` (20), view/dock |
| `App/Sources/Games/Pizza/PizzaFinds.swift` | 303 | `PizzaFind` (6), sticker drawing |
| `Tests/PizzaTests.swift` | 505 | existing tests — must pass unmodified |

Sounds: 20 `.wav` in `App/Resources/Games/Pizza/` (`PizzaSFX`, 20 cases).

## Enums (repo-exact order)

- `PizzaStep` (Int): dough, prep, bake, slice
- `CrustShape`: round, heart, star, kitty (profile formulas n=96,
  maxR 218, rim 18 — code shapes in staging `code/crust_*.svg`)
- `SauceKind`: tomato, garlicWhite, goguma
- `CheeseKind`: mozzarella, cornCheese
- `PrepTab` (Int): sauces, cheeses, toppings
- `ToppingKind`: pepperoni, mushroom, olive, pepper, pineapple, basil,
  tomato, ham, goguma, cornCheese
- `PizzaTool`: rollingPin, sauceBrush(SauceKind), cheeseShaker(CheeseKind),
  topping(ToppingKind), cutter
- `PizzaFind`: firstPizza, doughTosser, woodFiredChef, cheesePull,
  threeStarPizzaiolo, masterChef
- `PizzaSFX` (20): knead, slap, toss, stretch, glop, spread, sprinkle,
  plop, oven, fire, sizzle, bubble, ding, crunch, roll, stretchy, snap,
  nom, yay, whoosh
- Customers: `BakeryPalette.customers` (8: bunny, kitty, bear, puppy,
  panda, fox, piggy, frog) via shared Bakery sprite, scale 0.46,
  expressions eyes open/blink/happy, mouth smile/open/chew

## Geometry (`PGeo`, 1024x834 design frame)

- Pizza center (430,408), maxR 218, rim 18, half 240, grid 96
- Customer (882,214), mouth (882,242), order card (882,424),
  action button (882,598), dockY 740
- Customer window: w 190, top 104, sill 304, frame 400x440, scale 0.46
- Oven: arch x 110-914, arch center (512,430) r 402, ovenCenter
  (512,600), ovenScale 0.92, ovenSquash 0.5, bakeTime 3.5s, fire
  (315,300), logs (315,338) in oven-local space (pin from code)
- Tool poses (manifest `tool_poses`): rollingPin 232x46 angle -0.35;
  sauceBrush ladle 76x236 rot -0.42 scale 0.78; cheeseShaker bowl
  124x80 tip+(18,-54) rot -0.36 scale 0.78; topping tip scale 1.18;
  cutter 72x230 rot -0.35 scale 0.88

## Save

`PizzaSave` = hearts, pizzas only. File `pizza.json` via `GameStorage`,
game id `pizza`. Old saves must decode; do not add or rename keys.
Treasure ids: `pizza/goldOven`, `pizza/starCutter` (pin from code).
