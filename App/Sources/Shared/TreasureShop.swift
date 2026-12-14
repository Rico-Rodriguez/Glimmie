import SwiftUI

// MARK: - The treasure shop
//
// Opened from the coin purse on the home screen. Each extra sits on a shelf with its price on a tag (a coin and a
// number) and the game it goes to as a little tile in its corner. A pictorial row of game tiles at the top filters
// the shelf. Affordable items preview first; only the separate confirmation spends coins.

struct TreasureShopView: View {
    private enum ShopFilter: Hashable {
        case all
        case game(String)
    }

    let onOpenGame: ((String) -> Void)?
    let close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.verticalSizeClass) private var verticalSize
    @Environment(\.colorSchemeContrast) private var contrast
    private var filterSide: CGFloat { verticalSize == .compact ? 100 : 58 }
    @AccessibilityFocusState private var cancelFocused: Bool
    @State private var shown = false
    // Rank on entry only. Re-sorting mid-purchase puts another price under the same finger.
    @State private var openingShelf: [Treasure] = []
    @State private var filter: ShopFilter = .all
    @State private var poke: [String: Date] = [:]
    @State private var bought: [String: Date] = [:]
    @State private var ownedIDs: Set<String> = Coins.shared.owned
    @State private var balance: Int = Coins.shared.balance
    @State private var preview: Treasure?

    init(onOpenGame: ((String) -> Void)? = nil, close: @escaping () -> Void) {
        self.onOpenGame = onOpenGame
        self.close = close
    }

    private let columns = 3
    private let cellHeight: CGFloat = 216
    private static let gamesByID = Dictionary(uniqueKeysWithValues: GameRegistry.all.map { ($0.id, $0) })

    private static let shelvesByGame = Dictionary(grouping: Treasures.all, by: \.game)

    private var displayedTreasures: [Treasure] {
        switch filter {
        case .all: return openingShelf
        case .game(let id): return Self.shelvesByGame[id] ?? []
        }
    }

    private func hasUnbought(for gameID: String) -> Bool {
        Self.shelvesByGame[gameID]?.contains { !ownedIDs.contains($0.id) } ?? false
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture(perform: shut)
            DesignCanvas {
                VStack(spacing: 10) {
                    HStack(spacing: 16) {
                        ChromeIcon(name: "gift.fill", size: 42)
                            .foregroundStyle(Theme.pink)
                        Spacer()
                        if let item = preview {
                            Button { preview = nil } label: {
                                ChromeIcon(name: "xmark", size: 26)
                                    .frame(width: filterSide, height: filterSide)
                                    .background(Theme.oat, in: Circle())
                            }
                            .accessibilityLabel("Cancel purchase")
                            .accessibilityFocused($cancelFocused)
                            .accessibilitySortPriority(3)
                            Button { confirm(item) } label: {
                                HStack(spacing: 10) {
                                    Canvas { g, size in
                                        let scale = min(size.width / item.size.width, size.height / item.size.height)
                                        g.translateBy(x: size.width / 2, y: size.height)
                                        g.scaleBy(x: scale, y: scale)
                                        item.draw(g)
                                    }.frame(width: 62, height: 54)
                                    CoinIcon().frame(width: 38, height: 38)
                                    Text("\(item.price)").font(.storyDisplay(24)).lineLimit(1).minimumScaleFactor(0.75)
                                    ChromeIcon(name: "checkmark", size: 24)
                                }
                                .foregroundStyle(Theme.ink)
                                .padding(.horizontal, 18).frame(height: max(64, filterSide))
                                .background(Theme.lemon, in: Capsule())
                            }
                            .buttonStyle(Squish())
                            .accessibilityLabel("Buy \(CollectionSpeech.name(item.id)) for \(item.price) coins")
                            .accessibilityHint("Spends play coins now")
                            .accessibilitySortPriority(2)
                            .accessibilityIdentifier("shop.confirm")
                        }
                        CoinCounter(game: "shop", height: 64)
                    }
                    .padding(.horizontal, 34)
                    .padding(.top, 22)

                    filterStrip

                    ScrollViewReader { proxy in
                        ScrollView(.vertical, showsIndicators: false) {
                            Color.clear
                                .frame(height: 0)
                                .id("shelf-top")
                            LazyVGrid(
                                columns: Array(repeating: GridItem(.flexible(), spacing: 20), count: columns),
                                spacing: 18
                            ) {
                                ForEach(displayedTreasures) { item in
                                    cell(item)
                                }
                            }
                            .padding(.horizontal, 34)
                            .padding(.top, 6)
                            .padding(.bottom, 24)
                        }
                        .onChange(of: filter) { _ in
                            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                                proxy.scrollTo("shelf-top", anchor: .top)
                            }
                        }
                    }
                }
                .frame(width: 900, height: 660)
                .background(Theme.oat)
                .clipShape(RoundedRectangle(cornerRadius: 38, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 38, style: .continuous).stroke(Theme.timber, lineWidth: 8))
                .paperLedge(Theme.timberShade, depth: 8)
                .overlay(alignment: .topTrailing) {
                    Button(action: shut) {
                        ChromeIcon(name: "xmark", size: 28)
                            .foregroundStyle(Theme.ink)
                            .frame(width: max(66, filterSide), height: max(66, filterSide))
                            .background(Circle().fill(Theme.pink))
                            .overlay(Circle().stroke(Theme.cream, lineWidth: 4.5))
                            .paperLedge(Theme.pinkShade, depth: 4)
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("Close")
                    .offset(x: 18, y: -18)
                }
                .scaleEffect(shown || reduceMotion ? 1 : 0.975)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) {
            if preview != nil { preview = nil } else { shut() }
        }
        .onChange(of: preview?.id) { id in cancelFocused = id != nil }
        .onAppear {
            ownedIDs = Coins.shared.owned
            balance = Coins.shared.balance
            let catalog = Treasures.all
            var affordable: [Treasure] = []
            var locked: [Treasure] = []
            var owned: [Treasure] = []
            for item in catalog {
                if ownedIDs.contains(item.id) { owned.append(item) }
                else if balance >= item.price { affordable.append(item) }
                else { locked.append(item) }
            }
            openingShelf = affordable + locked + owned
            withAnimation(.easeOut(duration: 0.18)) { shown = true }
        }
    }

    private var filterStrip: some View {
        ScrollViewReader { stripProxy in
            HStack(spacing: 6) {
                Button {
                    Sound.shared.tap()
                    withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8)) {
                        stripProxy.scrollTo("filter-all", anchor: .leading)
                    }
                } label: {
                    ChromeIcon(name: "chevron.left", size: 16)
                        .foregroundStyle(Theme.ink)
                        .frame(width: filterSide, height: filterSide)
                        .background(Capsule().fill(Theme.cream))
                        .overlay(Capsule().stroke(Theme.blush, lineWidth: 2))
                }
                .buttonStyle(Squish())
                .accessibilityLabel("First shelf filters")

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 11) {
                        allFilterPill
                            .id("filter-all")
                        ForEach(GameRegistry.all) { game in
                            gameFilterPill(game)
                                .id("filter-\(game.id)")
                        }
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 8)
                }

                Button {
                    Sound.shared.tap()
                    if let last = GameRegistry.all.last {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.8)) {
                            stripProxy.scrollTo("filter-\(last.id)", anchor: .trailing)
                        }
                    }
                } label: {
                    ChromeIcon(name: "chevron.right", size: 16)
                        .foregroundStyle(Theme.ink)
                        .frame(width: filterSide, height: filterSide)
                        .background(Capsule().fill(Theme.cream))
                        .overlay(Capsule().stroke(Theme.blush, lineWidth: 2))
                }
                .buttonStyle(Squish())
                .accessibilityLabel("Last shelf filters")
            }
            .padding(.horizontal, 22)
        }
    }

    private var allFilterPill: some View {
        let selected = filter == .all
        return Button {
            select(.all)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Theme.apricot)
                ChromeIcon(name: "sparkles", size: 30)
                    .foregroundStyle(Theme.ink)
            }
            .frame(width: filterSide, height: filterSide)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Theme.cream, lineWidth: selected ? 4 : 3)
            )
            .overlay {
                if selected {
                    RoundedRectangle(cornerRadius: 21, style: .continuous)
                        .stroke(Theme.skyShade, lineWidth: 3.5)
                        .padding(-4)
                }
            }
            .paperLedge(selected ? Theme.skyShade : Theme.ledge, depth: selected ? 3 : 2)
            .scaleEffect(selected && !reduceMotion ? 1.035 : 1)
        }
        .buttonStyle(Squish())
        .accessibilityLabel("All")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func gameFilterPill(_ game: GameEntry) -> some View {
        let selected = filter == .game(game.id)
        let unbought = hasUnbought(for: game.id)
        return Button {
            select(.game(game.id))
            Coins.shared.markTreasuresSeen(game: game.id)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(game.tint)
                game.icon()
                    .padding(5)
            }
            .frame(width: filterSide, height: filterSide)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Theme.cream, lineWidth: selected ? 4 : 3)
            )
            .overlay {
                if selected {
                    RoundedRectangle(cornerRadius: 21, style: .continuous)
                        .stroke(Theme.skyShade, lineWidth: 3.5)
                        .padding(-4)
                }
            }
            .overlay(alignment: .topTrailing) {
                if unbought {
                    Circle()
                        .fill(Theme.pink)
                        .frame(width: 15, height: 15)
                        .overlay(Circle().stroke(Theme.cream, lineWidth: 2.5))
                        .paperLedge(Theme.pinkShade, depth: 1.5)
                        .offset(x: 4, y: -4)
                        .transition(.identity)
                }
            }
            .paperLedge(selected ? Theme.skyShade : Theme.ledge, depth: selected ? 3 : 2)
            .scaleEffect(selected && !reduceMotion ? 1.035 : 1)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(game.title)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func select(_ next: ShopFilter) {
        preview = nil
        Sound.shared.tap()
        withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.78)) {
            filter = next
        }
    }

    private func shut() {
        Sound.shared.play(.whoosh, volume: 0.5)
        close()
    }

    private func triggerPoke(_ id: String) {
        let now = Date()
        poke[id] = now
        // Remove after the 0.6s wiggle settles so the cell's TimelineView returns to 0Hz.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            if poke[id] == now { poke.removeValue(forKey: id) }
        }
    }

    private func triggerBought(_ id: String) {
        let now = Date()
        bought[id] = now
        // Remove after the 0.5s pop + 0.8s SparkleBurst finish so the TimelineView returns to 0Hz.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            if bought[id] == now { bought.removeValue(forKey: id) }
        }
    }

    private func tap(_ item: Treasure) {
        if let at = bought[item.id], Date().timeIntervalSince(at) < 0.52 { return }
        let coins = Coins.shared
        if ownedIDs.contains(item.id) || coins.owns(item.id) {
            preview = nil
            Sound.shared.tap()
            Sound.shared.play(.pop, volume: 0.6)
            if let onOpenGame {
                close()
                onOpenGame(item.game)
            } else {
                triggerPoke(item.id)
            }
        } else if coins.balance >= item.price {
            Sound.shared.tap()
            preview = item
            triggerPoke(item.id)
        } else {
            preview = nil
            Sound.shared.tap()
            triggerPoke(item.id)
        }
    }

    private func confirm(_ item: Treasure) {
        guard preview?.id == item.id else { return }
        preview = nil
        let coins = Coins.shared
        if coins.buy(item.id, price: item.price) {
            // The till sound comes from Coins.buy only after the atomic commit.
            Sound.shared.celebrate()
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                ownedIDs.insert(item.id)
                balance = coins.balance
            }
            triggerBought(item.id)
        } else {
            // not enough coins yet: the price tag wiggles
            Sound.shared.tap()
            Sound.shared.play(.tap, volume: 0.5)
            triggerPoke(item.id)
        }
    }

    private func cell(_ item: Treasure) -> some View {
        let owned = ownedIDs.contains(item.id)
        let afford = balance >= item.price
        let animating = poke[item.id] != nil || bought[item.id] != nil
        let gameEntry = Self.gamesByID[item.game]
        return Button { tap(item) } label: {
            TimelineView(.animation(minimumInterval: 1.0 / 60, paused: !animating)) { tl in
                let a = poke[item.id].map { tl.date.timeIntervalSince($0) } ?? 10
                let jig = !reduceMotion && a < 0.48 ? sin(a * 19) * 0.09 * (1 - a / 0.48) : 0
                let b = bought[item.id].map { tl.date.timeIntervalSince($0) } ?? 10
                let pop = !reduceMotion && b < 0.42 ? 0.055 * sin(b / 0.42 * .pi) : 0
                ZStack {
                    // Arched display niche: tint-wash arch over cream, state-colored arch stroke.
                    TreasureArchShape()
                        .fill(Theme.cream)
                        .overlay {
                            if let g = gameEntry {
                                TreasureArchShape().fill(g.tint.opacity(0.30))
                            }
                        }
                        .overlay(
                            TreasureArchShape()
                                .stroke(owned ? Theme.eucalyptus : (afford ? Theme.lemon : Theme.blush), lineWidth: 5)
                        )
                        .paperLedge(Theme.timberShade.opacity(0.5), depth: 4)
                    // All treasure paths use a bottom-centre origin; seat it directly on the plank.
                    Canvas { context, size in
                        let scale = min(size.width / item.size.width, size.height / item.size.height) * 0.92
                        context.translateBy(x: size.width / 2, y: size.height)
                        context.scaleBy(x: scale, y: scale)
                        item.draw(context)
                    }
                    .rotationEffect(.radians(owned ? jig : 0), anchor: .bottom)
                    .padding(.horizontal, 34)
                    .padding(.top, 24)
                    .padding(.bottom, 70)
                    // Timber shelf plank the treasure stands on, with a darker ledge line under it.
                    VStack(spacing: 0) {
                        Spacer(minLength: 0)
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(Theme.timber)
                            .frame(height: 15)
                            .overlay(alignment: .top) {
                                Rectangle()
                                    .fill(Theme.cream.opacity(0.35))
                                    .frame(height: 3)
                                    .padding(.horizontal, 6)
                            }
                        Rectangle()
                            .fill(Theme.timberShade)
                            .frame(height: 6)
                            .padding(.horizontal, 5)
                    }
                    .padding(.horizontal, 7)
                    .padding(.bottom, 49)
                    .allowsHitTesting(false)
                    if !reduceMotion && b < 1 { SparkleBurst(colors: [Theme.lemon, Theme.pink, Theme.cream], count: 8, radius: 82) }
                    if let g = gameEntry {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous).fill(g.tint)
                            g.icon().padding(5)
                        }
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.cream, lineWidth: 3))
                        .paperLedge(depth: 2)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(.top, 16)
                        .padding(.leading, 14)
                    }
                    Group {
                        if owned {
                            HStack(spacing: 8) {
                                ChromeIcon(name: "checkmark.circle.fill", size: 40)
                                    .foregroundStyle(Theme.eucalyptusShade)
                                    .background(Circle().fill(Theme.cream))
                                if onOpenGame != nil {
                                    ZStack {
                                        Circle().fill(Theme.pink)
                                        ChromeIcon(name: "play.fill", size: 16)
                                            .foregroundStyle(Theme.ink)
                                    }
                                    .frame(width: 34, height: 34)
                                    .overlay(Circle().stroke(Theme.cream, lineWidth: 2.5))
                                    .paperLedge(Theme.pinkShade, depth: 2)
                                }
                            }
                            .transition(.identity)
                        } else {
                            HStack(spacing: 6) {
                                if !afford {
                                    ChromeIcon(name: "lock.fill", size: 26)
                                        .foregroundStyle(Theme.cocoa)
                                        .accessibilityLabel("Need more coins")
                                }
                                CoinIcon().frame(width: 34, height: 34)
                                Text("\(item.price)")
                                    .font(.storyDisplay(22))
                                    .lineLimit(1).minimumScaleFactor(0.7)
                                    .foregroundStyle(Theme.ink)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 5)
                            .background(Capsule().fill(afford ? Theme.lemonWash : Theme.oat))
                            .overlay(Capsule().stroke(contrast == .increased ? Theme.ink : (afford ? Theme.lemonShade : Theme.blush), lineWidth: 2.5))
                            .paperLedge(depth: 2)
                            .rotationEffect(.radians(owned ? 0 : jig))
                            .transition(.identity)
                        }
                    }
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 6)
                }
                .frame(height: cellHeight)
                .overlay {
                    if preview?.id == item.id {
                        TreasureArchShape().stroke(Theme.eucalyptus, lineWidth: 6)
                    }
                }
                .scaleEffect(CGFloat(1 + pop))
            }
        }
        .buttonStyle(Squish())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(CollectionSpeech.name(item.id) + ", " + (gameEntry?.title ?? item.game))
        .accessibilityValue(owned ? "Owned" : (afford ? "\(item.price) coins" : "Locked. Need \(item.price - balance) more coins"))
        .accessibilityHint(owned ? (onOpenGame == nil ? "" : "Open the game") : (afford ? "Preview without spending. Confirm separately to buy." : "Play to earn coins"))
        .accessibilityAddTraits(preview?.id == item.id ? .isSelected : [])
        .accessibilityIdentifier("treasure.item." + item.id)
        .overlay(alignment: .topTrailing) {
            if !owned && !afford, let onOpenGame {
                RoundButton(symbol: "play.fill", tint: Theme.eucalyptusShade, size: filterSide) {
                    Sound.shared.tap()
                    close()
                    onOpenGame(item.game)
                }
                .padding(8)
                .accessibilityLabel("Play " + (gameEntry?.title ?? "the game") + " without this extra")
                .accessibilityIdentifier("treasure.playWithoutPurchase." + item.id)
            }
        }
    }
}

// MARK: - Arched display niche

/// A picture-book arch: a half-ellipse dome over straight sides, with softly rounded bottom corners.
private struct TreasureArchShape: Shape {
    func path(in r: CGRect) -> Path {
        let dome = min(r.width / 2, r.height * 0.46)
        let corner: CGFloat = 12
        let k: CGFloat = 0.5523 // cubic approximation of an ellipse arc
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY - corner))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + dome))
        p.addCurve(to: CGPoint(x: r.midX, y: r.minY),
                   control1: CGPoint(x: r.minX, y: r.minY + dome * (1 - k)),
                   control2: CGPoint(x: r.midX - r.width / 2 * k, y: r.minY))
        p.addCurve(to: CGPoint(x: r.maxX, y: r.minY + dome),
                   control1: CGPoint(x: r.midX + r.width / 2 * k, y: r.minY),
                   control2: CGPoint(x: r.maxX, y: r.minY + dome * (1 - k)))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - corner))
        p.addQuadCurve(to: CGPoint(x: r.maxX - corner, y: r.maxY),
                       control: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + corner, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY - corner),
                       control: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}
