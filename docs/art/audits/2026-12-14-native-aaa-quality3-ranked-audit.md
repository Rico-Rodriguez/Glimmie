# Native quality pass 3 — ranked source audit
Baseline: origin/main `6799e8341a0017e02be224a97de3e71127dfc265`. Device severity is provisional: no iOS runtime or physical captures used. Source-confirmed problems are ranked before hypotheses. The drawer registry was checked; Unpacking and Classic/Shuffle share Tidy, and Sticker Book/Treasure Shop are shared destinations. Drawing, Coloring and web excluded; Puffy read-only.

## Source-confirmed, highest first
1. **Unpacking — missed first grab.** `UnpackingView.swift` used latest location to acquire as well as move; an already-travelled first event could leave the item behind. Fixed to hit-test original contact then apply latest position. Opening the album also cancels contact before presenting the overlay. Portable regression exercises original grip, immediate held state, cancel and staged identity; first tested checkpoint `9b87ed0`, 112/112 host tests.
2. **Spa — wrong tool could act.** `SpaGame.swift`: per-dock gesture callbacks lacked ownership checks, and an end-only swipe could become an assisted tap. Now validates the carrying ID and tap excursion; Apple testcase authored, runtime pending.
3. **Pizza — silently replaced visible topping at cap.** `PizzaSim.swift`: 91st stamp removed the oldest of 90, potentially changing a finished-looking order. Now leaves toppings intact and directs guidance to oven; the extra manual stamp is silent. Portable isolated cap/order-guide trace passed; Apple testcase pending.
4. **Water Paint / Window Fog — canceled previews could replace the last undoable edit.** Their Room release paths now separate explicit settlement from system/navigation cancellation. Earlier durable art stays. **Bubble Garden** sharing its physical and semantic pop path now rejects a pop while inactive/modal.
5. **Aquarium / Garden — release lag decided placement.** `AquariumSim.swift` made decor returns depend on the eased draw transform rather than the fingertip, risking an unintended return at the boundary. `GardenSim.swift` used the last intermediate sample instead of a newer release point. Both now resolve from the final sample; regressions intentionally omit the last move or render frame. No physical hit test yet.
6. **Dress Up / Salon — transition fades remain.** `DressUpView.swift` at baseline 133/186 and `SalonGame.swift` at 328 contain existing artwork transitions. A fade can make a control or scene change harder for a nonreader to track; these sites are not validated as controls losing hit response, and no speculative edit was made.
7. **Puffy (read-only) — quick sampled drags can skip the visibly curled frame.** `PuffyStickerRoom.swift:update` intentionally suppresses lift cues on end-only coalesced input to avoid sound without the matching pose. The saved placement can still settle. Needs a native fast-peel trace, not a patch in this branch.

## Per-destination residual checks
| Destination | Remaining check (not a claimed device failure) |
| --- | --- |
| Home / drawer | Confirm pictorial discovery and practical touch reach for each registry route at compact landscape and iPad. |
| Dress Up / Runway / Playhouse / Photo | Follow dressing and exit/reopen, keep slot/feet anchors, check crossfade clarity, protected capacity, denial and current in-progress draft behavior. |
| Fairies | Check toy/seat precedence, rapid carousel reseat, quiet cues against an authored foreground scene. |
| Salon | Check repeat invalid drop doesn't consume undo; check held tool response and portrait restore through the actual wall entry. |
| Spa | Repeat rapid two-tool/end-only contact cases; confirm other bath actions still work and seated accessories don't clip. |
| Pet Vet | Short fast rub, coalesced release, held tip reach at compact width, and no reward twice after reopen. |
| Bakery | Pour/mix/ice and park a creation; verify resumed dose and cue timing on release. |
| Ice Cream | Complete guided base/topping requests, rapid topping and serve; confirm busy and settle cues in device mix. |
| Pizza | Cap reject/oven guidance; actual touch and protected staged serving. |
| Potion Lab | Full display replacement across write failure merits separate transaction review; do not treat simulated failure as device proof. |
| Garden | Crowded farmstand and ripe contact, anchored touch and saved creation after failure/reopen. |
| Aquarium | Crowded tank, object versus catalog hit, action/cue ordering and rapid save/reopen warrant native testing. |
| Tidy Classic and Shuffle | Shared Tidy registry route checked; confirm invalid placement and undo without scope-expanding changes. |
| Unpacking | Captured hold/cancel portable behavior; device needs inset/rail boundaries, quick drag and seat-only gameplay tactile confirmation. |
| Water Paint | Explicit settled strokes only; audit edge stair-stepping, contrast and latest-write recovery in native runtime. |
| Window Fog | Cosmetic remist distinct from durable wipe. Confirm slow return and contact clearing; native feel pending. |
| Bubble Garden | Test light-pop cue, clamp, and inactive picker/AX route; hardware timing pending. |
| Felt Board | No fix needed from compared lifecycle paths; validate physical drag, peel, press, return and soft seat sound. |
| Sticker Book / Treasure Shop | Supporting destinations, no new scope. Confirm discoverability, legible previews and intentional spend on device. |
| Puffy Stickers | Read-only, including fast coalesced release; no Puffy file edits. |

Host source proofs and portable test results do not establish 60 fps, Apple XCTest, Actual VoiceOver/Switch, physical haptics, or device-grade visual quality.
