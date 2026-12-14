# Bubble Garden: source, host proof and remaining device checks

- Model selected: `gpt-6.3-astra`.
- Branch: `astra/native-aaa-bubble-garden`.
- Starting `origin/main` (read-only): `b6254ba33a89a51e05e509110d8114a55b60c934`.
- Source/proof freeze: `5dadb9c95d27b985c134483d2dab5d940fa13477`. The final documentation checkpoint adds this file and the adjacent manifest only.

| Area | Verified at source or on host | Limit |
| --- | --- | --- |
| Entry and choices | Separate native Drawer entry. Three pictorial gardens: Meadow, Pond and Twilight. Garden fills the usable area below a pinned 59-point control rail. The Blow button is emphasized on an empty stage. Rail actions are pictorial; no hidden/fading menu or required reading for the play loop. | The proof deliberately omits production rail buttons. Real safe areas, glyph recognition and toddler discoverability are not verified. |
| Contact | Native zero-minimum-distance drag samples in stage coordinates. A 14-point movement distinguishes an intentional drag from a pop; it does not move the bubble until classified. After classification it follows the latest sample with the original grip offset, without position easing. Returning to the origin remains a drag. Stage bounds clamp the full bubble. Scene, bounds and lifecycle changes clear an active contact. | Host tests exercise the motion seam, not SwiftUI gesture recognition, raw sample cadence, multi-touch/cancellation ordering or finger-to-photon latency. |
| Pop and reveal | Blow adds a bubble, pop plants/reveals one of six original illustrations and briefly shows seven sparkles. Pre-save and display-time footprint clamps keep edge reveals within the current play area. Capped stage has a tap cue; a full patch accepts harmless pops without overwriting old creations. | Room caps at seven loose bubbles and 32 saved reveals per current patch; overlapping bubbles/creations are possible. There is no score, time limit, currency payout, audio/microphone input, or pressure to finish. |
| Motion and cues | Gloss motion settles after the brief initial pose and the timeline pauses; manual movement uses contact state independently. Reduce Motion bypasses decorative wobble/burst. Two rate-limited, deduplicated existing audio cues, and one soft native haptic on accepted pop; no playback from an animation frame. | Animation cadence is requested at 30 Hz for decoration, not measured gameplay FPS. Actual haptic strength, speaker playback, mute and sync were not tested on hardware. |
| Protected creations | A single per-room typed snapshot with per-scene plots, independent saved positions, one-step Undo, reversible park/swap, and no eviction at capacity. Invalid primary recovers the previous copy; two invalid copies protect storage. A failed save keeps the prior visible/durable board, does not retire the bubble as a successful reveal, and can report a caregiver-facing notice. | Unpopped moving bubbles, cosmetic animation and in-flight touches are transient. Prior valid backup can be one committed edit old on corrupt primary. Actual iOS hard-kill/filesystem behavior and the full no-room-left UX are not verified. |
| Semantic access | Labeled native rail/picker buttons and pop/move semantic actions on bubble elements, with the decor excluded from accessibility. Rail actions are 47 points; bubble hit size is diameter + 6, at least 56 points by formula; five rail controls fit inside 287 points. | No VoiceOver/Switch Control run. Saved garden art is decorative to accessibility; the custom bubble actions still need reachability and focus-order testing. |

## Evidence and rerun

- Actual WSL Linux Swift 6 in the existing cached Docker image: `python3 -B tools/bubble_garden/verify.py` parsed the native Swift inputs and ran **8/8 portable tests**, 0 failures, 0.118 s of test execution on the freeze. Coverage: typed/corrupt save recovery, capacity/undo/refill/restore and save failure (4), actual motion path/grip/finite bounds/reduced pose logic (2), play cue deduplication and rate-limit policy with an injected bridge (2). No Apple code was executed.
- Two Apple-only cases are present and parsed but **not executed**: canonical artwork Swift decoding, and native registry/layout/hit/footprint source checks. No Xcode/iOS build, no Apple device/simulator screenshot, no performance result.
- Windows: `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline` **11/11**; `git diff --check b6254ba..5dadb9c` clean.
- WSL: `python3 -B tools/bubble_garden/render_host.py --check` checked **3 scenes, 6 reveals, 139 authored vector rows**, rail, first spawn anchors, staged sparkle size/spacing and viewport proportions. Without `--check` it builds the JPG using `ffmpeg` with `librsvg`.

## Visual proof

`docs/art/proof/native-aaa-bubble-garden/bubble-garden-viewport-host.jpg`, 1787 × 1044, 184,850 bytes. Equal-scale zero-inset landscape point boxes: 1024 × 768 iPad and 667 × 375 iPhone SE, with 59-point rail reserved and 1024 × 709 / 667 × 316 play areas. Garden art is the original source paths with the native center aspect-fill crop; the same phone position is dragged and then reveals Daisy with a quarter-progress sparkle. Chrome icons/native system insets are omitted; static gloss and sparkle are sampled fixture poses, not proof of SwiftUI rendering or device capture. In this crop the phone cuts off top/bottom scenery but keeps the selected interaction positions clear.

## Apple device checks still needed

1. Open the Drawer and each of the three gardens on iPad and compact iPhone. Verify rail, safe area, reach, grouped picker choices, full-stage cue and no clipping after viewport change.
2. Using a finger, pick up from an off-center contact, drag quickly to each boundary, circle back and release; verify grip and no false pop. Interrupt with a second finger, background or rotate. Trace crowded stage plus 32 planted objects in Instruments and measure finger-to-photon timing before making frame claims.
3. Turn on Reduce Motion, mute, VoiceOver and Switch Control in separate runs. Pop/move, enter/exit/return, undo and swap without path gestures; check focus and audible/haptic sync on physical hardware.
4. Relaunch after a durable pop/refill/restore, including force-quit around save, and verify garden identity and positions, I/O error notice and no eviction. A force-quit before commitment should not be reported as retaining the new edit.
