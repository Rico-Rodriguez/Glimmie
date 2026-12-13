# Pizza • web port
Native references: PizzaSim, PizzaFlat, PizzaFlatStage, PizzaFinds. The port extracts all 40 storybook-pizza entries, native pizzeria wall and 20 kitchen WAVs, sharing the eight native Bakery guest rigs. Dedicated SVG/DOM board with pointer capture, native sounds and large semantic alternatives; no guided scene runner.

| Surface | Port | Limits |
| --- | --- | --- |
| Orders and cooking | Eight guests, one or two wishes, four shapes, three sauces, two cheeses, ten toppings. Tap or swipe to flatten and toss. Free placement and drag painting, undo, stoking, assisted cutting or angular swipes, individual slices and new customers. | Simplified rolling, sauce coverage, heat and cheese stretch, not Swift soft-body or flow physics. Ingredient trays use pagination. |
| Persistence | Save on discrete actions and completed strokes. First slice commits 3–5 coins and immutable order receipt. Six discoveries. Star cutter and golden fire respond to shop ownership. | Not a native save import. No guarantee for in-flight pointer strokes. |
| Checks | tests/real-pizza.spec.js covers finger roll, stroke, reload, order and repeat serving; proof/real/pizza.jpg. | Desktop Chromium only until verified on devices. |
