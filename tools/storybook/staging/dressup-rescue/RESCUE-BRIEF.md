# DressUp visual rescue brief — astra/dressup-rescue

Staged Dec 12, 2026 by Muse coordinator for Dot/GPT-6.3 Astra.
Rico's verdict on shipped DressUp flat (v1.0.330 + QA v1.0.348), Dec 12
06:42 HST, in his words: "looks absolutely horrible". Evidence screenshot:
`rico-screenshot-2026-12-12.jpg` in this folder. This is a quality defect
in shipped work, not a work-in-progress. Fix it to the design doc standard:
`docs/art/glimmie-storybook-design.md` (Sunlit Storybook flat Bluey/
picture-book: clean geometric silhouettes, two-plane tonal shading, oval
eyes single catch-dot, exact palette, zero black ink, storybook rooms/
landscapes with layered hills/gum trees/sunbeams, pictorial gameplay).

## Visible defects in the screenshot (fix all; audit for siblings)

1. HAIR HAS NO VOLUME. Equipped hair renders as a thin teal swoosh/cap on
   top of a huge bare forehead/face. No hair-back layer visible behind
   head/shoulders, no side volume, hairline sits wrong. Every hair style
   must read as a full hairstyle: back layer behind body, front/fringe
   layer over forehead, sides framing the face. Check hairBack/hairFront
   split, anchors, scale, z-order, and whether back layers are clipped,
   mis-scaled, or simply not drawn at stage size.
2. FACE IS OFF. Half-lidded odd eyes (lashes/brows merging into eye shape),
   streaky blue/pink blush smears across cheeks, tiny mouth lost, ears with
   heart stickers floating. Face must match design doc: simple navy oval
   eyes with single catch-dot, clean small mouth, soft round blush (not
   streaks), brows only where intended. Check expression/face-feature
   layering, cover ellipses, and makeup (blush/eyeshadow) rendering.
3. GARMENT LAYERING WRONG. Navy heart dress renders OVER a white shirt
   whose sleeve/shoulder pokes out on one side only; dress straps/neckline
   fight the underlayer. Define and enforce layering rules: underlayer
   hidden under dresses/one-piece, tops/bottoms/outer ordering, sleeves
   symmetrical, neckline/waist anchors aligned to body. Audit all
   dress/top/bottom/outer combos, not just this one.
4. ACCESSORY SCALE/ANCHORS. Bunny-ear headband is oversized, band sits
   across forehead/hair swoosh instead of on head, ears disproportionate.
   Audit hats/headbands/bows/glasses/earrings/neck items for scale vs head
   and anchor placement; thumbnails and stage must agree.
5. PET PLACEMENT/OVERLAP. Pet overlaps character center-stage wearing a
   dress-like item that reads as a second character; star glasses + wizard
   hat stack cluttered. Pet should sit beside character at consistent
   baseline/scale, pet wear anchored to pet body, no occlusion of the
   character's outfit. Check pet canvas normalization (600x660), stage
   position, z-order vs character.
6. THUMBNAILS LIE. Hair thumbnails all look like identical tiny caps on
   bald heads; they do not show the actual hairstyle volume/shape, so
   choosing hair is blind. Thumbnail rendering must show each item
   faithfully at readable scale (crop/zoom to item, include back layer for
   hair, correct colors). Audit thumbnails for all categories.
7. BACKDROP SPARSE/EMPTY. Flat sparse trees, random confetti dots/ovals
   floating, huge empty sky, no layered hills depth, no sunbeam, ground
   reads as two flat blobs. Backdrops must match design doc: layered
   hills, gum trees with canopy volume, sky gradient bands or flat wash
   with intentional motifs (tone-on-tone, not random confetti), sunbeam,
   foreground ground plane anchoring character+pet with contact shadow.
   Audit all 16 backgrounds, not just this outdoor one.
8. MIXED ICON STYLES. Panel category icons mix flat glyphs, detailed
   mini-illustrations, and a realistic eye; bottom bar icons inconsistent.
   One drawn flat icon language everywhere in DressUp chrome/panel,
   ChromeIcon style, consistent stroke/fill/palette.
9. PROPORTIONS. Head dominates, body short, arms mostly hidden behind
   dress/pet. Within existing rig constraints, rebalance stage scale/
   positioning so character reads as a storybook girl, not a floating
   head. If rig proportions themselves are the root cause, say so with
   evidence and propose the smallest rig change; do not silently redraw
   the whole character without coordinator approval.

## Scope and rules

- Branch `astra/dressup-rescue` only. Never main/merge/tag/release/PR
  unless coordinator says so. Coordinator reviews, verifies, merges.
- Sweeping design+code fix is authorized and expected: rendering code,
  anchors/scales/z-order, layering rules, thumbnail renderer, backdrop
  composition, icon set. Asset redraws/regeneration: report what needs
  regen with evidence; coordinator handles generation (local Ideogram/NB3)
  and stages replacements. Do not invent a new art style; design doc wins.
- Gameplay, item ids, save keys, coins, unlocks unchanged. Fallback
  behavior preserved. Other games untouched except shared helpers with
  justification and identical behavior elsewhere.
- Parallel with PetVet mission: keep branches/commits separate; if capacity
  forces sequencing, say so and prioritize by impact (hair/face/layering
  first).
- Verify: full test suite green (report command+count), converter
  validate/sheet re-run if manifests change, and BEFORE/AFTER visual
  proof: render stage sheets (character with several hair styles, outfit
  combos, accessories, pet, backdrops, thumbnail grid) from the bundled
  manifest/runtime and commit them under tools/storybook/staging/
  dressup-rescue/sheets-after/ so coordinator can compare against the
  evidence screenshot. Simulator/device screenshots if feasible in your
  environment; sheet renders are the minimum.
- Report: commits, files changed, defect-by-defect fix status (1-9 above),
  test results, sheet locations, model each subagent actually ran
  (gpt-6.3-astra required; flag exceptions), assets needing regeneration,
  anything assumed/inaccessible.
