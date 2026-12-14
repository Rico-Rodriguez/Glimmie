# Native Water Paint Reveal verification

Model: GPT-6.3 Astra (`gpt-6.3-astra`). Branch `astra/native-aaa-water-paint`; base `9bda6cdb4c542c89d38449dc45b238856b69b1d0`; verified source and proof `59a7e128c54617efd751db6c8ad761ec00e5e7af`. See the [exact path manifest](2026-12-14-native-aaa-water-paint-manifest.md).

**Host and source evidence only.** Windows/WSL x86_64 has no Apple Swift/Xcode runner. No Apple build, XCTest execution, device screenshot, native frame rate, finger-to-photon, actual haptic/audio timing, assistive technology or physical interruption verification is claimed.

## Scope and experience

- One standalone Drawer route; existing collection registries unchanged. Seven original pictures: princess, unicorn, fairy, mermaid, forest, bakery, aquarium. These are Water Paint plates, not changes to those other rooms. No edits to coloring/drawing, Puffy, Sticker Book, Unpacking or web.
- Same 400 × 300 native paths draw pale dry and saturated wet states; no palette or direct recolor. Full usable viewport scales both axes. Each touch sample joins the previous point of the same contact with the 96 × 72 radius-three grid. The UI keeps a bounded cell union, not an unbounded stream of points; each completed stroke is one history action. A separate contact does not bridge the previous stroke.
- Picture chooser and 48-point framed Home/picture/undo/redo/assist controls; the named patch action advances the same mask. At 90% both touch and assist share one gentle finish cue per scene per session with no forced exit or coin payout. Check real focus, contact and quiet mode on device.
- One local droplet/sparkle contact visual, a wet contact tap and a native swish throttled at 0.55 s across strokes. Completion follows a durable accepted change. Reduce Motion disables decorative contact visuals; the source does not certify 60 fps, perceived haptics or material timing.
- Each picture retains its mask and up to 24 stroke patches for undo/redo. Mutations publish only after a successful write; invalid/protected saves are not overwritten, and valid unknown scenes survive. Background and disappearance attempt to checkpoint the active union. A hard kill can retain only the last committed stroke. If Home and a failed write coincide, the prior picture remains, but the newest unsaved stroke and the room-specific notice may not survive navigation.

## Proof and proportions

[Dry / partial / fully revealed host sheet](../proof/native-aaa-water-paint/water-paint-viewport-host.jpg), 1787 × 1040, 152566 bytes. The replay was generated at `1564eaa`; final cue changes do not alter its layers. It uses the original Unicorn command rows, native channel mapping and 806/6912 cells from three independent sample contacts. Fully revealed is a fixture, not a captured action. Viewports show true relative landscape point proportions for zero-inset iPad 1024 × 768 and iPhone SE 667 × 375. Native chrome, physical contact and timing omitted.

| Usable viewport fixture | Picture card frame | Maximum interior seven-cell dab extent |
|---|---:|---:|
| 1024 × 768 pt | 210 × 160 pt | 74.67 × 74.67 pt |
| 667 × 375 pt | 155.75 × 143 pt | 48.64 × 36.46 pt |
| 724 × 354 pt, inset math only | 170 × 132.5 pt | 52.79 × 34.42 pt |

These are source calculations, not measured hit boxes. Phone artwork and brush footprint stretch with the viewport axes without cropping. A fixed grid leaves visible stair-step edges in the replay. Dry Unicorn coat vs dry sky is about 1.04:1 and mane vs dry sky 1.14:1; these are art swatches, not UI-control contrast scores. Forms remain recognizable in the replay, but device readability in glare and nonreader discoverability stay open. Check actual safe areas and button reach in both landscape orientations.

## Host tests and Apple gate

```sh
python3 -B tools/render_water_paint_host.py --check
python3 -B tools/render_water_paint_host.py
python -B tools/verify_native_access.py --revision 59a7e128c54617efd751db6c8ad761ec00e5e7af --parse
python -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline
git diff --check 9bda6cdb4c542c89d38449dc45b238856b69b1d0 59a7e128c54617efd751db6c8ad761ec00e5e7af
```

Seven dry/wet geometry pairs and the independent three-stroke mask replay passed; FFmpeg/librsvg produced a visually inspected JPEG. Storybook suite 11/11 and whitespace clean. Structural grammar guards do not constitute native compilation. Eight new XCTest methods cover contact-mark locality, feedback gating/throttle, registry and plate coverage, bounded stroke union, no bridge across separate strokes, strict persisted-cell decode, recovery and retention. XCTest not run on this host. Use real devices for fast/long/edge strokes, sound and touch timing, helper completion with VoiceOver/Switch Control, kill before/after stroke finish, negative storage tests, and actual frame-time traces.
