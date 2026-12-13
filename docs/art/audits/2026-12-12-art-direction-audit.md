# Glimmie · Art direction audit · 12 December 2026 HST

**Muse decision — hold hero art for Rico.** First repair the joins a child can see at arm’s length. The jacket ends beside the hands, wings read as ears, and the bakery bell and plate disagree about where the counter is. The proposed samples improve all three. They still need another pass before approval.

**Auditor** — Codex, GPT-6 family. Requested assignment GPT-6.3 Astra High. Exact serving model and effort unavailable to verify. No subagents. This continues `27c32b4` on `astra/art-audit`. Only this document changes. No release, gameplay, economy, identifiers or saved data decisions.

**Law** — [Sunlit Storybook](../glimmie-storybook-design.md), read in full, last edit `84e0c793b33e9cf56d0e600c0337c99173747d20`, blob `c42d1254b5143eb0cebd1f12dc4f2ac001d49b89`. §1 flat silhouettes, two planes, no black ink, grounded ellipses. §2 exact palette and tactile paper. §3 chapter washes. §4.1 expressive eyes with one paper catch-dot, no tube gloss. §4.2 timber, gum-tree window, diagonal sunlight and restrained motifs. §4.3 picture-first controls a four- or five-year-old can use. §4.4 book and shop. Fit and toddler appeal are visual applications of those rules and Rico’s brief. Numerical fit tests below are proposed acceptance checks.

## What was actually inspected

- **S** — comparison release 1.0.411 `cdeb37e8b31d577849d579f9653543f85399c491` on origin/main. **M** — main `9202554504e5d2b1b010fa2d441216946a687d81` includes PotionLab #97 and is the app tree shipped in **1.0.414** at `677cf09fbb3e9168193329c89ce74720b0491d65` (only source.json changed). **Latest shipped and audit base** — 1.0.417 `7bdcb708a0f058d099e6ae97ed894d12587023aa`. Only Pizza app files changed after M. For all other rows M is the shipped grade. S=M means same game art. Release evidence is repository history. No installed build identification inferred from a photo. The earlier audit at 1.0.374 `d782279467e6fb0802a6fb1e780c11280da974bf` supplies diagnostics where art persists. The old Garden, Aquarium, Salon, Spa and IceCream findings have been reassessed on the replacements.
- **R** — [refinement-pass](https://github.com/Rico-Rodriguez/Glimmie/tree/ca0b54e/tools/storybook/staging/refinement), `ca0b54e1456188ad088bf55938b6d34468e6d469`. Read REFINEMENT-BRIEF.md in full. **R01–07** are player photos linked below. **Q01–15** are all numbered PNGs in its [sheets](https://github.com/Rico-Rodriguez/Glimmie/tree/ca0b54e/tools/storybook/staging/refinement/sheets), inspected in pairs. Left = simulator components from a134bf1, right = 133c718, still review-only. Left uses proof hooks. Bakery and Tray differ from S by harness access in the compared views. Never extrapolate the pinned fairy from that harness.
- **F** — `tools/storybook/staging/face-redesign/sheets-after/{stage,tones,expressions,hair,pickers,accessories,wardrobe,salon}.png` at S. Historical **H** = `tools/storybook/staging/dressup-rescue/rico-screenshot-2026-12-12.jpg` and `tools/storybook/staging/face-redesign/evidence/{rico-before.jpg,hair-picker.png,controls.png,scenes.png,wardrobe.png,reference-stage.png}`.
- **Paths** — Swift filenames in a game row live under `App/Sources/Games/<Game>/`. Shared and Drawer are under `App/Sources/`. **A** = `App/Resources/Games/Storybook/`. **J** in a game row = A + `storybook-<lowercase game>.json` at that revision. **Sheets** links below point to `tools/storybook/staging/<lowercase game>/sheets/`. “Cream” includes the named category sheets ending in cream.png. They show intended placement and inventory, with some authored reference art. Actual shipped evidence also includes the runtime manifests and plates. **B(name)** = `C:/Users/rico2/Glimmie/build/art-audit/build/name.jpg`, local uncommitted diagnostics, names separated by commas. No need to import another branch to examine the linked proofs.

**Evidence:** [01 angel wings](https://github.com/Rico-Rodriguez/Glimmie/blob/1af575ea8a6fb743db1248784c307979efecafe5/tools/storybook/staging/refinement/01-dressup-wings-green-dress.jpg) · [02 pearls](https://github.com/Rico-Rodriguez/Glimmie/blob/1af575ea8a6fb743db1248784c307979efecafe5/tools/storybook/staging/refinement/02-dressup-necklace-green-dress.jpg) · [03 manicure](https://github.com/Rico-Rodriguez/Glimmie/blob/1af575ea8a6fb743db1248784c307979efecafe5/tools/storybook/staging/refinement/03-salon-hand-nails.jpg) · [04 jacket](https://github.com/Rico-Rodriguez/Glimmie/blob/1af575ea8a6fb743db1248784c307979efecafe5/tools/storybook/staging/refinement/04-dressup-blue-jacket-rainbow-wings.jpg) · [05 counter](https://github.com/Rico-Rodriguez/Glimmie/blob/1af575ea8a6fb743db1248784c307979efecafe5/tools/storybook/staging/refinement/05-bakery-pig-counter.jpg) · [06 activity menu](https://github.com/Rico-Rodriguez/Glimmie/blob/1af575ea8a6fb743db1248784c307979efecafe5/tools/storybook/staging/refinement/06-dressup-menu-modal.jpg) · [07 rainbow dress](https://github.com/Rico-Rodriguez/Glimmie/blob/1af575ea8a6fb743db1248784c307979efecafe5/tools/storybook/staging/refinement/07-dressup-rainbow-dress-wings.jpg). All seven inspected JPEGs match the files at `1af575e` byte for byte. They are player evidence, not captures generated from the audit checkout.

| Game | Audited state and source version | Inspected subjects | Visual evidence |
|---|---|---|---|
| DressUp | S=M, R separate | Girl, cosmetics, hands, fits, pets, rooms, activities, pickers | H, F, R01–04/06–07, Q01–08/11–13, B(dressup,fit,pets,petfit,petwear,bg,ref192) |
| Tidy | S=M, R separate | 72 objects, room fronts, shelves, unpacking, targets | B(tidy,rooms), Q14, A/tidy-*.png |
| Bakery | S=M, R separate | 125 items including eight customers, order, serve, four kitchen stages, trays | R05, Q09–10, B(bakery,shop,layout) |
| PetVet | S=M, R separate | 98 items, 16 patients, 20 tools, lobby, exam and rewards | B(clinic,petvet,petvetproof), Q15, [petvet sheets · 9202554](https://github.com/Rico-Rodriguez/Glimmie/tree/9202554/tools/storybook/staging/petvet/sheets) |
| Garden | S=M, shipped since .389 6591f59 | 56 items, growth, plants, hybrids, visitors, critters, tools, stand and decor | A/garden-backyard.png, [garden sheets · 9aa80e4](https://github.com/Rico-Rodriguez/Glimmie/tree/9aa80e4/tools/storybook/staging/garden/sheets), proof-garden-scene, B(gardenproof) |
| Aquarium | S=M, since .393 cf2112f | 69 items, ordinary and rare fish, props, visitors, tank day/night, console | A/aquarium-*.png, [aquarium sheets · 6f630be](https://github.com/Rico-Rodriguez/Glimmie/tree/6f630be/tools/storybook/staging/aquarium/sheets), placement-proof-tank, B(aquariumproof) |
| Fairies | S=M | 128 items, 12 girls, hair, wings, accessories, stations, tea, paint and pin | [fairies sheets · 9202554](https://github.com/Rico-Rodriguez/Glimmie/tree/9202554/tools/storybook/staging/fairies/sheets), salon-tea-proof, placement-proof, B(fairies,fairiesproof) |
| Salon | S=M, since .396 045d17b | 46 items, capes, hair, dyes, clients, clips, tools, chair and mirror | A/storybook-salon-berry.png, [salon sheets · 7b1dc0f](https://github.com/Rico-Rodriguez/Glimmie/tree/7b1dc0f/tools/storybook/staging/salon/sheets), placement-proof, F/salon for history |
| Spa | S=M, since .399 7a6ed2c | 53 items, six poses, wrap, masks, toys, foam, tools and bath | A/spa-sky.png, [spa sheets · 574a6c8](https://github.com/Rico-Rodriguez/Glimmie/tree/574a6c8/tools/storybook/staging/spa/sheets), spa-hero-expressions, code-qa, placement-proof |
| Coloring | S=M legacy, astra/coloring-flat 2164dd1 staged | Stickers, stamps, tools, palette, paper and placement | B(Coloring,layout), [coloring sheets · 2164dd1](https://github.com/Rico-Rodriguez/Glimmie/tree/2164dd1/tools/storybook/staging/coloring/sheets), placement-proof-buttercup |
| IceCream | S=M, since .411 after cddea9b | 67 items, eight customers, stations, vessels, flavors, toppings, shop | A/icecream-parlor-sky.png, [icecream sheets · da7336e](https://github.com/Rico-Rodriguez/Glimmie/tree/da7336e/tools/storybook/staging/icecream/sheets), placement-proof |
| PotionLab | S legacy, M shipped .414, astra/potionlab-flat 9bcbb43 | Dragon/frog rigs, M four creatures, expressions, seven bottles, effects, stand, room | B(PotionLab), S sprites/layers, A/room-arches*.png, [potionlab sheets · 9bcbb43](https://github.com/Rico-Rodriguez/Glimmie/tree/9bcbb43/tools/storybook/staging/potionlab/sheets), placement-proof-room |
| Pizza | S=M procedural, shipped .417 after 15c7fb3, matches astra/pizza-flat 38b102f | S topping study, .417 flat 40 items, shapes, tools, eight customer references, counter and oven | B(details), [pizza sheets · 38b102f](https://github.com/Rico-Rodriguez/Glimmie/tree/38b102f/tools/storybook/staging/pizza/sheets), placement-proof-backdrop/-counter/-oven |
| Shared | S=M | Launch, icon, drawer, modal, tabs, badges, book, shop and ledges | R06, Q11–12/14–15, B(icons,layout), xcassets below |

The six post-.374 flat manifests on M match their linked evidence revisions byte-for-byte. Garden source differs from its proof branch, so use M for runtime paths. Treat candidate plates as composition references, especially empty mirrors, exposed rails, accessory placement and oven cutouts.

## Executive ranking

P0 blocks visual acceptance of the named build or candidate. P1 is an evident quality or law issue. P2 is polish. This is a work queue. It includes candidate holds and covered work, not 43 independent failures in the shipped build.

1. **P0 · DressUp · D01** — Clothes float across the body.
2. **P0 · DressUp · D02** — Wings emerge at ear height.
3. **P0 · DressUp · D03** — Adult manicure hand and polish on skin.
4. **P0 · Bakery · B01** — Counter, customer and bell occupy different planes.
5. **P0 · Tidy · T01** — Blank faces on the cuddle toys.
6. **P0 · DressUp · D04** — Companion wings disappear when equipped.
7. **P0 · DressUp · D05** — Better fit erases costume identity in the proposal.
8. **P0 · DressUp · D06** — Hand props have no convincing grip.
9. **P0 · Bakery · B02** — Mixing bowl and serving plate float above their shadows.
10. **P1 · Coloring · C01** — Painted stamp tools are indistinguishable at picker size.

| Primary owner | P0 | P1 | P2 | Total |
|---|---:|---:|---:|---:|
| DressUp | 6 | 6 | 0 | 12 |
| Tidy | 1 | 1 | 1 | 3 |
| Bakery | 2 | 1 | 0 | 3 |
| PetVet | 0 | 2 | 0 | 2 |
| Garden | 0 | 1 | 1 | 2 |
| Aquarium | 0 | 1 | 1 | 2 |
| Fairies | 0 | 1 | 1 | 2 |
| Salon | 0 | 1 | 1 | 2 |
| Spa | 0 | 1 | 1 | 2 |
| Coloring | 0 | 2 | 1 | 3 |
| IceCream | 0 | 1 | 1 | 2 |
| PotionLab | 0 | 2 | 0 | 2 |
| Pizza | 0 | 1 | 1 | 2 |
| Shared | 0 | 4 | 0 | 4 |
| Total | 9 | 25 | 9 | 43 |

## Prioritized findings by game

Each issue is counted once. The nail screen belongs to DressUp. Shared rows apply across chapters. In each table the final column includes the SAMPLE-BEFORE-MERGE decision and reason.

### DressUp

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **D01 · P0** Clothes float across the body | R01/02/04/07, F/wardrobe, Q01–03, B(fit). DressUpFit.swift:31–46,91–130, DressUpFlat.swift:226–231, J. | §1/4.1. A dress can reach 802 while shoes start at 788. Those boxes overlap by 14 design units. Heart skirt swallows the ankle, rainbow bodice looks pasted on, blue cuffs end inside the wrists. Separates already yield to a dress. The historic white shirt and the visible bodice panel need different checks. | R partial. Anchor neckline, shoulders, waist and both sleeve seams to the body before drawing the skirt. On the proposed 1024 block inspect y514/555/630/754/826/876 from neck to sole. Show exposed skin or a deliberate long hem, no duplicate liner except open vest, one hand per cuff. **Yes** — whole figure. |
| **D02 · P0** Wings emerge at ear height | R01/04/07, Q04. tools/storybook/dressup_flat.py:443–448, DressUpFlat.swift:442–448, DressUpOutfits.swift, J w_butterfly, w_angel and procedural w_jewelwings. | §1/4.1. The y470 pivot is above the jacket at 528. Butterfly bounds reach y246 and angel feathers vanish in the braids. Merely drawing first cannot fix this. | R partial. Compare the proposed y580 pivot at both flap extremes. Keep shoulder roots behind torso and back hair, free the cheeks on jewel wings, expose strap or pack edges around arms. Include all seven backs with bob and long hair. **Yes** — silhouette. |
| **D03 · P0** Adult manicure hand and polish on skin | R03/06, Q08/11. DressUpView.swift:191–209 → BeautyStudio.swift:675–699,1178–1185 and Beauty.swift:489–512,618–627. | §1/4.1. Nail Salon is a DressUp activity. Middle finger is 298 by 74 with a slab palm and rectangular nails. Pink sits beyond the little nail. Nail clip and separate skin spill are distinct paths. | R partial. Use the tapered short-finger sample and a rounded nail inset per digit. Show all five edge drags, gem, erase and reopen. Muse must isolate 5ba41c1’s spill/undo behavior changes from visual masking. No gameplay change authorized here. **Yes** — hand and hit alignment. |
| **D04 · P0** Companion wings disappear when equipped | B(pets,petwear,petfit), F/stage. DressUpScene.swift FlatPetFit.place:76–79, DressUpFlat.swift paintPet:664–706, PetArt.swift, J pets. | §1/4.3. Back wear correctly draws first, but common 0.84 width scaling hides almost all of several rewards. Static rest masks leave under 10% showing in 23/100 pairs, including hamster × pk_bat about 0.1%, duckling × pk_angel 1.4% and hamster × pk_fairy 2.2%. These are proxy areas. | Separate companion pass after D02. Fit left and right lobes to each body outline at the shoulders. Keep heads in front, prove the purchased silhouette survives on both sides throughout flap. **Yes** — pet and wearable. |
| **D05 · P0** Better fit erases costume identity in the proposal | Q01 right vs left, B(ref192). R J d_pumpkin, d_tulip, d_bunnypj, tools/storybook/dressup_flat.py. | §1/4.3. Proposed pumpkin reads as a floral skirt. Tulip loses its petal hem and bunny pajamas lose the hood. This blocks the candidate only. | R open. Keep D01’s seams and recover lobes, scallops and separate behind-head hood layer. Require the three unlabelled tiles to match the dressed doll. **Yes** — outfit identity. |
| **D06 · P0** Hand props have no convincing grip | R01/04/07, Q06, B(fit). DressUpOutfits.swift handR, DressUpFlat.swift legacyTransform, tools/storybook/dressup_flat.py:449–452, J p_balloon. | §1/4.1. Balloon string breaks before fingers and a second wand grip sits on the skirt. String reaches about y639 against a hand near 692. Box fit ignores handle endpoints. | R partial. Register each of 18 Q06 samples by a marked handle point, split long handles around the palm and keep a single wrist transform through dance. Include umbrella, book and wand. **Yes** — hand contact. |
| **D07 · P1** Face framing and cheek marks still need a matched sample | H, F/tones, expressions, pickers and stage, R01/04, Q07. DressUpFace.swift, DressUpFlatHair.swift crownLayer, Beauty.swift:285–297,418–436 flatCosmetics, J hb_short, hb_drills, hb_braids. | §4.1. H confirms cap hair, streaks, sleepy gaze and post-rescue head rejection. F restores real back volume and open ovals. R still has parallel cheek marks crowding the eye area. A saved stroke cannot be attributed to base blush from a photo. | Separate face continuity check. Freeze reviewed proportions until a clean vs saved comparison. Prove one blush patch per cheek, visible brows, smile and one dot per open eye across tones. Separate painted cosmetics from defaults. **Yes** — Rico decides face appeal. |
| **D08 · P1** Hats cut into hair and the head silhouette | H, F/accessories, Q07/13. DressUpFit.swift, DressUpFlatHair.swift crownLayer, DressUpFlat.swift, J hat and hairFront layers. | §1/4.1. Historic ears overwhelmed the head. Q07 still buries the sunhat brim in curls. A fixed crown cannot be the visible seat of every hat. | R partial. Register brim to each visible hair envelope. Split back half from front band, check ears against both buns and short hair, keep brows clear. **Yes** — head fit. |
| **D09 · P1** Pearls, angel and cape tiles understate the equipped result | R02, Q04/05/12. DressUpFit.swift:144–145, DressUpView.swift:854–855,927 ItemThumb, J w_angel and necklace parts. | §2/4.3. Pearls are present but faint on the collar. The angel almost disappears unselected. The larger candidate grid clips the lower cape in its starting view. | R partial. Give pale items a chapter wash and a darker cut edge, use collar context for all six neck samples. Show complete first rows above color controls and an obvious scroll cue. **Yes** — fit and picker parity. |
| **D10 · P1** Girl and companion lack a shared ground line | R01/02/04/07, H, Q13, B(bg). DressUpScene.swift:90–112, tools/storybook/dressup_flat.py:784–791, A/bg_{candy,bedroom,park}.png. | §1/4.2. Historic overlap and sparse filler gave way to feet above skirting and repeated edge motifs. Park has a stray yellow oval near 950,559. Candy and bedroom now share much of the proposed room. | R partial. Ground pet paws and soles on the same rug plane, keep idle envelopes apart and remove the duplicate disc in the plate source. Give candy its own anchored display. Compare all 16 thumbnails to wide crops. **Yes** — stage. |
| **D11 · P1** Activity slab overwhelms six pictures | R03/06, Q11. DressUpActivityHub.swift:41–42,105–130, BeautyStudio.swift:1028–1060 on S. | §2/4.3. Three fixed 242-point columns fill under half the photographed slab. Blurred edges and pink-lilac wash continue into manicure. | R covers menu. Carry the tight grid to the studio surround with a solid cream face, 4-point ledge and clear close icon. **Yes** — navigation at child scale. |
| **D12 · P1** Pet expression and motion diverge from the selected animal | B(pets,petwear), F/stage. PetArt.swift:225, DressUpFlat.swift:664–735 paintPet, J kitty and puppy. | §4.1. The traced green-eyed faces are baked. Requested blink and grin have no separate face replay here. Tilt is applied again inside paintPet on the already transformed route. Motion impact unverified. | Companion lane. Reuse one body transform and separate face shapes for the intended pose. Compare resting, blink and happy next to the same pet tile without changing pet selections. **Yes** — animated character. |

### Tidy

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **T01 · P0** Blank faces on the cuddle toys | B(tidy), Q14 for scene scale. J teddy, plushCat, plushBunny, hanbokDoll. TidyFlat.swift:255–288, TidyItems.swift:306, UnpackingItems.swift:17–25. | §4.1/4.3. Ears, paws, bow and costume survive but the face fields are empty. The flat draw returns before the older detailing. The bow alone cannot make teddy smile. | Separate toy pass. Add paired ink ovals and a tiny curved mouth within each existing head silhouette, checking muzzle clearance and a single catch-dot where readable. Show in hand and at rest beside a slot. **Yes** — character art. |
| **T02 · P1** Shelf hides the room window | B(rooms), Q14. TidyScenes.swift:432–441, TidyGame.swift:780–792, TidyLevels.swift:24, A/tidy-scene-bookshelf.png. | §4.2. At 1024×834 the opaque 760×500 plate starts at (132,92) over the sash at x133–317, y58–396. Only a strip survives. | R covers composition. Verify the proposed side window, cabinet joins, fridge and crate across widths and all fill levels. Keep the baked bedroom beam. **Yes** — scene. |
| **T03 · P2** Pale objects disappear into target ghosts | B(tidy,rooms), Q14. J fork, knife, glass, toothbrush, TidyGame.swift:700–706,1013–1020, UnpackingView.swift:285–293. | §2/4.3. Thin pale tips on cream plus a 0.2 non-strict ghost make empty and filled harder to distinguish. Level and reset shadows add blur. | R partial. Use a distinct oat silhouette and local darker edge at utensil tips. Compare ghost, placed, selected and reset states at tray scale. **Yes** — placement cues. |

### Bakery

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **B01 · P0** Counter, customer and bell occupy different planes | R05, B(shop,bakery), Q09. BakeryGame.swift:256–287,514–533,595–604, J counter, bell, cust_piggy, A/bakery-{awning,backdrop}.png. | §1/4.2. A join under the cupcake reads like a stand, the bell sits on the cabinet face, pig reaches the awning. Two window scales and empty repeated panels compete with one another. Left light already exists. | R partial. One continuous timber top with common baseline for case, bell and plate. Seat the customer behind it and leave air between frosting and chin. Check pig and tall bunny in order, lift, bite and reset. **Yes** — hero shop. |
| **B02 · P0** Mixing bowl and serving plate float above their shadows | Q10, B(layout). Kitchen.swift KitchenBackground, BakeStep.swift, J bowl_front, bowl_back and batter. | §1/4.2. Proposed kitchen puts a fixed oval behind the bowl and high above the decorating plate. The side shelves also run out of the narrow frame. | R open, candidate hold. Position the ellipse from each transformed foot after scaling. Hide it on lift, keep shelf ends clear of tool circles and check mix, oven, frost and decorate separately. **Yes** — hero work surface. |
| **B03 · P1** Kitchen controls and materials retain gloss | Q10, B(bakery). Kitchen.swift:187–199,1298–1305, BakeStep.swift:636–644. | §1/2. Soft-shadow white selectors, shiny batter and metallic blade mix materials within the same task. | R incomplete. Use two batter planes, a single blade edge and shared ledges. Keep visible doneness and tool-selection cues. **Yes** — material and state. |

### PetVet

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **V01 · P1** Shelf bracket crosses glass and patients lack seat contact | A/petvet-{exam,lobby}.png, Q15, B(clinic,petvetproof). PetVetLobby.swift:125–143, tools/storybook/petvet_flat.py:344–354. | §1/4.2. Left bracket sits on the pane. Unshadowed bob weakens cushion contact. Q15 adds contact but the hint covers the cat in one frame. | R covers seats only. Shift baked shelf mount onto timber. Check extremes on tallest and smallest patient and keep the transient cue off both eyes. **Yes** — patients and room. |
| **V02 · P1** Cue set alternates between drawn and system glyphs | Q15, B(icons,petvet). PetVetExam.swift:342–348,395–399,1404–1416 and PetVetLobby.swift:101,154–157,218–224. | §4.3. Eight direct system-image sites on S include the paw, heart, sparkle and badges. These have a different weight from the tool tray. Some are conditional. | R partial. Three lobby calls remain in the sample branch. Resolve through Shared/ChromeDrawing.swift and GameChrome.swift for visible cues, keep accessibility names. Show needed, held and healed. **Yes** — icon clarity. |

### Garden

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **G01 · P1** Pale ornaments lose their silhouettes | sheet-decor-cream vs sheet-visitors-cream and proof-garden-scene. J decor_bunny, decor_unicorn, visitor_bunny, GardenFlat.swift, GardenGame.swift. | §1/4.3. Cream bunny statue has three fills and no face detail. Unicorn body nearly vanishes on paper. The visitor has a much clearer face, making it easy to expect the wrong result. | Post-ship. Keep statue separate from animal, give it a small base and shaded side. Compare decor tray to grass and the visitor portrait. **Yes** — animal silhouette. |
| **G02 · P2** Blur persists on the farmstand and collection controls | B(gardenproof), sheet-tools-cream. GardenGame.swift:454,558,601–625,794,915,958. | §2. Repeated 4–6 point blur, including recent-item glow, competes with tiny bouquet and jam silhouettes. | Chrome lane. Replace blur with ledges and a flat new-item mark. Show order, completed and recent side by side. **Yes** — small-state recognition. |

### Aquarium

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **A01 · P1** The pale rare looks almost ordinary | fish-cream vs rare-cream and placement-proof-tank. J fish/seaBunny, rare/lavenderSeaBunny, AquariumFish.swift, AquariumFlat.swift. | §3/4.3. Cream bodies F4EBD9 and F1E8DA differ little. Most distinction is confined to small ear and underside changes. In the blue tank the small pale swimmer already recedes. | Post-ship. Carry one clear lavender shape across the flank in both thumb and moving fish. Compare baby and adult, day and night. **Yes** — fish identity. |
| **A02 · P2** Treat switch mixes current and next state | tools-code-cream, A/aquarium-room-console.png. AquariumGame.swift:494–508, AquariumFlatProps.swift:46–56. | §4.3. The 54-point border follows current mode while the icon shows the alternate food. This is an action cue that can look like the active snack. | Show active snack consistently in food dock and use a drawn swap cue on the alternate action. Retain existing behavior. **Yes** — nonreader state. |

### Fairies

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **F01 · P1** Editor wings read like head fans | fairies-cream, parts-cream, salon-tea-proof vs placement-proof. FairiesArt.swift:377–398, FairiesModel.swift:697–699, FairiesFlat.swift:378–434. | §1/4.1. Ordinary fairies retain body-over-wing order. In the mirror a 496×368 wing area around (512,400) extends to y216. Exposed upper lobes flank the temples with little visible shoulder connection. | Separate fairy lane. Preserve editable coordinates, mask and final body replay. Make the inner wing contour meet the shoulder blades and distinguish the enlarged editor from worn scale. Test all twelve painted and clean. **Yes** — wings and faces. |
| **F02 · P2** Glow and repeated stars weaken the paper scene | salon-tea-proof, extras-code-finds-cream. FairiesArt.swift drawSalonBackdrop:411, FairiesGame.swift:780–794. | §1/2. A diagonal wash and scattered stars surround the mirror, and the drawn pin still uses yellow glow. | Use a bounded light plane, quiet motifs and a Buttercup pin with solid edge. Show pinned and unpinned. **Yes** — scene and status. |

### Salon

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **S01 · P1** Pearl and pastel clips lose shape over light hair | tools-clips-cream, room-chair-client-cream, placement-proof. J clip-pearl and clip-pastelBow, SalonFlat.swift:69–73, SalonGame.swift:806–822, SalonStage.swift. | §1/4.3. Pearl strip occupies a 42×16 box. F4EBD9 beads and E6D7BC bow are weak against pale grounds. Risk increases on blonde hair. The reference client alone cannot settle worn contrast. | Post-ship Salon. Keep the existing grip, add a readable underside and show the same clip on wet, curled, dark and light locks. **Yes** — hair fit. |
| **S02 · P2** Natural dye return loses its pictorial cue | tools-clips-cream, F/pickers for comparison. SalonGame.swift:1005–1028, SalonFlat.swift dyes. | §4.3. Active swatch uses a sparkle alone where a child may expect glitter, and loses the alternate renderer’s return cue. Rainbow gradient below the return is fallback only. | Add a drawn curl-back arrow around the natural color sample. Compare natural, glitter and rainbow at picker scale. **Yes** — icon meaning. |

### Spa

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **W01 · P1** White towel, foam and tub merge | placement-proof, spa-items-cream, spa-hero-expressions. J girl-spa-zen, foam-cluster, tub-front, tool-towel, SpaFlatScene.swift:31–49,168–180. | §1/4.1. In the sample the pale wrap recedes into sky and foam runs into the lip. The blue suit and face carry almost the entire pose. Small hands get little separation. | Post-ship. Add a single folded towel shade and a water-color gap or shaded edge under foam. Check six expressions, both hands, mask and cucumber poses, lifted duck and reflection. **Yes** — hero. |
| **W02 · P2** Tiny face-care icons are easy to confuse | spa-items-cream, code-qa. J tool-cucumbers, overlay-cucumbers-on-eyes, tool-mask, SpaFlatItems.swift and SpaFlatScene.swift:187–220. | §4.3. Small pale discs lose the cut-face detail that separates a cucumber pair from a mask with two openings. | Retain a green rind and one seed shape at dock scale. Match held items to both eye centers and check the jaw edge after application. **Yes** — face placement. |

### Coloring

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **C01 · P1** Painted stamp tools are indistinguishable at picker size | B(Coloring,layout), code-cream, tools-cream. App/Resources/Games/Coloring/sprites/tool-stamps{,-heart,-star,-sparkle}.png, ColoringToolIcons.swift, staged ColoringFlat.swift:80–98. | §1/4.3. S repeats a shaded wooden handle with a tiny almost white impression. The visual difference disappears before the large selection ring does. | Coloring wiring covers replacement. Compare all three impressions plus cycle at tile size, ink tint on and off. Preserve candidate colored bases and clear applied shape. **Yes** — icon recognition. |
| **C02 · P1** Sticker edges dissolve on the drawing paper | B(Coloring), stickers-cream and placement-proof-buttercup. ColoringStickers.swift ColoringVectorSticker, ColoringFlat.swift:140–169, staged J sticker-cloud, sticker-bunny. | §1/4.3. S mixes shaded stickers and vector symbols. In the flat proposal FEFFFF cloud on white relies almost entirely on its lower edge. Bunny tips are vulnerable to the same loss. | Coloring wiring partial. Compare every die cut on white and wash at minimum and default scale. Preserve top contour with a warm shade, using identical placed and picker paths. **Yes** — reward fidelity. |
| **C03 · P2** The frame around the paper retains soft UI | placement-proof-buttercup, B(layout). ColoringGame.swift:191,306 and ColoringBackground at 492 on candidate. | §2. The new room alone does not replace the gradient background component and 4/6-point blurred elevations in surrounding controls. Visibility depends on route. | Coloring and chrome lanes. Show the actual entry, gallery and studio using that component. Substitute paper where still visible. Leave user colors alone. **Yes** — chrome continuity. |

### IceCream

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **I01 · P1** Pale topping pictures almost disappear | treats-cream, flavors-finds-cream and placement-proof. IceCreamGame.swift ICDockPlate:175–188, IceCreamFlatTreat.swift, J top_whip, top_condensedMilk. | §1/4.3. Both use just F4EBD9 and E6D7BC. A 60-square rendering on white makes thin milk especially hard to tell from an empty tile. A pale scoop compounds this. | Post-ship. Give these plates sky wash, a decisive lower edge and different profiles for spiral versus drizzle. Compare requested, held and served. **Yes** — food silhouette. |
| **I02 · P2** Station faces shrink below the detail promised by the display | stations-customers-cream, placement-proof. IceCreamGame.swift:339–340, IceCreamFlatScene.swift:90,169 and J station_scoop, station_smoothie. | §4.3. Full multi-bin cabinets compress into 42×40. The appliance silhouette survives better than the individual contents. | Use the same cabinet colors and emphasize one large identifying scoop or blender shape. Check against installed station and customer clearance. **Yes** — task choice. |

### PotionLab

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **L01 · P1** Creature and vessel materials conflict | S B(PotionLab), App/Resources/Games/PotionLab/sprites/{dragon,frog}.png and layers, PotionPaint.swift:543–544. M creatures-cauldron-cream, code-cream, placement-proof-room, PotionLabFlatScene.swift. | §1/4.1. The preceding release S has shaded modeled faces and glossy eyes. Shipped M restores compact flat creatures but the large white reflection on the cauldron still dominates its pale body. | Potion wiring covers characters on M. Preserve the four creatures and their expressions and simplify the glass highlight to one small plane. Confirm liquid and burner stay distinct in day and night. **Yes** — creature and hero prop. |
| **L02 · P1** Creature selector crops the animal and adds blurred halos | M creatures-cauldron-cream and placement-proof-room, PotionGame.swift:412–439, J creatures/unicorn, PotionLabFlat.swift. | §2/4.3. A 600×660 box at 0.085 becomes 51×56.1 centered on feet at y60 inside a 50-point circle. Legs fall outside by construction. Selected ring and 6/7-point blur consume more attention than the face. | Post-wire. Choose an intentional head crop per creature or contain the whole shape, showing horns and ears. Use the same face and solid ledge in selected and disabled views. **Yes** — portrait registration. |

### Pizza

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **P01 · P1** Pale dough profiles lose definition on paper | .417 code-finds-cream, toppings-cream, placement-proof-counter. PizzaFlat.swift:39–55,97–98,114, PizzaPaint.swift:552–576, J round, heart, star, kitty, mushroom. Earlier S B(details) for comparison. | §1/4.3. The near-paper F4EBD9 dough contour is much harder to read on cream than on timber. Kitty ears are especially vulnerable. The old glazed pepperoni at S PizzaPaint.swift:538 is superseded by the flat return. | Pizza wiring shipped. Preserve the new roast path. Check all four dough profiles at small size with a distinct warm rim, compare mushroom against raw crust and cheese. **Yes** — food and selection. |
| **P02 · P2** The oven proof is misleading about the hearth | placement-proof-oven vs props-helpers-cream. Shipped .417 PizzaFlatStage.swift:60–126, J oven, counter, flame. | §1/4.2. Rectangular board floats inside the arch in the proof. Current code draws stone, logs and a transformed pie separately. This is a stale proof issue, not an observed runtime regression. | Pizza lane already targets log contact at 38b102f. Replace acceptance image with rendered entry, rest and extraction showing stone contact. No speculative oven redraw. **Yes** — hero placement. |

### Shared

| ID and severity | Files and visual evidence | Defect against the law | Direction, coverage and sample gate |
|---|---|---|---|
| **X01 · P1** Launch promises a different face | App/Resources/Assets.xcassets/LaunchImage.imageset/LaunchImage@3x.png and AppIcon.appiconset/icon-1024.png vs F/stage. | §4.1. Huge iris, two glints and long hair highlights change the character before play begins. | After D07, rebuild both from the accepted face, single dot and simple hair planes. Review at launcher and full launch size. **Yes** — identity. |
| **X02 · P1** Paper controls disagree about depth and selection | R06, Q11–12/14–15, B(icons). Shared/GameChrome.swift:749,784–792, Shared/Theme.swift:124–125, Drawer/DrawerView.swift:288,346. | §2. Tray depth 5, tile 3/4, drawer 6. Sky wash at 32% makes the stroke do most selected-state work. Press reaches .92 and +2. | Chrome lane. Adopt 4-point solid ledge, 2.5–3 sand edge, sky wash and shade, .93 and +2. Compare normal, pressed, selected and unavailable on cream and tinted ground. **Yes** — every chapter. |
| **X03 · P1** Book and shop states rely on small color differences | B(layout,icons), Shared/StickerBook.swift:396–402,614–650,798 and Shared/TreasureShop.swift:315–325,387–392. | §4.3/4.4. The gutter, tabs, six-arch vocabulary and tickets exist. 32-point icons on dimmed 42-high tabs with 3.5 gaps crowd badges. Unowned affordability mainly changes color and price. The crown still glows. | Chrome lane. Enlarge distinct tab silhouettes, reserve badge room, keep spread and ticket. Give unaffordable items a drawn state separate from owned tick. Keep numbers secondary, remove gold ramp. **Yes** — nonreader choice. |
| **X04 · P1** Trace colors drift even when the chapter token is right | Palette tables below, B(dressup,fairies,bakery), fish-cream and rare-cream. A/storybook-{dressup,fairies,bakery,aquarium}.json, Shared/StorybookCharacter.swift and A/storybook-girl.json. | §1–3. Repeated replacement browns, blue inks and pinks are systematic. A palette tag alone does not guarantee an exact rendered fill. | Palette lane. Resolve trace fills by material role before rasterizing, compare silhouettes on two grounds and record intentional exceptions for skin, selected dyes and player paint. Never globally map every near-white pixel. **Yes** — all hero art. |

## Character system, clothing and thumbnail checks

Use **asset**, **pair** and **risk** literally. An asset comparison can catch duplicate shapes, missing facial parts and weak contrast. A pair compares a rendered example against a corresponding selection or alternative. A risk needs an actual interaction or saved look. No count below represents an exhaustive screenshot matrix.

| Game | Picker → result check and residual risk |
|---|---|
| DressUp | F/pickers against F/hair, tones and expressions. 34 styles have distinct sheets, but the shared short crown makes front-only crops poor discriminators. Show the complete back mass and fringe in the tile. Five face shapes, eight tones, blink, happy, pout and sleepy states, special heart/star eyes, mouths, blush and brows inspected. Clean F is the control for D07. H’s tiny cap, half lids, oversized bunny ears, white under-shirt, pet clash and confetti are confirmed historical failures. Do not mark all seven as still shipped. |
| DressUp fit | Q01–07 cover 20 dress, 18 separates, 4 outer, 7 back, 6 neck, 18 prop and 30 hat comparisons. Q12 supplies three tray pairs. Inspect base skin → rear attachments → rear hair → body and visible liner → bottoms and socks → shoes → bodice → sleeves / outer → collar and pearls → face / bangs → hats and hand props against actual occlusion. Keep arm skin inside sleeve, distinguish hand from cuff and expose a shoe opening. Do not force a single global order onto split handles or hats. |
| DressUp pets | B(dressup) contains all 222 item records, including subparts normally filtered. B(fit) is a 93-look geometry study, incomplete liner, tint and clipping. B(pets) all 20 hosts, B(petwear) 33 wear items sampled across hosts, B(petfit) 20 × 5 backs. Visible fraction = alpha mask of back outside animal / whole back at rest, alpha >127 at 310×340 with legacy wear paths. Proxy colors. Test in runtime before accepting a fit. F/stage gives the girl-to-pet scale. |
| Tidy | Compared object shapes to six room scenes and fronts including bookshelf, fridge and crate. T01–03. No wearable rig. Pale kitchen pieces and the four toy faces deserve first checks. |
| Bakery | Compared eight customer bodies including pig, bunny, bear, frog, kitten, fox, puppy, panda to the face components. Q09 tests pig only. Compared frosts, cake layers, toppings and selectors against Q10’s prepared order. Protect the smile, cheeks and ears from the order card and food. |
| PetVet | Compared 16 patients, code expressions, 20 implements and stickers to exam/lobby samples. Tabby face remains legible on exam. Preserve that scale in lobby. Check thermometer and stethoscope ends on shortest patient before signing off contact. |
| Garden | Compared 8 plants + 3 growth stages, 6 hybrids, 12 decor, 7 visitors, 4 critters, 4 tools and stand pictures against the layered outdoor sample. The hedgehog and bird stand apart. Preserve wing motion on the small flying visitors without attaching wings to the head. |
| Aquarium | Compared 11 fish and their 11 rares, 16 decor, 5 visitors and hidden finds against day tank, night plate and dock props. Sea bunny is the weak pair. Keep one catch-dot and test small fry against the light band. The console and separate tank plates have visible shafts of light. Check the §4.2 room window at full width before adding another behind glass. |
| Fairies | Compared 12 complete figures to 15 wing records, 9 hair records, 5 accessories, 4 eye and 3 mouth assets. Small dresses, sleeves, mitten hands, tea table, wand and swing retain readable silhouettes. The salon mirror is the special case F01. Do not change the normal paint mask or stored wing marks. |
| Salon | Compared 15 clip, 14 tool and 3 chair records to the cape and hair reference, face poses, bows and client. Reference hair masses and F/salon help check framing but cannot prove live strand, cut, wet, dye, braid or rear hair clipping. Standalone Salon is hair care. The large hand is D03. |
| Spa | Happy, zen, surprised, sneeze, giggle and cozy compared at common scale. Five toys, eight bomb records including base, nine tools and four masks. Small rounded hands suit the figure. SpaFlatItems.swift reuses toy drawing in the tile. SpaFlatScene.swift clips a live reflection so the sample’s empty mirror is insufficient evidence of a bug. |
| Coloring | S/M 18 painted sticker + 13 tool/state masters. Candidate 26 stickers, 10 tool icons, 3 stamp states and 4 code marks. Compared cream sheets and placement samples, including unicorn, bunny, heart, cloud, ribbon, sparkle, stamps and brush. **279 .webp coloring pages and their page thumbnails excluded pending Rico’s separate decision.** |
| IceCream | Compared 4 stations, 5 bases, 13 flavor records, 12 toppings, 6 fruit and 8 customers with bowl, cone, swirl and counter reference. Bunny reads at full size. Keep ears clear of awning. Check each stack under topping placement and in the order miniature. |
| PotionLab | Compared four creatures to individual eye and mouth components including wince, happy and surprise. Seven bottle profiles, eight ingredient pictures and nine tools against day/night arches. S dragon’s side wings sit behind torso. M places bottle ellipses by shelf in PotionLabFlatScene.swift:135–138. Do not infer a loose bottle from a standalone sheet. |
| Pizza | Compared ten topping silhouettes, four crusts, peel, roller, cutter, sauce and cheese against sampled counter, oven and customer portraits. Heart, star and kitty on pale paper need a distinct rim. PizzaPaint.swift:1304 adds the requested toppings after the plain miniature. The intermediate blank disc alone is not a missing order. |

### Chrome and audience

B(icons) samples 33 drawn ChromeDrawing paths. B(layout) reconstructs proportional shop arches, ticket positions, ribbon spacing and stamp crops. It omits dynamic content. Shared/GameChrome.swift:23 is an accessibility representation. The visible fallback at :64 is conditional. Avoid counting both as screen failures. The two-page spread, timber edge, spine and soft sticker silhouettes are useful. Test unseen, completed and dimmed tabs beside the first and last pages. Compare six visible arches with owned, affordable and unavailable tickets, including illustrative miniatures. Preserve a picture cue when numbers are hidden. Shared/Theme.swift:69–76 declares Fredoka display and label weights plus Patrick Hand accent. Keep Shared/StickerBook.swift:798 secondary and use Fredoka or heavy rounded type for any essential number. No loaded-font or hit-test certification.

**Predicted immediate appeal, best first** — a design judgment at reduced iPad scale, no observed child session. Rank uses the shipped tree only. Higher ranks reward a recognizable friend, an unmistakable choice and a grounded result.

| Rank | Chapter | First look at age four or five |
|---|---|---|
| 1 | Garden | The high-contrast bird, hedgehog and varied flowers reward searching. |
| 2 | Fairies | Twelve distinct hair and dress silhouettes make choosing fun. Mirror wings need separation. |
| 3 | Aquarium | The reef has strong depth and recognizable swimmers. Tiny rare variants fade. |
| 4 | IceCream | Bold animals and fruit read quickly, pale toppings less so. |
| 5 | Spa | Sleepy and giggling poses communicate without reading. White edges recede. |
| 6 | PetVet | Clear patients invite care. A cue over the eyes hides the most important feedback. |
| 7 | PotionLab | Round creatures and bright ingredients invite experimentation. Faces are cramped in the switcher. |
| 8 | Salon | Familiar chair, bow and scissors. Tiny pale clips disappoint on light hair. |
| 9 | Coloring | Attractive subjects but the wooden stamp row asks a nonreader to notice tiny marks. |
| 10 | Pizza | Clear toppings and an inviting bunny, but pale dough shapes need a stronger edge. |
| 11 | Tidy | Readable rooms, but blank toys give little emotional reward. |
| 12 | Bakery | The pig should be the friend behind a counter. Seams and awkward scale break that story. |
| 13 | DressUp | The main reward is seeing her chosen outfit fit. Floating clothes, hidden rewards and the adult hand work directly against that. |

## Palette and surface inventory

All 13 chapter tint declarations match §3. Counts below measure exposure against the 35 distinct six-digit 0x values in the law. They include repeated literals. Off-token does not automatically mean visible or prohibited. Runtime masks, alternative renderers, tint inputs, legacy assets and player colors can differ. The evidence to prioritize is a repeated large fill or an actual mismatch like X01, not the total alone.

### Swift

All .swift under App/Sources, grouped by parent game, Shared or Drawer. Unmarked rows use M. Additional rows show S PotionLab, shipped .417 Pizza (38b102f) and staged Coloring, and R DressUp/Bakery. Remove line and block comments. Count exact six-digit # or 0x literals without a seventh hex digit. Unique and saturated columns refer to off-token only. Saturated = HSV S > 0.75, a screening threshold. G/H/R/K/L/I = linear, radial, conic, angular or elliptical gradient calls / shadow calls / same-line shadow with positive literal radius directly after radius label / .black mentions except immediate weight label plus literal black / gloss, shine, glint, sheen or specular substrings / direct Image(systemName:) calls. Case insensitive. R misses expressions. K includes masks and dimmers. L includes identifiers. Values are occurrences, never a count of visible outlines or distinct defects.

| Surface | Off/all | Unique | Saturated | G/H/R/K/L/I | Frequent off-token | Highest off-token files |
|---|---:|---:|---:|---|---|---|
| Aquarium | 589/676 | 417 | 31 | 59/3/0/0/19/0 | FFFFFF ×32, FFE69A ×13 | AquariumDecor.swift ×172, AquariumFish.swift ×132 |
| Bakery | 241/279 | 169 | 38 | 26/8/8/4/19/0 | FFCF4A ×6, FFE38A ×5 | BakeryFinds.swift ×62, TreatView.swift ×35 |
| Coloring | 299/323 | 155 | 29 | 7/22/21/6/28/2 | FF8FB8 ×15, FF9AC9 ×14 | ColoringStickers.swift ×135, ColoringFinds.swift ×62 |
| Drawer | 1/1 | 1 | 0 | 1/1/0/0/0/0 | FFFDF5 ×1 | DrawerView.swift ×1 |
| DressUp | 644/744 | 415 | 28 | 22/41/36/2/37/6 | FFFFFF ×38, F45C9A ×16 | PinnedFairyView.swift ×132, DressUpOutfits.swift ×109 |
| Fairies | 513/647 | 330 | 28 | 34/5/4/0/7/0 | FFE38A ×32, FF8FB8 ×15 | FairiesArt.swift ×241, FairiesModel.swift ×175 |
| Garden | 868/1071 | 623 | 72 | 96/22/12/4/34/0 | FFFFFF ×13, FFE38A ×10 | GardenScene.swift ×428, GardenPlants.swift ×158 |
| IceCream | 330/392 | 213 | 27 | 45/2/0/1/14/0 | FFFFFF ×13, FF9EC4 ×6 | IceCreamTreatArt.swift ×92, IceCreamFinds.swift ×77 |
| PetVet | 111/126 | 82 | 7 | 12/6/6/0/3/8 | FF8FB8 ×5, D99E2B ×4 | PetVetFX.swift ×46, PetVetFinds.swift ×45 |
| Pizza | 188/195 | 154 | 52 | 56/11/10/22/0/0 | D94132 ×3, D99622 ×3 | PizzaPaint.swift ×87, PizzaFinds.swift ×57 |
| PotionLab | 205/254 | 176 | 16 | 36/6/5/3/3/0 | FFD44A ×4, FFB8E8 ×3 | PotionPaint.swift ×130, PotionSim.swift ×23 |
| Salon | 174/214 | 148 | 6 | 26/8/4/0/59/0 | FF6B9D ×3, FFD66E ×3 | SalonArt.swift ×57, SalonFinds.swift ×49 |
| Shared | 248/385 | 224 | 12 | 24/10/5/2/3/2 | E6A93B ×5, FFE6F0 ×3 | TreasureArtExtras.swift ×170, PinnedFairyContract.swift ×52 |
| Spa | 261/302 | 195 | 10 | 56/1/0/0/20/0 | FF9ECF ×6, FFB3CF ×5 | SpaPaint.swift ×166, SpaFinds.swift ×52 |
| Tidy | 448/509 | 291 | 3 | 45/15/10/0/28/0 | FFE38A ×22, FFE074 ×11 | UnpackingItems.swift ×138, UnpackingRooms.swift ×97 |
| PotionLab cdeb37e | 205/220 | 176 | 16 | 36/6/5/3/3/0 | FFD44A ×4, FFB8E8 ×3 | PotionPaint.swift ×130, PotionSim.swift ×23 |
| Pizza 38b102f | 191/252 | 157 | 52 | 56/11/0/16/0/0 | D94132 ×3, D99622 ×3 | PizzaPaint.swift ×87, PizzaFinds.swift ×57 |
| Coloring 2164dd1 | 304/333 | 158 | 29 | 7/22/21/6/28/2 | FF8FB8 ×16, FF9AC9 ×14 | ColoringStickers.swift ×135, ColoringFinds.swift ×62 |
| DressUp ca0b54e | 607/733 | 385 | 24 | 19/37/32/1/37/6 | FFFFFF ×38, F45C9A ×15 | PinnedFairyView.swift ×132, DressUpOutfits.swift ×109 |
| Bakery ca0b54e | 241/279 | 169 | 38 | 26/7/7/4/19/0 | FFCF4A ×6, FFE38A ×5 | BakeryFinds.swift ×62, TreatView.swift ×35 |

For example, AquariumGame.swift:504,684,1062, SalonGame.swift:975,1167 and PizzaGame.swift:407 on the wiring branch choose zero blur on the flat path. SpaGame.swift:24, IceCreamGame.swift:23 and PotionGame.swift:27 route to new tile art before legacy gradients. The older report’s 14–16 are superseded for those paths. Preserve artwork choice colors independently of controls.

### Traced fills

Exact six-digit fill fields recursively under each J items record. Body and pet parts separate. Girl is A/storybook-girl.json parts, a reference, not proof all those colors render. Zero literal #000000 fills or strokes found across these manifests. No off-token fills in these records exceed the saturation threshold. Pizza 38b102f matches .417. Coloring is staged. Hex pairs at right are actual values, not token labels.

| Manifest and revision | Off/all | Unique | Saturated | Frequent off-token | Highest off-token IDs |
|---|---:|---:|---:|---|---|
| aquarium 9202554 | 512/771 | 96 | 0 | 334761 ×41, F0A07E ×34 | fish/guppy ×36, rare/blueClownfish ×34 |
| bakery 9202554 | 223/458 | 42 | 0 | F0A07E ×20, BC9164 ×13 | top_raspberry ×9, cust_bear ×8 |
| dressup 9202554 | 585/975 | 31 | 0 | 764F40 ×83, 8F5A3E ×71 | hb_drills ×28, hb_braids ×18 |
| dressup body+pets 9202554 | 156/298 | 16 | 0 | B96D67 ×31, 334761 ×25 | redpanda ×16, hamster ×13 |
| fairies 9202554 | 524/1063 | 47 | 0 | AD6A7F ×66, FFC8A9 ×41 | find-silkFairy ×26, find-compactParty ×25 |
| garden 9202554 | 368/624 | 36 | 0 | 72B6A6 ×47, 9FB0EF ×35 | plant_lavender ×41, plant_carrot ×38 |
| girl 9202554 | 38/38 | 18 | 0 | F9CCAB ×5, F0996B ×4 | girl ×38 |
| icecream 9202554 | 189/380 | 50 | 0 | D97169 ×12, F0A07E ×10 | station_smoothie ×20, station_scoop ×12 |
| petvet 9202554 | 240/502 | 49 | 0 | B96D67 ×22, 334761 ×20 | tool:stethoscope ×14, find:gentleDoctor ×14 |
| potionlab 9202554 | 229/358 | 89 | 0 | F0A07E ×18, E5EEF6 ×9 | finds/rainbowUnicorn ×38, finds/love ×11 |
| salon 9202554 | 137/287 | 44 | 0 | 9FB0EF ×13, AD6A7F ×11 | bottles-left ×12, clip-heartJewel ×11 |
| spa 9202554 | 48/304 | 22 | 0 | 81C8FA ×7, 74A398 ×5 | toy-turtle ×8, toy-whale ×5 |
| tidy 9202554 | 0/440 | 0 | 0 | — | — |
| coloring 2164dd1 | 134/322 | 26 | 0 | D97169 ×25, 9FB0EF ×16 | sticker-unicorn ×19, sticker-cupcake ×11 |
| pizza 38b102f | 141/389 | 22 | 0 | E1B788 ×24, C7927B ×17 | oven ×29, cornCheeseBowl ×28 |
| dressup ca0b54e | 380/1086 | 23 | 0 | 764F40 ×83, 8F5A3E ×71 | hb_drills ×28, hb_braids ×18 |
| dressup body+pets ca0b54e | 151/304 | 14 | 0 | B96D67 ×31, 334761 ×25 | redpanda ×16, hamster ×13 |

DressUp totals including pets and body go from 741/1,273 to 531/1,390 in R. Prioritize hair browns and facial ink by role. Tidy’s 0/440 did not catch T01.

### Raster plates and selected sprite sets

Native PNG opaque RGB pixels only, alpha 255. Exact comparison includes composited shade planes and antialiasing. The count of pure black pixels does not establish an outline. Groups use the A filename prefix. storybook = Salon, room = PotionLab, bg_ = DressUp, pizza and plate = shipped .417 Pizza and staged Coloring. Coloring = all S/M sprites including duplicate layer files, PotionLab = two S sprite masters, launch = X01. Worst file by absolute off-token pixel count.

| Group | Files | Off/opaque | Worst file | Most common off-token × pixels | Black pixels |
|---|---:|---:|---|---|---:|
| Coloring | 62 | 26321372/26324534 | sticker-kitty.png | FFFFFF ×1348940 | 592 |
| PotionLab | 2 | 1098014/1098021 | dragon.png | E8D2D8 ×300 | 0 |
| aquarium | 3 | 4294485/7695808 | aquarium-room-console.png | C2DFF4 ×1313906 | 0 |
| bakery | 2 | 2383510/2400463 | bakery-backdrop.png | F0DCC6 ×669140 | 0 |
| bg_ | 16 | 20543753/28311552 | bg_bakery.png | 9FD0F0 ×1625242 | 0 |
| fairies | 1 | 1767629/1769472 | fairies-berry.png | ECD4DC ×441529 | 0 |
| garden | 1 | 3075456/3145728 | garden-backyard.png | 88C5EC ×426145 | 0 |
| icecream | 1 | 1756543/1769472 | icecream-parlor-sky.png | D0E2EF ×511775 | 0 |
| launch | 2 | 1081772/1239424 | icon-1024.png | BA804F ×380676 | 0 |
| petvet | 2 | 8788720/9340800 | petvet-exam.png | CDE3DD ×2616522 | 0 |
| pizza | 1 | 3412839/3416064 | pizza-pizzeria-wall.png | EFD2CF ×645664 | 0 |
| plate | 1 | 1759536/1769472 | plate-coloring-buttercup.png | EEE3BD ×575008 | 0 |
| room | 2 | 3917279/6832128 | room-arches.png | 748195 ×1118858 | 0 |
| spa | 1 | 1759536/1769472 | spa-sky.png | CDDFEC ×575008 | 0 |
| storybook | 1 | 1767629/1769472 | storybook-salon-berry.png | ECD4DC ×441529 | 0 |
| tidy | 25 | 13899579/30259237 | tidy-room-starlightBalcony.png | FBE7D1 ×1142696 | 0 |

## Dispatch and dependencies

| Order | Owner and boundary | Acceptance |
|---|---|---|
| 1 | Muse and Rico review R Q01–13 and clean F control D07 together. Freeze head, body anchors and grip locations. Resolve the spill interaction boundary before integrating any hand work. | R is evidence only. Its own sheet README flags a temporary workflow and separate behavior changes. Neither belongs in an art-only handoff. |
| 2 | Existing refinement lane owns D01–03, D05–06, D08–11 and B01–03. T02 and V01–02 overlap its room and hint pass. | Keep proposed grips, lower wing pivot, tapered palm and continuous counter for review. Still require costume identity, jewel cheek clearance, pack visibility, curls, angel contrast, kitchen contact, chin clearance, tray crop and wide rooms. Do not commission competing replacements. |
| 3 | Independent Tidy toy artist can take T01 and T03 immediately. Companion D04/D12 follows D02’s attachment convention. Fairies F01/F02 keeps its own paint geometry. Clinic plate V01 still needs its mount. | Approve each character family and each rear-item silhouette in context before extending it. |
| 4 | Coloring wiring retains C01–03. Pizza P01–02, IceCream I01–02 and PotionLab L01–02 now need only post-ship review. Fold in G01, A01–02, S01–02 and W01–02 by chapter. | No new wiring branches needed for already shipped chapters. Show a paired tile and result for every selectable ID on the production route. |
| 5 | Shared chrome X02–03 can start in parallel with approved controls. Apply to G02, B03, D11, C03, V02 and L02 after local layouts settle. Palette X04 starts with role mapping, waits for approved silhouettes before bulk export. X01 waits for D07. | Review the drawer, six arches, spread, activity modal and one dense tray together. Close remaining P2 items with matching samples. |

**Regenerate or re-export art** — X01 launcher and launch masters, V01 clinic plates if the bracket is baked, D10 park plate if the disc persists, T01 the four toy face parts, D05 hood and shaped garment panels, F01 inner contours if the existing paths cannot seat lower. Use the approved flat masters. Regenerate only affected outputs. There is no demonstrated need to replace whole packs.

**Code, vector geometry or composition first** — D01–04, D06–12, B01–03, T02–03, V01 seats and V02, G01–02, A01–02, F01 mask-safe composition and F02, S01–02, W01–02, I01–02 and L01–02. Reuse existing wiring art for C01–03 and P01–02. X02–04 belong in shared surface and material handling. Recheck exported colors after approval. No changes to saves, prices, IDs, unlocks or art direction.

### Sample gate and limits

**SAMPLE-BEFORE-MERGE = YES for every row.** The last column gives the individual reason. Rico reviews matched crops at 1024×834 and wider landscape plus an arm’s-length size view. Include the entire UI and a close crop, same picked item, skin, dye, state, motion extreme and revision. A passing test is insufficient. Muse retains review and integration.

This was an image, asset, geometry and source audit on Windows. No local iOS simulator or physical iPad run. No new application tests. R’s 123 matched components are valuable but do not cover every live screen. No independent touch, timing, spill or saved-state verification. No complete rendered comparison of every selectable ID against all equipped colors, layering permutations, avatar variants, expressions, hats, footwear, procedural pieces, moving hands, hover, unavailable and disabled states. The 12 procedural DressUp exceptions are outside the raw manifest study. B(ref192) is an intermediate 78-item conversion diagnostic, superseded by Q for runtime placement. Older B(details) is an approximate geometry study, used only for historical Pizza. B(layout) is schematic. No current full-screen runtime proof of shop, book, all dynamic menus, load-time typography, every launch size or every later game. Placement sheets and isolated traces cannot prove final crop, motion or touch. No childhood usability trial. The 279 pages remain outside this decision. These gaps are open verification work, never a clean bill of health.