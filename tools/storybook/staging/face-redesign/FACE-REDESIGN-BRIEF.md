# Glimmie — Face / Head Redesign Mission Brief

**Verdict (Rico, Dec 12, 2026, 09:35 HST):** the DressUp rescue face/heads are
"so ugly". Audience is a toddler girl, age 4/5. The face/head is a **failed
visual gate** even though v1.0.356 shipped. Green tests do not rescue an ugly
face. This mission redesigns the doll's face and head until a 4–5-year-old
would point at her and say "cute" — and until Rico says so himself.

**Executor:** GPT-6.3 Astra High only (Dot, or a ChatGPT Work chat driving the
repo through the dot_to_pc MCP bridge). No 6.2, no Codex, no other model.
**Branch:** `astra/face-redesign`, cut from `origin/main` (aa6e4b5, v1.0.356).
Work only on that branch. **Never** commit to `main`, never merge, never
release. Muse supervises, reviews diffs, and merges only after Rico's visual
approval.

**Source of truth for style:** `docs/art/glimmie-storybook-design.md`
(Sunlit Storybook). This brief adds the face/head specifics the design doc
does not cover; where they conflict, the design doc wins on palette/ink and
this brief wins on face construction.

---

## 1. Evidence — what failed

In `evidence/` next to this brief (staged at
`tools/storybook/staging/face-redesign/evidence/` on the branch):

| File | What it shows |
|---|---|
| `rico-before.jpg` | Rico's before shot that triggered the DressUp rescue |
| `reference-stage.png` | Current shipped doll on stage — the face that failed |
| `hair-picker.png` | All hair front/back styles as picker thumbnails |
| `wardrobe.png` | Wardrobe sheet with the current head |
| `scenes.png` | Scene sheet with the current head |
| `controls.png` | Controls sheet with the current head |

Diagnosis of the current head (see `reference-stage.png`, `hair-picker.png`):

1. **Pointed heart-shaped chin.** The jaw tapers to a point; cheeks are flat
   planes, not round. Reads older, sharp, a little uncanny — not toddler.
2. **Half-lidded, side-glancing eyes.** Grey lid planes sit over the top of
   the eyes and the brows angle down toward the nose. Default expression
   reads sleepy/suspicious/smug, not happy. A default face must read
   *delighted to see you*.
3. **Wavy "cat" mouth as the resting mouth.** Combined with the lids it reads
   as a smirk. Resting mouth should be a small, soft, open-ish smile.
4. **Hair is a flat scalloped cap.** Same broccoli silhouette on nearly every
   front style; no volume at the crown, no locks framing the cheeks, no
   separation between front and back hair. Thumbnails are indistinguishable
   (`hair-picker.png`: hf_classic through hf_spiky all read as the same cap).
5. **Protruding round ears** sticking out past the hair with earrings on them,
   widening the head at the wrong height.
6. **Head/body proportion is off.** Head is wide but the face features sit in
   a low, compressed band, so she reads adult-chibi rather than toddler-cute.

Do not tweak around the edges of this. Rebuild the head construction.

---

## 2. The target: cute toddler-girl, Sunlit Storybook flat

Flat picture-book style only (Bluey / modern picture book), per the design
doc: clean flat geometric silhouettes, two-plane tonal shading (lit plane +
soft shade plane), **zero black ink** — warm story-navy `#2E4057` / cocoa
`#5B534C` line work, warm paper `#FDF8EE`, sun-baked pastels. No watercolor,
no gloss tubes, no gradients-as-shading, no anime.

### Face construction

- **Soft round face.** Cheeks are the widest part of the face and visibly
  round — a gentle circle/oval, not a heart, not a square. Chin is small,
  short, and rounded; no point, no jaw angle. Forehead is generous (toddler)
  but curved, not a flat wall.
- **Features sit low.** Eyes on or just below the vertical midline of the
  head; mouth close under the nose area, well above the chin. Big forehead +
  low features = toddler. High features = adult. This is the single biggest
  lever — get it right in the samples.
- **Big appealing eyes, design-doc compliant.** Simplified expressive ovals
  in `#2E4057` family with **one** crisp cream catch-dot per eye
  (`#FDF8EE`). No multi-bubble anime gloss, no sclera-heavy white ovals with
  a small iris floating in them, no tube highlights. If a colored iris is
  kept, it fills most of the eye shape; the eye reads dark and shiny from
  across the room. Eyes are large relative to the face and spaced wide
  (toddler), with clear white/cream space between them for the nose.
- **Gentle brows and lashes for a 4–5-year-old.** Brows: short, soft, high
  arcs, low contrast (hair-tinted, semi-transparent), never angled down
  toward the nose in the default. Lashes: a soft upper-lid line with at most
  2–3 tiny flicks at the outer corner. No winged liner, no heavy mascara
  look, no grey lid plane covering the eye. Default eyes are fully open and
  bright.
- **Tiny nose.** One small soft mark — a tiny curve or dot in a warm shade
  tone. No nostrils, no bridge lines.
- **Small smile.** Resting mouth: a small, soft, upward smile, slightly open
  is fine (tiny tongue plane ok). Warm cocoa/terracotta line, rounded ends.
  Not a wavy cat mouth, not a smirk, not a wide grin as the default.
- **Soft blush.** Two soft round/oval blush planes high on the cheeks under
  the eyes, peach/terracotta at low opacity, edges soft. Blush is part of
  the default face, not an optional extra that has to be equipped to look
  alive. It must work on every skin tone (adjust hue/opacity per tone, not
  one pink stamped on all).
- **Ears small and mostly tucked** under/behind hair; if visible, small
  semicircles at eye-to-nose height, not discs past the hair silhouette.
  Earrings, if kept, sit on the ear, not floating.

### Head/body proportions

- Toddler-cute, roughly **2.5–3 heads tall** total, head clearly large
  relative to torso, short neck mostly hidden by chin/hair, small rounded
  shoulders. Not adult proportions with a big head pasted on, not uncanny.
- Head width vs. shoulders: head wider than shoulders is fine and cute;
  ensure dresses/collars still sit naturally under the chin (check against
  `wardrobe.png` outfits).
- The head must survive every existing anchor: hair front/back, hats/bows/
  headbands (bunny ears in `reference-stage.png` sit correctly, not floating
  or sunk), glasses if any, earrings, scene scale in `scenes.png`.

### Hair framing

- **Volume front, back, and sides.** Crown has height and roundness; side
  locks frame the cheeks and come *forward* of the ears, tapering softly;
  back hair is a separate, larger silhouette behind the shoulders so the
  head reads 3D-flat, not a cap on a ball.
- Front fringe/bangs end well above the brows with a soft, varied edge —
  rounded clumps of *different* widths, not a uniform scallop stamp. A
  center part, side sweep, blunt fringe, wispy fringe, and curly fringe must
  each have a genuinely different silhouette.
- Two-plane shading inside the hair: one soft shade plane + one light plane
  following the form. A few strand lines maximum, low contrast. No glossy
  tube highlight band across the crown.
- Every existing hair style id (`hf_*` fronts, `hb_*` backs — see
  `hair-picker.png`) keeps its id and general concept (buns stay buns,
  braids stay braids, afro stays afro) but is redrawn on the new head.
  Hair color range in `tools/dressup/colors.py` must all read well,
  including near-black, platinum, and the fantasy pastels.

### Expressions — all of them

Redraw/retune every face category on the new head, keeping existing ids:
eye styles, closed eyes, happy eyes, all mouths (`m_smile`, `m_open`,
`m_cat`, `m_o`, `m_grin`, `m_tongue`, `m_fang`, `m_pout`, `m_wavy`,
`m_kiss`, `m_big`, `m_tiny`), all brows (`br_soft`, `br_happy`,
`br_worried`, `br_angry`, `br_short`, `br_none`), all blushes (`b_soft`,
`b_lines`, `b_freckles`, `b_hearts`, `b_stars`, `b_rosy`, `b_none`).
Even "angry"/"worried" stay toddler-cute — pouty, never scary or mean.
No expression may reintroduce half-lidded smugness as a side effect.

### Skin tones

Full existing range (`SKIN` in `tools/dressup/colors.py`, 8 tones from
`#FFEBE1` to `#6C402E`) must each look cute and healthy: blush, nose, mouth,
and shade planes tuned per tone; no ashy/grey shade plane on deep tones;
catchlights and eye contrast hold on every tone.

### Thumbnails must read cute at small size

Hair-picker and face-picker thumbnails are where a 4-year-old actually
chooses. At picker size (~80–120 px): the face must still read happy, each
hair style must be distinguishable by silhouette alone, and no style may
read as "same cap, different label". If a style only works big, it fails.

---

## 3. SAMPLES FIRST — hard gate

**Do not wire anything into the game, do not merge, do not release, until
Rico has approved sample renders.** Tests passing is never approval for face
changes.

Phase 1 deliverable — sample renders only, committed to
`astra/face-redesign` under `tools/storybook/staging/face-redesign/samples/`:

1. **Face variants sheet** — at least 3 distinct face constructions
   (different cheek/chin/eye-spacing takes) at large size, default
   expression, same hair, same skin tone, side by side, labeled A/B/C.
   Include one row showing the leading variant across all 8 skin tones.
2. **Hair framing sheet** — the leading face with at least 6 hair styles
   (classic fringe, center part, curly, buns, braids, long/wavy) at large
   size **and** at picker-thumbnail size, so small-size readability is
   judgeable.
3. **On-stage screenshot** — the leading face + one hair style + one dress
   composited on the DressUp stage at real game scale (compare directly
   against `evidence/reference-stage.png`).
4. **Expression strip** — default, happy/closed, open-mouth grin, surprised
   O, pout, sleepy — on the leading face.

Then **STOP**. Report the sample paths and wait for Rico's visual approval
(relayed by Muse). Iterate on samples as many rounds as he asks. Only after
explicit approval does Phase 2 start.

Phase 2 (only after approval): wire the approved construction into the real
generators (`tools/dressup/body.py` head anchors, `face.py`, `hair.py`, and
any Swift mirror such as `DressUpArt.swift` shades), regenerate assets,
update/extend tests, run the full test suite, and leave the branch ready for
Muse to review and merge. Still no merge/release by the executor.

---

## 4. Constraints

- Keep all existing item ids, categories, and save keys stable. This is a
  redraw, not a re-catalog.
- Vector/flat pipeline stays vector/flat. Do not introduce raster face art,
  photo textures, or a new rendering path.
- Respect existing z-order layering (back hair < body < face < front hair <
  accessories) unless a sample proves it must change — flag it, don't
  silently restructure.
- Other games that reuse the doll/face (Salon, Fairies, Spa, etc.) must not
  break; check at least one other consumer in Phase 2 and note it in the
  branch log.
- Log progress in `tools/storybook/staging/face-redesign/LOG.md` on the
  branch: what was tried, sample paths, Rico's verdicts as relayed.
- If the head anchors (`HEAD_PTS`, `EYE_L`, `MOUTH` in `body.py`) move,
  every dependent item (hair, hats, glasses, earrings, collars) is in scope
  to re-fit. No floating accessories.

## 5. Definition of done (Phase 1)

Sample sheets 1–4 above exist on `astra/face-redesign`, are visually
self-checked by the executor at full size and thumbnail size, and are
reported with exact paths. Rico's approval (or next-round notes) is the
only thing that opens Phase 2.
