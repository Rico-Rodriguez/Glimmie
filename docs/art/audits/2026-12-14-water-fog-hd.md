# Water Paint and Window Fog HD

Base: `50ac45b146e135d95b24ade1917f8cfcdfe657c0` (verified remote main). Scope: the two native rooms only. No coloring, synthetic native screenshots, or changes to older saves.

| Room | Production change | Save/interaction contract |
|---|---|---|
| Water Paint Reveal | Two dense, original geometric scenes: Castle Garden and Reef Parade. Flat dry and rich wet passes share the same geometry. New reveal choices appear first in a 4×3 picker. | Existing scene IDs and art unchanged. Each added scene stores its own mask and Undo. One physical release commits one stroke. |
| Window Fog | New layered lantern cottage and lighthouse/shore illustrations; more depth and details in the garden. Shapes resolve at view scale rather than upscaling raster pages. | Existing scene IDs and masks unchanged. Fog geometry changes only the display; cancellation, relaunch, and restore remain governed by the existing store. |
| Both | Native quadratic perimeter softens convex reveal corners within their own saved cells, preserving concave and outer edges. Renderer caches/display-reuses the path rather than creating a second mask history. | No reveal beyond touched cells, and the contour is never persisted. No microphone or hardware dependency. |

Evidence: [source-rendered phone/iPad projections](../proof/native-aaa-overhaul-water-fog-hd/water-fog-hd-host.jpg) and [lossless 3× edge detail](../proof/native-aaa-overhaul-water-fog-hd/water-fog-hd-edge-detail.png). The [renderer](../proof/native-aaa-overhaul-water-fog-hd/render_water_fog_hd_host.py) reads the production art and calls the Swift mask and contour arithmetic. These are host reconstructions, not iOS screenshots. The illustration vectors are crisp; the reveal remains sampled from saved cells. Convex trim removes sharp outer corners, not all staircase texture. The 3× magnification still shows concave and orthogonal steps.

Reproduce on WSL/Linux with the cached Swift 6 Docker image:

```sh
python3 -B tools/water_paint/verify.py
python3 -B tools/window_fog/verify.py
```

Verified: **Water Paint 12/12** (7 store, 2 cue, 3 contour), **Window Fog 7/7** (5 store, 2 cue). The runners parse all scoped game/test sources. Native SwiftUI rasterization, physical touch, screen reader hit testing, audio/haptics, interrupted iOS suspend timing, and X05 frame/memory measurements still require Apple hardware.
