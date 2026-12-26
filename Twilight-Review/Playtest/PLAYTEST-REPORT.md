# Sugarwing 1.32 playtest report

**Build:** Sugarwing 1.32 (build 56)  
**Commit:** `f0cc74a1886017407434a87802e0da55aa327cf1` (`Sugarwing 1.32: Pearl Remix theme and redraws`)  
**Branch:** `glimmie/sugarwing` (detached HEAD at playtest time)  
**Device:** iPhone 17 Pro simulator, iOS 26.5, UDID `99F62F73-DC6A-4A58-92DC-89A5FFE62E0D`, portrait 402×874 pt @3x (screenshots 1206×2622)  
**Date:** 25 Dec 2026, Pacific/Honolulu  
**Code changes:** none. Game sources were not edited. Untracked leftovers are this folder plus `Sugarwing/Info.plist` from project generation.

Pearl Remix and Honey Hollow were both played from first deal through the final score card. Full-board screen recordings are in `media/`.

---

## Session facts

| Board | Stickers | Result | Proof |
|---|---|---|---|
| Pearl Remix (Easy) | 12 / 12 | Final score **1,200**, **5/6** stars, Beginner, 1,200/15,000 | `screens/remix-28-completion-mid.png`, `screens/remix-31-final-score.png` |
| Honey Hollow (Hard) | 24 / 24 | Final score **2,400**, **6/6** stars, Beginner, 3,600/15,000, 91 stickers collected | `screens/honey-54-placed-24.png`, `screens/honey-57-score.png` |

Recordings:

- `media/pearl-remix-full-board.mp4` — 239.2 s, 602×1310 H.264, 2,065 frames
- `media/honey-hollow-full-board.mp4` — 399.2 s, 602×1310 H.264, 3,747 frames

### How the session was run

A fresh album had Pearl Remix and Honey Hollow locked (`screens/00-album-fresh.png`, `screens/02-pearl-remix-locked.png`, `screens/03-honey-hollow-locked.png`). Album progress was seeded in simulator UserDefaults (`sugarwing.album.v1`) so both packs could be opened. That seed is why the catalog already showed 5/6 stars before Honey Hollow (`screens/04-catalog-unlocked.png`).

Early beats on each board were played by hand: pack open, tray inspection, tap-for-clue, hint, first placements, and intentional wrong drops. After those beats, remaining stickers were placed with the in-game **Show a match** hint plus scripted drags onto the hint region. Destination-finding notes below come from the empty board, the hint look, wrong-drop behavior, and how much the hint was needed to finish cleanly.

The Honey Hollow recording includes a long idle stretch at 0/24 while placement retries were sorted out. The 399 s file is the full capture, not uninterrupted play.

iOS 27.2 simulator (`iPhone`, UDID `9F256545-D5C8-4211-A20D-E169D3D3E5D2`) killed the app on launch. Play continued on iOS 26.5. Crash log: `media/ios27-launch-crash.ips`.

---

## What feels good

**Art and theme read immediately.** Pearl Remix opens on a packed underwater record-player scene with a clear title, progress runner, and character stickers that are easy to tell apart (prawn, walrus, pelican, hermit crab). Honey Hollow’s honey-gold palette, windmills, and die-cut tray art are equally readable as a world.

![Pearl Remix board start](screens/remix-03-board-start.png)

**A correct snap looks finished.** Placed stickers keep a thick white die-cut border and sit in the scene without obvious tearing. On Pearl Remix the first prawn and the walrus both land cleanly and the counter advances (`screens/remix-08-first-place-attempt.png`, `screens/remix-11-walrus-placed.png`). On Honey Hollow the queen and honey pot sit with the same border treatment (`screens/honey-23-queen-placed.png`, `screens/honey-32-placed-2.png`).

![Pearl Remix first placements](screens/remix-11-walrus-placed.png)

**The completed sheet is the payoff.** Pearl Remix at 12/12 fills the paper with overlapping characters and the tray goes empty (`screens/remix-28-completion-mid.png`). Honey Hollow’s 24-sticker grid is dense, colorful, and still scannable as individual treats (`screens/honey-54-placed-24.png`).

![Pearl Remix completed sheet](screens/remix-28-completion-mid.png)

**Progress chrome is clear.** The runner (`0/12`, `0/24`, `23/24`) and the hint bulb are always on screen. The score card after each board is large, skippable in spirit (`DONE!`), and shows stars plus album progress.

**Hinting works when you can see it.** Show a match is enough to finish both boards. The bulb is in a consistent top-right spot on both themes.

**Pack unlock copy is understandable.** Locked packs say how many tasks remain (`Complete 1 more task to unlock!`). After Pearl Remix the catalog marks that pack completed (`screens/remix-32-back-to-catalog.png`).

---

## Ranked issues

Issues are ranked by how much they hurt a normal play session on this phone-sized viewport.

### 1. High — Fourth tray sticker sits off-screen with no scroll cue

Both boards deal **four** stickers. On this 402 pt width the tray shows about three, and the fourth is clipped at the left or right edge. There is no fade, chevron, or “more” label. Accessibility frames confirmed pieces at negative x or past x=402.

On Pearl Remix the first deal shows walrus, pelican, and hermit crab; the skateboarding prawn is off the left edge (`screens/remix-03-board-start.png`). After a tray scroll the prawn appears and the crab clips on the right (`screens/remix-04-tray-scrolled.png`). The same clip is still there after the first hand refill (`screens/remix-14-hand-change.png`) and on the second hand (`screens/remix-20-second-hand-change.png`).

On Honey Hollow the first deal shows honey pot, bunny pilot, and sunflower cat; daisy tea is off the left (`screens/honey-04-board-start.png`). A later tray shot still clips daisy tea (`screens/honey-05-tray-scrolled.png`, `screens/honey-07-hint.png`).

A player can start hunting destinations for three stickers and never notice the fourth. That slows every hand.

![Pearl Remix tray after scroll, fourth piece still clipped](screens/remix-04-tray-scrolled.png)

![Honey Hollow board start, fourth tray piece clipped](screens/honey-04-board-start.png)

### 2. High — Empty destinations are hard to see, especially on Honey Hollow

Pearl Remix at least shows faint dashed outlines on the teal water. Honey Hollow’s opening camera frames windmills and hills; empty wells are almost invisible against the tan honeycomb (`screens/honey-04-board-start.png`). Tapping the board for a clue did not produce a useful tray or well highlight (`screens/remix-05-tap-clue.png`, `screens/honey-06-tap-clue.png`).

Without the hint bulb, matching is guesswork. That is why later placements leaned on Show a match. Finding where a piece belongs is the core loop, and the empty board does not teach it.

Honey Hollow’s top wells also sit under the title banner. The queen’s well is a pale shape at the icing edge (`screens/honey-22-queen-well-clipped.png`). The sticker can hover there while the counter stays `0/24`.

![Honey Hollow queen hovering on the top well, still 0/24](screens/honey-22-queen-well-clipped.png)

### 3. Medium-high — Hint flash is pale, short, and worse on Honey Hollow

Show a match paints a soft blob for about 1.2 seconds, then it is gone.

On Pearl Remix the blob is a pale green wash on teal. It is findable if you are looking at the board, and easy to miss if you are looking at the tray (`screens/remix-06-hint.png`).

On Honey Hollow the blob is pale yellow on tan. In `screens/honey-07-hint.png` the well lights up above the windmills and still reads as part of the paper. With the queen parked on that well, the hint is a thin rim around the sticker (`screens/honey-17-hint.png`). Low contrast plus a short lifetime makes the hint feel like a flicker.

![Pearl Remix hint wash](screens/remix-06-hint.png)

![Honey Hollow hint on tan paper](screens/honey-07-hint.png)

![Honey Hollow hint under the queen](screens/honey-17-hint.png)

### 4. Medium-high — Camera framing crops the sheet and the title; pan did not move the Honey Hollow view

Pearl Remix starts zoomed on the record player. After four placements the camera pans so the left of the sheet and part of a placed pelican leave the frame (`screens/remix-14-hand-change.png`). Later the camera pulls back and the full 12-sticker sheet fits (`screens/remix-20-second-hand-change.png`, `screens/remix-26-tray-last-piece.png`). The reframe is useful once you notice it; during the pan, placed stickers and empty wells slide off-screen.

Honey Hollow’s late camera is worse. At 23/24 the title is cropped to **“EY HOLLOW”**, the left column of stickers is cut off, and the last honey-dipper sits alone in the tray (`screens/honey-53-placed-23.png`). The remaining well is on the visible right side, but the board no longer reads as a whole picture.

A dedicated pan attempt on Honey Hollow produced **byte-identical** frames: `screens/honey-09-board-start.png` and `screens/honey-10-camera-pan-attempt.png`. The view did not move. Whether that is a gesture lock, a hit-target miss, or the camera already at a stop, the player has no feedback that a pan was attempted.

![Honey Hollow at 23/24, title and left stickers cropped](screens/honey-53-placed-23.png)

![Pearl Remix after first hand, sheet panned and tray still clipping](screens/remix-14-hand-change.png)

### 5. Medium — Wrong drops leave a floating sticker and no directional correction

Dropping the ukulele walrus on the wrong Pearl Remix spot leaves it sitting on the record, overlapping the scene. The counter stays `1/12`. There is no shake, bounce-back, or “try the other side” cue (`screens/remix-10-wrong-drop.png`).

Dropping the queen on Honey Hollow sky leaves her floating over the title icing. The counter stays `0/24` (`screens/honey-16-guess-drop.png`). The sticker stays where it was released until it is picked up again.

Wrong placement is recoverable, but the board looks half-solved and the player has to discover that the piece is still loose.

![Pearl Remix wrong drop, walrus left on the record](screens/remix-10-wrong-drop.png)

![Honey Hollow guess drop, queen left in the sky](screens/honey-16-guess-drop.png)

### 6. Medium — Honey Hollow stickers are easy to confuse; Pearl Remix characters are not

Pearl Remix tray art is distinct: prawn on a skateboard, walrus with ukulele, pelican in goggles, hermit crab. Destination matching is still hard because wells are faint, but the pieces themselves are readable.

Honey Hollow’s tray is full of yellow bees with small prop changes: queen with wand, bunny-eared pilot, sunflower cat-bee (`screens/honey-04-board-start.png`, `screens/honey-32-placed-2.png`). On the completed grid the bees share the same face and body (`screens/honey-54-placed-24.png`). At tray size, and with the fourth piece clipped, telling queen from pilot from sunflower bee costs extra looks. Combined with invisible wells, that is the main reason Honey Hollow feels Hard.

### 7. Low-medium — Hand refill and camera settle take the tray out of play

After a hand of four, the tray swaps to the next four and the camera reframes. Pearl Remix at 4/12 already shows the second hand (tuba fish, sunfish, jelly, and a clipped fourth) while the sheet has panned (`screens/remix-14-hand-change.png`). The captured “hand change” and “tray refill” files are the same frame (`screens/remix-14-hand-change.png` = `screens/remix-15-tray-refill.png`), so the in-between animation was not frozen as its own still. In play, the beat is long enough that the next drag has to wait for the new stickers to land. The fourth sticker is still clipped after the refill, so the wait does not even reveal the full hand.

### 8. Low — Completion timing and tally coverage

Pearl Remix completion is a strong beat: empty tray, full sheet, then the score card. The file named `screens/remix-27-completion-moment.png` is actually still **11/12** with the hammerhead still in the tray; the true full sheet is `screens/remix-28-completion-mid.png`. That is a capture miss, and it also shows the last sticker can sit in the tray while the runner has not yet flipped.

The tally card covers the finished sheet (`screens/remix-29-tally.png`, `screens/honey-54-near-or-complete.png`). That is normal for a results screen. Honey Hollow’s first results frame still showed **5/6** stars (`screens/honey-54-near-or-complete.png`); the later identical trio `honey-55` / `honey-56` / `honey-57` shows **6/6**. The star tick from 5 to 6 happens on the card, after the sheet is already hidden.

![Honey Hollow results, 5/6 stars before the last star lands](screens/honey-54-near-or-complete.png)

![Honey Hollow final score, 6/6](screens/honey-57-score.png)

### 9. Low for this playtest, high for iOS 27 — App dies on launch without UIScene lifecycle

On the iOS 27.2 simulator the process trapped immediately in `___UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption_block_invoke` (`EXC_BREAKPOINT` / `SIGTRAP`). The album never appeared. Proof: `media/ios27-launch-crash.ips`. Boards were played on iOS 26.5, where launch succeeded after a separate first-launch audio stall (below).

This did not block the requested boards on 26.5. It will block anyone on a current 27.x runtime until the app adopts the scene lifecycle.

### 10. Low / simulator — First launch stalled in audio setup

The first iOS 26.5 launch hung on the main thread in audio initialization (`Foley` / AudioQueue) for on the order of two minutes with the process idle. A simulator reboot and relaunch reached the album (`screens/00-album-fresh.png`). This may be simulator-specific; it still burned the first launch of the session.

---

## Topic notes

### Camera framing and movement

- Start framing is a close crop of the hero art, not the full sticker sheet. That looks good as a poster and hides wells at the edges.
- Pearl Remix pans after the first hand and later pulls back so the finished sheet fits.
- Honey Hollow’s late crop cuts the title and the left stickers (`screens/honey-53-placed-23.png`).
- Honey Hollow pan attempt did not change the frame (`honey-09` = `honey-10`).
- Top-edge Honey Hollow wells sit under the title banner (`screens/honey-22-queen-well-clipped.png`).

### Tray refill flow

- Hands are four stickers; the viewport shows three.
- Scroll works (Pearl Remix prawn appears after a swipe) but nothing advertises the swipe.
- After refill the fourth sticker is still clipped.
- Last Pearl Remix sticker sits alone and centered, which is clear (`screens/remix-26-tray-last-piece.png`).
- Last Honey Hollow sticker also sits alone (`screens/honey-53-placed-23.png`).

### Placed pieces and seams up close

- Correct snaps keep a consistent white die-cut and sit flush with the illustration.
- Pearl Remix packed sheet at 11/12 and 12/12 shows tight overlaps with no obvious gaps or z-fighting (`screens/remix-26-tray-last-piece.png`, `screens/remix-28-completion-mid.png`).
- Honey Hollow packed sheet is similarly tight (`screens/honey-53-placed-23.png`, `screens/honey-54-placed-24.png`).
- Wrong drops do **not** seam; they float above the art with the same border (`screens/remix-10-wrong-drop.png`, `screens/honey-16-guess-drop.png`).

### Animation timing

- Pack tear to dealt board needed a few seconds of wait before the tray was usable (captures used ~3.5 s).
- Hint visible window is about 1.2 s — short for a low-contrast blob.
- Wrong-drop recovery is immediate in the sense that the piece stays put; there is no reject animation to read.
- Hand change / camera reframe is a distinct pause between hands.
- Completion celebration on Pearl Remix is readable on the full sheet before the tally covers it.
- Honey Hollow results appeared as a card over the garden; star progress then ticked from 5/6 to 6/6.

### Sticker readability

- Pearl Remix tray and sheet: high. Characters, props, and colors separate cleanly.
- Honey Hollow tray: medium. Bees share a face; props (wand, goggles, sunflower) do the work, and those props are small.
- Honey Hollow sheet: still readable as a collection, weaker for picking the next match.
- Hint readability is the weak link on both boards, worse on Honey Hollow tan.

### Difficulty of finding where pieces belong

- Hard on both boards without the hint.
- Pearl Remix: faint dashed wells help a little; busy underwater art still hides them.
- Honey Hollow: scenic empty board, almost no well contrast, similar bees, top wells under the header.
- Tap-for-clue on empty board did not light a destination in the captures.
- Show a match is the practical way to finish, and even that flash is easy to miss.

### Bugs and visual glitches

| Glitch | Severity | Proof |
|---|---|---|
| iOS 27.2 launch SIGTRAP, no scene lifecycle | Blocks launch on that runtime | `media/ios27-launch-crash.ips` |
| Fourth tray sticker clipped | UX, every hand | `screens/remix-03-board-start.png`, `screens/honey-04-board-start.png` |
| Honey Hollow title cropped to “EY HOLLOW” at 23/24 | Visual | `screens/honey-53-placed-23.png` |
| Honey Hollow pan attempt, no camera change | Interaction | `honey-09` identical to `honey-10` |
| Wrong drop leaves floater, counter unchanged | Feedback | `screens/remix-10-wrong-drop.png`, `screens/honey-16-guess-drop.png` |
| Queen can sit on the top well while counter stays 0/24 | Placement / hit | `screens/honey-22-queen-well-clipped.png` |
| First 26.5 launch audio stall | Simulator launch | session log; recovered after reboot |

No crash occurred during either completed board on iOS 26.5. No missing sticker, no stuck tray after a correct snap, and both boards reached the final score card.

---

## Capture inventory notes

73 PNG files, 67 unique hashes. Duplicate groups (same bytes, different names):

- `honey-09-board-start.png` = `honey-10-camera-pan-attempt.png`
- `honey-11-tray-scrolled.png` = `honey-12-board-start.png`
- `honey-55-completion.png` = `honey-56-tally.png` = `honey-57-score.png`
- `remix-14-hand-change.png` = `remix-15-tray-refill.png`
- `remix-24-nautilus.png` = `remix-25-near-complete.png`

Filename mismatches worth knowing:

- `remix-27-completion-moment.png` is 11/12 with the last sticker still in the tray. Full sheet: `remix-28-completion-mid.png`.
- `honey-54-placed-24.png` is the tally card (91 stickers, 2,400), not an in-board 24/24 HUD.
- `honey-54-near-or-complete.png` is the 5/6 results card; `honey-57-score.png` is the 6/6 card.

All screenshots: `screens/`. All recordings and the crash log: `media/`.

---

## Bottom line

Sugarwing 1.32’s sticker fantasy lands: the art is charming, correct snaps look like real stickers, and finishing a sheet feels good. The play loop is harder than it needs to be on a phone. The fourth tray piece hides, empty wells barely show, the hint is a pale 1.2 s wash, wrong drops leave floaters, and Honey Hollow’s camera crops the title and the left of the sheet. Fix tray overflow, well contrast, and hint visibility first; those three change every hand. Scene-lifecycle adoption is the launch blocker for iOS 27.
