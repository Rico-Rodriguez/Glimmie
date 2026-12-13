# Glimmie web game inventory

Base: `204d897` on the browser prototype. Checkpoint IDs below are commits on the integrated branch, not the lane-specific precursor hashes. Each row is a playable loop, not a claim of exhaustive native content parity. Coloring is excluded.

| Done | Game | Playable activities | Checkpoint |
| --- | --- | --- | --- |
| [x] | Home & drawer | Four-card pages, resume markers, sound, collection, recovery, photo gate | 2600598 |
| [x] | Dress Up | Wardrobe, makeup, nails, pets, playhouse, runway, photo studio | 30a9182 |
| [x] | Fairies | Dance, wing salon, wand maker, pixie tea | 4ad8d8d |
| [x] | Salon | Cut and color, wash and dry, clip studio | af27a3f |
| [x] | Spa | Bubble bath, fruit masks, tub toys | bd7e336 |
| [x] | Pet Vet | Swab and bandage bunny; old visit migration | 354ad25 |
| [x] | Bakery | Cupcake, cake, bungeoppang | 2699032 |
| [x] | Tidy | Classic, Shuffle, Unpacking | e19ed3a |
| [x] | Garden | Flowers, jam, harvest, little helpers | 4f303e0 |
| [x] | Aquarium | Fish care, hatch, hoop trick, reef friends | 8858a46 |
| [x] | Ice Cream | Scoops, soft serve, smoothie, bingsu | 3357e2a |
| [x] | Pizza | Make and slice a pizza | 6a75af6 |
| [x] | Potion Lab | Brew with Frog | 17cdb7f |
| [x] | Sticker Book | Make a keepsake | e36f039 |
| [x] | Treasure Shop | Wrap a treasure with free and paid charms | d2b0625 |

**Remaining games in scope: none.** Each activity uses its own resumable pick sequence. Shared state and the production offline set began at 354ad25. Rendering, semantic actions, save acknowledgement and protected replay are shared via 2600598. Tests and screenshot generation: c142fef, 76f17a7, 55f41b4.

[Run instructions and real-device limits](README.md) • [Contact sheet](proof/contact-sheet.jpg) • [Individual game captures](proof/)
