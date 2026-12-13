# Glimmie audit-fix lane: evidence and handoff

- Audit register: `astra/glimmie-full-audit@4695e8e:docs/art/audits/2026-12-13-glimmie-full-audit.md`.
- Work through verified dot_to_pc. `astra/audit-fix-character-shared` was created from remote main `f2412d1c750d34549b373b0d732fba1a7a2e5a09` (PR #107), after confirming `df04c19` is its ancestor. Compared to pre-simplicity `f69f1b6`, the base differs only in `source.json`. No changes to coloring mode, no merge.
- **27 source-resolved** (24 implemented, 3 already resolved by the revert), **13 partial**, **1 blocked**. “Implemented” does not assert native behavior or measured child comprehension. If a remaining change depends on render/device evidence, the needed evidence is listed.
- On the Windows host, no Xcode/SwiftUI runtime, no true current screenshots, no native UI/sensor/Photos authorization, save-fault or child testing. Native XCTests are added, not recorded as passed. Repo storybook pipeline: 10 passed, 1 skipped. Swift tree-sitter and diff checks are structural only, not type checking.
- **Not ready to merge.** Do the critical native test matrix below and close explicitly partial findings as appropriate before treating the audit as fully resolved. Don't substitute an old screenshot for current proof.

## Finding-to-commit map

| ID | Status | Fix / baseline commit | Test, evidence, or remaining work |
|---|---|---|---|
| X01 | Implemented | d53aead, 7992fec | Legacy-compatible JSON changes; missing, readable, recovered and protected load dispositions; one previous-good file and damaged-byte archive; ordered saves and visible recovery signal. Added GameStorageTests for protected and previous-good cases. Not a native disk-full/kill test. |
| X02 | Implemented | d53aead | One durable snapshot contains debit, ownership and unseen marker before publishing success. CoinsTests exercises failing and succeeding injected writers, repeat purchase, and keyed payouts. Hard-kill fixture still required on device. |
| X03 | Implemented | cebaade | Pet target and patient-pat actions; individual Classic items and Unpacking box/items, both assisted routes go through actual placement/treatment rules. TidyTests covers targeted match and rejection; audit these trees on VoiceOver/Switch Control on device. |
| X04 | Partial | f2412d1, c78ef0a | Revert removes QuietChrome and restores visible chrome. Shared outlined shelf and non-color cue, expanded canvas Home. Does not assert exactly one cue or 48pt hit bounds in custom-transformed stages; measure every route on iPhone/iPad. |
| X05 | Blocked | — | No native trace or oldest device. Do not resize textures or set cache limits blindly. Obtain cold entry, decoded memory and energy traces, then budget and retest each heavy room. |
| X06 | Partial | 651bbcb, b1eab85, c78ef0a, 03b5170 | Tactile actions now also signal via shaped cue, face, prop or waiting image in several rooms. Whole-app muted/interrupt/loop matrix still needs device coverage and replacements where sound-only signals remain. |
| H01 | Implemented | f2412d1, 2e0980c | Floating forward-only pages removed by revert; picture grid and repeat-last-played shortcut for in-scope games. Inspect header at narrowest landscape width. |
| H02 | Implemented | 208e89c | Unaffordable extras have separate pictorial play action; existing owned-item jump retained. Verify zero, exact price and owned states. |
| D01 | Resolved by revert | f2412d1 | Edit Photo is only rendered under recentSnap in DressUpView; no blank pre-capture edit action to remove. |
| D02 | Partial | f2412d1, 03b5170 | Post-revert wardrobe categories and room door pictures avoid the nested simplicity pager; last shelf and a timed child findability pass remain. |
| D03 | Implemented | 03b5170 | Tap assist and semantic nail/face targets use actual selected tool paths; keep free strokes and undo. Validate physical fit, tiny nails and drying feedback with VoiceOver/mute. |
| D04 | Implemented | 03b5170 | Whole fitted outfit previews in pet wardrobe, retaining existing wear layers and happy try-on response; species/pose fit sheet remains native work. |
| D05 | Implemented | 2e0980c | Index commits before collecting old PNGs; retain both current/previous index images; favorite protection, no reward on failed image save, retryable feedback. Run full album, kill and disk-error tests on device. |
| D06 | Implemented | f2412d1, 03b5170 | Reverted actual runway is score-free and has Back/Walk Again; added visible clapping/heart after the walk. |
| D07 | Implemented | fa1a084 | PhotosSaver requires a single-use caregiver token; three Dress Up entry points and Salon show explicit export results; creations and in-app rewards don't require export. Added CaregiverPhotoGateTests; add-only authorization states need device. |
| F01 | Implemented | 651bbcb | Tea offers only the currently actionable stage's tools, passive pour/sip indicator and guided visitor action; test rapid taps on native. |
| F02 | Resolved by revert | f2412d1 | Distinct drawn topper, shaft, ribbon and accessory pictures restored; no generic identical star choices in the reverted tray. |
| F03 | Implemented | 651bbcb | Unfinished tea saves guest, wish and tray; restore rests between actions rather than restarting a paid sip. Added FairiesTests round trip; test kill mid-pour on device. |
| S01 | Resolved by revert | f2412d1 | Direct My Doll/client/camera, pinned controls and backupStyledClientIfNeeded restored. Native switching/undo outcomes not observed. |
| S02 | Implemented | b1eab85 | Empty wall's camera returns to chair; larger separate export/delete affordances and protected delete. Narrow phone overlay needs inspection. |
| BTH01 | Implemented | c78ef0a, dbbc720, b1eab85 | Protected reset opens separate Keep and confirm controls; bath snapshot can be brought back in-session. Mirror-only marks are not included in SpaSave; verify intended transience. |
| BTH02 | Partial | b1eab85 | Wish picture now performs real tap assist or fills the bath. The proposed new clean-bath duck gag and audio cadence evaluation need in-scene animation and sound-off device QA. |
| V01 | Implemented | cebaade | Each need can directly run the genuine care tool and result; keeps drag and nearby matched-tool assist. Robot/UI sweep every treatment before merge. |
| V02 | Partial | c78ef0a | Stronger per-patient completion heart on existing retained history; no new persistent illustrated patient-card collection, which needs art and an explicit collection model. |
| K01 | Implemented | ecd2336 | Version-compatible draft saves ingredient checkpoints/flavor/mix, pan fill/bake phase and progress, frosting/decor already in Treat, finished treat at the counter. Bake and pour restore from progress, not wall-clock time; partial effect particles not replayed. BakeryTests format/visual mix restoration; on-device interruption matrix remains. |
| K02 | Partial | ecd2336, b1eab85 | Manual final bell instead of autoserve; restored bowl/oven story. Full one-task composition across all ingredient and decoration racks needs station-specific fitting/child test. |
| K03 | Implemented | b1eab85 | Showcase opens dedicated treat preview; reenact bell shown only when counter can use it. |
| T01 | Partial | cebaade, c78ef0a | Tap-only placement plus shape/dashed guide; individual variant pattern/silhouette redesign and grayscale run remain. |
| T02 | Implemented | dbbc720, 208e89c | Classic and seeded shuffle placements persist; protected resets; Unpacking has restore-previous action and keeps earned room stamp. TidyTests adds restore and undo tests. |
| T03 | Partial | c78ef0a, 208e89c | Completion offers stay and keeps the Unpacking stamp across re-unpacks; no new room-specific animation/gag assets. |
| G01 | Implemented | 208e89c | Picture of both plants and assisted real cross-breed when no priority tool is needed; original one-tap watering retained. Exercise all hybrids on device. |
| G02 | Partial | f2412d1, b1eab85 | Reverted stable scrolling stock removed the page-zero jump; next customer protects an open draft. No new packaging finale; test reordering of accepted stock and jam/bouquet paths. |
| G03 | Partial | 208e89c | Separate slow garden backdrop cadence and normal foreground play; no frame/heat evidence. Run full garden lifecycle/profiling before calling performance fixed. |
| A01 | Partial | b1eab85 | Formerly dead ribbon/decor wish taps perform real action and accessible feedback; density and dark-mode focus/contrast still need native review. |
| A02 | Partial | f2412d1 | Existing explicit ReturnDropBadge protects ordinary misses; scene checkpoint for preserving collected residents and stress tests to reconcile separately; reversible put-away still needs specimen history and native/legacy checks. |
| I01 | Implemented | 05d6661 | Ticket routes to station and gives tap assists for scoop, soft-serve, blender and shaver with free-play tools unchanged. Toppings remain available in native trays; validate order comprehension and mute. |
| I02 | Implemented | d349531, d53aead | Reuses the station draft model from 20824bb and journals serving plus pending payout together, then pays idempotently before celebration; older counters decode. IceCreamTests and CoinsTests cover round-trip and payout idempotency; native first/last bite kill matrix outstanding. |
| P01 | Partial | 05d6661 | Bell first cuts by real quick-slice path then serves; existing tap-to-roll intact. Multiple prep cues/loose toppings and phone edge comfort need native tuning. |
| P02 | Implemented | 05d6661, 7992fec | Compact cold checkpoint for ticket, stage, crust, sauce/cheese/toppings, oven and cuts; pending payout uses receipt. PizzaTests round-trip added; native stage and kill matrix outstanding. |
| M01 | Implemented | b1eab85 | Waiting cue is a static watching picture without an enabled button; other phases use literal active cues and labels. |
| M02 | Implemented | 208e89c | Static spellbook previews and clear rinse-only action scope; transformation/lifecycle performance still needs device metering. |

## Caregiver/device acceptance

1. Use an empty sandbox, a previous-good/corrupt primary, an unreadable slot with no backup, and a device where writes fail. Compare launch and after-relaunch progress, verify no bad bytes are overwritten, and run all loader/purse/receipt tests. Kill at each boundary of an actual treasure purchase and serving Ice Cream/Pizza.
2. On small and notched iPhone plus iPad in both landscapes, use VoiceOver/Switch Control to treat every care target and unpack/sort a room without drag. Check clear focus, actual minimum hit areas and safe-edge navigation. Mistaps should keep the scene and remain calm.
3. Test Photos authorized, denied, restricted and first request; prove a random tap opens only the caregiver gate, never the system prompt; confirm in-app photos never depend on export, and export success/failure only speaks after result.
4. Interrupt mix, pour, rise/bake, frosting, decoration, counter ready and serving. Re-open the same ticket. Repeat all four Ice Cream stations and Pizza preparation stages and attempt old-save migration with devices isolated from real user progress.
5. With muted sound and Reduce Motion, time from first picture to obvious action. Verify essential Back/Home/goal remain visible, non-color alternatives read, protected keeps/undo work and animations don't imply a deadline.
6. Profile X05 and G03/A02/M02 on the oldest supported phone and iPad before reducing any asset. Track startup/first usable tap, memory peaks, 95th-percentile frame time, battery and 15-minute thermal state per original audit plan.
