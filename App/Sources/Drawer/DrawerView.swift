import SwiftUI

/// The home screen: a toy drawer with one big tile per game, laid out in rows and columns.
struct DrawerView: View {
    let open: (String) -> Void
    @ObservedObject private var coins = Coins.shared
    @ObservedObject private var book = StickerBook.shared
    @ObservedObject private var sound = Sound.shared
    @State private var bookOpen = false
    @State private var shop = DrawerView.launchShop

    var body: some View {
        ZStack {
            DrawerBackground()
            VStack(spacing: 0) {
                HStack(spacing: 16) {
                    SoundMuteButton(muted: sound.muted) {
                        sound.toggleMuted()
                    }
                    Spacer()
                    Title()
                    Spacer()
                    HStack(spacing: 16) {
                        TreasureShopButton(hasAffordable: coins.hasAffordableUnbought()) {
                            withAnimation(.easeOut(duration: 0.2)) { shop = true }
                        }
                        if !StickerBook.pages.isEmpty {
                            StickerBookButton(size: 64) { withAnimation(.easeOut(duration: 0.2)) { bookOpen = true } }
                        }
                    }
                }
                .padding(.horizontal, DrawerLayout.sidePadding)
                .padding(.top, 12)
                .padding(.bottom, 6)

                GeometryReader { geo in
                    let layout = DrawerLayout.best(count: GameRegistry.all.count, in: geo.size)
                    let gameRows = DrawerLayout.split(GameRegistry.all, columns: layout.columns)
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: DrawerLayout.rowSpacing) {
                            ForEach(Array(gameRows.enumerated()), id: \.offset) { _, row in
                                HStack(spacing: DrawerLayout.columnSpacing) {
                                    ForEach(row) { game in
                                        GameTile(
                                            game: game,
                                            size: layout.tile,
                                            hasNewSticker: book.hasUnseen(game: game.id),
                                            hasNewTreasure: coins.hasUnseenTreasure(game: game.id),
                                            isStickerComplete: !game.stickers.isEmpty && book.isPageComplete(game: game.id, stickers: game.stickers)
                                        ) {
                                            Sound.shared.play(.pop)
                                            Sound.shared.tap()
                                            open(game.id)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.vertical, DrawerLayout.verticalPadding)
                        .frame(width: geo.size.width)
                        .frame(minHeight: geo.size.height)
                    }
                    .bounceOnlyWhenScrolling()
                }
            }
            if bookOpen {
                StickerBookView(onOpenGame: open) { withAnimation(.easeOut(duration: 0.2)) { bookOpen = false } }
                    .transition(.opacity)
                    .zIndex(2)
            }
            if shop {
                TreasureShopView(onOpenGame: open) { withAnimation(.easeOut(duration: 0.2)) { shop = false } }
                    .transition(.opacity)
                    .zIndex(3)
            }
        }
    }

    /// `-treasureShop` on launch opens the treasure shop (for screenshots).
    static var launchShop: Bool { ProcessInfo.processInfo.arguments.contains("-treasureShop") }
}

/// Picks how many columns the drawer grid uses and how big each tile is.
/// Every game should be on screen at once, like a table of tiles: it picks the biggest tiles that
/// show them all without scrolling. Only when there are so many games that the tiles would get too
/// small to tap does the grid scroll up and down.
struct DrawerLayout: Equatable {
    let columns: Int
    let tile: CGFloat

    static let columnSpacing: CGFloat = 24
    static let rowSpacing: CGFloat = 16
    static let sidePadding: CGFloat = 32
    static let verticalPadding: CGFloat = 12
    /// Room under each tile for its name.
    static let labelHeight: CGFloat = 40
    static let maxTile: CGFloat = 260
    /// Smallest tile we accept to fit everything on one screen.
    static let minFitTile: CGFloat = 140
    /// Tile size to aim for once the grid has to scroll.
    static let scrollTile: CGFloat = 160

    static func tileWidth(columns: Int, width: CGFloat) -> CGFloat {
        (width - sidePadding * 2 - columnSpacing * CGFloat(columns - 1)) / CGFloat(columns)
    }

    static func best(count: Int, in size: CGSize) -> DrawerLayout {
        let n = max(1, count)
        var bestFit: DrawerLayout?
        for cols in 1...n {
            let rows = (n + cols - 1) / cols
            let byHeight = (size.height - verticalPadding * 2 - rowSpacing * CGFloat(rows - 1)) / CGFloat(rows) - labelHeight
            let tile = min(tileWidth(columns: cols, width: size.width), byHeight, maxTile)
            if tile >= minFitTile, tile > (bestFit?.tile ?? 0) {
                bestFit = DrawerLayout(columns: cols, tile: tile)
            }
        }
        if let bestFit { return bestFit }
        // Too many to fit: the most columns that keep tiles at least `scrollTile` wide.
        var cols = 1
        while cols < n, tileWidth(columns: cols + 1, width: size.width) >= scrollTile { cols += 1 }
        let tile = max(120, min(tileWidth(columns: cols, width: size.width), maxTile))
        return DrawerLayout(columns: cols, tile: tile)
    }

    /// Splits `count` tiles into balanced rows of at most `columns` tiles, keeping fuller rows on top.
    static func rows(count: Int, columns: Int) -> [Int] {
        guard count > 0 else { return [] }
        let cols = max(1, columns)
        let rowCount = (count + cols - 1) / cols
        let base = count / rowCount
        let extra = count % rowCount
        return (0..<rowCount).map { $0 < extra ? base + 1 : base }
    }

    static func split<T>(_ items: [T], columns: Int) -> [[T]] {
        let counts = rows(count: items.count, columns: columns)
        var result: [[T]] = []
        result.reserveCapacity(counts.count)
        var index = 0
        for rowCount in counts {
            result.append(Array(items[index..<(index + rowCount)]))
            index += rowCount
        }
        return result
    }
}

private extension View {
    @ViewBuilder func bounceOnlyWhenScrolling() -> some View {
        if #available(iOS 16.4, *) {
            scrollBounceBehavior(.basedOnSize)
        } else {
            self
        }
    }
}

private struct SoundMuteButton: View {
    let muted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Theme.cream)
                Image(systemName: muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(muted ? Theme.cocoa.opacity(0.45) : Theme.skyShade)
            }
            .frame(width: 64, height: 64)
            .overlay(Circle().stroke(Theme.blush, lineWidth: 3.5))
            .paperLedge(depth: 4)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(muted ? "Unmute Sound" : "Mute Sound")
    }
}

private struct TreasureShopButton: View {
    var hasAffordable: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            Sound.shared.play(.coin, volume: 0.6)
            Sound.shared.tap()
            action()
        } label: {
            HStack(spacing: -14) {
                CoinCounter(height: 64)
                ZStack {
                    Circle()
                        .fill(Theme.pink)
                    Image(systemName: "gift.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Theme.cream)
                }
                .frame(width: 44, height: 44)
                .overlay(Circle().stroke(Theme.cream, lineWidth: 3.5))
                .overlay(alignment: .topTrailing) {
                    if hasAffordable {
                        Circle()
                            .fill(Theme.lemon)
                            .frame(width: 16, height: 16)
                            .overlay(
                                Image(systemName: "sparkle")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(Theme.cream)
                            )
                            .overlay(Circle().stroke(Theme.cream, lineWidth: 2))
                            .offset(x: 4, y: -4)
                    }
                }
                .paperLedge(Theme.pinkShade, depth: 3)
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel("Treasure Shop")
    }
}

private struct Title: View {
    var body: some View {
        HStack(spacing: 14) {
            TitleOrnament(flip: false)
            Text("Glimmie")
                .foregroundStyle(Theme.ink)
            TitleOrnament(flip: true)
        }
        .font(.system(size: 42, weight: .heavy, design: .rounded))
        .shadow(color: Theme.blush, radius: 0, x: 0, y: 3)
    }
}

private struct TitleOrnament: View {
    let flip: Bool

    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            if flip {
                g.translateBy(x: size.width, y: 0)
                g.scaleBy(x: -1, y: 1)
            }
            StorybookArt.sparkle(g, at: CGPoint(x: size.width * 0.54, y: size.height * 0.56), radius: size.width * 0.36, color: Theme.lemon)
            var leaf = Path()
            leaf.move(to: CGPoint(x: size.width * 0.24, y: size.height * 0.30))
            leaf.addQuadCurve(to: CGPoint(x: size.width * 0.14, y: size.height * 0.10), control: CGPoint(x: size.width * 0.08, y: size.height * 0.22))
            leaf.addQuadCurve(to: CGPoint(x: size.width * 0.34, y: size.height * 0.18), control: CGPoint(x: size.width * 0.28, y: size.height * 0.08))
            leaf.addQuadCurve(to: CGPoint(x: size.width * 0.24, y: size.height * 0.30), control: CGPoint(x: size.width * 0.32, y: size.height * 0.26))
            leaf.closeSubpath()
            g.fill(leaf, with: .color(Theme.eucalyptus))
        }
        .frame(width: 34, height: 34)
    }
}

private struct GameTile: View {
    let game: GameEntry
    /// Width and height of the square picture, in points.
    let size: CGFloat
    var hasNewSticker: Bool = false
    var hasNewTreasure: Bool = false
    var isStickerComplete: Bool = false
    let tap: () -> Void

    /// Game icons are drawn for a 300 pt tile, so the picture is built at that size and scaled.
    private static let designSize: CGFloat = 300

    var body: some View {
        Button(action: tap) {
            VStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 56, style: .continuous)
                        .fill(Theme.cream)
                    ZStack {
                        RoundedRectangle(cornerRadius: 42, style: .continuous)
                            .fill(game.tint)
                        RoundedRectangle(cornerRadius: 42, style: .continuous)
                            .fill(LinearGradient(colors: [Theme.cream.opacity(0.45), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
                        game.icon()
                            .padding(22)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 42, style: .continuous))
                    .padding(16)
                }
                .frame(width: Self.designSize, height: Self.designSize)
                .clipShape(RoundedRectangle(cornerRadius: 56, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 56, style: .continuous).stroke(Theme.blush, lineWidth: 7))
                .scaleEffect(size / Self.designSize)
                .frame(width: size, height: size)
                .paperLedge(depth: 6)
                .overlay(alignment: .topTrailing) {
                    if hasNewSticker {
                        ZStack {
                            Circle().fill(Theme.lilac)
                            Image(systemName: "star.fill")
                                .font(.system(size: 16, weight: .black))
                                .foregroundStyle(Theme.lemon)
                        }
                        .frame(width: 34, height: 34)
                        .overlay(Circle().stroke(Theme.cream, lineWidth: 3))
                        .paperLedge(Theme.lilacShade, depth: 3)
                        .offset(x: 6, y: -6)
                    } else if isStickerComplete {
                        ZStack {
                            Circle().fill(Theme.lemonWash)
                            Image(systemName: "crown.fill")
                                .font(.system(size: 15, weight: .black))
                                .foregroundStyle(Theme.lemonShade)
                        }
                        .frame(width: 32, height: 32)
                        .overlay(Circle().stroke(Theme.cream, lineWidth: 3))
                        .paperLedge(depth: 3)
                        .offset(x: 6, y: -6)
                    }
                }
                .overlay(alignment: .topLeading) {
                    if hasNewTreasure {
                        ZStack {
                            Circle().fill(Theme.pink)
                            Image(systemName: "gift.fill")
                                .font(.system(size: 15, weight: .black))
                                .foregroundStyle(Theme.cream)
                        }
                        .frame(width: 34, height: 34)
                        .overlay(Circle().stroke(Theme.cream, lineWidth: 3))
                        .paperLedge(Theme.pinkShade, depth: 3)
                        .offset(x: -6, y: -6)
                    }
                }

                Text(game.title)
                    .font(.system(size: min(28, max(20, size * 0.12)), weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: size + DrawerLayout.columnSpacing - 4)
                    .frame(width: size)
            }
        }
        .buttonStyle(Squish())
    }
}

/// Warm uncoated storybook paper with sunlit sky wash and subtle endpaper stars, leaves and polka dots.
struct DrawerBackground: View {
    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.cream))
            ctx.fill(
                Path(CGRect(x: 0, y: 0, width: size.width, height: size.height * 0.55)),
                with: .linearGradient(
                    Gradient(colors: [Theme.skyWash.opacity(0.62), Theme.cream.opacity(0)]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: 0, y: size.height * 0.55)
                )
            )
            var sunbeam = Path()
            sunbeam.move(to: CGPoint(x: size.width * 0.10, y: 0))
            sunbeam.addLine(to: CGPoint(x: size.width * 0.40, y: 0))
            sunbeam.addLine(to: CGPoint(x: size.width * 0.75, y: size.height))
            sunbeam.addLine(to: CGPoint(x: size.width * 0.40, y: size.height))
            sunbeam.closeSubpath()
            ctx.fill(sunbeam, with: .color(Color(hex: 0xFFFDF5, alpha: 0.42)))

            let step: CGFloat = 94
            var row = 0
            var y: CGFloat = 26
            while y < size.height + step {
                var x: CGFloat = row % 2 == 0 ? 28 : 28 + step * 0.5
                var i = row
                while x < size.width + step {
                    switch i % 4 {
                    case 0:
                        let r: CGFloat = 5.5
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                 with: .color(Theme.blush.opacity(0.55)))
                    case 1:
                        StorybookArt.sparkle(ctx, at: CGPoint(x: x, y: y), radius: 8, color: Theme.lemon, opacity: 0.36)
                    case 2:
                        var leaf = Path()
                        leaf.move(to: CGPoint(x: x - 6, y: y + 4))
                        leaf.addQuadCurve(to: CGPoint(x: x + 8, y: y - 6), control: CGPoint(x: x - 4, y: y - 7))
                        leaf.addQuadCurve(to: CGPoint(x: x - 6, y: y + 4), control: CGPoint(x: x + 6, y: y + 7))
                        leaf.closeSubpath()
                        ctx.fill(leaf, with: .color(Theme.eucalyptusWash.opacity(0.88)))
                    default:
                        let r: CGFloat = 4.5
                        ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                 with: .color(Theme.skyWash.opacity(0.9)))
                    }
                    x += step
                    i += 1
                }
                y += step * 0.86
                row += 1
            }
        }
        .ignoresSafeArea()
    }
}
