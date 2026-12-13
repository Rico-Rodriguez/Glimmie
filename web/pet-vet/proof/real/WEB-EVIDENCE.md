# Glimmie web · live room captures

[Contact sheet](contact.jpg) · Chromium, 1024 × 768, touch enabled. These are real browser frames, not native parity sign-off. No mock saves or pasted scene graphics. The [two historical comparisons](VISUAL-QA.md) are separate: only Pet Vet and Bakery have matching archived simulator states here.

| Room | What the picture shows |
|---|---|
| [Home](home.jpg) | Live four-at-a-time drawer, first page |
| [Pet Vet](pet-vet-exam.jpg) | Kitty before either treatment |
| [Bakery](bakery-cupcake.jpg) | Empty cupcake mixing bowl |
| [Dress Up](dress-up.jpg) | Closet with the crown and blue dress |
| [Fairies](fairies.jpg) | Companions and their picture wishes |
| [Salon](salon.jpg) | Client in the chair before styling |
| [Spa](spa.jpg) | Rose bath and cloud sponge foam |
| [Tidy](tidy.jpg) | Classic fridge after the first match |
| [Garden](garden.jpg) | Two plots grown and watered |
| [Aquarium](aquarium.jpg) | Fresh aquarium with schooling fish and eggs |
| [Ice Cream](ice-cream.jpg) | Strawberry scoop with a cherry |
| [Pizza](pizza.jpg) | Heart crust, tomato, mozzarella and pepperoni before baking |
| [Potion Lab](potion-lab.jpg) | Rose and glitter, with the first potion bottled |
| [Sticker Book](sticker-book.jpg) | Two earned discoveries from a genuine Kitty visit |
| [Treasure Shop](treasure-shop.jpg) | First four products before a purchase |

## Reproduce

From `web/pet-vet`, run `npm run build`. Set `GLIMMIE_PROOF=1` in your shell **only** when you intend to refresh the tracked files. The camera starts and stops its own local Vite preview on 127.0.0.1:5188.

```sh
npm test -- real-drawer real-sticker-book real-parity --workers=1
node tests/real-proof.mjs dress-up fairies salon spa tidy garden aquarium ice-cream pizza potion-lab treasure-shop --sheet
```

To keep just the committed historical comparisons, omit `real-parity` from the first command. For gameplay assertions run the full `npm test` separately with the proof variable unset. Do not run the camera while rebuilding. The sheet rechecks dimensions, blank frames and duplicate layouts; it does not test game mechanics. Slight changes between captures are expected where props, expressions and customers animate or vary.
