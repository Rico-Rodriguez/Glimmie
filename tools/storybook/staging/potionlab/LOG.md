# PotionLab asset production — Dec 11, 2026 (asset-only, no repo writes, not wired/shipped)
Route: 8 local Ideogram 4.6 Dev Q6_K units via ComfyUI PC (1024², 12 steps, seeds
20261901-08, template v2 navy-oval creatures / faceless objects): 4 creature singles
(unicorn/dragon/kitty/frog, replacing 2 watercolor rigs dragon/frog + 2 vector),
cauldron single, 3 sprite pages (ingredients 8+moon filler, bottles 7+corks/funnel
fillers, tools 9). Jobs queued behind 38 pending from other workers (~28 min wall),
nothing restarted/killed. Slice cream-key (hole-keying off for creatures/cauldron/
bottles) + vtracer (6/16/8/20), palette-snap exact Sunlit +0.82/1.12, parts grouped
by fill in paint order, transparent PNG+SVG. Pale glass (cauldron/bottles) got a
periwinkle-shade edge ring in post for wash-bg legibility (scripts/fix_glass_edge.py).
Bottles page tall/heart cells were swapped by the model; corrected with hand boxes.
Repo read-only SSH mothership-wsl HEAD 126ae53: LabCreature 4 (atlas rigs 2/4),
PIngredient 8, PBottleShape 7 (mouth-62/bottom58/cork-78), PotionKind 10 (queue said
11), finds 10+2 unicorn = 12 (queue est 13), PMagic 8, TransformationEffect 11,
cauldron 540,432 r138 neck88 rim250, creature feet 185,567 scale .34, arch windows
48,112 274x344 + 416,114 248x274, design 1024x834.
Coverage 33/33 repo-exact surfaces (queue 34 -1 finds overcount), remaining none:
creatures 4, ingredients 8, bottles 7, cauldron 1, room 1 (+moonlit variant, +kit
periwinkle plate), finds 12 tint/reuse. Plus 9 tools, 20 code shapes (eye/mouth/
cheeks/bubble/sparkle/heart/flame/moon/drop/snowflake/rainbowArc/cloud/cork),
3 fillers. Generated 8 units, accepted 8/8 first try, rejected 0.
QA: all 8 raw units + creatures/ingredients/bottles/tools/finds/code sheets on cream
+ periwinkle wash + room placement proof at repo geometry visually inspected;
near-black 0.0 all sliced; 64 SVGs parse+render (cairosvg); 64 asset PNGs transparent
corners; no object faces, no anime/lashes/sclera, no text/gradients/watercolor/gloss.
Defects: dragon horizontal oval eyes; frog eye-bumps read as ears; unicorn mane small;
cauldron pale/low-contrast on wash, heart gem small, interior opaque (liquid sim
draws over/masks at wiring); bottle liquid colors vary by shape (tintable region),
baked fill level; bubbleBerry 4 berries; cushion domed vs flat repo cushion; stand
back board top-only; valve wheel ship-like; backdrop patch seam faint x~545; finds
tints hue-rotated to Sunlit family, rainbow bands code FX; baked eyes/mouths need
code-shape swaps for expression states.
Files: pages/ 8 PNG+prompt · creatures/ ingredients/ bottles/ tools/ cauldron/ finds/
code/ PNG+SVG · backdrop/ room-arches(+night)+periwinkle plate+composition.json ·
sheets/ 15 · manifest.json (per-asset seed/prompt/paths/fills/paint order/bbox/anchor/
design size/tint/states/QA/defects) · defects.json · scripts/ (pages_def, gen_potionlab
[PC], slice_trace, fix_glass_edge, build_rest, finalize, boxes.json). Raw also PC
~/glimmie-potionlab-dec11/.
