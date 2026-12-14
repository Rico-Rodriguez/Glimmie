# Native Character polish: independent QA

Model: GPT-6.3 Astra (`gpt-6.3-astra`). Branch: `astra/native-aaa-character`. Base: `0992e3ea3ad53cba300e4bea067626cae84adc99`. Reviewed source: `f3605024f24c7015193c1455ad404652aec7f61b`. Source paths: 15. See [the exact changed-file manifest](2026-12-14-native-aaa-character-manifest.md).

**Source and host only.** No Apple runner is connected. Windows/WSL2 x86_64 had no Swift/Xcode. No Apple build, XCTest execution, native screenshot, VoiceOver/Switch scan, sound/haptic/video timing, physical hard kill or Instruments trace. Host evidence cannot certify the final look or child discoverability.

## Keeper disposition

Audit references: `astra/art-audit:docs/art/audits/2026-12-12-art-direction-audit.md` and `astra/glimmie-audit-2:docs/art/audits/2026-12-13-glimmie-audit-2.md`. Dispositions compare to the current native base, not historical captures.

| Finding | Disposition and evidence boundary |
|---|---|
| D07 | Partial. Preserve approved clean face and authored cosmetics; clean vs saved cheek/eye masking across tones is not re-certified. |
| D08 / D09 | Partial. Hat/contact and contrast need paired tile/equipped samples across full hair envelopes; no exhaustive render review. |
| D10 / D12 | Partial. PetLife uses the same measured bbox baseline as flat pet pose art; bundled 20 pet bbox bottoms span 609.0–631.2 against old 632. At 0.78 scale old contact model displaced the sole upward by 0.624–17.94 stage units. This is art-coordinate displacement, not pixels. Motion, expressions and shell planes need visual proof. |
| D11 | Base coverage for the activity hub is separate from this image/contact pass. Studio surround and phone hit regions remain for visual review. |
| F01 / F02 | Partial. Wings and mirror geometry not generally verified; control opacity work is not evidence of page-and-glow art approval. No painting rewrite claimed. |
| S01 | Partial. SalonHair clamps accepted visual grip offset to ≤5 design units and chooses actual live nodes for assistance rather than a detached nominal point. App clipping and pastel contrast need device samples. |
| S02 | Verify natural vs sparkle/rainbow with picker icons in native Salon; no picker/Drawer edits. |
| W01 / W02 | Partial. Both Spa renderers use common eye radius; bob-aware taps/drop assist preserve contact. Check waterline, towel lip, wrapped hands and face accessory legibility in a current render. |
| Audit 2 #10 / #36 | Base source already serializes saves and restores a guided visitor cursor. Verify ordinary lifecycle and immediate kill before/after a saved tea draft. |
| Audit 2 #35 / #43 / #44 | Base retains same-look runway replay, actual skin choices, separate glitter activation rather than deceptive blanket Clear. Do not infer every arrangement is visually fitted. |
| Audit 2 #37 | Base persists styled portrait and queued credit before advancing visitor; blocked transaction retains visit. No runtime credit test here. |
| Audit 2 #38 | Base guards Spa between wishes; this pass gives filling its own picture cue, not an extra tappable wish during celebration. |
| Audit 2 #39 / #40 / #60–62 | Partial. Revised chapter controls keep state visible without fading; no claim about unrelated shared surfaces or complete visual discoverability in both orientations. |
| Audit 2 #42 | Photo Studio-specific edit/capture context not reworked. Its sticker surfaces are explicitly excluded. |
| Audit 2 #46 | Assisted touch stays specific to a real valid action; no broad auto-play redesign. |
| P0 D01–D06 and X05 | No wholesale wardrobe/hand or runtime performance certification. X05 still device-only. No touching coloring, drawing mode, stickers, Drawer or other rooms. |

The full audit (`astra/glimmie-full-audit:docs/art/audits/2026-12-13-glimmie-full-audit.md`) uses different IDs. Reviewed: D01/D02 edit-context and pictured activities (partial, no Photo Studio rewrite); F01 stage-valid tea affordances (partial), F02 visually distinguish all accessories (device/art review remains); F03 partial tea resume (not crash-certified); S01 free vs visitor station and S02 wall actions (existing separate portrait path, smallest-phone test remains); BTH01 protected reset (unchanged current guard), BTH02 bath reactions/free toy play (new wash-state cue and accessory contact; no mirror drawing work). High Photos access D07 retains the ACCESS gate, unchanged. Audit 2 #01 sticker awards explicitly excluded, #04 shared Home geometry out of local scope, #59 activity discovery source coverage only.

## Host checks

```sh
python -B tools/verify_native_access.py --revision f3605024f24c7015193c1455ad404652aec7f61b --parse
python -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline
git diff --check 0992e3ea3ad53cba300e4bea067626cae84adc99 f3605024f24c7015193c1455ad404652aec7f61b
```

Host structural/access guards exit 0: 185 Swift sources, including 38 XCTest sources, with the existing 38 structural markers on the same seven files as the verifier's reference. Tree-sitter is not a Swift compiler. Independent Storybook pipeline: 11/11. Source-only test cases include pet baseline mapping, Fairy target resolution and occupied swap, Salon clip offset/spacing, and Spa bobs/face hit zones.

Salon cap arithmetic: an 8×8-point sample offset has length 11.31 and lands at 5; this does not prove grip occlusion over styled strands. Spa discs have radius 40.3 and hit radius 48.3; nose-to-eye separation is 71.69, leaving the center nose active. Translation by the room's bob must be inverted before hit testing at 0.78 design scale. No art pixel or touch sensor was sampled.

## Native acceptance handoff

- Compare base and reviewed SHA on a Mac with `xcodegen generate`, `xcrun simctl list devices available`, then `xcodebuild test -project Glimmie.xcodeproj -scheme Glimmie -configuration Debug -destination "id=$UDID" -derivedDataPath testbuild CODE_SIGNING_ALLOWED=NO`. Preserve genuine run artifacts with device/OS, mode and state.
- Phone and iPad: test in both landscape orientations and large accessibility sizes; inspect sat/standing contact, silhouettes, bow/hat/hair clipping, outfit seams, eye and towel contact, ring/rim visual separation, stable opaque controls and posture. Test hover/drop at the radius boundary, occupied Fairy swaps, wrong or early taps, removed clips and undo, guest changes, Spa accessory remove/reset, and return exactly as a nonreader would.
- VoiceOver/Switch and Reduce Motion: traverse every new action, check focus after error/cancel, no surprise audio/haptic on a failed transition, isolate waiting vs next cues, count action/chime/celebration once and compare haptic timing to real contact with motion on/off.
- Preserve the ACCESS/PERF gates: test portrait/full wall, save failures, resumable draft and pending receipt under background/force quit and duplicate activation. No authorization, receipt schema or common cache/write queue is intentionally altered by the lane. Repeat motion/frame, cold entry, resident memory and energy profiling on actual iPad. X05 stays open.
