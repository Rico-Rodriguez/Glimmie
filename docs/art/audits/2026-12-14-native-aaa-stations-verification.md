# Native Stations verification

Model: GPT-6.3 Astra (`gpt-6.3-astra`). Branch `astra/native-aaa-stations`; base `2a4904d2dff5d6911ab49bf69f187439c8cb6443`; source `0d6fc6a7d367f3119bd5ad101f783e43bdd3a939`; proof `e8c6928281dc4ad9c6b632746311eb1a5dcf4884`. See [exact changed-file manifest](2026-12-14-native-aaa-stations-manifest.md).

**Source and host proof only.** No Apple Swift/Xcode runner, simulator or physical Apple device was available on the Windows/WSL x86_64 workspace. No XCTest run, native gameplay capture, physical contact, child-usability, assistive technology, hardware sound/haptics, thermal/frame-rate or kill/relaunch claim for this tip.

## Scope and audit disposition

Audit references are the December 13 `astra/glimmie-audit-2:docs/art/audits/2026-12-13-glimmie-audit-2.md` and `astra/glimmie-full-audit:docs/art/audits/2026-12-13-glimmie-full-audit.md`. A checked source path does not close its visual or device gate.

| Surface | Source evidence and still-open check |
|---|---|
| Pet Vet | Exam/model permit narrow assist for playable instantaneous tools at visible treatment contact; authored geometry fixture shows tolerance. #19 eager plate loading and #21/#22 optional comfort/reassuring treatment are in earlier lanes; #51 chair/hit separation and actual anatomy/assist/sound need device checks. |
| Bakery | One batter pour per physical contact, with release/cancel cleanup; bake state/payout logic unchanged. Physical hold, failed/rapid repeat and partially poured resume not verified. #24 showcase/milestones, #47 physical tin seating, #48 and #52 visual/register separation are not closed by a contact-latch fix. |
| Ice Cream | Bingsu helper applies asked flavor to an at-least-half bowl, then the prescribed topping, waiting for airborne decoration. #30 reward commit remains a baseline concern to test on interruption; #41 wrong-station action and #56 tool discovery require device confirmation. |
| Pizza | Celebration follows the full requested topping count rather than first matching topping. #31 aligns the cue with completion; no bake rule, serve payout, or #32 redesign. Check overflow, toss/cut and #57 recipe vs topping separation. |
| Potion Lab | A reused bottle has one representation while in flight/returning; its durable record is not deleted by hiding an art instance. Prior #33 pin prioritization and #34 full-shelf protection are not rewritten. Verify #58 separation, overlapping grabs, instant background and interrupted return on device. |
| Garden | Keep carried tile/tray opaque; dash differentiates current carry, minus cue marks unavailable stock. Prior harvest and cap guards (#27/#28) unchanged. #54 source separation partly covered; check large-text, actual legibility and saved full inventory. |
| Aquarium | A guided prop wish requires a settled placed decor kind/role, depicts that prop and retires on removal without payout; held/airborne pieces cannot satisfy it via assist. #29 directly addressed; #55 visual separation and crowded/idle traces remain open. |
| Tidy | Reject hint starts from final aimed position, falls back to visible body, preserves that body/target and damps its motion. #45 addressed in source; #25 progress saves unchanged, #53 selector vs object and all three modes still need actual smallest-phone testing. |
| Home picker | Returning from a direct station supplies the correct chapter target; recent tile and header controls unchanged. #11/#12/#50 still require first-focus/findability and no misleading auto-highlight on device. |
| Drawer | Scrollable compact path identifies tiles by stable game ID, scrolls the returned-to tile into view and restores semantic focus. Actual AX ordering/offset unverified, including short viewport and modal cancellation. |
| Treasure Shop | Audited unchanged: preview before spend, stable shelf order, explicit seen acknowledgment (prior #13/#15 guard). No fabricated proof for an unchanged surface; exercise exact wallet balance, modal dismissal and repeated buy on device. |

Cross-room #09, #16–18, #26, #39–40, #46 and #49 are not blanket pass claims. Test protected saves/receipts, screen-reader and Switch traversal, Reduce Motion and quiet mode, reset/reversal, assisting only the next valid action, fixed opaque controls and focus restore with an Apple runner. No production source changes in Puffy Stickers, Sticker Book, drawing/coloring, web, unrelated rooms or shared helpers; Drawer is the intended routing surface.

## Tests and source proof

```sh
python -B tools/verify_native_access.py --revision 0d6fc6a7d367f3119bd5ad101f783e43bdd3a939 --parse
python -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline
git diff --check 2a4904d2dff5d6911ab49bf69f187439c8cb6443 e8c6928281dc4ad9c6b632746311eb1a5dcf4884
```

Source guard and grammar checks are not Swift compilation. The independent asset pipeline ran 11/11; whitespace clean. New or extended XCTest source covers Aquarium removal/held prop, Drawer return ID, Ice Cream guide order, Pet Vet contact, Pizza full requested count, Potion flight representation and Tidy final release point. Hardware remains the gate; no claim that those XCTest files ran here.

[Overview JPEG](../proof/native-aaa-stations/stations-host-overview.jpg), 1848×1428, 291250 bytes. Nine labeled panels cover the eight changed rooms plus combined Home/Drawer. Five SVGs are isolated source-art details; three room PNGs replay shipped plates/vector traces at manifest coordinates with fixture/spot annotations; the Drawer PNG is a source-geometry diagram, not a native art capture. Dotted Tidy path, Garden carrying tile, Aquarium wish inset and labels are explanatory proof compositions, not sampled touch events. The 320×140 pt Drawer body deliberately exercises the short overflow calculation, not an actual iPhone viewport. No replacement assets are installed in the game.

Regenerate four fixtures from repo root: `python3 -B tools/render_station_host_samples.py garden aquarium tidy drawer` with FFmpeg/librsvg. Five detail originals have the adjacent `render_station_details.py` generator.
