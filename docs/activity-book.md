# Glimmie • Activity book acceptance record

The four pictures follow Studio Book 01. All progress is stored locally. This list tracks the build, never a child's play. No analytics, accounts, currency, rewards, locked tools or extra rooms.

| Area | What to exercise | Evidence and remaining checks |
| --- | --- | --- |
| Book | Open the same four pictures, return via the book icon, restore a saved look or scene. Tap the yellow arrow to undo a reset. | Browser navigation, reload, reset and simulated bridge tested. Check the cached picture previews and native return on iPad. |
| Pip | Pick between three hairstyles and three dresses. Tilt the hat by landing off center. Pull it low, let the flowers pop, lift it and brush the wild hair flat. | Browser tests cover selection, flower burst, handoff, smoothing and saved look. Check the held pose, quick lift and moving mirror on device. |
| Bean | Switch the hat between them. Cover Bean, wait for the peek, then offer the crown. Hand off a bow, glasses or wand. | Browser test offers a crown while Bean hides. Check the timing of the paw, peek and chirp on device. |
| Picnic | Peel six stickers from a touched edge. Reverse a partial peel. Move the cloud, shelter a friend or the cake, then shake the drops off. | Two concurrent simulated touches and a reversed peel tested in Chromium. Check slow and fast release, nearest edge, vinyl highlight, wet ears and the settling curl with real fingers. |
| Role-play | Dress Pip first. Carry Bean in the basket, leave the scene, return and carry him again. Offer cake to either character and take it to the basket to refill. | Carry across reload, feeding and refilling tested. Check overlapping stickers and interrupted touches. |
| Swan lake | Build groups anywhere, hold the picture to peek, join groups and stroke the water. Save separate layouts for 6, 12 and 24 pieces. | Automated solves, reload and independent reset tested. The solver moves a starting group to a repeatable location and raises selected pieces. Check a freehand solve on iPad. |
| Coloring | Pip and Bean page, personal tabs, saved layers, undo, blank canvas, stickers, pencil, crayon, glitter and gallery puzzle. Home preserves a drawing in progress. Pages and Done return to the picker. | The desktop demo has a single sample. Run the native tests and use copies of existing drawings before updating a device. Check that erasing, canceling a pinch and reopening do not alter unrelated drawings. |
| Sound | Shared mute, adhesive crackles in both directions, cloth, three pops, mew, wood knock, pencil and crayon friction. | Sounds are synthesized or use existing assets. An actual reusable-sticker recording and an on-device listening comparison are outstanding. |
| Travel | Launch offline, mute, lock while holding an object, resume, rotate between landscape sides and relaunch. | Physical iPad check remains open. Check responsiveness with two hands, frame pacing, audio interruptions and the iPhone safe area. |
| Playtest | Let her choose a picture. Watch which joke she repeats and which object she expects to work differently. | Family playtest remains open. Record observations outside the game. |

## Second playtest

- Use the unicorn button to open three sticker sheets. Try the fairy gem on a pet, put the sun over the cloud, and attach a balloon or crown to a character. Switch between the picnic and indoor party. Reset should affect only the current scene.
- Use the flower button to dye and decorate each dress separately. Draw a string of pearls and brush on flowers, hearts or stars. Wear the result and check the picnic.
- Choose a picture with the landscape button. Check the five illustrations and up to eight latest saved drawings. The three puzzle sizes save independently for each picture. Gallery thumbnails are read-only.
- Coloring opens with the controls at the side. The down arrow hides the palette, the palette brings it back, and the ellipsis restores the full toolbar.

## Release path

The branch `glimmie/ios-book` builds the unsigned application on push. It leaves the public release and Feather feed unchanged. The [branch runs](https://github.com/Rico-Rodriguez/Glimmie/actions/workflows/build-ipa.yml?query=branch%3Aglimmie%2Fios-book) are the source of truth for Apple build status. Match the run to the commit before installing.

1. Chromium and WebKit run the portable interactions. Chromium also exercises two simultaneous touch pointers.
2. The iPad Simulator runs XCTest, including the bundled WKWebView and the transition to native Coloring.
3. The artwork job renders personal pages, then Xcode builds for generic iOS devices. Before zipping, the bundle check verifies the executable, book assets, fonts, Coloring artwork, named Pip and Bean page and generated personal pages.
4. Use the **Glimmie-ipa** artifact from a successful run. Extract **Glimmie.ipa** and sign using the usual sideloading tool. Back up existing artwork before testing over an existing installation. Keeping the same bundle ID alone cannot guarantee preservation across different signing identities.

The workflow does not distribute the branch build to other users automatically. The legacy source remains available outside the app target.
