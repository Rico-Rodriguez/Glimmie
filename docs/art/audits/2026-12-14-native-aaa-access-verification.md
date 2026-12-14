# Native access and recovery · verification ledger

**Source review, not device acceptance.** Branch `astra/native-aaa-access`, base `de97061f9f8f0357507d4cde1827e7fab6e34df4`. The native registry contains 13 tiles total, **12 in-scope playable rooms** plus the excluded tile. The layout model reserves all 13 positions. Home, Sticker Book and Treasure Shop are reviewed as three additional shared surfaces, not invented as a thirteenth game.

## Evidence and limits

- Windows checkout and running WSL2 Ubuntu x86_64 checked. No usable Swift/Xcode toolchain, Apple simulator, attached iPad/iPhone or accessible Apple runner. No remote workflow was started. No screenshot, physical kill, XCTest result, VoiceOver recording or real Switch scan is represented by these checks.
- Reproduce from the repository root with Python 3.10. `--revision` reads Git objects, so unstaged changes cannot silently change source counts. The optional structural parse uses tree-sitter-language-pack 0.13.0. Run the baseline with the same candidate script to expose the old Garden omission.

```sh
python -B tools/verify_native_access.py --revision de97061
python -B tools/verify_native_access.py --revision HEAD --parse
python -B tools/verify_native_access.py --revision HEAD --sites
python -B -X utf8 -W ignore::ResourceWarning -m unittest tools.storybook.test_storybook_pipeline
git diff --check de97061 HEAD
```

- The art pipeline suite ran **11/11**, 0 skips, 1.732 s on Windows. It tests the independent asset pipeline, not SwiftUI. The host verifier checks selected source ordering, save-model keys, the Photos call surface, palette arithmetic and two layout models, not app execution.
- **92ca3c284222b5da3c8e66f02526f7eff35a9f01 passed host guards: 185 Swift files including 38 test files, 70 changed, 38 inherited structural diagnostics before and after**. Parser counts compare node kinds per file, not exact byte ranges. Inherited diagnostics are in DressUpArt, DressUpMotion, FairiesArt, GardenScene, PetVetFX, Coins and StickerBook. A stable count can mask a different issue; only a compiler can establish type safety.
- `--sites` prints each matched path, line, category and token. It covers lexical button/control constructors, gestures, accessibility semantics, focus/visibility, motion and text-scaling references. A wrapper declaration may appear once for hundreds of controls; an interactive custom-drawn region may have no lexical token. Labels inherited from shared components need not be repeated per file. **No ratio of markers is a runtime coverage percentage.** The review includes calls from dormant, demo and test paths; confirm live reachability before triage.

```text
surface control gesture semantic focus motion type
DressUp 115 18 166 10 42 1
PetVet 13 3 17 3 9 0
Bakery 31 13 76 8 24 2
IceCream 12 2 15 4 7 2
Pizza 27 3 34 7 4 0
Garden 33 7 49 3 11 0
Spa 11 2 12 2 3 0
Aquarium 19 8 35 2 11 0
PotionLab 17 4 40 5 7 0
Salon 28 4 32 2 5 0
Tidy 28 2 40 3 40 0
Fairies 50 5 44 2 10 0
Home 10 0 12 7 12 0
StickerBook 5 1 13 0 21 0
TreasureShop 9 1 20 4 13 0
Shared 12 0 27 6 32 0
total 420 73 632 68 251 5
```

## Interaction sweep

For each row, inspect at entry, mid-action, after selection, during assistance and on completion. Follow every alternate page, modal, disabled control, empty/full state and Back path. For each target record its spoken name, current value, role, selected/disabled trait, useful hint where intent is unclear, activation result and next focus. Test in VoiceOver sequential order and Switch Control auto-scan, including item and group mode. Verify an equivalent way to finish each task without a timed drag, not pixel-for-pixel reproduction of freehand strokes. A decorative image must not become a dead stop; a custom action being exposed in source does not prove a child can reach it.

| Surface / source anchors | Actions and failure states to exercise on Apple hardware | Native regression sources under Tests/ |
|---|---|---|
| Home · DrawerView, GlimmieApp, GameChrome | Mute, recent, all chapter tiles, coin/gift and album. On close return to the activating chapter or collection control. Ensure only the top sheet scans. | DrawerLayoutTests, AccessColorTests |
| Sticker Book · StickerBook | Chapters, mystery hint, return to room, earned and unseen states. Repeat a discovery after reading it; do not replay badge credit. | CoinsTests |
| Treasure Shop · TreasureShop, Coins | All filters, owned, exact balance, insufficient funds, preview, Cancel and Buy. First focus must not commit a purchase. Rapid repeat taps must not buy an adjacent item. | CoinsTests, DrawerLayoutTests |
| Dress Up · DressUpView, BeautyStudio, PetCorner, PhotoStudio, StoryStage | Outfit, swatches, mixer, face and nail targets, undo, pet care, fairy, stage props, runway, protected photos and gallery. Test removal at capacity and recall without overwriting an older look. | DressUpTests, AccessColorTests, CaregiverPhotoGateTests |
| Pet Vet · PetVetLobby, PetVetExam, PetVetGame | Every occupied seat, tools and patient spots, comfort, pat and sticker peel. Care assist must use valid treatment order; interrupt healing before returning to lobby. | PetVetTests |
| Bakery · Kitchen, HandsOn, BakeStep, BakeryOrder | Order, cake/cupcake/fish, dose, egg, stir, oven, frost, toppings, clear/undo, bell and showcase replay. Compare interrupted amounts and count fresh sales independently from displayed pieces. | BakeryTests, StationRailTests |
| Ice Cream · IceCreamGame, IceCreamSim | Scoop, soft-serve lever, blender and shaver, moving ingredients, toppings, serve and switch stations. A return should not rerun a gesture or pay twice. | IceCreamTests, StationRailTests |
| Pizza · PizzaGame, PizzaSim | Roll, shape, sauce and cheese, individual toppings, oven ready, cut and serve. Confirm stage eligibility, last-slice relaunch and one payment. | PizzaTests, StationRailTests |
| Garden · GardenGame, GardenSim, GardenModel | Each bed, airborne seed, water, tool changes, decorations, lantern, cross-breed, stock and farmstand. Undo/return a draft and retry a paid receipt. | GardenTests |
| Spa · SpaGame, SpaSim | Bath wishes, faucet, toys, foam, masks, rinse, wrap, next and protected reset. Make a mask without dragging; check scene resumption and no duplicate wish payout. | SpaTests |
| Aquarium · AquariumGame, AquariumSim | Fish, feeding, net, hatch, tank and catalog. Target a resident by identity, undo return, retry after the wallet writes but before the sticker batch clears. | AquariumTests |
| Potion Lab · PotionGame, PotionSim | Rack, stir, heat, spellbook, pinned recipe, bottle, full shelf, drink and creature. Reject stale or airborne actions. Reload before repinning. | PotionLabTests |
| Salon · SalonGame, SalonWorld | Sections of hair via tools and assist, chair turn, accessories, keep at full wall, Next, replay and gated export. A failed portrait write must not discard the unsaved style. | SalonTests, CaregiverPhotoGateTests |
| Tidy · TidyGame, TidyWorld, UnpackingView, UnpackingWorld | Classic, Shuffle and Unpacking: level, piece, correct/rejected target, named move, undo, reset, Stay and Next. Relaunch while carrying a placed piece and after a failed completion transaction. | TidyTests |
| Fairies · FairiesGame, FairiesSim, FairiesModel | Choose a friend, meet a wish, pin companion, paint wings, assemble/wave wand, prepare and serve tea. Repeat a saved tea receipt and check guest rotation. | FairiesTests |

### Focus, reading and motion gates

- Test both landscape orientations with standard, largest non-accessibility and largest accessibility text, Bold Text and an onscreen keyboard. Exercise shelf names, counters at large balances, prices, deletion prompts, full albums, locked clues, recovery notices and Photos dialogs. A minimum text scale is not proof the text is readable. A custom font or inherited system text can scale without an explicit local type-size marker.
- Check first focus, traversal direction, rotor/custom actions, disabled state, escape, modal isolation and restoration after dismissal. Compare assistive activation with direct touch. Confirm state changes are announced once, no repeated focus jumps during animation, and no success announcement before durable save.
- With Reduce Motion on before launch and turned on while playing, check looping cues, transitions, coins, sticker flights, timers and effects. Preserve stationary meaning, selection and wait feedback. Recheck with sound off, Increase Contrast, Differentiate Without Color, grayscale and Reduce Transparency. Check labels, symbols and outlines against the actual background, not just palette tokens. No claim that every custom canvas or particle honors every preference.


## Layout and contrast: calculated, not rendered

Landscape points, full frame then assumed safe box. Symmetric left/right and bottom deductions respectively: SE and 1024 tablet 0/0, notched 44/21, phone 47/21, island and plus 59/21, larger tablets and mini 0/20. Zero top deduction. These are test inputs, not measurements from a device. The stage fits 1024 × 834; the drawer reserves 90 points above 13 tiles. Rail H/V is a four-option station. Side and minimum edge margin are projected points. The chrome model checks a 44-point side and 7-point gap floor.

```text
viewport box scale nominal64 rail side min-edge-margin tile
SE/full 667x375 0.450 28.8 V 48.6 20.4 83
SE/safe 667x375 0.450 28.8 V 48.6 20.4 83
notched/full 812x375 0.450 28.8 V 48.6 56.6 104
notched/safe 724x354 0.424 27.2 V 48.0 41.3 91
phone/full 844x390 0.468 29.9 V 50.5 59.0 108
phone/safe 750x369 0.442 28.3 V 48.0 43.2 95
island/full 852x393 0.471 30.2 V 50.9 59.9 109
island/safe 734x372 0.446 28.5 V 48.2 38.2 92
plus/full 932x430 0.516 33.0 V 55.7 66.2 121
plus/safe 814x409 0.490 31.4 V 53.0 44.5 104
tablet/full 1024x768 0.921 58.9 H 73.7 4.6 172
tablet/safe 1024x768 0.921 58.9 H 73.7 4.6 172
mini/full 1133x744 0.892 57.1 H 71.4 4.5 194
mini/safe 1133x724 0.868 55.6 V 93.8 7.1 187
tablet11/full 1194x834 1.000 64.0 H 80.0 5.0 206
tablet11/safe 1194x814 0.976 62.5 H 78.1 4.9 206
tablet13/full 1366x1024 1.228 78.6 H 98.2 6.1 241
tablet13/safe 1366x1004 1.204 77.0 H 96.3 6.0 241
solid-pair ink cream 9.98:1
solid-pair ink oat 8.92:1
solid-pair cocoa cream 7.12:1
solid-pair ink lemon 7.02:1
solid-pair ink lilac 4.03:1
solid-pair ink mint 5.55:1
solid-pair cream lilac 2.48:1
solid-pair cream mint 1.80:1
solid-pair blush cream 1.34:1
solid-pair ledge oat 1.43:1
```

A 64-unit art target can project to 27.2 points uncompensated. That is a risk for independent scene gestures, not a measurement of the Home controls, which have separate scaling. Recheck the mini where the rail flips orientation under the inset assumption. Inspect actual safe areas, hit regions and any overlaps at maximum text scale. Confirm controls stay anchored and opaque against each moving scene and cannot be hidden by the keyboard.

Ratios use opaque sRGB. For triage use 3:1 for essential control boundaries/icons and 4.5:1 for ordinary text. Ink on lilac passes only the former. Cream on mint/lilac and pale borders cannot be sole state cues. Check the replacement dark book and gift glyphs on actual rendered backgrounds; these calculations do not sample gradients, illustrations or translucent overlays.

## Photos and sharing

Dress Up GalleryView and SalonGame call PhotoSaver. The sole album writer follows the one-use caregiver token. Sheet dismissal precedes the system request. Check initial denial and previously denied/restricted add-only permission, limited read access with authorized add, Settings return, low storage, writer error and success. Cancel, wrong answer, stale tokens and rapid repeat taps must not write; retain the creation, explain denied/restricted access, and say saved only after successful completion. No separate system share sheet path was found in the in-scope sources. None of these system states ran here.

## Save, kill and retry audit

- GameStorage: previous-good recovery, ordered background flushing and sorted-key byte equality. Rewriting equal bytes should not replace a useful prior version. Sets and legacy encodings need not serialize identically. A background callback is not guaranteed on abrupt termination.
- Coins: receipt and credit in one snapshot, purchase cost and ownership together. StickerBook checkpoints durable batches before visible updates. These are separate stores, not one cross-file transaction.
- Garden: baseline custom coding omitted pendingFarmstandAwards from keys and decoding. The candidate includes them; Garden and Aquarium also persist pending sticker IDs. Compare fresh, older and nonempty queued payloads. Tidy retries from a completed layout after a failed wallet or sticker write in Classic, Shuffle and Unpacking.
- Probe Pet Vet pendingRewards, Bakery pendingSales, Ice Cream pending, Pizza pendingPayout, Potion pendingPayouts and finds, Fairies wing credit and stickers, Spa bath credit, Salon portrait credit and Dress Up gallery/playhouse IDs. Check original and duplicate receipts, including a second launch after retry. Test callbacks in real rooms rather than demos.
- **Residuals:** direct finds in Spa, Dress Up and Salon lack universal room-local sticker retry. Live Playhouse placement and uncommitted Photo Studio edits are not certified crash-restored drafts. Fairies quick actions are not arbitrary brush strokes. Motion gates in Fairies, PetCorner and StoryStage do not establish complete effect suppression, especially for independent canvas loops and Spa. Neither save timings nor hardware effects were measured.

For every row above use a disposable profile. Record the creation IDs, image/index pairs, existing work, wallet, receipt set, stickers, unread flags, inventory and pending queue. Background, terminate and cold launch separately (1) before a save, (2) after a pending snapshot before credit, (3) after credit before pending cleanup, (4) between sticker write and toast and (5) after cleanup. Relaunch twice. Require the last committed work, one payment per receipt, no charge without ownership and no lost previous creation. Do not count uncommitted changes as persisted. Repeat with full disk/write failure, damaged primary plus valid backup, and no usable backup. Block destructive replacement until explicit recovery. Compare current and prior album assets as well as counters.

## Apple runner handoff

On a Mac with the repository toolchain, choose an available supported simulator UUID and run:

```sh
xcodegen generate
xcrun simctl list devices available
xcodebuild test -project Glimmie.xcodeproj -scheme Glimmie -configuration Debug -destination "id=$UDID" -derivedDataPath testbuild CODE_SIGNING_ALLOWED=NO
```

Keep the XCTest result bundle and screenshots identified by SHA, hardware/OS, inset values, settings and action path. Repeat the interaction and kill matrix on physical iPhone and iPad; a passing simulator suite would not replace it.

## Changed-file manifest

Git diff de97061 through 92ca3c2, before adding this ledger:

```text
App/Sources/Drawer/DrawerView.swift
App/Sources/Drawer/GlimmieApp.swift
App/Sources/Games/Aquarium/AquariumGame.swift
App/Sources/Games/Aquarium/AquariumModel.swift
App/Sources/Games/Aquarium/AquariumSim.swift
App/Sources/Games/Bakery/BakeStep.swift
App/Sources/Games/Bakery/BakeryGame.swift
App/Sources/Games/Bakery/BakeryModel.swift
App/Sources/Games/Bakery/BakeryOrder.swift
App/Sources/Games/Bakery/HandsOn.swift
App/Sources/Games/Bakery/Kitchen.swift
App/Sources/Games/DressUp/BeautyStudio.swift
App/Sources/Games/DressUp/CaregiverPhotoGate.swift
App/Sources/Games/DressUp/ColorMixer.swift
App/Sources/Games/DressUp/DressUpLook.swift
App/Sources/Games/DressUp/DressUpView.swift
App/Sources/Games/DressUp/GalleryView.swift
App/Sources/Games/DressUp/PetCorner.swift
App/Sources/Games/DressUp/PhotoSaver.swift
App/Sources/Games/DressUp/PhotoStudio.swift
App/Sources/Games/DressUp/PinnedFairyView.swift
App/Sources/Games/DressUp/StoryStage.swift
App/Sources/Games/Fairies/FairiesGame.swift
App/Sources/Games/Fairies/FairiesModel.swift
App/Sources/Games/Fairies/FairiesSim.swift
App/Sources/Games/Garden/GardenGame.swift
App/Sources/Games/Garden/GardenModel.swift
App/Sources/Games/Garden/GardenSim.swift
App/Sources/Games/IceCream/IceCreamGame.swift
App/Sources/Games/IceCream/IceCreamModel.swift
App/Sources/Games/IceCream/IceCreamSim.swift
App/Sources/Games/PetVet/PetVetExam.swift
App/Sources/Games/PetVet/PetVetGame.swift
App/Sources/Games/PetVet/PetVetLobby.swift
App/Sources/Games/PetVet/PetVetModel.swift
App/Sources/Games/Pizza/PizzaGame.swift
App/Sources/Games/Pizza/PizzaSim.swift
App/Sources/Games/PotionLab/PotionGame.swift
App/Sources/Games/PotionLab/PotionModel.swift
App/Sources/Games/PotionLab/PotionSim.swift
App/Sources/Games/Salon/SalonGame.swift
App/Sources/Games/Spa/SpaGame.swift
App/Sources/Games/Spa/SpaSim.swift
App/Sources/Games/Tidy/TidyGame.swift
App/Sources/Games/Tidy/TidyWorld.swift
App/Sources/Games/Tidy/UnpackingView.swift
App/Sources/Games/Tidy/UnpackingWorld.swift
App/Sources/Shared/AccessColor.swift
App/Sources/Shared/GameChrome.swift
App/Sources/Shared/GameStorage.swift
App/Sources/Shared/StickerBook.swift
App/Sources/Shared/Theme.swift
App/Sources/Shared/TreasureShop.swift
Tests/AccessColorTests.swift
Tests/AquariumTests.swift
Tests/BakeryTests.swift
Tests/CaregiverPhotoGateTests.swift
Tests/CoinsTests.swift
Tests/DrawerLayoutTests.swift
Tests/DressUpTests.swift
Tests/FairiesTests.swift
Tests/GameStorageTests.swift
Tests/GardenTests.swift
Tests/IceCreamTests.swift
Tests/PetVetTests.swift
Tests/PizzaTests.swift
Tests/PotionLabTests.swift
Tests/SalonTests.swift
Tests/SpaTests.swift
Tests/TidyTests.swift
tools/verify_native_access.py
```
