# Pizza asset production — Dec 11, 2026 (asset-only, no repo writes, not wired/shipped)
Route: 5 local Ideogram 4.6 Dev Q6_K units via ComfyUI PC (1024², 12 steps, seeds 20261901-05,
template v2 faceless food/tools/oven): toppings 3x3+2x2, tools 3x3, oven + counter full-frame singles.
Queued behind other workers (~24 min wall), nothing restarted/killed. Slice cream-key (hand boxes
tools) + vtracer 6/16/8/20, palette-snap exact+0.82/1.12, parts grouped by fill, transparent PNG+SVG.
Repo read-only SSH mothership-wsl HEAD 126ae53: ToppingKind 10, CrustShape 4, PizzaTool 5
(rollingPin/sauceBrush ladle/cheeseShaker bowl/topping reuse/cutter), SauceKind 3, CheeseKind 2,
customers bunny/kitty/bear/puppy/panda/fox/piggy/frog, PizzaFind 6, design 1024x834, pizza
430,408 maxR218 rim18 board r246, customer 882,214 window 190 top104 sill304 scale0.46 frame400x440,
oven arch 110-914 center512,430 r402, ovenCenter512,600 scale0.92 squash0.5, dockY740.
Coverage 36/36 queue items, remaining 0: toppings 10, crusts 4 code-shape (exact profile formulas),
tools 5 (+peel/sauceBowl/starCutter/cornCheeseBowl/flourSack extras), oven+counter 2, backdrop 1
(terracotta kit plate + awning composition 2048x1668, window in plate + cutout), customers 8 Bakery
reuse, finds 6 authored code stickers. Plus helpers doughBall/cheesePile/saucePool and code shapes
sparkle/heart/flame/steam/cheeseBubble/flourPuff. Dough/sauce/cheese grids, bake tint/shrink,
fly-in, strings, flames stay code — full part/code-shape spec in manifest.json code_shape_spec.
Generated 5 units, accepted 5/5. Rejected: tools-page extra vertical rolling pin (hand-boxed out).
QA: raw pages + toppings/tools/props-helpers/customers/code-finds/pages sheets cream + terracotta
wash + counter/oven/backdrop placement proofs visually inspected; near-black 0.0 all 22 sliced;
48/48 SVGs render (cairosvg); no object/food/oven faces (oven navy marks inpainted), no text/
gradients/watercolor/gloss observed.
Defects: oven mouth geometric mask bbox166,236-858,758 vs repo arch (scale at wiring, interior code);
counter board ~390,417 vs 430,408; cheese bowls round vs repo 124x80 elliptical (squash);
ladle handle short vs 236pt; topping sprite sizes uniform (design_size_pt governs); finds simpler
than repo stickers; awning squashed in backdrop composition.
Files: pages/ 5 PNG+prompt · toppings/ tools/ props/ code/ customers/ finds/ PNG+SVG ·
backdrop/ plate+composition+window/awning cutouts · sheets/ 15 · manifest.json (exact IDs/seed/
prompt/fills/paint order/bbox/anchor/design size/tint/states/QA/defects) · scripts/ (pages_def,
gen_pizza, slice_trace, build_rest, finalize, boxes.json). Raw also PC ~/glimmie-pizza-dec11/.
