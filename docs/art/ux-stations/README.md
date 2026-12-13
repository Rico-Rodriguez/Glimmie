# Glimmie UX Lane C

Branch `astra/ux-stations`. Builds on the five Work prototype sheets in `9a7024b`, retaining that branch and its source artwork. Native changes are only in IceCream, Pizza, PotionLab, and Coloring. No shared UI, sprites, page catalog, save schemas, or economy changes.

| Chapter | Native flow |
|---|---|
| IceCream | The order appears on a counter ledge on arrival. The first unmatched part has a warm ring; the four stations stay selectable. The existing bell serves the real order. The payoff and next arrow stay until tapped. |
| Pizza | The topping ticket stays mounted in the same place through roll, prep, bake and slice. The serving bell is enabled by a real cut and calls the same slice/cheese/reward path as touch play. The next arrow waits for delivery, and timed customer replacement is off in the interactive app. |
| PotionLab | Keep the current recipe or pin a different one; add one pictured ingredient at a time, do any required heat/moon step, stir, bottle, and use the bell for a real matching bottle. Completion keeps its own arrow; advancing does not clear the cauldron or block free mixing. |
| Coloring studio | The open sketchbook has a fixed drawing region. Tools and paint wells or stickers move to the same bottom workbench. Finish adds a short check seal, saves through the existing artwork flow and returns to Pages. Catalog art and saved layers remain unchanged. |

## Tests and review

```sh
uv run --no-project --with pillow --with resvg-py python docs/art/ux-stations/review.py
uv run --no-project --with pillow python tools/storybook/test_storybook_pipeline.py
```

The existing SVGs describe the desired tablet flow. The renderer checks each source, including local-only art references, and exports four chapter sheets plus the tablet comparison. These are annotated prototypes, not iOS screenshots. Native checks still required: order/station switching and the delayed handoff, serving only a cut pizza, pinning a recipe while experimenting, tool/category switching without moving the sketchbook, persistence across return to Pages, safe-area and tap sizes on iPad. The target is unaided discovery in under five seconds; no human observation was performed in this Windows worktree.
