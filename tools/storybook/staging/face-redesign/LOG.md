# Face redesign — log

- 2026-12-12 09:35 HST: Rico verdict — DressUp rescue face/heads "so ugly",
  audience toddler girl age 4/5. Face/head = failed visual gate despite
  v1.0.356 shipped.
- Mission staged by Muse: FACE-REDESIGN-BRIEF.md + evidence/ on
  astra/face-redesign from origin/main aa6e4b5.
- Executor (GPT-6.3 Astra High): Phase 1 samples first, STOP for Rico
  visual approval. No wiring/merge/release before approval.

## 2026-12-12 · Phase 1 · Round 1

Rico requested that Phase 1 proceed after the session disclosed that it
could not verify the requested model setting. This round contains only
sample renders and this entry.

- [Face variants](samples/01-face-variants.png) compares A (rounder,
  longer chin and closer eyes), B (full cheeks and a short chin), and C
  (widest cheeks and eye spacing) with the same fringe, skin and smile.
  The lower row uses the eight SKIN swatches in palette order. Blush,
  shadow and features vary by tone.
- [Hair framing](samples/02-hair-framing.png) uses B for the classic fringe,
  center part, curls, twin buns, braids and long waves. The first picker
  row holds color constant at about 108 px. The second tries different
  colors at about 80 px, including platinum, near-black and pastels.
- [Stage composite](samples/03-stage.png) uses the 1314 × 834 reference
  frame. B wears a teal bob and bunny band with the navy heart dress.
  The collar, shoulders, wings and nearby scenery were redrawn for the
  fit study. The crown-to-sole height is about 2.5 heads. This is a
  sample composite, not a capture from a modified game.
- [Expressions](samples/04-expressions.png) shows B at rest, happy with
  closed eyes, grinning, surprised, pouting and sleepy.

I chose B for the follow-up views because the cheeks stay round and the
eyes stay distinct at picker size. I opened the center part around the
cheeks and increased eye contrast on the deeper tones after inspecting
the first proofs. Checked the four final compositions at full and reduced
sizes. No game files changed.

**Awaiting Rico's visual verdict via Muse.** No Phase 2 work, merge or
release.

## 2026-12-12 · Phase 2 · approved B construction

Rico approved the sample set at 10:04 HST, relayed via Muse. The log and
sheets use **B, full cheeks** for the eight skins, hair, expressions and
stage, so that is the construction used here. No raster sample is game art.
The feature branch incorporated the requested 07bc608 before wiring;
main itself was not changed. The subsequent Feather-only c95ed60 was not
part of the pin.

- Rebuilt the five round silhouettes with small ears, two warm planes,
  eye centers (240,318)/(360,318), nose at y337, smile at y368, and a
  short rounded chin at y422 for the leading face. The original starter
  IDs now select an open bright eye with two tiny lashes and **one** cream
  reflection, a soft smile, and a translucent skin-specific flush.
  Intentional alternatives such as the cat smile remain selectable.
- Recut all 16 fringe and 18 back IDs. The matching front on a back cut
  is replaced by an explicit fringe, never painted underneath it. The
  authored ordering remains back, body, face, eyes, front, accessories.
  Headwear, earrings, glasses, shoulders, lip paint and eye interactions
  use the revised anchors. Persisted lipstick coordinates are not rewritten.
- Refreshed the 600×900 vector bundle and projected 96 head items into
  the 1024 flat manifest. The projection runs on a full production build;
  for a head-only refresh from this checkout, run:

```sh
python3 -B tools/dressup/build.py
python3 -B tools/storybook/dressup_flat.py head App/Resources/Games/Storybook/storybook-dressup.json --dressup-json App/Resources/Games/DressUp/dressup.json
python3 -B tools/storybook/dressup_flat.py validate App/Resources/Games/Storybook/storybook-dressup.json --dressup-json App/Resources/Games/DressUp/dressup.json
python3 -B tools/storybook/test_storybook_pipeline.py
```

Both resources rebuilt byte-for-byte twice (236 selectable picks, 23
categories; flat: 222 items, 20 pets, 16 backgrounds, 0 errors). Compared
against 07bc608: 240/240 legacy resource IDs and 222/222 flat IDs retained;
category arrays, palettes, patterns, pet data, flat body and backgrounds
unchanged. 10 open eye styles each have exactly one contained paper dot
per oval; 2 closed styles have none. All 11 Python regressions passed.
The first branch run was superseded when a preflight check caught an
ear-fold path wider than the cheek contour. Split the folds, select the
cosmetic clip by role, and test that the true contour contains the mouth.

### Simulator review

The first complete simulator pass at 9f8f2a7 ([run 49022393801](https://github.com/Rico-Rodriguez/Glimmie/actions/runs/49022393801))
passed 468/468, but the fitted single-piece earmuff trace covered the outer
eyes and the cat-eye rims crossed the pupils. The round and novelty frames
also had opaque lenses. Rather than stretch the cups to twice the width
of the head, f7dca9c uses the corresponding head-anchored vectors from
the fallback generator, preserving the overall colorways. This adds five
accessories to the original 91 projected records. Earmuff centers are
(337,398) and (687,398); the glasses move up 5 flat units to center on
(437,408) and (587,408). Star and heart lenses retain 50% and 55% tint;
sunglasses remain opaque by design. No other item changed in that pass.

Added a regression for eye clearance and uncolored frame strokes. Also
sampled the revised paths independently at the eye, catch-dot and motif
centers across the open styles and at both side edges for the earmuffs:
0/308 sample points hidden by the cups or opaque rims. Repeated the
96-item projection, byte-identical, and reran validation (0 errors) and
the Python suite (11/11). The visible review is separate from those tests.

The proofs below use bundled resources with actual simulator painters,
not the concept compositor. The stage is the gameplay column without the
tray or animation. The approved study illustrated a white collar, different
wings and two-tone bunny ears; the game retains its existing wardrobe,
wing and bunny assets and selects the saved dyes and patterns. Its head
is slightly smaller and lower than in the study to fit the live shoulders.
The ears sit against the crown, the eyes stay open at rest, and the
small pet is below and to the right of the dress. The tone strip retains
warm blush, one clear reflection per open oval and a readable smile on
both extremes. The 100-point picker shows the distinct fringes, braids,
tails, buns and long silhouettes. SalonPortrait was checked at skin 0,
3 and 7: the shared face fits beneath its simulated fringe. Salon hair
and cape rendering are intentionally still Salon's own.

### Final code verification: f7dca9c

[Run 49024198260](https://github.com/Rico-Rodriguez/Glimmie/actions/runs/49024198260)
passed: **469 iPad simulator tests, 0 failures (0 unexpected), 273.945 s**
including all four proof fixtures and the frame-clearance regression.
The artwork job and unsigned Release IPA build passed. Publishing skipped.

```sh
gh workflow run build-ipa.yml --repo Rico-Rodriguez/Glimmie --ref astra/face-redesign -f run_tests=true
# Runner selects an available iPad via simctl, then runs:
xcodebuild test -project Glimmie.xcodeproj -scheme Glimmie -configuration Debug -destination "id=$UDID" -derivedDataPath testbuild CODE_SIGNING_ALLOWED=NO
```

Reviewed the eight PNGs from the simulator attachment export:

- [Stage](sheets-after/stage.png), [eight outfits](sheets-after/wardrobe.png)
- [All eight tones](sheets-after/tones.png), [expressions](sheets-after/expressions.png)
- [All 34 hair IDs](sheets-after/hair.png), [100-point pickers](sheets-after/pickers.png)
- [Accessories](sheets-after/accessories.png), [Salon](sheets-after/salon.png)

The final earmuffs leave both eyes uncovered. The round and cat-eye frames
sit around, not across, the pupils; the tinted lenses let the eyes show
through. The proof-only workflow export was restored to the pinned baseline
after retrieval. The test fixtures still attach the PNGs to xcresult.
These are simulator component captures, not a physical-device playthrough
or a new visual sign-off. Left for coordinator review, not merged or released.
