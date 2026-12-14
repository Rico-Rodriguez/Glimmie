import SwiftUI

struct PuffyStickerRoom: View {
    let exit: () -> Void
    @StateObject private var store = PuffyStickerStore()
    @State private var page: PuffyStickerPage = .forest
    @State private var selected: Int?
    @State private var drag: Drag?
    @State private var pressed: Int?
    @State private var feedback = PuffyStickerFeedback()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    private struct Drag {
        let id: Int
        let token = UUID()
        let origin: CGPoint
        let scale: Double
        let rotation: Double
        var point: CGPoint
        var lifted = false
        var peel: CGFloat = 0
        var detached = false
    }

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
        .onChange(of: page) { _ in selected = nil; cancelDrag() }
        .onChange(of: scenePhase) { phase in if phase != .active { cancelDrag() } }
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
                    RoundedRectangle(cornerRadius: 22)
                        .strokeBorder(Color(hex: 0xB59A80), style: StrokeStyle(lineWidth: 2, dash: [6, 6]))
                        .frame(width: 82, height: 82).position(point)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
        }
    }

    private var chrome: some View {
        VStack {
            HStack(spacing: 22) {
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
        Button { page = value } label: {
            Image(systemName: icon).font(.system(size: 32, weight: .semibold))
                .foregroundStyle(Theme.ink)
                .frame(width: 92, height: 82)
                .background(page == value ? Color(hex: 0xFFDD98) : Theme.cream, in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Theme.ink, lineWidth: page == value ? 4 : 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(title)
        .accessibilityAddTraits(page == value ? [.isSelected] : [])
    }

    private func stickerFace(_ id: Int) -> some View {
        let key = PuffyStickerArt.catalog(page.rawValue)[id]
        return Canvas { ctx, size in
            PuffyStickerArt.sticker(key, in: CGRect(origin: .zero, size: size), ctx: ctx)
        }
        .frame(width: PuffyBookLayout.stickerSide, height: PuffyBookLayout.stickerSide)
    }

    private func piece(_ id: Int, point: CGPoint, scale: Double = 1, rotation: Double = 0, placed: Bool) -> some View {
        let key = PuffyStickerArt.catalog(page.rawValue)[id]
        let progress: CGFloat = drag?.id == id ? drag?.peel ?? 0 : 0
        let face = PuffyStickerPeel(motion: PuffyStickerMotion(progress: progress, reduceMotion: reduceMotion)) {
            stickerFace(id)
        }
        let landing = PuffyStickerMotion.landingScale(progress: pressed == id ? 0 : 1, reduceMotion: reduceMotion)
        return face
            .rotationEffect(.degrees(rotation))
            .scaleEffect(x: CGFloat(scale) * landing.width, y: CGFloat(scale) * landing.height)
            .opacity(drag?.id == id && drag?.detached == true ? 0 : 1)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("puffy-book"))
                .onChanged { move(id, from: point, scale: scale, rotation: rotation, value: $0) }
                .onEnded { drop(id, placed: placed, value: $0) })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(AccessColor.words(key) + " sticker")
            .accessibilityValue(placed ? "On the page" : "On the sheet")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { if placed { select(id) } else { placeFromSheet(id) } }
            .accessibilityAction(named: "Move left") { edit(id, dx: -0.06) }
            .accessibilityAction(named: "Move right") { edit(id, dx: 0.06) }
            .accessibilityAction(named: "Move up") { edit(id, dy: -0.06) }
            .accessibilityAction(named: "Move down") { edit(id, dy: 0.06) }
            .accessibilityAction(named: "Turn") { edit(id, turn: 30) }
            .accessibilityAction(named: "Change size") { edit(id, resize: true) }
            .accessibilityAction(named: "Return to sheet") { returnPiece(id) }
            .position(point)
    }

    private func move(_ id: Int, from origin: CGPoint, scale: Double, rotation: Double, value: DragGesture.Value) {
        if drag == nil {
            let session = Drag(id: id, origin: origin, scale: scale, rotation: rotation, point: origin)
            drag = session
            feedback.begin(id: session.token)
            pressed = id
        }
        guard var session = drag, session.id == id else { return }
        let delta = value.translation
        let distance = hypot(delta.width, delta.height)
        if !session.lifted && distance > 7 {
            session.lifted = true
            feedback.emit(.lift, for: session.token)
            pressed = nil
        }
        if session.lifted {
            session.peel = max(session.peel, min(1, max(0, (distance - 7) / 17)))
            if session.peel >= 1 && !session.detached {
                session.detached = true
                feedback.emit(.stickyRelease, for: session.token)
            }
            session.point = CGPoint(x: origin.x + delta.width, y: origin.y + delta.height)
        }
        drag = session
    }

    private func drop(_ id: Int, placed: Bool, value: DragGesture.Value) {
        guard let session = drag, session.id == id else { return }
        defer { cancelDrag() }
        let delta = value.translation
        guard session.lifted || hypot(delta.width, delta.height) > 7 else {
            if placed { select(id); feedback.emit(.press, for: session.token) }
            else { placeFromSheet(id, token: session.token) }
            return
        }
        let final = CGPoint(x: session.origin.x + delta.width, y: session.origin.y + delta.height)
        if PuffyBookLayout.sheet.insetBy(dx: -14, dy: -14).contains(final) && placed {
            returnPiece(id, token: session.token)
        } else if PuffyBookLayout.spread.insetBy(dx: -24, dy: -24).contains(final) {
            let p = PuffyBookLayout.normalized(final)
            if store.place(page: page, stickerID: id, x: Double(p.x), y: Double(p.y), scale: session.scale, rotation: session.rotation) {
                select(id)
                if !session.detached {
                    if !session.lifted { feedback.emit(.lift, for: session.token) }
                    feedback.emit(.stickyRelease, for: session.token)
                }
                feedback.emit(.press, for: session.token)
            }
        }
    }

    private func select(_ id: Int) { selected = id }

    private func placeFromSheet(_ id: Int, token: UUID? = nil) {
        let x = 0.24 + Double(id % 4) * 0.16
        let y = id < 4 ? 0.34 : 0.68
        if store.place(page: page, stickerID: id, x: x, y: y, scale: 1, rotation: 0) {
            selected = id
            signal(.press, token: token)
        }
    }

    private func returnPiece(_ id: Int, token: UUID? = nil) {
        guard store.returnToSheet(page: page, stickerID: id) else { return }
        selected = nil
        signal(.return, token: token)
    }

    private func edit(_ id: Int, dx: Double = 0, dy: Double = 0, turn: Double = 0, resize: Bool = false) {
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
