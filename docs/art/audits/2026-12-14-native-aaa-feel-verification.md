# Native feel: evidence and acceptance gates · 2026-12-14

Scope: native iOS, against `aa974dd1e68b18df835c2ff5fbc696ae8f7e73eb` (1.0.460). One integration worktree, `astra/native-aaa-feel`. No web, excluded chapter, publishing, remote build or main-branch changes. **Source review and host checks only. No iOS build, frame-rate, latency or tactile sign-off.**

## Evidence we have

- Windows, Python 3.10: `py -3.10 -B -X utf8 -W ignore::ResourceWarning -m unittest -v tools.storybook.test_storybook_pipeline` ran 11 tests in 2.806 s, all passed with no skips. This tests art pipeline behavior, not the app.
- Independent input check for `fb5275f` + `d26add1` (malformed token and non-finite guards): scanned 13 in-scope Storybook JSON manifests for SVG path strings beginning with M/m plus a coordinate. 7,273 d, 27 wingMask, 14 clip; 6,396 unique, longest 63,270 bytes. No non-ASCII input, unsupported command, non-finite numeric token or incomplete M/L/H/V/C/Z argument group found. This does **not** execute the Swift scanner. NSCache's estimated path cost is neither actual resident memory nor proof of faster drawing.
- Tree-sitter Swift (`tree-sitter-language-pack` 0.13.0): enumerate tracked Swift in App/Sources and Tests, omit the excluded chapter, use immutable revision blobs via `git cat-file --batch`, compare error/missing token kind and offending bytes per changed file. At `b74f78f`, 183 Swift files including 37 test files; 49 changed; **zero increase in diagnostic nodes** vs baseline. Both have 38 pre-existing nodes across DressUpArt, DressUpMotion, FairiesArt, GardenScene, PetVetFX, Coins and StickerBook. One pre-existing class-wide Coins span includes edited methods; both copies parse without errors after omitting only the DEBUG conditional-directive lines in memory. `git diff --check aa974dd b74f78f` was clean. Not a clean compiler parse or a type check. New XCTest methods are unexecuted here.
- Python wave reader: 225 native WAVs checked (17 shared, 208 across 11 room resource folders). Every file had a positive frame count and at least one readable sample frame. This does not test the sound mix, onset, duplicate suppression, actual playback or haptic timing.
- Windows host lacks Swift and Xcode; the available cloud host is Linux. There is no connected Apple device or Apple runner. No production account or native save was used.

## Audit map

Original register: `astra/glimmie-full-audit@4695e8e:docs/art/audits/2026-12-13-glimmie-full-audit.md` (25 medium, 10 low). Second register: `astra/glimmie-audit-2@7fb269a:docs/art/audits/2026-12-13-glimmie-audit-2.md` (34 medium, 8 low). IDs below are from those registers, not new severity ratings. **Keep** means preserve the existing behavior, not new credit; **source** means a code change; **partial/open** means outstanding scope. Every visual/timing result still needs device acceptance.

### Original register · 35 medium/low issues

Use the [41-finding checklist](2026-12-13-audit-fix-checklist.md), [scene reconciliation](2026-12-13-scenes-stations-failover.md) and [critical/high keepers](2026-12-13-audit2-keepers.md) for the original fixes. Carry forward X01–03, D07, K01 and I02 as regression gates: no bad-save overwrite, no duplicate or missing money, assisted direct actions, gated export, durable drafts and awards.

| Original IDs | Carry forward / targeted check |
|---|---|
| X04, H01, H02 | Keep opaque exits, direct room landmarks and four-edge hit checks. Test recent shortcut, low funds and owned-item jump with repeated taps. |
| X05, G03, A02, M02 | **Open performance gate.** Trace first input and peak memory, crowd depth and collisions, hidden-room work and spell effects. Preserve tank identity, bottle state and undo. |
| X06 | Check shared success coalescing, room-specific loops, mute, interruption and exit. Common sound preparation alone does not guarantee a prompt audible response. |
| D01, D02, D03, D04 | Keep contextual photo editing, shelf recall and actual outfit previews. Run face and nail paths to the final lift; feed or groom with one continuous touch. |
| D05, D06 | Protect both album indexes and pictures during a failed capture. Run replay and compare the outfit, feedback and earned sticker before and after. |
| F01, F02, F03 | Keep graphical wand parts and tea steps; interrupt a pour and resume. Verify wing strokes, guest sequence and no duplicate serve. |
| S01, S02 | Keep access to free styling and wishes. Check comb/scissor contact, clip miss, flip, automatic portrait, payout and saved-wall camera return. |
| BTH01, BTH02 | Keep bath before reset and recover it. Check faucet, mask, toy, foam, wrap, mirror and passive next-wish interval with motion reduced. |
| V01, V02 | Keep first patient card, real care assists and repeated appointments. Exercise tool drag, optional comforts, wrong area and interrupted hold. |
| K02, K03 | Keep picture order and free preview. Mix a closed loop; lift from decoration, reopen and serve. No payout for showcase replay. |
| T01, T02, T03 | Keep matching symbols and alternative placement; retry second item, resume Classic and Shuffle, restore Unpacking, stay after reward. |
| G01, G02 | Check cross-breed hint, ripe crop, full shelf, draft return, package placement, one payment and visible next goal. |
| A01 | Check guided hatch and reachable indicated resident in a crowded tank, night, calm and after net lift. |
| I01 | Exercise scoop, soft serve, blender and ice shaver by drag and assist; preserve incompatible drafts. |
| P01, P02 | Follow request through roll, toppings, oven, slice, serve. Interrupt each stage and compare saved checks and award. |
| M01 | Keep passive wait picture; compare recipe pin with brew and ensure a cancelled drag never consumes a bottle. |

### Second register · 34 medium + 8 low issues

| IDs | Disposition and evidence | What remains |
|---|---|---|
| 09, 10 | **Keep** X01 ordered writes, previous-good recovery and protected unreadable data. | Delay the prior Fairies write, exit immediately, compare the next launch and recovered art. No new storage migration claimed. |
| 12, 46 | **Partial** X04 retains single-goal cues; genuine assists remain available. | Watch each first interaction after idle. No claim every idle cue is unique or that free play always follows guided success. |
| 13 | **Source** `abe9388`, `3e74aa4`: stable rank, preview before separate spend and explicit cancel. | Tap twice at one coordinate; test exact-price, insufficient and already owned states. One purchase, no fall-through. |
| 14 | **Partial** `3e74aa4`: mystery tap reveals room art and routes where supported. | Not a unique unlock recipe for every missing sticker. Check unavailable routes. |
| 15 | **Source** `b65b808`, `3e74aa4`: opening a game shelf intentionally replaces timer-only acknowledgement. | Enter and leave the game without opening its shelf; marker should survive. |
| 16 | **Source** `b65b808`, `7ff8ad5`: single purse landing, common warm-up, epoch invalidation, 400 ms shared cheer/fanfare and success-impact throttling. | Room-specific voices and loops still need listening checks; do not infer audible or tactile timing from dispatch. |
| 17 | **Partial** X06: mute, interruption and foreground policy. | No claim of a new common pause menu or separate music and vibration preferences. |
| 18 | **Partial** `fd3b4f3`, `abe9388`, `7ff8ad5`: motion-aware transitions, shop and book response. | Check idle movement, coin flights, effects and chrome per room, including reduced motion/transparency. |
| 19, 20 | **Source** `9a1106c`, `bd3fb51`: picker avoids loading clinic plates, drawer doll snapshot work moved out of body. | Profile actual file reads, decode time and re-entry. Both clinic plates can still be needed in-room. |
| 21, 22 | **Source** `9a1106c`: comfort controls, protected decorations, shorter patient anticipation instead of recurring pain on correct care. | Try every comfort plus swab and tweezers. Check relief and response on tap and drag. |
| 24 | **Open / progression**: lifetime Bakery milestone is separate from mix/icing response. | Clearing a showcase is not proof of a lifetime counter; schema and migration need a progression pass. |
| 25, 26 | **Keep** T02 and BTH01 guarded reset, restore and saved placement. | Reload a partly sorted room and repeat a tap at the old reset location. Recheck each destructive surface; no blanket guarantee. |
| 27, 28 | **Source** `49f00f7`: ripe-crop and stand cues, count held/drafted stock, prevent overflow replacing a harvest. | Fill storage with a hybrid first and a packed draft; verify the full crop stays available and order remains possible. |
| 29 | **Open / content**: an additional decoration-dependent fish wish is not a frame-pacing fix. | Check the existing reachable wish and cancellation if its subject leaves. |
| 30 | **Keep** I02 durable serve, separate transient effects. | Kill before each bite and re-enter. Verify one receipt and no stale sound. |
| 31, 32 | **Source** `1eae012`: order depicts the required topping count and progress; bake readiness follows pull permission. | Compare before/at pull and after optional browning. A closed swipe must not become an accidental tap. |
| 33, 34 | **Source** `0fd114c` Potion Lab pin precedence, persistent request and full-stand confirmation. | Start with chili, pin Love, finish the matching recipe. At five bottles, cancel and retry replacement; missing or stale IDs must never evict another bottle. |
| 35 | **Source** `bd3fb51`: repeat walk retains outfit; changing a dress is a separate action. | Verify replay, Back and shirt control against the saved wardrobe and sticker. |
| 36, 37 | **Source/keep** `da2c50c` persists guest rotation; S02 already keys Salon credit to the visit. | Three fresh launches, interrupted tea, saved portrait then Next, and Next without manual capture. |
| 38 | **Source** `63a302e`: completion state and stale shelf guards before next wish. | A disabled future wish should not appear actionable. Verify repeated taps, Next and free bath. |
| 41 | **Keep** current IceCreamGame.helpWithOrder checks rope count/softFull rather than a generic treat for soft serve. | Try a waffle scoop then switch to soft serve. Confirm the lever is still needed. |
| 42, 43, 44 | **Keep/partial**: Edit only with a live recent photo; skin routes to its grid; glitter and cheek clear are independent. | A recent-photo shortcut can still expire. Check album recovery, skin choices and eraser meaning on a fresh save. |
| 45 | **Source** `c0ddab2`: valid rejected object and slot drive the correction, not simply the first loose object. | Misplace the second item, wait for the prompt, check visual and assisted targets against the same piece. |
| 50 | **Source** `b74f78f`: opaque drawer header separated from the picture grid. | Verify the narrowest landscape, recent shortcut, purse and pinned controls. |
| 51, 53, 54, 55, 57, 58 | **Keep/partial**: retained picture control/art separation in clinic, Tidy, Garden, Aquarium, Pizza and Potion Lab. | No wholesale art redraw. Inspect small landscape edges, contrast, occlusion, reach and resting contact; a code review cannot certify those pixels. |
| 23 | **Open / content**: new guest-specific habits are a character-content request. | Preserve existing guest reactions; no claim of bespoke new motion for every diner. |

## Reproduce the outstanding Apple checks

Use the same hardware, OS, display rate, volume and thermal starting state for baseline and candidate. Record revision, Xcode and device identifiers, storage state and accessibility settings with each run. Never use a production child's library for destructive tests.

1. On an authorized Mac with Xcode and XcodeGen, in the isolated checkout run `xcodegen generate`, then `xcrun simctl list devices available`. Set `UDID` to an available iPad simulator identifier. Run the repository's native test scheme and keep the log and a new result bundle:

   ```sh
   xcodebuild test -project Glimmie.xcodeproj -scheme Glimmie -configuration Debug \
     -destination "id=$UDID" -derivedDataPath testbuild CODE_SIGNING_ALLOWED=NO \
     -resultBundlePath "testbuild-$(date +%s).xcresult"
   ```

   Inspect the actual executed test count, including new Aquarium, Coins, Garden, IceCream, PetVetFlat, Pizza, PotionLab, SoundPlaybackPolicy, StorybookCharacter and Tidy cases. Verify saved-state migrations and the visual checks above independently. This command is a recipe, not a result.
2. Use an authorized Release/Profile device build for the oldest supported iPad and phone plus a high-refresh device where possible. Record both landscape orientations, compact/notched edges and a normal/Reduce Motion pass. Compare the same fixture and input sequence. Use actual measured refresh intervals; never equate an animation tick rate with delivered FPS.
3. For every room: repeat cold start to first usable control, warm return, rapid room change and immediate exit. Use Instruments App Launch, Time Profiler and File Activity for main-thread I/O, raster decode, trace parsing and first-use audio setup. Check allocations and VM before entry, peak and after repeated exits. Use Animation Hitches and Core Animation to record median, p95, p99 presentation intervals and missed-frame counts. Measure idle separately from interaction.
4. Stress Garden with all beds growing, particles and a full produce/draft inventory. Stress Aquarium with residents at capacity, bubbles, decorations, depth crossings and net drags. Include background/resume, hidden stand/menu and 15 minutes of sustained play; log thermal state, memory warnings and energy. Inspect both before and after to distinguish less work from lost behavior.
5. Film a finger and screen together at high speed. For at least 20 taps and 20 drags per representative scene, count camera frames from contact to first visible response, then follow reversals, last coalesced sample, lift, interruption and re-entry. Convert frames to milliseconds using the recording rate and retain frame uncertainty. Compare grip-to-tip offset in stage coordinates; intentional lifted tools need a stable offset, not a centered sprite. Confirm a closed path does not become a tap, a hold does not grant free elapsed time and a cancelled touch never commits a sale.
6. Record the physical speaker with a synchronized microphone; compare impact, spoken cue and coin landing against the corresponding visible event. Use a haptic-capable iPhone for actual vibration, and a contact sensor if measuring onset. On unsupported hardware record **N/A**, not success. Compare muted, interruptions, background, rapid exits and reset. Verify the child still sees progress with sound and haptics absent. Check VoiceOver/Switch Control equivalents and caregiver-gated export under all permission states.
7. Interrupt before and after durable transaction boundaries, not just after the animation. A lost or delayed effect must never duplicate a receipt, remove an unsaved creation or debit twice. Check the same purse, owned item, sticker, latest and previous-good records after relaunch.

Archive timing tables, screen/audio evidence and traces per device before claiming improved responsiveness. No measured gains, hardware acceptance or release readiness are inferred from these source changes.
