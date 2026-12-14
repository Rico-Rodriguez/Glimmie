import SwiftUI

// MARK: - Pour and bake
//
// Press and hold the bowl: it tips over the pan and a thick ribbon of batter runs out, folding onto itself
// in the pan before it levels out. Let go and the stream thins and breaks. In the oven the batter rises
// into a dome, bubbles, browns and cracks a little on top, with the coils glowing and heat shimmering.

/// Press-and-hold pouring: how long batter has run, and how far the bowl is tipped.
final class PourFlow {
    /// Seconds of pouring that fill the pan.
    static let fullTime = 2.4
    /// The bowl tips this long before the batter starts to run.
    static let delay = 0.2

    var acc: Double = 0
    var pressAt: Date?
    var releasedAt: Date?
    var flows: [(start: Date, end: Date?)] = []
    private var tiltFrom: CGFloat = 0
    private var tiltTo: CGFloat = 0
    private var tiltAt = Date.distantPast

    func press(_ now: Date) {
        guard pressAt == nil else { return }
        tiltFrom = tilt(now)
        tiltTo = 1
        tiltAt = now
        pressAt = now
        releasedAt = nil
        flows.append((now.addingTimeInterval(PourFlow.delay), nil))
    }

    func release(_ now: Date) {
        guard let p = pressAt else { return }
        let fs = p.addingTimeInterval(PourFlow.delay)
        acc += max(0, now.timeIntervalSince(fs))
        if let last = flows.indices.last { flows[last].end = max(now, fs) }
        pressAt = nil
        releasedAt = now
        tiltFrom = tilt(now)
        tiltTo = 0
        tiltAt = now
    }

    func seconds(_ now: Date) -> Double {
        var s = acc
        if let p = pressAt { s += max(0, now.timeIntervalSince(p) - PourFlow.delay) }
        return s
    }

    func level(_ now: Date) -> CGFloat { CGFloat(min(1, seconds(now) / PourFlow.fullTime)) }

    func tilt(_ now: Date) -> CGFloat {
        let k = fxEase(now.timeIntervalSince(tiltAt) / 0.28)
        return tiltFrom + (tiltTo - tiltFrom) * k
    }

    func flowing(at t: Date) -> Bool {
        flows.contains { t >= $0.start && t <= ($0.end ?? .distantFuture) }
    }

    /// Where the falling batter lands, relative to the pan's middle: it wanders as the bowl wobbles.
    static func wander(_ t: Date) -> CGFloat {
        let s = t.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
        return CGFloat(sin(s * 2.3)) * 46 + CGFloat(sin(s * 5.9)) * 14
    }
}

enum BakeLayout {
    static func fillingCenter(_ index: Int) -> CGPoint {
        CGPoint(x: 718 + CGFloat(index % 2) * 150, y: 242 + CGFloat(index / 2) * 144)
    }

    static let rimY: CGFloat = 110
    static let lipDepth: CGFloat = 28
    static let overlap: CGFloat = 6
    static func batterCenter(_ spread: CGFloat) -> CGFloat {
        rimY + (lipDepth + overlap - 26) * spread
    }
}

struct BakeStepView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var treat: Treat
    @Binding var done: Bool

    @Binding var resume: BakeryKitchenProgress.Oven
    private typealias Phase = BakeryKitchenProgress.Oven.Phase
    private let checkpointClock = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()
    @State private var phase: Phase = .choose
    @State private var flow = PourFlow()
    @State private var pourToken = 0
    @GestureState private var pourTouchDown = false
    @State private var startedTouchPour = false
    @State private var everPressed = false
    @State private var bowlInAt = Date.distantPast
    @State private var bowlOutAt: Date?
    @State private var panPos = CGPoint(x: 800, y: 650)
    @State private var panScale: CGFloat = 1
    @State private var panHidden = false
    @State private var bakeAt: Date?
    @State private var doneAt: Date?
    @State private var bakeCompletionToken = 0
    @State private var burst = 0
    @State private var nudge = false
    @State private var ovenNudge = false
    @State private var frozenAt: Date?

    static let bakeTime = 3.0
    private let ovenC = CGPoint(x: 320, y: 500)
    private let windowC = CGPoint(x: 320, y: 540)
    private let panSpot = CGPoint(x: 800, y: 650)
    /// The bowl's pouring lip (design points); the bowl tips around it.
    private let lip = CGPoint(x: 790, y: 384)

    private var animating: Bool { phase == .pour || phase == .baking || phase == .done }

    var body: some View {
        TimelineView(.animation(minimumInterval: nil, paused: !animating)) { tl in
            scene(frozenAt ?? tl.date)
        }
        .onAppear { restoreOven(); demo() }
        .onChange(of: phase) { _ in checkpointOven() }
        .onReceive(checkpointClock) { _ in
            if phase == .pour || phase == .baking { checkpointOven() }
        }
    }

    private func restoreOven() {
        let saved = resume
        let now = Date()
        phase = saved.phase
        flow.acc = min(PourFlow.fullTime, max(0, saved.pouredSeconds))
        if phase != .choose { bowlInAt = now.addingTimeInterval(-2) }
        if phase == .pour, flow.level(now) >= 0.999 { poured() }
        if phase == .ready || phase == .baking || phase == .done {
            bowlOutAt = now.addingTimeInterval(-2)
            panPos = CGPoint(x: windowC.x, y: windowC.y + 10)
            panScale = 0.85
        }
        if phase == .baking {
            let elapsed = min(Self.bakeTime, max(0, saved.bakedSeconds))
            bakeAt = now.addingTimeInterval(-elapsed)
            scheduleBakeCompletion(delay: max(0.1, Self.bakeTime + 0.2 - elapsed))
        } else if phase == .done {
            panHidden = true
            doneAt = now
            done = true
        }
    }

    private func checkpointOven() {
        guard frozenAt == nil else { return }
        let now = Date()
        let poured = min(PourFlow.fullTime, floor(flow.seconds(now) * 8) / 8)
        let baked = bakeAt.map { min(Self.bakeTime, floor(now.timeIntervalSince($0) * 4) / 4) } ?? 0
        let updated = BakeryKitchenProgress.Oven(phase: phase, pouredSeconds: poured, bakedSeconds: baked)
        if resume != updated { resume = updated }
    }

    @ViewBuilder private func scene(_ now: Date) -> some View {
        let rise = riseAt(now)
        let brown = brownAt(now)
        ZStack {
            Sprite("oven", box: Box.oven)
                .frame(width: 480, height: 460)
                .position(ovenC)
            if !panHidden {
                PanView(treat: treat, fill: flow.level(now), rise: rise, bake: brown, time: now.timeIntervalSince(bowlInAt))
                    .frame(width: 300, height: 190)
                    .scaleEffect(panScale)
                    .position(panPos)
            }
            if phase == .baking {
                OvenHeat(t: now.timeIntervalSince(bakeAt ?? now))
                    .frame(width: 320, height: 200)
                    .blendMode(.screen)
                    .position(windowC)
                    .allowsHitTesting(false)
            }
            Sprite("oven_glass", box: Box.oven)
                .frame(width: 480, height: 460)
                .position(ovenC)
                .allowsHitTesting(false)
            if BakeryFlat.isAvailable {
                // Flat dial face stays put; the old needle rotates over it.
                Sprite("dial", box: Box.oven)
                    .frame(width: 480, height: 460)
                    .position(ovenC)
                    .allowsHitTesting(false)
                Canvas { ctx, size in
                    var g = ctx
                    BakeryArt.fit(&g, box: Box.oven, into: size)
                    BakeryArt.shared.drawOld("dial", in: g)
                }
                .frame(width: 480, height: 460)
                .rotationEffect(.degrees(dialAt(now)), anchor: UnitPoint(x: 240.0 / 480, y: 64.0 / 460))
                .position(ovenC)
                .allowsHitTesting(false)
            } else {
                Sprite("dial", box: Box.oven)
                    .frame(width: 480, height: 460)
                    .rotationEffect(.degrees(dialAt(now)), anchor: UnitPoint(x: 240.0 / 480, y: 64.0 / 460))
                    .position(ovenC)
                    .allowsHitTesting(false)
            }
            if phase == .ready {
                ZStack {
                    RoundedRectangle(cornerRadius: 34, style: .continuous)
                        .stroke(Color(hex: 0xFFD24A), lineWidth: 9)
                        .frame(width: 344, height: 224)
                        .scaleEffect(ovenNudge ? 1.07 : 0.96)
                        .opacity(1)
                        .position(windowC)
                    Circle().stroke(Color(hex: 0xFFE38A), lineWidth: 7)
                        .frame(width: 86, height: 86)
                        .scaleEffect(ovenNudge ? 1.25 : 0.9)
                        .opacity(1)
                        .position(x: ovenC.x, y: ovenC.y - 230 + 64)
                }
                .allowsHitTesting(false)
                .onAppear {
                    ovenNudge = false
                    guard !reduceMotion else { return }
                    withAnimation(.easeOut(duration: 0.95).repeatForever(autoreverses: false)) { ovenNudge = true }
                }
                .onDisappear { ovenNudge = false }
            }
            Color.clear
                .frame(width: 480, height: 460)
                .contentShape(Rectangle())
                .onTapGesture {
                    if phase == .ready { bake() }
                    else if phase == .baking { stokeOven() }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(phase == .ready ? "Start baking" : "Warm the oven")
                .accessibilityHidden(phase != .ready && phase != .baking)
                .accessibilityAddTraits(.isButton)
                .accessibilityAction {
                    if phase == .ready { bake() }
                    else if phase == .baking { stokeOven() }
                }
                .position(ovenC)

            switch phase {
            case .choose: chooser
            case .pour: pourScene(now)
            default: EmptyView()
            }

            if phase == .done {
                doneView(now)
            }
        }
    }

    // MARK: Choosing the pan / filling

    @ViewBuilder private var chooser: some View {
        if treat.kind == .cake {
            ForEach(1...3, id: \.self) { n in
                PickPlate(selected: false, size: 170, tap: { chooseTiers(n) }) {
                    TreatView(treat: { var t = Treat(kind: .cake); t.flavor = treat.flavor; t.tiers = n; return t }(), plate: false)
                        .padding(16)
                }
                .accessibilityLabel("Cake with \(n) layers")
                .position(x: n == 2 ? 900 : 720, y: CGFloat(170 + n * 160) - (n == 2 ? 80 : 0))
            }
        } else if treat.kind == .bungeoppang {
            ForEach(BungeoppangFilling.allCases, id: \.self) { f in
                let i = f.rawValue
                PickPlate(selected: treat.filling == i, size: 118, tap: { chooseFilling(f) }) {
                    Canvas { ctx, size in
                        var g = ctx
                        g.translateBy(x: size.width / 2, y: size.height / 2 + 4)
                        let s = min(size.width, size.height) / 88
                        g.scaleBy(x: s, y: s)
                        BungeoppangArt.drawFillingBowl(g, filling: f)
                    }
                    .padding(10)
                }
                .accessibilityLabel("\(String(describing: f)) filling")
                .position(BakeLayout.fillingCenter(i))
            }
        } else {
            ForEach(0..<BakeryPalette.liners.count, id: \.self) { i in
                PickPlate(selected: false, size: 96, tap: { chooseLiner(i) }) {
                    Sprite("liner", color: BakeryPalette.liners[i], box: CGRect(x: 160, y: 404, width: 280, height: 140))
                        .padding(10)
                }
                .accessibilityLabel(Text(BakeryPalette.linerNames[i] + " liner"))
                .position(gridSpotBake(i))
            }
        }
    }

    private func gridSpotBake(_ i: Int) -> CGPoint {
        CGPoint(x: 690 + CGFloat(i % 3) * 118, y: 230 + CGFloat(i / 3) * 118)
    }

    private func chooseTiers(_ n: Int) {
        Sound.shared.play(.pop)
        Sound.shared.tap()
        treat.tiers = n
        startPourPhase()
    }

    private func chooseFilling(_ f: BungeoppangFilling) {
        BakerySound.shared.play(.scoop, volume: 0.85)
        Sound.shared.tap()
        treat.filling = f.rawValue
        startPourPhase()
    }

    private func chooseLiner(_ i: Int) {
        Sound.shared.play(.pop)
        Sound.shared.tap()
        treat.liner = i
        startPourPhase()
    }

    private func startPourPhase() {
        bowlInAt = Date()
        Sound.shared.play(.whoosh, volume: 0.5)
        withAnimation(.spring(response: 0.4)) { phase = .pour }
    }

    // MARK: Pouring

    private var batterColor: RGB { TreatPainter.flavor(treat.flavor).color.mix(RGB(1, 1, 1), 0.1) }

    /// The batter surface in the pan (design points) at a fill level.
    private func panSurface(_ level: CGFloat) -> (c: CGPoint, rx: CGFloat, ry: CGFloat) {
        let spread = min(1, max(0.12, level / 0.45))
        if treat.kind == .cake {
            return (CGPoint(x: panPos.x, y: panPos.y - 95 + PanView.cakeSurfaceY(level)), 128 * spread, 26 * spread)
        }
        if treat.kind == .bungeoppang {
            return (CGPoint(x: panPos.x, y: panPos.y - 95 + PanView.bungeoppangSurfaceY(level)), 112 * spread, 28 * spread)
        }
        return (CGPoint(x: panPos.x, y: panPos.y - 95 + PanView.linerSurfaceY(level)), 118 * spread, 12 * spread)
    }

    private func pourScene(_ now: Date) -> some View {
        ZStack {
            Canvas { ctx, _ in drawPour(ctx, now) }
                .frame(width: 1024, height: 834)
                .position(x: 512, y: 417)
                .allowsHitTesting(false)
            if !everPressed {
                Circle().stroke(Color.white, lineWidth: 8)
                    .frame(width: 170, height: 170)
                    .scaleEffect(nudge ? 1.2 : 0.85)
                    .opacity(1)
                    .position(x: 660, y: 400)
                    .allowsHitTesting(false)
                    .onAppear { guard !reduceMotion else { return }; withAnimation(.easeOut(duration: 1.0).repeatForever(autoreverses: false)) { nudge = true } }
            }
            Color.clear
                .frame(width: 440, height: 560)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0)
                    .updating($pourTouchDown) { _, active, _ in active = true }
                    .onChanged { _ in
                        guard !startedTouchPour else { return }
                        startedTouchPour = true
                        startPour()
                    }
                    .onEnded { _ in finishTouchPour() })
                .onChange(of: pourTouchDown) { active in
                    if !active { finishTouchPour() }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Pour batter")
                .accessibilityHint("Fills the pan without holding.")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { startPour() }
                .position(x: 760, y: 470)
        }
    }

    private func drawPour(_ ctx: GraphicsContext, _ now: Date) {
        let art = BakeryArt.shared
        let tilt = flow.tilt(now)
        let level = flow.level(now)
        let inK = fxEase(now.timeIntervalSince(bowlInAt) / 0.5)
        var off = CGSize(width: (1 - inK) * 420, height: 0)
        var alpha = 1.0
        if let o = bowlOutAt {
            let k = fxEase(now.timeIntervalSince(o) / 0.45)
            off.width += k * 420
            off.height -= k * 140
            alpha = Double(1 - k)
        }
        let surf = panSurface(level)
        let col = batterColor

        // ribbons of batter folding onto the surface, slowly leveling out
        if level > 0 {
            var fc = ctx
            fc.clip(to: Path(ellipseIn: CGRect(x: surf.c.x - surf.rx, y: surf.c.y - surf.ry, width: surf.rx * 2, height: surf.ry * 2)))
            let spreadK = surf.rx / (treat.kind == .cake ? 128 : 118)
            let steps = 40
            var prev: CGPoint?
            for j in 0...steps {
                let tau = now.addingTimeInterval(-1.6 + 1.6 * Double(j) / Double(steps))
                guard flow.flowing(at: tau.addingTimeInterval(-0.25)) else { prev = nil; continue }
                let x = surf.c.x + PourFlow.wander(tau) * spreadK * (treat.kind == .cake ? 1 : 0.7)
                let y = surf.c.y + CGFloat(sin(tau.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1000) * 3.1)) * surf.ry * 0.35
                let p = CGPoint(x: x, y: y)
                if let q = prev {
                    let fade = Double(j) / Double(steps)
                    var seg = Path()
                    seg.move(to: q)
                    seg.addLine(to: p)
                    var s = fc
                    s.opacity = 0.55 * fade
                    s.stroke(seg.applying(CGAffineTransform(translationX: 0, y: 3)), with: .color(Shades.shade(col).color),
                             style: StrokeStyle(lineWidth: 17, lineCap: .round))
                    s.opacity = fade
                    s.stroke(seg, with: .color(col.color), style: StrokeStyle(lineWidth: 13, lineCap: .round))
                    s.opacity = 0.6 * fade
                    s.stroke(seg.applying(CGAffineTransform(translationX: -1, y: -3)), with: .color(Shades.light(col).color),
                             style: StrokeStyle(lineWidth: 3, lineCap: .round))
                }
                prev = p
            }
        }

        // the stream: thick and slow, it narrows as it falls and breaks off when the pour stops
        let mouth = CGPoint(x: lip.x + off.width + 4, y: lip.y + off.height + 4)
        if let fs = flow.flows.last?.start, now > fs {
            var stopped: Double?
            if let e = flow.flows.last?.end { stopped = now.timeIntervalSince(e) }
            let g: CGFloat = 900
            let v0: CGFloat = 20
            let d = max(1, surf.c.y - mouth.y)
            let tFall = (-v0 + sqrt(v0 * v0 + 2 * g * d)) / g
            let target = surf.c.x + PourFlow.wander(now) * (treat.kind == .cake ? 1 : 0.7)
            let vx = (target - mouth.x) / max(0.1, tFall)
            if (stopped ?? 0) < 1.2,
               let s = LiquidStream(mouth: mouth, floorY: surf.c.y, vx: vx, width: 26, v0: v0, age: now.timeIntervalSince(fs),
                                    stopped: stopped, phase: now.timeIntervalSince(bowlInAt) * 0.5, gravity: g, wobble: 0.8) {
                s.draw(in: ctx, color: col)
                if s.reachesFloor {
                    let lp = s.land
                    let heap = Path(ellipseIn: CGRect(x: lp.x - 20, y: lp.y - 9, width: 40, height: 15))
                    ctx.fill(heap, with: .color(col.color))
                    var o = ctx
                    o.opacity = 0.5
                    o.stroke(heap, with: .color(Shades.outline(col).color), lineWidth: 2)
                }
            }
        }

        // the bowl, tipping around its lip
        var b = ctx
        b.opacity = alpha
        b.translateBy(x: lip.x + off.width, y: lip.y + off.height)
        b.rotate(by: .degrees(Double(52 * tilt)))
        b.scaleBy(x: 0.75, y: 0.75)
        b.translateBy(x: -372, y: -112)
        BowlGeo.drawBowl(in: b) { inside in
            let left = max(0.15, 1 - 0.8 * level)
            var bt = inside
            bt.translateBy(x: 200 + 90 * tilt * (1 - left * 0.5), y: 120)
            bt.scaleBy(x: left, y: left)
            bt.translateBy(x: -200, y: -120)
            art.draw("batter", col, in: bt)
        }
        if tilt > 0.4 {
            var tongue = Path()
            tongue.move(to: CGPoint(x: 300, y: 112))
            tongue.addQuadCurve(to: CGPoint(x: 376, y: 116), control: CGPoint(x: 350, y: 96))
            tongue.addQuadCurve(to: CGPoint(x: 300, y: 128), control: CGPoint(x: 350, y: 132))
            tongue.closeSubpath()
            var tg = b
            tg.opacity = alpha * Double(min(1, (tilt - 0.4) / 0.4))
            tg.fill(tongue, with: .color(col.color))
        }
    }

    private func finishTouchPour() {
        guard startedTouchPour else { return }
        startedTouchPour = false
        endPour()
    }

    private func startPour() {
        guard phase == .pour, bowlOutAt == nil, flow.level(Date()) < 1 else { return }
        if flow.pressAt != nil {
            // Re-tapping while a quick tap-burst is finishing smoothly tops up into a full pour.
            pourToken += 1
            let token = pourToken
            let remaining = (1 - Double(flow.level(Date()))) * PourFlow.fullTime + PourFlow.delay
            DispatchQueue.main.asyncAfter(deadline: .now() + remaining) {
                guard token == pourToken, flow.pressAt != nil else { return }
                stopFlow()
            }
            return
        }
        let now = Date()
        flow.press(now)
        everPressed = true
        pourToken += 1
        let token = pourToken
        Sound.shared.tap()
        BakerySound.shared.play(.batter)
        loopSound(token)
        let remaining = (1 - Double(flow.level(now))) * PourFlow.fullTime + PourFlow.delay
        DispatchQueue.main.asyncAfter(deadline: .now() + remaining) {
            guard token == pourToken, flow.pressAt != nil else { return }
            stopFlow()
        }
    }

    private func endPour() {
        guard let p = flow.pressAt else { return }
        let token = pourToken
        let held = Date().timeIntervalSince(p)
        // Quick tap delivers a generous 1.45s pour (~52%) so two easy taps fill the pan cleanly.
        let minBurst = held < 0.35 ? 1.45 : 0.8
        let wait = p.addingTimeInterval(minBurst).timeIntervalSinceNow
        if wait > 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + wait) { if token == pourToken { stopFlow() } }
        } else {
            stopFlow()
        }
    }

    private func stopFlow() {
        guard flow.pressAt != nil else { return }
        let now = Date()
        flow.release(now)
        pourToken += 1
        BakerySound.shared.play(.plop, volume: 0.6)
        if flow.level(now) >= 0.999 { poured() }
    }

    private func loopSound(_ token: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
            guard token == pourToken, flow.pressAt != nil else { return }
            BakerySound.shared.play(.batter, volume: 0.8)
            loopSound(token)
        }
    }

    private func poured() {
        guard bowlOutAt == nil else { return }
        Sound.shared.play(.sparkle, volume: 0.6)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            bowlOutAt = Date()
            Sound.shared.play(.whoosh, volume: 0.6)
            withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) {
                panPos = CGPoint(x: windowC.x, y: windowC.y + 10)
                panScale = 0.85
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                phase = .ready
                bake()
            }
        }
    }

    // MARK: Baking

    private func riseAt(_ now: Date) -> CGFloat {
        guard let b = bakeAt else { return phase == .done ? 1 : 0 }
        let x = now.timeIntervalSince(b) / BakeStepView.bakeTime
        return fxEase((x - 0.06) / 0.78)
    }

    private func brownAt(_ now: Date) -> CGFloat {
        guard let b = bakeAt else { return phase == .done ? 1 : 0 }
        let x = now.timeIntervalSince(b) / BakeStepView.bakeTime
        return fxEase((x - 0.35) / 0.6)
    }

    private func dialAt(_ now: Date) -> Double {
        guard let b = bakeAt else { return 0 }
        return 360 * fxClamp(now.timeIntervalSince(b) / BakeStepView.bakeTime)
    }

    private func bake() {
        guard phase == .ready else { return }
        bakeAt = Date()
        phase = .baking
        Sound.shared.tap()
        Sound.shared.play(.boing, volume: 0.5)
        BakerySound.shared.play(.oven, volume: 0.8)
        let ticks = Int(BakeStepView.bakeTime / 0.3)
        for k in 0..<ticks {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(k) * 0.3) { BakerySound.shared.play(.tick, volume: 0.6) }
        }
        for t in [1.0, 2.0] {
            DispatchQueue.main.asyncAfter(deadline: .now() + t) {
                BakerySound.shared.play(.oven, volume: 0.6)
                BakerySound.shared.play(.sizzle, volume: 0.7)
                if treat.kind == .bungeoppang && t > 1.5 {
                    Sound.shared.play(.flip, volume: 0.65)
                }
            }
        }
        scheduleBakeCompletion(delay: BakeStepView.bakeTime + 0.2)
    }

    private func stokeOven() {
        guard phase == .baking, let b = bakeAt else { return }
        let shifted = b.addingTimeInterval(-0.55)
        bakeAt = shifted
        Sound.shared.play(.sparkle, volume: 0.5)
        Sound.shared.tap()
        let remaining = max(0.05, BakeStepView.bakeTime + 0.1 - Date().timeIntervalSince(shifted))
        scheduleBakeCompletion(delay: remaining)
    }

    private func scheduleBakeCompletion(delay: Double) {
        bakeCompletionToken += 1
        let token = bakeCompletionToken
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            guard token == bakeCompletionToken, phase == .baking else { return }
            Sound.shared.play(.ding)
            BakerySound.shared.play(.magic, volume: 0.8)
            Sound.shared.tap()
            withAnimation(.easeOut(duration: 0.3)) { panHidden = true }
            burst += 1
            doneAt = Date()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { phase = .done; done = true }
        }
    }

    private func doneView(_ now: Date) -> some View {
        let age = now.timeIntervalSince(doneAt ?? now)
        let top = TreatPainter.topY(treat) * 430 / 600 - 215
        return ZStack {
            TreatView(treat: treat)
                .frame(width: 430, height: 430)
            SteamWisps(t: age)
                .frame(width: 280, height: 240)
                .offset(y: top - 110)
                .allowsHitTesting(false)
            SparkleBurst(count: 16, radius: 240).id(burst)
        }
        .position(x: 790, y: 480 - (treat.kind == .bungeoppang ? BungeoppangArt.plateOffset * 430 / Box.stage.height : 0))
                    .transition(.identity)
    }

    /// Screenshot hooks (-bakeryDemo pourpan | bake).
    private func demo() {
        switch KitchenDemo.mode {
        case "pourpan":
            phase = .pour
            let now = Date()
            bowlInAt = now.addingTimeInterval(-2)
            everPressed = true
            flow.press(now)
            frozenAt = now.addingTimeInterval(1.35)
        case "bake":
            flow.acc = PourFlow.fullTime
            panPos = CGPoint(x: windowC.x, y: windowC.y + 10)
            panScale = 0.85
            let now = Date()
            bakeAt = now
            phase = .baking
            frozenAt = now.addingTimeInterval(BakeStepView.bakeTime * 0.78)
        default:
            break
        }
    }
}

/// The pan (cake), cast-iron fish waffle mold (bungeoppang), or paper liner (cupcake) with batter that pours, rises and bakes golden.
struct PanView: View {
    let treat: Treat
    let fill: CGFloat
    let rise: CGFloat
    var bake: CGFloat = 0
    var time: Double = 0

    /// The batter surface's y in the pan view (300 x 190) as it fills.
    static func cakeSurfaceY(_ level: CGFloat) -> CGFloat {
        BakeLayout.batterCenter(min(1, max(0.12, level / 0.45)))
    }
    static func linerSurfaceY(_ level: CGFloat) -> CGFloat { 80 - 4 * level }
    static func bungeoppangSurfaceY(_ level: CGFloat) -> CGFloat { 108 - 8 * level }

    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            BakeryArt.fit(&g, box: CGRect(x: 0, y: 0, width: 300, height: 190), into: size)
            PanView.paint(treat, fill: fill, rise: rise, bake: bake, time: time, in: g)
        }
    }

    static func paint(_ treat: Treat, fill: CGFloat, rise: CGFloat, bake: CGFloat, time: Double, in g: GraphicsContext) {
        let art = BakeryArt.shared
        let flavor = TreatPainter.flavor(treat.flavor).color
        let raw = flavor.mix(RGB(1, 1, 1), 0.1)
        let spread = min(1, max(0.12, fill / 0.45))
        let baseY: CGFloat = treat.kind == .cake ? 179 : (treat.kind == .bungeoppang ? 167 : 188)
        TreatPainter.contact(g, center: CGPoint(x: 150, y: baseY), width: 230, height: 14)
        if treat.kind == .cake {
            var p = g
            p.translateBy(x: 0, y: 40)
            art.draw("pan", in: p)
            let rim = BakeLayout.rimY
            if fill > 0 {
                let cy = cakeSurfaceY(fill)
                TreatPainter.contact(g, center: CGPoint(x: 150, y: cy + 12), width: 256 * spread, height: 28 * spread)
                let rx = 128 * spread, ry = 26 * spread
                let H = ry + rise * 62
                var shape = Path()
                let n = 28
                for k in 0...n {
                    let a = CGFloat.pi * (1 - CGFloat(k) / CGFloat(n))
                    let pt = CGPoint(x: 150 + rx * cos(a), y: cy + ry * sin(a))
                    if k == 0 { shape.move(to: pt) } else { shape.addLine(to: pt) }
                }
                for k in 1...n {
                    let a = -CGFloat.pi * CGFloat(k) / CGFloat(n)
                    shape.addLine(to: CGPoint(x: 150 + rx * cos(a), y: cy + H * sin(a)))
                }
                shape.closeSubpath()
                let top = raw.mix(flavor.mix(RGB(hex: "#C9803F"), 0.32), Double(bake))
                let edge = Shades.shade(raw).mix(flavor.mix(RGB(hex: "#9C5A2A"), 0.45), Double(bake))
                g.fill(shape, with: .color(edge.color))
                var surface = g
                surface.clip(to: shape)
                surface.fill(shape.applying(CGAffineTransform(translationX: -rx * 0.09, y: -ry * 0.38)),
                             with: .color(top.color))
                drawBubbles(center: CGPoint(x: 150, y: cy - H * 0.45), rx: rx * 0.7, ry: H * 0.3, rise: rise, bake: bake,
                            time: time, color: top, in: g)
                drawCracks(center: CGPoint(x: 150, y: cy - H * 0.82), w: rx, bake: bake, color: top, in: g)
            }
                // The same foreground lip masks the food at every oven scale.
                let lip = CGAffineTransform(a: 140, b: 0, c: 0, d: BakeLayout.lipDepth, tx: 150, ty: rim)
                var arc = Path()
                arc.addArc(center: .zero, radius: 1, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
                let edgePath = arc.applying(lip)
                var mask = edgePath
                mask.addLine(to: CGPoint(x: 10, y: 190))
                mask.addLine(to: CGPoint(x: 290, y: 190))
                mask.closeSubpath()
                var front = g
                front.clip(to: mask)
                front.translateBy(x: 0, y: 40)
                art.draw("pan", in: front)
                g.stroke(edgePath, with: .color(Shades.outline(RGB(hex: "#C9C6D9")).color), lineWidth: 6)
        } else if treat.kind == .bungeoppang {
            paintBungeoppangIron(treat, fill: fill, rise: rise, bake: bake, time: time, raw: raw, flavor: flavor, in: g)
        } else {
            var s = g
            s.translateBy(x: -150, y: -340)
            let top: CGFloat = 418
            if fill > 0 {
                let cy = linerSurfaceY(fill) + 340
                let r = CGRect(x: 300 - 118 * spread, y: cy - 12 * spread, width: 236 * spread, height: 24 * spread)
                s.fill(Path(ellipseIn: r), with: .color(raw.color))
                var o = s
                o.opacity = 0.6
                o.stroke(Path(ellipseIn: r), with: .color(Shades.outline(raw).color), lineWidth: 2.5)
                o.opacity = 0.5 * Double(1 - rise)
                o.fill(Path(ellipseIn: CGRect(x: r.minX + r.width * 0.18, y: r.minY + 3, width: r.width * 0.3, height: 5)),
                       with: .color(Shades.light(raw).color))
            }
            if rise > 0 {
                var d = s
                d.translateBy(x: 0, y: top)
                d.scaleBy(x: 1, y: max(0.05, rise))
                d.translateBy(x: 0, y: -top)
                let col = raw.mix(TreatPainter.baked(flavor, 1), Double(bake))
                TreatPainter.cupcakeBread(col, in: d)
                drawBubbles(center: CGPoint(x: 300, y: top - 50 * rise), rx: 70, ry: 18 * rise, rise: rise, bake: bake,
                            time: time, color: col, in: s)
                drawCracks(center: CGPoint(x: 300, y: top - 82 * rise), w: 70, bake: bake, color: col, in: s)
            }
            art.draw("liner", TreatPainter.liner(treat.liner), in: s)
        }
    }

    private static func paintBungeoppangIron(_ treat: Treat, fill: CGFloat, rise: CGFloat, bake: CGFloat, time: Double,
                                             raw: RGB, flavor: RGB, in g: GraphicsContext) {
        let goldenMold = BungeoppangArt.hasGoldenMold
        // Gentle mid-bake flip animation + warm golden waffle glow
        let flipPhase = max(0, min(1, (bake - 0.15) / 0.45))
        let flipScaleY: CGFloat = bake > 0.15 && bake < 0.6 ? max(0.28, abs(cos(flipPhase * .pi))) : 1
        let glowAlpha = Double(sin(min(1, bake) * .pi) * 0.6 + bake * 0.25)

        var ctx = g
        ctx.translateBy(x: 150, y: 112)
        ctx.scaleBy(x: 1, y: flipScaleY)
        ctx.translateBy(x: -150, y: -112)

        if goldenMold {
            let aura = 0.35 + 0.18 * sin(time * 3.2) + glowAlpha * 0.4
            ctx.fill(Path(ellipseIn: CGRect(x: 10, y: 28, width: 280, height: 158)),
                     with: .radialGradient(
                        Gradient(colors: [Color(hex: 0xFFF4AA).opacity(min(0.85, aura)), Color(hex: 0xFFCF4A).opacity(0)]),
                        center: CGPoint(x: 150, y: 108), startRadius: 12, endRadius: 145
                     ))
        } else if glowAlpha > 0.05 {
            ctx.fill(Path(ellipseIn: CGRect(x: 18, y: 34, width: 264, height: 146)),
                     with: .radialGradient(
                        Gradient(colors: [Color(hex: 0xFFD96A).opacity(glowAlpha), Color(hex: 0xFF9E3D).opacity(0)]),
                        center: CGPoint(x: 150, y: 108), startRadius: 10, endRadius: 135
                     ))
        }

        // Cast-iron (or shimmering golden treasure) Korean bungeoppang waffle pan with handle
        let handle = Path(roundedRect: CGRect(x: 248, y: 102, width: 44, height: 18), cornerRadius: 9)
        let iron = Path(roundedRect: CGRect(x: 22, y: 52, width: 236, height: 116), cornerRadius: 34)
        if goldenMold {
            ctx.fill(handle, with: .linearGradient(
                Gradient(colors: [StorybookArt.color(0xFFE784), StorybookArt.color(0xE6A122)]),
                startPoint: CGPoint(x: 248, y: 102), endPoint: CGPoint(x: 248, y: 120)
            ))
            ctx.stroke(handle, with: .color(StorybookArt.color(0x9E6710)), lineWidth: 3)
            StorybookArt.highlight(ctx, in: CGRect(x: 256, y: 105, width: 24, height: 4.5), opacity: 0.65)

            ctx.fill(iron, with: .linearGradient(
                Gradient(colors: [StorybookArt.color(0xFFF3A6), StorybookArt.color(0xFFCF4A), StorybookArt.color(0xDDA024)]),
                startPoint: CGPoint(x: 22, y: 52), endPoint: CGPoint(x: 258, y: 168)
            ))
            // Animated diagonal golden shimmer sheen sweeping across the mold
            var clippedIron = ctx
            clippedIron.clip(to: iron)
            let sweep = CGFloat((time * 0.45).truncatingRemainder(dividingBy: 1.6)) * 340 - 90
            var gleam = Path()
            gleam.move(to: CGPoint(x: sweep, y: 40))
            gleam.addLine(to: CGPoint(x: sweep + 34, y: 40))
            gleam.addLine(to: CGPoint(x: sweep - 26, y: 180))
            gleam.addLine(to: CGPoint(x: sweep - 60, y: 180))
            gleam.closeSubpath()
            clippedIron.fill(gleam, with: .color(.white.opacity(0.32)))

            let innerRim = Path(roundedRect: CGRect(x: 29, y: 59, width: 222, height: 102), cornerRadius: 28)
            ctx.stroke(innerRim, with: .color(StorybookArt.color(0xFFF8D0, alpha: 0.75)), lineWidth: 2.2)
            ctx.stroke(iron, with: .color(StorybookArt.color(0x9A630E)), lineWidth: 4.5)
        } else {
            ctx.fill(handle, with: .color(StorybookArt.color(0x524C5C)))
            ctx.stroke(handle, with: .color(StorybookArt.color(0x363140)), lineWidth: 3)

            ctx.fill(iron, with: .linearGradient(
                Gradient(colors: [StorybookArt.color(0x635C6E), StorybookArt.color(0x474152)]),
                startPoint: CGPoint(x: 22, y: 52), endPoint: CGPoint(x: 22, y: 168)
            ))
            ctx.stroke(iron, with: .color(StorybookArt.color(0x342F3D)), lineWidth: 4.5)
        }

        // Recessed fish cavity transformed from BungeoppangArt.bodyPath() into the waffle mold
        let fishTransform = CGAffineTransform(translationX: -300, y: -396)
            .concatenating(CGAffineTransform(scaleX: 0.56, y: 0.44))
            .concatenating(CGAffineTransform(translationX: 140, y: 110))
        let cavity = BungeoppangArt.bodyPath().applying(fishTransform)
        ctx.fill(cavity, with: .color(goldenMold ? StorybookArt.color(0x9C6314) : StorybookArt.color(0x35303E)))
        ctx.stroke(cavity, with: .color(goldenMold ? StorybookArt.color(0xFFF3B8) : StorybookArt.color(0x787085)), lineWidth: 2.5)

        // Batter + sweet filling baking crisp golden inside the fish cavity
        if fill > 0 {
            let spread = min(1, max(0.18, fill / 0.5))
            let bakedGold = RGB(hex: "#F2A94B").mix(flavor, 0.24)
            let col = raw.mix(bakedGold, Double(bake))
            var fillCtx = ctx
            fillCtx.clip(to: cavity)
            let bx = 140 - 114 * spread
            let by = 110 - 44 * spread - rise * 6
            let bw = 228 * spread
            let bh = 88 * spread + rise * 10
            fillCtx.fill(Path(ellipseIn: CGRect(x: bx, y: by, width: bw, height: bh)), with: .color(col.color))

            // Sweet filling dollop nestled in the belly before golden crust seals over
            let filling = treat.bungeoppangFilling
            let peekAlpha = max(0.28, 1 - Double(bake) * 0.72)
            fillCtx.fill(
                Path(ellipseIn: CGRect(x: 108, y: 94, width: 64 * spread, height: 32 * spread)),
                with: .color(StorybookArt.color(filling.fillHex, alpha: peekAlpha))
            )

            // Crisp waffle imprint ridges appearing as it bakes
            if bake > 0.25 {
                var grid = Path()
                for k in -4...5 {
                    let gx = 100 + CGFloat(k) * 16
                    grid.move(to: CGPoint(x: gx - 35, y: 74)); grid.addLine(to: CGPoint(x: gx + 35, y: 148))
                    grid.move(to: CGPoint(x: gx + 35, y: 74)); grid.addLine(to: CGPoint(x: gx - 35, y: 148))
                }
                fillCtx.stroke(grid, with: .color(RGB(hex: "#B5621E").color.opacity(Double(bake) * 0.5)), lineWidth: 2.4)
            }
            drawBubbles(center: CGPoint(x: 140, y: 106), rx: 72 * spread, ry: 22 * spread, rise: rise, bake: bake,
                        time: time, color: col, in: fillCtx)
        }

        if goldenMold {
            let glints: [(CGFloat, CGFloat, CGFloat, Double)] = [
                (38, 62, 8.5, 0.0), (242, 66, 7.5, 1.4), (44, 154, 7.0, 2.6), (236, 152, 8.0, 3.8), (144, 48, 6.5, 5.0),
            ]
            for (sx, sy, rad, phase) in glints {
                let tw = 0.55 + 0.45 * sin(time * 4.2 + phase)
                let col = phase.truncatingRemainder(dividingBy: 2) < 1 ? Color.white : Color(hex: 0xFFF3A8)
                StorybookArt.sparkle(ctx, at: CGPoint(x: sx, y: sy), radius: rad * CGFloat(0.75 + 0.35 * tw), color: col, opacity: tw)
            }
        }
    }

    /// Little bubbles rising and popping in the batter as it starts to bake.
    static func drawBubbles(center: CGPoint, rx: CGFloat, ry: CGFloat, rise: CGFloat, bake: CGFloat, time: Double,
                            color: RGB, in g: GraphicsContext) {
        guard rise > 0.03, bake < 0.8 else { return }
        let strength = Double(min(1, rise / 0.15)) * Double(1 - bake / 0.8)
        for k in 0..<8 {
            let ph = (time * 0.9 + Double(k) * 0.29).truncatingRemainder(dividingBy: 1)
            let x = center.x + (fxRand(k, 61) - 0.5) * 2 * rx
            let y = center.y + (fxRand(k, 62) - 0.5) * 2 * ry
            let r = 1.5 + 4 * CGFloat(ph)
            let c = Path(ellipseIn: CGRect(x: x - r, y: y - r * 0.7, width: 2 * r, height: 1.4 * r))
            var b = g
            b.opacity = (1 - ph) * 0.8 * strength
            b.fill(c, with: .color(Shades.light(color).color))
            b.stroke(c, with: .color(Shades.shade(color).color), lineWidth: 1.2)
        }
    }

    /// The crust splits a little on top at the end of baking.
    static func drawCracks(center: CGPoint, w: CGFloat, bake: CGFloat, color: RGB, in g: GraphicsContext) {
        guard bake > 0.55 else { return }
        var c = g
        c.opacity = Double(min(1, (bake - 0.55) / 0.35)) * 0.7
        let spots: [(CGFloat, CGFloat, CGFloat)] = [(-0.35, 4, 1), (0.05, -2, -1), (0.4, 5, 1)]
        for (dx, dy, dir) in spots {
            let x = center.x + dx * w
            let y = center.y + dy
            var p = Path()
            p.move(to: CGPoint(x: x - 14, y: y))
            p.addLine(to: CGPoint(x: x - 5, y: y - 3 * dir))
            p.addLine(to: CGPoint(x: x + 3, y: y + 2 * dir))
            p.addLine(to: CGPoint(x: x + 14, y: y - 2 * dir))
            c.stroke(p, with: .color(Shades.deep(color).color), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
        }
    }
}

/// Inside the oven while it bakes: warm light, glowing coils, heat shimmer. Drawn with a screen blend.
struct OvenHeat: View {
    let t: Double

    var body: some View {
        let time = t
        return Canvas { ctx, size in OvenHeat.paint(ctx, size: size, t: time) }
    }

    static func paint(_ ctx: GraphicsContext, size: CGSize, t: Double) {
        do {
            let rect = CGRect(origin: .zero, size: size)
            var g = ctx
            g.clip(to: RoundedRectangle(cornerRadius: 22, style: .continuous).path(in: rect))
            let warm = Double(fxEase(t / 0.9))
            let f1: Double = sin(t * 9)
            let f2: Double = sin(t * 3.7)
            let flicker: Double = 0.85 + 0.15 * f1 * f2
            var w = g
            w.opacity = warm * 0.45 * flicker
            w.fill(Path(rect), with: .linearGradient(Gradient(colors: [Color(hex: 0xFF8A3D), Color(hex: 0x7A2E1E), Color(hex: 0xFF9A4A)]),
                                                    startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
            for y in [CGFloat(12), size.height - 12] {
                var coil = Path()
                let n = 36
                for k in 0...n {
                    let x = 16 + (size.width - 32) * CGFloat(k) / CGFloat(n)
                    let yy = y + CGFloat(k % 2 == 0 ? -4 : 4)
                    if k == 0 { coil.move(to: CGPoint(x: x, y: yy)) } else { coil.addLine(to: CGPoint(x: x, y: yy)) }
                }
                var glow = g
                glow.addFilter(.blur(radius: 7))
                glow.opacity = warm * 0.8 * flicker
                glow.stroke(coil, with: .color(Color(hex: 0xFF6A2A)), style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round))
                var core = g
                core.opacity = 0.3 + 0.7 * warm
                core.stroke(coil, with: .color(Color(hex: 0xFFC46A)), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            }
            for k in 0..<5 {
                var p = Path()
                let x0 = size.width * (0.14 + 0.18 * CGFloat(k))
                let n = 24
                for j in 0...n {
                    let u = CGFloat(j) / CGFloat(n)
                    let y = size.height * (1 - u)
                    let wave: Double = sin(Double(y) * 0.06 - t * 5 + Double(k) * 1.3)
                    let amp: CGFloat = 3 + 6 * u
                    let x: CGFloat = x0 + CGFloat(wave) * amp
                    if j == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
                }
                var s = g
                s.opacity = 0.14 * warm
                s.stroke(p, with: .color(.white), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            }
        }
    }
}

/// Soft wisps of steam curling up off a fresh bake.
struct SteamWisps: View {
    let t: Double

    var body: some View {
        let time = t
        return Canvas { ctx, size in SteamWisps.paint(ctx, size: size, t: time) }
    }

    static func paint(_ ctx: GraphicsContext, size: CGSize, t: Double) {
        do {
            var g = ctx
            g.addFilter(.blur(radius: 4))
            let fadeIn = Double(fxEase(t / 0.5))
            let overall: Double = fadeIn * max(0.35, 1 - t / 10)
            for k in 0..<4 {
                let period = 2.4
                let ph = (t + Double(k) * 0.6).truncatingRemainder(dividingBy: period) / period
                let x0 = size.width * (0.2 + 0.2 * CGFloat(k))
                var p = Path()
                let n = 18
                for j in 0...n {
                    let u = CGFloat(j) / CGFloat(n)
                    let y: CGFloat = size.height * (1 - u) - CGFloat(ph) * 60
                    let wave: Double = sin(Double(u) * 5 + t * 2.2 + Double(k) * 1.7)
                    let amp: CGFloat = 4 + 16 * u
                    let x: CGFloat = x0 + CGFloat(wave) * amp
                    if j == 0 { p.move(to: CGPoint(x: x, y: y)) } else { p.addLine(to: CGPoint(x: x, y: y)) }
                }
                var w = g
                let lift: Double = sin(ph * Double.pi)
                w.opacity = 0.85 * lift * overall
                w.stroke(p, with: .linearGradient(Gradient(colors: [.white.opacity(0), .white, .white.opacity(0)]),
                                                 startPoint: CGPoint(x: x0, y: size.height), endPoint: CGPoint(x: x0, y: 0)),
                         style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
            }
        }
    }
}
