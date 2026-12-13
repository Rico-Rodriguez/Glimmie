# Aquarium asset production — Dec 11, 2026 (asset-only, no repo writes, not wired/shipped)
Route: 8 local Ideogram 4.6 Dev Q6_K sprite pages via ComfyUI PC (1024², 12 steps, seeds
20261801-08, template v2 navy-oval animals / faceless decor-tools-tank). Fish/visitors 2x2 pages,
decor/tools 3x3. Jobs queued behind other workers (~16 min wall), nothing restarted/killed.
Slice cream-key + vtracer (6/16/8/20), palette-snap exact Sunlit +0.82/1.12, parts grouped by fill,
transparent PNG+SVG. Rare 11 = hue-tint of base fish + retrace. Hidden glowSeahorse = mint tint of
seahorse, starfish = decor reuse. Backdrops: backdrop-kit compositions (veranda mint plate +
room-console 2048x1668 at AGeo geometry, reef-tank 1864x1148 + night tint).
Repo read-only SSH mothership-wsl HEAD 126ae53: FishKind 11, AquaDecorKind 16 (queue said 14 —
unicorn+koiBridge also produced), AVisitorKind 5, AquaTool 7 (+submarine/drawer dock fillers),
AquaHiddenSpotKind 4, AquaFind rare 11, tank 46,122 932x574, design 1024x834.
Coverage 56/56 repo-exact surfaces (queue 54/54 + 2 extra decor), remaining none:
fish 11, rare 11 tint, decor 16, visitors 5, tools 7, hidden 4, backdrop 2 (+night, +kit plate).
Plus 15 code shapes (eye/mouth/cheeks/bubble/sparkle/heart/flake/pearlPellet/moss/3 egg palettes)
and 6 fillers (white goldfish, singing clam, rock arch, coin pile, submarine, drawer).
Generated 8 units, accepted 8/8 first try, rejected 0. Reused: kit mint plate, decor starfish,
seahorse base for glowSeahorse, decor silhouettes in reef backdrop.
QA: all 8 raw pages + fish/visitors-hidden/decor/tools-code/rare sheets on cream + veranda-mint
wash + tank placement proof at design sizes visually inspected; near-black 0.0 all 47 sliced;
75 SVGs render (cairosvg); 54 asset PNGs transparent; no #2A2238, no object faces, no
anime/lashes/sclera, no text/gradients/watercolor/gloss observed.
Defects: puffer far-eye sliver, axolotl/seaBunny/narwhal two-eye 3/4 view; babyFish huge eye;
hermitCrab snail-like no claws; decor tool icon plain blocky, hoop magnifier-ish, net mesh pale;
starfish/ship/seaweed aspect vs repo slots (contain-fit); koiBridge model vs TreasureArt size
mismatch; rare tints hue-rotated toward palette, not exact AquaRare hex; reef water hard
two-plane band; baked eyes need code-shape swap for sleep/gulp, hoop/net back-front split at wiring.
Files: pages/ 8 PNG+prompt · fish/ visitors/ decor/ tools/ hidden/ rare/ code/ PNG+SVG ·
backdrop/ room-console+reef-tank(+night)+mint plate+composition.json · sheets/ 13 ·
manifest.json (per-asset seed/prompt/fills/parts/bbox/anchor/design size/tint/states/QA) ·
scripts/ (pages_def, gen_aquarium, slice_trace, build_rest, compose, finalize). Raw also PC ~/glimmie-aquarium-dec11/.
