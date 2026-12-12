# Glimmie refinement pass — astra/refinement-pass

Staged Dec 12, 2026 by Muse coordinator for GPT-6.3 Astra executor.
Rico quality verdict Dec 12 12:07 HST: everything looks cheap/crappy;
clothes floating on the character, not fitted inside/on her; wings behind
her head; hand weird; Bakery shop cheap. Audience: toddler girl, age 4/5.
This is a shipped-quality defect, not a polish wish. Design law:
`docs/art/glimmie-storybook-design.md` (Sunlit Storybook flat
Bluey/picture-book: clean geometric silhouettes, two-plane tonal shading,
exact palette, zero black ink, oval eyes single catch-dot, cozy
environmental depth, pictorial gameplay, paper-ledge chrome).

Evidence in this folder (view every file before coding):
- `01-dressup-wings-green-dress.jpg` — DressUp, wings tab, green heart dress
- `02-dressup-necklace-green-dress.jpg` — DressUp, necklace tab, same outfit
- `03-salon-hand-nails.jpg` — Salon nail hand
- `04-dressup-blue-jacket-rainbow-wings.jpg` — blue jacket over rainbow dress
- `05-bakery-pig-counter.jpg` — Bakery pig customer at counter
- `06-dressup-menu-modal.jpg` — DressUp menu modal
- `07-dressup-rainbow-dress-wings.jpg` — rainbow dress, no jacket

## SAMPLE-BEFORE-MERGE VISUAL GATE (hard rule)

Character / clothing / hand changes do NOT merge on tests alone.
Executor must first produce before/after sample sheets (see Deliverables)
and STOP for Rico's visual approval via the coordinator before the
coordinator merges any character/clothing/hand change. Bakery/scene and
pure layering-anchor fixes still need before/after sheets in the report.
No merge, no tag, no release, no PR by the executor — own branch only.

## Ranked defect list (fix in this order; audit siblings, not just photos)

### P0-1. Garments float in front of the body; they are not worn
Evidence 01/02/04/07. The green heart dress is a flat triangle hung in
front of the torso: no neck/shoulder fit, arms pass outside/behind it,
no waist, hem floats above detached shoe blobs, legs effectively missing.
The rainbow outfit (07) is a white rectangle torso + stacked rainbow bands
pasted over the hips. The blue jacket (04) is a sleeveless cape/poncho
shell over the dress — arms are not inside sleeves, zipper floats, hem
sits like a bell over the skirt.
Required:
- Define explicit body anchors (neck, shoulder L/R, arm/sleeve line,
  chest, waist, hip, hem, ankle/shoe) in one shared place and fit every
  garment category to them: dress, top, bottom, outer/jacket, swim/sleep
  if present. Clothes must sit ON the body silhouette, follow torso taper,
  and wrap shoulders/arms correctly.
- Clipping/layering contract, enforced in code and tests where feasible:
  skin/body < underlayer < bottoms < tops/dress bodice < outer (open
  jackets show the layer beneath at the opening; closed jackets cover it)
  < neck items on skin/collar (never under a dress neckline, never
  floating) < hair-front where it should overlap shoulders < held items
  in the hand. Sleeves must contain the arms; arm/hand must emerge from
  the sleeve cuff, not from behind the garment edge. Dresses hide
  underlayer tops/bottoms that would poke out asymmetrically.
- Necklaces (02): selected necklace is effectively invisible / replaced
  by a white lace collar ring floating at the neck. Every neck item must
  render visibly on the neck/chest at correct scale, over skin and under
  or over collar per item type — and match its thumbnail.
- Shoes/socks anchor to visible legs/feet with contact shadow; no
  detached shoe blobs under a floating hem. Hats/bows sit on hair/head,
  balloons/wands are gripped by a hand (01 balloon string ends in air;
  04 wand hand is a circle pasted on the skirt).
- Audit ALL wardrobe items/combos for fit, not only photographed ones.
  Render a combo matrix sheet (each category x several items x skin
  tones/hair) as proof. If an asset's silhouette itself cannot fit the
  rig, list it for regeneration with evidence instead of stretching it.

### P0-2. Wings sprout from behind the head, not the back
Evidence 01/04/07. Large translucent wing ovals center at ear/head
height, framing the face like a halo; lower lobes peek behind the skirt.
Angel wings (01) shrink to tiny white scraps at the neck.
Required: wings anchor to the back/torso (shoulder-blade height, behind
torso and hair-back, in front of backdrop), scale relative to torso,
upper lobes rising beside — not behind — the head, lower lobes beside
hips. Same anchor rule for butterfly/angel/bat/backpack/cape items;
thumbnails must match stage scale/position. Check z-order vs hair-back,
arms, and held items.

### P0-3. Salon hand is a long adult hand, not a cute toddler hand
Evidence 03 (and the hand icon in 06). Long parallel fingers, rectangular
palm slab, thumb stuck on low at a stiff angle, oversized oval nails
covering whole fingertips, polish blobs spilling off the pinky nail,
odd knuckle crease lines, no wrist taper, no chubby toddler proportions.
Required: redesign the hand within flat storybook style — short plump
fingers with rounded tips, soft palm, natural thumb placement, small
rounded nails seated inside fingertips with margin, polish clipped to
the nail shape (painting cannot spill onto skin), gentle creases or
none. Keep nail hit areas generous for a 4/5-year-old. Update the menu
hand icon (06) to the same hand language. Before/after sheet required.

### P0-4. Bakery reads cheap and empty
Evidence 05 vs design doc (corner timber bakehouse, honey apricot,
tongue-and-groove walls, honey-oak floor, sunlit window depth, sunbeam,
paper-ledge chrome). Current scene: giant flat awning, bare striped
wall, one mismatched small window + one big window with flat hills, a
long empty paneled counter, a flat pig blob with stick arms, cupcake on
a thin tray stand poking through the counter, tiny bell, empty floor.
No shelves, display case, pastries, menu board, signage, jars, plants,
pendant lights, bunting, or any storytelling detail; no contact shadows
or depth planes.
Required: rebuild scene composition/richness to the design doc —
layered depth (foreground counter with display case + pastries, mid
customer + served item grounded on the counter, background shelves/
menu/window/sunbeam), warm timber + honey-apricot palette, two-plane
shading, character/pet grounded with elliptical contact shadows, props
at believable scale and anchored (nothing floating or intersecting the
counter). Audit the other Bakery surfaces/states (order, bake, serve,
decorate) for the same emptiness, not only this customer screen.

### P1-5. Cheapness audit — DressUp / Tidy / Bakery / PetVet shipped surfaces
Sweep the shipped flat surfaces of DressUp, Tidy, Bakery, PetVet against
the design doc and rank every remaining cheapness defect you find.
Known from evidence, fix or explicitly disposition each:
- 06 modal: huge empty cream slab, six cards clustered in the middle,
  vast dead space, mixed icon styles, no paper-ledge depth. Size the
  modal to content or fill it intentionally; one drawn icon language.
- 01/02/04/07 right panel: large empty cream area below items; tiny
  category icons; thumbnails that do not faithfully show the worn item
  (wings, necklaces, jackets especially). Panel should feel like a
  storybook wardrobe, not a settings grid.
- Backdrops: lollipop discs floating in the bedroom (01/02), sparse
  flat trees/hills and empty sky (04/07), weak sunbeam, character/pet
  not grounded. Layered hills/gum trees, intentional tone-on-tone
  motifs, foreground ground plane + contact shadow.
- Face/hair in evidence is improved but still check: blush smears,
  hair side volume vs hat fit, ears/stickers — only within the
  sample-before-merge gate; do not silently redraw the approved face.
- Tidy and PetVet: no new Rico screenshots in this set — audit shipped
  scenes yourself (render sheets), and report ranked defects with the
  same lenses: floating/unanchored items, empty flat rooms, mixed icon
  styles, palette/ink violations, thumbnail lies, dead panel space,
  characters/pets not grounded. Fix P0/P1 items that fit this branch;
  list the rest ranked with evidence for coordinator sequencing.
- Palette/ink/chrome: candy-pastel hexes outside the doc, black or
  near-black ink, gloss/gradients, blurry shadows instead of paper
  ledges, SF Symbol fallbacks where drawn glyphs belong.

## Scope and rules
- Branch `astra/refinement-pass` only. Never main/merge/tag/release/PR.
  Coordinator reviews, verifies, gets Rico's visual approval, merges.
- Sweeping design+code fix authorized: rendering code, anchors/scales/
  z-order, layering rules, hand redraw (vector), Bakery scene
  composition, panel/modal layout, icon consistency. Asset regeneration
  beyond vector redraws: report needs with evidence; coordinator handles
  generation. Do not invent a new art style; design doc wins.
- Gameplay, item ids, save keys, coins, unlocks unchanged. Fallback
  behavior preserved. Other games untouched except shared helpers with
  justification and identical behavior elsewhere; Tidy/PetVet changes
  only for defects found in the P1-5 audit, kept in separate commits.
- If rig proportions are the root cause of garment float, say so with
  measurements/evidence and propose the smallest rig change in the
  sample sheet — do not silently redraw the whole character.

## Deliverables / report
1. Ack first (one line), then work; do not stall silently.
2. BEFORE/AFTER sample sheets committed under
   `tools/storybook/staging/refinement/sheets/` covering at minimum:
   garment combo matrix, wings/back items, neck items, Salon hand,
   Bakery customer scene + other Bakery states, DressUp modal/panel,
   Tidy + PetVet audit sheets. Label before vs after on the sheet.
3. Full test suite run: report exact command and exact pass/fail counts.
   Converter validate/sheet re-run if manifests change.
4. Report: commits pushed (hashes), files changed, defect-by-defect
   status (P0-1..P1-5), ranked remaining cheapness list, assets needing
   regeneration, model each subagent actually ran (GPT-6.3 Astra High
   required; flag exceptions), anything assumed/inaccessible.
5. STOP after pushing `astra/refinement-pass` for coordinator + Rico
   visual approval. Character/clothing/hand changes are not mergeable
   until Rico approves the sample sheets.
