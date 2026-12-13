# Glimmie UX Lane B

Branch `astra/ux-scenes-chrome`, based on shipped 1.0.430 (`c538c21`). Six scenes: the picture picker plus five game chapters (Tidy includes Unpacking). Changes use real game data and actions, with no save schema, inventory, progress, or pricing changes.

- **Picker and chrome:** larger picture-only choices, preserved spoken titles, scroll affordance on shorter viewports. Dock guidance lights the edge without making tools float or move out of reach; reduced motion keeps the edge steady. Mounted scene prompts share a warm wood ledge.
- **Pet Vet:** first unresolved concern and its exact current tool are on the exam shelf. Tap the picture to pick the tool, then use it on the real patient. Completing all treatment moves the next patient action to the same shelf.
- **Bakery:** the exact order and the next-customer arrow live on a fixed shelf. Preparation, actual serving and scoring remain native; the chapter no longer moves on an unattended timer.
- **Tidy:** a non-automatic hint pairs the first eligible loose item with one real destination. In Unpacking, the box cue uses the same tap path as the box itself. Existing room completion remains unchanged.
- **Garden:** moved farmstand requirements off the top bar into the scene; native suggested work opens the seeds/decor tray or uses the existing best-target shovel/can action. No crop is created or marked done by the card.
- **Aquarium:** immediate reachable wish when a bearer is available, existing fulfillment reactions, and an explicit next wish. Normal tank tools and already-authored alternate wishes remain intact. Guided cards use pearls, hoop, polish when dirty, or night when the light is on.

The two JPEG sheets are composition studies, not new iOS screenshots. They are drawn from repository scene references and the candidate placements. Regenerate with:
`uv run --no-project --with pillow python docs/art/ux-scenes-chrome/review.py`

Native confirmation: on iPad, verify scene controls stay clear of gesture targets; compare correct and wrong treatment; hold the Bakery result and advance once; try second box and hinted Tidy slot; use a dry garden plant; check Aquarium completion vs tool selection and advance once; repeat home picker at 4:3 and short phone landscape. No text, reading, or timer is needed for the intended action.
