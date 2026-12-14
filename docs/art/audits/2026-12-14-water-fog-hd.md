# Water Paint and Window Fog HD

Base: `50ac45b146e135d95b24ade1917f8cfcdfe657c0` (verified remote main). Scope: the two native rooms only. No coloring, synthetic native screenshots, or changes to older saves.

| Room | Production change | Save/interaction contract |
|---|---|---|
| Water Paint Reveal | Two dense, original geometric scenes: Castle Garden and Reef Parade. Flat dry and rich wet passes share the same geometry. New reveal choices appear first in a 4×3 picker. | Existing scene IDs and art unchanged. Each added scene stores its own mask and Undo. One physical release commits one stroke. |
| Window Fog | New layered lantern cottage and lighthouse/shore illustrations; more depth and details in the garden. Shapes resolve at view scale rather than upscaling raster pages. | Existing scene IDs and masks unchanged. Fog geometry changes only the display; cancellation, relaunch, and restore remain governed by the existing store. |
| Both | Half-cell isocontour joins collapse regular stairs into diagonal segments. Collinear points are removed and remaining transitions use bounded tangent quadratic curves. The renderer caches the contour. | Display-only boundary fringe, at most half a cell in the axes at an orthogonal turn. No unmarked cell center becomes exposed, outer perimeter is unchanged, and no contour or extra reveal bits are saved. |

Evidence: [source-rendered phone/iPad projections](../proof/native-aaa-overhaul-water-fog-hd/water-fog-hd-host.jpg) and [lossless nominal and 3× edge detail](../proof/native-aaa-overhaul-water-fog-hd/water-fog-hd-edge-detail.png). The [renderer](../proof/native-aaa-overhaul-water-fog-hd/render_water_fog_hd_host.py) replays production art with the actual Swift contour. These are host reconstructions, not iOS screenshots. Irregular brush marks still reflect the underlying footprint; this is not a promise that every possible edge is pixel-free.

Reproduce on WSL/Linux with the cached Swift 6 Docker image:

```sh
python3 -B tools/water_paint/verify.py
python3 -B tools/window_fog/verify.py
```

Verified: **Water Paint 14/14** (7 store, 2 cue, 5 contour), **Window Fog 7/7** (5 store, 2 cue). The runners parse all scoped game/test sources. Native SwiftUI rasterization, physical touch, screen reader hit testing, audio/haptics, interrupted iOS suspend timing, and X05 frame/memory measurements still require Apple hardware.
