import SwiftUI

enum DrawerFocus: Hashable {
    case book, shop, chapter(String)
}

/// The home screen: a toy drawer with one big tile per game, laid out in rows and columns.
struct DrawerView: View {
    var returningTo: String? = nil
    let open: (String) -> Void
    @AccessibilityFocusState private var selection: DrawerFocus?
    @ObservedObject private var coins = Coins.shared
    @ObservedObject private var book = StickerBook.shared
    @ObservedObject private var sound = Sound.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bookOpen = false
    @AppStorage("drawer.recentInScopeChapter") private var recentChapter = ""
    @State private var shop = DrawerView.launchShop

    var body: some View {
        ZStack {
            DrawerBackground().accessibilityHidden(true)
            VStack(spacing: 0) {
                ViewThatFits(in: .horizontal) {
                    header(compact: false).fixedSize(horizontal: true, vertical: false)
                    header(compact: true)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, 6)
                .background(Theme.cream)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Theme.blush).frame(height: 2).allowsHitTesting(false)
                }

                GeometryReader { geo in
                    let layout = DrawerLayout.best(count: GameRegistry.drawerEntries.count, in: geo.size)
                    let gameRows = DrawerLayout.split(GameRegistry.drawerEntries, columns: layout.columns)
                    let grid = VStack(spacing: layout.rowGap + DrawerLayout.labelHeight) {
                        ForEach(Array(gameRows.enumerated()), id: \.offset) { _, row in
                            HStack(spacing: layout.columnGap) {
                                ForEach(row) { game in
                                    GameTile(
                                        game: game,
                                        size: layout.tile,
                                        hasNewSticker: book.hasUnseen(game: game.id),
                                        hasNewTreasure: coins.hasUnseenTreasure(game: game.id),
                                        isStickerComplete: !game.stickers.isEmpty && book.isPageComplete(game: game.id, stickers: game.stickers)
                                    ) {
                                        playTile(game.id)
                                    }
                                    .id(game.id)
                                    .accessibilityFocused($selection, equals: .chapter(game.id))
                                }
                            }
                        }
                    }
                    .padding(.vertical, layout.verticalInset)
                    .padding(.bottom, DrawerLayout.labelHeight)
                    .frame(width: geo.size.width)
                    .frame(minHeight: geo.size.height)
                    if layout.needsScroll {
                        ScrollViewReader { proxy in
                            ScrollView(.vertical) { grid }
                                .task(id: returningTo) {
                                    guard let chapter = DrawerLayout.stationReturnTarget(returningTo) else { return }
                                    await Task.yield()
                                    guard !Task.isCancelled, !shop, !bookOpen else { return }
                                    proxy.scrollTo(chapter, anchor: .center)
                                    selection = .chapter(chapter)
                                }
                        }
                    } else {
                        grid
                    }
                }
            }
            .accessibilityHidden(bookOpen || shop)
            .allowsHitTesting(!bookOpen && !shop)
            if bookOpen {
                StickerBookView(onOpenGame: launch) { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { bookOpen = false } }
                    .transition(reduceMotion ? .identity : .scale(scale: 0.97))
                    .zIndex(2)
            }
            if shop {
                TreasureShopView(onOpenGame: launch) { withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { shop = false } }
                    .transition(reduceMotion ? .identity : .scale(scale: 0.97))
                    .zIndex(3)
            }
        }
        .onChange(of: bookOpen) { visible in
            if !visible { restoreControl(.book) }
        }
        .onChange(of: shop) { visible in
            if !visible { restoreControl(.shop) }
        }
        .task {
            guard let returningTo, GameRegistry.drawerEntries.contains(where: { $0.id == returningTo }) else { return }
            await Task.yield()
            guard !Task.isCancelled, !shop, !bookOpen else { return }
            selection = .chapter(returningTo)
        }
    }

    private func restoreControl(_ target: DrawerFocus) {
        // Wait for the drawer to be visible to assistive technology again.
        DispatchQueue.main.async {
            guard !shop, !bookOpen else { return }
            selection = target
        }
    }

    private func header(compact: Bool) -> some View {
        HStack(spacing: compact ? 10 : 22) {
            SoundMuteButton(muted: sound.muted) { sound.toggleMuted() }
            if !compact {
                Title().accessibilityAddTraits(.isHeader)
            }
            if let recent = GameRegistry.drawerEntries.first(where: { $0.id == recentChapter }) {
                let size = DrawerLayout.replayTileSize(compact: compact)
                GameTile(game: recent, size: size, hasNewSticker: false, hasNewTreasure: false,
                         isStickerComplete: false) { playTile(recent.id) }
                    .overlay(alignment: .bottomTrailing) {
                        DrawerReplayBadge(diameter: DrawerLayout.replayBadgeDiameter(for: size))
                    }
                    .accessibilityLabel("Play " + recent.title + " again")
                    .accessibilityIdentifier("drawer.recentChapter")
            }
            TreasureShopButton(hasAffordable: coins.hasAffordableUnbought(), compact: compact) {
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { shop = true }
            }
            .accessibilityFocused($selection, equals: .shop)
            .accessibilityValue(DrawerLayout.purseLabel(coins.balance, affordable: coins.hasAffordableUnbought()))
            if !StickerBook.pages.isEmpty {
                StickerBookButton(size: compact ? 52 : 64) {
                    withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { bookOpen = true }
                }
                .accessibilityFocused($selection, equals: .book)
            }
        }
    }

    private func playTile(_ id: String) {
        Sound.shared.play(.pop)
        Sound.shared.tap()
        launch(id)
    }

    private func launch(_ id: String) {
        if id != "coloring" { recentChapter = id }
        open(id)
    }

    /// `-treasureShop` on launch opens the treasure shop (for screenshots).
    static var launchShop: Bool { ProcessInfo.processInfo.arguments.contains("-treasureShop") }
}

/// Picks how many columns the drawer grid uses and how big each tile is.
/// Every game should be on screen at once, like a table of tiles: it picks the biggest tiles that
/// show them all without scrolling. Only when there are so many games that the tiles would get too
/// small to tap does the grid scroll up and down.
struct DrawerLayout: Equatable {
    static func stationReturnTarget(_ chapter: String?) -> String? {
        guard let chapter else { return nil }
        return GameRegistry.drawerEntries.first { $0.id == chapter }?.id
    }

    let columns: Int
    let tile: CGFloat

    var compact = false
    var needsScroll = false
    var columnGap: CGFloat { compact ? 10 : Self.columnSpacing }
    var rowGap: CGFloat { compact ? 5 : Self.rowSpacing }
    var verticalInset: CGFloat { compact ? 6 : Self.verticalPadding }
    var gutter: CGFloat { compact ? 12 : Self.sidePadding }

    static let columnSpacing: CGFloat = 24
    static let rowSpacing: CGFloat = 16
    static let sidePadding: CGFloat = 32
    static let verticalPadding: CGFloat = 12
    /// Solid ledge clearance. The chapter name is spoken by VoiceOver, not printed under the picture.
    static let labelHeight: CGFloat = 5
    static let maxTile: CGFloat = 260
    /// Smallest tile we accept to fit everything on one screen.
    static let minFitTile: CGFloat = 140
    /// Tile size to aim for once the grid has to scroll.
    static let scrollTile: CGFloat = 160

    static func replayTileSize(compact: Bool) -> CGFloat { compact ? 48 : 60 }

    static func replayBadgeDiameter(for tile: CGFloat) -> CGFloat {
        min(23, max(17, (tile * 0.37).rounded(.down)))
    }

    static func purseLabel(_ balance: Int, affordable: Bool) -> String {
        let amount = balance == 1 ? "1 coin" : "\(balance) coins"
        return affordable ? amount + ", treasure available" : amount
    }

    static func chapterValue(newSticker: Bool, newTreasure: Bool, complete: Bool) -> String {
        var traits: [String] = []
        if newSticker { traits.append("New sticker") }
        if newTreasure { traits.append("New treasure") }
        if complete { traits.append("Sticker page complete") }
        return traits.joined(separator: ", ")
    }

    static func tileWidth(columns: Int, width: CGFloat) -> CGFloat {
        (width - sidePadding * 2 - columnSpacing * CGFloat(columns - 1)) / CGFloat(columns)
    }

    static func best(count: Int, in size: CGSize) -> DrawerLayout {
        let n = max(1, count)
        // Keep generous tablet spacing. For today's catalog, try a denser
        // picture grid before considering overflow on a short phone.
        for compact in [false, true] {
            let metrics = DrawerLayout(columns: 1, tile: 0, compact: compact)
            var bestFit: DrawerLayout?
            for cols in 1...n {
                let rows = (n + cols - 1) / cols
                let available = size.height - metrics.verticalInset * 2 - metrics.rowGap * CGFloat(rows - 1)
                let byHeight = available / CGFloat(rows) - labelHeight
                let byWidth = (size.width - metrics.gutter * 2 - metrics.columnGap * CGFloat(cols - 1)) / CGFloat(cols)
                let tile = min(byWidth, byHeight, maxTile).rounded(.down)
                if tile >= (compact ? 64 : minFitTile), tile > (bestFit?.tile ?? 0) {
                    bestFit = DrawerLayout(columns: cols, tile: tile, compact: compact)
                }
            }
            if let bestFit { return bestFit }
        }
        // Too many to fit: the most columns that keep tiles at least `scrollTile` wide.
        var cols = 1
        while cols < n, tileWidth(columns: cols + 1, width: size.width) >= scrollTile { cols += 1 }
        let tile = max(44, min(tileWidth(columns: cols, width: size.width), maxTile))
        return DrawerLayout(columns: cols, tile: tile, needsScroll: true)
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

private struct SoundMuteButton: View {
    let muted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Theme.cream)
                ChromeIcon(name: muted ? "speaker.slash.fill" : "speaker.wave.2.fill", size: 30)
                    .foregroundStyle(muted ? Theme.cocoa : Theme.ink)
            }
            .frame(width: 64, height: 64)
            .overlay(Circle().stroke(Theme.blush, lineWidth: 3))
            .paperLedge(depth: 4)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(muted ? "Unmute Sound" : "Mute Sound")
        .accessibilityValue(muted ? "Off" : "On")
        .accessibilityIdentifier("drawer.sound")
    }
}

private struct TreasureShopButton: View {
    var hasAffordable: Bool = false
    var compact = false
    let action: () -> Void

    var body: some View {
        Button {
            Sound.shared.play(.coin, volume: 0.6)
            Sound.shared.tap()
            action()
        } label: {
            HStack(spacing: -14) {
                if !compact { CoinCounter(height: 64) }
                ZStack {
                    Circle()
                        .fill(Theme.pink)
                    ChromeIcon(name: "gift.fill", size: 24)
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
                                ChromeIcon(name: "sparkle", size: 11)
                                    .foregroundStyle(Theme.cream)
                            )
                            .overlay(Circle().stroke(Theme.cream, lineWidth: 2))
                            .offset(x: 4, y: -4)
                    }
                }
                .paperLedge(Theme.pinkShade)
            }
        }
        .buttonStyle(Squish())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Treasure Shop")
        .accessibilityIdentifier("drawer.shop")
    }
}

private struct Title: View {
    @Environment(\.verticalSizeClass) private var heightClass

    var body: some View {
        HStack(spacing: 14) {
            if heightClass != .compact { TitleOrnament(flip: false) }
            Text("Glimmie")
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if heightClass != .compact { TitleOrnament(flip: true) }
        }
        .font(.storyDisplay(heightClass == .compact ? 32 : 42))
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
    @Environment(\.colorSchemeContrast) private var contrast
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
                        game.icon()
                            .padding(11)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 42, style: .continuous))
                    .padding(12)
                }
                .frame(width: Self.designSize, height: Self.designSize)
                .clipShape(RoundedRectangle(cornerRadius: 56, style: .continuous))
                .scaleEffect(size / Self.designSize)
                .frame(width: size, height: size)
                .overlay(RoundedRectangle(cornerRadius: 56 * size / Self.designSize, style: .continuous)
                    .stroke(contrast == .increased ? Theme.ink : Theme.blush, lineWidth: contrast == .increased ? 4 : 3))
                .paperLedge()
                .overlay(alignment: .topTrailing) {
                    if hasNewSticker {
                        ZStack {
                            Circle().fill(Theme.lilac)
                            ChromeIcon(name: "star.fill", size: 18)
                                .foregroundStyle(Theme.lemon)
                        }
                        .frame(width: 34, height: 34)
                        .overlay(Circle().stroke(Theme.cream, lineWidth: 3))
                        .paperLedge(Theme.lilacShade, depth: 3)
                        .scaleEffect(min(1, size / 125), anchor: .topTrailing)
                        .offset(x: 4, y: -4)
                    } else if isStickerComplete {
                        ZStack {
                            Circle().fill(Theme.lemonWash)
                            ChromeIcon(name: "crown.fill", size: 18)
                                .foregroundStyle(Theme.lemonShade)
                        }
                        .frame(width: 32, height: 32)
                        .overlay(Circle().stroke(Theme.cream, lineWidth: 3))
                        .paperLedge(depth: 3)
                        .scaleEffect(min(1, size / 125), anchor: .topTrailing)
                        .offset(x: 4, y: -4)
                    }
                }
                .overlay(alignment: .topLeading) {
                    if hasNewTreasure {
                        ZStack {
                            Circle().fill(Theme.pink)
                            ChromeIcon(name: "gift.fill", size: 18)
                                .foregroundStyle(Theme.cream)
                        }
                        .frame(width: 34, height: 34)
                        .overlay(Circle().stroke(Theme.cream, lineWidth: 3))
                        .paperLedge(Theme.pinkShade, depth: 3)
                        .scaleEffect(min(1, size / 125), anchor: .topLeading)
                        .offset(x: -4, y: -4)
                    }
                }

            }
        }
        .buttonStyle(Squish())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(game.title)
        .accessibilityValue(DrawerLayout.chapterValue(newSticker: hasNewSticker, newTreasure: hasNewTreasure, complete: isStickerComplete))
        .accessibilityIdentifier("chapter." + game.id)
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

/// A duplicate picture in the toolbar is a replay shortcut, not a second game.
/// The mark stays inside the picture without adding a target or making it smaller.
private struct DrawerReplayBadge: View {
    let diameter: CGFloat

    var body: some View {
        Circle().fill(Theme.cream)
            .overlay { ChromeIcon(name: "arrow.clockwise", size: diameter * 0.63).foregroundStyle(Theme.ink) }
            .overlay { Circle().strokeBorder(Theme.ink, lineWidth: 1.6) }
            .frame(width: diameter, height: diameter)
            .padding(2)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
