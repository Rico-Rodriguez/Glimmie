import SwiftUI

/// Big pictorial All-Worlds Picture Shelf: every live room cottage sits solidly on a warm
/// honey-oak wooden shelf plank, grouped by storybook neighborhood on iPad and compactly on phone,
/// with zero scrolling and zero fading chrome.
struct HomeRoomPicker: View {
    let entries: [GameEntry]
    let returningTo: String?
    let focus: AccessibilityFocusState<DrawerFocus?>.Binding
    let rewardFlags: (GameEntry) -> HomeRoomRewards
    let open: (String) -> Void

    @State private var departing = false

    var body: some View {
        GeometryReader { geo in
            let orderedIDs = HomeVillageLayout.ordered(entries.map(\.id))
            let grid = ShelfGridLayout(size: geo.size, orderedIDs: orderedIDs)
            let byID = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })

            ZStack {
                ShelfPaperBackdrop(compact: geo.size.height < 480)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)

                shelfPlanks(grid: grid, width: geo.size.width)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)

                shelfBookmarks(grid: grid)

                shelfCards(grid: grid, byID: byID)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .onAppear {
            departing = false
        }
        .task(id: returningTo) {
            departing = false
            guard let returningTo, entries.contains(where: { $0.id == returningTo }) else { return }
            await Task.yield()
            guard !Task.isCancelled else { return }
            focus.wrappedValue = .chapter(returningTo)
        }
    }

    @ViewBuilder
    private func shelfPlanks(grid: ShelfGridLayout, width: CGFloat) -> some View {
        let plankW = max(60, width - grid.sidePadding * 1.2)
        ForEach(0..<grid.rows.count, id: \.self) { rowIndex in
            let rowTop = grid.rowTopY(rowIndex)
            let plankTop = rowTop + grid.cardSize.height - 2
            TimberShelfPlank(width: plankW, height: grid.plankHeight)
                .position(x: width * 0.5, y: plankTop + grid.plankHeight * 0.5)
        }
    }

    @ViewBuilder
    private func shelfBookmarks(grid: ShelfGridLayout) -> some View {
        ForEach(0..<grid.rows.count, id: \.self) { rowIndex in
            if let lane = grid.rows[rowIndex].neighborhood,
               let rect = grid.bookmarkRect(row: rowIndex) {
                ShelfLaneBookmark(neighborhood: lane, side: rect.width)
                    .position(x: rect.midX, y: rect.midY)
                    .accessibilityHidden(true)
            }
        }
    }

    @ViewBuilder
    private func shelfCards(grid: ShelfGridLayout, byID: [String: GameEntry]) -> some View {
        ForEach(0..<grid.rows.count, id: \.self) { rowIndex in
            let row = grid.rows[rowIndex]
            ForEach(Array(row.roomIDs.enumerated()), id: \.element) { colIndex, id in
                if let entry = byID[id] {
                    let rect = grid.cardRect(row: rowIndex, column: colIndex)
                    HomeShelfCard(
                        entry: entry,
                        size: rect.size,
                        rewards: rewardFlags(entry),
                        isReturned: returningTo == entry.id,
                        focus: focus
                    ) {
                        guard !departing else { return }
                        departing = true
                        open(entry.id)
                    }
                    .position(x: rect.midX, y: rect.midY)
                }
            }
        }
    }
}

private struct ShelfPaperBackdrop: View {
    let compact: Bool

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Theme.oat))
            let stripeStep: CGFloat = 72
            var x: CGFloat = 36
            while x < size.width {
                ctx.fill(Path(CGRect(x: x, y: 0, width: 2, height: size.height)),
                         with: .color(Color(hex: 0xEBDFC6, alpha: 0.48)))
                x += stripeStep
            }
            let railW: CGFloat = compact ? 7 : 12
            ctx.fill(Path(CGRect(x: 0, y: 0, width: railW, height: size.height)), with: .color(Theme.timber))
            ctx.fill(Path(CGRect(x: size.width - railW, y: 0, width: railW, height: size.height)), with: .color(Theme.timber))
        }
    }
}

private struct TimberShelfPlank: View {
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Theme.timber)
                .frame(width: width, height: height * 0.70)
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(Theme.cream.opacity(0.35))
                        .frame(height: 2)
                        .padding(.horizontal, 6)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(Theme.timberShade.opacity(0.65), lineWidth: 1.5)
                )
            Rectangle()
                .fill(Theme.timberShade)
                .frame(width: max(40, width - 8), height: height * 0.30)
        }
    }
}

private struct ShelfLaneBookmark: View {
    let neighborhood: HomeNeighborhood
    let side: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(hex: neighborhood.washHex))
            if let image = HomeRasterArt.tabEmblemImage(neighborhood) {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(side * 0.14)
            }
        }
        .frame(width: side, height: side)
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color(hex: neighborhood.shadeHex), lineWidth: 2.5)
        )
        .paperLedge(Color(hex: neighborhood.shadeHex), depth: 3)
    }
}

private struct HomeShelfCard: View {
    let entry: GameEntry
    let size: CGSize
    let rewards: HomeRoomRewards
    let isReturned: Bool
    let focus: AccessibilityFocusState<DrawerFocus?>.Binding
    let tap: () -> Void

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let radius = min(22, size.width * 0.19)
        let cardTint = entry.tint.opacity(0.28)
        Button(action: tap) {
            ZStack {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(Theme.cream)
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(cardTint)

                if let image = HomeRasterArt.cottageImage(entry.id) {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                        .padding(.horizontal, size.width * 0.08)
                        .padding(.top, size.height * 0.06)
                        .padding(.bottom, 4)
                } else {
                    entry.icon()
                        .padding(size.width * 0.14)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(isReturned ? Theme.lemonShade : (contrast == .increased ? Theme.ink : Theme.blush),
                            lineWidth: isReturned || contrast == .increased ? 3.5 : 2.5)
            )
            .paperLedge(Theme.timberShade, depth: 3)
            .overlay(alignment: .topTrailing) {
                if rewards.newSticker {
                    HomeStarBadge(scale: min(1, size.width / 118))
                        .offset(x: 4, y: -4)
                } else if rewards.complete {
                    HomeCrownBadge(scale: min(1, size.width / 118))
                        .offset(x: 4, y: -4)
                }
            }
            .overlay(alignment: .topLeading) {
                if rewards.newTreasure {
                    HomeGiftBadge(scale: min(1, size.width / 118))
                        .offset(x: -4, y: -4)
                }
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(entry.title)
        .accessibilityValue(rewards.accessibilityValue)
        .accessibilityIdentifier("chapter." + entry.id)
        .accessibilityFocused(focus, equals: .chapter(entry.id))
    }
}
