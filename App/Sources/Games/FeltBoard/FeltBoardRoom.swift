import SwiftUI

enum FeltBoardGame {
    static let entry = GameEntry(
        id: "felt-board", title: "Felt Board", tint: Color(hex: 0xE8BEA1),
        icon: { AnyView(FeltBoardTile()) },
        play: { exit in AnyView(FeltBoardRoom(exit: exit)) }
    )
}

private struct FeltBoardTile: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 46).fill(Color(hex: 0x6E9182)).padding(39)
            RoundedRectangle(cornerRadius: 38).strokeBorder(Theme.cream, style: StrokeStyle(lineWidth: 4, dash: [8, 7])).padding(50)
            ChromeIcon(name: "heart.fill", size: 102).foregroundStyle(Color(hex: 0xE69A91)).offset(x: -30, y: 11)
            ChromeIcon(name: "star.fill", size: 73).foregroundStyle(Color(hex: 0xF9DB8F)).offset(x: 49, y: -24)
        }
        .accessibilityHidden(true)
    }
}

struct FeltBoardLayout {
    let size: CGSize
    static let chromeHeight: CGFloat = 59
    var trayWidth: CGFloat { max(74, min(148, size.width * 0.18)) }
    var board: CGRect { CGRect(x: 0, y: 0, width: max(1, size.width - trayWidth), height: size.height) }
    var tray: CGRect { CGRect(x: board.maxX, y: 0, width: trayWidth, height: size.height) }
    var pieceSide: CGFloat { min(96, max(50, size.height * 0.20)) }

    func slot(_ id: Int) -> CGPoint {
        CGPoint(x: tray.midX, y: (CGFloat(id) * 2 + 1) / 8 * tray.height)
    }

    func position(x: Double, y: Double) -> CGPoint {
        let p = CGPoint(x: board.minX + CGFloat(x) * board.width,
                        y: board.minY + CGFloat(y) * board.height)
        return pin(p)
    }

    func normalized(_ p: CGPoint) -> CGPoint {
        let safe = pin(p)
        return CGPoint(x: (safe.x - board.minX) / max(1, board.width),
                       y: (safe.y - board.minY) / max(1, board.height))
    }

    func suggestion(_ id: Int) -> CGPoint {
        position(x: id.isMultiple(of: 2) ? 0.29 : 0.69, y: id < 2 ? 0.42 : 0.72)
    }

    private func pin(_ p: CGPoint) -> CGPoint {
        var centered = FeltBoardMotion(contact: p, center: p)
        return centered.follow(p, in: board, radius: pieceSide / 2) ?? p
    }
}

private struct FeltBoardRoom: View {
    let exit: () -> Void
    @StateObject private var store = FeltBoardStore()
    @State private var scene: FeltBoardScene = .princess
    @State private var chooser = false
    @State private var selected: Int?
    @State private var contact: Contact?
    @State private var landing: Landing?
    @State private var saveNotice = false
    @State private var feedback = FeltBoardFeedback()
    @GestureState private var touchActive = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase

    private struct Contact {
        let token = UUID()
        let id: Int
        let page: FeltBoardScene
        let placed: Bool
        var motion: FeltBoardMotion
        var center: CGPoint
    }

    private struct Landing: Identifiable {
        let id = UUID()
        let piece: Int
        let time = Date()
    }

    var body: some View {
        GeometryReader { geo in
            let size = CGSize(width: geo.size.width, height: max(1, geo.size.height - FeltBoardLayout.chromeHeight))
            let layout = FeltBoardLayout(size: size)
            VStack(spacing: 0) {
                chrome
                if chooser { picker(size: size) }
                else { stage(layout) }
            }
            .background(Theme.cream.ignoresSafeArea())
            .onChange(of: geo.size) { _ in cancel(); landing = nil }
        }
        .onChange(of: touchActive) { active in
            guard !active, let token = contact?.token else { return }
            DispatchQueue.main.async {
                if contact?.token == token && !touchActive { cancel() }
            }
        }
        .onChange(of: phase) { next in if next != .active { cancel(); landing = nil } }
        .onDisappear { cancel() }
        .onAppear { _ = FeltBoardAudio.shared }
        .alert("Check saved felt board", isPresented: $saveNotice) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("This change could not be saved. Your earlier felt board is still kept. Ask a grown-up to check device space.")
        }
    }

    private var chrome: some View {
        HStack(spacing: 8) {
            control("house.fill", label: "Home") { cancel(); exit(); PlayControlFeedback.turn() }
            control("square.grid.2x2.fill", label: chooser ? "Back to the felt board" : "Choose a felt board") {
                cancel()
                landing = nil
                chooser.toggle()
                PlayControlFeedback.turn()
            }
            Spacer(minLength: 0)
            if !chooser {
                if store.board.canUndo(scene: scene) {
                    control("arrow.uturn.left", label: "Undo felt piece change") {
                        guard contact == nil else { return }
                        let saved = store.undo(scene: scene)
                        if saved { selected = nil; landing = nil }
                        PlayControlFeedback.history(saved: saved)
                        report(saved)
                    }
                }
                if let selected, store.placement(scene: scene, pieceID: selected) != nil {
                    control("tray.and.arrow.down.fill", label: "Return selected piece to tray") { returnPiece(selected) }
                }
            }
        }
        .padding(.horizontal, 8)
        .frame(height: FeltBoardLayout.chromeHeight)
        .background(Theme.cream)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.ink).frame(height: 2).allowsHitTesting(false) }
    }

    private func control(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ChromeIcon(name: icon, size: 22)
                .foregroundStyle(Theme.ink)
                .frame(width: 47, height: 47)
                .background(Color(hex: 0xF0D5BD), in: RoundedRectangle(cornerRadius: 15))
                .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Theme.ink, lineWidth: 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
    }

    private func picker(size: CGSize) -> some View {
        let width = max(52, min((size.width - 40) / 3, 292))
        let height = max(46, min((size.height - 33) / 2, width * 0.64))
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: 10), count: 3), spacing: 10) {
            ForEach(FeltBoardScene.allCases, id: \.self) { value in
                Button {
                    cancel()
                    landing = nil
                    selected = nil
                    PlayControlFeedback.turn()
                    scene = value
                    chooser = false
                } label: {
                    FeltBackdrop(scene: value)
                        .frame(width: width, height: height)
                        .clipShape(RoundedRectangle(cornerRadius: 17))
                        .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(Theme.ink, lineWidth: 3))
                }
                .buttonStyle(Squish())
                .accessibilityLabel(AccessColor.words(value.rawValue) + " felt board")
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private func stage(_ layout: FeltBoardLayout) -> some View {
        let placements = store.board.placements(on: scene)
        return ZStack {
            FeltBackdrop(scene: scene)
                .frame(width: layout.board.width, height: layout.board.height)
                .position(x: layout.board.midX, y: layout.board.midY)
            traySurface(layout)
            ForEach(0..<4, id: \.self) { id in
                let slot = layout.slot(id)
                if placements.contains(where: { $0.id == id }) || contact?.id == id && contact?.motion.didDrag == true {
                    Color(hex: 0xA38273)
                        .frame(width: layout.pieceSide, height: layout.pieceSide)
                        .mask { pieceArt(id, side: layout.pieceSide) }
                        .position(slot)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
                if !placements.contains(where: { $0.id == id }) {
                    pieceControl(id, center: slot, placed: false, layout: layout).position(slot)
                }
            }
            ForEach(placements) { placed in
                let center = layout.position(x: placed.x, y: placed.y)
                pieceControl(placed.id, center: center, placed: true, layout: layout).position(center)
            }
            if let current = contact, current.motion.didDrag {
                liftedPiece(current, layout: layout)
                    .position(current.center)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .zIndex(2)
            }
        }
        .frame(width: layout.size.width, height: layout.size.height)
        .coordinateSpace(name: "felt-board")
    }

    private func traySurface(_ layout: FeltBoardLayout) -> some View {
        RoundedRectangle(cornerRadius: 17)
            .fill(Color(hex: 0xDBB89E))
            .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(Theme.ink, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])))
            .frame(width: layout.tray.width - 8, height: layout.tray.height - 8)
            .position(x: layout.tray.midX, y: layout.tray.midY)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func pieceArt(_ id: Int, side: CGFloat) -> some View {
        let key = scene.pieceKeys[id]
        return Canvas { ctx, size in
            FeltBoardArt.drawPiece(key, in: CGRect(origin: .zero, size: size), ctx: ctx)
        }
        .frame(width: side, height: side)
    }

    private func pieceControl(_ id: Int, center: CGPoint, placed: Bool, layout: FeltBoardLayout) -> some View {
        let art = restingPiece(id, layout: layout)
            .overlay {
                if placed, selected == id, contact == nil {
                    RoundedRectangle(cornerRadius: 13)
                        .strokeBorder(Theme.ink, style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .opacity(contact?.id == id && contact?.motion.didDrag == true ? 0 : 1)
            .frame(width: max(48, layout.pieceSide), height: max(48, layout.pieceSide))
            .contentShape(Rectangle())
            .gesture(pieceContact(id, scene: scene, center: center, placed: placed, layout: layout))
        let labeled = art.accessibilityElement(children: .ignore)
            .accessibilityLabel(AccessColor.words(scene.pieceKeys[id]) + " felt piece")
            .accessibilityValue(placed ? "On the board" : "On the tray")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { tap(id, placed: placed, layout: layout) }
        return pieceActions(labeled, id: id, placed: placed, layout: layout)
    }

    private func restingPiece(_ id: Int, layout: FeltBoardLayout) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: landing?.piece != id || reduced)) { context in
            let elapsed = landing?.piece == id ? context.date.timeIntervalSince(landing?.time ?? context.date) : 2
            let scale = FeltBoardMotion.settle(elapsed: elapsed, reduceMotion: reduced)
            pieceArt(id, side: layout.pieceSide)
                .scaleEffect(x: scale.width, y: scale.height, anchor: .bottom)
                .overlay {
                    if !reduced, (0..<0.28).contains(elapsed) {
                        contactStitches(side: layout.pieceSide, elapsed: elapsed)
                    }
                }
        }
    }

    private func contactStitches(side: CGFloat, elapsed: Double) -> some View {
        Canvas { ctx, size in
            let step = CGFloat(elapsed / 0.28)
            let center = CGPoint(x: size.width / 2, y: size.height * 0.9)
            for index in [-1, 1] {
                let x = center.x + CGFloat(index) * side * (0.37 + 0.11 * step)
                let y = center.y - 7 * step
                let length = 6 * (1 - step)
                var stitch = Path()
                stitch.move(to: CGPoint(x: x, y: y))
                stitch.addLine(to: CGPoint(x: x + CGFloat(index) * length, y: y - length))
                ctx.stroke(stitch, with: .color(Theme.cream), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            }
        }
        .frame(width: side, height: side)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func liftedPiece(_ current: Contact, layout: FeltBoardLayout) -> some View {
        let pose = FeltBoardMotion.flex(progress: current.motion.liftProgress, reduceMotion: reduced)
        return pieceArt(current.id, side: layout.pieceSide)
            .scaleEffect(x: pose.scale.width, y: pose.scale.height, anchor: .bottom)
            .rotationEffect(.degrees(pose.angleDegrees))
            .shadow(color: Theme.ink.opacity(0.23), radius: 2, x: 1, y: 4)
    }

    @ViewBuilder
    private func pieceActions<V: View>(_ content: V, id: Int, placed: Bool, layout: FeltBoardLayout) -> some View {
        if placed {
            let nudges = content
                .accessibilityAction(named: Text("Move left")) { nudge(id, dx: -0.10, dy: 0, layout: layout) }
                .accessibilityAction(named: Text("Move right")) { nudge(id, dx: 0.10, dy: 0, layout: layout) }
            nudges
                .accessibilityAction(named: Text("Move up")) { nudge(id, dx: 0, dy: -0.12, layout: layout) }
                .accessibilityAction(named: Text("Move down")) { nudge(id, dx: 0, dy: 0.12, layout: layout) }
                .accessibilityAction(named: Text("Return to tray")) { returnPiece(id) }
        } else { content }
    }

    private func pieceContact(_ id: Int, scene source: FeltBoardScene, center: CGPoint, placed: Bool, layout: FeltBoardLayout) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("felt-board"))
            .updating($touchActive) { _, active, _ in active = true }
            .onChanged { sample in
                guard scene == source, phase == .active, contact == nil || contact?.id == id else { return }
                if contact == nil {
                    let created = Contact(id: id, page: source, placed: placed,
                                          motion: FeltBoardMotion(contact: sample.startLocation, center: center), center: center)
                    contact = created
                    feedback.begin(id: created.token)
                }
                follow(sample.location, layout: layout)
            }
            .onEnded { sample in
                guard let old = contact, old.id == id, old.page == source, source == scene else { return }
                follow(sample.location, layout: layout, final: true)
                guard let current = contact else { return }
                defer { cancel() }
                if !current.motion.didDrag {
                    tap(id, placed: placed, layout: layout, token: current.token)
                } else if placed, layout.tray.insetBy(dx: -10, dy: 0).contains(sample.location) {
                    returnPiece(id, token: current.token)
                } else if layout.board.insetBy(dx: -16, dy: -16).contains(sample.location) {
                    place(id, at: current.center, layout: layout, token: current.token)
                }
            }
    }

    private func follow(_ point: CGPoint, layout: FeltBoardLayout, final: Bool = false) {
        guard var current = contact else { return }
        let lifted = current.motion.didDrag
        guard let center = current.motion.follow(point, in: CGRect(origin: .zero, size: layout.size), radius: layout.pieceSide / 2) else { return }
        current.center = center
        contact = current
        if !final && current.motion.didDrag {
            if !lifted { feedback.peel(id: current.token) }
            else { feedback.rub(id: current.token) }
        }
    }

    private func tap(_ id: Int, placed: Bool, layout: FeltBoardLayout, token: UUID? = nil) {
        guard token != nil || contact == nil else { return }
        if placed { selected = id; contactCue(token) }
        else { place(id, at: layout.suggestion(id), layout: layout, token: token) }
    }

    private func nudge(_ id: Int, dx: Double, dy: Double, layout: FeltBoardLayout) {
        guard contact == nil, let item = store.placement(scene: scene, pieceID: id) else { return }
        place(id, at: layout.position(x: item.x + dx, y: item.y + dy), layout: layout)
    }

    private func place(_ id: Int, at point: CGPoint, layout: FeltBoardLayout, token: UUID? = nil) {
        let pin = layout.normalized(point)
        let saved = store.place(scene: scene, pieceID: id, x: Double(pin.x), y: Double(pin.y))
        report(saved)
        guard saved else { return }
        selected = id
        contactCue(token)
        settle(id)
    }

    private func returnPiece(_ id: Int, token: UUID? = nil) {
        guard token != nil || contact == nil else { return }
        let saved = store.returnToTray(scene: scene, pieceID: id)
        report(saved)
        guard saved else { return }
        selected = nil
        contactCue(token)
        settle(id)
    }

    private func settle(_ id: Int) {
        guard !reduced else { return }
        let stamp = Landing(piece: id)
        landing = stamp
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            if landing?.id == stamp.id { landing = nil }
        }
    }

    private func contactCue(_ token: UUID?) {
        if let token { feedback.press(id: token); return }
        let next = UUID()
        feedback.begin(id: next)
        feedback.press(id: next)
        feedback.end(id: next)
    }

    private func cancel() {
        if let contact { feedback.end(id: contact.token) }
        contact = nil
    }

    private func report(_ saved: Bool) {
        if !saved && (store.status == .protected || store.status == .writeFailed) { saveNotice = true }
    }
}

private struct FeltBackdrop: View {
    let scene: FeltBoardScene
    var body: some View {
        Canvas { ctx, size in
            FeltBoardArt.drawScene(scene.rawValue, in: CGRect(origin: .zero, size: size), ctx: ctx)
            for i in 0..<120 {
                let x = CGFloat((i * 71) % 127) / 127 * size.width
                let y = CGFloat((i * 43) % 131) / 131 * size.height
                var fiber = Path()
                fiber.move(to: CGPoint(x: x, y: y))
                fiber.addLine(to: CGPoint(x: x + 2, y: y + 1))
                ctx.stroke(fiber, with: .color(Theme.cream.opacity(0.32)), lineWidth: 1)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
