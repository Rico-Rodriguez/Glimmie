# Native → browser-real • web implementation tracker

Reference: Glimmie 1.0.452 at 9f88ae4d7fd75326ee1c1a14ce620f6c8eaffcfe. Phase 2 targets the 1.0.457 source at 4945a700 without changing the native checkout. The checks below distinguish implemented behavior from visual or device certification. **Neither game has verified native parity.** Current iOS captures and device verification remain open; they are not prerequisites for independent web implementations.

## Pet Vet • partial

| Native feature | Web status | Difference / unverified behavior |
|---|---|---|
| Clinic, bench and exam | 98 entries from the production Storybook set; local plates, props, tools, patients and layered PixiJS 8 exam | Inventory is not proof that every drawing, mask, variant, navigation icon or native pose is reproduced. Bench pages replace the full waiting bench. |
| Sixteen patients and rotating cases | Reproducible opening lineup, then randomized 2–3 ailments, disjoint positions, cold/toothache exclusion, independent target order | Opening fixture and selection order differ from iOS randomness. |
| Mud, thorns, scrape, cold, toothache | Sponge and rinse or towel; tweezers; swab and dressing; thermometer, syrup, tissue with early wipe; ice and brush | A single drag now crosses multiple matching targets. Reach, rinse cone, hold time and rub thresholds follow Swift. Pointer coalescing, stream droplets and contact on entry differ. |
| Fleas, rash, tummy, sprain, leaves | Comb, cream, stethoscope then syrup, ice then wrap, brush; spot-specific tap, timed contact and travel | Activity-specific rednose, lather, swelling, swirl, flea motion and dressing layers respond to progress. Native particle and cloth physics differ. Direct assisted actions can finish a stage in one press. |
| Twenty tools and pamper | Paged trays of four, aligned tips, dragging, illustrated assist, pat, bow, treat, spray, feather, custom bandages | Native grouped shelves, hand movement, water, cloth, sparks, mood choreography and optional heartScope/bowBandage upgrades not fully reproduced. |
| Drawn patient feedback | Landscape hero fit to the native 834-point stage and 50-point margin with the 612×250 table; eye movement, blink, bob, expression changes, 17 local WAVs | Timing, expression and sound mix differ. No guarantee of matching every cue. |
| Checkups and care book | Protected first portrait, visit archive and return, separate medical and custom stickers, removal controls, local finds | Rejects overflow rather than evicting a decoration. No shared native collection. |
| Progress and coins | Intermediate rub/hold checkpoints, settled stages and five coins per healed visit with a unique receipt | Hard kill before a pending checkpoint can lose the last motion. Animation clock and active pointer not restored. |

## Bakery • partial

| Native feature | Web status | Difference / unverified behavior |
|---|---|---|
| Shop, guests, orders and station art | Layered SVG/CSS, 125 production symbols, eight guest sets, 19 local WAVs | Not the Swift drawing engine or a Pixi redraw. Room geometry, UI, guest behavior and some art reconstructed. |
| Cake, cupcake and bungeoppang | Ingredient doses, rim knocks, stirring, flavors, forms, oven, decoration, serving, stars, gallery, replay | Batter blobs, rim contacts, masked icing, bite poses and customer motion now respond to input. Curves and bounds differ. Category, tint and item sets are paged separately, not a four-control total including navigation. |
| Reward, saves and collection | Order receipt with 2 + stars coins, draft and protected creations | Some transient input/UI not resumed. Top-level finds and owned-item display hooks are ready for cross-room testing. |

See [station-by-station Bakery matrix](BAKERY-PARITY.md).

## Common behavior and proof limits

- Separate real-save namespace. One IndexedDB transaction records the snapshot, receipt and coins. Checksum, structural validation, mirror and archival recovery protect against damaged individual records, not deletion of site data. Backup transfer is grown-up gated. Neither native room exposes a Photos flow, so no browser Photos feature is claimed.
- Semantic controls and alternative actions exist. No VoiceOver, Switch Control, real iPad installation, physical kill, child playtest or exhaustive device-layout sign-off. No assertion of universal visual-audit compliance.
- [Kitty exam](proof/real/pet-vet-comparison.jpg): initial sprain and scrape. Compare worried face, patient size, background crop, bench and tool placement. The paged palette is visibly different.
- [Cupcake mixing](proof/real/bakery-comparison.jpg): untouched bowl. Compare worktop, bowl, ingredient tray, awning and order chip. The web tray and compact wish differ.
- Native panels are **historical simulator** images from e06a997, not fresh 1.0.457 renders. They check the same logical scenes, not pixel parity. Current same-state captures and broader action/animation review require the current native build on Apple hardware or simulator.

## Additional rooms • no completion credit until integrated

| Game | Status / gap |
|---|---|
| Dress Up | Not integrated. No real-port acceptance claim. |
| Fairies | Not integrated. No real-port acceptance claim. |
| Salon | Not integrated. No real-port acceptance claim. |
| Spa | Not integrated. No real-port acceptance claim. |
| Tidy | Not integrated. No real-port acceptance claim. |
| Garden | Not integrated. No real-port acceptance claim. |
| Aquarium | Not integrated. No real-port acceptance claim. |
| Ice Cream | Not integrated. No real-port acceptance claim. |
| Pizza | Not integrated. No real-port acceptance claim. |
| Potion Lab | Not integrated. No real-port acceptance claim. |
| Sticker Book | Not integrated. No real-port acceptance claim. |
| Treasure Shop | Not integrated. No real-port acceptance claim. |

Coloring excluded. Older POC code is not a fallback route or parity credit.

## Checkpoints on astra/browser-real

- 9d1d137: isolated two-room shell and save foundation.
- f38729c, 73dda9b: Pet Vet rules and interactive clinic.
- 48816ff, 80d1eca, ab8b6e2, 3815c1e: Bakery art, model and kitchen.
- f7a2a57, 9db8005, bf7c9c0: interruption, archive, sticker, input and treatment feedback improvements.
- b064a90, c9fb4f1: Bakery stroke, ingredient, touch-target and placement work.

- fd53d04, f06f2c5: multi-spot contact, anchored symptom layers, stream and fitted table.
- 52b9b48: independent room registry and purchase transaction boundary.
- 3a2de9b: responsive mixing physics, rim knocks, icing masks, motion, paging and treasure hooks.
