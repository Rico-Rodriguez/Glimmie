import SwiftUI
import UIKit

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
            RoundedRectangle(cornerRadius: 46).fill(Color(hex: 0x739982)).padding(39)
            RoundedRectangle(cornerRadius: 38).strokeBorder(Theme.cream, style: StrokeStyle(lineWidth: 4, dash: [8, 7])).padding(50)
            Canvas { ctx, size in
                let left = CGRect(x: size.width * 0.16, y: size.height * 0.27, width: size.width * 0.46, height: size.height * 0.46)
                let right = CGRect(x: size.width * 0.46, y: size.height * 0.17, width: size.width * 0.37, height: size.height * 0.37)
                if !FeltBoardRasterArt.drawPiece("unicorn", in: left, ctx: ctx) {
                    ctx.fill(Path(ellipseIn: left), with: .color(Color(hex: 0xE69A91)))
                }
                if !FeltBoardRasterArt.drawPiece("star", in: right, ctx: ctx) {
                    ctx.fill(Path(ellipseIn: right), with: .color(Color(hex: 0xF4CF65)))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

struct FeltBoardLayout {
    let size: CGSize
    static let chromeHeight: CGFloat = 59

    var trayWidth: CGFloat { max(136, min(224, size.width * 0.215)) }
    var board: CGRect { CGRect(x: 0, y: 0, width: max(1, size.width - trayWidth), height: size.height) }
    var tray: CGRect { CGRect(x: board.maxX, y: 0, width: trayWidth, height: size.height) }
    var pieceSide: CGFloat { min(152, max(62, size.height * 0.225)) }
    var swatchSide: CGFloat { max(44, min((trayWidth - 22) / 2, (size.height - 20) / 4) - 4) }

    func slot(_ id: Int) -> CGPoint {
        let clamped = max(0, min(7, id))
        let col = clamped % 2
        let row = clamped / 2
        let x = tray.minX + (col == 0 ? 0.275 : 0.725) * tray.width
        let y = tray.minY + (CGFloat(row) * 2 + 1) / 8 * tray.height
        return CGPoint(x: x, y: y)
    }

    func trayIndex(at point: CGPoint) -> Int? {
        guard tray.contains(point) else { return nil }
        var bestIndex: Int?
        var bestDist = CGFloat.greatestFiniteMagnitude
        for idx in 0..<8 {
            let s = slot(idx)
            let dx = abs(point.x - s.x)
            let dy = abs(point.y - s.y)
            guard dx <= tray.width * 0.28, dy <= tray.height / 8 else { continue }
            let d = hypot(dx, dy)
            if d < bestDist {
                bestDist = d
                bestIndex = idx
            }
        }
        return bestIndex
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

    private static let suggestionSpots: [(Double, Double)] = [
        (0.42, 0.75), (0.50, 0.32), (0.72, 0.75), (0.83, 0.48),
        (0.22, 0.77), (0.34, 0.28), (0.57, 0.82), (0.19, 0.42)
    ]

    func suggestion(_ id: Int) -> CGPoint {
        let spot = Self.suggestionSpots[((id % Self.suggestionSpots.count) + Self.suggestionSpots.count) % Self.suggestionSpots.count]
        return position(x: spot.0, y: spot.1)
    }

    private func pin(_ p: CGPoint) -> CGPoint {
        var centered = FeltBoardMotion(contact: p, center: p)
        return centered.follow(p, in: board, radius: pieceSide / 2) ?? p
    }
}

private struct FeltSnapshot: Identifiable {
    let id = UUID()
    let scene: FeltBoardScene
    let image: UIImage
    let takenAt: Date
}

private struct FeltBoardRoom: View {
    let exit: () -> Void
    @StateObject private var store = FeltBoardStore()
    @State private var scene: FeltBoardScene = .princess
    @State private var chooser = false
    @State private var material = 0

    @State private var contact: Contact?
    @State private var drape = FeltClothDrape()
    @State private var pressSim = FeltPressSimulation()
    @State private var liveAdhesion: [Int: Double] = [:]
    @State private var landing: Landing?
    @State private var lastTickTime: TimeInterval = ProcessInfo.processInfo.systemUptime

    @State private var snapshots: [FeltSnapshot] = []
    @State private var viewingSnapshot: FeltSnapshot?
    @State private var flashOpacity: Double = 0
    @State private var exportRequest: CaregiverPhotoGate.Request?
    @State private var exportResult: PhotoExportResult?
    @State private var saveNotice = false

    @State private var feedback = FeltBoardFeedback()
    @GestureState private var touchActive = false
    @Environment(\.accessibilityReduceMotion) private var reduced
    @Environment(\.scenePhase) private var phase

    private enum ContactMode: Equatable {
        case pickingFromTray
        case pressingOnBoard
        case liftingAndCarrying
        case placingFromBoardTap
    }

    private struct Contact {
        let token = UUID()
        var mode: ContactMode
        let id: Int?
        let material: Int
        let page: FeltBoardScene
        let start: CGPoint
        let baseTilt: Double
        var motion: FeltBoardMotion
        var center: CGPoint
        var finger: CGPoint
        var prevFinger: CGPoint
        var prevTime: TimeInterval
        var velocity: CGSize = .zero
        var travelDistance: CGFloat = 0
        var maxRadialFromStart: CGFloat = 0
        var hasLeftTray = false
        var smoothed = false
    }

    private struct Landing: Identifiable {
        let id = UUID()
        let piece: Int
        let time = Date()
    }

    private var needsAnimation: Bool {
        contact != nil || !pressSim.motes.isEmpty || !pressSim.naps.isEmpty || landing != nil
    }

    var body: some View {
        GeometryReader { geo in
            let size = CGSize(width: geo.size.width, height: max(1, geo.size.height - FeltBoardLayout.chromeHeight))
            let layout = FeltBoardLayout(size: size)
            VStack(spacing: 0) {
                chrome(layout: layout)
                if chooser {
                    picker(size: size)
                } else {
                    stage(layout)
                }
            }
            .background(Theme.cream.ignoresSafeArea())
            .onChange(of: geo.size) { _ in
                cancel()
                landing = nil
                pressSim.clear()
            }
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
                pressSim.clear()
            }
        }
        .onDisappear {
            cancel()
            FeltBoardAudio.shared.stop()
        }
        .onAppear { _ = FeltBoardAudio.shared }
        .sheet(item: $viewingSnapshot) { snap in
            snapshotViewer(snap)
        }
        .photoExportSheet($exportRequest, result: $exportResult)
        .alert("Check saved felt board", isPresented: $saveNotice) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("This change could not be saved. Your earlier felt board is still kept. Ask a grown-up to check device space.")
        }
    }

    // MARK: - Top Control Bar (Separated, Zero Fading Chrome)

    private func chrome(layout: FeltBoardLayout) -> some View {
        HStack(spacing: 8) {
            control("house.fill", label: "Home") {
                cancel()
                exit()
                PlayControlFeedback.turn()
            }
            control("square.grid.2x2.fill", label: chooser ? "Back to the felt board" : "Choose a felt board") {
                cancel()
                landing = nil
                pressSim.clear()
                chooser.toggle()
                PlayControlFeedback.turn()
            }
            Spacer(minLength: 0)
            if !chooser {
                if let latest = snapshots.first {
                    Button {
                        cancel()
                        PlayControlFeedback.turn()
                        viewingSnapshot = latest
                    } label: {
                        Image(uiImage: latest.image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 54, height: 42)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.ink, lineWidth: 2))
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("View saved felt board photo")
                }

                if store.board.canUndo(scene: scene) {
                    control("arrow.uturn.backward", label: "Undo felt piece change") {
                        guard contact == nil else { return }
                        let saved = store.undo(scene: scene)
                        if saved {
                            landing = nil
                            pressSim.clear()
                            liveAdhesion.removeAll()
                        }
                        PlayControlFeedback.history(saved: saved)
                        report(saved)
                    }
                }

                control("camera.fill", label: "Take a picture of your felt board", prominent: true) {
                    Task { @MainActor in
                        captureSnapshot(layout: layout)
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .frame(height: FeltBoardLayout.chromeHeight)
        .background(Theme.cream)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Theme.ink).frame(height: 2).allowsHitTesting(false)
        }
    }

    private func control(_ icon: String, label: String, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ChromeIcon(name: icon, size: 22)
                .foregroundStyle(Theme.ink)
                .frame(width: 47, height: 47)
                .background(Color(hex: prominent ? 0xF4CF65 : 0xF2E0C6), in: RoundedRectangle(cornerRadius: 15))
                .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Theme.ink, lineWidth: 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
    }

    // MARK: - 6-Board Storybook Picker

    private func picker(size: CGSize) -> some View {
        let width = max(52, min((size.width - 40) / 3, 292))
        let height = max(46, min((size.height - 33) / 2, width * 0.64))
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: 10), count: 3), spacing: 10) {
            ForEach(FeltBoardScene.allCases, id: \.self) { value in
                Button {
                    cancel()
                    landing = nil
                    pressSim.clear()
                    liveAdhesion.removeAll()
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

    // MARK: - Interactive Felt Board Stage & 8-Pocket Wool Tray

    private func stage(_ layout: FeltBoardLayout) -> some View {
        let isActive = phase == .active && !chooser
        let animate = isActive && needsAnimation
        return TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !animate)) { timeline in
            ZStack(alignment: .topLeading) {
                HStack(spacing: 0) {
                    boardCanvas(layout, now: timeline.date)
                    trayView(layout)
                }
                .frame(width: layout.size.width, height: layout.size.height)

                // Soft carried cutout rendered with face-up wool cloth drape/flop physics
                if let contact,
                   (contact.mode == .liftingAndCarrying || (contact.mode == .pickingFromTray && contact.hasLeftTray) || contact.mode == .placingFromBoardTap) {
                    FeltDrapePiece(
                        key: scene.pieceKeys[contact.material],
                        side: layout.pieceSide,
                        drape: drape,
                        baseTilt: contact.baseTilt,
                        reduceMotion: reduced
                    )
                    .position(contact.center)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }

                // Subtle floating wool fiber wisps & warm storybook seat sparkles
                if !reduced && !pressSim.motes.isEmpty {
                    FeltFiberDustLayer(motes: pressSim.motes)
                        .frame(width: layout.size.width, height: layout.size.height)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }

                if flashOpacity > 0.01 {
                    Color.white.opacity(flashOpacity)
                        .frame(width: layout.size.width, height: layout.size.height)
                        .allowsHitTesting(false)
                }
            }
            .coordinateSpace(name: "felt-stage")
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named("felt-stage"))
                    .updating($touchActive) { _, active, _ in active = true }
                    .onChanged { sample in
                        guard phase == .active, !chooser else { return }
                        if contact == nil { begin(at: sample.startLocation, layout: layout) }
                        follow(sample.location, layout: layout)
                    }
                    .onEnded { sample in
                        guard contact != nil, phase == .active, !chooser else { cancel(); return }
                        follow(sample.location, layout: layout, finished: true)
                        finishGesture(at: sample.location, layout: layout)
                    }
            )
            .onChange(of: timeline.date) { _ in
                advanceSimulation(layout: layout)
            }
        }
        .frame(width: layout.size.width, height: layout.size.height)
    }

    private func boardCanvas(_ layout: FeltBoardLayout, now: Date) -> some View {
        let pieces = store.board.placements(on: scene)
        return ZStack(alignment: .topLeading) {
            FeltBackdrop(scene: scene)
                .frame(width: layout.board.width, height: layout.board.height)

            ForEach(pieces) { piece in
                let isLifted = contact?.id == piece.id && contact?.mode == .liftingAndCarrying
                if !isLifted {
                    let isPressing = contact?.id == piece.id && contact?.mode == .pressingOnBoard
                    let point = layout.position(x: piece.x, y: piece.y)
                    let adhesion = liveAdhesion[piece.id] ?? piece.adhesion
                    let nap = pressSim.naps[piece.id]
                    restingPiece(
                        piece.materialID,
                        id: piece.id,
                        tilt: piece.tiltDegrees,
                        adhesion: adhesion,
                        pressing: isPressing,
                        nap: nap,
                        layout: layout,
                        now: now
                    )
                    .position(point)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(AccessColor.words(scene.pieceKeys[piece.materialID]) + " felt piece")
                    .accessibilityAction {
                        contactCue(nil)
                        smoothPiece(piece.id, adhesion: min(1.0, adhesion + 0.45), center: point, key: scene.pieceKeys[piece.materialID], side: layout.pieceSide)
                    }
                    .accessibilityAction(named: Text("Move left")) { nudge(piece, dx: -0.10, dy: 0, layout: layout) }
                    .accessibilityAction(named: Text("Move right")) { nudge(piece, dx: 0.10, dy: 0, layout: layout) }
                    .accessibilityAction(named: Text("Move up")) { nudge(piece, dx: 0, dy: -0.10, layout: layout) }
                    .accessibilityAction(named: Text("Move down")) { nudge(piece, dx: 0, dy: 0.10, layout: layout) }
                    .accessibilityAction(named: Text("Put back in wool tray")) {
                        tuckPiece(piece.id, token: nil)
                    }
                }
            }
        }
        .frame(width: layout.board.width, height: layout.board.height)
        .clipped()
        .accessibilityAction(named: Text("Press chosen felt onto the board")) {
            add(materialID: material, at: layout.suggestion(material), tilt: 0, layout: layout)
        }
    }

    private func trayView(_ layout: FeltBoardLayout) -> some View {
        let trayCount = min(8, scene.pieceCount)
        return ZStack(alignment: .topLeading) {
            if let trayImg = FeltBoardRasterArt.trayImage() {
                Image(uiImage: trayImg)
                    .resizable()
                    .scaledToFill()
                    .frame(width: layout.trayWidth, height: layout.size.height)
                    .clipped()
            } else {
                Rectangle().fill(Color(hex: 0xEAD5BC))
            }

            Rectangle()
                .fill(Theme.ink)
                .frame(width: 2)
                .frame(maxHeight: .infinity)
                .allowsHitTesting(false)

            ForEach(0..<trayCount, id: \.self) { index in
                let center = layout.slot(index)
                let localX = center.x - layout.tray.minX
                let isSelected = index == material
                let isTuckTarget = contact?.mode == .liftingAndCarrying && layout.tray.contains(contact?.finger ?? .zero)
                let padSide = layout.swatchSide + 10
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(hex: 0xFAEFD9))
                            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.ink, lineWidth: 3))
                    } else if isTuckTarget {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(Color(hex: 0xF4EBD9).opacity(0.32))
                    }
                    pieceArt(scene.pieceKeys[index], side: layout.swatchSide)
                }
                .frame(width: padSide, height: padSide)
                .position(x: localX, y: center.y)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(AccessColor.words(scene.pieceKeys[index]) + " felt")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityAction { material = index }
                .accessibilityAction(named: Text("Press onto the board")) {
                    guard contact == nil else { return }
                    material = index
                    add(materialID: index, at: layout.suggestion(index), tilt: 0, layout: layout)
                }
            }
        }
        .frame(width: layout.trayWidth, height: layout.size.height)
        .clipped()
    }

    // MARK: - Felt Material Renderers (Fuzzy Wool + Matte Nap Sheen + Tightening Shadow)

    private func pieceArt(_ key: String, side: CGFloat) -> some View {
        Canvas { ctx, size in
            let rect = CGRect(origin: .zero, size: size)
            if !FeltBoardRasterArt.drawPiece(key, in: rect, ctx: ctx) {
                FeltBoardArt.drawPiece(key, in: rect, ctx: ctx)
            }
        }
        .frame(width: side, height: side)
    }

    private func restingPiece(
        _ materialID: Int,
        id: Int,
        tilt: Double,
        adhesion: Double,
        pressing: Bool,
        nap: FeltBrushedNap?,
        layout: FeltBoardLayout,
        now: Date
    ) -> some View {
        let key = scene.pieceKeys[materialID]
        let elapsed = landing?.piece == id ? now.timeIntervalSince(landing?.time ?? now) : 2.0
        let settleScale = FeltBoardMotion.settle(elapsed: elapsed, reduceMotion: reduced)
        let pressSquashX: CGFloat = pressing && !reduced ? 1.028 : 1.0
        let pressSquashY: CGFloat = pressing && !reduced ? 0.955 : 1.0
        let loft = max(0.0, 1.0 - adhesion)
        let shadowRadius: CGFloat = 1.4 + CGFloat(loft) * 2.8
        let shadowOpacity = 0.14 + loft * 0.15
        let shadowY: CGFloat = 1.0 + CGFloat(loft) * 3.0

        return pieceArt(key, side: layout.pieceSide)
            .overlay {
                if let nap, !reduced {
                    let fade = max(0, 1.0 - nap.age / FeltPressSimulation.napFadeSeconds)
                    woolNapSheen(nap: nap, fade: fade)
                        .mask { pieceArt(key, side: layout.pieceSide) }
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .rotationEffect(.degrees(tilt))
            .scaleEffect(x: settleScale.width * pressSquashX, y: settleScale.height * pressSquashY, anchor: .bottom)
            .shadow(color: Color(hex: 0x4E3B33).opacity(shadowOpacity), radius: shadowRadius, x: 0, y: shadowY)
    }

    /// Velvety directional brushed wool-nap sheen masked strictly inside the piece silhouette.
    /// Zero cartoon dashed lines, zero vinyl gloss.
    private func woolNapSheen(nap: FeltBrushedNap, fade: Double) -> some View {
        Canvas { ctx, size in
            let unit = min(size.width, size.height)
            let center = CGPoint(x: nap.uv.x * size.width, y: nap.uv.y * size.height)
            let alpha = nap.strength * fade
            guard alpha > 0.02 else { return }

            var g = ctx
            g.translateBy(x: center.x, y: center.y)
            g.rotate(by: .radians(nap.angle))

            let rx = unit * 0.25
            let ry = unit * 0.14
            // Soft matte fingertip fleece depression halo
            let hollow = CGRect(x: -rx, y: -ry, width: rx * 2, height: ry * 2)
            g.fill(
                Path(ellipseIn: hollow),
                with: .radialGradient(
                    Gradient(colors: [
                        Color(hex: 0x5A4338).opacity(0.22 * alpha),
                        Color(hex: 0x5A4338).opacity(0.08 * alpha),
                        Color.clear
                    ]),
                    center: .zero,
                    startRadius: 2,
                    endRadius: rx
                )
            )
            // Warm directional wool-pile highlight
            let glow = CGRect(x: -rx * 0.86, y: -ry * 0.70, width: rx * 1.72, height: ry * 1.40)
            g.fill(
                Path(ellipseIn: glow),
                with: .radialGradient(
                    Gradient(colors: [
                        Color(hex: 0xFDF6E8).opacity(0.30 * alpha),
                        Color(hex: 0xFDF6E8).opacity(0.10 * alpha),
                        Color.clear
                    ]),
                    center: .zero,
                    startRadius: 1,
                    endRadius: rx * 0.88
                )
            )
            if let tile = FeltBoardRasterArt.napTileImage() {
                g.drawLayer { layer in
                    layer.clip(to: Path(ellipseIn: glow))
                    layer.opacity = 0.42 * alpha
                    layer.draw(Image(uiImage: tile), in: CGRect(x: -rx, y: -rx * 0.65, width: rx * 2, height: rx * 1.3))
                }
            }
        }
    }

    // MARK: - Touch & Fabric Interaction State Machine

    private func begin(at start: CGPoint, layout: FeltBoardLayout) {
        let now = ProcessInfo.processInfo.systemUptime
        lastTickTime = now

        if let trayIdx = layout.trayIndex(at: start), trayIdx < scene.pieceCount {
            material = trayIdx
            let next = Contact(
                mode: .pickingFromTray,
                id: nil,
                material: trayIdx,
                page: scene,
                start: start,
                baseTilt: 0,
                motion: FeltBoardMotion(contact: start, center: start),
                center: start,
                finger: start,
                prevFinger: start,
                prevTime: now
            )
            contact = next
            drape = FeltClothDrape()
            feedback.begin(id: next.token)
            feedback.pick(id: next.token)
            return
        }

        guard layout.board.contains(start) else { return }
        let hit = store.board.placements(on: scene).reversed().first { item in
            let c = layout.position(x: item.x, y: item.y)
            return hypot(start.x - c.x, start.y - c.y) <= layout.pieceSide * 0.45
        }

        if let item = hit {
            let center = layout.position(x: item.x, y: item.y)
            liveAdhesion[item.id] = liveAdhesion[item.id] ?? item.adhesion
            let next = Contact(
                mode: .pressingOnBoard,
                id: item.id,
                material: item.materialID,
                page: scene,
                start: start,
                baseTilt: item.tiltDegrees,
                motion: FeltBoardMotion(contact: start, center: center),
                center: center,
                finger: start,
                prevFinger: start,
                prevTime: now
            )
            contact = next
            drape = FeltClothDrape()
            feedback.begin(id: next.token)
        } else if store.board.hasRoom(on: scene) {
            let clamped = layout.position(
                x: Double((start.x - layout.board.minX) / max(1, layout.board.width)),
                y: Double((start.y - layout.board.minY) / max(1, layout.board.height))
            )
            let next = Contact(
                mode: .placingFromBoardTap,
                id: nil,
                material: material,
                page: scene,
                start: start,
                baseTilt: 0,
                motion: FeltBoardMotion(contact: start, center: clamped),
                center: clamped,
                finger: start,
                prevFinger: start,
                prevTime: now
            )
            contact = next
            drape = FeltClothDrape()
            feedback.begin(id: next.token)
        }
    }

    private func follow(_ point: CGPoint, layout: FeltBoardLayout, finished: Bool = false) {
        guard var current = contact, current.page == scene,
              point.x.isFinite, point.y.isFinite else { return }

        let now = ProcessInfo.processInfo.systemUptime
        let dt = max(0.004, min(0.05, now - current.prevTime))
        let stepDist = hypot(point.x - current.prevFinger.x, point.y - current.prevFinger.y)
        current.travelDistance += stepDist
        let radial = hypot(point.x - current.start.x, point.y - current.start.y)
        current.maxRadialFromStart = max(current.maxRadialFromStart, radial)
        current.velocity = CGSize(
            width: (point.x - current.prevFinger.x) / CGFloat(dt),
            height: (point.y - current.prevFinger.y) / CGFloat(dt)
        )
        current.prevFinger = point
        current.prevTime = now
        current.finger = point

        switch current.mode {
        case .pickingFromTray:
            if layout.board.contains(point) || radial >= 12 {
                current.hasLeftTray = true
            }
            let stageBox = CGRect(origin: .zero, size: layout.size)
            if let nextCenter = current.motion.follow(point, in: stageBox, radius: layout.pieceSide * 0.42) {
                current.center = nextCenter
            }

        case .placingFromBoardTap:
            if let nextCenter = current.motion.follow(point, in: layout.board, radius: layout.pieceSide / 2) {
                current.center = nextCenter
            }

        case .pressingOnBoard:
            guard let pieceID = current.id else { break }
            if !finished && FeltGestureClassifier.shouldTransitionToLift(
                start: current.start,
                current: point,
                pieceCenter: current.center,
                pieceSide: layout.pieceSide,
                travelDistance: current.travelDistance,
                maxRadialFromStart: current.maxRadialFromStart
            ) {
                current.mode = .liftingAndCarrying
                current.motion = FeltBoardMotion(contact: point, center: current.center)
                feedback.lift(id: current.token)
            } else if !finished {
                let key = scene.pieceKeys[current.material]
                let currentAdh = liveAdhesion[pieceID] ?? store.placement(scene: scene, pieceID: pieceID)?.adhesion ?? 0.65
                let res = pressSim.applyPressSmooth(
                    pieceID: pieceID,
                    finger: point,
                    center: current.center,
                    side: layout.pieceSide,
                    velocity: current.velocity,
                    dt: dt,
                    currentAdhesion: currentAdh,
                    tintHex: FeltBoardArt.woolTintHex(for: key),
                    reduceMotion: reduced
                )
                liveAdhesion[pieceID] = res.newAdhesion
                if res.shouldPlayRustle {
                    current.smoothed = true
                    let speedNorm = Float(min(1.6, hypot(current.velocity.width, current.velocity.height) / 360.0))
                    feedback.rub(id: current.token, speed: speedNorm)
                }
                if res.didReachFullSeat {
                    current.smoothed = true
                    feedback.seat(id: current.token)
                    _ = store.smooth(scene: scene, pieceID: pieceID, adhesion: 1.0)
                }
            }

        case .liftingAndCarrying:
            let stageBox = CGRect(origin: .zero, size: layout.size)
            if let nextCenter = current.motion.follow(point, in: stageBox, radius: layout.pieceSide * 0.42) {
                current.center = nextCenter
            }
        }

        contact = current
    }

    private func advanceSimulation(layout: FeltBoardLayout) {
        let now = ProcessInfo.processInfo.systemUptime
        let dt = max(0.004, min(0.05, now - lastTickTime))
        lastTickTime = now

        if var current = contact {
            let lifted = current.mode == .liftingAndCarrying
                || (current.mode == .pickingFromTray && current.hasLeftTray)
                || current.mode == .placingFromBoardTap
            drape.step(velocity: current.velocity, lifted: lifted, dt: dt, reduceMotion: reduced)

            if current.mode == .pressingOnBoard, let pieceID = current.id, now - current.prevTime >= 0.04 {
                let key = scene.pieceKeys[current.material]
                let currentAdh = liveAdhesion[pieceID] ?? store.placement(scene: scene, pieceID: pieceID)?.adhesion ?? 0.65
                let res = pressSim.applyPressSmooth(
                    pieceID: pieceID,
                    finger: current.finger,
                    center: current.center,
                    side: layout.pieceSide,
                    velocity: .zero,
                    dt: dt,
                    currentAdhesion: currentAdh,
                    tintHex: FeltBoardArt.woolTintHex(for: key),
                    reduceMotion: reduced
                )
                liveAdhesion[pieceID] = res.newAdhesion
                if res.didReachFullSeat {
                    current.smoothed = true
                    contact = current
                    feedback.seat(id: current.token)
                    _ = store.smooth(scene: scene, pieceID: pieceID, adhesion: 1.0)
                }
            }
        } else {
            drape.step(velocity: .zero, lifted: false, dt: dt, reduceMotion: reduced)
        }

        pressSim.advance(dt: dt, reduceMotion: reduced)
    }

    private func finishGesture(at location: CGPoint, layout: FeltBoardLayout) {
        guard let current = contact else { return }
        defer { cancel() }

        let carryTilt = max(-6.0, min(6.0, drape.swingAngle * 0.45))

        switch current.mode {
        case .pickingFromTray:
            guard current.hasLeftTray || layout.board.contains(location) else {
                // Pure tap in tray: keeps swatch selected quietly
                return
            }
            guard layout.board.insetBy(dx: -10, dy: -10).contains(location) else { return }
            add(materialID: current.material, at: current.center, tilt: carryTilt, layout: layout, token: current.token)

        case .placingFromBoardTap:
            guard layout.board.insetBy(dx: -12, dy: -12).contains(location) else { return }
            add(materialID: current.material, at: current.center, tilt: carryTilt, layout: layout, token: current.token)

        case .pressingOnBoard:
            guard let pieceID = current.id else { return }
            let key = scene.pieceKeys[current.material]
            let finalAdh = min(1.0, (liveAdhesion[pieceID] ?? 0.65) + 0.14)
            liveAdhesion[pieceID] = finalAdh
            _ = store.smooth(scene: scene, pieceID: pieceID, adhesion: finalAdh)
            if !current.smoothed {
                feedback.press(id: current.token)
            }
            pressSim.emitLandingPuff(at: current.center, side: layout.pieceSide, tintHex: FeltBoardArt.woolTintHex(for: key), reduceMotion: reduced)
            triggerLandingSettle(pieceID)

        case .liftingAndCarrying:
            guard let pieceID = current.id else { return }
            if layout.tray.contains(location) {
                tuckPiece(pieceID, token: current.token)
            } else {
                let targetCenter = layout.board.insetBy(dx: -16, dy: -16).contains(location)
                    ? current.center
                    : layout.position(x: Double((current.center.x - layout.board.minX) / max(1, layout.board.width)),
                                      y: Double((current.center.y - layout.board.minY) / max(1, layout.board.height)))
                move(pieceID, to: targetCenter, tilt: carryTilt, layout: layout, token: current.token)
            }
        }
    }

    private func nudge(_ item: FeltBoardPlacement, dx: Double, dy: Double, layout: FeltBoardLayout) {
        guard contact == nil else { return }
        move(item.id, to: layout.position(x: item.x + dx, y: item.y + dy), tilt: item.tiltDegrees, layout: layout)
    }

    private func smoothPiece(_ pieceID: Int, adhesion: Double, center: CGPoint, key: String, side: CGFloat) {
        liveAdhesion[pieceID] = adhesion
        _ = store.smooth(scene: scene, pieceID: pieceID, adhesion: adhesion)
        pressSim.emitLandingPuff(at: center, side: side, tintHex: FeltBoardArt.woolTintHex(for: key), reduceMotion: reduced)
        triggerLandingSettle(pieceID)
    }

    private func add(materialID: Int, at point: CGPoint, tilt: Double, layout: FeltBoardLayout, token: UUID? = nil) {
        guard token != nil || contact == nil else { return }
        let pin = layout.normalized(point)
        guard let id = store.add(scene: scene, materialID: materialID, x: Double(pin.x), y: Double(pin.y),
                                 tilt: tilt, smoothness: 0.58) else {
            report(false)
            return
        }
        liveAdhesion[id] = 0.58
        let settledCenter = layout.position(x: Double(pin.x), y: Double(pin.y))
        if let token { feedback.press(id: token) } else { contactCue(nil) }
        let key = scene.pieceKeys[materialID]
        pressSim.emitLandingPuff(at: settledCenter, side: layout.pieceSide, tintHex: FeltBoardArt.woolTintHex(for: key), reduceMotion: reduced)
        triggerLandingSettle(id)
    }

    private func move(_ id: Int, to point: CGPoint, tilt: Double, layout: FeltBoardLayout, token: UUID? = nil) {
        let pin = layout.normalized(point)
        let saved = store.move(scene: scene, pieceID: id, x: Double(pin.x), y: Double(pin.y),
                               tilt: tilt, smoothness: 0.62)
        report(saved)
        guard saved, let updated = store.placement(scene: scene, pieceID: id) else { return }
        liveAdhesion[id] = updated.adhesion
        let settledCenter = layout.position(x: Double(pin.x), y: Double(pin.y))
        if let token { feedback.press(id: token) } else { contactCue(nil) }
        let key = scene.pieceKeys[updated.materialID]
        pressSim.emitLandingPuff(at: settledCenter, side: layout.pieceSide, tintHex: FeltBoardArt.woolTintHex(for: key), reduceMotion: reduced)
        triggerLandingSettle(id)
    }

    private func tuckPiece(_ id: Int, token: UUID?) {
        let saved = store.remove(scene: scene, pieceID: id)
        report(saved)
        guard saved else { return }
        liveAdhesion.removeValue(forKey: id)
        if let token {
            feedback.tuck(id: token)
        } else {
            let next = UUID()
            feedback.begin(id: next)
            feedback.tuck(id: next)
            feedback.end(id: next)
        }
    }

    private func triggerLandingSettle(_ id: Int) {
        guard !reduced else { return }
        let stamp = Landing(piece: id)
        landing = stamp
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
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
        drape = FeltClothDrape()
    }

    private func report(_ saved: Bool) {
        if !saved && (store.status == .protected || store.status == .writeFailed) { saveNotice = true }
    }

    // MARK: - Caregiver-Gated Photo Snapshot

    @MainActor
    private func captureSnapshot(layout: FeltBoardLayout) {
        cancel()
        guard layout.board.width > 0, layout.board.height > 0 else { return }
        let snapView = boardCanvas(layout, now: Date())
            .frame(width: layout.board.width, height: layout.board.height)
        let renderer = ImageRenderer(content: snapView)
        renderer.scale = 2.0
        if let image = renderer.uiImage {
            let shot = FeltSnapshot(scene: scene, image: image, takenAt: Date())
            snapshots.insert(shot, at: 0)
            if snapshots.count > 12 { snapshots.removeLast() }
            Sound.shared.play(.pop, volume: 0.42)
            Sound.shared.tap()
            if !reduced {
                flashOpacity = 0.65
                withAnimation(.easeOut(duration: 0.28)) { flashOpacity = 0 }
            }
        }
    }

    private func snapshotViewer(_ snap: FeltSnapshot) -> some View {
        VStack(spacing: 14) {
            HStack {
                Text("Felt Board Photo")
                    .font(.storyDisplay(22))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Button("Done") { viewingSnapshot = nil }
                    .font(.storyLabel(17))
                    .foregroundStyle(Theme.ink)
            }
            Image(uiImage: snap.image)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Theme.ink, lineWidth: 3))
            Button {
                let img = snap.image
                viewingSnapshot = nil
                exportRequest = CaregiverPhotoGate.Request { auth in
                    PhotoSaver.save(image: img, authorization: auth) { res in
                        exportResult = res
                    }
                }
            } label: {
                HStack(spacing: 8) {
                    ChromeIcon(name: "lock.fill", size: 16)
                    Text("Grown-ups: Save Copy to Photos")
                        .font(.storyLabel(16))
                }
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Theme.mint, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.ink, lineWidth: 2))
            }
            .buttonStyle(Squish())
        }
        .padding(20)
        .background(Theme.cream.ignoresSafeArea())
    }
}

/// Face-up supple cloth drape renderer using strictly positive horizontal strip scaling (zero peel/curl).
private struct FeltDrapePiece: View {
    let key: String
    let side: CGFloat
    let drape: FeltClothDrape
    let baseTilt: Double
    let reduceMotion: Bool

    var body: some View {
        let strips = drape.strips(count: 12)
        let pad = side * 0.42
        let canvasSide = side + pad * 2
        let lift = reduceMotion ? 0 : drape.liftAmount
        Canvas { ctx, size in
            guard let symbol = ctx.resolveSymbol(id: 0) else { return }
            let originX = (size.width - side) * 0.5
            let originY = (size.height - side) * 0.5
            for strip in strips {
                let y0 = strip.u0 * side
                let y1 = strip.u1 * side
                let h = (y1 - y0) + 0.75
                let destWidth = side * strip.scaleX
                let destX = originX + (side - destWidth) * 0.5 + strip.offsetX * side
                let destY = originY + y0 + strip.offsetY * side
                var g = ctx
                g.clip(to: Path(CGRect(x: destX, y: destY, width: destWidth, height: h)))
                if strip.shade < -0.004 {
                    g.addFilter(.brightness(Double(strip.shade)))
                }
                g.translateBy(x: originX + side * 0.5 + strip.offsetX * side, y: originY + side * 0.5 + strip.offsetY * side)
                g.scaleBy(x: strip.scaleX, y: strip.scaleY)
                g.draw(symbol, at: .zero)
            }
        } symbols: {
            Canvas { ctx, size in
                let rect = CGRect(origin: .zero, size: size)
                if !FeltBoardRasterArt.drawPiece(key, in: rect, ctx: ctx) {
                    FeltBoardArt.drawPiece(key, in: rect, ctx: ctx)
                }
            }
            .frame(width: side, height: side)
            .tag(0)
        }
        .frame(width: canvasSide, height: canvasSide)
        .rotationEffect(.degrees(baseTilt + (reduceMotion ? 0 : drape.swingAngle)))
        .shadow(
            color: Color(hex: 0x4E3B33).opacity(0.18 + Double(lift) * 0.12),
            radius: 3 + lift * 6,
            x: lift * 3,
            y: 4 + lift * 8
        )
    }
}

private struct FeltFiberDustLayer: View {
    let motes: [FeltFiberMote]

    var body: some View {
        Canvas { ctx, _ in
            for mote in motes {
                let fade = max(0.0, 1.0 - mote.progress)
                let color = Color(hex: mote.colorHex).opacity(0.84 * fade)
                var g = ctx
                g.translateBy(x: CGFloat(mote.x), y: CGFloat(mote.y))
                g.rotate(by: .radians(mote.angle))
                switch mote.kind {
                case .woolWisp:
                    let half = CGFloat(mote.length * 0.5)
                    var path = Path()
                    path.move(to: CGPoint(x: -half, y: 0))
                    path.addQuadCurve(to: CGPoint(x: half, y: 0), control: CGPoint(x: 0, y: -half * 0.35))
                    g.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
                case .lintDust:
                    let r = CGFloat(max(1.4, mote.length * 0.28))
                    g.fill(Path(ellipseIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2)), with: .color(color))
                case .warmSparkle:
                    let r = CGFloat(mote.length) * CGFloat(0.45 + 0.55 * sin(mote.progress * Double.pi))
                    let k = r * 0.24
                    var star = Path()
                    star.move(to: CGPoint(x: 0, y: -r))
                    star.addQuadCurve(to: CGPoint(x: r, y: 0), control: CGPoint(x: k, y: -k))
                    star.addQuadCurve(to: CGPoint(x: 0, y: r), control: CGPoint(x: k, y: k))
                    star.addQuadCurve(to: CGPoint(x: -r, y: 0), control: CGPoint(x: -k, y: k))
                    star.addQuadCurve(to: CGPoint(x: 0, y: -r), control: CGPoint(x: -k, y: -k))
                    star.closeSubpath()
                    g.fill(star, with: .color(color))
                }
            }
        }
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
