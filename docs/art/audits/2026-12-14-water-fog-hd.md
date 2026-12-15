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

Verified (prior pass 2): **Water Paint 14/14** (7 store, 2 cue, 5 contour), **Window Fog 7/7** (5 store, 2 cue).

---

## Pass 3 — Distinct Real-World Material Simulations (Zero Pixel-Clearing)

Following Rico's v1.0.551 playtest feedback (*"watercolor feels the same as fog, both just clearing pixels"*), the shared grid-cell `revealed` mask-clip mechanic has been **completely removed from both `WaterPaintRoom` and `WindowFogRoom`**.

| Room | Real-World Material Engine | Visual, Sound & Haptic Differentiation |
|---|---|---|
| **Water Paint** (`WatercolorEngine.swift`, `WatercolorSound.swift`, `WaterPaintRoom.swift`) | Continuous 192×120 physical watercolor fluid/pigment field on cold-press paper (`wp-<id>-dry.png`) composited in `.multiply` blend mode. Loaded brush dips into 6 ceramic CMY paint pans or a Water Cup and depletes naturally until re-dipped. Slow/held strokes pool deeper water + glossy wet meniscus sheen & paper buckling; fast strokes leave pale dry-brush streaks. Wet washes bleed/diffuse organically for 1–3s after brush lift, mix subtractively (`Blue + Yellow = Green`), settle darker granulated backrun rims, and dry over ~12–28s into lighter permanent matte washes (glazeable on top, saved via `WatercolorGalleryStore` with atomic recovery & `.protected` guards). | Soft wet bristle swish scaled by speed/load (`water_stroke`), gentle cup/pan dip splash (`brush_dip`), soft dab (`water_dab`), soft/light haptics only. Zero squeaks. Controls isolated in left rail + bottom paint tin tray. |
| **Window Fog** (`WindowFogSimulation.swift`, `WindowFogSound.swift`, `WindowFogRoom.swift`) | Continuous 192×120 breath-condensation & water-film simulation over crisp HD outdoor plates (`wf-<id>.png`) and pre-blurred `CoreImage` fogged glass plates with subtle live parallax, frosty icy corners, and warm interior sill glow. Starts fully breath-fogged (zero sparse island). Finger wipes clear with parallel fingertip streak ridges + wet edge film and spawn physical `FogDroplet` beads that coalesce and run downward under gravity carving clear rivulets. Cleared areas naturally re-mist edges-first over ~25–45s; press-and-hold **Breath** huffs warm condensation blooms back onto the glass. Impermanence is embraced: **Save = Photo Snapshot** with caregiver Photos export. | Speed/resistance-scaled glass squeak (`fog_wipe`) + crisp rigid stick-slip haptic ticks (`snap`), crystalline droplet plinks (`bead_drip`), warm breath huff (`breath_fog`). Zero brush sounds. Controls isolated in top 59pt bar. |

### Pass 3.1 Stability, Parser & Anti-Black-Pooling Updates (`origin/main` `14a20f2c` merged)
- **Merged `origin/main` `14a20f2c` (v1.0.564)** cleanly with zero conflicts, leaving coloring, drawing, and all unrelated games untouched.
- **`StorybookPathParser` `Q`/`q` support**: Added quadratic Bezier degree elevation (`c1 = p0 + 2/3(q - p0)`, `c2 = p2 + 2/3(q - p2)`) in `App/Sources/Shared/StorybookCharacter.swift`, fixing all `Q` rows in `WaterPaintArt` (`castle-garden` 33, `reef-parade` 19) and `WindowFogArt` (44 rows) so `hasCompleteArtwork` passes across all 10 WaterPaint and 3 WindowFog scenes (`Tests/StorybookCharacterTests.swift`, `Tests/WaterPaintRoomTests.swift`).
- **64-bit integer overflow fix**: Replaced signed `Int32(...)` bit-pattern casts with `UInt32(truncatingIfNeeded:)` in `WatercolorSimulation` and `WindowFogSimulation`.
- **Anti-black-pooling cap & Retina polish**: Added saturation headroom in `depositDab`, soft-knee `opticalRGB` transmittance (`maxDensity = 1.65`, `tanhf` compression above `1.75`, luminous floor `0.14`), seamless 256×256 `coldPressGrainImage` tiling in `WaterPaintRoom`, plus `microMistTileImage` and glass-refractive droplet rendering in `WindowFogRoom`.

### Frame-Sequence Material Proof (1024×768 iPad Viewport)
- **Watercolor sequence sheet & clip** (`t=0.4s`, `t=2.6s`, **`t=10.0s` no black pooling**, `t=28.0s` dried matte + backruns): [`pass3-watercolor-sequence.png`](../proof/native-aaa-overhaul-water-fog-hd/pass3-watercolor-sequence.png) | [`pass3-watercolor-sequence.gif`](../proof/native-aaa-overhaul-water-fog-hd/pass3-watercolor-sequence.gif) (frames `pass3-watercolor-f1..f4.png`)
- **Window Fog sequence sheet & clip** (full breath condensation, streaky finger wipe + film trails, coalescing gravity droplets carving rivulets, edge-first re-misting + breath puff): [`pass3-fog-sequence.png`](../proof/native-aaa-overhaul-water-fog-hd/pass3-fog-sequence.png) | [`pass3-fog-sequence.gif`](../proof/native-aaa-overhaul-water-fog-hd/pass3-fog-sequence.gif) (frames `pass3-fog-f1..f4.png`)
- **Renderer**: [`render_material_sequences.py`](../proof/native-aaa-overhaul-water-fog-hd/render_material_sequences.py) (mirrors the exact Swift simulation math on production HD plates; host reconstructions, not iOS screenshots).
- **Tests**: `Tests/WatercolorMaterialTests.swift` (includes `testSustainedPoolingAndMultiColorOverlapNeverPoolBlack`), `Tests/WindowFogMaterialTests.swift`, `Tests/StorybookCharacterTests.swift`, `Tests/WaterPaintRoomTests.swift` (legacy store/contour/art/feedback tests preserved intact).
- **Local verification blocker**: Local Docker daemon has no cached `swift:6.0` image (`docker: Error response from daemon: No such image: swift:6.0`); full Xcode compilation & XCTest execution run via GitHub Actions `build-ipa.yml` (`run_tests=true`), and physical device playtest remains required before merge.

