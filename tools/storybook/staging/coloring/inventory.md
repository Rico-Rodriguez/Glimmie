# Coloring stickers/tools repo inventory — verified Dec 12, 2026

Read-only against `origin/main`
`7a6ed2c1fe7a8020e479b58a9e4df8aa6088c891` (v1.0.399) via SSH
mothership-wsl. Re-verify against your branch base before pinning; if a
value here disagrees with the code, the code wins and the converter must
fail loudly, not silently pick one.

**HARD SCOPE: stickers + tools only. The 279 coloring pages
(`App/Resources/Games/Coloring/*.webp`, `pages.json`, `mypages.json`,
catalog/line-art pipeline) are EXCLUDED pending Rico's restyle-or-keep
decision — do not touch, restyle, rename, or regenerate any page.**

## Sources

| File | Lines | Role |
|---|---|---|
| `App/Sources/Games/Coloring/ColoringStickers.swift` | 1114 | `ColoringVectorSticker` (26), sticker painters (100x100) |
| `App/Sources/Games/Coloring/ColoringToolIcons.swift` | 650 | tool icon painters (bucket/marker/crayon/...) |
| `App/Sources/Games/Coloring/Studio.swift` | 774 | `ColoringTool` (10), `ColoringStudio` state |
| `App/Sources/Games/Coloring/StudioView.swift` | 760 | studio UI, tool column, sticker tray |
| `App/Sources/Games/Coloring/Paper.swift` | 545 | `PaintBrush` (8), `ColoringStampShape` (4), 1600x1200 paper |
| `App/Sources/Games/Coloring/ColoringFinds.swift` | 345 | `ColoringFind` (6), sticker-book stickers |
| `App/Sources/Games/Coloring/Catalog.swift` | 76 | catalog/palette/sticker availability (pages — read-only) |
| `App/Sources/Games/Coloring/Gallery.swift` | 348 | `ColoringGallery` (`gameID = "coloring"`), gallery.json |
| `Tests/ColoringTests.swift` | 774 | existing tests — must pass unmodified |
| `Tests/ColoringPuzzleTests.swift` | 40 | existing tests — must pass unmodified |

Other Coloring sources (Brushes, ColoringGame, ColoringIllustrations,
ColoringPuzzle(+View), CustomPages, GrownUp, Mixing, Zoom) are out of
scope except minimal call-site wiring. Sounds: 4 `.wav`.

## Enums (repo-exact order)

- `ColoringVectorSticker` (26): unicorn, rainbow, star, heart, crown,
  sparkle, butterfly, flower, sun, moon, cloud, bow, kitty, bunny,
  puppy, paw, diamond, magicWand, cupcake, strawberry, lollipop,
  iceCream, balloon, musicNote, hanbokRibbon, fairyGem
  (last two = bonus treasure, `coloring/starStamp` /
  `coloring/rainbowBrush` treasure ids; availability via
  `ColoringStickers.available` + Coins ownership — unchanged)
- `ColoringTool` (10): fill, marker, crayon, pencil, paint, glitter,
  rainbow, stamps, eraser, stickers (SF Symbol `icon` names stay as
  fallback metadata; flat art replaces the drawn icon surface)
- `PaintBrush` (8): marker, crayon, pencil, paint, glitter, rainbow,
  stamps, eraser
- `ColoringStampShape` (4): heart, star, sparkle, cycle
- `ColoringFind` (6): firstMasterpiece, glitterArtist, rainbowPainter,
  colorMixer, stickerStar, watercolorDream (100x100 centered)
- `ColoringPalette.colors`: 24 PaintColors (player state — unchanged,
  including near-black/white entries; they are chosen colors, not ink)

## Geometry

- Stickers: 100x100 design square (-50...50), die-cut border in code,
  tray cells 58pt, placed baseSize 150 paper-px on 1600x1200 paper,
  scale 0.35-4, rotate in pi/8 steps (pin exact values from
  `ColoringStickers.swift` / StudioView)
- Tools: 62pt dock tile, icon pad 5, 100x100 design square (pin from
  `ColoringToolIcons.swift` / StudioView)
- Stamp impressions: heart/star/sparkle code shapes, tinted to selected
  PaintColor at stamp time
- Backdrop plate: buttercup 1536x1152, scale-to-fill 1024x834, center
  clear for paper; tool column left, tray right (only if the studio
  backdrop surface is wired — see brief; never behind the paper itself)

## Save / persistence (do not change)

Game id `coloring`. Gallery `gallery.json` via `GameStorage`
(`[ColoringArtwork]`), custom pages under
`GameStorage.folder("coloring")/custom/`, placed stickers persist inside
artwork/paper state. Do not add, rename, or migrate any keys/files;
old galleries/artwork must load byte-identical in behavior.
