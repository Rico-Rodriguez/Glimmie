# Native → browser-real • rollout held

Reference: Glimmie 1.0.452 at 9f88ae4d7fd75326ee1c1a14ce620f6c8eaffcfe. The checks below distinguish implemented behavior from visual or device certification. **Neither game has verified native parity.** No expansion until the slice meets that bar.

## Pet Vet • partial

| Native feature | Web status | Difference / unverified behavior |
|---|---|---|
| Clinic, bench and exam | 98 entries from the production Storybook set; local plates, props, tools, patients and layered PixiJS 8 exam | Inventory is not proof that every drawing, mask, variant, navigation icon or native pose is reproduced. Bench pages replace the full waiting bench. |
| Sixteen patients and rotating cases | Reproducible opening lineup, then randomized 2–3 ailments, disjoint positions, cold/toothache exclusion, independent target order | Opening fixture and selection order differ from iOS randomness. |
| Mud, thorns, scrape, cold, toothache | Sponge and rinse or towel; tweezers; swab and dressing; thermometer, syrup, tissue with early wipe; ice and brush | One qualifying stage per gesture. Exact reach and swept paths, liquid stream and particle response differ. |
| Fleas, rash, tummy, sprain, leaves | Comb, cream, stethoscope then syrup, ice then wrap, brush; spot-specific tap, timed contact and travel | Native physical motion not replicated exactly. Direct assisted actions can finish a stage in one press. |
| Twenty tools and pamper | Paged trays of four, aligned tips, dragging, illustrated assist, pat, bow, treat, spray, feather, custom bandages | Native grouped shelves, hand movement, water, cloth, sparks, mood choreography and optional heartScope/bowBandage upgrades not fully reproduced. |
| Drawn patient feedback | Eye movement, blink, bob, expression changes and action feedback; 17 local WAVs | Timing, expression and sound mix differ. No guarantee of matching every cue. |
| Checkups and care book | Protected first portrait, visit archive and return, separate medical and custom stickers, removal controls, local finds | Rejects overflow rather than evicting a decoration. No shared native collection. |
| Progress and coins | Intermediate rub/hold checkpoints, settled stages and five coins per healed visit with a unique receipt | Hard kill before a pending checkpoint can lose the last motion. Animation clock and active pointer not restored. |

## Bakery • partial

| Native feature | Web status | Difference / unverified behavior |
|---|---|---|
| Shop, guests, orders and station art | Layered SVG/CSS, 125 production symbols, eight guest sets, 19 local WAVs | Not the Swift drawing engine or a Pixi redraw. Room geometry, UI, guest behavior and some art reconstructed. |
| Cake, cupcake and bungeoppang | Ingredient doses, rim knocks, stirring, flavors, forms, oven, decoration, serving, stars, gallery, replay | Mixing, filling, icing and reaction physics simplified. Not all category/tint controls conform to a four-control total. |
| Reward, saves and collection | Order receipt with 2 + stars coins, draft and protected creations | Some transient input/UI not resumed. Shared treasure variants and native collections not integrated. |

See [station-by-station Bakery matrix](BAKERY-PARITY.md).

## Common behavior and proof limits

- Separate real-save namespace. One IndexedDB transaction records the snapshot, receipt and coins. Checksum, structural validation, mirror and archival recovery protect against damaged individual records, not deletion of site data. Backup transfer is grown-up gated. Neither native room exposes a Photos flow, so no browser Photos feature is claimed.
- Semantic controls and alternative actions exist. No VoiceOver, Switch Control, real iPad installation, physical kill, child playtest or exhaustive device-layout sign-off. No assertion of universal visual-audit compliance.
- [Kitty exam](proof/real/pet-vet-comparison.jpg): initial sprain and scrape. Compare worried face, patient size, background crop, bench and tool placement. The paged palette is visibly different.
- [Cupcake mixing](proof/real/bakery-comparison.jpg): untouched bowl. Compare worktop, bowl, ingredient tray, awning and order chip. The web tray and compact wish differ.
- Native panels are **historical simulator** images from e06a997, not fresh 1.0.452 renders. They check the same logical scenes, not pixel parity. Current same-state captures and broader action/animation review require the current native build on Apple hardware or simulator.

## Not started on the real port

| Game | Status / gap |
|---|---|
| Dress Up | Not started; no accepted real-port behavior or evidence. |
| Fairies | Not started; no accepted real-port behavior or evidence. |
| Salon | Not started; no accepted real-port behavior or evidence. |
| Spa | Not started; no accepted real-port behavior or evidence. |
| Tidy | Not started; no accepted real-port behavior or evidence. |
| Garden | Not started; no accepted real-port behavior or evidence. |
| Aquarium | Not started; no accepted real-port behavior or evidence. |
| Ice Cream | Not started; no accepted real-port behavior or evidence. |
| Pizza | Not started; no accepted real-port behavior or evidence. |
| Potion Lab | Not started; no accepted real-port behavior or evidence. |
| Sticker Book | Not started; no accepted real-port behavior or evidence. |
| Treasure Shop | Not started; no accepted real-port behavior or evidence. |

Coloring excluded. Older POC code is not a fallback route or parity credit.

## Checkpoints on astra/browser-real

- 9d1d137: isolated two-room shell and save foundation.
- f38729c, 73dda9b: Pet Vet rules and interactive clinic.
- 48816ff, 80d1eca, ab8b6e2, 3815c1e: Bakery art, model and kitchen.
- f7a2a57, 9db8005, bf7c9c0: interruption, archive, sticker, input and treatment feedback improvements.
- b064a90, c9fb4f1: Bakery stroke, ingredient, touch-target and placement work.
