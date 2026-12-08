import SwiftUI

// MARK: - The treasure shop
//
// Opened from the coin purse on the home screen. Each extra sits on a shelf with its price on a tag (a coin and a
// number) and the game it goes to as a little tile in its corner. A pictorial row of game tiles at the top filters
// the shelf (or shows all 32). Tap one she can afford and the till rings, the coins leave the purse and it gets a
// green tick (and a Play badge to jump straight into that game). One she can't afford yet just wiggles its tag.

struct TreasureShopView: View {
    private enum ShopFilter: Hashable {
        case all
        case game(String)
    }

    let onOpenGame: ((String) -> Void)?
    let close: () -> Void
    @State private var shown = false
    @State private var filter: ShopFilter = .all
    @State private var poke: [String: Date] = [:]
    @State private var bought: [String: Date] = [:]
    @State private var ownedIDs: Set<String> = Coins.shared.owned
    @State private var balance: Int = Coins.shared.balance

    init(onOpenGame: ((String) -> Void)? = nil, close: @escaping () -> Void) {
        self.onOpenGame = onOpenGame
        self.close = close
    }

    private let columns = 3
    private let cellHeight: CGFloat = 204
    private static let gamesByID = Dictionary(uniqueKeysWithValues: GameRegistry.all.map { ($0.id, $0) })

    private var displayedTreasures: [Treasure] {
        switch filter {
        case .all:
            let affordable = Treasures.all.filter { !ownedIDs.contains($0.id) && balance >= $0.price }
            let locked = Treasures.all.filter { !ownedIDs.contains($0.id) && balance < $0.price }
            let owned = Treasures.all.filter { ownedIDs.contains($0.id) }
            return affordable + locked + owned
        case .game(let id):
            return Treasures.items(for: id)
        }
    }

    private func hasUnbought(for gameID: String) -> Bool {
        Treasures.items(for: gameID).contains { !ownedIDs.contains($0.id) }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture(perform: shut)
            DesignCanvas {
                VStack(spacing: 10) {
                    HStack(spacing: 16) {
                        Image(systemName: "gift.fill")
                            .font(.system(size: 42, weight: .bold))
                            .foregroundStyle(Theme.pink)
                        Spacer()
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
                            withAnimation(.easeOut(duration: 0.2)) {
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
                        Image(systemName: "xmark")
                            .font(.system(size: 28, weight: .heavy))
                            .foregroundStyle(Theme.cream)
                            .frame(width: 66, height: 66)
                            .background(Circle().fill(Theme.pink))
                            .overlay(Circle().stroke(Theme.cream, lineWidth: 4.5))
                            .paperLedge(Theme.pinkShade, depth: 4)
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("Close")
                    .offset(x: 18, y: -18)
                }
                .scaleEffect(shown ? 1 : 0.85)
                .opacity(shown ? 1 : 0)
            }
        }
        .onAppear {
            ownedIDs = Coins.shared.owned
            balance = Coins.shared.balance
            withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { shown = true }
        }
    }

    private var filterStrip: some View {
        ScrollViewReader { stripProxy in
            HStack(spacing: 6) {
                Button {
                    Sound.shared.tap()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        stripProxy.scrollTo("filter-all", anchor: .leading)
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(Theme.skyShade)
                        .frame(width: 28, height: 54)
                        .background(Capsule().fill(Theme.cream))
                        .overlay(Capsule().stroke(Theme.blush, lineWidth: 2))
                }
                .buttonStyle(Squish())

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
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            stripProxy.scrollTo("filter-\(last.id)", anchor: .trailing)
                        }
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(Theme.skyShade)
                        .frame(width: 28, height: 54)
                        .background(Capsule().fill(Theme.cream))
                        .overlay(Capsule().stroke(Theme.blush, lineWidth: 2))
                }
                .buttonStyle(Squish())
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
                    .fill(
                        LinearGradient(
                            colors: [Theme.apricot, Theme.lemon],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: "sparkles")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(Theme.cream)
            }
            .frame(width: 58, height: 58)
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
            .scaleEffect(selected ? 1.07 : 0.96)
            .opacity(selected ? 1 : 0.88)
        }
        .buttonStyle(Squish())
        .accessibilityLabel("All")
    }

    private func gameFilterPill(_ game: GameEntry) -> some View {
        let selected = filter == .game(game.id)
        let unbought = hasUnbought(for: game.id)
        return Button {
            select(.game(game.id))
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(game.tint)
                game.icon()
                    .padding(5)
            }
            .frame(width: 58, height: 58)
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
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .paperLedge(selected ? Theme.skyShade : Theme.ledge, depth: selected ? 3 : 2)
            .scaleEffect(selected ? 1.07 : 0.96)
            .opacity(selected ? 1 : 0.88)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(game.title)
    }

    private func select(_ next: ShopFilter) {
        Sound.shared.tap()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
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
        let coins = Coins.shared
        Sound.shared.tap()
        if ownedIDs.contains(item.id) || coins.owns(item.id) {
            Sound.shared.play(.pop, volume: 0.6)
            if let onOpenGame {
                close()
                onOpenGame(item.game)
            } else {
                triggerPoke(item.id)
            }
        } else if coins.buy(item.id, price: item.price) {
            Sound.shared.play(.fanfare, volume: 0.55)
            Sound.shared.celebrate()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.68)) {
                ownedIDs.insert(item.id)
                balance = coins.balance
            }
            triggerBought(item.id)
        } else {
            // not enough coins yet: the price tag wiggles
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
                let jig = a < 0.6 ? sin(a * 30) * 0.15 * (1 - a / 0.6) : 0
                let b = bought[item.id].map { tl.date.timeIntervalSince($0) } ?? 10
                let pop = b < 0.5 ? 0.18 * sin(b / 0.5 * .pi) : 0
                ZStack {
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(Theme.cream)
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(Theme.timber.opacity(0.35))
                                .frame(height: 10)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 28, style: .continuous)
                                .stroke(owned ? Theme.eucalyptus : (afford ? Theme.lemon : Theme.blush), lineWidth: 4)
                        )
                        .paperLedge(Theme.timberShade.opacity(0.5), depth: 4)
                    TreasureArtView(item: item)
                        .padding(.horizontal, 26)
                        .padding(.top, 16)
                        .padding(.bottom, 50)
                        .rotationEffect(.radians(owned ? jig : 0))
                    if b < 1 { SparkleBurst(colors: [Theme.lemon, Theme.pink, Theme.cream], count: 14, radius: 120) }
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
                        .padding(10)
                    }
                    Group {
                        if owned {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 40, weight: .bold))
                                    .foregroundStyle(Theme.cream, Theme.eucalyptusShade)
                                if onOpenGame != nil {
                                    ZStack {
                                        Circle().fill(Theme.pink)
                                        Image(systemName: "play.fill")
                                            .font(.system(size: 16, weight: .black))
                                            .foregroundStyle(Theme.cream)
                                    }
                                    .frame(width: 34, height: 34)
                                    .overlay(Circle().stroke(Theme.cream, lineWidth: 2.5))
                                    .paperLedge(Theme.pinkShade, depth: 2)
                                }
                            }
                            .transition(.scale.combined(with: .opacity))
                        } else {
                            HStack(spacing: 6) {
                                CoinIcon().frame(width: 34, height: 34)
                                Text("\(item.price)")
                                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 5)
                            .background(Capsule().fill(afford ? Theme.lemonWash : Theme.oat))
                            .overlay(Capsule().stroke(afford ? Theme.lemonShade : Theme.blush, lineWidth: 2.5))
                            .paperLedge(depth: 2)
                            .rotationEffect(.radians(owned ? 0 : jig))
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .padding(.bottom, 10)
                }
                .frame(height: cellHeight)
                .scaleEffect(CGFloat(1 + pop))
            }
        }
        .buttonStyle(Squish())
    }
}
