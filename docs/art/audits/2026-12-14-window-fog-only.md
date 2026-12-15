# Window Fog Only Overhaul (Pass 3 Split — WaterPaint Removed)

Base: `14a20f2c4ddfa7ce160594688986addd6921f57d` (`origin/main`, `v1.0.564`).
Split from checkpoint `a8b9cb5` on branch `astra/native-aaa-fog-only`: **Window Fog ONLY** plus required shared fixes (`StorybookPathParser` `Q`/`q` curves and 64-bit `UInt32` hash fix). Coloring, drawing, web, and all other games are untouched.

## 1. WaterPaint Removal
Per Rico's directive (Dec 14 21:24 — *"TRASH WATERCOLOR (redundant with fog, burning quota)"*), `WaterPaint` has been completely removed from the app:
- Removed `App/Sources/Games/WaterPaint/*` (moving shared `RevealPlateLayout.swift` into `App/Sources/Games/WindowFog/RevealPlateLayout.swift`).
- Removed `WaterPaintGame.entry` from `App/Sources/Drawer/GameRegistry.swift` and the `"water-paint"` door icon + vector art from `App/Sources/Drawer/VillageDoorIcons.swift`.
- Removed `Tests/WaterPaint*Tests.swift` (and verified `App/Resources/Games/WaterPaint` and `tools/water_paint` are absent), and updated `Tests/DrawerLayoutTests.swift`, `Tests/HomeVillageLayoutTests.swift`, `Tests/HomeVillageIconTests.swift` (17 live drawer routes), and `Tests/RevealPlateLayoutTests.swift`.

## 2. Window Fog Physics, Rendering & Foley (Zero Cell-Mask Reveal)
- **Simulation (`WindowFogSimulation.swift`)**: Continuous 192×120 breath-condensation & water-film field over the entire pane (`fog` + `waterFilm` + `microGrain` + `breathProfile`, with `overlaysDirty` / `consumeDirty()` gating and `UInt32(truncatingIfNeeded:)` overflow-safe grain hashing). Zero grid-cell `revealed` mask clipping (`WindowFogMask` / `RevealContour` removed from `WindowFogRoom`).
- **Optical Glass & Droplets (`WindowFogRoom.swift`, `WindowFogArt.swift`)**: Full-pane milky breath condensation blurring crisp HD outdoor plates (`App/Resources/Games/WindowFog/wf-{garden,lantern,seaside}.png`) via `CoreImage` Gaussian blur with live outside-scene parallax, seamless 256×256 Retina `microMistTileImage`, icy frosty corners, and warm interior sill glow. Finger wipes clear with parallel fingertip streak ridges + edge water film and spawn refractive `FogDroplet` domes that coalesce and run down under gravity carving clear rivulets; cleared areas re-mist edges-first over ~25–45s; **Breath** button huffs warm condensation blooms back onto the glass; **Save = Photo Snapshot** exports via caregiver `CaregiverPhotoGate` / `PhotoSaver`.
- **Distinct Audio & Haptics (`WindowFogSound.swift`, `WindowFogFeedback.swift`)**: Speed/resistance-scaled glass squeak (`fog_wipe.wav`) with rigid stick-slip haptic ticks (`snap`), `glass_touch.wav`, `glass_dab.wav`, crystalline `bead_drip.wav` plinks, and warm `breath_fog.wav` huff.
- **Shared Parser Fix (`StorybookCharacter.swift`, `StorybookCharacterTests.swift`)**: Added quadratic `Q`/`q` Bezier degree elevation (`c1 = p0 + 2/3(q - p0)`, `c2 = p2 + 2/3(q - p2)`) needed by all 44 `Q` rows in `WindowFogArt` (`WindowFogArt.hasCompleteArtwork` verified for `garden`, `lantern`, `seaside`).

## 3. Host-Rendered Frame-Sequence Proof (Not an iOS Device Screenshot)
- **Sequence sheet & animated clip**: [`fog-sequence.png`](../proof/native-aaa-fog-only/fog-sequence.png) | [`fog-sequence.gif`](../proof/native-aaa-fog-only/fog-sequence.gif) (individual frames `fog-f1..f4.png`)
- **Renderer**: [`render_fog_sequence.py`](../proof/native-aaa-fog-only/render_fog_sequence.py) — host simulation mirror of `WindowFogSimulation.swift` at `1024×768` iPad viewport showing condensation (`t=0.0s`) → finger-wipe streaks + edge beads (`t=0.7s`) → coalesced gravity droplet runnels (`t=2.0s`) → edge-first re-misting + warm breath bloom + photo snapshot (`t=22.0s`).

## 4. Verification & Blockers
- **Tests updated/added**: `Tests/WindowFogMaterialTests.swift`, `Tests/StorybookCharacterTests.swift`, `Tests/DrawerLayoutTests.swift`, `Tests/HomeVillageLayoutTests.swift`, `Tests/HomeVillageIconTests.swift`, `Tests/RevealPlateLayoutTests.swift`.
- **Blocker**: Local `swift:6.0` Docker image is absent (`docker: Error response from daemon: No such image: swift:6.0`); full Swift compilation & XCTest verification runs on GitHub Actions `build-ipa.yml` (`run_tests=true`), and physical iPad/iPhone device playtest remains required before merge.
