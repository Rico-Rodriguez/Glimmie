import SwiftUI

struct PuffyStickerRoom: View {
    let exit: () -> Void
    @StateObject private var store = PuffyStickerStore()
    @AppStorage("puffy-stickers.lastPage") private var page: PuffyStickerPage = .forest
    @State private var selected: Int?
    @State private var drag: PuffyContact?
    // Only the floating face observes per-frame changes after detachment.
    @State private var flight = PuffyFlight()
    @State private var pressed: Int?
    @State private var settling: Int?
    @State private var landingKey = UUID()
    @State private var feedback = PuffyStickerFeedback()
    @State private var sparkle: Int?
    @State private var travelling: Int?
    @State private var arrival = CGSize.zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        DesignCanvas {
            ZStack(alignment: .topLeading) {
                Color(hex: 0xF5DEB8)
                spread
                sheet
                ForEach(store.board.placements(on: page)) { p in
                    piece(p.stickerID, point: PuffyBookLayout.point(x: p.x, y: p.y),
                          scale: p.scale, rotation: p.rotation, placed: true)
                }
                PuffyTouchSurface(begin: begin, update: update, cancel: cancelDrag)
                    .frame(width: 1024, height: 834)
                    .accessibilityHidden(true)
                PuffyFlyingFace(flight: flight)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .zIndex(5)
                chrome.zIndex(6)
            }
            .frame(width: 1024, height: 834)
        }
        .background(Color(hex: 0xF5DEB8).ignoresSafeArea())
        .onAppear { PuffyStickerPlayer.shared.prepare() }
        .onDisappear {
            clearEffects()
            cancelDrag()
            PuffyStickerPlayer.shared.stop()
        }
        .onChange(of: page) { _ in selected = nil; clearEffects(); cancelDrag() }
        .onChange(of: scenePhase) { phase in if phase != .active { clearEffects(); cancelDrag() } }
    }

    private var spread: some View {
        let r = PuffyBookLayout.spread
        return ZStack {
            RoundedRectangle(cornerRadius: 24).fill(Color(hex: 0x9C654C)).offset(y: 7)
            PuffyScenery(page: page).equatable()
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.cream, lineWidth: 4))
            Capsule().fill(Color(hex: 0xB58A69)).frame(width: 4, height: r.height - 14)
            Capsule().fill(Theme.cream).frame(width: 2, height: r.height - 18).offset(x: 3)
        }
        .frame(width: r.width, height: r.height)
        .position(x: r.midX, y: r.midY)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var sheet: some View {
        let r = PuffyBookLayout.sheet
        return ZStack {
            RoundedRectangle(cornerRadius: 26).fill(Color(hex: 0xAC865F)).frame(width: r.width, height: r.height)
                .position(x: r.midX, y: r.midY + 6)
            RoundedRectangle(cornerRadius: 26)
                .fill(Color(hex: page == .forest ? 0x42968C : page == .princess ? 0x9766A0 : 0xCA577B))
                .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Theme.cream, lineWidth: 5))
                .overlay {
                    RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(Theme.cream.opacity(0.65), style: StrokeStyle(lineWidth: 2, dash: [5, 6]))
                        .padding(10)
                }
                .frame(width: r.width, height: r.height)
                .position(x: r.midX, y: r.midY)
            ForEach(Array(PuffyStickerArt.catalog(page.rawValue).indices), id: \.self) { id in
                let point = PuffyBookLayout.slot(id)
                let onSheet = store.placement(page: page, stickerID: id) == nil
                if !onSheet || (drag?.id == id && drag?.lifted == true) {
                    stickerFace(id, silhouette: true)
                        .brightness(drag?.id == id && drag?.lifted == true ? 0.14 : 0)
                        .position(point)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
                if onSheet { piece(id, point: point, placed: false) }
            }
        }
    }

    private var chrome: some View {
        VStack {
            HStack(spacing: 14) {
                HomeButton(size: 84, action: exit)
                Spacer(minLength: 0)
                pageButton(.forest, icon: "fox", title: "Forest")
                pageButton(.princess, icon: "crown", title: "Princess")
                pageButton(.salon, icon: "comb", title: "Salon")
                Spacer(minLength: 0)
                HStack(spacing: 14) {
                    if let selected, store.placement(page: page, stickerID: selected) != nil {
                        RoundButton(symbol: "arrow.clockwise", size: 110) { edit(selected, turn: 30) }.accessibilityLabel("Turn sticker")
                        RoundButton(symbol: "arrow.up.left.and.arrow.down.right", size: 110) { edit(selected, resize: true) }.accessibilityLabel("Change sticker size")
                        RoundButton(symbol: "tray.and.arrow.down.fill", size: 110) { returnPiece(selected) }.accessibilityLabel("Return sticker to its sheet")
                    }
                }
                .frame(width: 374)
            }
            Spacer(minLength: 0)
            if store.status != .ready {
                Image(systemName: "externaldrive.badge.exclamationmark")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .accessibilityLabel("Check saved stickers. Keep the app installed.")
                    .padding(.bottom, 34)
            }
        }
        .padding(.horizontal, 28)
        .padding(.top, 22)
    }

    private func pageButton(_ value: PuffyStickerPage, icon: String, title: String) -> some View {
        Button {
            guard page != value else { return }
            cancelDrag()
            page = value
        } label: {
            PuffyFace(key: icon)
                .frame(width: 90, height: 90)
                .frame(width: PuffyBookLayout.targetSide, height: PuffyBookLayout.targetSide)
                .background(page == value ? Color(hex: 0xFFDD98) : Theme.cream, in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Theme.ink, lineWidth: page == value ? 4 : 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(title)
        .accessibilityAddTraits(page == value ? [.isSelected] : [])
    }

    private func stickerFace(_ id: Int, silhouette: Bool = false) -> some View {
        let key = PuffyStickerArt.catalog(page.rawValue)[id]
        return PuffyFace(key: key, silhouette: silhouette).equatable()
            .frame(width: PuffyBookLayout.stickerSide, height: PuffyBookLayout.stickerSide)
    }

    private func piece(_ id: Int, point: CGPoint, scale: Double = 1, rotation: Double = 0, placed: Bool) -> some View {
        let key = PuffyStickerArt.catalog(page.rawValue)[id]
        let progress: CGFloat = drag?.id == id ? drag?.peel ?? 0 : 0
        let corner: PuffyStickerMotion.Corner = (drag?.translation.width ?? 0) > 0 ? .bottomLeading : .bottomTrailing
        let motion = PuffyStickerMotion(progress: progress, corner: corner, reduceMotion: reduceMotion)
        let face = PuffyStickerPeel(motion: motion) {
            stickerFace(id)
        }
        let landing = PuffyStickerMotion.landingScale(progress: pressed == id || settling == id ? 0 : 1, reduceMotion: reduceMotion)
        let active = drag?.id == id && drag?.lifted == true
        let pull = active ? drag?.translation ?? .zero : .zero
        let movingFace = face
            .shadow(color: Theme.ink.opacity(0.17 + 0.09 * Double(progress)), radius: 1.8 + 6 * progress, y: 3 + 9 * progress)
            .overlay {
                if selected == id && placed && drag == nil {
                    Circle().strokeBorder(Theme.cream, lineWidth: 3)
                        .overlay(Circle().strokeBorder(Theme.ink, style: StrokeStyle(lineWidth: 1.6, dash: [5, 6])))
                        .padding(-5)
                }
            }
            .rotationEffect(.degrees(rotation))
            .scaleEffect(x: CGFloat(scale) * landing.width, y: CGFloat(scale) * landing.height)
            .offset(active ? pull : travelling == id ? arrival : .zero)
            .opacity(active && drag?.detached == true ? 0 : 1)
            .overlay {
                if placed && sparkle == id && !reduceMotion {
                    SparkleBurst(count: 5, radius: 75).id(landingKey)
                }
            }
        let control = movingFace
            .frame(width: PuffyBookLayout.targetSide, height: PuffyBookLayout.targetSide)
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(AccessColor.words(key) + " sticker")
            .accessibilityValue(placed ? "On the page" : "On the sheet")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { if placed { select(id) } else { placeFromSheet(id) } }
        return stickerActions(control, id: id, placed: placed).position(point)
    }

    @ViewBuilder
    private func stickerActions<Content: View>(_ content: Content, id: Int, placed: Bool) -> some View {
        if placed {
            let movement = content
            .accessibilityAction(named: Text("Move left")) { edit(id, dx: -0.06) }
            .accessibilityAction(named: Text("Move right")) { edit(id, dx: 0.06) }
            .accessibilityAction(named: Text("Move up")) { edit(id, dy: -0.06) }
            .accessibilityAction(named: Text("Move down")) { edit(id, dy: 0.06) }
            movement
            .accessibilityAction(named: Text("Turn")) { edit(id, turn: 30) }
            .accessibilityAction(named: Text("Change size")) { edit(id, resize: true) }
            .accessibilityAction(named: Text("Return to sheet")) { returnPiece(id) }
        } else {
            content
        }
    }

    private func begin(_ point: CGPoint) -> UUID? {
        guard scenePhase == .active, drag == nil, store.status != .protected else { return nil }
        guard let session = PuffyBookLayout.contact(at: point, page: page, board: store.board) else {
            selected = nil
            return nil
        }
        clearEffects()
        drag = session
        pressed = session.id
        feedback.begin(id: session.token)
        return session.token
    }

    private func update(_ token: UUID, _ translation: CGSize, _ previous: CGSize?, _ current: CGSize?, _ ended: Bool) {
        guard var session = flight.contact ?? drag, session.token == token, session.page == page, scenePhase == .active else { return }
        let wasLifted = session.lifted
        let wasDetached = session.detached
        session.follow(translation)
        if let previous, let current, previous != current {
            session.transform(from: previous, to: current)
        }
        if session.lifted && !wasLifted {
            feedback.emit(.lift, for: session.token)
            pressed = nil
        }
        if session.detached && !wasDetached { feedback.emit(.stickyRelease, for: session.token) }
        if !ended {
            if session.detached { flight.contact = session }
            if !wasDetached { drag = session }
            return
        }
        defer { cancelDrag() }
        let id = session.id
        let placed = store.placement(page: page, stickerID: id) != nil
        switch session.destination(placed: placed) {
        case .tap:
            if placed { select(id); feedback.emit(.press, for: session.token) }
            else { placeFromSheet(id, token: session.token) }
        case .sheet:
            returnPiece(id, token: session.token, from: session.point)
        case .page(let p):
            if store.place(page: page, stickerID: id, x: Double(p.x), y: Double(p.y),
                           scale: session.scale, rotation: session.rotation) {
                if !session.detached { feedback.emit(.stickyRelease, for: session.token) }
                seat(id, from: session.point, token: session.token)
            }
        case .cancel:
            break
        }
    }

    private func select(_ id: Int) { selected = id }

    private func placeFromSheet(_ id: Int, token: UUID? = nil) {
        guard token != nil || drag == nil else { return }
        let p = PuffyBookLayout.suggestion(page: page, id: id)
        let home = PuffyBookLayout.normalized(p, scale: 1)
        if store.place(page: page, stickerID: id, x: Double(home.x), y: Double(home.y)) {
            seat(id, from: PuffyBookLayout.slot(id), token: token)
        }
    }

    private func returnPiece(_ id: Int, token: UUID? = nil, from: CGPoint? = nil) {
        guard token != nil || drag == nil else { return }
        guard let piece = store.placement(page: page, stickerID: id),
              store.returnToSheet(page: page, stickerID: id) else { return }
        selected = nil
        let slot = PuffyBookLayout.slot(id)
        let origin = from ?? PuffyBookLayout.point(x: piece.x, y: piece.y)
        settle(id, offset: CGSize(width: origin.x - slot.x, height: origin.y - slot.y), phase: .return, token: token)
    }

    private func seat(_ id: Int, from start: CGPoint, token: UUID?) {
        selected = id
        guard let p = store.placement(page: page, stickerID: id) else { return }
        let center = PuffyBookLayout.point(x: p.x, y: p.y)
        settle(id, offset: CGSize(width: start.x - center.x, height: start.y - center.y), phase: .press, token: token)
    }

    private func clearEffects() {
        landingKey = UUID()
        travelling = nil
        settling = nil
        sparkle = nil
    }

    private func settle(_ id: Int, offset: CGSize, phase: PuffyStickerFeedback.Phase, token: UUID?) {
        clearEffects()
        guard !reduceMotion else { signal(phase, token: token); return }
        let key = landingKey
        let travel = hypot(offset.width, offset.height) > 90
        arrival = offset
        travelling = id
        if !travel {
            settling = id
            signal(phase, token: token)
        }
        // Always commit before animating. A page change, interruption or a new
        // touch invalidates both the delayed sound and the remaining animation.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.016) {
            guard landingKey == key else { return }
            let easing: Animation = travel ? .easeOut(duration: 0.21) : .spring(response: 0.21, dampingFraction: 0.82)
            withAnimation(easing) { travelling = nil }
        }
        let delay = travel ? 0.21 : 0.0
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard landingKey == key, drag == nil else { return }
            if travel {
                settling = id
                signal(phase)
            }
            if phase == .press { sparkle = id }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay + 0.055) {
            guard landingKey == key, settling == id else { return }
            withAnimation(.spring(response: 0.26, dampingFraction: 0.68)) { settling = nil }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay + 0.66) {
            if landingKey == key { sparkle = nil }
        }
    }

    private func edit(_ id: Int, dx: Double = 0, dy: Double = 0, turn: Double = 0, resize: Bool = false) {
        guard drag == nil else { return }
        guard let p = store.placement(page: page, stickerID: id) else { return }
        clearEffects()
        let scale = resize ? (p.scale > 1.15 ? 0.8 : p.scale < 0.9 ? 1 : 1.24) : p.scale
        let point = PuffyBookLayout.normalized(PuffyBookLayout.point(x: p.x + dx, y: p.y + dy), scale: scale)
        let angle = (p.rotation + turn + 540).truncatingRemainder(dividingBy: 360) - 180
        if store.place(page: page, stickerID: id, x: Double(point.x), y: Double(point.y), scale: scale, rotation: angle) {
            selected = id
            signal(.press)
        }
    }

    private func signal(_ phase: PuffyStickerFeedback.Phase, token: UUID? = nil) {
        if let token { feedback.emit(phase, for: token); return }
        let next = UUID()
        feedback.begin(id: next)
        feedback.emit(phase, for: next)
        feedback.end(id: next)
    }

    private func cancelDrag() {
        if let drag { feedback.end(id: drag.token) }
        flight.contact = nil
        drag = nil
        pressed = nil
    }
}

private final class PuffyFlight: ObservableObject {
    @Published var contact: PuffyContact?
}

private struct PuffyFlyingFace: View {
    @ObservedObject var flight: PuffyFlight

    var body: some View {
        if let drag = flight.contact {
            PuffyFace(key: PuffyStickerArt.catalog(drag.page.rawValue)[drag.id]).equatable()
                .frame(width: PuffyBookLayout.stickerSide, height: PuffyBookLayout.stickerSide)
                .rotationEffect(.degrees(drag.rotation))
                .scaleEffect(CGFloat(drag.scale))
                .shadow(color: Theme.ink.opacity(0.28), radius: 9, x: 2, y: 13)
                .position(drag.point)
        }
    }
}
