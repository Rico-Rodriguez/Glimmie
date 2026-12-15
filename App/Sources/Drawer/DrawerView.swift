import SwiftUI

enum DrawerFocus: Hashable {
    case book, shop, chapter(String)
}

struct HomeRoomRewards: Equatable {
    let newSticker: Bool
    let newTreasure: Bool
    let complete: Bool

    var hasAnyHighlight: Bool { newSticker || newTreasure }

    var accessibilityValue: String {
        DrawerLayout.chapterValue(newSticker: newSticker, newTreasure: newTreasure, complete: complete)
    }
}

/// Home screen host: separated permanent opaque top rail above the full-viewport Storybook
/// Village or the Big Pictorial All-Worlds Picture Shelf, plus Sticker Book and Treasure Shop modals.
struct DrawerView: View {
    var returningTo: String? = nil
    let open: (String) -> Void

    @AccessibilityFocusState private var selection: DrawerFocus?
    @ObservedObject private var coins = Coins.shared
    @ObservedObject private var book = StickerBook.shared
    @ObservedObject private var sound = Sound.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @AppStorage("drawer.recentInScopeChapter") private var recentChapter = ""
    @AppStorage("home.selectedNeighborhood") private var storedNeighborhood = HomeNeighborhood.meadow.rawValue

    @State private var pickerOpen = false
    @State private var bookOpen = false
    @State private var shop = DrawerView.launchShop

    private var activeNeighborhood: HomeNeighborhood {
        HomeNeighborhood(rawValue: storedNeighborhood) ?? .meadow
    }

    var body: some View {
        GeometryReader { geo in
            let barHeight = HomeVillageLayout.chromeHeight(for: geo.size)
            ZStack {
                Theme.cream.ignoresSafeArea()

                VStack(spacing: 0) {
                    HomeChromeBar(
                        barHeight: barHeight,
                        totalWidth: geo.size.width,
                        activeNeighborhood: activeNeighborhood,
                        pickerOpen: pickerOpen,
                        muted: sound.muted,
                        recentEntry: GameRegistry.drawerEntries.first { $0.id == recentChapter },
                        coinBalance: coins.balance,
                        hasAffordableTreasure: coins.hasAffordableUnbought(),
                        hasUnseenForLane: laneHasUnseen,
                        focus: $selection,
                        onToggleSound: { sound.toggleMuted() },
                        onTogglePicker: togglePicker,
                        onSelectNeighborhood: selectNeighborhood,
                        onOpenRecent: { playRoom($0) },
                        onOpenShop: {
                            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { shop = true }
                        },
                        onOpenBook: {
                            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { bookOpen = true }
                        }
                    )

                    if pickerOpen {
                        HomeRoomPicker(
                            entries: GameRegistry.drawerEntries,
                            returningTo: returningTo,
                            focus: $selection,
                            rewardFlags: roomRewards,
                            open: playRoom
                        )
                    } else {
                        HomeVillage(
                            entries: GameRegistry.drawerEntries,
                            neighborhood: activeNeighborhood,
                            returningTo: returningTo,
                            focus: $selection,
                            rewardFlags: roomRewards,
                            onChangeNeighborhood: { storedNeighborhood = $0.rawValue },
                            open: playRoom
                        )
                    }
                }
                .accessibilityHidden(bookOpen || shop)
                .allowsHitTesting(!bookOpen && !shop)

                if bookOpen {
                    StickerBookView(onOpenGame: launch) {
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { bookOpen = false }
                    }
                    .transition(reduceMotion ? .identity : .scale(scale: 0.97))
                    .zIndex(2)
                }

                if shop {
                    TreasureShopView(onOpenGame: launch) {
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.18)) { shop = false }
                    }
                    .transition(reduceMotion ? .identity : .scale(scale: 0.97))
                    .zIndex(3)
                }
            }
        }
        .onAppear {
            if let returningTo, let lane = HomeNeighborhood.neighborhood(for: returningTo) {
                storedNeighborhood = lane.rawValue
            }
        }
        .onChange(of: returningTo) { nextRoom in
            if let nextRoom, let lane = HomeNeighborhood.neighborhood(for: nextRoom) {
                storedNeighborhood = lane.rawValue
            }
        }
        .onChange(of: bookOpen) { visible in
            if !visible { restoreControl(.book) }
        }
        .onChange(of: shop) { visible in
            if !visible { restoreControl(.shop) }
        }
    }

    private func roomRewards(for game: GameEntry) -> HomeRoomRewards {
        HomeRoomRewards(
            newSticker: book.hasUnseen(game: game.id),
            newTreasure: coins.hasUnseenTreasure(game: game.id),
            complete: !game.stickers.isEmpty && book.isPageComplete(game: game.id, stickers: game.stickers)
        )
    }

    private func laneHasUnseen(_ lane: HomeNeighborhood) -> Bool {
        let byID = Dictionary(uniqueKeysWithValues: GameRegistry.drawerEntries.map { ($0.id, $0) })
        return lane.roomIDs.contains { id in
            guard let entry = byID[id] else { return false }
            return roomRewards(for: entry).hasAnyHighlight
        }
    }

    private func togglePicker() {
        HomeAudio.shared.play(.picker, volume: 0.52)
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            pickerOpen.toggle()
        }
    }

    private func selectNeighborhood(_ lane: HomeNeighborhood) {
        if pickerOpen || activeNeighborhood != lane {
            HomeAudio.shared.play(.lane, volume: 0.45)
        }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
            storedNeighborhood = lane.rawValue
            pickerOpen = false
        }
    }

    private func restoreControl(_ target: DrawerFocus) {
        DispatchQueue.main.async {
            guard !shop, !bookOpen else { return }
            selection = target
        }
    }

    private func playRoom(_ id: String) {
        HomeAudio.shared.play(.door)
        launch(id)
    }

    private func launch(_ id: String) {
        if id != "coloring" { recentChapter = id }
        open(id)
    }

    /// `-treasureShop` on launch opens the treasure shop (for screenshots).
    static var launchShop: Bool { ProcessInfo.processInfo.arguments.contains("-treasureShop") }
}

private struct HomeChromeBar: View {
    let barHeight: CGFloat
    let totalWidth: CGFloat
    let activeNeighborhood: HomeNeighborhood
    let pickerOpen: Bool
    let muted: Bool
    let recentEntry: GameEntry?
    let coinBalance: Int
    let hasAffordableTreasure: Bool
    let hasUnseenForLane: (HomeNeighborhood) -> Bool
    let focus: AccessibilityFocusState<DrawerFocus?>.Binding

    let onToggleSound: () -> Void
    let onTogglePicker: () -> Void
    let onSelectNeighborhood: (HomeNeighborhood) -> Void
    let onOpenRecent: (String) -> Void
    let onOpenShop: () -> Void
    let onOpenBook: () -> Void

    private var compact: Bool { barHeight < 64 }
    private var showFullPurse: Bool { totalWidth >= 640 }
    private var showRecentMedallion: Bool { totalWidth >= 620 }

    var body: some View {
        let controlSide: CGFloat = compact ? 44 : 52
        let gap: CGFloat = compact ? 6 : 11
        let tabWidth: CGFloat = {
            if totalWidth < 600 { return 44 }
            if compact { return 50 }
            return 68
        }()
        let tabHeight: CGFloat = compact ? 44 : 54

        HStack(spacing: gap) {
            HStack(spacing: gap) {
                SoundMuteButton(muted: muted, side: controlSide, action: onToggleSound)
                HomeModeToggleButton(pickerOpen: pickerOpen, side: controlSide, action: onTogglePicker)
            }

            Spacer(minLength: 4)

            HStack(spacing: totalWidth < 640 ? 6 : 12) {
                ForEach(HomeNeighborhood.allCases) { lane in
                    NeighborhoodTabButton(
                        lane: lane,
                        selected: !pickerOpen && lane == activeNeighborhood,
                        hasBadge: hasUnseenForLane(lane),
                        width: tabWidth,
                        height: tabHeight
                    ) {
                        onSelectNeighborhood(lane)
                    }
                }
            }

            Spacer(minLength: 4)

            HStack(spacing: gap) {
                if showRecentMedallion, let recent = recentEntry {
                    RecentChapterMedallion(entry: recent, side: controlSide) {
                        onOpenRecent(recent.id)
                    }
                }

                TreasureShopButton(
                    hasAffordable: hasAffordableTreasure,
                    compact: !showFullPurse,
                    height: compact ? 44 : 48,
                    action: onOpenShop
                )
                .accessibilityFocused(focus, equals: .shop)
                .accessibilityValue(DrawerLayout.purseLabel(coinBalance, affordable: hasAffordableTreasure))

                if !StickerBook.pages.isEmpty {
                    StickerBookButton(size: controlSide, action: onOpenBook)
                        .accessibilityFocused(focus, equals: .book)
                }
            }
        }
        .padding(.horizontal, compact ? 10 : 18)
        .frame(maxWidth: .infinity)
        .frame(height: barHeight)
        .background(Theme.cream)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Theme.blush)
                .frame(height: 3)
                .allowsHitTesting(false)
        }
    }
}

private struct SoundMuteButton: View {
    let muted: Bool
    let side: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Theme.cream)
                ChromeIcon(name: muted ? "speaker.slash.fill" : "speaker.wave.2.fill", size: side * 0.46)
                    .foregroundStyle(muted ? Theme.cocoa : Theme.ink)
            }
            .frame(width: side, height: side)
            .overlay(Circle().stroke(Theme.blush, lineWidth: 2.5))
            .paperLedge(depth: 3)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(muted ? "Unmute Sound" : "Mute Sound")
        .accessibilityValue(muted ? "Off" : "On")
        .accessibilityIdentifier("drawer.sound")
    }
}

private struct HomeModeToggleButton: View {
    let pickerOpen: Bool
    let side: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(pickerOpen ? Theme.ink : Theme.cream)
                ChromeIcon(name: pickerOpen ? "house.fill" : "square.grid.2x2.fill", size: side * 0.46)
                    .foregroundStyle(pickerOpen ? Theme.cream : Theme.ink)
            }
            .frame(width: side, height: side)
            .overlay(Circle().stroke(pickerOpen ? Theme.cream : Theme.blush, lineWidth: 2.5))
            .paperLedge(pickerOpen ? Theme.pinkShade : Theme.ledge, depth: 3)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(pickerOpen ? "Storybook Village" : "All Games Shelf")
        .accessibilityIdentifier("drawer.modeToggle")
    }
}

private struct NeighborhoodTabButton: View {
    let lane: HomeNeighborhood
    let selected: Bool
    let hasBadge: Bool
    let width: CGFloat
    let height: CGFloat
    let action: () -> Void

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 15, style: .continuous)
        Button(action: action) {
            ZStack {
                shape.fill(selected ? Color(hex: lane.washHex) : Theme.oat.opacity(0.65))
                if let image = HomeRasterArt.tabEmblemImage(lane) {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .padding(height * 0.12)
                }
            }
            .frame(width: width, height: height)
            .clipShape(shape)
            .overlay(
                shape.stroke(selected ? Theme.ink : Theme.blush, lineWidth: selected ? 2.8 : 2)
            )
            .paperLedge(selected ? Color(hex: lane.shadeHex) : Theme.ledge, depth: selected ? 3.5 : 2)
            .offset(y: selected ? -1.5 : 0)
            .overlay(alignment: .topTrailing) {
                if hasBadge {
                    Circle()
                        .fill(Theme.lemon)
                        .frame(width: 11, height: 11)
                        .overlay(Circle().stroke(Theme.cream, lineWidth: 1.5))
                        .offset(x: 2, y: -2)
                }
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(lane.accessibleTitle)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityIdentifier("drawer.lane." + lane.rawValue)
    }
}

private struct RecentChapterMedallion: View {
    let entry: GameEntry
    let side: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle().fill(Theme.cream)
                if let image = HomeRasterArt.cottageImage(entry.id) {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .padding(side * 0.14)
                } else {
                    entry.icon().padding(side * 0.18)
                }
            }
            .frame(width: side, height: side)
            .overlay(Circle().stroke(Theme.eucalyptus, lineWidth: 2.5))
            .paperLedge(depth: 3)
            .overlay(alignment: .bottomTrailing) {
                ZStack {
                    Circle().fill(Theme.eucalyptus)
                    ChromeIcon(name: "play.fill", size: 8)
                        .foregroundStyle(Theme.cream)
                }
                .frame(width: 16, height: 16)
                .overlay(Circle().stroke(Theme.cream, lineWidth: 1.5))
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel("Play " + entry.title + " again")
        .accessibilityIdentifier("drawer.recentChapter")
    }
}

private struct TreasureShopButton: View {
    var hasAffordable: Bool = false
    var compact = false
    var height: CGFloat = 48
    let action: () -> Void

    var body: some View {
        let giftSide = max(44, height)
        Button {
            Sound.shared.play(.coin, volume: 0.6)
            Sound.shared.tap()
            action()
        } label: {
            HStack(spacing: -12) {
                if !compact { CoinCounter(height: height) }
                ZStack {
                    Circle().fill(Theme.pink)
                    ChromeIcon(name: "gift.fill", size: giftSide * 0.50)
                        .foregroundStyle(Theme.cream)
                }
                .frame(width: giftSide, height: giftSide)
                .overlay(Circle().stroke(Theme.cream, lineWidth: 3))
                .overlay(alignment: .topTrailing) {
                    if hasAffordable {
                        Circle()
                            .fill(Theme.lemon)
                            .frame(width: 14, height: 14)
                            .overlay(
                                ChromeIcon(name: "sparkle", size: 9)
                                    .foregroundStyle(Theme.cream)
                            )
                            .overlay(Circle().stroke(Theme.cream, lineWidth: 1.5))
                            .offset(x: 2, y: -2)
                    }
                }
                .paperLedge(Theme.pinkShade, depth: 3)
            }
        }
        .buttonStyle(Squish())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Treasure Shop")
        .accessibilityIdentifier("drawer.shop")
    }
}

/// Preserved grid layout metrics & VoiceOver labels tested by `DrawerLayoutTests`.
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
    static let labelHeight: CGFloat = 5
    static let maxTile: CGFloat = 260
    static let minFitTile: CGFloat = 140
    static let scrollTile: CGFloat = 160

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
        var cols = 1
        while cols < n, tileWidth(columns: cols + 1, width: size.width) >= scrollTile { cols += 1 }
        let tile = max(44, min(tileWidth(columns: cols, width: size.width), maxTile))
        return DrawerLayout(columns: cols, tile: tile, needsScroll: true)
    }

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
