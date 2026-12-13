# Potion Lab • web port
Native references: PotionModel, PotionSim, PotionLabFlatScene, PotionFinds. Manifest extraction includes 61 native symbols, four creature expressions per friend, day and night plates, 29 original room WAVs. SVG cauldron and animated DOM layers, independent recipe evaluator and touch/drag handler, not a guided recipe script.

| Native feature | Web | Limit |
| --- | --- | --- |
| Brewing | Eight ingredients; all ten recipes with native priority, heat and moon conditions, mixing, undo, draining, bottle colors and seven bottle shapes. Freeform non-recipe brews also work. | Animated level and blended color replace fluid grid; simplified heat, stirring and draining. |
| Visiting friends | Four switchable creatures, wishes, recipe book, bubbles, effect art, sounds and expression changes. Five-slot saved stand; serve a matching wish for 3 coins. | Nonmatches remain for experimentation except when full, when serving frees that slot. Simplified transformations persist until a pet/reset. |
| Rewards | Four coins on new recipe discovery, natively named finds and two unicorn specials. | Discovery is once per saved book, not once per process session. Shop cosmetics are a heart glow and ladle sparkle. |
| Checks | tests/real-potion-lab.spec.js covers matching, heat/light dependencies, reloading, discovery and feeding. | Browser evidence is not physical iPad proof. |
