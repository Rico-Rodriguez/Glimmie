# Garden asset production — Dec 11, 2026 (asset-only, no repo writes, not wired/shipped)
Route: 19 local Ideogram 4.6 Dev Q6_K units via ComfyUI PC (1024², 12 steps, template v2):
8 plant singles (seeds 20261601-08), 7 visitor singles (20261621-27), 4 sprite pages
(g-hybrids 20261611, g-decor1 12, g-decor2 13, g-tools 14). Queue empty at submit, jobs queued,
nothing restarted/killed; 715s total. Slice cream-key + vtracer (6/16/8/20), palette-snap
exact+0.82/1.12, parts grouped by fill in paint order, transparent PNG+SVG.
Repo read-only via SSH mothership-wsl: PlantKind 8 (heights 232/138/116/132/90/186/72/88),
HybridKind 6, DecorKind 12 (sizes in manifest), GVisitorKind 7 (flies: bluebird/owl/hummingbird),
GardenTool shovel/can/seeds/decor, farmstand wrap5/ribbon5/jamLid5 + orderKind bouquet/jamJar/
farmBasket, GardenFind 15, GardenSeason 4, Weather 4.
Coverage 58/58 queue items, remaining none: plants 8, hybrids 6, decor 12, visitors 7,
tools+farmstand 9 (shovel/can/seedPacket/decorTray/bouquet/jamJar/basket/wrapPaper/ribbon;
wrap/ribbon/jam-lid/seed-packet per-kind = tint sets in manifest), backdrop 1 (kit composition
2048x1536 hills-panorama + sage lawn + sunbeam; kit sage plate also copied; seasons/weather =
code tint overlays), finds 15 tint/reuse (8 rare-plant tints + 7 visitor reuse, manifest).
Extras from page filler cells: growth_sprout/seedling/bud (shared growth states; growing =
ripe scaled, bottom-center anchor), scene_fence, scene_soilBed, critter butterfly/ladybug/bee/
worm, 7 code FX/wish shapes. Total sliced assets 51 PNG+SVG + backdrop plates + code shapes.
Generated 19 units, accepted 19, rejected 0, reused: backdrop kit components/plate, finds.
QA: raw sheets (19/19), zoom crops (flamingo/unicorn statues + seed packet faceless, snail/owl
eyes), cream + eucalyptus sheets per category, placement/scale proof in garden scene at repo
design heights. No faces on plants/decor/tools/farmstand, visitors navy oval eyes + single
catch-dot, no lashes/anime, near-black 0.0 all 51, all 58 SVGs parse, no text/gradients/
watercolor/gloss (hummingbird wing slight soft edge).
Defects: owl navy eyes sit on cream facial discs (species marking, reads sclera-adjacent);
critter bee/butterfly/ladybug eyes have cream rings (sclera-like) — regen/eye-swap candidate at
wiring; tomato has 5 fruits, strawberry extra orange berries; cottonSunflower reads pink daisy;
decorTray items tiny; carrot/lavender/strawberry traces 43-50 paths (foliage detail).
Manifest: per-asset exact ID/seed/prompt/settings/paths/bbox/size/design_size/fills/parts/
paint_order/anchor/tint/growth_states/QA. Raw pages also on PC ~/glimmie-garden-dec11/.
