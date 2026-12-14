import SwiftUI

enum WaterPaintGame {
    static let entry = GameEntry(
        id: "water-paint", title: "Water Paint", tint: Color(hex: 0xABD7E1),
        icon: { AnyView(WaterPaintTile()) },
        play: { exit in AnyView(WaterPaintRoom(exit: exit)) }
    )
}

private struct WaterPaintTile: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 42).fill(Color(hex: 0xFFF0CB)).padding(42)
            ChromeIcon(name: "drop.fill", size: 104).foregroundStyle(Color(hex: 0x548BB5))
            ChromeIcon(name: "sparkle", size: 66).foregroundStyle(Color(hex: 0xD28192)).offset(x: 57, y: -42)
        }
        .accessibilityHidden(true)
    }
}

struct WaterPaintRoom: View {
    let exit: () -> Void
    @StateObject private var store = WaterPaintStore()
    @State private var page: WaterPaintScene = .princess
    @State private var choosing = true
    @State private var stroke: WaterPaintStroke?
    @State private var splash: Splash?
    @State private var wetEdge: WetEdge?
    @State private var dampTrail = WaterPaintDampTrail()
    @State private var saveNotice = false
    @State private var celebrated: Set<WaterPaintScene> = []
    @State private var feedback = WaterPaintFeedback()
    @GestureState private var contactActive = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Splash: Identifiable {
        let id = UUID()
        let point: CGPoint
    }

    private struct WetEdge {
        let point: CGPoint
        let direction: Double
    }

    var body: some View {
        GeometryReader { geometry in
            let size = WaterPaintLayout.surface(in: geometry.size)
            HStack(spacing: 0) {
                chrome(size: size).frame(width: WaterPaintLayout.rail)
                if choosing {
                    picker(size: size)
                } else {
                    canvas(size: size).accessibilityHidden(true)
                }
            }
            .background(Theme.cream.ignoresSafeArea())
        }
        .onChange(of: contactActive) { active in
            guard !active, let token = stroke?.token else { return }
            DispatchQueue.main.async {
                if stroke?.token == token && !contactActive { finishStroke() }
            }
        }
        .onChange(of: phase) { next in
            if next != .active {
                finishStroke()
                dampTrail = WaterPaintDampTrail()
            }
        }
        .onDisappear { finishStroke() }
        .alert("Check saved pictures", isPresented: $saveNotice) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("This change could not be saved. Your earlier picture was not removed. Ask a grown-up to check device space.")
        }
    }

    private func chrome(size: CGSize) -> some View {
        VStack(spacing: 7) {
            round("house.fill", name: "Home") {
                finishStroke()
                guard !saveNotice else { return }
                exit()
                PlayControlFeedback.turn()
            }
            if !choosing {
                round("square.grid.2x2.fill", name: "Choose picture") {
                    finishStroke()
                    guard !saveNotice else { return }
                    choosing = true
                    PlayControlFeedback.turn()
                }
            }
            Spacer(minLength: 0)
            if !choosing {
                if store.board.canvas(for: page).canUndo {
                    round("arrow.uturn.backward", name: "Undo brush stroke") { changeHistory(redo: false) }
                }
                if store.board.canvas(for: page).canRedo {
                    round("arrow.uturn.forward", name: "Redo brush stroke") { changeHistory(redo: true) }
                }
                round("drop.fill", name: "Reveal a patch of this picture") { paintNextPatch(size: size) }
            }
        }
        .padding(.vertical, 6)
    }

    private func round(_ symbol: String, name: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ChromeIcon(name: symbol, size: 24)
                .foregroundStyle(Theme.ink)
                .frame(width: 48, height: 48)
                .background(Theme.cream, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.ink, lineWidth: 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(name)
    }

    private func picker(size: CGSize) -> some View {
        let width = max(64, min(210, (size.width - 44) / 4))
        let height = min(width * 0.75, (size.height - 30) / 2)
        return LazyVGrid(columns: Array(repeating: GridItem(.fixed(width), spacing: 10), count: 4), spacing: 10) {
            ForEach(WaterPaintScene.allCases, id: \.self) { scene in
                Button {
                    PlayControlFeedback.turn()
                    page = scene
                    dampTrail = WaterPaintDampTrail()
                    splash = nil
                    wetEdge = nil
                    choosing = false
                } label: {
                    Canvas { ctx, canvasSize in
                        WaterPaintArt.draw(scene.rawValue, in: CGRect(origin: .zero, size: canvasSize), ctx: ctx, wet: true)
                    }
                    .frame(width: width, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: 15))
                    .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Theme.ink, lineWidth: 2))
                }
                .buttonStyle(Squish())
                .accessibilityLabel(scene == .kingfisher ? "Kingfisher at Willow Bridge" : AccessColor.words(scene.rawValue))
            }
        }
        .frame(width: size.width, height: size.height)
        .accessibilityElement(children: .contain)
    }

    private func canvas(size: CGSize) -> some View {
        let cells = Set(store.board.canvas(for: page).revealed).union(stroke?.preview ?? [])
        return ZStack {
            Canvas { context, dimensions in
                let rect = CGRect(origin: .zero, size: dimensions)
                WaterPaintArt.draw(page.rawValue, in: rect, ctx: context, wet: false)
                if !cells.isEmpty {
                    var colored = context
                    colored.clip(to: revealPath(cells, in: rect))
                    WaterPaintArt.draw(page.rawValue, in: rect, ctx: colored, wet: true)
                }
            }
            if !dampTrail.deposits.isEmpty, !reduceMotion {
                WaterPaintDampOverlay(trail: dampTrail, footprint: CGSize(
                    width: size.width * 8 / CGFloat(WaterPaintMask.columns),
                    height: size.height * 8 / CGFloat(WaterPaintMask.rows)
                ))
                .task { await dryPaper() }
            }
            if let wetEdge {
                WaterPaintWetEdge(
                    footprint: CGSize(width: size.width * 8 / CGFloat(WaterPaintMask.columns),
                                      height: size.height * 8 / CGFloat(WaterPaintMask.rows)),
                    direction: wetEdge.direction, reduced: reduceMotion,
                    pigment: page == .kingfisher ? 0x64B6AE : 0x7DCBE2
                )
                .position(wetEdge.point)
            }
            if let splash, !reduceMotion {
                WaterPaintContactFX(diameter: 27, reduceMotion: reduceMotion)
                    .id(splash.id)
                    .position(splash.point)
                    .allowsHitTesting(false)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .updating($contactActive) { _, active, _ in active = true }
                .onChanged { addSample(at: $0.location, size: size) }
                .onEnded {
                    addSample(at: $0.location, size: size)
                    finishStroke(released: true)
                }
        )
    }

    @MainActor
    private func dryPaper() async {
        while !Task.isCancelled, let newest = dampTrail.deposits.last {
            let remaining = newest.time + WaterPaintDampTrail.lifetime - ProcessInfo.processInfo.systemUptime
            if remaining <= 0 {
                dampTrail = WaterPaintDampTrail()
                return
            }
            do { try await Task.sleep(nanoseconds: UInt64(remaining * 1_000_000_000)) }
            catch { return }
        }
    }

    private func revealPath(_ cells: Set<Int>, in rect: CGRect) -> Path {
        let dx = rect.width / CGFloat(WaterPaintMask.columns)
        let dy = rect.height / CGFloat(WaterPaintMask.rows)
        var path = Path()
        for row in 0..<WaterPaintMask.rows {
            var start: Int?
            for column in 0...WaterPaintMask.columns {
                if column < WaterPaintMask.columns && cells.contains(row * WaterPaintMask.columns + column) {
                    if start == nil { start = column }
                } else if let run = start {
                    path.addRect(CGRect(x: CGFloat(run) * dx, y: CGFloat(row) * dy,
                                        width: CGFloat(column - run) * dx, height: dy))
                    start = nil
                }
            }
        }
        return path
    }

    private func addSample(at position: CGPoint, size: CGSize) {
        guard !choosing, phase == .active, size.width > 0, size.height > 0,
              position.x.isFinite, position.y.isFinite else { return }
        guard CGRect(origin: .zero, size: size).contains(position) else {
            stroke?.leaveCanvas()
            wetEdge = nil
            return
        }
        let point = WaterPaintPoint(x: Double(position.x / size.width), y: Double(position.y / size.height))
        if stroke == nil {
            let fresh = WaterPaintStroke(page: page, baseline: Set(store.board.canvas(for: page).revealed))
            stroke = fresh
            feedback.begin(id: fresh.token)
        }
        guard var current = stroke, current.page == page else { return }
        let prior = current.last
        let first = current.last == nil
        if current.sample(point) {
            if !reduceMotion { dampTrail.add(position, at: ProcessInfo.processInfo.systemUptime) }
            if first { splash = Splash(point: position) }
            let direction = prior.map { atan2(point.y - $0.y, point.x - $0.x) } ?? (-Double.pi / 4)
            wetEdge = WetEdge(point: position, direction: direction)
            feedback.contact(id: current.token)
        } else if prior != point {
            wetEdge = nil
        }
        stroke = current
    }

    private func finishStroke(released: Bool = false) {
        guard let current = stroke else { return }
        stroke = nil
        wetEdge = nil
        defer { feedback.end(id: current.token) }
        // A cancelled or interrupted contact is a preview, not a saved edit.
        guard released, phase == .active, !choosing, current.page == page else {
            dampTrail = WaterPaintDampTrail()
            splash = nil
            return
        }
        if store.reveal(scene: current.page, cells: current.preview) {
            completionCue(scene: current.page, before: current.baseline.count, token: current.token)
        } else if store.status == .writeFailed || store.status == .protected {
            dampTrail = WaterPaintDampTrail()
            saveNotice = true
        }
    }

    private func paintNextPatch(size: CGSize) {
        guard stroke == nil else { return }
        let columns = WaterPaintMask.columns
        let rows = WaterPaintMask.rows
        let shown = Set(store.board.canvas(for: page).revealed)
        // Follow an ordered field of large paint patches, one deliberate action at a time.
        for y in stride(from: 3, to: rows, by: 5) {
            for x in stride(from: 3, to: columns, by: 5) where !shown.contains(y * columns + x) {
            paintPatch(x: x, y: y, size: size)
                return
            }
        }
        if let cell = (0..<(columns * rows)).first(where: { !shown.contains($0) }) {
            paintPatch(x: cell % columns, y: cell / columns, size: size)
        }
    }

    private func paintPatch(x: Int, y: Int, size: CGSize) {
        let before = store.board.canvas(for: page).revealed.count
        let point = WaterPaintPoint(x: (Double(x) + 0.5) / Double(WaterPaintMask.columns),
                                    y: (Double(y) + 0.5) / Double(WaterPaintMask.rows))
        if store.reveal(scene: page, points: [point]) {
            if !reduceMotion {
                let center = CGPoint(x: CGFloat(point.x) * size.width, y: CGFloat(point.y) * size.height)
                dampTrail.add(center, at: ProcessInfo.processInfo.systemUptime)
                splash = Splash(point: center)
            }
            let token = UUID()
            feedback.begin(id: token)
            feedback.contact(id: token)
            completionCue(scene: page, before: before, token: token)
            feedback.end(id: token)
        } else if store.status == .writeFailed || store.status == .protected {
            saveNotice = true
        }
    }

    private func changeHistory(redo: Bool) {
        guard stroke == nil else { return }
        dampTrail = WaterPaintDampTrail()
        let saved = redo ? store.redo(scene: page) : store.undo(scene: page)
        PlayControlFeedback.history(saved: saved)
        if !saved && (store.status == .writeFailed || store.status == .protected) { saveNotice = true }
    }

    private func completionCue(scene: WaterPaintScene, before: Int, token: UUID) {
        let total = WaterPaintMask.columns * WaterPaintMask.rows
        let count = store.board.canvas(for: scene).revealed.count
        if before * 10 < total * 9, count * 10 >= total * 9, celebrated.insert(scene).inserted {
            feedback.complete(id: token)
        }
    }
}
