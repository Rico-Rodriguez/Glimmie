import SwiftUI

struct PuffyStickerRoom: View {
    let exit: () -> Void
    @StateObject private var store = PuffyStickerStore()
    @State private var page: PuffyStickerPage = .forest
    @State private var selected: Int?
    @State private var drag: PuffyContact?
    @State private var pressed: Int?
    @State private var settling: Int?
    @State private var landingKey = UUID()
    @State private var feedback = PuffyStickerFeedback()
    @GestureState private var gestureActive = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        DesignCanvas {
            ZStack(alignment: .topLeading) {
                Color(hex: 0xEACAA5)
                spread
                sheet
                ForEach(store.board.placements(on: page)) { p in
                        piece(p.stickerID, point: PuffyBookLayout.point(x: p.x, y: p.y),
                              scale: p.scale, rotation: p.rotation, placed: true)
                }
                if let drag, drag.detached {
                    stickerFace(drag.id)
                        .rotationEffect(.degrees(drag.rotation))
                        .scaleEffect(CGFloat(drag.scale))
                        .position(drag.point)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .zIndex(5)
                }
                chrome.zIndex(6)
            }
            .frame(width: 1024, height: 834)
            .coordinateSpace(name: "puffy-book")
        }
        .onDisappear { cancelDrag() }
        .onChange(of: page) { _ in selected = nil; settling = nil; cancelDrag() }
        .onChange(of: scenePhase) { phase in if phase != .active { cancelDrag() } }
        .onChange(of: gestureActive) { active in
            guard !active, let token = drag?.token else { return }
            // Cancellation may have no onEnded. Give a normal end callback
            // its turn first, then discard only the interrupted contact.
            DispatchQueue.main.async {
                if drag?.token == token { cancelDrag() }
            }
        }
    }

    private var spread: some View {
        let r = PuffyBookLayout.spread
        return ZStack {
            RoundedRectangle(cornerRadius: 24).fill(Color(hex: 0x9C654C)).offset(y: 7)
            Canvas { ctx, size in
                PuffyStickerArt.scene(page.rawValue, in: CGRect(origin: .zero, size: size), ctx: ctx)
            }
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
            RoundedRectangle(cornerRadius: 26).fill(Theme.cream).frame(width: r.width, height: r.height)
                .position(x: r.midX, y: r.midY)
            ForEach(Array(PuffyStickerArt.catalog(page.rawValue).indices), id: \.self) { id in
                let point = PuffyBookLayout.slot(id)
                if store.placement(page: page, stickerID: id) == nil {
                    piece(id, point: point, placed: false)
                } else {
                    stickerFace(id, silhouette: true)
                        .position(point)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
        }
    }

    private var chrome: some View {
        VStack {
            HStack(spacing: 14) {
                HomeButton(size: 84, action: exit)
                Spacer()
                pageButton(.forest, icon: "leaf.fill", title: "Forest")
                pageButton(.princess, icon: "crown.fill", title: "Princess")
                pageButton(.salon, icon: "comb.fill", title: "Salon")
                Spacer()
                if let selected, store.placement(page: page, stickerID: selected) != nil {
                    RoundButton(symbol: "arrow.clockwise", size: 82) { edit(selected, turn: 30) }.accessibilityLabel("Turn sticker")
                    RoundButton(symbol: "arrow.up.left.and.arrow.down.right", size: 82) { edit(selected, resize: true) }.accessibilityLabel("Change sticker size")
                    RoundButton(symbol: "arrow.uturn.backward", size: 82) { returnPiece(selected) }.accessibilityLabel("Return sticker to its sheet")
                }
            }
            if store.status != .ready {
                Image(systemName: "externaldrive.badge.exclamationmark")
                    .font(.system(size: 30, weight: .semibold))
                    .accessibilityLabel("Check saved stickers. Keep the app installed.")
            }
            Spacer(minLength: 0)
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
            Image(systemName: icon).font(.system(size: 32, weight: .semibold))
                .foregroundStyle(Theme.ink)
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
        return Canvas { ctx, size in
            PuffyStickerArt.sticker(key, in: CGRect(origin: .zero, size: size), ctx: ctx, silhouette: silhouette)
        }
        .frame(width: PuffyBookLayout.stickerSide, height: PuffyBookLayout.stickerSide)
    }

    private func piece(_ id: Int, point: CGPoint, scale: Double = 1, rotation: Double = 0, placed: Bool) -> some View {
        let sourcePage = page
        let key = PuffyStickerArt.catalog(sourcePage.rawValue)[id]
        let progress: CGFloat = drag?.id == id ? drag?.peel ?? 0 : 0
        let face = PuffyStickerPeel(motion: PuffyStickerMotion(progress: progress, reduceMotion: reduceMotion)) {
            stickerFace(id)
        }
        let landing = PuffyStickerMotion.landingScale(progress: pressed == id || settling == id ? 0 : 1, reduceMotion: reduceMotion)
        let control = face
            .rotationEffect(.degrees(rotation))
            .scaleEffect(x: CGFloat(scale) * landing.width, y: CGFloat(scale) * landing.height)
            .opacity(drag?.id == id && drag?.detached == true ? 0 : 1)
            .frame(width: PuffyBookLayout.targetSide, height: PuffyBookLayout.targetSide)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("puffy-book"))
                .updating($gestureActive) { _, active, _ in active = true }
                .onChanged { move(id, sourcePage: sourcePage, from: point, scale: scale, rotation: rotation, value: $0) }
                .onEnded { if sourcePage == page { drop(id, placed: placed, value: $0) } })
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
            .accessibilityAction(named: "Move left") { edit(id, dx: -0.06) }
            .accessibilityAction(named: "Move right") { edit(id, dx: 0.06) }
            .accessibilityAction(named: "Move up") { edit(id, dy: -0.06) }
            .accessibilityAction(named: "Move down") { edit(id, dy: 0.06) }
            movement
            .accessibilityAction(named: "Turn") { edit(id, turn: 30) }
            .accessibilityAction(named: "Change size") { edit(id, resize: true) }
            .accessibilityAction(named: "Return to sheet") { returnPiece(id) }
        } else {
            content
        }
    }

    private func move(_ id: Int, sourcePage: PuffyStickerPage, from origin: CGPoint, scale: Double, rotation: Double, value: DragGesture.Value) {
        guard sourcePage == page, scenePhase == .active else { return }
        if drag == nil {
            let session = PuffyContact(id: id, page: page, origin: origin, scale: scale, rotation: rotation)
            drag = session
            feedback.begin(id: session.token)
            pressed = id
        }
        guard var session = drag, session.id == id, session.page == page else { return }
        follow(&session, translation: value.translation)
        drag = session
    }

    private func follow(_ session: inout PuffyContact, translation: CGSize) {
        let wasLifted = session.lifted
        let wasDetached = session.detached
        session.follow(translation)
        if session.lifted && !wasLifted {
            feedback.emit(.lift, for: session.token)
            pressed = nil
        }
        if session.detached && !wasDetached { feedback.emit(.stickyRelease, for: session.token) }
    }

    private func drop(_ id: Int, placed: Bool, value: DragGesture.Value) {
        guard var session = drag, session.id == id, session.page == page else { return }
        defer { cancelDrag() }
        guard scenePhase == .active else { return }
        // A fast flick can cross both thresholds in the final event.
        follow(&session, translation: value.translation)
        switch session.destination(placed: placed) {
        case .tap:
            if placed { select(id); feedback.emit(.press, for: session.token) }
            else { placeFromSheet(id, token: session.token) }
        case .sheet:
            returnPiece(id, token: session.token)
        case .page(let p):
            if store.place(page: page, stickerID: id, x: Double(p.x), y: Double(p.y),
                           scale: session.scale, rotation: session.rotation) {
                if !session.detached { feedback.emit(.stickyRelease, for: session.token) }
                seat(id)
                feedback.emit(.press, for: session.token)
            }
        case .cancel:
            break
        }
    }

    private func select(_ id: Int) { selected = id }

    private func placeFromSheet(_ id: Int, token: UUID? = nil) {
        guard token != nil || drag == nil else { return }
        let x = 0.24 + Double(id % 4) * 0.16
        let y = id < 4 ? 0.34 : 0.68
        if store.place(page: page, stickerID: id, x: x, y: y, scale: 1, rotation: 0) {
            seat(id)
            signal(.press, token: token)
        }
    }

    private func returnPiece(_ id: Int, token: UUID? = nil) {
        guard token != nil || drag == nil else { return }
        guard store.returnToSheet(page: page, stickerID: id) else { return }
        selected = nil
        signal(.return, token: token)
    }

    private func seat(_ id: Int) {
        selected = id
        guard !reduceMotion else { return }
        let key = UUID()
        landingKey = key
        settling = id
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.055) {
            guard landingKey == key, settling == id else { return }
            withAnimation(.spring(response: 0.26, dampingFraction: 0.68)) { settling = nil }
        }
    }

    private func edit(_ id: Int, dx: Double = 0, dy: Double = 0, turn: Double = 0, resize: Bool = false) {
        guard drag == nil else { return }
        guard let p = store.placement(page: page, stickerID: id) else { return }
        let point = PuffyBookLayout.normalized(PuffyBookLayout.point(x: p.x + dx, y: p.y + dy))
        let scale = resize ? (p.scale > 1.15 ? 0.8 : p.scale < 0.9 ? 1 : 1.24) : p.scale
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
        drag = nil
        pressed = nil
    }
}
