import SwiftUI

/// Clean simple home picker: every game visible at once as a big picture tile.
/// No neighborhoods, no village, no hidden navigation. A nonreader taps a picture.
struct HomeRoomPicker: View {
    let entries: [GameEntry]
    let returningTo: String?
    let focus: AccessibilityFocusState<DrawerFocus?>.Binding
    let rewardFlags: (GameEntry) -> HomeRoomRewards
    let open: (String) -> Void

    @State private var departing = false

    var body: some View {
        GeometryReader { geo in
            let layout = DrawerLayout.best(count: entries.count, in: geo.size)
            let rows = DrawerLayout.split(entries, columns: layout.columns)
            ZStack {
                DrawerBackground().accessibilityHidden(true).allowsHitTesting(false)
                VStack(spacing: layout.rowGap) {
                    ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                        HStack(spacing: layout.columnGap) {
                            ForEach(row) { entry in
                                tile(entry, side: layout.tile)
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, layout.gutter)
                .padding(.vertical, layout.verticalInset)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .onAppear { departing = false }
        .task(id: returningTo) {
            departing = false
            guard let returningTo, entries.contains(where: { $0.id == returningTo }) else { return }
            await Task.yield()
            guard !Task.isCancelled else { return }
            focus.wrappedValue = .chapter(returningTo)
        }
    }

    private func tile(_ entry: GameEntry, side: CGFloat) -> some View {
        let rewards = rewardFlags(entry)
        let radius = min(28, side * 0.18)
        return Button {
            guard !departing else { return }
            departing = true
            open(entry.id)
        } label: {
            VStack(spacing: 2) {
                ZStack {
                    RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Theme.cream)
                    RoundedRectangle(cornerRadius: radius, style: .continuous).fill(entry.tint.opacity(0.30))
                    entry.icon().padding(side * 0.10)
                }
                .frame(width: side, height: side)
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(returningTo == entry.id ? Theme.lemonShade : Theme.blush,
                                lineWidth: returningTo == entry.id ? 4 : 2.5)
                )
                .paperLedge(depth: 3)
                .overlay(alignment: .topTrailing) {
                    if rewards.hasAnyHighlight {
                        Circle().fill(Theme.lemon)
                            .frame(width: 18, height: 18)
                            .overlay(Circle().stroke(Theme.cream, lineWidth: 2))
                            .offset(x: 4, y: -4)
                    }
                }
                Text(entry.title)
                    .font(.system(size: max(13, min(20, side * 0.11)), weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(width: side)
            }
        }
        .buttonStyle(Squish())
        .accessibilityLabel(entry.title)
        .accessibilityValue(rewards.accessibilityValue)
        .accessibilityIdentifier("chapter." + entry.id)
        .accessibilityFocused(focus, equals: .chapter(entry.id))
    }
}
