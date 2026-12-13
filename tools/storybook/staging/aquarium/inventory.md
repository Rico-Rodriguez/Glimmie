# Aquarium repo inventory (staging, Dec 12 2026)

Read-only inventory against `origin/main` after the chrome-coverage merge
(PR #90, `b6442a9`; face-redesign PR #89 `7a03015` below it). Re-verify
against your branch base before pinning; if a value here disagrees with
the code, the code wins and the converter must fail loudly.

## Sources

| File | Lines | Role |
|---|---|---|
| `App/Sources/Games/Aquarium/AquariumModel.swift` | 536 | `AGeo`, `FishKind` (11), `AquaTool`, `AquaEggPalette` (3), `AquaHiddenSpotKind` (4), save types |
| `App/Sources/Games/Aquarium/AquariumFish.swift` | 1033 | `AquaFishPainter`, `FishColors` variants 0/1/2 per kind, growth/gulp/sleep/puff states |
| `App/Sources/Games/Aquarium/AquariumDecor.swift` | 1588 | `AquaDecorPainter` (16 kinds), egg patterns, hidden spots, gifts, wishes |
| `App/Sources/Games/Aquarium/AquariumFinds.swift` | 728 | `AquaRare` tints, `AquaFind` (11 rare + 5 visitors + pearl), `AVisitorKind` (5) |
| `App/Sources/Games/Aquarium/AquariumScene.swift` | — | tank/room scene, paint order, night mode |
| `App/Sources/Games/Aquarium/AquariumGame.swift` | 1097 | dock slots food/wiper/hoop/sub/net/drawer, tile icon, `AquaSFX` (21) |
| `App/Sources/Games/Aquarium/AquariumSim.swift` | — | simulation, feeding, eggs, visitors, hidden spots |
| `App/Sources/Games/Aquarium/AquariumReefBehavior.swift` | 439 | decor anchors (swimThrough/hideout/sleepBed), activities, gifts, egg patterns |
| `Tests/AquariumTests.swift` | — | existing tests; must pass unmodified |

## Enums / geometry (verify in code)

- `FishKind`: goldfish, clownfish, angelfish, tetra, puffer, betta,
  guppy, seahorse, axolotl, seaBunny, narwhal (11, in this order).
- `AquaDecorKind`: castle, chest, diver, bubbler, ship, rock, seaweed,
  coral, anemone, grass, shell, starfish, crystal, rainbowCoral,
  unicorn, koiBridge (16). crystal/rainbowCoral/unicorn currently draw
  via shared `TreasureArt`; koiBridge is Aquarium-local (model 168x84
  vs TreasureArt 148x96 mismatch — manifest uses model size).
- `AVisitorKind`: crab, octopus, jellyfish, turtle, babyFish (5).
- `AquaHiddenSpotKind`: hermitCrab, glowSeahorse, starfish, sunkenPearl (4).
- `AquaFind`: galaxyGoldfish, blueClownfish, goldenAngelfish, pinkTetra,
  mintPuffer, opalBetta, goldenGuppy, tealSeahorse, starlightAxolotl,
  lavenderSeaBunny, pastelNarwhal, crab, octopus, jellyfish, turtle,
  babyFish, pearl (17).
- `AquaEggPalette`: pinkSpeckle, mintSwirl, lilacStar (3).
- Dock `AquaSlot`: food, wiper, hoop, sub, net, drawer. Tools staged:
  food/wiper/hoop/net/egg/fish/decor (7). No flat submarine/drawer art
  staged (fillers retained by coordinator) — those dock icons stay code
  in storybook palette unless the brief says otherwise.
- `AGeo`: design stage 1024x834, tank rect 46,122 932x574, hood 96,
  rim 122, water 158, bottom 696, drawer 656 (manifest `repo_basis`;
  re-verify every number in `AquariumModel.swift`).
- Fish design sizes (length+tail, height): goldfish 116x46, clownfish
  80x32, angelfish 78x58, tetra 41x12, puffer 66x42, betta 100x50,
  guppy 62x30, seahorse 30x74, axolotl 96x34, seaBunny 54x26,
  narwhal 94x34. Growth scale baby 0.55 / kid 0.78 / adult 1.0;
  facing flip-x; gulp, sleeping, puffer puff states.
- Decor design sizes: castle 150x170, chest 96x70, diver 70x128,
  bubbler 64x38, ship 230x150, rock 150x96, seaweed 90x250,
  coral 110x110, anemone 96x76, grass 110x120, shell 54x44,
  starfish 60x36, crystal 84x76, rainbowCoral 116x104,
  unicorn 110x140, koiBridge 168x84. Bottom-center rest anchor,
  flip flag mirrors, sway for seaweed/anemone/grass/rainbowCoral.
- Sounds: 21 `AquaSFX` (bloop, pop, plop, splash, splish, gulp, squeak,
  tink, thud, shake, puff, swish, chime, blub, creak, bag, pick, click,
  boing, hum, pump) — names unchanged.
