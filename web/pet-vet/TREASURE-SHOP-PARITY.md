# Treasure Shop • web port
Source: Treasures.swift, TreasureShop.swift, Coins.swift. The build derives 30 play-coin item IDs, destinations and prices from the native catalog, omitting the excluded room. It checks for duplicate IDs or changed counts. Native Storybook art is rasterized via Sharp; composite thumbnails substitute for some procedural Swift draws. Six shared sound clips are bundled. No real money, external checkout or ad links.

| Feature | Implemented | Verification boundary |
| --- | --- | --- |
| Shelf | Filter by room and ownership; four offers per page; first affordable, then unaffordable, then owned. Persist shelf and page. Tap for a separate preview; confirm affordable purchases. | Additional preview is intentional for young players. Not a pixel copy of the three-column native scroll. |
| Ownership | Calls RealApi.purchase to atomically debit and record exact SKU, rechecks api.owns, shows a check and a direct Play button. No debit or negative balance for unmet price. | Destination rooms must implement their own cosmetics; not every downstream extra was individually verified. |
| Regression | tests/real-treasure-shop.spec.js covers zero coins, two actual Potion Lab discovery rewards, an 8-coin pizza cutter, reload and destination. | Chromium touch emulation is not physical iPad verification. |
