import Combine
import SwiftUI

enum BubbleGardenGame {
    static let entry = GameEntry(
        id: "bubble-garden", title: "Bubble Garden", tint: Color(hex: 0xA8D9BE),
        icon: { AnyView(BubbleGardenTile()) },
        play: { exit in AnyView(BubbleGardenRoom(exit: exit)) }
    )
}

private struct BubbleGardenTile: View {
    var body: some View {
        ZStack {
            Circle().fill(Color(hex: 0xA7D6DA)).frame(width: 218, height: 218)
            Circle().strokeBorder(Color(hex: 0x69949B), lineWidth: 6).frame(width: 218, height: 218)
            Canvas { context, size in
                let rect = CGRect(origin: .zero, size: size)
                if !BubbleGardenRasterArt.drawReveal("sunflower", variant: 0, in: rect, ctx: context) {
                    BubbleGardenArt.drawReveal("sunflower", in: rect, ctx: context)
                }
            }
            .frame(width: 156, height: 156)
            Circle()
                .strokeBorder(
                    AngularGradient(
                        gradient: Gradient(colors: [
                            Color(hex: 0x6FD4E6, alpha: 0.90),
                            Color(hex: 0xF9B8D2, alpha: 0.88),
                            Color(hex: 0xFCE58F, alpha: 0.88),
                            Color(hex: 0x8CEAD0, alpha: 0.90),
                            Color(hex: 0x6FD4E6, alpha: 0.90),
                        ]),
                        center: .center
                    ),
                    lineWidth: 5
                )
                .frame(width: 204, height: 204)
            Capsule().fill(Theme.cream).frame(width: 36, height: 12).rotationEffect(.degrees(-45)).offset(x: -60, y: -62)
        }
        .accessibilityHidden(true)
    }
}

/// Pure geometric layout & grounded-seating solver for Bubble Garden.
/// Uses Foundation types only so portable XCTests run without UIKit/SwiftUI.
enum BubbleGardenLayout {
    static let rail: CGFloat = 59
    static let origins: [CGPoint] = [
        CGPoint(x: 0.28, y: 0.50), CGPoint(x: 0.51, y: 0.67), CGPoint(x: 0.72, y: 0.44),
        CGPoint(x: 0.40, y: 0.33), CGPoint(x: 0.64, y: 0.74), CGPoint(x: 0.82, y: 0.62),
        CGPoint(x: 0.18, y: 0.73)
    ]

    static func radius(_ size: CGSize) -> CGFloat {
        min(54, max(25, min(size.width, size.height) * 0.083))
    }

    static func point(_ uv: CGPoint, in size: CGSize) -> CGPoint {
        CGPoint(x: uv.x * size.width, y: uv.y * size.height)
    }

    /// Cycling through seven positions can put a new bubble directly over
    /// one that hasn't popped. Prefer a free spot, even after a manual move.
    static func spawn(sequence: Int, occupied: [CGPoint], in size: CGSize) -> CGPoint {
        let clearance = 2 * radius(size) + 6
        var best = CGPoint.zero
        var largest: CGFloat = -1
        for offset in origins.indices {
            let index = (sequence + offset) % origins.count
            let candidate = point(origins[index], in: size)
            var gap = CGFloat.infinity
            for center in occupied {
                let distance = hypot(center.x - candidate.x, center.y - candidate.y)
                gap = min(gap, distance)
            }
            if gap >= clearance { return candidate }
            if gap > largest { best = candidate; largest = gap }
        }
        return best
    }

    /// A sweep off the wand aims into the garden; tap still takes the stable sequence.
    static func aimedSpawn(_ gesture: CGSize, occupied: [CGPoint], in size: CGSize) -> CGPoint? {
        guard gesture.width.isFinite, gesture.height.isFinite,
              hypot(gesture.width, gesture.height) >= 14 else { return nil }
        let r = radius(size)
        let p = CGPoint(x: size.width * 0.76 + gesture.width * 1.35,
                        y: size.height * 0.30 + gesture.height * 0.92)
        guard let target = BubbleGardenMotion.center(p, in: CGRect(origin: .zero, size: size), radius: r),
              occupied.allSatisfy({ hypot($0.x - target.x, $0.y - target.y) >= 2 * r + 6 }) else { return nil }
        return target
    }

    static func isOverPond(_ p: CGPoint, in size: CGSize) -> Bool {
        guard size.width > 0, size.height > 0 else { return false }
        let dx = (p.x / size.width * 1000 - 820) / 270
        let dy = (p.y / size.height * 600 - 526.5) / 132.5
        return dx * dx + dy * dy <= 1
    }

    static func revealCenter(_ p: CGPoint, in size: CGSize) -> CGPoint {
        let side = radius(size) * 1.75
        let x = min(size.width - side / 2, max(side / 2, p.x))
        let y = min(size.height - side * 0.2, max(side * 0.8, p.y))
        return CGPoint(x: x, y: y)
    }

    // MARK: - Grounded Soap Bottle, Wand Perch & Seated Reveal Solver

    static func bottleFrame(in size: CGSize) -> CGRect {
        guard size.width > 1, size.height > 1 else { return .zero }
        let side = min(124, max(76, min(size.width * 0.16, size.height * 0.22)))
        let x = max(14, size.width * 0.025)
        let y = max(4, size.height - side - max(8, size.height * 0.016))
        return CGRect(x: x, y: y, width: side, height: side)
    }

    static func bottleMouthCenter(in size: CGSize) -> CGPoint {
        let box = bottleFrame(in: size)
        return CGPoint(x: box.midX, y: box.minY + box.height * 0.24)
    }

    static func wandHoopRadius(in size: CGSize) -> CGFloat {
        guard size.width > 1, size.height > 1 else { return 20 }
        return min(24, max(15, min(size.width, size.height) * 0.036))
    }

    static func wandRestPosition(in size: CGSize) -> CGPoint {
        let mouth = bottleMouthCenter(in: size)
        let hoopR = wandHoopRadius(in: size)
        return CGPoint(x: mouth.x + hoopR * 0.55, y: mouth.y - hoopR * 1.42)
    }

    static func metrics(in size: CGSize) -> BubbleGardenMetrics {
        BubbleGardenMetrics(
            stageSize: size,
            baseRadius: radius(size),
            bottleFrame: bottleFrame(in: size),
            bottleMouth: bottleMouthCenter(in: size),
            wandRest: wandRestPosition(in: size),
            wandHoopRadius: wandHoopRadius(in: size),
            pondCenter: CGPoint(x: size.width * 0.82, y: size.height * (526.5 / 600.0)),
            pondRadii: CGSize(width: size.width * 0.27, height: size.height * (132.5 / 600.0))
        )
    }

    static func groundHorizonY(at x: CGFloat, scene: BubbleGardenScene, in size: CGSize) -> CGFloat {
        guard size.width > 1, size.height > 1 else { return 0 }
        let u = min(1, max(0, x / size.width))
        let base: CGFloat
        switch scene {
        case .meadow: base = 0.62
        case .pond: base = 0.64
        case .twilight: base = 0.63
        }
        let gentleSlope = CGFloat(sin(Double(u) * Double.pi) * 0.025)
        return size.height * (base + gentleSlope)
    }

    private static func isForbiddenGround(_ p: CGPoint, scene: BubbleGardenScene, side: CGFloat, in size: CGSize) -> Bool {
        let bottleGuard = bottleFrame(in: size).insetBy(dx: -side * 0.34, dy: -side * 0.22)
        if bottleGuard.contains(p) { return true }
        let dx = (p.x / size.width * 1000 - 820) / 292
        let dy = (p.y / size.height * 600 - 526.5) / 146
        if dx * dx + dy * dy <= 1 { return true }
        if scene == .pond && p.x > size.width * 0.42 && p.y > size.height * 0.53 {
            return true
        }
        return false
    }

    /// Ensures ground creations (flowers, bunny, ladybug) ALWAYS seat firmly on solid meadow
    /// grass outside the soap bottle and outside open pond water; butterflies fly in upper garden air.
    static func seatedRevealCenter(
        _ popPoint: CGPoint,
        kind: BubbleGardenKind,
        scene: BubbleGardenScene,
        occupied: [CGPoint],
        in size: CGSize
    ) -> CGPoint {
        guard size.width > 1, size.height > 1 else { return .zero }
        let r = radius(size)
        let side = r * 2.25
        let safeXMin = side * 0.54
        let safeXMax = max(safeXMin, size.width - side * 0.54)
        let clampedX = min(safeXMax, max(safeXMin, popPoint.x.isFinite ? popPoint.x : size.width * 0.5))

        if kind == .butterfly {
            let minY = max(side * 0.62, size.height * 0.16)
            let maxY = max(minY, min(groundHorizonY(at: clampedX, scene: scene, in: size) - side * 0.20, size.height * 0.52))
            let clampedY = min(maxY, max(minY, popPoint.y.isFinite ? popPoint.y : minY))
            return CGPoint(x: clampedX, y: clampedY)
        }

        let minY = groundHorizonY(at: clampedX, scene: scene, in: size)
        let maxY = max(minY, size.height - max(8, side * 0.16))
        let preferredY = min(maxY, max(minY, popPoint.y.isFinite ? popPoint.y : (minY + maxY) * 0.5))
        let direct = CGPoint(x: clampedX, y: preferredY)

        let minSpacing = side * 0.48
        if !isForbiddenGround(direct, scene: scene, side: side, in: size),
           occupied.allSatisfy({ hypot($0.x - direct.x, $0.y - direct.y) >= minSpacing }) {
            return direct
        }

        var best = CGPoint(x: min(safeXMax, max(safeXMin, size.width * 0.34)), y: (minY + maxY) * 0.5)
        var bestScore = CGFloat.infinity
        for gy in stride(from: 0.64, through: 0.89, by: 0.06) {
            for gx in stride(from: 0.14, through: 0.86, by: 0.06) {
                let cx = min(safeXMax, max(safeXMin, CGFloat(gx) * size.width))
                let floorY = groundHorizonY(at: cx, scene: scene, in: size)
                let cy = min(maxY, max(floorY, CGFloat(gy) * size.height))
                let cand = CGPoint(x: cx, y: cy)
                guard !isForbiddenGround(cand, scene: scene, side: side, in: size) else { continue }
                let nearestGap = occupied.map { hypot($0.x - cand.x, $0.y - cand.y) }.min() ?? minSpacing * 2
                let crowdPenalty: CGFloat = nearestGap < minSpacing ? (minSpacing - nearestGap) * 4.5 : 0
                let travelCost = hypot(cand.x - clampedX, cand.y - preferredY)
                let score = travelCost + crowdPenalty
                if score < bestScore {
                    bestScore = score
                    best = cand
                }
            }
        }
        return best
    }
}

private struct BubbleGardenRoom: View {
    let exit: () -> Void
    @StateObject private var store = BubbleGardenStore()
    @State private var scene: BubbleGardenScene = .meadow
    @State private var choosing = false
    @State private var sim = BubbleGardenSim()
    @State private var stageSize: CGSize = .zero
    @State private var frameTick: UInt64 = 0
    @State private var lastStepUptime: TimeInterval?
    @State private var lastTouchUptime: TimeInterval?
    /// A just-popped reveal: bursts at `from` (the pop point), then glides
    /// to its seated spot. The store write already happened once at pop time.
    private struct FreshReveal {
        let from: CGPoint
        let born: Date
    }
    @State private var freshReveals: [UUID: FreshReveal] = [:]
    @State private var feedback = BubbleGardenFeedback()
    @State private var saveNotice = false
    @GestureState private var contactActive = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduced

    private let frameClock = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geometry in
            let size = CGSize(width: geometry.size.width, height: max(1, geometry.size.height - BubbleGardenLayout.rail))
            VStack(spacing: 0) {
                rail(size: size)
                if choosing { picker(size: size) }
                else { garden(size: size) }
            }
            .background(Theme.cream.ignoresSafeArea())
            .onAppear {
                stageSize = size
                let metrics = BubbleGardenLayout.metrics(in: size)
                sim.ensureInitialized(metrics: metrics)
                sim.seedEntryBubblesIfNeeded(metrics: metrics)
                lastStepUptime = ProcessInfo.processInfo.systemUptime
            }
            .onChange(of: size) { next in
                stageSize = next
                sim.adapt(to: BubbleGardenLayout.metrics(in: next))
            }
        }
        .onAppear { _ = BubbleGardenAudio.shared }
        .onReceive(frameClock) { _ in
            guard phase == .active, !choosing, stageSize.width > 1, stageSize.height > 1 else {
                lastStepUptime = nil
                return
            }
            let now = ProcessInfo.processInfo.systemUptime
            let dt = lastStepUptime.map { max(0.0, min(1.0 / 24.0, now - $0)) } ?? (1.0 / 60.0)
            lastStepUptime = now
            let metrics = BubbleGardenLayout.metrics(in: stageSize)
            let events = sim.step(dt: dt, metrics: metrics, scene: scene, reduceMotion: reduced)
            handleEvents(events, metrics: metrics)
            frameTick &+= 1
        }
        .onChange(of: phase) { next in
            if next != .active {
                sim.cancelTouch()
                lastStepUptime = nil
                lastTouchUptime = nil
                freshReveals = [:]
            }
        }
        .onChange(of: contactActive) { active in
            if !active && sim.wand.isHeld {
                DispatchQueue.main.async {
                    guard !contactActive, stageSize.width > 1 else { return }
                    let metrics = BubbleGardenLayout.metrics(in: stageSize)
                    let events = sim.touchUp(at: sim.wand.position, metrics: metrics, reduceMotion: reduced)
                    handleEvents(events, metrics: metrics)
                    frameTick &+= 1
                }
            }
        }
        .onChange(of: scene) { _ in
            freshReveals = [:]
            lastTouchUptime = nil
            if stageSize.width > 1 {
                sim.reset(metrics: BubbleGardenLayout.metrics(in: stageSize))
            }
            frameTick &+= 1
        }
        .alert("Check saved garden", isPresented: $saveNotice) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The latest change couldn’t be saved. Your previous garden is still kept. Ask a grown-up to check device space.")
        }
    }

    // MARK: - Top Separated Rail

    private func rail(size: CGSize) -> some View {
        HStack(spacing: 9) {
            action("house.fill", label: "Home") { exit(); PlayControlFeedback.turn() }
            action("square.grid.2x2.fill", label: choosing ? "Back to this garden" : "Choose a garden") {
                sim.cancelTouch()
                lastTouchUptime = nil
                choosing.toggle()
                PlayControlFeedback.turn()
            }
            Spacer(minLength: 0)
            if !choosing {
                gardenHistory
            }
        }
        .padding(.horizontal, 8)
        .frame(height: BubbleGardenLayout.rail)
        .background(Theme.cream)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.ink).frame(height: 2).allowsHitTesting(false) }
    }

    private var gardenHistory: some View {
        let plot = store.board.plot(for: scene)
        return HStack(spacing: 9) {
            if plot.canUndo {
                action("arrow.uturn.left", label: "Undo the latest reveal") {
                    if !sim.wand.isHeld {
                        report(store.undo(scene: scene))
                    }
                }
            }
            if plot.canRestore {
                action("rectangle.2.swap", label: "Bring back the other saved garden") {
                    if !sim.wand.isHeld {
                        report(store.restore(scene: scene))
                    }
                }
            } else if plot.canRefill {
                action("leaf.fill", label: "Start a new patch and keep this garden", emphasized: !plot.hasRoom) {
                    if !sim.wand.isHeld {
                        report(store.refill(scene: scene))
                    }
                }
            }
        }
    }

    private func action(_ symbol: String, label: String, emphasized: Bool = false, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            ChromeIcon(name: symbol, size: 23)
                .foregroundStyle(Theme.ink)
                .frame(width: 47, height: 47)
                .background(emphasized ? Color(hex: 0xFFD891) : Color(hex: 0xD7EAE0), in: RoundedRectangle(cornerRadius: 15))
                .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(Theme.ink, lineWidth: emphasized ? 3 : 2))
        }
        .buttonStyle(Squish())
        .accessibilityLabel(label)
    }

    // MARK: - Scene Picker

    private func picker(size: CGSize) -> some View {
        let width = min((size.width - 40) / 3, 305)
        let height = min(size.height - 22, width * 0.81)
        return HStack(spacing: 10) {
            ForEach(BubbleGardenScene.allCases, id: \.self) { pick in
                Button {
                    PlayControlFeedback.turn()
                    scene = pick
                    choosing = false
                } label: {
                    backdrop(pick)
                        .frame(width: width, height: height)
                        .clipShape(RoundedRectangle(cornerRadius: 17))
                        .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(Theme.ink, lineWidth: 3))
                }
                .buttonStyle(Squish())
                .accessibilityLabel(AccessColor.words(pick.rawValue) + " garden")
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private func backdrop(_ scene: BubbleGardenScene) -> some View {
        Canvas { ctx, size in
            let rect = CGRect(origin: .zero, size: size)
            if !BubbleGardenRasterArt.drawScene(scene.rawValue, in: rect, ctx: ctx) {
                BubbleGardenArt.drawScene(scene.rawValue, in: rect, ctx: ctx)
                BubbleGardenVignette.draw(ctx, size: size, scene: scene)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    // MARK: - Full-Viewport Storybook Garden Stage

    private func garden(size: CGSize) -> some View {
        let metrics = BubbleGardenLayout.metrics(in: size)
        return Canvas { ctx, canvasSize in
            let _ = frameTick
            let now = Date()
            drawStage(ctx: ctx, size: canvasSize, metrics: metrics, now: now)
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .coordinateSpace(name: "bubble-garden")
        .contentShape(Rectangle())
        .gesture(stageGesture(size: size))
        .accessibilityChildren {
            stageAccessibility(metrics: metrics)
        }
    }

    @ViewBuilder
    private func stageAccessibility(metrics: BubbleGardenMetrics) -> some View {
        Button("Dip bubble wand in soap") {
            let events = sim.dipWandInBottle(metrics: metrics, reduceMotion: reduced)
            handleEvents(events, metrics: metrics)
            frameTick &+= 1
        }
        Button("Blow a bubble") {
            if let b = sim.spawnAccessibilityBubble(metrics: metrics) {
                feedback.blow(id: b.id)
                frameTick &+= 1
            }
        }
        ForEach(sim.bubbles) { bubble in
            Button("Bubble") {
                if let ev = sim.popBubble(id: bubble.id, metrics: metrics, reduceMotion: reduced) {
                    handleEvents([ev], metrics: metrics)
                    frameTick &+= 1
                }
            }
            .accessibilityAction(named: Text("Move left")) { nudge(bubble.id, dx: -0.12, dy: 0, metrics: metrics) }
            .accessibilityAction(named: Text("Move right")) { nudge(bubble.id, dx: 0.12, dy: 0, metrics: metrics) }
            .accessibilityAction(named: Text("Move up")) { nudge(bubble.id, dx: 0, dy: -0.13, metrics: metrics) }
            .accessibilityAction(named: Text("Move down")) { nudge(bubble.id, dx: 0, dy: 0.13, metrics: metrics) }
        }
    }

    private func stageGesture(size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("bubble-garden"))
            .updating($contactActive) { _, active, _ in active = true }
            .onChanged { sample in
                guard phase == .active, !choosing, size.width > 1 else { return }
                let metrics = BubbleGardenLayout.metrics(in: size)
                let now = ProcessInfo.processInfo.systemUptime
                if lastTouchUptime == nil {
                    lastTouchUptime = now
                    let events = sim.touchDown(at: sample.startLocation, metrics: metrics, reduceMotion: reduced)
                    handleEvents(events, metrics: metrics)
                } else {
                    let dt = max(1.0 / 240.0, min(1.0 / 24.0, now - (lastTouchUptime ?? now)))
                    lastTouchUptime = now
                    let events = sim.touchMove(to: sample.location, dt: dt, metrics: metrics, reduceMotion: reduced)
                    handleEvents(events, metrics: metrics)
                }
                frameTick &+= 1
            }
            .onEnded { sample in
                guard size.width > 1 else { return }
                lastTouchUptime = nil
                let metrics = BubbleGardenLayout.metrics(in: size)
                let events = sim.touchUp(at: sample.location, metrics: metrics, reduceMotion: reduced)
                handleEvents(events, metrics: metrics)
                frameTick &+= 1
            }
    }

    private func nudge(_ id: UUID, dx: CGFloat, dy: CGFloat, metrics: BubbleGardenMetrics) {
        if sim.nudgeBubble(id: id, dx: dx, dy: dy, metrics: metrics) {
            feedback.move(contact: UUID())
            frameTick &+= 1
        }
    }

    private func handleEvents(_ events: [BubbleSimEvent], metrics: BubbleGardenMetrics) {
        for ev in events {
            switch ev {
            case .dip(let id):
                feedback.dip(id: id)
            case .dipRelease(let id, _):
                feedback.dipRelease(id: id)
            case .blowStart(let id), .bubbleReleased(let id, _, _):
                feedback.blow(id: id)
            case .merge(let id, _, _):
                feedback.merge(id: id)
            case .split(let id, _, _):
                feedback.split(id: id)
            case .breeze(let id):
                feedback.breeze(id: id)
            case .pop(let id, let kind, let variant, let position, let radius, let overPond, let merged):
                if store.status == .protected {
                    report(false)
                } else if store.board.plot(for: scene).hasRoom {
                    let existing = store.board.creations(for: scene).map {
                        BubbleGardenLayout.point(CGPoint(x: $0.x, y: $0.y), in: metrics.stageSize)
                    }
                    let dest = BubbleGardenLayout.seatedRevealCenter(
                        position,
                        kind: kind,
                        scene: scene,
                        occupied: existing,
                        in: metrics.stageSize
                    )
                    let nx = Double(dest.x / max(1, metrics.stageSize.width))
                    let ny = Double(dest.y / max(1, metrics.stageSize.height))
                    // Single store write at pop time; the burst-and-glide
                    // animation below is presentation only.
                    let saved = store.discover(scene: scene, kind: kind, variant: variant, x: nx, y: ny, id: id)
                    if saved {
                        feedback.sparkle()
                        if !reduced {
                            freshReveals[id] = FreshReveal(from: position, born: Date())
                            DispatchQueue.main.asyncAfter(
                                deadline: .now() + BubbleGardenMotion.revealDuration + 0.08
                            ) {
                                freshReveals.removeValue(forKey: id)
                            }
                        }
                    } else {
                        report(false)
                    }
                }
                let radiusRatio = radius / max(1, metrics.baseRadius)
                if overPond {
                    feedback.pondPop(id: id, radiusRatio: radiusRatio)
                } else if merged || radius >= metrics.baseRadius * 1.24 {
                    feedback.popBig(id: id, radiusRatio: radiusRatio)
                } else if radius <= metrics.baseRadius * 0.78 {
                    feedback.popSmall(id: id, radiusRatio: radiusRatio)
                } else {
                    feedback.pop(id: id, radiusRatio: radiusRatio)
                }
            }
        }
    }

    private func report(_ saved: Bool) {
        PlayControlFeedback.history(saved: saved)
        if !saved && (store.status == .writeFailed || store.status == .protected) { saveNotice = true }
    }

    // MARK: - Layered Storybook Canvas Rendering

    private func drawStage(ctx: GraphicsContext, size: CGSize, metrics: BubbleGardenMetrics, now: Date) {
        let fullRect = CGRect(origin: .zero, size: size)
        if !BubbleGardenRasterArt.drawScene(scene.rawValue, in: fullRect, ctx: ctx) {
            BubbleGardenArt.drawScene(scene.rawValue, in: fullRect, ctx: ctx)
            BubbleGardenVignette.draw(ctx, size: size, scene: scene)
        }
        drawBreezeWisps(ctx: ctx, size: size)
        drawSeatedCreations(ctx: ctx, size: size, now: now)
        drawPondRipples(ctx: ctx)
        drawSoapBottleAndSuds(ctx: ctx, metrics: metrics)
        drawStickyTether(ctx: ctx, metrics: metrics)
        drawBubbles(ctx: ctx, metrics: metrics)
        drawPopAndSplitFX(ctx: ctx)
        drawWand(ctx: ctx, metrics: metrics)
    }

    private func drawBreezeWisps(ctx: GraphicsContext, size: CGSize) {
        guard !reduced else { return }
        let wispColor = scene == .twilight ? Color(hex: 0xE8EEFF, alpha: 0.24) : Color.white.opacity(0.26)
        for wisp in sim.breezeWisps {
            let cx = wisp.uv.x * size.width
            let cy = wisp.uv.y * size.height + CGFloat(sin(wisp.phase) * 8)
            var p = Path()
            p.move(to: CGPoint(x: cx - wisp.length * 0.5, y: cy))
            p.addQuadCurve(
                to: CGPoint(x: cx + wisp.length * 0.5, y: cy + CGFloat(sin(wisp.phase + 1.2) * 5)),
                control: CGPoint(x: cx, y: cy - CGFloat(cos(wisp.phase) * 9))
            )
            ctx.stroke(p, with: .color(wispColor), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
        }
        for gust in sim.airGusts {
            let t = min(1, gust.age / gust.lifetime)
            let alpha = 0.42 * (1 - t)
            var path = Path()
            path.move(to: gust.start)
            let mid = CGPoint(x: (gust.start.x + gust.end.x) * 0.5 - gust.direction.y * 12,
                              y: (gust.start.y + gust.end.y) * 0.5 + gust.direction.x * 12)
            path.addQuadCurve(to: gust.end, control: mid)
            ctx.stroke(path, with: .color(Color(hex: 0xE6F9FF).opacity(alpha)),
                       style: StrokeStyle(lineWidth: CGFloat(3.4 * (1 - t * 0.6)), lineCap: .round))
        }
    }

    private func drawSeatedCreations(ctx: GraphicsContext, size: CGSize, now: Date) {
        let baseSide = BubbleGardenLayout.radius(size) * 2.25
        let planted = store.board.creations(for: scene)
        let sorted = planted.map { item -> (BubbleGardenCreation, CGPoint) in
            let saved = BubbleGardenLayout.point(CGPoint(x: item.x, y: item.y), in: size)
            return (item, BubbleGardenLayout.seatedRevealCenter(saved, kind: item.kind, scene: scene, occupied: [], in: size))
        }.sorted { $0.1.y < $1.1.y }

        for (item, center) in sorted {
            // Final seated rect at normal size; a fresh reveal bursts big at
            // the pop point and glides into exactly this rect.
            let side = baseSide
            let anchorY = min(size.height - 6, center.y + baseSide * 0.12)
            let clampedX = min(size.width - side * 0.5, max(side * 0.5, center.x))
            let topY = max(4, anchorY - side)
            let seatedRect = CGRect(x: clampedX - side * 0.5, y: topY, width: side, height: side)

            if item.kind == .butterfly {
                // Soft sky drop shadow + gentle wing-breeze hover
                let bobY = reduced ? CGFloat(0) : CGFloat(sin(sim.simTime * 3.1 + Double(item.variant) * 1.4) * 4.5)
                let airRect = seatedRect.offsetBy(dx: 0, dy: bobY)
                let groundY = BubbleGardenLayout.groundHorizonY(at: clampedX, scene: scene, in: size) + side * 0.06
                let softShadow = Path(ellipseIn: CGRect(x: clampedX - side * 0.16, y: groundY, width: side * 0.32, height: side * 0.08))
                ctx.fill(softShadow, with: .color(Color(hex: 0x3F5C44).opacity(0.14)))
                let displayRect = freshDisplayRect(for: item, seatedRect: airRect, baseSide: baseSide, size: size, now: now)
                if !BubbleGardenRasterArt.drawReveal(item.kind.rawValue, variant: item.variant, in: displayRect, ctx: ctx) {
                    BubbleGardenArt.drawReveal(item.artID, in: displayRect, ctx: ctx)
                }
            } else {
                // Grounded contact shadow stays at the seat while the fresh
                // reveal glides in, so the landing spot reads clearly.
                let shadow = Path(ellipseIn: CGRect(
                    x: clampedX - side * 0.30,
                    y: seatedRect.maxY - side * 0.12,
                    width: side * 0.60,
                    height: side * 0.14
                ))
                ctx.fill(shadow, with: .color(Color(hex: 0x3A5440).opacity(0.27)))
                let displayRect = freshDisplayRect(for: item, seatedRect: seatedRect, baseSide: baseSide, size: size, now: now)
                if !BubbleGardenRasterArt.drawReveal(item.kind.rawValue, variant: item.variant, in: displayRect, ctx: ctx) {
                    BubbleGardenArt.drawReveal(item.artID, in: displayRect, ctx: ctx)
                }
                let tuftCol = scene == .twilight ? Color(hex: 0x527868) : Color(hex: 0x6AA36B)
                for blade in [-1, 1] {
                    var grass = Path()
                    let bx = clampedX + CGFloat(blade) * side * 0.12
                    let by = seatedRect.maxY - side * 0.06
                    grass.move(to: CGPoint(x: bx, y: by))
                    grass.addQuadCurve(
                        to: CGPoint(x: bx + CGFloat(blade) * side * 0.06, y: by - side * 0.08),
                        control: CGPoint(x: bx + CGFloat(blade) * side * 0.02, y: by - side * 0.05)
                    )
                    ctx.stroke(grass, with: .color(tuftCol.opacity(0.82)), style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                }
            }
        }
    }

    /// Burst-and-glide rect for a just-popped reveal; the seated rect itself
    /// once settled, and immediately under Reduce Motion.
    private func freshDisplayRect(
        for item: BubbleGardenCreation,
        seatedRect: CGRect,
        baseSide: CGFloat,
        size: CGSize,
        now: Date
    ) -> CGRect {
        guard let fresh = freshReveals[item.id], !reduced else { return seatedRect }
        let pose = BubbleGardenMotion.revealPose(
            elapsed: max(0, now.timeIntervalSince(fresh.born)),
            reduceMotion: false
        )
        guard pose.glide < 1 || pose.scale != 1 else { return seatedRect }
        let seatedCenter = CGPoint(x: seatedRect.midX, y: seatedRect.midY)
        let side = baseSide * pose.scale
        let cx = fresh.from.x + (seatedCenter.x - fresh.from.x) * pose.glide
        let cy = fresh.from.y + (seatedCenter.y - fresh.from.y) * pose.glide - pose.lift
        let clampedX = min(max(side * 0.5, cx), max(side * 0.5, size.width - side * 0.5))
        let clampedY = min(max(side * 0.5, cy), max(side * 0.5, size.height - side * 0.5))
        return CGRect(x: clampedX - side * 0.5, y: clampedY - side * 0.5, width: side, height: side)
    }

    private func drawPondRipples(ctx: GraphicsContext) {
        for ripple in sim.pondRipples {
            let t = min(1, ripple.age / ripple.lifetime)
            let baseR = ripple.baseRadius
            for ringIdx in 0..<3 {
                let delay = Double(ringIdx) * 0.14
                let rt = min(1, max(0, (ripple.age - delay) / 0.56))
                guard rt > 0 && rt < 1 else { continue }
                let rease = 1 - pow(1 - rt, 2.2)
                let rx = baseR * CGFloat(0.42 + 1.85 * rease)
                let ry = rx * 0.34
                let cy = ripple.center.y + baseR * 0.28
                let oval = CGRect(x: ripple.center.x - rx, y: cy - ry, width: rx * 2, height: ry * 2)
                let col = ringIdx == 0 ? Color(hex: 0xEEFCFF) : (ringIdx == 1 ? Color(hex: 0xB8F0FA) : Color(hex: 0x8CDCE8))
                ctx.stroke(
                    Path(ellipseIn: oval),
                    with: .color(col.opacity(0.92 * (1 - rt))),
                    lineWidth: CGFloat(3.6 - Double(ringIdx) * 0.7) * CGFloat(1 - rt * 0.65)
                )
            }
            if t < 0.72 {
                let st = t / 0.72
                for i in 0..<6 {
                    let side = (Double(i) / 5.0 - 0.5) * 2.0
                    let dx = side * Double(baseR) * (0.42 + 0.78 * st)
                    let dy = -sin(st * Double.pi) * Double(baseR) * (0.58 + (i.isMultiple(of: 2) ? 0.26 : 0.08))
                    let dr = max(0, CGFloat(5.4 * (1 - st * 0.75)))
                    let pt = CGPoint(x: ripple.center.x + CGFloat(dx), y: ripple.center.y + baseR * 0.22 + CGFloat(dy))
                    ctx.fill(
                        Path(ellipseIn: CGRect(x: pt.x - dr, y: pt.y - dr, width: dr * 2, height: dr * 2)),
                        with: .color(Color(hex: 0xE6FAFF).opacity(0.92 * (1 - st)))
                    )
                }
            }
        }
    }

    private func drawSoapBottleAndSuds(ctx: GraphicsContext, metrics: BubbleGardenMetrics) {
        let box = metrics.bottleFrame
        guard box.width > 0 else { return }

        // Grounded oval meadow shadow strictly seated under coaster
        let shadowBox = CGRect(x: box.minX + box.width * 0.06, y: box.maxY - box.height * 0.14,
                               width: box.width * 0.88, height: box.height * 0.18)
        ctx.fill(Path(ellipseIn: shadowBox), with: .color(Color(hex: 0x38503E).opacity(0.32)))

        // Golden dip-invitation halo when wand film is depleted
        if sim.wand.film < 0.16 && !reduced {
            let pulse = 0.5 + 0.5 * sin(sim.simTime * 5.2)
            let halo = CGRect(x: metrics.bottleMouth.x - box.width * 0.34,
                              y: metrics.bottleMouth.y - box.height * 0.20,
                              width: box.width * 0.68, height: box.height * 0.36)
            ctx.stroke(Path(ellipseIn: halo),
                       with: .color(Color(hex: 0xFFE388).opacity(0.45 + 0.38 * pulse)),
                       lineWidth: 3.4)
        }

        if !BubbleGardenRasterArt.drawSoapBottle(in: box, ctx: ctx) {
            ctx.fill(Path(roundedRect: box.insetBy(dx: 16, dy: 12), cornerRadius: 18), with: .color(Color(hex: 0x7EC8D2)))
        }

        // Animated tiny suds pearls around bottle mouth
        if !reduced {
            let sudsBounce = CGFloat(sim.wand.bottleSudsPulse * 5.0)
            for k in 0..<5 {
                let phase = sim.simTime * 2.4 + Double(k) * 1.3
                let sx = metrics.bottleMouth.x + CGFloat(cos(Double(k) * 1.25 - 1.2)) * box.width * 0.16
                let sy = metrics.bottleMouth.y - CGFloat(abs(sin(phase)) * 6.0) - sudsBounce
                let sr = CGFloat(3.2 + Double(k % 3) * 1.4)
                let bead = CGRect(x: sx - sr, y: sy - sr, width: sr * 2, height: sr * 2)
                ctx.fill(Path(ellipseIn: bead), with: .color(Color.white.opacity(0.75)))
                ctx.stroke(Path(ellipseIn: bead), with: .color(Color(hex: 0x9ADCE6).opacity(0.75)), lineWidth: 1.0)
            }
        }
    }

    private func drawStickyTether(ctx: GraphicsContext, metrics: BubbleGardenMetrics) {
        let strength = sim.wand.stickyTether
        guard strength > 0.02 else { return }
        let start = metrics.bottleMouth
        let end = sim.wand.position
        let mid = CGPoint(x: (start.x + end.x) * 0.5, y: (start.y + end.y) * 0.5 + CGFloat(14 * (1 - strength)))
        let dx = end.x - start.x
        let dy = end.y - start.y
        let len = max(1, hypot(dx, dy))
        let nx = -dy / len
        let ny = dx / len
        let neckW = metrics.wandHoopRadius * CGFloat(0.28 * strength)
        let mouthW = metrics.wandHoopRadius * CGFloat(0.56 * strength)

        var ribbon = Path()
        ribbon.move(to: CGPoint(x: start.x + nx * mouthW, y: start.y + ny * mouthW))
        ribbon.addQuadCurve(to: CGPoint(x: end.x + nx * neckW, y: end.y + ny * neckW), control: mid)
        ribbon.addLine(to: CGPoint(x: end.x - nx * neckW, y: end.y - ny * neckW))
        ribbon.addQuadCurve(to: CGPoint(x: start.x - nx * mouthW, y: start.y - ny * mouthW), control: mid)
        ribbon.closeSubpath()

        ctx.fill(ribbon, with: .color(Color(hex: 0xB8EEF7).opacity(0.60 * strength)))
        ctx.stroke(ribbon, with: .color(Color(hex: 0x5B9CAD).opacity(0.75 * strength)), lineWidth: 2.2)
        ctx.stroke(ribbon, with: .color(Color(hex: 0xFAD0E4).opacity(0.85 * strength)), lineWidth: 1.4)
    }

    private func drawBubbles(ctx: GraphicsContext, metrics: BubbleGardenMetrics) {
        for b in sim.bubbles {
            drawHiddenReveal(kind: b.kind, variant: b.variant, center: b.position, radius: b.radius, ctx: ctx)
            let pts = b.contour(reduceMotion: reduced)
            drawSoapShell(
                ctx: ctx,
                contour: pts,
                center: b.position,
                radius: b.radius,
                filmAngle: b.filmAngle,
                merged: b.mergeGeneration > 0,
                isHeld: false
            )
        }
        if let g = sim.growing {
            drawHiddenReveal(kind: g.kind, variant: g.variant, center: g.center, radius: g.radius, ctx: ctx)
            let pts = g.contour(reduceMotion: reduced)
            drawSoapShell(
                ctx: ctx,
                contour: pts,
                center: g.center,
                radius: g.radius,
                filmAngle: g.filmAngle,
                merged: false,
                isHeld: true
            )
        }
    }

    /// The reveal creature clearly visible inside its bubble at full
    /// strength, so a nonreader can aim at the bunny bubble. Drawn under
    /// the soap shell; it bursts free at the pop.
    private func drawHiddenReveal(
        kind: BubbleGardenKind,
        variant: Int,
        center: CGPoint,
        radius: CGFloat,
        ctx: GraphicsContext
    ) {
        let side = radius * 1.5
        let rect = CGRect(
            x: center.x - side * 0.5,
            y: center.y - side * 0.5 + radius * 0.06,
            width: side,
            height: side
        )
        var faint = ctx
        faint.opacity = 1.0
        if !BubbleGardenRasterArt.drawReveal(kind.rawValue, variant: variant, in: rect, ctx: faint) {
            BubbleGardenArt.drawReveal(kind.rawValue, in: rect, ctx: faint)
        }
    }

    private func drawSoapShell(
        ctx: GraphicsContext,
        contour: [CGPoint],
        center: CGPoint,
        radius: CGFloat,
        filmAngle: Double,
        merged: Bool,
        isHeld: Bool
    ) {
        let shellPath = smoothClosedPath(through: contour)
        let box = shellPath.boundingRect
        guard box.width > 2, box.height > 2 else { return }

        // 1. Translucent Fresnel soap body gradient
        let bodyGradient = Gradient(colors: [
            Color.white.opacity(0.10),
            Color(hex: 0xC6F4FA, alpha: 0.24),
            Color(hex: 0xFAD4E6, alpha: 0.36),
            Color(hex: 0x8CDCEB, alpha: 0.44),
        ])
        ctx.fill(
            shellPath,
            with: .radialGradient(
                bodyGradient,
                center: CGPoint(x: center.x - radius * 0.25, y: center.y - radius * 0.28),
                startRadius: radius * 0.08,
                endRadius: max(box.width, box.height) * 0.56
            )
        )

        // 2. Swirling thin-film iridescent conic rim
        let irid = Gradient(colors: [
            Color(hex: 0x6FD4E6, alpha: 0.94),
            Color(hex: 0xF9B8D2, alpha: 0.90),
            Color(hex: 0xFCE58F, alpha: 0.88),
            Color(hex: 0xA8C8F5, alpha: 0.92),
            Color(hex: 0x8CEAD0, alpha: 0.90),
            Color(hex: 0x6FD4E6, alpha: 0.94),
        ])
        let rimWidth = max(2.8, radius * (merged ? 0.105 : 0.086))
        ctx.stroke(
            shellPath,
            with: .conicGradient(irid, center: center, angle: Angle(radians: filmAngle)),
            style: StrokeStyle(lineWidth: rimWidth, lineCap: .round, lineJoin: .round)
        )
        ctx.stroke(
            shellPath,
            with: .color(Color(hex: 0x568FA0).opacity(isHeld ? 0.72 : 0.48)),
            style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round)
        )

        // 3. Secondary inner iridescence wave for coalesced mega-bubbles
        if merged {
            let innerBox = CGRect(x: center.x - radius * 0.74, y: center.y - radius * 0.74,
                                  width: radius * 1.48, height: radius * 1.48)
            ctx.stroke(
                Path(ellipseIn: innerBox),
                with: .conicGradient(irid, center: center, angle: Angle(radians: -filmAngle * 1.4)),
                lineWidth: 1.8
            )
        }

        // 4. Curved sky-window specular highlight arc + crisp sparkle dot + warm caustic bounce
        var arc = Path()
        arc.addArc(
            center: center,
            radius: radius * 0.72,
            startAngle: Angle(degrees: 204),
            endAngle: Angle(degrees: 252),
            clockwise: false
        )
        ctx.stroke(arc, with: .color(Color.white.opacity(0.92)),
                   style: StrokeStyle(lineWidth: max(2.5, radius * 0.14), lineCap: .round))

        let dotR = max(2.2, radius * 0.085)
        let dotC = CGPoint(x: center.x - radius * 0.56, y: center.y - radius * 0.16)
        ctx.fill(Path(ellipseIn: CGRect(x: dotC.x - dotR, y: dotC.y - dotR, width: dotR * 2, height: dotR * 2)),
                 with: .color(Color.white.opacity(0.90)))

        let causticW = radius * 0.30
        let causticH = radius * 0.15
        let causticRect = CGRect(x: center.x + radius * 0.24, y: center.y + radius * 0.32, width: causticW, height: causticH)
        let bounceColor = scene == .twilight ? Color(hex: 0xFFD998, alpha: 0.72) : Color(hex: 0xFFF3B8, alpha: 0.78)
        ctx.fill(Path(ellipseIn: causticRect), with: .color(bounceColor))
    }

    private func drawPopAndSplitFX(ctx: GraphicsContext) {
        // Retracting soap-film snap arcs
        for arc in sim.snapArcs {
            let t = min(1, arc.age / arc.lifetime)
            let ease = 1 - pow(1 - t, 2.2)
            let r = arc.radius * CGFloat(0.96 + 0.52 * ease)
            let shrink = 1.0 - t * 0.72
            let span = arc.sweepAngle * shrink
            let start = arc.startAngle + (arc.sweepAngle - span) * 0.5
            var p = Path()
            p.addArc(center: arc.center, radius: r, startAngle: Angle(radians: start),
                     endAngle: Angle(radians: start + span), clockwise: false)
            let col: Color
            switch arc.colorIndex {
            case 0: col = Color(hex: 0x7EDCE8)
            case 1: col = Color(hex: 0xF8BBD0)
            case 2: col = Color(hex: 0xFCE58F)
            default: col = Color(hex: 0xA8F0D8)
            }
            ctx.stroke(p, with: .color(col.opacity(0.92 * (1 - t))),
                       style: StrokeStyle(lineWidth: CGFloat(3.8 * (1 - t * 0.55)), lineCap: .round))
        }

        // Radial gravity-arcing soap mist droplets
        for d in sim.droplets {
            let t = min(1, d.age / d.lifetime)
            let r = max(0, d.radius * CGFloat(1 - t * 0.72))
            let col: Color
            switch d.colorIndex {
            case 0: col = Color(hex: 0x9CEAF4)
            case 1: col = Color(hex: 0xFAD2E4)
            case 2: col = Color(hex: 0xFFF3B2)
            default: col = Color.white
            }
            ctx.fill(Path(ellipseIn: CGRect(x: d.position.x - r, y: d.position.y - r, width: r * 2, height: r * 2)),
                     with: .color(col.opacity(0.94 * (1 - t))))
        }

        // Merge flash rings
        for flash in sim.mergeFlashes {
            let t = min(1, flash.age / flash.lifetime)
            let r = flash.radius * CGFloat(0.84 + 0.52 * (1 - pow(1 - t, 2)))
            let box = CGRect(x: flash.center.x - r, y: flash.center.y - r, width: r * 2, height: r * 2)
            ctx.stroke(Path(ellipseIn: box), with: .color(Color(hex: 0xFFF2AA).opacity(0.88 * (1 - t))),
                       lineWidth: CGFloat(4.2 * (1 - t)))
        }

        // Split filament bridge
        for fil in sim.splitFilaments {
            let t = min(1, fil.age / fil.lifetime)
            var p = Path()
            p.move(to: fil.a)
            let mid = CGPoint(x: (fil.a.x + fil.b.x) * 0.5, y: (fil.a.y + fil.b.y) * 0.5 + CGFloat(10 * t))
            p.addQuadCurve(to: fil.b, control: mid)
            ctx.stroke(p, with: .color(Color(hex: 0xC8F4FC).opacity(0.88 * (1 - t))),
                       style: StrokeStyle(lineWidth: CGFloat(3.4 * (1 - t)), lineCap: .round))
        }

    }

    private func drawWand(ctx: GraphicsContext, metrics: BubbleGardenMetrics) {
        let hoopR = metrics.wandHoopRadius
        var wCtx = ctx
        wCtx.translateBy(x: sim.wand.position.x, y: sim.wand.position.y)
        wCtx.rotate(by: Angle(radians: sim.wand.angle))

        // Live iridescent soap-film meniscus inside the hollow wand hoop
        if sim.wand.film > 0.04 {
            let filmRect = CGRect(x: -hoopR, y: -hoopR, width: hoopR * 2, height: hoopR * 2)
            let irid = Gradient(colors: [
                Color(hex: 0x7EDCE8, alpha: 0.52 * sim.wand.film),
                Color(hex: 0xFAD0E4, alpha: 0.48 * sim.wand.film),
                Color(hex: 0xFCE58F, alpha: 0.46 * sim.wand.film),
                Color(hex: 0x8CEAD0, alpha: 0.50 * sim.wand.film),
                Color(hex: 0x7EDCE8, alpha: 0.52 * sim.wand.film),
            ])
            wCtx.fill(
                Path(ellipseIn: filmRect),
                with: .conicGradient(irid, center: .zero, angle: Angle(radians: sim.wand.filmShimmerPhase))
            )
            var spec = Path()
            spec.addArc(center: .zero, radius: hoopR * 0.64,
                        startAngle: Angle(degrees: 205), endAngle: Angle(degrees: 260), clockwise: false)
            wCtx.stroke(spec, with: .color(Color.white.opacity(0.72 * sim.wand.film)),
                        style: StrokeStyle(lineWidth: max(1.8, hoopR * 0.14), lineCap: .round))
        }

        // Storybook bubble wand sprite aligned cleanly on its hollow hoop center
        let side = hoopR / BubbleGardenRasterArt.wandHoopInnerRadiusNormalized
        let cNorm = BubbleGardenRasterArt.wandHoopCenterNormalized
        let spriteRect = CGRect(x: -cNorm.x * side, y: -cNorm.y * side, width: side, height: side)
        if !BubbleGardenRasterArt.drawBubbleWand(in: spriteRect, ctx: wCtx) {
            BubbleGardenVignette.wand(wCtx, size: CGSize(width: hoopR * 2.5, height: hoopR * 2.5))
        }
    }

    private func smoothClosedPath(through points: [CGPoint]) -> Path {
        var path = Path()
        guard points.count >= 3 else { return path }
        let n = points.count
        let startMid = CGPoint(x: (points[n - 1].x + points[0].x) * 0.5,
                               y: (points[n - 1].y + points[0].y) * 0.5)
        path.move(to: startMid)
        for i in 0..<n {
            let p = points[i]
            let next = points[(i + 1) % n]
            let mid = CGPoint(x: (p.x + next.x) * 0.5, y: (p.y + next.y) * 0.5)
            path.addQuadCurve(to: mid, control: p)
        }
        path.closeSubpath()
        return path
    }
}
