# Native → browser-real • web implementation tracker

Reference: Glimmie 1.0.452 at 9f88ae4d7fd75326ee1c1a14ce620f6c8eaffcfe. Phase 2 targets the 1.0.457 source at 4945a70052b2fedeca80953e431aa00c7f3e7460 without changing the native checkout. Git comparison found no changes to the non-coloring App/Resources files, including the Storybook manifests. Swift code differs; the web implementation is independent. The checks below distinguish implemented behavior from visual or device certification. **No room has verified native parity.** Current iOS captures and device verification remain open; they are not prerequisites for independent web implementations.

## Pet Vet • partial

| Native feature | Web status | Difference / unverified behavior |
|---|---|---|
| Clinic, bench and exam | 98 entries from the production Storybook set; local plates, props, tools, patients and layered PixiJS 8 exam | Inventory is not proof that every drawing, mask, variant, navigation icon or native pose is reproduced. Bench pages replace the full waiting bench. |
| Sixteen patients and rotating cases | Reproducible opening lineup, then randomized 2–3 ailments, disjoint positions, cold/toothache exclusion, independent target order | Opening fixture and selection order differ from iOS randomness. |
| Mud, thorns, scrape, cold, toothache | Sponge and rinse or towel; tweezers; swab and dressing; thermometer, syrup, tissue with early wipe; ice and brush | A single drag now crosses multiple matching targets. Reach, rinse cone, hold time and rub thresholds follow Swift. Pointer coalescing, stream droplets and contact on entry differ. |
| Fleas, rash, tummy, sprain, leaves | Comb, cream, stethoscope then syrup, ice then wrap, brush; spot-specific tap, timed contact and travel | Activity-specific rednose, lather, swelling, swirl, flea motion and dressing layers respond to progress. Native particle and cloth physics differ. Direct assisted actions can finish a stage in one press. |
| Twenty tools and pamper | Paged trays of four, aligned tips, dragging, illustrated assist, pat, bow, treat, spray, feather, custom bandages | Native grouped shelves, hand movement, water, cloth, sparks, mood choreography and particle timing differ. Owned heartScope and bowBandage have web art accents (c71d826); full Swift effects not verified. |
| Drawn patient feedback | Landscape hero fit to the native 834-point stage and 50-point margin with the 612×250 table; eye movement, blink, bob, expression changes, 17 local WAVs | Timing, expression and sound mix differ. No guarantee of matching every cue. |
| Checkups and care book | Protected first portrait, visit archive and return, separate medical and custom stickers, removal controls, local finds | Rejects overflow rather than evicting a decoration. Shared browser Sticker Book, not a native save import. |
| Progress and coins | Intermediate rub/hold checkpoints, settled stages and five coins per healed visit with a unique receipt | Hard kill before a pending checkpoint can lose the last motion. Animation clock and active pointer not restored. |

## Bakery • partial

| Native feature | Web status | Difference / unverified behavior |
|---|---|---|
| Shop, guests, orders and station art | Layered SVG/CSS, 125 production symbols, eight guest sets, 19 local WAVs | Not the Swift drawing engine or a Pixi redraw. Room geometry, UI, guest behavior and some art reconstructed. |
| Cake, cupcake and bungeoppang | Ingredient doses, rim knocks, stirring, flavors, forms, oven, decoration, serving, stars, gallery, replay | Batter blobs, rim contacts, masked icing, bite poses and customer motion now respond to input. Curves and bounds differ. Category, tint and item sets are paged separately, not a four-control total including navigation. |
| Reward, saves and collection | Order receipt with 2 + stars coins, draft and protected creations | Some transient input/UI not resumed. Top-level finds feed the shared book; owner hooks check the real browser ledger. Not all SKU effects device-tested. |

See [station-by-station Bakery matrix](BAKERY-PARITY.md).

## Common behavior and proof limits

[Live contact sheet](proof/real/contact.jpg) • [capture details](proof/real/WEB-EVIDENCE.md) • [visual comparison notes](proof/real/VISUAL-QA.md). The web sheet was captured before the 1a383c0 CSS change removing opacity transitions in Pizza, Potion Lab and Shop. It covers static states rather than motion.

- Separate real-save namespace. One IndexedDB transaction records the snapshot, receipt and coins. Checksum, structural validation, mirror and archival recovery protect against damaged individual records, not deletion of site data. Backup transfer is grown-up gated. Neither native room exposes a Photos flow, so no browser Photos feature is claimed.
- Semantic controls and alternative actions exist. No VoiceOver, Switch Control, real iPad installation, physical kill, child playtest or exhaustive device-layout sign-off. No assertion of universal visual-audit compliance.
- [Kitty exam](proof/real/pet-vet-comparison.jpg): initial sprain and scrape. Compare worried face, patient size, background crop, bench and tool placement. The paged palette is visibly different.
- [Cupcake mixing](proof/real/bakery-comparison.jpg): untouched bowl. Compare worktop, bowl, ingredient tray, awning and order chip. The web tray and compact wish differ.
- Native panels are **historical simulator** images from e06a997, not fresh 1.0.457 renders. They check the same logical scenes, not pixel parity. Current same-state captures and broader action/animation review require the current native build on Apple hardware or simulator.

## Independent rooms • web implementations, not parity claims

Home (1f0ed5c) uses a port of the native endpaper pattern, four cards per page, balance and a grown-up recovery menu. This differs from the full native multi-row drawer. [Live drawer](proof/real/home.jpg). Each room uses its own interaction and rendering code. The Vet exam uses PixiJS 8; other rooms use Canvas, SVG and DOM layers rather than claiming the same graphics backend.

| Native chapter → detail | Checkpoint | Playable web behavior | Known gap |
|---|---|---|---|
| [Dress Up](DRESS-UP-PARITY.md) / [view](proof/real/dress-up.jpg) | 777be94, e2343ca, b5a7720 | Clothes, nails, makeup, pets, playhouse, runway, photo wall and gated PNG download. | One movable performer and a guest; gallery omits live placement. Simplified pet affection and judging. No direct Photos write. |
| [Fairies](FAIRIES-PARITY.md) / [view](proof/real/fairies.jpg) | 0f40cf8 | Select and pin a companion, style, use wand, play music and serve tea wishes. | Simplified seating, wish cooldown, masks and choreography. No Hanbok tea or native conversations. |
| [Salon](SALON-PARITY.md) / [view](proof/real/salon.jpg) | 712cf2e | Sampled locks, comb, wash, scissors, styling, rotating clients, wall recall and gated image download. | Ribbon model rather than constraint solver. Drying, yaw, back view and expression timing approximated. |
| [Spa](SPA-PARITY.md) / [view](proof/real/spa.jpg) | b96d5d5 | Water, bomb or whale opener, foam, masks, cucumber, wrap and saved bath pictures. | Guest look and motion simplified. Not every saved outfit or transient stream and spark survives. |
| [Tidy](TIDY-PARITY.md) / [view](proof/real/tidy.jpg) | a79bd7c | 24 Classic boards, Shuffle and Unpacking, touch placement and saved layouts. | Tray replaces scattered toys. First-fit assistance, room motion and treasure reactions differ. |
| [Garden](GARDEN-PARITY.md) / [view](proof/real/garden.jpg) | 4efe4a3 | Six plots, seed crosses, rain and harvest, visitors, wrapping and delivery. | No native seasons, weeds or buried surprises. Simpler market request and soil physics. |
| [Aquarium](AQUARIUM-PARITY.md) / [view](proof/real/aquarium.jpg) | 4a1257c | Nursery, direct feeding, glass cleaning, residents, reef placement, finds and night mode. | No full flocking, pellet collisions or native photo sharing. Timers and payouts differ. |
| [Ice Cream](ICE-CREAM-PARITY.md) / [view](proof/real/ice-cream.jpg) | 6d9fe53 | Separate scoop, soft serve, smoothie and shaved ice drafts, orders, serving and archive. | Simpler ropes, blender, snow, bite and handoff motion. |
| [Pizza](PIZZA-PARITY.md) / [view](proof/real/pizza.jpg) | b4855ae, c46eefd | Dough, painted toppings, oven, slicing, customers and receipts. | Shape and flow simulation approximate; motion not saved mid-stroke. |
| [Potion Lab](POTION-LAB-PARITY.md) / [view](proof/real/potion-lab.jpg) | 771c95b | Ten recipes, heat and moon gates, saved bottles, feeding, wishes and discoveries. | Simpler creature transformations and shelf behavior. Discovery award persists across launches. |
| [Sticker Book](STICKER-BOOK-PARITY.md) / [view](proof/real/sticker-book.jpg) | 7b47291 | Source-only discovery ledger, unseen marks, mystery cells, poke feedback and chapter resume. No payout. | 104 mapped entries, not 104 identical drawings. Some symbols recomposed. No in-game flying sticker queue. |
| [Treasure Shop](TREASURE-SHOP-PARITY.md) / [view](proof/real/treasure-shop.jpg) | f1d9f20, cfe2e87 | 30 non-coloring SKUs, filters, preview, ownership, atomic debit and Play links. | Confirmation and paged shelves differ. Not every downstream ownership effect or native Swift thumbnail matched. |

All web captures are browser evidence, not proof of all states. The two historical side-by-sides are the only matched native comparisons. Tests exercise selected paths, not every option, sound event, discovery and purchase combination. Picture menus and trays are split into groups; four or fewer *total controls* on every screen and complete semantic equivalents for every gesture are not certified. Protected browser galleries are distinct from native libraries. Physical iPad reach, installation, VoiceOver and actual current-simulator comparisons remain outstanding.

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
