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
            Canvas { ctx, size in
                let left = CGRect(x: size.width * 0.18, y: size.height * 0.28, width: size.width * 0.44, height: size.height * 0.44)
                let right = CGRect(x: size.width * 0.46, y: size.height * 0.18, width: size.width * 0.36, height: size.height * 0.36)
                if !FeltBoardRasterArt.drawPiece("unicorn", in: left, ctx: ctx) {
                    ctx.fill(Path(ellipseIn: left), with: .color(Color(hex: 0xE69A91)))
                }
                if !FeltBoardRasterArt.drawPiece("star", in: right, ctx: ctx) {
                    ctx.fill(Path(ellipseIn: right), with: .color(Color(hex: 0xF9DB8F)))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

struct FeltBoardLayout {
    let size: CGSize
    static let chromeHeight: CGFloat = 59
    var trayWidth: CGFloat { max(82, min(176, size.width * 0.185)) }
    var board: CGRect { CGRect(x: 0, y: 0, width: max(1, size.width - trayWidth), height: size.height) }
    var tray: CGRect { CGRect(x: board.maxX, y: 0, width: trayWidth, height: size.height) }
    var pieceSide: CGFloat { min(148, max(58, size.height * 0.245)) }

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
    @State private var material = 0
    @State private var contact: Contact?
    @State private var landing: Landing?
    @State private var smoothedNaps: [Int: SmoothedNap] = [:]
    @State private var pressPuffs: [PressPuff] = []
    @State private var saveNotice = false
    @State private var feedback = FeltBoardFeedback()
    @GestureState private var touchActive = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase

    private struct Contact {
        let token = UUID()
        let id: Int?
        let material: Int
        let page: FeltBoardScene
        let start: CGPoint
        var motion: FeltBoardMotion
        var center: CGPoint
        var finger: CGPoint
        var movesPiece = false
        var rubbed = false
    }

    private struct Landing: Identifiable {
        let id = UUID()
        let piece: Int
        let time = Date()
    }

    private struct SmoothedNap {
        let stamp = UUID()
        let uv: CGPoint
        let angle: Double
        let rubbed: Bool
        let time = Date()
    }

    private struct PressPuff: Identifiable {
        let id = UUID()
        let point: CGPoint
        let side: CGFloat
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
            .onChange(of: geo.size) { _ in cancel(); landing = nil; pressPuffs = [] }
        }
        .onChange(of: touchActive) { active in
            guard !active, let token = contact?.token else { return }
            DispatchQueue.main.async {
                if contact?.token == token && !touchActive { cancel() }
            }
        }
        .onChange(of: phase) { next in
            if next != .active {
                cancel()
                landing = nil
                pressPuffs = []
                smoothedNaps = [:]
            }
        }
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
                pressPuffs = []
                chooser.toggle()
                PlayControlFeedback.turn()
            }
            Spacer(minLength: 0)
            if !chooser {
                if store.board.canUndo(scene: scene) {
                    control("arrow.uturn.left", label: "Undo felt piece change") {
                        guard contact == nil else { return }
                        let saved = store.undo(scene: scene)
                        if saved {
                            landing = nil
                            smoothedNaps = [:]
                        }
                        PlayControlFeedback.history(saved: saved)
                        report(saved)
                    }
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
                    pressPuffs = []
                    smoothedNaps = [:]
                    material = 0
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
        HStack(spacing: 0) {
            board(layout)
            palette(layout)
        }
        .frame(width: layout.size.width, height: layout.size.height)
    }

    private func board(_ layout: FeltBoardLayout) -> some View {
        let pieces = store.board.placements(on: scene)
        let source = scene
        return ZStack {
            FeltBackdrop(scene: scene)
            ForEach(pieces) { piece in
                let active = contact?.id == piece.id ? contact : nil
                let point = active?.center ?? layout.position(x: piece.x, y: piece.y)
                restingPiece(piece.materialID, id: piece.id, held: active?.movesPiece == true, layout: layout)
                    .overlay {
                        if let active, !active.movesPiece,
                           let uv = FeltBoardMotion.napPoint(finger: active.finger, center: point, side: layout.pieceSide) {
                            napMark(at: uv, rubbed: active.rubbed, angle: FeltBoardMotion.napAngle(
                                from: active.start, to: active.finger), strength: 1.0)
                                .mask { pieceArt(piece.materialID, side: layout.pieceSide) }
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        } else if let savedNap = smoothedNaps[piece.id], !reduced {
                            napMark(at: savedNap.uv, rubbed: savedNap.rubbed, angle: savedNap.angle, strength: 0.62)
                                .mask { pieceArt(piece.materialID, side: layout.pieceSide) }
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
                    .position(point)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(AccessColor.words(scene.pieceKeys[piece.materialID]) + " felt piece")
                    .accessibilityAction { contactCue(nil); settle(piece.id, at: point, side: layout.pieceSide) }
                    .accessibilityAction(named: Text("Move left")) { nudge(piece, dx: -0.10, dy: 0, layout: layout) }
                    .accessibilityAction(named: Text("Move right")) { nudge(piece, dx: 0.10, dy: 0, layout: layout) }
                    .accessibilityAction(named: Text("Move up")) { nudge(piece, dx: 0, dy: -0.10, layout: layout) }
                    .accessibilityAction(named: Text("Move down")) { nudge(piece, dx: 0, dy: 0.10, layout: layout) }
            }
            if let contact, contact.id == nil {
                pieceArt(contact.material, side: layout.pieceSide)
                    .scaleEffect(reduced ? 1 : 0.96)
                    .shadow(color: Color(hex: 0x543E36).opacity(0.26), radius: 5, x: 0, y: 4)
                    .position(contact.center).allowsHitTesting(false).accessibilityHidden(true)
            }
            if !reduced {
                ForEach(pressPuffs) { puff in
                    woolPressPuff(puff)
                        .position(puff.point)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(width: layout.board.width, height: layout.board.height)
        .clipped()
        .contentShape(Rectangle())
        .coordinateSpace(name: "felt-board")
        .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("felt-board"))
            .updating($touchActive) { _, active, _ in active = true }
            .onChanged { sample in
                guard source == scene, phase == .active, !chooser else { return }
                if contact == nil { begin(at: sample.startLocation, layout: layout) }
                follow(sample.location, layout: layout)
            }
            .onEnded { sample in
                guard let active = contact, active.page == source, source == scene,
                      phase == .active, !chooser else { cancel(); return }
                follow(sample.location, layout: layout, finished: true)
                guard let current = contact else { return }
                defer { cancel() }
                guard layout.board.insetBy(dx: -12, dy: -12).contains(sample.location) else { return }
                if let id = current.id {
                    if current.movesPiece {
                        move(id, to: current.center, layout: layout, token: current.token)
                    } else {
                        if let uv = FeltBoardMotion.napPoint(finger: current.finger, center: current.center, side: layout.pieceSide) {
                            recordSmoothedNap(pieceID: id, uv: uv, rubbed: current.rubbed,
                                              angle: FeltBoardMotion.napAngle(from: current.start, to: current.finger))
                        }
                        if !current.rubbed { contactCue(current.token) }
                        settle(id, at: current.center, side: layout.pieceSide)
                    }
                } else {
                    add(at: current.center, layout: layout, token: current.token)
                }
            })
        .accessibilityAction(named: Text("Press chosen felt onto the board")) {
            add(at: layout.suggestion(material), layout: layout)
        }
    }

    private func palette(_ layout: FeltBoardLayout) -> some View {
        let swatchSide = min(layout.pieceSide * 0.92, layout.trayWidth - 18)
        return ZStack {
            if let trayImg = FeltBoardRasterArt.trayImage() {
                Image(uiImage: trayImg)
                    .resizable()
                    .scaledToFill()
                    .frame(width: layout.trayWidth, height: layout.size.height)
                    .clipped()
            } else {
                Rectangle().fill(Color(hex: 0xD7B7A2))
            }
            Rectangle().fill(Theme.ink).frame(width: 2).frame(maxWidth: .infinity, alignment: .leading)
            ForEach(0..<4, id: \.self) { index in
                Button { cancel(); material = index } label: {
                    pieceArt(index, side: swatchSide)
                        .padding(4)
                        .background(
                            RoundedRectangle(cornerRadius: 16)
                                .fill(index == material ? Color(hex: 0xFAF2E2) : Color(hex: 0xE7CEB6).opacity(0.86))
                        )
                        .overlay {
                            if index == material {
                                RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.ink, lineWidth: 3)
                            } else {
                                RoundedRectangle(cornerRadius: 16)
                                    .strokeBorder(Theme.cream.opacity(0.75), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                            }
                        }
                }
                .buttonStyle(Squish())
                .accessibilityLabel(AccessColor.words(scene.pieceKeys[index]) + " felt")
                .accessibilityAddTraits(index == material ? .isSelected : [])
                .accessibilityAction(named: Text("Press onto the board")) {
                    guard contact == nil else { return }
                    material = index
                    add(at: layout.suggestion(index), layout: layout)
                }
                .position(x: layout.trayWidth / 2, y: layout.slot(index).y)
            }
        }
        .frame(width: layout.trayWidth, height: layout.size.height)
    }

    private func pieceArt(_ material: Int, side: CGFloat) -> some View {
        let key = scene.pieceKeys[material]
        return Canvas { ctx, size in
            let rect = CGRect(origin: .zero, size: size)
            if !FeltBoardRasterArt.drawPiece(key, in: rect, ctx: ctx) {
                FeltBoardArt.drawPiece(key, in: rect, ctx: ctx)
            }
        }
        .frame(width: side, height: side)
    }

    private func napMark(at uv: CGPoint, rubbed: Bool, angle: Double, strength: Double = 1.0) -> some View {
        Canvas { ctx, size in
            let unit = min(size.width, size.height)
            let center = CGPoint(x: uv.x * size.width, y: uv.y * size.height)
            var cloth = ctx
            cloth.translateBy(x: center.x, y: center.y)
            cloth.rotate(by: .radians(rubbed ? angle : 0))
            let radius = unit * (rubbed ? 0.31 : 0.19)
            let halfHeight = radius * (rubbed ? 0.52 : 0.74)
            let tuft = Path(ellipseIn: CGRect(x: -radius, y: -halfHeight,
                                             width: radius * 2, height: halfHeight * 2))
            // Soft matte wool fingertip compression shadow + brushed nap pile shift
            cloth.fill(tuft, with: .color(Color(hex: 0x523B34).opacity(0.28 * strength)))
            let innerPile = Path(ellipseIn: CGRect(x: -radius * 0.76, y: -halfHeight * 0.68,
                                                   width: radius * 1.52, height: halfHeight * 1.36))
            cloth.fill(innerPile, with: .color(Color(hex: 0xFAF1DF).opacity(0.16 * strength)))
            // Combed wool rows run along the rub direction with soft shadow & cream fiber highlight
            for row in -4...4 {
                let y = CGFloat(row) * halfHeight * 0.20
                let length = radius * (row.isMultiple(of: 2) ? 1.44 : 1.20)
                var threads = Path()
                threads.move(to: CGPoint(x: -length / 2, y: y))
                threads.addQuadCurve(to: CGPoint(x: length / 2, y: y - unit * 0.018),
                                     control: CGPoint(x: 0, y: y + unit * 0.010))
                var shadow = cloth
                shadow.translateBy(x: 0, y: unit * 0.018)
                let stitch = StrokeStyle(lineWidth: max(1.2, unit * 0.017), lineCap: .round,
                                         dash: [unit * 0.042, unit * 0.025],
                                         dashPhase: CGFloat(abs(row) % 3) * unit * 0.015)
                shadow.stroke(threads, with: .color(Color(hex: 0x523B34).opacity(0.46 * strength)), style: stitch)
                cloth.stroke(threads, with: .color(Theme.cream.opacity(0.86 * strength)), style: stitch)
            }
        }
    }

    private func woolPressPuff(_ puff: PressPuff) -> some View {
        let span = puff.side * 1.55
        return TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            Canvas { ctx, size in
                let t = min(1, max(0, timeline.date.timeIntervalSince(puff.time) / 0.42))
                guard t < 1 else { return }
                let ease = 1 - pow(1 - t, 2.2)
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                // Soft matte stitched fabric-compression halo (zero glossy shine)
                let ringR = puff.side * CGFloat(0.44 + 0.16 * ease)
                let ring = Path(ellipseIn: CGRect(x: center.x - ringR, y: center.y - ringR,
                                                  width: ringR * 2, height: ringR * 2))
                let dashStyle = StrokeStyle(lineWidth: CGFloat(2.8 * (1 - t)), lineCap: .round, dash: [7, 7])
                ctx.stroke(ring, with: .color(Color(hex: 0xFAF0DC).opacity(0.76 * (1 - t))), style: dashStyle)
                // Tiny soft matte oatmeal/cream wool fiber motes puffing gently outward
                for i in 0..<8 {
                    let angle = Double(i) / 8.0 * Double.pi * 2 + 0.35
                    let dist = Double(puff.side) * (0.42 + 0.24 * ease)
                    let x = center.x + cos(angle) * dist
                    let y = center.y + sin(angle) * dist + 4 * t
                    let len = CGFloat(5.5 * (1 - t * 0.7))
                    var fiber = Path()
                    fiber.move(to: CGPoint(x: x - cos(angle + 0.6) * len, y: y - sin(angle + 0.6) * len))
                    fiber.addLine(to: CGPoint(x: x + cos(angle + 0.6) * len, y: y + sin(angle + 0.6) * len))
                    let col = i.isMultiple(of: 2) ? Color(hex: 0xFAF0DC) : Color(hex: 0xDFC4A8)
                    ctx.stroke(fiber, with: .color(col.opacity(0.84 * (1 - t))),
                               style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                }
            }
        }
        .frame(width: span, height: span)
    }

    private func restingPiece(_ material: Int, id: Int, held: Bool, layout: FeltBoardLayout) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: landing?.piece != id || reduced)) { frame in
            let elapsed = landing?.piece == id ? frame.date.timeIntervalSince(landing?.time ?? frame.date) : 2
            let scale = FeltBoardMotion.settle(elapsed: elapsed, reduceMotion: reduced)
            pieceArt(material, side: layout.pieceSide)
                .scaleEffect(x: scale.width, y: scale.height, anchor: .bottom)
                .shadow(color: Color(hex: 0x523B34).opacity(held ? 0.24 : 0.0), radius: held ? 4 : 0, x: 0, y: held ? 3 : 0)
        }
    }

    private func recordSmoothedNap(pieceID: Int, uv: CGPoint, rubbed: Bool, angle: Double) {
        guard !reduced else { return }
        let snap = SmoothedNap(uv: uv, angle: angle, rubbed: rubbed)
        smoothedNaps[pieceID] = snap
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
            if smoothedNaps[pieceID]?.stamp == snap.stamp {
                smoothedNaps.removeValue(forKey: pieceID)
            }
        }
    }

    private func begin(at start: CGPoint, layout: FeltBoardLayout) {
        guard layout.board.contains(start) else { return }
        let item = store.board.placements(on: scene).reversed().first {
            let center = layout.position(x: $0.x, y: $0.y)
            return hypot(start.x - center.x, start.y - center.y) <= layout.pieceSide * 0.45
        }
        guard item != nil || store.board.hasRoom(on: scene) else { return }
        let center = item.map { layout.position(x: $0.x, y: $0.y) } ?? start
        let next = Contact(id: item?.id, material: item?.materialID ?? material, page: scene, start: start,
                           motion: FeltBoardMotion(contact: start, center: center), center: center, finger: start)
        contact = next
        feedback.begin(id: next.token)
    }

    private func follow(_ point: CGPoint, layout: FeltBoardLayout, finished: Bool = false) {
        guard var current = contact, current.page == scene else { return }
        current.finger = point
        let distance = hypot(point.x - current.start.x, point.y - current.start.y)
        if current.id != nil && distance > layout.pieceSide * 0.46 { current.movesPiece = true }
        if let center = current.motion.follow(point, in: layout.board, radius: layout.pieceSide / 2),
           current.id == nil || current.movesPiece {
            current.center = center
        }
        if !finished && current.id != nil && !current.movesPiece
            && FeltBoardMotion.napPoint(finger: point, center: current.center, side: layout.pieceSide) != nil
            && distance >= 7 && !current.rubbed {
            current.rubbed = true
            feedback.rub(id: current.token)
        }
        contact = current
    }

    private func nudge(_ item: FeltBoardPlacement, dx: Double, dy: Double, layout: FeltBoardLayout) {
        guard contact == nil else { return }
        move(item.id, to: layout.position(x: item.x + dx, y: item.y + dy), layout: layout)
    }

    private func add(at point: CGPoint, layout: FeltBoardLayout, token: UUID? = nil) {
        guard token != nil || contact == nil else { return }
        let pin = layout.normalized(point)
        guard let id = store.add(scene: scene, materialID: material, x: Double(pin.x), y: Double(pin.y)) else {
            report(false)
            return
        }
        contactCue(token)
        settle(id, at: layout.position(x: Double(pin.x), y: Double(pin.y)), side: layout.pieceSide)
    }

    private func move(_ id: Int, to point: CGPoint, layout: FeltBoardLayout, token: UUID? = nil) {
        let pin = layout.normalized(point)
        let saved = store.move(scene: scene, pieceID: id, x: Double(pin.x), y: Double(pin.y))
        report(saved)
        guard saved else { return }
        contactCue(token)
        settle(id, at: layout.position(x: Double(pin.x), y: Double(pin.y)), side: layout.pieceSide)
    }

    private func settle(_ id: Int, at point: CGPoint, side: CGFloat) {
        guard !reduced else { return }
        let stamp = Landing(piece: id)
        landing = stamp
        let puff = PressPuff(point: point, side: side)
        pressPuffs.append(puff)
        if pressPuffs.count > 6 { pressPuffs.removeFirst() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            if landing?.id == stamp.id { landing = nil }
            pressPuffs.removeAll { $0.id == puff.id }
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
            let rect = CGRect(origin: .zero, size: size)
            if FeltBoardRasterArt.drawBoard(scene.rawValue, in: rect, ctx: ctx) {
                return
            }
            FeltBoardArt.drawScene(scene.rawValue, in: rect, ctx: ctx)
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
