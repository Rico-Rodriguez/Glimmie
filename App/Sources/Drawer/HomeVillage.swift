import SwiftUI

/// Full-viewport illustrated Bluey storybook neighborhood village with grounded cottages,
/// an interactive seated puppy mascot, and gentle swipe paging across the 4 neighborhoods.
struct HomeVillage: View {
    let entries: [GameEntry]
    let neighborhood: HomeNeighborhood
    let returningTo: String?
    let focus: AccessibilityFocusState<DrawerFocus?>.Binding
    let rewardFlags: (GameEntry) -> HomeRoomRewards
    let onChangeNeighborhood: (HomeNeighborhood) -> Void
    let open: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var departing = false
    @State private var mascotWaving = false
    @State private var waveNonce = 0

    private var visibleEntries: [GameEntry] {
        let byID = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })
        return neighborhood.roomIDs.compactMap { byID[$0] }
    }

    var body: some View {
        GeometryReader { geo in
            let layout = HomeVillageLayout(size: geo.size)
            ZStack {
                VillageSceneBackdrop(neighborhood: neighborhood, reduced: reduced)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)

                cottagesLayer(layout)

                HomeMascotView(
                    rect: layout.mascotRect,
                    waving: mascotWaving,
                    waveNonce: waveNonce,
                    reduced: reduced,
                    onTap: triggerMascotWave
                )
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 36, coordinateSpace: .local)
                    .onEnded { value in
                        guard abs(value.translation.width) > abs(value.translation.height) * 1.25 else { return }
                        if value.translation.width < -36 {
                            switchNeighborhood(neighborhood.next())
                        } else if value.translation.width > 36 {
                            switchNeighborhood(neighborhood.previous())
                        }
                    }
            )
        }
        .onAppear {
            departing = false
        }
        .onChange(of: neighborhood) { _ in
            departing = false
        }
        .task(id: returningTo) {
            departing = false
            guard let returningTo,
                  neighborhood.roomIDs.contains(returningTo) else { return }
            await Task.yield()
            guard !Task.isCancelled else { return }
            focus.wrappedValue = .chapter(returningTo)
        }
    }

    @ViewBuilder
    private func cottagesLayer(_ layout: HomeVillageLayout) -> some View {
        let rooms = visibleEntries
        ForEach(Array(rooms.enumerated()), id: \.element.id) { index, entry in
            let rect = layout.cottageRect(at: index, count: rooms.count)
            HomeCottageButton(
                entry: entry,
                rect: rect,
                rewards: rewardFlags(entry),
                isReturned: returningTo == entry.id,
                focus: focus
            ) {
                guard !departing else { return }
                departing = true
                open(entry.id)
            }
        }
    }

    private func switchNeighborhood(_ target: HomeNeighborhood) {
        guard target != neighborhood else { return }
        HomeAudio.shared.play(.lane, volume: 0.45)
        withAnimation(reduced ? nil : .easeOut(duration: 0.22)) {
            onChangeNeighborhood(target)
        }
    }

    private func triggerMascotWave() {
        waveNonce &+= 1
        let currentNonce = waveNonce
        HomeAudio.shared.play(.mascot, volume: 0.6)
        withAnimation(reduced ? nil : .spring(response: 0.24, dampingFraction: 0.65)) {
            mascotWaving = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.72) {
            guard waveNonce == currentNonce else { return }
            withAnimation(reduced ? nil : .easeOut(duration: 0.18)) {
                mascotWaving = false
            }
        }
    }
}

private struct VillageSceneBackdrop: View {
    let neighborhood: HomeNeighborhood
    let reduced: Bool

    var body: some View {
        ZStack {
            Canvas { context, size in
                let rect = CGRect(origin: .zero, size: size)
                if !HomeRasterArt.drawBackdrop(neighborhood, in: rect, ctx: context) {
                    VillageHomeArt.backdrop(context, size: size, neighborhood: neighborhood)
                }
            }
            if !reduced {
                TimelineView(.animation(minimumInterval: 1.0 / 12, paused: reduced)) { sample in
                    let t = sample.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, size in
                        // Subtle warm sunlit sparkle dust over distant meadow air
                        for i in 0..<5 {
                            let phase = t * 0.45 + Double(i) * 1.35
                            let x = size.width * (0.16 + CGFloat(i) * 0.17 + 0.015 * CGFloat(cos(phase)))
                            let y = size.height * (0.18 + CGFloat(i % 2) * 0.11 + 0.012 * CGFloat(sin(phase * 1.2)))
                            let alpha = 0.20 + 0.16 * sin(phase * 1.6)
                            StorybookArt.sparkle(ctx, at: CGPoint(x: x, y: y), radius: 5.5, color: Theme.cream, opacity: max(0.05, alpha))
                        }
                    }
                    .allowsHitTesting(false)
                }
            }
        }
    }
}

private struct HomeCottageButton: View {
    let entry: GameEntry
    let rect: CGRect
    let rewards: HomeRoomRewards
    let isReturned: Bool
    let focus: AccessibilityFocusState<DrawerFocus?>.Binding
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            ZStack(alignment: .bottom) {
                // Grounded contact shadow directly beneath the doorstep stone plinth
                Ellipse()
                    .fill(Color(hex: 0x745E46, alpha: 0.22))
                    .frame(width: rect.width * 0.84, height: max(7, rect.height * 0.05))
                    .offset(y: -rect.height * 0.008)

                cottagePicture
                    .frame(width: rect.width, height: rect.height)
                    .overlay(alignment: .topTrailing) {
                        rewardCornerBadge
                    }
                    .overlay(alignment: .topLeading) {
                        if rewards.newTreasure {
                            HomeGiftBadge(scale: min(1, rect.width / 160))
                                .offset(x: rect.width * 0.04, y: rect.height * 0.06)
                        }
                    }
                    .overlay(alignment: .bottom) {
                        if isReturned {
                            Capsule()
                                .fill(Theme.lemon)
                                .frame(width: rect.width * 0.36, height: 4)
                                .overlay(Capsule().stroke(Theme.ink.opacity(0.45), lineWidth: 1))
                                .offset(y: 2)
                        }
                    }
            }
            .frame(width: rect.width, height: rect.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(Squish())
        .position(x: rect.midX, y: rect.midY)
        .accessibilityLabel(entry.title)
        .accessibilityValue(rewards.accessibilityValue)
        .accessibilityIdentifier("chapter." + entry.id)
        .accessibilityFocused(focus, equals: .chapter(entry.id))
    }

    @ViewBuilder
    private var cottagePicture: some View {
        if let image = HomeRasterArt.cottageImage(entry.id) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: rect.width, height: rect.height, alignment: .bottom)
        } else {
            Canvas { context, size in
                VillageHomeArt.door(context, size: size, kind: .puffy)
                let side = size.width * 0.46
                let signRect = CGRect(x: (size.width - side) * 0.5, y: size.height * 0.52 - side * 0.5, width: side, height: side)
                VillageDoorIcons.draw(entry.id, in: signRect, ctx: context)
            }
        }
    }

    @ViewBuilder
    private var rewardCornerBadge: some View {
        let badgeScale = min(1, rect.width / 160)
        if rewards.newSticker {
            HomeStarBadge(scale: badgeScale)
                .offset(x: -rect.width * 0.04, y: rect.height * 0.06)
        } else if rewards.complete {
            HomeCrownBadge(scale: badgeScale)
                .offset(x: -rect.width * 0.04, y: rect.height * 0.06)
        }
    }
}

private struct HomeMascotView: View {
    let rect: CGRect
    let waving: Bool
    let waveNonce: Int
    let reduced: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            TimelineView(.animation(minimumInterval: 1.0 / 12, paused: reduced && !waving)) { sample in
                let t = sample.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4.2)
                let blinking = !waving && !reduced && t < 0.16
                let pose: HomeRasterArt.MascotPose = waving ? .wave : (blinking ? .blink : .awake)
                let breathe: CGFloat = (reduced || waving) ? 1 : 1 + 0.014 * CGFloat(sin(t * .pi * 2 / 4.2))
                ZStack(alignment: .bottom) {
                    Ellipse()
                        .fill(Color(hex: 0x60563C, alpha: 0.24))
                        .frame(width: rect.width * 0.72, height: max(6, rect.height * 0.084))
                        .offset(y: -rect.height * 0.012)

                    if let image = HomeRasterArt.mascotImage(pose) {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: rect.width, height: rect.height, alignment: .bottom)
                            .scaleEffect(x: 1, y: breathe, anchor: .bottom)
                            .offset(y: waving && !reduced ? -4 : 0)
                    } else {
                        Canvas { ctx, size in
                            VillageHomeArt.hero(ctx, size: size, blink: blinking)
                        }
                        .frame(width: rect.width, height: rect.height)
                    }

                    if waving && !reduced {
                        SparkleBurst(colors: [Theme.lemon, Theme.pink, Theme.cream], count: 6, radius: rect.width * 0.56)
                            .id(waveNonce)
                            .frame(width: rect.width, height: rect.height)
                    }
                }
            }
            .frame(width: rect.width, height: rect.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(Squish())
        .position(x: rect.midX, y: rect.midY)
        .accessibilityLabel("Glimmie Puppy")
        .accessibilityHint("Tap to wave hello")
        .accessibilityIdentifier("drawer.mascot")
    }
}

struct HomeStarBadge: View {
    var scale: CGFloat = 1
    var body: some View {
        ZStack {
            Circle().fill(Theme.lilac)
            ChromeIcon(name: "star.fill", size: 17)
                .foregroundStyle(Theme.lemon)
        }
        .frame(width: 32, height: 32)
        .overlay(Circle().stroke(Theme.cream, lineWidth: 2.8))
        .paperLedge(Theme.lilacShade, depth: 2.5)
        .scaleEffect(scale)
        .allowsHitTesting(false)
    }
}

struct HomeCrownBadge: View {
    var scale: CGFloat = 1
    var body: some View {
        ZStack {
            Circle().fill(Theme.lemonWash)
            ChromeIcon(name: "crown.fill", size: 17)
                .foregroundStyle(Theme.lemonShade)
        }
        .frame(width: 30, height: 30)
        .overlay(Circle().stroke(Theme.cream, lineWidth: 2.8))
        .paperLedge(depth: 2.5)
        .scaleEffect(scale)
        .allowsHitTesting(false)
    }
}

struct HomeGiftBadge: View {
    var scale: CGFloat = 1
    var body: some View {
        ZStack {
            Circle().fill(Theme.pink)
            ChromeIcon(name: "gift.fill", size: 17)
                .foregroundStyle(Theme.cream)
        }
        .frame(width: 32, height: 32)
        .overlay(Circle().stroke(Theme.cream, lineWidth: 2.8))
        .paperLedge(Theme.pinkShade, depth: 2.5)
        .scaleEffect(scale)
        .allowsHitTesting(false)
    }
}
