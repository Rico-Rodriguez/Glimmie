import SwiftUI

/// The actual Home entry: one scene, with three big direct doors at a time.
/// No room key or progression data is stored here.
struct HomeVillage: View {
    let entries: [GameEntry]
    let returningTo: String?
    let focus: AccessibilityFocusState<DrawerFocus?>.Binding
    let rewardState: (GameEntry) -> String
    let open: (String) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var page = 0
    @State private var departing = false

    private var ordered: [GameEntry] {
        let index = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })
        return HomeVillageLayout.ordered(entries.map(\.id)).compactMap { index[$0] }
    }

    private var pageCount: Int { max(1, (entries.count + HomeVillageLayout.doorsPerPage - 1) / HomeVillageLayout.doorsPerPage) }

    var body: some View {
        GeometryReader { geometry in
            let layout = HomeVillageLayout(size: geometry.size)
            ZStack {
                Canvas { context, size in VillageHomeArt.backdrop(context, size: size) }
                    .accessibilityHidden(true).allowsHitTesting(false)
                doors(layout)
                hero(layout)
                if pageCount > 1 {
                    pageArrow(next: false, layout: layout)
                    pageArrow(next: true, layout: layout)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
        }
        .task(id: returningTo) {
            guard let returningTo,
                  let destination = HomeVillageLayout.page(for: returningTo, in: ordered.map(\.id)) else { return }
            page = destination
            await Task.yield()
            guard !Task.isCancelled else { return }
            focus.wrappedValue = .chapter(returningTo)
        }
    }

    private func doors(_ layout: HomeVillageLayout) -> some View {
        let visible = Array(ordered.dropFirst(page * HomeVillageLayout.doorsPerPage).prefix(HomeVillageLayout.doorsPerPage))
        return ForEach(Array(visible.enumerated()), id: \.element.id) { index, entry in
            door(entry, index: index, layout: layout)
                .position(layout.doorCenter(index))
        }
    }

    private func door(_ entry: GameEntry, index: Int, layout: HomeVillageLayout) -> some View {
        let trims: [VillageHomeArt.Door] = [.puffy, .dressUp, .play]
        let pane = layout.doorWidth * 0.46
        let rewards = rewardState(entry)
        return Button {
            guard !departing else { return }
            departing = true
            open(entry.id)
        } label: {
            ZStack {
                Canvas { context, size in VillageHomeArt.door(context, size: size, kind: trims[index]) }
                entry.icon()
                    .frame(width: 300, height: 300)
                    .scaleEffect(pane / 300)
                    .frame(width: pane, height: pane)
                    .position(x: layout.doorWidth / 2, y: layout.doorHeight * 0.66)
                if !rewards.isEmpty {
                    ChromeIcon(name: "sparkle", size: 15)
                        .foregroundStyle(Theme.ink)
                        .frame(width: 26, height: 26)
                        .background(Theme.cream, in: Circle())
                        .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 1.7))
                        .position(x: layout.doorWidth - 17, y: 20)
                        .allowsHitTesting(false)
                }
            }
            .frame(width: layout.doorWidth, height: layout.doorHeight)
            .contentShape(Rectangle())
            .accessibilityHidden(true)
        }
        .buttonStyle(Squish())
        .accessibilityLabel(entry.title)
        .accessibilityValue(rewards)
        .accessibilityIdentifier("chapter." + entry.id)
        .accessibilityFocused(focus, equals: .chapter(entry.id))
    }

    private func hero(_ layout: HomeVillageLayout) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 12, paused: reduced)) { sample in
            let t = sample.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4)
            Canvas { context, size in VillageHomeArt.hero(context, size: size, blink: !reduced && t < 0.15) }
                .scaleEffect(x: 1, y: reduced ? 1 : 1 + 0.016 * sin(t * .pi / 2), anchor: .bottom)
        }
        .frame(width: layout.heroSide, height: layout.heroSide)
        .position(layout.heroCenter)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func pageArrow(next: Bool, layout: HomeVillageLayout) -> some View {
        Button {
            guard !departing else { return }
            page = (page + (next ? 1 : pageCount - 1)) % pageCount
            Sound.shared.play(.flip, volume: 0.24)
            Sound.shared.tap()
        } label: {
            ChromeIcon(name: next ? "chevron.right" : "chevron.left", size: 21)
                .foregroundStyle(Theme.ink)
                .frame(width: HomeVillageLayout.arrowSide, height: HomeVillageLayout.arrowSide)
                .background(Theme.cream, in: Circle())
                .overlay(Circle().strokeBorder(Theme.ink, lineWidth: 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(next ? "Next story doors" : "Previous story doors")
        .accessibilityValue("Page \(page + 1) of \(pageCount)")
        .position(layout.arrowCenter(next: next))
    }
}
