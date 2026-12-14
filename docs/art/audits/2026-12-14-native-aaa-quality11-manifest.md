# Quality Pass 11: verification and exact manifest

- Model `gpt-6.3-astra`; branch `astra/native-aaa-quality11`.
- Requested base `bb12223c554a38da56ea1b2f4f0a0f9b3d09fb43`; final app `0c6a517aa9c924431bcb43c04dd498a6ca8d2fd2`; source proof `b760d685736f553dfa999cdd953716cace941464`.
- Thirteen frozen paths plus manifest, fourteen total. Whole Q7–10 union checked by integrator: 57 paths, zero intersection. Drawer/picker and excluded games not modified; no main/release changes.

## Fixes

| Area | What changed and why |
| --- | --- |
| Dress Up Playhouse | Destructive return follows the fingertip near the pictured bin, not a lifted actor entering a large invisible radius. Visible radius 44 design points plus an 8-point forgiveness band; shared highlight/drop gate preserves out-of-target objects. |
| Fairies Tea Table | Require a real cup or plate contact from the finger or lifted item, using the same source centers and reach. Fast misses no longer get applied merely because they ended on the table side; existing valid assisted paths retained. |
| Spa | Whale fountain cue and wish/find now wait for wet contact rather than dock launch or touching a dry whale. No stacked wish-chime with spout. The same native spout cue at .58 with rate limit; droplets capped at 18 for each call and respect existing pool limit. |
| Home / Collection / Purse | Shared balance reads current stored/spendable balance when there is no active room animation. Collection acknowledgment commits the combined wallet snapshot before removing a badge, so a write failure does not temporarily lose the badge or alter ownership/coins. No drawer layout changes. |

## Verification and proof

- Exact final portably rebuilt with cached WSL Linux Swift 6: `python3 -B tools/verify_unpacking2_host.py` **116/116**, zero failures, **79 parsed files**. This inherited suite does not execute the new character regressions; native changed files separately syntax-checked. Independent actual extracted purse fixture **1/1** via `python3 -B tools/verify_quality11_purse_host.py` with external storage/audio stubs. Lane host helpers: Fairy Tea **2/2**, Dress Up bin **1/1** under stand-ins, not native UI tests. Spa water-contact Apple XCTest unrun. Windows Storybook **11/11** (`py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline`); diff whitespace check clean.
- WSL `python3 -B tools/render_quality11_spa_host.py --check`: verifies existing Spa asset and viewport geometry. Rerun without `--check` with ffmpeg/librsvg for the JPEG.
- `docs/art/proof/native-aaa-quality11/spa-whale-contact-host.jpg`, 1784 × 1060, 148,144 bytes, SHA-256 `fe48eeb5c0a98c1231e42a4b954f9dcca365964f04a03bf59c88ee796c5532f4`. Art is production tub/water/whale vectors; illustrative droplets show the new accepted event, not a simulated trajectory. Static source fixture from y270 airborne (no spray) to x700/y468 representative full bath contact, not the Apple test's exact water level. Viewports are true relative landscape point boxes: iPad 1024 × 768 and compact iPhone SE 667 × 375, zero-inset assumption. Other characters, chrome and native compositor effects omitted. **Not an iOS screenshot or live sound.**
- Device gates: full Apple build and tests; run rapid/reversed Playhouse/Tea drags, Spa launch/cancel/dry then wet contact, low-storage Collection retry and balance discovery, actual safe areas and VoiceOver/Switch Control. Measure audible/haptic timing and eye/finger feel, frame cadence, latency and X05 on hardware; no device metrics reported.

## Exact paths

```text
M	App/Sources/Games/DressUp/StoryStage.swift
M	App/Sources/Games/Fairies/FairiesGame.swift
M	App/Sources/Games/Fairies/FairiesSim.swift
A	App/Sources/Games/Fairies/FairyTeaDockContact.swift
M	App/Sources/Games/Spa/SpaSim.swift
M	App/Sources/Shared/Coins.swift
M	Tests/CoinsTests.swift
M	Tests/DressUpTests.swift
A	Tests/FairyTeaDockContactTests.swift
M	Tests/SpaTests.swift
A	docs/art/audits/2026-12-14-native-aaa-quality11-manifest.md
A	docs/art/proof/native-aaa-quality11/spa-whale-contact-host.jpg
A	tools/render_quality11_spa_host.py
A	tools/verify_quality11_purse_host.py
```
