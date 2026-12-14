import SwiftUI

enum WindowFogGame {
    static let entry = GameEntry(
        id: "window-fog", title: "Foggy Window", tint: Color(hex: 0x9BBFCB),
        icon: { AnyView(WindowFogTile()) },
        play: { exit in AnyView(WindowFogRoom(exit: exit)) }
    )
}

private struct WindowFogTile: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 39).fill(Color(hex: 0xC18D66)).padding(42)
            RoundedRectangle(cornerRadius: 32).fill(Color(hex: 0xCBDFE1)).padding(55)
            ChromeIcon(name: "hand.draw.fill", size: 92).foregroundStyle(Theme.ink)
            ChromeIcon(name: "sparkle", size: 58).foregroundStyle(Color(hex: 0xE29190)).offset(x: 53, y: -46)
        }
        .accessibilityHidden(true)
    }
}

private struct WindowFogRoom: View {
    let exit: () -> Void
    @StateObject private var store = WindowFogStore()
    @State private var page: WindowFogScene = .garden
    @State private var choosing = false
    @State private var wipe: Wipe?
    @State private var mark: Mark?
    @State private var breath: Breath?
    @State private var remistSince: Date?
    @State private var remistAtRest = false
    @State private var notice = false
    @State private var feedback = WindowFogFeedback()
    @GestureState private var contactActive = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Wipe {
        let token = UUID()
        let page: WindowFogScene
        let original: Set<Int>
        var last: WindowFogPoint?
        var cells: Set<Int> = []
    }

    private struct Mark {
        var points: [CGPoint]
        let time: Date
    }

    private struct Breath {
        let token = UUID()
        let time = Date()
        let previous: Set<Int>
    }

    var body: some View {
        GeometryReader { geometry in
            let surface = CGSize(width: geometry.size.width, height: max(1, geometry.size.height - 59))
            VStack(spacing: 0) {
                controls.frame(height: 59)
                if choosing { picker(size: surface) }
                else { glass(size: surface) }
            }
            .background(Theme.cream.ignoresSafeArea())
        }
        .onChange(of: contactActive) { active in
            guard !active, let token = wipe?.token else { return }
            DispatchQueue.main.async {
                if wipe?.token == token && !contactActive { finish() }
            }
        }
        .onChange(of: phase) { next in
            if next != .active { finish(); mark = nil; clearRemist() }
        }
        .onDisappear { finish() }
        .alert("Check saved window", isPresented: $notice) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The latest change could not be saved. The previous window is still kept. Ask a grown-up to check device space.")
        }
    }

    private var controls: some View {
        HStack(spacing: 8) {
            tool("house.fill", title: "Home") {
                finish()
                guard !notice else { return }
                exit()
                PlayControlFeedback.turn()
            }
            tool("square.grid.2x2.fill", title: choosing ? "Back to the window" : "Choose a window") {
                finish()
                guard !notice else { return }
                mark = nil
                clearRemist()
                choosing.toggle()
                PlayControlFeedback.turn()
            }
            Spacer(minLength: 0)
            if !choosing { editControls }
        }
        .padding(.horizontal, 8)
        .background(Theme.cream)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.ink).frame(height: 2).allowsHitTesting(false) }
    }

    private func history(_ saved: Bool) {
        if saved { mark = nil; clearRemist() }
        PlayControlFeedback.history(saved: saved)
        report(saved)
    }

    private var editControls: some View {
        let saved = store.board.canvas(for: page)
        return HStack(spacing: 8) {
            if saved.canUndo {
                tool("arrow.uturn.left", title: "Undo the last wipe") {
                    guard wipe == nil else { return }
                    history(store.undo(scene: page))
                }
            }
            if saved.canRestore {
                tool("rectangle.2.swap", title: "Restore the other saved wipe pattern") {
                    guard wipe == nil else { return }
                    history(store.restore(scene: page))
                }
            } else if saved.canRefog {
                tool("wind", title: "Breathe on the glass and keep this pattern",
                     hint: "Fogs the window again. Your current pattern can be restored.") {
                    guard wipe == nil else { return }
                    breatheOnGlass()
                }
            }
            tool("hand.draw.fill", title: "Wipe one more patch",
                 hint: "Clears a small area. You can also drag a finger across the glass.",
                 prominent: true) { assist() }
        }
    }

    private func breatheOnGlass() {
        let previous = Set(store.board.canvas(for: page).revealed)
        let saved = store.refog(scene: page)
        report(saved)
        guard saved else { return }
        mark = nil
        clearRemist()
        WindowFogFeedback.refog()
        guard !reduceMotion else { return }
        let puff = Breath(previous: previous)
        breath = puff
        DispatchQueue.main.asyncAfter(deadline: .now() + WindowFogDetails.breathDuration) {
            if breath?.token == puff.token { breath = nil }
        }
    }

    private func tool(_ symbol: String, title: String, hint: String = "", prominent: Bool = false,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ChromeIcon(name: symbol, size: 23)
                .foregroundStyle(Theme.ink)
                .frame(width: 47, height: 47)
                .background(Color(hex: prominent ? 0xF3D18F : 0xD7E5E3), in: RoundedRectangle(cornerRadius: 15))
                .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Theme.ink, lineWidth: 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(title)
        .accessibilityHint(hint)
    }

    private func picker(size: CGSize) -> some View {
        let width = min((size.width - 42) / 3, 305)
        let height = min(size.height - 24, width * 0.81)
        return HStack(spacing: 10) {
            ForEach(WindowFogScene.allCases, id: \.self) { scene in
                Button {
                    PlayControlFeedback.turn()
                    page = scene
                    choosing = false
                } label: {
                    Canvas { ctx, extent in
                        WindowFogArt.draw(scene.rawValue, in: CGRect(origin: .zero, size: extent), ctx: ctx)
                    }
                    .frame(width: width, height: height)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Theme.ink, lineWidth: 3))
                }
                .buttonStyle(Squish())
                .accessibilityLabel(AccessColor.words(scene.rawValue) + " window")
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private func glass(size: CGSize) -> some View {
        let pane = WindowFogDetails.pane(in: size)
        return ZStack(alignment: .topLeading) {
            Canvas { ctx, dimensions in
                WindowFogDetails.drawCasing(ctx, bounds: CGRect(origin: .zero, size: dimensions), pane: pane)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            wipeablePane(size: pane.size)
                .offset(x: pane.minX, y: pane.minY)
        }
        .frame(width: size.width, height: size.height)
    }

    private func wipeablePane(size: CGSize) -> some View {
        let saved = Set(store.board.canvas(for: page).revealed)
        let cleared = saved.union(wipe?.cells ?? [])
        return ZStack {
            if let breath, !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { frame in
                    Canvas { ctx, dimensions in
                        let rect = CGRect(origin: .zero, size: dimensions)
                        let elapsed = frame.date.timeIntervalSince(breath.time)
                        drawGlass(ctx, rect: rect, cleared: breath.previous,
                                  cloud: WindowFogDetails.breathCloud(in: rect, elapsed: elapsed))
                    }
                }
            } else {
                Canvas { ctx, dimensions in
                    drawGlass(ctx, rect: CGRect(origin: .zero, size: dimensions), cleared: cleared)
                }
            }
            if !reduceMotion {
                if let remistSince { remist(date: remistSince, cleared: cleared) }
                else if remistAtRest { remistLayer(opacity: 0.15, cleared: cleared) }
            }
            if let mark, !reduceMotion { wetDetails(mark: mark) }
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                .updating($contactActive) { _, active, _ in active = true }
                .onChanged { add($0.location, size: size) }
                .onEnded {
                    add($0.location, size: size)
                    finish(released: true)
                }
        )
        .accessibilityHidden(true)
    }

    private func drawGlass(_ ctx: GraphicsContext, rect: CGRect, cleared: Set<Int>, cloud: CGRect = .null) {
        WindowFogArt.draw(page.rawValue, in: rect, ctx: ctx)
        drawReflection(ctx, rect: rect)
        let fog = fogPath(in: rect, cleared: cleared)
        let inverse = FillStyle(eoFill: true)
        drawCondensation(ctx, fog: fog, rect: rect, style: inverse)
        if !cloud.isNull {
            let inner = Path(ellipseIn: cloud)
            let outer = Path(ellipseIn: cloud.insetBy(dx: -cloud.width * 0.04, dy: -cloud.height * 0.04))
            var bloom = ctx
            bloom.clip(to: wipePath(in: rect, cleared: cleared))
            var rim = outer
            rim.addPath(inner)
            bloom.fill(rim, with: .color(Color(hex: 0xDAE9EB).opacity(0.29)), style: inverse)
            bloom.clip(to: inner)
            drawCondensation(bloom, fog: Path(rect), rect: rect, style: FillStyle())
        }
        ctx.stroke(Path(rect.insetBy(dx: 1, dy: 1)), with: .color(Color(hex: 0x5D5665)), lineWidth: 2)
    }

    private func drawCondensation(_ ctx: GraphicsContext, fog: Path, rect: CGRect, style: FillStyle) {
        ctx.fill(fog, with: .linearGradient(Gradient(colors: [
            Color(hex: 0xDDECEB).opacity(0.83), Color(hex: 0xAFCED5).opacity(0.94)
        ]), startPoint: rect.origin, endPoint: CGPoint(x: rect.midX, y: rect.maxY)), style: style)
        var wet = ctx
        wet.clip(to: fog, style: style)
        drawBeads(wet, rect: rect)
    }

    private func drawReflection(_ ctx: GraphicsContext, rect: CGRect) {
        // Diffuse daylight drawn on the glass, not on the garden illustration.
        let stripes: [[CGFloat]] = [[0.07, 0.13, 0.19, 0.13, 0.10, 0.37, 0.04, 0.37],
                                    [0.21, 0.13, 0.24, 0.13, 0.15, 0.37, 0.12, 0.37]]
        for points in stripes {
            let path = Path { p in
                p.move(to: CGPoint(x: points[0] * rect.width, y: points[1] * rect.height))
                for i in [2, 4, 6] {
                    p.addLine(to: CGPoint(x: points[i] * rect.width, y: points[i+1] * rect.height))
                }
                p.closeSubpath()
            }
            ctx.fill(path, with: .color(Color(hex: 0xFFF4D2).opacity(0.16)))
        }
    }

    private func fogPath(in rect: CGRect, cleared: Set<Int>) -> Path {
        var fog = Path(rect)
        fog.addPath(wipePath(in: rect, cleared: cleared))
        return fog
    }

    private func wipePath(in rect: CGRect, cleared: Set<Int>) -> Path {
        var fog = Path()
        let dx = rect.width / CGFloat(WindowFogMask.columns)
        let dy = rect.height / CGFloat(WindowFogMask.rows)
        for row in 0..<WindowFogMask.rows {
            var start: Int?
            for x in 0...WindowFogMask.columns {
                if x < WindowFogMask.columns, cleared.contains(row * WindowFogMask.columns + x) {
                    if start == nil { start = x }
                } else if let run = start {
                    fog.addRect(CGRect(x: CGFloat(run) * dx, y: CGFloat(row) * dy, width: CGFloat(x - run) * dx, height: dy))
                    start = nil
                }
            }
        }
        return fog
    }

    private func drawBeads(_ wet: GraphicsContext, rect: CGRect) {
        for index in 0..<44 {
            let x = CGFloat((index * 71 + 7) % 103) / 103 * rect.width
            let y = CGFloat((index * 43 + 21) % 107) / 107 * rect.height
            let r = CGFloat(2 + index % 4)
            let bead = CGRect(x: x, y: y, width: r * 1.5, height: r * 2.1)
            if index.isMultiple(of: 5) {
                let streak = CGRect(x: x + r * 0.55, y: y, width: 1.3, height: r * 4.5)
                wet.fill(Path(roundedRect: streak, cornerRadius: 0.65), with: .color(Color(hex: 0x64949F).opacity(0.26)))
            }
            wet.fill(Path(ellipseIn: bead.offsetBy(dx: 1, dy: 1)), with: .color(Color(hex: 0x64949F).opacity(0.49)))
            wet.fill(Path(ellipseIn: bead), with: .color(Color.white.opacity(0.46)))
        }
    }

    private func remist(date: Date, cleared: Set<Int>) -> some View {
        // A light sheen drifts back over the wiped glass. The saved
        // pattern stays whole; the next contact clears the sheen.
        TimelineView(.periodic(from: date, by: 0.8)) { timeline in
            let opacity = WindowFogDetails.remist(elapsed: timeline.date.timeIntervalSince(date), reduceMotion: reduceMotion)
            if opacity > 0 { remistLayer(opacity: opacity, cleared: cleared) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func remistLayer(opacity: Double, cleared: Set<Int>) -> some View {
        Canvas { ctx, size in
            let path = wipePath(in: CGRect(origin: .zero, size: size), cleared: cleared)
            ctx.fill(path, with: .color(.white.opacity(opacity)))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func clearRemist() {
        breath = nil
        remistSince = nil
        remistAtRest = false
    }

    private func wetDetails(mark: Mark) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            Canvas { ctx, size in
                let board = CGRect(origin: .zero, size: size)
                WindowFogDetails.draw(in: ctx, board: board, points: mark.points,
                                      elapsed: timeline.date.timeIntervalSince(mark.time), reduceMotion: reduceMotion)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func add(_ point: CGPoint, size: CGSize) {
        guard phase == .active, !choosing, size.width > 0, size.height > 0 else { return }
        guard CGRect(origin: .zero, size: size).contains(point) else {
            // An off-pane excursion isn't a stroke across the visible glass.
            wipe?.last = nil
            return
        }
        let normalized = CGPoint(x: point.x / size.width, y: point.y / size.height)
        let cellPoint = WindowFogPoint(x: Double(normalized.x), y: Double(normalized.y))
        if wipe == nil {
            clearRemist()
            let fresh = Wipe(page: page, original: Set(store.board.canvas(for: page).revealed))
            wipe = fresh
            feedback.begin(id: fresh.token)
        }
        guard var active = wipe, active.page == page else { return }
        let pair = active.last.map { [$0, cellPoint] } ?? [cellPoint]
        let cells = WindowFogMask.cells(for: pair)
        if cells.contains(where: { !active.original.contains($0) && !active.cells.contains($0) }) {
            feedback.contact(id: active.token)
            if !reduceMotion { leaveWetTrace(at: normalized, in: size) }
        }
        active.cells.formUnion(cells)
        active.last = cellPoint
        wipe = active
    }

    /// Beads are cosmetic, sampled only where this stroke actually clears glass.
    /// Let the visible trace follow a long wipe instead of drying at its first dot.
    private func leaveWetTrace(at point: CGPoint, in size: CGSize) {
        let now = Date()
        if var trace = mark, now.timeIntervalSince(trace.time) < 0.55 {
            if let last = trace.points.last,
               hypot((last.x - point.x) * size.width, (last.y - point.y) * size.height) < 13 { return }
            if trace.points.count >= WindowFogDetails.maxMarks { trace.points.removeFirst() }
            trace.points.append(point)
            mark = trace
            return
        }
        mark = Mark(points: [point], time: now)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.7) {
            if mark?.time == now { mark = nil }
        }
    }

    private func finish(released: Bool = false) {
        guard let active = wipe else { return }
        wipe = nil
        defer { feedback.end(id: active.token) }
        guard released, phase == .active, !choosing, active.page == page else {
            mark = nil
            return
        }
        guard !active.cells.isSubset(of: active.original) else { return }
        let saved = store.wipe(scene: active.page, cells: active.cells)
        if saved {
            feedback.drip(id: active.token)
            if !reduceMotion {
                let stamp = Date()
                remistSince = stamp
                DispatchQueue.main.asyncAfter(deadline: .now() + 42) {
                    if remistSince == stamp {
                        remistSince = nil
                        remistAtRest = true
                    }
                }
            }
        }
        report(saved)
    }

    private func report(_ saved: Bool) {
        if !saved && (store.status == .protected || store.status == .writeFailed) { notice = true }
    }

    private func assist() {
        clearRemist()
        guard wipe == nil else { return }
        let columns = WindowFogMask.columns
        let rows = WindowFogMask.rows
        let cells = Set(store.board.canvas(for: page).revealed)
        guard let index = WindowFogMask.nextPatch(excluding: cells) else { return }
        let p = WindowFogPoint(x: (Double(index % columns) + 0.5) / Double(columns),
                               y: (Double(index / columns) + 0.5) / Double(rows))
        let saved = store.wipe(scene: page, cells: WindowFogMask.cells(for: [p]))
        if saved {
            let token = UUID()
            feedback.begin(id: token)
            feedback.contact(id: token)
            feedback.end(id: token)
        }
        report(saved)
    }
}
