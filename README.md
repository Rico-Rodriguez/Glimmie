# Glimmie • Pip & Bean

An illustrated activity book for landscape iPad and iPhone, iOS 16 or later. Tap a picture to start. The open book returns home. The speaker setting follows you into Coloring.

## Sideload build

[Build-Glimmie.cmd](Build-Glimmie.cmd) runs from the Windows checkout of `glimmie/ios-book`. It pushes that branch to Rico-Rodriguez/Glimmie, follows its GitHub Actions run with GitHub CLI and downloads the successful unsigned IPA to `build/ios-<run ID>`. Git must have write access to the repository and its workflow. Without a signed-in GitHub CLI it opens the Actions page after the push. The build branch leaves main and the Feather feed alone.

See the [activity book acceptance record](docs/activity-book.md) for tested interactions, device checks and remaining work.

## Things to try

- **Dressing room** — Pull the floppy hat down over Pip's eyes. Leave it there for a beat, then hand it to Bean. Try the mirror and pass the wand between them.
- **Picnic** — Pick up the cloud with one hand and move the umbrella with the other. Tuck Bean in the basket, carry him around, offer a bite of cake, and bring the cake to the basket for more.
- **Swan lake** — Pick 6, 12, or 24 pieces. Matching edges join anywhere. Move connected pieces together and hold the picture button for a peek. Each size has its own save.
- **Coloring** — Open the existing SwiftUI coloring book, gallery, custom tabs and drawing tools. The bonus stamp set and rainbow brush are available immediately.

The round arrow resets the current activity. Tap it again while yellow to undo, before making another change or leaving the page.

## Run a portable preview

With Python 3.10 or later, run the following from the repository root.

```sh
python3 tools/book-preview/pack.py Glimmie-Play.html
```

Open the resulting file in a browser. Everything is embedded. The preview shares the three new activities with iOS and uses a one-page tap-to-fill sample for Coloring. Browser saves depend on local storage for that file. They are separate from device saves.

For the interaction tests, install Playwright and its Chromium build. Set `BOOK_BROWSER=chrome` to use installed Chrome instead.

```sh
python3 -m pip install playwright
python3 -m playwright install chromium
python3 tools/book-preview/test.py
```

## Build the iOS app

On a Mac with Xcode, an iOS Simulator runtime and Homebrew, start at the project root. Run the Python commands in a virtual environment.

```sh
brew install xcodegen cairo
python3 -m pip install cairosvg pillow numpy scipy pyoxipng==9.1.1
python3 tools/build_my_pages.py
xcodegen generate
open Glimmie.xcodeproj
```

The page builder prepares personal tabs from `art/coloring/mine`, including the new Pip and Bean drawing. Select the Glimmie scheme and an iPad simulator. Run the app and use Product → Test to exercise Coloring, bundle lookups and save validation. Device builds need signing. Regenerate the project after changes to `project.yml`.

Before distributing, run on a physical iPad with airplane mode on. Try two-finger sticker play and the peel sound. Switch into Coloring, draw and reopen a gallery page. Background the app, relaunch and check the outfit, picnic, puzzle and mute setting. Verify a preexisting gallery on a test device with a backup.

## Project layout

- `App/Sources/ActivityBook/GlimmieApp.swift` hosts the bundled book in WKWebView and switches to the native Coloring view. The handler accepts save, mute and Coloring messages. The book loads local files only.
- `App/Resources/ActivityBook/` holds the illustrations, SVG characters, animation, Web Audio effects, touch handling and jigsaw. The new activities save a small versioned snapshot in UserDefaults. Coloring retains its existing gallery directory and app identifier.
- `project.yml` selects the app and test sources. The old drawer, games, shop and reward code remain available in the repository for recovery. They are outside the activity book target. Earlier project notes describe the old drawer.
