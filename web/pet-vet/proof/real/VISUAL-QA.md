# Pet Vet and Bakery · visual evidence

These are **historical simulator / live web** comparisons, not proof that the web app matches the current iPad build. The current native source target is `9f88ae4d7fd75326ee1c1a14ce620f6c8eaffcfe` (1.0.452). No current iPad Simulator or physical-device run was available here. The November images predate the latest Sunlit artwork and control changes; do not attribute every visible difference to the port.

## What was compared

The iPad JPEGs were committed by GitHub Actions on November 19, 2026, in [e06a997](https://github.com/Rico-Rodriguez/Glimmie/commit/e06a997dd75ad58d5f0a75a6534a598875a2fb4f), parent `c3b70cfc59f4638e09ecae3c89cf87e06d4e4991`. The [original workflow](https://github.com/Rico-Rodriguez/Glimmie/blob/e06a997dd75ad58d5f0a75a6534a598875a2fb4f/.github/workflows/build-ipa.yml#L169-L201) boots an iPad simulator, launches each game and captures its screen via simctl. The comparison test verifies original JPEG SHA-256 digests, trims only the black letterbox (rows 306–1093 inclusive at full width), and scales to a 1024 × 768 comparison frame. The web side uses normal in-game taps in a fresh Chromium context, no browser screenshot fixtures or pasted artwork. Persisted state must match before the pair can be generated.

- [Kitty exam](pet-vet-comparison.jpg). Native: [petvet-2-exam.jpg](../../../../docs/screenshots/petvet-2-exam.jpg), `-game petvet -vetPatient kitty`. In both frames Kitty has a sprain at `pawL`, a scrape at `sideR`, and neither has been treated. The native patient switch does not pin random ailments, so a newly captured Kitty may not match. The web opening visit is deliberately repeatable.
- [Cupcake mixing](bakery-comparison.jpg). Native: [bakery-3-mix.jpg](../../../../docs/screenshots/bakery-3-mix.jpg), `-game bakery -bakeryStep cupcake 0`. Both show the empty bowl **before adding any ingredient** while making a cupcake. Bear's request is deliberately a different treat: cake, pistachio, mint frosting, flower. Verified from the native customer 2 / seed 11 order generator and the web's named Bear equivalent. The web's four-visible choice limit means the fifth ingredient appears after a selection.

## Observed visual differences

- **Pet Vet:** The web rendition has a larger, flatter orange cat, heavier brow shapes, a raised exam table and a textured windowed clinic instead of the historical floor mat and striped wall. The injury placements correspond, but the paw callout and help strip are new. The historical view exposes twenty tools in two ten-icon banks; the browser uses two paged pairs to protect target sizes. A single still cannot prove identical blink, held-tool, stroke or celebration timing.
- **Bakery:** The old blue checkerboard, heart-patterned bowl, ingredient bubbles and full ticket differ from the web's warm striped awning, kitchen window, mint bowl, tool cards and compact station hint. The primary mixing vessel is still separate from the ingredient rack. The recipe and order state agree; these are not pixel-identical renders.
- [Waiting room](pet-vet-lobby.jpg) and [bakery counter](bakery-counter.jpg) are web-only context. No comparison is implied: the archived lobby has a different set of untreated cues and the archived counter shows a ready chocolate cake rather than a new order.

## Recheck

From `web/pet-vet`, run `npm run build`, then `npm test -- --workers=1`. A normal run leaves fresh evidence under `test-results/real`. To regenerate these tracked images intentionally, set `GLIMMIE_PROOF=1` for that test invocation. [Capture harness](../../tests/real-parity.spec.js) checks both game states and waits for CSS plates, images, fonts and external SVG geometry to finish loading.

For current-native sign-off, run 1.0.452 on an iPad simulator or device, capture these same states with the exact saved Kitty fixture, and compare again. Also verify VoiceOver/Switch Control, actual haptics and audio, sustained-play frame pacing, PWA installation and interruption recovery on iOS. The browser suite checks byte-for-byte native WAV inclusion, not a one-for-one match of every sound trigger.
