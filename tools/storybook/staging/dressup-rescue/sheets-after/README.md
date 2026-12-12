# DressUp · before and after

| Before · shipped game | After · static stage |
| --- | --- |
| ![Rico's game screenshot](../rico-screenshot-2026-12-12.jpg) | ![Reconstructed park look](reference-stage.png) |

The after image is the **stage column only** of an 1812 × 834 design canvas.
The teal curls, swept fringe, bunny ears, heart dress and costumed rabbit
are inferred from the screenshot, not recovered from a save. Compare the
picker and controls separately below.

[Wardrobe and expressions](wardrobe.png) · [Front and back hair picker](hair-picker.png) · [Controls and sample items](controls.png) · [All 16 scenes](scenes.png)

# Review notes · simulator run 49003563205

Pass with reservations. In the park, garden, forest, snow and night
backgrounds, a small yellow oval remains visible in the sky. In the
reference look, the cat-eye and shadow combination leaves a detached
wedge above each eye. The images preserve both issues for separate polish.

Run `DressUpRescueProofTests` on the iPad simulator and open the test
attachments in the Xcode report to reproduce these sheets. Strip the
`dressup-proof-` prefix from the five PNG names on export. The tests use
the app's bundled art via SwiftUI ImageRenderer and label the grids outside
the game. They show fixed poses without live motion, pinned companions,
or overlays. They do not test touch handling or replace a device playthrough.
