# Refinement samples • visual approval pending

**Review only. Do not integrate this branch as-is.** The coordinator must exclude
`.github/workflows/build-ipa.yml` from any future integration. This branch
still carries its temporary, manually dispatched, tests-only proof workflow.
Keep the destination branch’s normal build workflow. Nothing here authorizes
a merge, PR, tag or release.

Start with the [same outfit in three scenes](13-scenes.png), [jacket and
cape fit](03-outerwear.png), [manicure](08-hand.png) and [pig at the
counter](09-counter.png). The left image of each pair is the old renderer.
The right image is the proposed design, not a shipped screen.

## What to decide

1. **P0-1 · Garment fit: better, but keep the wardrobe on hold.** In
   [dresses](01-dresses.png), the heart dress now has a fitted waist and
   legs between hem and shoes. The [separates](02-separates.png) follow
   the shoulder line; jackets expose hands at their cuffs. The open vest
   intentionally shows its cream liner. [Neckwear](05-neck.png) now
   includes outlined pearls, and the balloon string and star wand meet
   the hand in [props](06-grips.png). But the pumpkin has become an
   orange flower dress, the tulip lost its petals and the bunny pajamas
   lost their hood. Restore those identities on the fitted block before
   approving the entire set. [Headwear](07-hats.png) shows the face
   and hats in context; the sunhat still sinks into the curly crown.
2. **P0-2 · Wing height: improved.** [Back pieces](04-wings.png) show the
   butterfly, angel, bat and fairy wings at the back instead of ear height.
   The backpack is mostly hidden behind the arms and torso, and the
   jewel wings still approach the lower cheeks. The unselected angel
   thumbnail nearly disappears on the cream [tray](12-trays.png).
3. **P0-3 · Hand: ready for a visual decision.** [Manicure](08-hand.png)
   shows shorter rounded fingers, a tapered wrist and polish inside the
   three sampled nails. The [menu](11-menu.png) uses the same hand
   language. This is a renderer sample, not a touch or spill stress test.
   **Interaction review required:** inherited commit `5ba41c1` removed
   skin smears, drip progression and spill undo state in `BeautyWorld`.
   That goes beyond masking polish pixels; explicitly decide whether to
   keep this behavior before any integration.
4. **P0-4 · Bakery: stronger counter, unfinished kitchen.** [Order and
   serve](09-counter.png) now have an anchored display, timber counter,
   jars, lights and a rounded customer. [Mix, bake, frost and decorate](10-kitchen.png)
   have better depth, but the fixed shadow falls behind the bowl or
   well above the plate. The narrow view crops the side shelves. The
   frosting and strawberry crowd the pig’s chin on serve.
5. **P1-5 · Other surfaces.** The activity modal hugs its six cards and
   the wardrobe has larger previews. The cape's tile is partly cut off
   at the bottom of the initial outerwear viewport. Candy stand, bedroom
   floor and park flowers read more clearly, though candy now resembles
   the bedroom. [Tidy](14-tidy.png) removes the large side seams and
   exposes the window beside the shelves. [Pet Vet](15-petvet.png)
   adds seat and floor shadows. The animated lobby hint overlaps the cat
   in this frame; this is not proof of a permanent obstruction.

## Remaining work, in order

- **P0:** Resolve the no-spill interaction decision, preserve recognizable
  clothing silhouettes, and place kitchen
  shadows at each object's actual contact point. These are drawing and
  composition issues, not reasons to change game IDs or save data.
- **P1:** Restore backpack readability and contrast on the angel tile;
  recheck crown/hat intersections and initial tray visibility. Preview
  the serving clearance and shelf crops at narrow widths. Verify lobby
  hint timing on a device. Check the cabinet and wall joins on wider
  Tidy layouts.
- **P2:** Soften repetition between the bedroom and candy room, and
  continue the paper-ledge/palette pass in Bakery controls (e.g.
  `Kitchen.swift` uses shadow radii at 132/195 and pale pink at
  1583/1601). No external asset regeneration demonstrated necessary:
  garment identity was lost in fitted vectors, not missing source files.

## Evidence and limits

The iPad simulator rendered 123 matching views twice. The compositor
places the 246 PNGs at original size, centered with a solid backing for
transparent views. 103 pairs cover 20 dresses, 18 tops with bottoms,
4 outer layers, 7 backs, 6 neck items, 18 props and 30 hats. The other
20 cover the hand, six Bakery states, menu, three trays, three
backdrops, four Tidy scenes and two Pet Vet scenes. These are selected
combinations, not every permutation. The neck meets the head at
(512, 514); the wing pivot moves from y=470 to 580 on the 1024 canvas.
Shoulder, waist, hem, ankle and sole are at y=555, 630, 754, 826 and
876 on that block. The face was not redesigned.

These are actual SwiftUI components under `RefinementProofTests`, not
full device playthroughs or hand-painted mockups. The manicure view
isolates the shared hand; the backdrop includes the doll and pet without
surrounding controls. Kitchen steps share a prepared order. Live counters
and transient hints can differ between the focused baseline and the full
suite. The 1194-point counter is centered in the wider comparison to
avoid stretching either render.

- Before: [run 49039085425](https://github.com/Rico-Rodriguez/Glimmie/actions/runs/49039085425),
  `refinement-before` with `a134bf1` app sources and the matching proof
  harness. Two focused proof methods passed.
- After: [run 49042964668](https://github.com/Rico-Rodriguez/Glimmie/actions/runs/49042964668),
  `refinement-after` at `133c718`. Both proof methods passed. Eleven
  assertions in two other methods failed: a removed neck-bridge role
  and ten bottom combinations under the open vest. `78291a4` targets the
  authored skin path without moving the neck sample, and requires only
  the vest to keep a liner (no under-sleeves or shorts). No app changes
  since these captures.
- Rebuild with local exports from the repo root:
  `python tools/storybook/staging/refinement/sheets/pair.py BEFORE_DIR AFTER_DIR`.
  The source of truth after short-lived CI artifacts expire is the
  committed set of labeled PNGs.
- [Full retest on 78291a4](https://github.com/Rico-Rodriguez/Glimmie/actions/runs/49044756414).
  The tested app, manifest, and tests are identical to the review version.
  Exact command after XcodeGen, audio conversion and selection of the first
  available iPad:

  ```sh
  xcodebuild test -project Glimmie.xcodeproj -scheme Glimmie -configuration Debug \
    -destination "id=$UDID" -derivedDataPath testbuild CODE_SIGNING_ALLOWED=NO
  ```

- Supporting checks: 11 Python tests passed, none skipped. The bundled
  DressUp manifest validated with 222 items, 20 pets, 16 backgrounds and
  zero errors. Converter sheets are local diagnostics rather than runtime
  evidence. In particular, the converter does not reproduce runtime hat
  registration. Use the iPad sheets above for visual decisions.

  ```sh
  python -m unittest discover -s tools/storybook -p "test*.py"
  python3 tools/storybook/dressup_flat.py validate App/Resources/Games/Storybook/storybook-dressup.json --dressup-json App/Resources/Games/DressUp/dressup.json
  python3 tools/storybook/dressup_flat.py sheet App/Resources/Games/Storybook/storybook-dressup.json --out-dir build/133c718-converted --bg-dir App/Resources/Games/Storybook
  ```
