# Sunlit Storybook prompt template v2 (storybook-v2-dec11)

Frozen Dec 11, 2026 after the style-lock pass. Amendments from v1 are marked
**[v2]**. Use verbatim; record any deviation in the route log.

## Style template (prepend to every subject)

Flat geometric children's picture-book illustration in a modern Australian
animated TV style. Clean flat silhouettes made of simple rounded shapes,
exactly two tones per shape: one flat lit color and one soft shade plane.
No gradients, no watercolor texture, no paper grain, no gloss, no outlines
in black — edges are defined by color shapes, with story navy #2E4057 used
only for eyes and tiny details. Sun-baked pastel palette only: warm paper
cream #FDF8EE, Heeler sky blue #74B3E0, honey apricot #F2A45A, eucalyptus
sage #8CB88E, buttercup yellow #F4CF65, terracotta rose #E2857E, oat linen
#F4EBD9, honey-oak wood #C9A47A. Bold chunky shapes readable at small size.
No text, no letters, no watermark.

**[v2] Characters and animals only:** simplified expressive oval eyes in
story navy #2E4057 with a single small cream catch-dot, tiny simple nose
and mouth, no eyelashes, no anime eyes, no white sclera.

**[v2] Objects** (ovens, pans, clips, furniture, tools, food, accessories)
**have no faces, no eyes, and no mouths.** Never add a kawaii face to an
object. (Local Ideogram adds faces to objects unless this is explicit.)

## Expression variants (Kontext edits of an approved character)

Change ONLY the facial expression. Keep the identical body, hair, outfit,
pose, framing and background. **[v2]** Eyes stay the same navy oval style:
solid story-navy ovals with a single small cream catch-dot, **no white
sclera, no eyelashes**, no anime eyes. (The Dec 11 "surprised" proof drifted
to sclera + lashes without this constraint; regenerate under v2 before
shipping that expression as final art.)

## Subject framing

- Cutout subjects: centered, plain solid warm paper cream #FDF8EE
  background, nothing else in frame. Generators fake transparency; the
  pipeline keys/slices the cream out (tolerance <= ~20, see README).
- Sprite pages: exactly nine separate items in a neat 3 by 3 grid, wide
  even spacing, each item centered in its own cell, no grid lines.
- Backdrops: fill the whole frame edge to edge, no characters, calm empty
  stage. Backdrops ship as raster PNG, not traced shapes.

## Routes (approved Dec 11)

Local Ideogram 4.6 for bulk, NB3 Flow for heroes only, Flux Kontext for
identity/expression variants of an approved character. NB3 native 2048px
via `=s0`. Never confirm/dismiss the NB3 last-image dialog; NB3 only.
