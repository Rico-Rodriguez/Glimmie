# Spa — Dec 11, 2026 (asset-only, not wired/shipped)

## Hero evaluation (no NB3/Flow)
Shared girl + spa towel turban (character-wardrobe) reused; spa-swimsuit flat-lay reused as optional garment.
NB3 not required: repo seats doll at left tub end (SGeo dollScale 0.78, chinY 408, lipY 448, tub 122–862 x 448–624),
so tub-front + water occlude legs/dress hem and the standing arms-at-sides pose reads seated.
6 SpaExpressions (happy/zen/surprised/sneeze/giggle/cozy) = feature swaps on identical body, navy oval eyes +
catch-dot, no lashes/sclera. Surprised redrawn v2 (not the pre-v2 sclera/lash version). Flow lock never claimed.

## Routes
- Toys (duck/boat/whale/turtle), masks (4), tools (9), bomb-base: 2 local Ideogram 4.6 sprite pages
  (seeds 20261501–02, 1024, 12 steps), Template v2 (animal toys navy ovals; objects faceless).
  goldenDuck = gold tint of duck. Slice cream-key + vtracer + palette-snap exact/0.82/1.12, parts grouped by fill.
- Tub set (tub-back/front, claw-foot, faucet, mirror, wall-shelf), water-surface, bubble/foam clusters,
  steam, sparkle: authored flat code shapes (exact palette, two-plane) for gameplay layering/states.
- Bath bombs 7: 1 sphere shape x 7 Sunlit tints/patterns (faceless), fizz/shrink/dissolve states in code.
- Finds 8: authored code-shape stickers reusing bomb/whale/cucumber/towel motifs.
- Backdrop: backdrop-kit plate-spa-sky reuse (1536x1152 raster).

## Paint order
backdrop → shelf/mirror → tub-back → girl (+mask/cucumber/sheep/foam overlays) → water → toys/bombs →
foam/bubbles → tub-front → claw-feet → faucet → held tool.

## QA / defects
- Visual sheets cream + sky wash + hero expressions + placement proof (girl/tub/toys/tools).
- Fixed during QA: base girl closed-eye strokes layering under open eyes (stripped); bomb shade plane
  bulging outside sphere (crescent inside); faucet spout gap.
- Cream tub/cozyWrap/bubbleCrown read low-contrast on cream sheet; correct on sky backdrop (see sky wash + proof).
- Generated mask cells had eyes on all 4 mask blobs + face-like jar holes: rejected to rejected/, replaced with authored faceless masks/jar. Strawberry seed dots rearranged (face read), cucumber slices moved to corners (frog read), bubble cluster darkened to sky.
- Placement proof recomposed: girl seated behind tub-front/water, toys floating, faucet at tub right end.
- Final: 41/41 queue items, 54 manifest assets (incl. 6 expressions, overlays, code FX, bomb-base), 2 gen units accepted, 5 cells rejected/replaced, 0 remaining.
