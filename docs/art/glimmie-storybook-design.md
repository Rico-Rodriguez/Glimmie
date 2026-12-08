# Glimmie — Unified Storybook Design Language

The [interactive design study](glimmie-storybook-redesign.html) pairs Glimmie screenshots with illustrated concepts. All 13 games share a chapter palette. Four game scenes, the home drawer, sticker book and treasure shop show how the palette works at screen scale.

---

## 1. Core Shift: From Candy Pastel to Sunlit Storybook

| Dimension | Current Glimmie | Unified Storybook Language |
|---|---|---|
| **Paper & Ink** | Cool pink-lilac cream (`#FFF7F2`), dark plum ink (`#5B3A68`) | Warm uncoated paper (`#FDF8EE`), oat linen (`#F4EBD9`), sunlit story navy (`#2E4057`) & cocoa slate (`#5B534C`) |
| **Color Palette** | High-saturation candy pinks (`#FF8FB8`), lilac (`#C9B6FF`), lime (`#A8E07A`) | Sun-baked Australian pastels & mid-tones: Heeler Sky (`#74B3E0`), Honey Apricot (`#F2A45A`), Eucalyptus Sage (`#8CB88E`), Buttercup (`#F4CF65`), Terracotta Rose (`#E2857E`) |
| **Illustration Craft** | Plum/purple outlines (`#4A2C40`), multi-bubble anime eyes, glossy white tubes | Clean flat geometric silhouettes, **two-plane tonal shading** (lit face + soft shade plane), simplified expressive oval eyes, **zero black ink** |
| **Print-Book Surfaces** | Uniform pastel polka grid & bright white pill chrome | Airy margins, 6–9% tone-on-tone wallpaper motifs (dots, stars, gum leaves, awnings), warm honey-oak wood grain, solid card ledges |
| **Elevation & Depth** | Soft blurry drop shadows (`shadow(radius: 6...12)`) | Crisp solid paper ledges (`0 4pt 0`) and soft grounded elliptical floor shadows |

---

## 2. SwiftUI `Theme` Color & Surface Tokens

Proposed tokens for [`Theme.swift`](../../App/Sources/Shared/Theme.swift):

```swift
enum StorybookTheme {
    // Paper, Timber & Ink
    static let paperCream    = Color(hex: 0xFDF8EE)
    static let oatLinen      = Color(hex: 0xF4EBD9)
    static let sunlitSand    = Color(hex: 0xE6D7BC)
    static let ledgeSand     = Color(hex: 0xD8C5A3)
    static let warmTimber    = Color(hex: 0xC9A47A)
    static let timberShade   = Color(hex: 0xA8825A)
    static let storyNavy     = Color(hex: 0x2E4057)
    static let cocoaSlate    = Color(hex: 0x5B534C)

    // Hero Pastels & Mid-Tones (Base / Wash / Shade)
    static let heelerSky     = Color(hex: 0x74B3E0)
    static let skyWash       = Color(hex: 0xDCEEFB)
    static let skyShade      = Color(hex: 0x4E8EC0)

    static let honeyApricot  = Color(hex: 0xF2A45A)
    static let apricotWash   = Color(hex: 0xFCE8D2)
    static let apricotShade  = Color(hex: 0xD6833A)

    static let buttercup     = Color(hex: 0xF4CF65)
    static let buttercupWash = Color(hex: 0xFDF2CC)
    static let buttercupShade = Color(hex: 0xD9AE3B)

    static let eucalyptus    = Color(hex: 0x8CB88E)
    static let eucalyptusWash = Color(hex: 0xDDF0DE)
    static let eucalyptusShade = Color(hex: 0x67946A)

    static let verandaMint   = Color(hex: 0x8EC7BA)
    static let mintWash      = Color(hex: 0xDCF2EC)
    static let mintShade     = Color(hex: 0x66A395)

    static let peachBlossom  = Color(hex: 0xF3B397)
    static let peachWash     = Color(hex: 0xFCE5DA)
    static let peachShade    = Color(hex: 0xD78F71)

    static let terracotta    = Color(hex: 0xE2857E)
    static let terracottaWash = Color(hex: 0xF9DCD9)
    static let terracottaShade = Color(hex: 0xC2655E)

    static let periwinkle    = Color(hex: 0x8E9ED6)
    static let periwinkleWash = Color(hex: 0xE3E8F8)
    static let periwinkleShade = Color(hex: 0x6B7BB5)

    static let dustyBerry    = Color(hex: 0xD4829C)
    static let berryWash     = Color(hex: 0xF6DEE6)
    static let berryShade    = Color(hex: 0xB2607A)
}
```

### Tactile Paper-Ledge Chrome Rule
Replace blurry floating shadows in [`GameChrome.swift`](../../App/Sources/Shared/GameChrome.swift) (`HomeButton`, `GameTrayCard`, `GameDockTile`, `ProtectedResetButton`) and [`DrawerView.swift`](../../App/Sources/Drawer/DrawerView.swift) (`GameTile`) with crisp solid ledges:
- **Container**: `#FDF8EE` fill, `#E6D7BC` stroke (`2.5–3pt`), solid drop shadow `radius: 0, x: 0, y: 4` in `#D8C5A3` (or the button's darkened shade plane).
- **Pressed (`Squish`)**: Scale `0.93` + vertical press offset `+2pt` (`ledge` shrinks cleanly under the finger).
- **Selected (`GameDockTile`)**: `heelerSky` wash (`#DCEEFB`) + `skyShade` border (`#4E8EC0`) instead of hot neon pink.

---

## 3. Harmonized 13-Game Chapter Palette

Every entry in [`GameRegistry.swift`](../../App/Sources/Drawer/GameRegistry.swift) becomes a distinct storybook chapter sharing consistent warmth and tonal brightness:

| Game (`id`) | Current `tint` | Storybook `tint` | Storybook Wash | Chapter Feel |
|---|---|---|---|---|
| **Dress Up** (`dressup`) | `#FF9EC0` | `#F3B397` (Peach Blossom) | `#FCE5DA` | Sunlit Queenslander bedroom |
| **Coloring** (`coloring`) | `#FFE07D` | `#F4CF65` (Buttercup) | `#FDF2CC` | Timber palette & paper craft |
| **Pet Vet** (`petvet`) | `#9FE3CF` | `#8EC7BA` (Veranda Mint) | `#DCF2EC` | Calm eucalyptus animal nook |
| **Bakery** (`bakery`) | `#FFC09F` | `#F2A45A` (Honey Apricot) | `#FCE8D2` | Corner timber bakehouse |
| **Ice Cream** (`icecream`) | `#9CCBFF` | `#74B3E0` (Heeler Sky) | `#DCEEFB` | Breezy seaside parlor |
| **Pizza** (`pizza`) | `#FFB26B` | `#E2857E` (Terracotta Rose) | `#F9DCD9` | Warm terracotta wood-fire oven |
| **Garden** (`garden`) | `#A8E07A` | `#8CB88E` (Eucalyptus Sage) | `#DDF0DE` | Botanical backyard beds |
| **Bubble Spa** (`spa`) | `#9CDCF2` | `#74B3E0` (Heeler Sky) | `#DCEEFB` | Pastel clawfoot bath |
| **Aquarium** (`aquarium`) | `#7FD3F2` | `#8EC7BA` (Veranda Mint) | `#DCF2EC` | Sun-dappled reef console |
| **Potions** (`potionlab`) | `#C9A6FF` | `#8E9ED6` (Periwinkle) | `#E3E8F8` | Moonlit twilight apothecary |
| **Salon** (`salon`) | `#E6AEF8` | `#D4829C` (Dusty Berry) | `#F6DEE6` | Warm timber vanity mirror |
| **Tidy Up** (`tidy`) | `#AEBFFF` | `#C9A47A` (Warm Timber) | `#F4EBD9` | Kraft unpacking box & oak shelves |
| **Fairies** (`fairies`) | `#FFA6D6` | `#D4829C` (Dusty Berry) | `#F6DEE6` | Jewel compact & tea garden |

---

## 4. Illustration, Typography & Print-Book Craft

1. **Zero Black Ink & Two-Plane Shading**:
   - In [`StorybookArt`](../../App/Sources/Shared/GameChrome.swift), [`colors.py`](../../tools/dressup/colors.py), and [`base.py`](../../tools/petvet/base.py), replace cool purple `INK = '#4A2C40'` (`0.86, 0.78, 0.90` shade multipliers) with warm sunlit ink (`#2E4057` / warm cocoa `#5B534C`) and warm tonal shading (`(0.92, 0.87, 0.80)` so sunlit surfaces shade gently toward warm ochre/umber rather than cold violet).
   - Remove tube gloss highlights and oversized multi-bubble anime eye glints in `tools/dressup/` in favor of simplified expressive oval eyes (`#2E4057`) with a single crisp `#FDF8EE` catch-dot.
2. **Cozy Environmental Depth**:
   - Frame indoor worlds (`Dress Up`, `Bakery`, `Pet Vet`, `Tidy Up`, `Aquarium`) with vertical tongue-and-groove walls, honey-oak floors, tall sunlit windows revealing layered sage hills/gum trees, and subtle diagonal afternoon sunbeams.
3. **Typography & Non-Reader Rule**:
   - Display headings (`Glimmie`, chapter titles): heavy rounded display (`Fredoka` / `.rounded` heavy) in `storyNavy`.
   - Handwritten bookplate accents (`Patrick Hand` / warm editorial captions) only in parent-facing or decorative chapter headers (`StickerBookView`, `DrawerView`).
   - Gameplay stays **100% pictorial**—zero reading required anywhere.
4. **Hardcover `StickerBookView` & `TreasureShopView`**:
   - Restyle [`StickerBookView`](../../App/Sources/Shared/StickerBook.swift) as a two-page open picture book with a timber cover edge, central spine gutter shadow, ribbon bookmark tabs, and soft oat-tinted silhouette cutouts.

   - The Treasure Shop uses six arched display spaces, a coin ticket on each item and a miniature game illustration on each shelf.

---

## 5. Proposed SwiftUI migration

1. **Phase 1 — Shared Tokens & Chrome**: Update [`Theme.swift`](../../App/Sources/Shared/Theme.swift), [`GameChrome.swift`](../../App/Sources/Shared/GameChrome.swift), and [`Coins.swift`](../../App/Sources/Shared/Coins.swift) (`CoinIcon`, `CoinCounter`) so every button, tray, and wish bubble adopts the warm cream/sand/ledger look instantly.
2. **Phase 2 — Home Drawer, Sticker Book & Shop**: Update [`DrawerView.swift`](../../App/Sources/Drawer/DrawerView.swift), [`GameRegistry.swift`](../../App/Sources/Drawer/GameRegistry.swift), [`StickerBook.swift`](../../App/Sources/Shared/StickerBook.swift), and [`TreasureShop.swift`](../../App/Sources/Shared/TreasureShop.swift). Keep all save keys (`id`) untouched.
3. **Phase 3 — Python Vector Generators & App Icon**: Update [`colors.py`](../../tools/dressup/colors.py), [`base.py`](../../tools/petvet/base.py), [`tools/bakery/build.py`](../../tools/bakery/build.py), and [`make_icon.py`](../../tools/make_icon.py), then rebuild `dressup.json`, `petvet.json`, `bakery.json`, and `icon-1024.png`.
4. **Phase 4 — Per-Game World Depth**: Enrich each game's backdrop Canvas (`DressUp`, `Bakery`, `PetVet`, `Aquarium`, `Garden`, `Spa`, `Pizza`, `Tidy`, `Fairies`, `Salon`, `PotionLab`) with Queenslander window depth, subtle endpaper patterns, and sunbeams.
