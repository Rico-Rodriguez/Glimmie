# Native Window Fog verification

Model: GPT-6.3 Astra (`gpt-6.3-astra`). Branch `astra/native-aaa-window-fog`; base `0e19a237478257751d2c1b1b5f86e2b679e34662`; immutable source/proof `099ee441969a97b762a7227e164230b0b173a0d6`. See the [exact changed-file manifest](2026-12-14-native-aaa-window-fog-manifest.md).

**Host and source evidence, not iOS acceptance.** No Apple build, UIKit/SwiftUI XCTest, native screenshots, actual frame time, touch latency, sound/haptic timing, VoiceOver/Switch Control, or physical hard-kill behavior was verified here. No remote workflow was dispatched.

## Source review

- One new pictorial Drawer route and three standalone authored 400 × 300 outdoor plates (garden bunny, lantern cat, seaside duck). The pane fills usable width/height below a pinned 59-point rail; each chrome button has a separate 47-point design frame. No timer, win/score, reward pressure or existing-room behavior was added. No changes to Puffy, Water Paint, drawing, coloring, Unpacking or web.
- A wipe joins successive in-pane samples with integer radius-three dabs on the 96 × 72 grid. Start/finish are canonicalized for equal forward/backward segment masks. Both a separate gesture and an off-pane excursion break interpolation without throwing away previously sampled cells. Direct path updates use the current contact and a bounded set of 6,912 cells, not an unbounded contact log. The deliberately discrete edge remains stair-stepped; a sound/appearance change on real hardware is not inferred from this replay.
- The fog coat and its 44 deterministic foreground beads are clipped out of the real cleared area. A short local moving bead and native wet tap, throttled wipe and release drop respond to qualifying changes. Re-mist is a removable white sheen over the wiped area only: 0 through twelve seconds, smooth rise to 15% by forty seconds, low-frequency updates, static after the timer is retired. It is never written to the board, clears on new touch, and is bypassed in Reduce Motion. It cannot shrink the saved reveal.
- The successful writer commits a new mask before publication; invalid/protected boards do not overwrite earlier creations. Explicit Refog parks the old pane; Restore swaps active and parked art. A third destructive reset is not offered while a prior pane is parked. The store also tests last-change undo; the visible product controls expose whole-pane reversible refog/restore and deliberate assistive wipe patches. Lifecycle callbacks try to finish a live wipe without inventing extra samples. Abrupt process death before durable completion can lose the live stroke; simultaneous Home plus a failed write can dismiss the in-room notice. Neither case removes the previously committed pane by design.

## Labeled viewport proof

[Before, wipe and cosmetic re-mist](../proof/native-aaa-window-fog/window-fog-host-viewport.jpg), 1787 × 1052, 148799 bytes. Refreshed in `75e54f1`. Replays native garden command rows, exact pane proportions, registered base fog gradient and bead centers, and a 938-cell mask from three independent input fixtures. The final source callback guard does not change the in-pane samples. The later frame uses the same mask with about 12% white cosmetic sheen at 32 seconds; timing is an input to the host fixture, not a device observation. Native control icons, physical safe insets and live effects are not captured.

| Zero-inset landscape fixture | Glass area below 59 pt rail | Seven-cell interior dab extent |
|---|---:|---:|
| iPad 1024 × 768 pt | 1024 × 709 pt | 74.7 × 68.9 pt |
| iPhone SE 667 × 375 pt | 667 × 316 pt | 48.6 × 30.7 pt |
| 724 × 354 pt inset model only | 724 × 295 pt | 52.8 × 28.7 pt |

The first two viewports are shown at true relative dimensions. Aspects differ; the art is scaled with the pane and the brush becomes oval on a wide phone. These are source calculations, not device hit regions. The 44 fixed droplets are art-plane beads; actual visibility in glare and ease of gripping the window at phone scale still need play testing.

## Tests and actual-device gates

```sh
python3 -B tools/window_fog/render_host.py --check
python3 -B tools/window_fog/render_host.py
python3 -B tools/window_fog/verify.py
python -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline
git diff --check 0e19a237478257751d2c1b1b5f86e2b679e34662 099ee441969a97b762a7227e164230b0b173a0d6
```

- Source replay verified 86 original command rows in all three plates, 938/6912 cells in the fixture and identical reverse coverage for each of its three contacts. FFmpeg/librsvg host JPEG visually inspected. Storybook 11/11; whitespace clean.
- Portable Swift 6 in WSL can parse the native Swift and run the real pure-model/feedback XCTest boundary, via the cached Docker image, checkout mounted read-only and network disabled. **6/6** covered mask connectivity, newer-cell undo, failed-write preservation, reversible refog/restore with reopen, two-copy recovery protection, and token/throttle behavior. Four additional native-only cases (art parser, two cosmetic geometry cases and Drawer route) are present but not executed here.
- On a genuine iPad and small iPhone, test physical drag including corners/outside-pane re-entry, slower and faster corner shapes, keeping last reveal on actual background/kill, refog/restore and failed writes, icon reach and VoiceOver/Switch traversal, glare, Reduce Motion, and coincident SFX/physical haptics. Use frame-time/touch measurements rather than cadence constants.
