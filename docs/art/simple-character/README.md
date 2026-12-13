# Simplicity Lane A

On `astra/simple-character`, based on 1.0.441 (`f69f1b6`). Only the named chapter surfaces and pet wardrobe are changed. Existing standalone photo, makeup, playhouse, gallery and sticker-book screens retain their own controls.

- **Room controls:** one small non-interactive goal chip, one guided next tap, and up to four actionable pictures. Inventories are paged two at a time, with one more and one back. Secondary chrome softens after idle time. Reduce Motion replaces the pulse with a steady outline.
- **Dress Up:** the live doll takes the width that the old panel occupied. Try the next dress, enter the paged wardrobe, visit a destination, or go home. Existing saves, scene and outfit IDs are reused.
- **Pet wardrobe:** full-room pose at a common floor line; garments appear in worn thumbnails and on the same animated pet. Caps, collars, body and back accessories are tightened around species landmarks. Care, companions, colors and patterns remain reachable.
- **Fairies:** removed the compact rim from the stage draw. The max of three applies to restored spots, invites and placement. All fairy choices and per-fairy art data remain. Tea, wings, visitors and their existing completion logic remain native.
- **Salon/Spa:** use the actual client action or bath wish. Tool modes are paged. Spa has a dedicated reset/keep decision and suppresses the extra faucet pulse while guided. Reset uses the existing warm bath path, preserving the wish counter.

## Verify

`uv run --no-project --with pillow --with resvg-py python docs/art/simple-character/review.py` makes the composition proof in `build/simple-character-review`; it is not an iOS capture.

For native QA on Mac: generate the existing project and run the Glimmie test scheme, including `CharacterSimplicityTests`, existing `FairiesTests`, `SpaTests`, `SalonTests` and the DressUp fit suites. Check phone landscape and iPad for the choice count, isolated pulse, touch targets, idle fade, each step of a fresh bath, and kitty/puppy/bunny/broad-body wardrobe fit. Verify older fairy saves and wing/tea progress. An iOS compile and device walkthrough are required before declaring merge readiness.
