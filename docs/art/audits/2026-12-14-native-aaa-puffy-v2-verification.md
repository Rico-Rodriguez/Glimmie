# Native Puffy Stickers v2 verification

Model: GPT-6.3 Astra (`gpt-6.3-astra`). Branch: `astra/native-aaa-puffy-v2`. Merged-content starting point `27f0d62313863cc514cb4a7d389e68f2071a4df8`, preserved Work checkpoint `6ac3a277193da8e9aa160a8fb7902c0634c6e7fb`, immutable source/proof `f896900c5fbe1dbf9831203ad444c6776e233506`. See the [exact changed-file manifest](2026-12-14-native-aaa-puffy-v2-manifest.md).

**Evidence is host and source only.** No Apple toolchain/device runner here. No iOS build, UIKit/SwiftUI or VoiceOver/Switch Control test, native screenshot, hard-kill behavior, measured frame rate or finger/audio/haptic timing is claimed. No remote workflow was triggered.

## Content and scope

- **12 board backgrounds, 144 sticker PNGs, 156 files.** Python/Pillow decoded every shipped PNG and compared catalogue paths with the directory, per-board ID sets and byte hashes: 156 distinct assets, 8,514,177 encoded bytes. Plates are 1800 × 1350 and opaque; stickers are 384 × 384, with 0–255 alpha range. Original transparent square padding is preserved. Saved older sticker subjects without a matching PNG remain accessible as supplemental vectors; do not conflate 144 PNGs with the total app inventory.
- Native drawing consumes versioned catalogue paths, uses centered aspect-fill for scene plates, aspect-fit for cutouts, and isolates source alpha for the matching empty stock silhouette. Keep the calibrated normalized anchors rather than silently shifting saved placements to suit an aspect ratio. A missing catalog shows a safe fallback notice instead of indexing empty stock.
- Native-only v2 branch. No edited coloring/drawing, web, old Puffy branch, Unpacking or Water Paint mechanics. Only Puffy v2 source/tests, portable verifier, and proof/report outputs are in this pass; the merged PNG asset tree already existed at the starting revision.

## Contact, persistence and remaining risks

- Model separates seated/held/transient contact from placement. Drag preserves finger offset; the coalesced final point is used to resolve the destination, a permitted near-contact can assist, and drops outside the page/sheet cancel instead of inventing a placement. Two-finger handoff rebases translation. Hold-side math samples a cylindrical curl in 22 strips. Fade-free fixed controls are independent of the transient art. A very quick end-only release can seat without a visible curl; it does not play a release cue for an unrendered lift.
- Only a successful board write publishes a new seated location or restock. Returning a placed item reinstates the original sheet slot. Write failure/corrupt load must leave the previous picture safe. Migration keeps placement identity/z order and maps only matching art; unmatched legacy artwork has its own supplemental bank rather than being replaced by an unrelated PNG. Check actual interruptions and restore on hardware; host runs do not reproduce device lifecycle or simultaneous UIKit callbacks.
- Audio uses local prepared clips and guarded contact transitions; touch/adhesive/press timing and haptic feel on iPhone/iPad are unmeasured. Decoded board, sticker and 512-pixel atlas preview variants have cache limits, not demonstrated residence or frame-time budgets. Full-size live board art remains available. Verify pinch, hold/rip, click, right/left hand, modal cancellation, return and accessibility equivalents on device. A source-driven 22-strip curl is not a measured 60 fps guarantee.

## Source replay and viewport math

[Princess Castle source replay](../proof/native-aaa-puffy-v2/puffy-v2-host-viewport.jpg), 1789 × 1041, 356834 bytes. It shows the same production art with four first-bank pieces, a fixed .57 right-edge hold (22-strip projection), and six settled catalogue placements. The source renderer replays PNGs and original alpha; lighting is host-approximated and native chrome/timing are omitted. These are labeled fixtures, not native screenshots or measurements.

| Zero-inset landscape fixture | Scenery width × height (pt) | Dock width / touch square (pt) | Centered 4:3 source crop |
|---|---:|---:|---|
| iPad 1024 × 768 | 856 × 768 | 168 / 164 | 16.4% total across width |
| iPhone SE 667 × 375 | 578.5 × 375 | 88.5 / 77 | 13.6% total across height |

Printed panels use exact relative point sizes; the half-point scenery edge is rasterized to a whole pixel. On a representative 724 × 354 usable box, independent source math yields about 83.54 pt dock and 72.5 pt target; this is not a measured safe area. Recheck both physical landscape orientations or unusual split windows and verify controls/touch targets stay out of cutouts. Picker and stock tail accessibility are a source/test gate, not proof of actual VoiceOver/Switch ordering.

```sh
python3 -B docs/art/proof/native-aaa-puffy-v2/render_host.py --check
python3 -B docs/art/proof/native-aaa-puffy-v2/render_host.py
python3 -B tools/puffy_stickers/verify.py --docker
```

Render uses Pillow and Arial/DejaVu. Portable verifier uses the previously cached Swift 6.0 Docker image in WSL, source mounted read-only, networking disabled. It parses the native files, then runs the platform-independent test surface with UI/publication/audio seams stubbed. UIKit-only image/routing tests and all iOS application compilation/runtime remain separate Apple gates.

## Results

- Independent Pillow content guard and replay: 12 boards, 144 stickers, 156 valid distinct PNGs. JPEG visually inspected. Git whitespace clean over the exact source/proof range.
- Portable Swift 6 XCTest: 33/33 after the migration regression check corrected the old Mermaid whale slot to its actual authored ID. This covers model contact and transforms, save/restore, migration, stock/paging, cue order and WAV bounds; it is not the iOS test target. UIKit-only raster projection/mask and the actual Drawer route test are native-source checks and not counted as executed on this host.
- On an Apple runner run the native suite and sample the three states on physical hardware. Verify frame times under fast multi-touch, rapid page/slot changes and rotation; haptic, audible onset and cancellation; Reduce Motion and quiet effects; fixed chrome and accessible traversal; interruption while peeling and both sides of a committed write. Compare on-disk migrated stickers and pre/post creation contents before calling it device-complete.
