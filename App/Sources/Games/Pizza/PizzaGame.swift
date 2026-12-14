import AVFoundation
import SwiftUI

// MARK: - Pizza (3-stage tactile kitchen)

enum PizzaGame {
    static let entry = GameEntry(
        id: PizzaSim.gameID,
        title: "Pizza",
        tint: Color(hex: 0xE2857E),
        icon: { AnyView(PizzaTileIcon()) },
        play: { exit in AnyView(PizzaView(exit: exit)) },
        stickers: PizzaFind.stickers
    )
}

private struct PizzaTileIcon: View {
    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            let k = min(size.width, size.height) / 300
            g.translateBy(x: (size.width - 300 * k) / 2, y: (size.height - 300 * k) / 2)
            g.scaleBy(x: k, y: k)
            g.translateBy(x: 138, y: 162)

            let R: CGFloat = 110
            let crustOutline = PizzaPainter.flat ? Color(hex: 0xD6833A) : StorybookArt.outline(for: 0xDF9644)
            let whole = Path(ellipseIn: CGRect(x: -R, y: -R, width: R * 2, height: R * 2))

            var rest = Path()
            rest.move(to: .zero)
            rest.addArc(center: .zero, radius: R + 8, startAngle: .degrees(-18), endAngle: .degrees(288), clockwise: false)
            rest.closeSubpath()

            var wedge = Path()
            wedge.move(to: .zero)
            wedge.addArc(center: .zero, radius: R + 8, startAngle: .degrees(288), endAngle: .degrees(342), clockwise: false)
            wedge.closeSubpath()

            func drawPie(_ target: GraphicsContext) {
                if PizzaPainter.flat {
                    PizzaFlat.shared.miniature(target, radius: R, toppings: [])
                } else {
                    target.fill(
                        whole,
                        with: .radialGradient(
                            Gradient(colors: [StorybookArt.color(0xF6C77E), StorybookArt.color(0xE89F4E), StorybookArt.color(0xD27F34)]),
                            center: CGPoint(x: -28, y: -34),
                            startRadius: 10,
                            endRadius: R * 1.15
                        )
                    )
                    target.stroke(whole, with: .color(crustOutline), lineWidth: 7)

                    let ridge = Path(ellipseIn: CGRect(x: -R + 9, y: -R + 9, width: (R - 9) * 2, height: (R - 9) * 2))
                    target.stroke(ridge, with: .color(StorybookArt.color(0xFFF0C4).opacity(0.45)), lineWidth: 4.5)
                    let blisters: [(CGFloat, CGFloat, CGFloat)] = [(-86, -42, 6), (-52, 82, 5.5), (56, 78, 6), (86, -24, 5), (-18, -96, 5)]
                    for (bx, by, br) in blisters {
                        target.fill(Path(ellipseIn: CGRect(x: bx - br, y: by - br * 0.7, width: br * 2, height: br * 1.4)),
                                    with: .color(StorybookArt.color(0x8C431C, alpha: 0.42)))
                    }

                    let sauceR = R - 17
                    let saucePath = Path(ellipseIn: CGRect(x: -sauceR, y: -sauceR, width: sauceR * 2, height: sauceR * 2))
                    target.fill(
                        saucePath,
                        with: .radialGradient(
                            Gradient(colors: [StorybookArt.color(0xE84B35), StorybookArt.color(0xC72C1A)]),
                            center: CGPoint(x: -18, y: -20),
                            startRadius: 6,
                            endRadius: sauceR * 1.15
                        )
                    )

                    var cheesePts: [CGPoint] = []
                    for i in 0..<20 {
                        let a = Double(i) / 20 * 2 * .pi
                        let rr = (R - 25) * (0.94 + 0.06 * CGFloat(sin(Double(i) * 2.3)))
                        cheesePts.append(CGPoint(x: CGFloat(cos(a)) * rr, y: CGFloat(sin(a)) * rr))
                    }
                    let cheesePath = PizzaPainter.smoothClosed(cheesePts)
                    target.fill(
                        cheesePath,
                        with: .radialGradient(
                            Gradient(colors: [StorybookArt.color(0xFFF3A8), StorybookArt.color(0xFFE06E), StorybookArt.color(0xF2BA43)]),
                            center: CGPoint(x: -24, y: -26),
                            startRadius: 6,
                            endRadius: R
                        )
                    )
                    target.stroke(cheesePath, with: .color(StorybookArt.outline(for: 0xF2BA43).opacity(0.65)), lineWidth: 2.5)
                    StorybookArt.highlight(target, in: CGRect(x: -54, y: -62, width: 42, height: 18), opacity: 0.45)
                }

                let peps: [(CGFloat, CGFloat)] = [(-44, -30), (34, 42), (-36, 48), (12, -56), (52, -26), (-4, 8)]
                for (i, (px, py)) in peps.enumerated() {
                    var tg = target
                    tg.translateBy(x: px, y: py)
                    tg.scaleBy(x: 0.96, y: 0.96)
                    PizzaPainter.topping(tg, .pepperoni, seed: i + 1, bake: 0.78)
                }

                let basils: [(CGFloat, CGFloat, Double)] = [(-16, -24, -22), (24, 6, 38), (-14, 58, 18)]
                for (i, (bx, by, rot)) in basils.enumerated() {
                    var bg = target
                    bg.translateBy(x: bx, y: by)
                    bg.rotate(by: .degrees(rot))
                    bg.scaleBy(x: 0.78, y: 0.78)
                    PizzaPainter.topping(bg, .basil, seed: i + 3, bake: 0.25)
                }
            }

            var shadowBase = g
            shadowBase.clip(to: rest)
            shadowBase.fill(whole.offsetBy(dx: 5, dy: 10), with: .color(Theme.ink.opacity(0.22)))

            var mainPie = g
            mainPie.clip(to: rest)
            drawPie(mainPie)

            let liftOff = CGPoint(x: 28, y: -24)
            for (angDeg, d, w) in [(289.0, 46.0, 6.0), (291.0, 74.0, 4.8), (340.0, 48.0, 5.5), (338.0, 76.0, 4.2)] {
                let rad = angDeg * .pi / 180
                let p0 = CGPoint(x: CGFloat(cos(rad) * d), y: CGFloat(sin(rad) * d))
                let p1 = CGPoint(x: p0.x + liftOff.x, y: p0.y + liftOff.y)
                var str = Path()
                str.move(to: p0)
                str.addQuadCurve(to: p1, control: CGPoint(x: (p0.x + p1.x) / 2, y: (p0.y + p1.y) / 2 + 8))
                g.stroke(str, with: .color(PizzaPainter.flat ? Color(hex: 0xD9AE3B) : StorybookArt.outline(for: 0xF2BA43)), style: StrokeStyle(lineWidth: CGFloat(w) + 2.5, lineCap: .round))
                g.stroke(str, with: .color(PizzaPainter.flat ? PizzaFlat.gold : StorybookArt.color(0xFFE680)), style: StrokeStyle(lineWidth: CGFloat(w), lineCap: .round))
            }

            var sShadow = g
            sShadow.translateBy(x: liftOff.x + 6, y: liftOff.y + 13)
            sShadow.clip(to: wedge)
            sShadow.fill(whole, with: .color(Theme.ink.opacity(0.22)))

            var lifted = g
            lifted.translateBy(x: liftOff.x, y: liftOff.y)
            lifted.clip(to: wedge)
            drawPie(lifted)

            var cutOutline = g
            cutOutline.translateBy(x: liftOff.x, y: liftOff.y)
            var sliceEdge = Path()
            sliceEdge.move(to: .zero)
            sliceEdge.addArc(center: .zero, radius: R, startAngle: .degrees(288), endAngle: .degrees(342), clockwise: false)
            sliceEdge.closeSubpath()
            cutOutline.stroke(sliceEdge, with: .color(crustOutline), style: StrokeStyle(lineWidth: 5, lineJoin: .round))

            StorybookArt.sparkle(g, at: CGPoint(x: -98, y: -96), radius: 13, color: Theme.lemon)
            StorybookArt.sparkle(g, at: CGPoint(x: 112, y: -96), radius: 11, color: .white)
            StorybookArt.sparkle(g, at: CGPoint(x: 114, y: 66), radius: 9, color: Theme.lemon)
        }
    }
}

// MARK: - Sounds (20 bundled .caf/.wav cues)

enum PizzaSFX: String, CaseIterable {
    case knead, slap, toss, stretch, glop, spread, sprinkle, plop, oven, fire, sizzle, bubble, ding, crunch, roll
    case stretchy, snap, nom, yay, whoosh
}

final class PizzaSound {
    static let shared = PizzaSound()
    static let looping: Set<PizzaSFX> = [.spread, .sprinkle, .fire, .sizzle, .roll]
    private static let maxPoolSize = 3

    private var players: [PizzaSFX: [AVAudioPlayer]] = [:]
    private var loops: [PizzaSFX: AVAudioPlayer] = [:]
    private var missing: Set<PizzaSFX> = []
    private var last: [PizzaSFX: Date] = [:]
    private var loopLevel: [PizzaSFX: Float] = [:]
    private var loopSent: [PizzaSFX: Float] = [:]
    private let lock = NSLock()
    private var pauseObserver: NSObjectProtocol?
    private let queue = DispatchQueue(label: "pizza.sound", qos: .userInitiated)

    static func url(for s: PizzaSFX) -> URL? {
        GameFiles.url(s.rawValue, "caf", game: "Pizza") ?? GameFiles.url(s.rawValue, "wav", game: "Pizza")
    }

    private init() {
        _ = Sound.shared
        pauseObserver = NotificationCenter.default.addObserver(
            forName: Sound.pauseLoopsNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.stopLoops()
        }
    }

    func play(_ s: PizzaSFX, volume: Float = 0.9, gap: Double = 0) {
        guard !Sound.isMuted else { return }
        queue.async {
            guard !Sound.isMuted else { return }
            let now = Date()
            self.lock.lock()
            let tooSoon = gap > 0 && self.last[s].map { now.timeIntervalSince($0) < gap } ?? false
            if !tooSoon { self.last[s] = now }
            self.lock.unlock()
            if tooSoon { return }
            guard let p = self.player(for: s) else { return }
            p.volume = volume
            p.currentTime = 0
            p.play()
        }
    }

    func setLoop(_ s: PizzaSFX, volume: Float) {
        let target = Sound.isMuted ? 0 : volume
        lock.lock()
        let old = loopLevel[s] ?? 0
        let v = old + (target - old) * 0.15
        loopLevel[s] = v
        let sent = loopSent[s] ?? 0
        let on = v > 0.01 && !Sound.isMuted
        let shouldUpdate = abs(v - sent) > 0.01 || (on != (sent > 0.01))
        if shouldUpdate {
            loopSent[s] = on ? v : 0
        }
        lock.unlock()
        guard shouldUpdate else { return }
        queue.async {
            if on {
                guard let p = self.loopPlayer(for: s) else { return }
                p.volume = v
                if !p.isPlaying { p.play() }
            } else if let p = self.loops[s] {
                p.volume = 0
                if p.isPlaying { p.pause() }
            }
        }
    }

    func stopLoops() {
        lock.lock()
        loopLevel.removeAll()
        loopSent.removeAll()
        lock.unlock()
        queue.async {
            for p in self.loops.values {
                p.pause()
                p.volume = 0
            }
        }
    }

    private func player(for s: PizzaSFX) -> AVAudioPlayer? {
        guard !missing.contains(s) else { return nil }
        let pool = players[s] ?? []
        if let idle = pool.first(where: { !$0.isPlaying }) { return idle }
        if pool.count < Self.maxPoolSize {
            if let url = Self.url(for: s), let created = try? AVAudioPlayer(contentsOf: url) {
                created.prepareToPlay()
                players[s] = pool + [created]
                return created
            }
            if pool.isEmpty { missing.insert(s) }
        }
        return pool.max(by: { $0.currentTime < $1.currentTime }) ?? pool.first
    }

    private func loopPlayer(for s: PizzaSFX) -> AVAudioPlayer? {
        if let existing = loops[s] { return existing }
        guard !missing.contains(s) else { return nil }
        guard let url = Self.url(for: s), let created = try? AVAudioPlayer(contentsOf: url) else {
            missing.insert(s)
            return nil
        }
        created.numberOfLoops = -1
        created.volume = 0
        created.prepareToPlay()
        loops[s] = created
        return created
    }
}

// MARK: - Gesture State & Stage Chrome Components

final class PizzaHand {
    var lastAt = Date()
    var leftTapRadius = false
    var active = false
    var idleSince = Date()
    var dockStart = Date()
}

private extension PizzaStep {
    var stationLabel: String {
        switch self {
        case .dough: return "Roll dough"
        case .prep: return "Sauce, cheese and toppings"
        case .bake: return "Bake pizza"
        case .slice: return "Cut and serve"
        }
    }
}

private struct PizzaStationIcon: View, Equatable {
    let stage: PizzaStep

    var body: some View {
        Canvas { ctx, size in
            var g = ctx
            let scale = min(size.width, size.height) / 56
            g.translateBy(x: size.width / 2, y: size.height / 2)
            g.scaleBy(x: scale, y: scale)
            switch stage {
            case .dough:
                g.rotate(by: .degrees(-26))
                g.scaleBy(x: 0.22, y: 0.22)
                PizzaPainter.rollingPin(g, spin: 0)
            case .prep:
                if PizzaPainter.flat {
                    PizzaFlat.shared.miniature(g, radius: 20, toppings: [.pepperoni, .pepperoni, .basil])
                    return
                }
                let pie = Path(ellipseIn: CGRect(x: -20, y: -20, width: 40, height: 40))
                g.fill(pie, with: .color(Color(hex: 0xE8A050)))
                g.fill(Path(ellipseIn: CGRect(x: -15, y: -15, width: 30, height: 30)), with: .color(Color(hex: 0xDC3C26)))
                g.fill(Path(ellipseIn: CGRect(x: -12, y: -12, width: 24, height: 24)), with: .color(Theme.lemon))
                for (px, py) in [(CGFloat(-5), CGFloat(-4)), (CGFloat(5), CGFloat(3)), (CGFloat(-2), CGFloat(6))] {
                    g.fill(Path(ellipseIn: CGRect(x: px - 4, y: py - 4, width: 8, height: 8)), with: .color(Color(hex: 0xD23626)))
                }
            case .slice:
                g.rotate(by: .degrees(30))
                g.scaleBy(x: 0.28, y: 0.28)
                g.translateBy(x: 0, y: -56)
                PizzaPainter.cutter(g, spin: 0.2)
            case .bake:
                if PizzaFlat.shared.draw("flame", g, in: CGRect(x: -29, y: -23, width: 58, height: 58)) { return }
                var fl = Path()
                fl.move(to: CGPoint(x: 0, y: -22))
                fl.addCurve(to: CGPoint(x: 0, y: 20), control1: CGPoint(x: 23, y: -2), control2: CGPoint(x: 20, y: 20))
                fl.addCurve(to: CGPoint(x: 0, y: -22), control1: CGPoint(x: -20, y: 20), control2: CGPoint(x: -16, y: -6))
                g.fill(fl, with: .linearGradient(Gradient(colors: [Color(hex: 0xFFD24A), Color(hex: 0xFF6A2A)]),
                                                 startPoint: CGPoint(x: 0, y: -22), endPoint: CGPoint(x: 0, y: 20)))
                g.fill(Path(ellipseIn: CGRect(x: -6, y: 2, width: 12, height: 16)), with: .color(Color(hex: 0xFFF2A8)))
            }
        }
        .allowsHitTesting(false)
    }
}


private struct PizzaDynamicHeartsBadge: View {
    let sim: PizzaSim

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.25)) { _ in
            PizzaHeartsBadge(hearts: sim.save.hearts)
        }
    }
}

private struct PizzaHeartsBadge: View {
    let hearts: Int

    var body: some View {
        HStack(spacing: 8) {
            ChromeIcon(name: "heart.fill", size: 28)
                .foregroundStyle(Theme.pink)
            Text("\(hearts)")
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.horizontal, 16)
        .frame(height: GameChromeLayout.buttonSize)
        .background(Capsule().fill(Theme.cream))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(hearts) hearts")
        .overlay(Capsule().stroke(Theme.blush, lineWidth: 5))
        .shadow(color: Theme.ink.opacity(0.22), radius: PizzaPainter.flat ? 0 : 6, y: 4)
        .allowsHitTesting(false)
    }
}


private struct PizzaActionButtonView: View {
    let stage: PizzaStep
    let ready: Bool
    let canPullEarly: Bool
    let bakeProgress: Double
    let served: Bool
    let onAction: () -> Void

    @State private var bounceUp = false
    @State private var dragShift: CGFloat = 0
    @State private var pressingPrep = false

    var body: some View {
        if stage == .slice && !served {
            EmptyView()
        } else {
            let highlighted = ready || (stage == .bake && canPullEarly) || (stage == .slice && served)
            let fillColor: Color = {
                switch stage {
                case .dough: return ready ? Color(hex: PizzaPainter.flat ? 0x67946A : 0x4EC978) : Color.white
                case .prep: return ready ? Color(hex: PizzaPainter.flat ? 0xE2857E : 0xFF8B42) : Color(hex: PizzaPainter.flat ? 0xFCE8D2 : 0xFFF4E6)
                case .bake: return ready ? Color(hex: PizzaPainter.flat ? 0xF2A45A : 0xFF9F2E) : (canPullEarly ? Color(hex: PizzaPainter.flat ? 0xFDF2CC : 0xFFF0D4) : Color.white)
                case .slice: return Theme.pink
                }
            }()

            let badge = ZStack {
                Circle().fill(fillColor)
                if stage == .bake {
                    Circle()
                        .stroke(Color(hex: PizzaPainter.flat ? 0xFCE8D2 : 0xFFE3B3), lineWidth: 9)
                        .padding(6)
                    Circle()
                        .trim(from: 0, to: CGFloat(max(0.02, min(1, bakeProgress))))
                        .stroke(Color(hex: PizzaPainter.flat ? 0xD6833A : 0xFFA520), style: StrokeStyle(lineWidth: 9, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .padding(6)
                }
                iconContent
            }
            .frame(width: 118, height: 118)
            .overlay(Circle().stroke(.white, lineWidth: 6))
            .shadow(color: Theme.ink.opacity(highlighted ? 0.3 : 0.2), radius: PizzaPainter.flat ? 0 : highlighted ? 10 : 6, y: 5)

            Group {
                if stage == .prep {
                    // Unified tap OR slide-right gesture guarantees single fire with tactile squish
                    badge
                        .scaleEffect(pressingPrep ? 0.91 : 1)
                        .animation(.spring(response: 0.24, dampingFraction: 0.62), value: pressingPrep)
                        .contentShape(Circle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { v in
                                    pressingPrep = true
                                    dragShift = max(0, min(44, v.translation.width))
                                }
                                .onEnded { v in
                                    pressingPrep = false
                                    let slid = v.translation.width >= 30
                                    let tapped = hypot(v.translation.width, v.translation.height) < 36
                                    withAnimation(.spring(response: 0.28, dampingFraction: 0.65)) {
                                        dragShift = 0
                                    }
                                    if slid || tapped { onAction() }
                                }
                        )
                } else {
                    Button(action: onAction) {
                        badge
                    }
                    .buttonStyle(Squish())
                }
            }
            .offset(x: dragShift, y: highlighted && bounceUp ? -10 : 0)
            .onAppear { syncBounce(highlighted) }
            .onChange(of: highlighted) { isOn in syncBounce(isOn) }
            .onChange(of: served) { _ in syncBounce(highlighted) }
            .onChange(of: stage) { _ in syncBounce(highlighted) }
        }
    }

    @ViewBuilder
    private var iconContent: some View {
        switch stage {
        case .dough:
            ChromeIcon(name: "arrow.right", size: 48)
                .foregroundStyle(ready ? Color.white : Theme.pink)
        case .prep:
            Canvas { ctx, size in
                var g = ctx
                g.translateBy(x: size.width / 2, y: size.height / 2 + 2)
                g.scaleBy(x: 0.92, y: 0.92)
                PizzaPainter.peelIcon(g, flame: true)
            }
            .allowsHitTesting(false)
        case .bake:
            Canvas { ctx, size in
                var g = ctx
                g.translateBy(x: size.width / 2, y: size.height / 2 + 2)
                g.scaleBy(x: 0.85, y: 0.85)
                PizzaPainter.peelIcon(g, flame: false)
            }
            .allowsHitTesting(false)
        case .slice:
            ChromeIcon(name: "arrow.right", size: 46)
                .foregroundStyle(.white)
        }
    }

    private func syncBounce(_ isOn: Bool) {
        if isOn {
            bounceUp = false
            withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) {
                bounceUp = true
            }
        } else {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                bounceUp = false
            }
        }
    }
}

/// One readable, tappable picture lives on the customer's order ledge.
private struct PizzaGuidePicture: View {
    let guide: PizzaOrderGuide
    let sauce: SauceKind
    let progress: Double
    let stars: Int?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 25).fill(Theme.cream)
            RoundedRectangle(cornerRadius: 25).strokeBorder(Theme.ink, lineWidth: 3)
            VStack(spacing: 8) {
                if guide == .nextGuest, let stars {
                    HStack(spacing: 8) {
                        ForEach(0..<stars, id: \.self) { _ in
                            ChromeIcon(name: "star.fill", size: 22).foregroundStyle(Theme.pink)
                        }
                    }
                }
                picture
                    .frame(width: 98, height: 60)
                if guide == .baking {
                    ProgressView(value: min(1, max(0, progress)))
                        .tint(Theme.eucalyptusShade)
                        .frame(width: 76)
                }
            }
            if guide.actionable {
                ChromeIcon(name: "hand.tap.fill", size: 21)
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(11)
            }
        }
        .frame(width: 156, height: 124)
        .paperLedge(Theme.ledge, depth: 5)
        .contentShape(Rectangle())
        .accessibilityHidden(true)
    }

    @ViewBuilder private var picture: some View {
        switch guide {
        case .roll:
            HStack(spacing: 0) {
                Capsule().fill(Theme.timberShade).frame(width: 17, height: 10)
                RoundedRectangle(cornerRadius: 11)
                    .fill(Theme.timber)
                    .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(Theme.ink, lineWidth: 3))
                    .frame(width: 56, height: 25)
                Capsule().fill(Theme.timberShade).frame(width: 17, height: 10)
            }
            .rotationEffect(.degrees(-22))
        case .sauce, .topping, .oven, .pull:
            Canvas { context, size in
                var g = context
                g.translateBy(x: size.width / 2, y: size.height / 2)
                switch guide {
                case .sauce: PizzaPainter.sauceBowl(g, kind: sauce)
                case .topping(let kind): PizzaPainter.topping(g, kind, seed: 3, bake: 0)
                case .oven: PizzaPainter.peelIcon(g, flame: true)
                case .pull: PizzaPainter.peelIcon(g, flame: false)
                default: break
                }
            }
        case .prep, .nextGuest:
            ChromeIcon(name: "arrow.right", size: 46).foregroundStyle(Theme.eucalyptusShade)
        case .baking:
            ChromeIcon(name: "flame.fill", size: 40).foregroundStyle(Theme.apricotShade)
        case .cut:
            ChromeIcon(name: "scissors", size: 48).foregroundStyle(Theme.eucalyptusShade)
        case .serve:
            ChromeIcon(name: "bell.fill", size: 48).foregroundStyle(Theme.eucalyptusShade)
        case .delivering:
            ChromeIcon(name: "heart.fill", size: 42).foregroundStyle(Theme.pink)
        }
    }
}

private extension PizzaOrderGuide {
    var accessibilityLabel: String {
        switch self {
        case .roll: return "Roll the dough"
        case .prep: return "Move dough to the topping counter"
        case .sauce: return "Swirl on sauce"
        case .topping(let kind): return "Add " + (kind == .cornCheese ? "corn cheese" : kind.rawValue)
        case .oven: return "Slide pizza into the oven"
        case .baking: return "Pizza is baking"
        case .pull: return "Take the pizza out of the oven"
        case .cut: return "Cut a slice"
        case .serve: return "Ring the bell to serve a slice"
        case .delivering: return "Watch the pizza"
        case .nextGuest: return "Next pizza customer"
        }
    }

    var identifier: String {
        switch self {
        case .cut, .serve, .nextGuest: return "pizza.counterBell"
        default: return "pizza.orderGuide"
        }
    }
}

// MARK: - Main Screen

struct PizzaView: View {
    let exit: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.verticalSizeClass) private var verticalSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var compact: Bool { verticalSize == .compact }
    private var dockSide: CGFloat { compact ? 104 : 76 }
    @State private var sim = PizzaSim()
    @State private var grids = PizzaGrids()
    @State private var hand = PizzaHand()

    @State private var uiStage: PizzaStep = .dough
    @State private var uiShape: CrustShape = .round
    @State private var uiPrepTab: PrepTab = .sauces
    @State private var uiSauce: SauceKind = .tomato
    @State private var uiCheese: CheeseKind = .mozzarella
    @State private var uiTopping: ToppingKind = .pepperoni
    @State private var uiSliceMode: SliceMode = .cut
    @State private var uiHasCuts = false
    @State private var toppingPage = 0
    private var toppingsPerPage: Int { compact ? 3 : 4 }
    @State private var draggingTopping: ToppingKind?
    @State private var showStickers = false
    @State private var started = false

    var body: some View {
        GeometryReader { geo in
            let map = GMap(size: geo.size)
            ZStack {
                Canvas(opaque: true) { ctx, _ in
                    PizzaPainter.drawCounter(ctx, map: map)
                }
                .allowsHitTesting(false)

                TimelineView(.animation(minimumInterval: 1.0 / 60, paused: showStickers || scenePhase != .active)) { tl in
                    Canvas { ctx, _ in
                        sim.step(tl.date)
                        PizzaPainter.draw(ctx, map: map, sim: sim, grids: grids)
                    }
                }
                .contentShape(Rectangle())
                .gesture(handGesture(map))
                .accessibilityHidden(true)

                controls(map)
                    .frame(width: 1024, height: 834)
                    .coinPurse(game: PizzaSim.gameID)
                    .environment(\.playCanvasScale, map.s)
                    .scaleEffect(map.s)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                    .accessibilityHidden(showStickers)

                stationRail
                    .accessibilityHidden(showStickers)

                if showStickers {
                    StickerBookView(game: PizzaSim.gameID) {
                        withAnimation(.spring(response: 0.35)) { showStickers = false }
                    }
                    .transition(.identity)
                    .zIndex(5)
                }
            }
            .coordinateSpace(name: "pizza")
        }
        .ignoresSafeArea()
        .defersSystemGestures(on: .bottom)
        .onAppear(perform: start)
        .onChange(of: uiStage) { _ in sim.persist() }
        .onChange(of: scenePhase) { p in
            if p != .active {
                cancelInput()
                sim.persist()
                PizzaSound.shared.stopLoops()
            }
        }
        .onDisappear {
            cancelInput()
            sim.persist()
            PizzaSound.shared.stopLoops()
        }
    }

    private func cancelInput() {
        hand.active = false
        draggingTopping = nil
        sim.cancelGesture()
    }

    private func start() {
        guard !started else { return }
        started = true
        sim.manualNextCustomer = true
        _ = PizzaSound.shared
        sim.onAutoNewPizza = {
            syncUIState()
        }
        sim.onStateChange = {
            DispatchQueue.main.async { syncUIState() }
        }
        applyLaunchArguments()
        sim.reconcilePayout()
        syncUIState()
    }

    private func syncUIState() {
        uiStage = sim.stage
        uiShape = sim.crustShape
        uiPrepTab = sim.prepTab
        uiSauce = sim.selectedSauce
        uiCheese = sim.selectedCheese
        uiTopping = sim.selectedTopping
        uiSliceMode = sim.sliceMode
        uiHasCuts = !sim.cuts.isEmpty
    }

    // MARK: Direct Canvas Hand Gesture

    private func handGesture(_ map: GMap) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("pizza"))
            .onChanged { v in
                let p = map.design(v.location)
                let now = Date()
                hand.idleSince = now
                if !hand.active {
                    hand.active = true
                    hand.leftTapRadius = false
                    hand.lastAt = now
                    sim.handBegan(p)
                    syncUIState()
                } else {
                    let dt = CGFloat(max(1.0 / 120, now.timeIntervalSince(hand.lastAt)))
                    hand.lastAt = now
                    if hypot(v.translation.width, v.translation.height) >= 20 * map.s {
                        hand.leftTapRadius = true
                    }
                    sim.handMoved(p, dt: dt)
                }
            }
            .onEnded { v in
                guard hand.active else { return }
                defer { sim.persist() }
                let p = map.design(v.location)
                let moved = hypot(v.location.x - v.startLocation.x, v.location.y - v.startLocation.y) / map.s
                // A careful hold is still a tap. Distance, not speed, separates a swipe.
                let tap = !hand.leftTapRadius && moved < 20
                sim.handEnded(p, tap: tap)
                hand.active = false
                hand.idleSince = Date()
                syncUIState()
            }
    }

    // MARK: Controls Overlay

    private func controls(_ map: GMap) -> some View {
        ZStack {
            GameTopBar(
                gameID: PizzaSim.gameID,
                showStickerBook: true,
                showCoins: true,
                onExit: exit,
                onStickerBook: {
                    cancelInput()
                    sim.persist()
                    PizzaSound.shared.stopLoops()
                    withAnimation(.spring(response: 0.35)) { showStickers = true }
                },
                trailing: {
                    PizzaDynamicHeartsBadge(sim: sim)
                }
            )

            // Lifted Bottom Interactive Dock (y = 740, clear of Home Indicator)
            bottomDock(map)
                .position(x: 512, y: PGeo.dockY)

            orderGuide.position(PGeo.card)
                .accessibilitySortPriority(4)
            StickerToast(game: PizzaSim.gameID, target: GameChromeLayout.stickerTarget)
        }
        .frame(width: 1024, height: 834)
    }

    private var orderGuide: some View {
        TimelineView(.animation(minimumInterval: 0.15, paused: scenePhase != .active || showStickers)) { _ in
            let guide = sim.orderGuide
            let picture = PizzaGuidePicture(guide: guide, sauce: uiSauce, progress: sim.bake, stars: sim.stars)
            Group {
                if guide.actionable {
                    Button {
                        guard !hand.active, draggingTopping == nil else { return }
                        Sound.shared.tap()
                        sim.followOrderGuide(guide)
                        syncUIState()
                    } label: { picture }
                    .buttonStyle(Squish())
                    .accessibilityLabel(guide.accessibilityLabel)
                    .accessibilityHint("Follow this customer’s order without dragging")
                    .accessibilityIdentifier(guide.identifier)
                } else {
                    picture
                        .accessibilityHidden(false)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(guide.accessibilityLabel)
                        .accessibilityIdentifier(guide.identifier)
                }
            }
        }
    }

    private var stationRail: some View {
        StationRail { side in
            ForEach(PizzaStep.allCases, id: \.self) { step in
                StationTile(side: side, selected: step == uiStage, label: step.stationLabel,
                            complete: step.rawValue < uiStage.rawValue && sim.ready(step), action: {
                    Sound.shared.tap()
                    sim.chooseStation(step)
                    syncUIState()
                }) {
                    PizzaStationIcon(stage: step).equatable()
                }
                .accessibilityIdentifier("pizza.station.\(step)")
            }
        }
    }

    // MARK: Lifted Bottom Dock (y = 740)

    @ViewBuilder
    func bottomDock(_ map: GMap) -> some View {
        switch uiStage {
        case .dough:
            doughDock()
        case .prep:
            prepDock(map)
        case .bake:
            bakeDock()
        case .slice:
            sliceDock()
        }
    }

    private func doughDock() -> some View {
        GameTrayCard(cornerRadius: 30, paddingH: 14, paddingV: 10) {
            HStack(spacing: 12) {
                ForEach(CrustShape.allCases, id: \.self) { shape in
                    Button {
                        Sound.shared.tap()
                        sim.setCrustShape(shape)
                        sim.persist()
                        syncUIState()
                    } label: {
                        GameDockTile(size: dockSide, selected: uiShape == shape, tint: .white, cornerRadius: 22) {
                            Canvas { ctx, size in
                                var g = ctx
                                g.translateBy(x: size.width / 2, y: size.height / 2)
                                PizzaPainter.crustShapeIcon(g, shape: shape, radius: 26)
                            }
                            .allowsHitTesting(false)
                        }
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel(CollectionSpeech.name(shape.rawValue) + " crust")
                    .accessibilityAddTraits(uiShape == shape ? .isSelected : [])
                }

                Capsule()
                    .fill(Theme.blush)
                    .frame(width: 3, height: 54)

                // Optional celebratory air-toss button
                Button {
                    Sound.shared.tap()
                    sim.triggerToss()
                    syncUIState()
                } label: {
                    GameDockTile(size: dockSide, selected: false, tint: Color(hex: PizzaPainter.flat ? 0xFDF2CC : 0xFFF5D8), cornerRadius: 22) {
                        ZStack {
                            ChromeIcon(name: "arrow.up.circle.fill", size: 36)
                                .foregroundStyle(Theme.pink)
                            ChromeIcon(name: "sparkles", size: 16)
                                .foregroundStyle(Color(hex: PizzaPainter.flat ? 0xD9AE3B : 0xF5A822))
                                .offset(x: 20, y: -20)
                        }
                    }
                }
                .buttonStyle(Squish())
                .accessibilityLabel("Toss the dough")
            }
        }
    }

    private func prepDock(_ map: GMap) -> some View {
        GameTrayCard(cornerRadius: 30, paddingH: 12, paddingV: 9) {
            HStack(spacing: 10) {
                // 3 snappy pictorial tabs: Sauces • Cheeses • Toppings
                HStack(spacing: 6) {
                    ForEach(PrepTab.allCases, id: \.self) { tab in
                        let selected = uiPrepTab == tab
                        Button {
                            Sound.shared.tap()
                            Sound.shared.play(.pop, volume: 0.5)
                            sim.prepTab = tab
                            syncUIState()
                        } label: {
                            ZStack {
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(selected ? Theme.pink : Color.white)
                                prepTabIcon(tab)
                            }
                            .frame(width: compact ? dockSide : 70, height: compact ? dockSide : 78)
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(selected ? Color.white : Theme.blush, lineWidth: selected ? 3.5 : 2.5)
                            )
                            .shadow(color: Theme.ink.opacity(selected ? 0.2 : 0.1), radius: PizzaPainter.flat ? 0 : 4, y: 2)
                            .scaleEffect(reduceMotion || compact ? 1 : (selected ? 1.05 : 0.96))
                            .animation(reduceMotion ? nil : .spring(response: 0.28, dampingFraction: 0.65), value: uiPrepTab)
                        }
                        .buttonStyle(Squish())
                        .accessibilityLabel(tab == .sauces ? "Sauces" : (tab == .cheeses ? "Cheeses" : "Toppings"))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }

                Capsule()
                    .fill(Theme.blush)
                    .frame(width: 3, height: 56)

                switch uiPrepTab {
                case .sauces:
                    saucesStrip()
                case .cheeses:
                    cheesesStrip()
                case .toppings:
                    toppingsStrip(map)
                }
            }
        }
    }

    private func prepTabIcon(_ tab: PrepTab) -> some View {
        Canvas { ctx, size in
            var g = ctx
            g.translateBy(x: size.width / 2, y: size.height / 2)
            switch tab {
            case .sauces:
                g.scaleBy(x: 0.68, y: 0.68)
                g.translateBy(x: 0, y: 4)
                PizzaPainter.sauceBowl(g, kind: uiSauce)
            case .cheeses:
                g.scaleBy(x: 0.38, y: 0.38)
                PizzaPainter.cheeseBowl(g, kind: uiCheese)
            case .toppings:
                g.scaleBy(x: 0.85, y: 0.85)
                PizzaPainter.topping(g, uiTopping, seed: 3, bake: 0)
            }
        }
        .frame(width: 48, height: 56)
        .allowsHitTesting(false)
    }

    private func saucesStrip() -> some View {
        HStack(spacing: 12) {
            ForEach(SauceKind.allCases, id: \.self) { kind in
                Button {
                    Sound.shared.tap()
                    Sound.shared.play(.pop, volume: 0.5)
                    sim.selectSauce(kind)
                    sim.persist()
                    syncUIState()
                } label: {
                    GameDockTile(size: dockSide, selected: uiSauce == kind, tint: .white, cornerRadius: 22) {
                        Canvas { ctx, size in
                            var g = ctx
                            g.translateBy(x: size.width / 2, y: size.height / 2 + 4)
                            g.scaleBy(x: 0.92, y: 0.92)
                            PizzaPainter.sauceBowl(g, kind: kind)
                        }
                        .allowsHitTesting(false)
                    }
                }
                .buttonStyle(Squish())
                .accessibilityLabel(CollectionSpeech.name(kind.rawValue) + " sauce")
                .accessibilityAddTraits(uiSauce == kind ? .isSelected : [])
                .accessibilityHint("Choose sauce, then use Spread sauce")
            }

            // 1-tap Swirl-Fill mini button
            Button {
                Sound.shared.tap()
                sim.swirlFillSauce()
                sim.persist()
                syncUIState()
            } label: {
                GameDockTile(size: dockSide, selected: false, tint: Color(hex: PizzaPainter.flat ? 0xFDF2CC : 0xFFF3D6), cornerRadius: 22) {
                    Canvas { ctx, size in
                        var g = ctx
                        g.translateBy(x: size.width / 2, y: size.height / 2)
                        let col = PizzaPainter.sauceColors(for: uiSauce)
                        var spiral = Path()
                        for step in 0...44 {
                            let u = CGFloat(step) / 44
                            let a = u * 3.8 * .pi
                            let rad = 24 * (1 - u * 0.86)
                            let pt = CGPoint(x: cos(a) * rad, y: sin(a) * rad)
                            if step == 0 { spiral.move(to: pt) } else { spiral.addLine(to: pt) }
                        }
                        g.stroke(spiral, with: .color(col.deep), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        g.stroke(spiral, with: .color(col.light), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                        StorybookArt.sparkle(g, at: CGPoint(x: 20, y: -20), radius: 8, color: Color(hex: PizzaPainter.flat ? 0xD9AE3B : 0xFFA822))
                    }
                    .allowsHitTesting(false)
                }
            }
            .buttonStyle(Squish())
            .accessibilityLabel("Spread sauce, \(CollectionSpeech.name(uiSauce.rawValue))")
        }
    }

    private func cheesesStrip() -> some View {
        HStack(spacing: 14) {
            ForEach(CheeseKind.allCases, id: \.self) { kind in
                Button {
                    Sound.shared.tap()
                    Sound.shared.play(.pop, volume: 0.5)
                    sim.selectCheese(kind)
                    sim.persist()
                    syncUIState()
                } label: {
                    GameDockTile(size: dockSide, selected: uiCheese == kind, tint: .white, cornerRadius: 22) {
                        Canvas { ctx, size in
                            var g = ctx
                            g.translateBy(x: size.width / 2, y: size.height / 2)
                            g.scaleBy(x: 0.48, y: 0.48)
                            PizzaPainter.cheeseBowl(g, kind: kind)
                        }
                        .allowsHitTesting(false)
                    }
                }
                .buttonStyle(Squish())
                .accessibilityLabel(CollectionSpeech.name(kind.rawValue))
                .accessibilityAddTraits(uiCheese == kind ? .isSelected : [])
                .accessibilityHint("Choose cheese, then use Sprinkle cheese")
            }

            // 1-tap Cheese Sprinkle Burst button
            Button {
                Sound.shared.tap()
                sim.sprinkleBurstCheese()
                sim.persist()
                syncUIState()
            } label: {
                GameDockTile(size: dockSide, selected: false, tint: Color(hex: PizzaPainter.flat ? 0xFDF2CC : 0xFFF5D2), cornerRadius: 22) {
                    ZStack {
                        ChromeIcon(name: "sparkles", size: 34)
                            .foregroundStyle(Color(hex: PizzaPainter.flat ? 0xD9AE3B : 0xF0A41C))
                        ChromeIcon(name: "arrow.down", size: 16)
                            .foregroundStyle(Theme.pink)
                            .offset(y: 22)
                    }
                }
            }
            .buttonStyle(Squish())
            .accessibilityLabel("Sprinkle cheese, \(CollectionSpeech.name(uiCheese.rawValue))")
        }
    }

    private func toppingsStrip(_ map: GMap) -> some View {
        let offset = toppingPage * toppingsPerPage
        let toppings = ToppingKind.allCases
        let visible = Array(toppings.dropFirst(offset).prefix(toppingsPerPage))
        return HStack(spacing: 6) {
            toppingPageButton(back: true, enabled: toppingPage > 0)
            ForEach(visible, id: \.self) { kind in
                let isSelected = uiTopping == kind
                GameDockTile(size: compact ? dockSide : 88, selected: isSelected, tint: .white, cornerRadius: 19) {
                    Canvas { ctx, size in
                        var g = ctx
                        g.translateBy(x: size.width / 2, y: size.height / 2)
                        for (i, o) in [CGPoint(x: -10, y: 8), CGPoint(x: 10, y: 6), CGPoint(x: 0, y: -7)].enumerated() {
                            var tg = g
                            tg.translateBy(x: o.x, y: o.y)
                            tg.rotate(by: .degrees(Double(i) * 48))
                            tg.scaleBy(x: 0.62, y: 0.62)
                            PizzaPainter.topping(tg, kind, seed: i * 13 + 2, bake: 0)
                        }
                    }
                    .allowsHitTesting(false)
                }
                .gesture(toppingTileGesture(kind, map))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Add " + CollectionSpeech.name(kind.rawValue))
                .accessibilityValue("\(sim.toppings.filter { $0.kind == kind }.count) on pizza")
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction {
                    sim.addAccessibleTopping(kind)
                    syncUIState()
                }
            }
            toppingPageButton(back: false, enabled: offset + visible.count < toppings.count)
        }
    }

    private func toppingPageButton(back: Bool, enabled: Bool) -> some View {
        RoundButton(symbol: back ? "chevron.backward" : "chevron.forward",
                    tint: Theme.eucalyptusShade, size: compact ? dockSide : 78) {
            guard enabled, draggingTopping == nil else { return }
            toppingPage += back ? -1 : 1
        }
        .disabled(!enabled)
        .accessibilityHidden(!enabled)
        .accessibilityLabel(back ? "Previous toppings shelf" : "Next toppings shelf")
    }

    /// Tap selects `kind` (never auto-drops!); dragging carries a live topping straight onto the pizza.
    private func toppingTileGesture(_ kind: ToppingKind, _ map: GMap) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("pizza"))
            .onChanged { v in
                let p = map.design(v.location)
                hand.idleSince = Date()
                if draggingTopping == nil {
                    draggingTopping = kind
                    hand.dockStart = Date()
                    Sound.shared.tap()
                    sim.selectTopping(kind)
                    syncUIState()
                }
                let moved = hypot(v.location.x - v.startLocation.x, v.location.y - v.startLocation.y) / map.s
                if moved >= 14 {
                    if sim.tool == nil {
                        sim.pickUp(.topping(kind), finger: p)
                    }
                    sim.carry(p)
                }
            }
            .onEnded { v in
                let moved = hypot(v.location.x - v.startLocation.x, v.location.y - v.startLocation.y) / map.s
                guard draggingTopping == kind else { return }
                // A quick flick can deliver its last position only on finger-up.
                if moved >= 14 {
                    let p = map.design(v.location)
                    if sim.tool == nil { sim.pickUp(.topping(kind), finger: p) }
                    sim.carry(p)
                    sim.release()
                    sim.persist()
                } else {
                    Sound.shared.play(.pop, volume: 0.5)
                    sim.tool = nil
                    sim.selectTopping(kind)
                }
                draggingTopping = nil
                syncUIState()
            }
    }

    private func bakeDock() -> some View {
        GameTrayCard(cornerRadius: 30, paddingH: 14, paddingV: 10) {
            Button {
                Sound.shared.tap()
                sim.stoke()
            } label: {
                GameDockTile(size: dockSide, selected: false, tint: Color(hex: PizzaPainter.flat ? 0xFDF2CC : 0xFFF0D4), cornerRadius: 22) {
                    ChromeIcon(name: "flame.fill", size: 40)
                        .foregroundStyle(Color(hex: PizzaPainter.flat ? 0xC2655E : 0xFF6B24))
                }
            }
            .buttonStyle(Squish())
            .accessibilityLabel("Stoke the oven")
        }
    }

    private func sliceDock() -> some View {
        GameTrayCard(cornerRadius: 30, paddingH: 14, paddingV: 10) {
            HStack(spacing: 14) {
                // 1-tap Quick-Slice Pizza Wheel (honors pizza/starCutter treasure!)
                Button {
                    Sound.shared.tap()
                    sim.sliceMode = .cut
                    sim.quickSlice()
                    sim.persist()
                    syncUIState()
                } label: {
                    GameDockTile(size: compact ? dockSide : 78, selected: uiSliceMode == .cut, tint: .white, cornerRadius: 22) {
                        Canvas { ctx, size in
                            var g = ctx
                            g.translateBy(x: size.width / 2, y: size.height / 2)
                            g.rotate(by: .degrees(34))
                            g.scaleBy(x: 0.34, y: 0.34)
                            g.translateBy(x: 0, y: -62)
                            PizzaPainter.cutter(g, spin: 0.25)
                        }
                        .allowsHitTesting(false)
                    }
                }
                .buttonStyle(Squish())
                .accessibilityLabel("Cut pizza")
                .accessibilityAddTraits(uiSliceMode == .cut ? .isSelected : [])

                // Pull-a-Slice Serve Mode button (highlights once pizza has at least 1 cut!)
                if uiHasCuts {
                    Button {
                        Sound.shared.tap()
                        Sound.shared.play(.pop, volume: 0.5)
                        sim.sliceMode = .serve
                        syncUIState()
                    } label: {
                        GameDockTile(size: compact ? dockSide : 78, selected: uiSliceMode == .serve, tint: Color(hex: PizzaPainter.flat ? 0xFDF2CC : 0xFFF4DC), cornerRadius: 22) {
                            Canvas { ctx, size in
                                var g = ctx
                                g.translateBy(x: size.width / 2, y: size.height / 2 + 4)
                                if PizzaFlat.shared.draw("firstPizza", g, in: CGRect(x: -31, y: -31, width: 62, height: 62)) { return }
                                var slice = Path()
                                slice.move(to: CGPoint(x: 0, y: 20))
                                slice.addLine(to: CGPoint(x: -20, y: -14))
                                slice.addQuadCurve(to: CGPoint(x: 20, y: -14), control: CGPoint(x: 0, y: -23))
                                slice.closeSubpath()
                                StorybookArt.fillAndStroke(g, slice, fill: Color(hex: 0xFFE06E), stroke: StorybookArt.outline(for: 0xDE943B), width: 2.6)
                                var crust = Path()
                                crust.move(to: CGPoint(x: -21, y: -14))
                                crust.addQuadCurve(to: CGPoint(x: 21, y: -14), control: CGPoint(x: 0, y: -23))
                                g.stroke(crust, with: .color(Color(hex: 0xE69A48)), style: StrokeStyle(lineWidth: 6.5, lineCap: .round))
                                g.fill(Path(ellipseIn: CGRect(x: -6, y: -9, width: 9, height: 9)), with: .color(Color(hex: 0xD83A28)))
                                g.fill(Path(ellipseIn: CGRect(x: 3, y: -2, width: 8, height: 8)), with: .color(Color(hex: 0xD83A28)))
                            }
                            .allowsHitTesting(false)
                        }
                    }
                    .buttonStyle(Squish())
                    .accessibilityLabel("Select a slice to share")
                    .accessibilityHint("Use the bell to serve without dragging")
                    .accessibilityAddTraits(uiSliceMode == .serve ? .isSelected : [])
                }
            }
        }
    }

    // MARK: Screenshot Hooks

    private func applyLaunchArguments() {
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-pizzaDemo"), i + 1 < args.count {
            sim.demoSetup(args[i + 1])
        }
    }
}

#if DEBUG
// Freeze the production controls for ImageRenderer without running a clock,
// starting sound or dispatching touch events.
extension PizzaView {
    init(snapshot sim: PizzaSim) {
        self.init(exit: {})
        _sim = State(initialValue: sim)
        _uiStage = State(initialValue: sim.stage)
        _uiShape = State(initialValue: sim.crustShape)
        _uiPrepTab = State(initialValue: sim.prepTab)
        _uiSauce = State(initialValue: sim.selectedSauce)
        _uiCheese = State(initialValue: sim.selectedCheese)
        _uiTopping = State(initialValue: sim.selectedTopping)
        _uiSliceMode = State(initialValue: sim.sliceMode)
        _uiHasCuts = State(initialValue: !sim.cuts.isEmpty)
    }

    var snapshotAction: some View {
        PizzaActionButtonView(stage: sim.stage, ready: sim.ready(sim.stage), canPullEarly: sim.canPullFromOven,
                              bakeProgress: sim.bake, served: sim.stars != nil, onAction: {})
    }
}
#endif
