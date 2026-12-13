# UX Lane A: Character chapters

Branch `astra/ux-character`, based on shipped **1.0.430** (`c538c21`). This folder holds the design study and browser regression harness. The native changes live in the chapter sources. Shared drawer, persistence schemas and pricing are unchanged.

## Review the rooms

Open `prototype.html` from this folder, or use the self-contained HTML produced by `review.py`. The default view opens the dressing room. For adult review, append `?chapter=fair`, `?chapter=salon`, or `?chapter=spa`; add `?sheet&chapter=...` to see a four-panel sheet. `?storyboard` shows all four in reading order. The query controls are not part of the child UI.

| Chapter | Arrival + need | Act | Delight | Next |
|---|---|---|---|---|
| **Dress Up + secondaries** | Dress the doll and reach the vanity, manicure table, pet corner, garden gate, curtains or album on the first screen. A polish bottle tells the manicure story; hand art is only on the work surface. | Each object is a one-tap, full-scene destination. In the runway, pick a look, then tap the marked carpet to walk. | A finished polish swatch, watered bloom, snapshot or runway pose acknowledges the action. | One tap back to the wardrobe, retaining the look. Runway also offers replay. |
| **Fairies** | Frame one visitor and one wish in the full room. No compact-sized gameplay inset. Put the request picture on its own shelf. | Match the tool, then tap the real destination: tea table, swing seat, wings or the guest. | The fulfilled action appears in the scene; show a short, local celebration. | Tap the big arrow for the next visitor. The four-visitor prototype deck cycles only on completion, never on a timer. |
| **Salon** | Client in the chair, wanted tool card on the vanity, current tools on the counter. | Comb then clip, rinse then comb, or place a clip. The action target is the client's hair. | Show smooth hair, a rinse cue or the worn clip as each step lands. | Another client appears with a different first request. |
| **Spa** | Visitor in a full bath scene; put the existing wish idea on the shelf rather than over a face. | Set the duck in the water, put cucumber on the eyes, or sponge then towel. Targets change with the step, not with an instruction modal. | Keep the duck, slices, bubbles or wrap visibly in the scene. | Offer the next guest without autoskipping, pressure or penalty. |

### Runway decision: keep the walk, cut the contest

The ship has a rival, scores, a trophy and rerolls (`FashionBattle.swift`). This prototype keeps the stage fantasy and makes it a two-action loop: choose a look, walk, pose, then replay or return. No ranking, voting, fail state or reward dependency. **If a nonreader can’t find both actions in the first 5 seconds of each beat, remove the runway doorway rather than restoring the contest.**

### Native integration notes

- `DressUpActivityHub.swift` / `DressUpView.swift`: replace the modal entry; preserve the native six destinations, approved hand rendering, Doll Look, camera captures and album. Prototype tap actions are proxies for native scene interactions; the sample photo is not saved.
- `FairiesGame.swift` / `FairiesModel.swift`: use existing visitor appearances, wish IDs and station actions. Lay out the current scene at viewport scale. Keep care, pinning, wing paint and tea recipes available; do not move persistent paint coordinates.
- `SalonGame.swift`: mount the goal beside the chair and complete it from the actual salon action, not the tool selection. Preserve free styling and existing hair simulation.
- `SpaGame.swift`: reuse active wish and completion events; mount the wish shelf without covering eyes or hands. Preserve free bath play, physics and optional goals.
- Native Fairy visitors rotate through the active roster to preserve a player's placed fairies. Its existing snack/swing/wing salon/tea and care mechanics, and Spa's existing bath-bomb/whale/pamper/towel routine, are reused. Samples in the study illustrate the pattern, not new native art or exact mechanics.
- Existing shared exit navigation is unchanged. The iOS app still requires a Mac or device run for type-check, hit registration and first-use discovery.

## Approval checks

Adult captions only, never in play. In 4:3 tablet, wide landscape and the 844×390 phone-landscape sample, each child control must be at least 44 px in the prototype and at least 44 pt natively. Use shapes and matching pictograms, not color alone. Doors need visible fixtures; goal cards need a shelf; result effects belong to the character or object. Wrong taps never decrement progress and show the match again.

The **under-five-second** target remains a real-device observation, not a measured result. On first exposure, with sound off and no instruction, ask a nonreader to find manicure, begin a runway walk, and help the first visitor in each chapter. Time from first full frame to first correct unaided selection; then watch whether act and next are understood. Note mistaken choices rather than counting them as failures of the child. Repeat in iPad 4:3 and wide landscape. Do not ship a hidden or unclear route.

## Reproduce

From repository root:

```sh
node --test docs/art/ux-character/model.test.js
uv run --no-project --with playwright python docs/art/ux-character/review.py
```

Set `GLIMMIE_CHROMIUM` to a Chromium-compatible executable if needed. Exports go to ignored `build/ux-character-review/`: four JPEG sheets, a printable PDF, and a self-contained clickable HTML. Browser tests exercise tap paths, keyboard return, correct tool/target combinations, wrong action handling, round wrapping, word-free controls and minimum control size. They do not run native iOS or measure human discovery.
