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
            .frame(width: 158, height: 158)
            Capsule().fill(Theme.cream).frame(width: 35, height: 12).rotationEffect(.degrees(-45)).offset(x: -62, y: -64)
        }
        .accessibilityHidden(true)
    }
}

/// Display points are not virtual points. Model creations are normalized,
/// but a picked-up bubble consumes exactly the current local gesture.
enum BubbleGardenLayout {
    static let rail: CGFloat = 59
    static let origins: [CGPoint] = [
        CGPoint(x: 0.28, y: 0.50), CGPoint(x: 0.51, y: 0.67), CGPoint(x: 0.72, y: 0.44),
        CGPoint(x: 0.40, y: 0.33), CGPoint(x: 0.64, y: 0.74), CGPoint(x: 0.82, y: 0.62),
        CGPoint(x: 0.18, y: 0.73)
    ]
    static func radius(_ size: CGSize) -> CGFloat { min(54, max(25, min(size.width, size.height) * 0.083)) }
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

    /// A sweep off the wand aims into the garden; tap still takes the stable
    /// sequence. Cover the footprint, not merely the bubble's center.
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
}

private struct BubbleGardenRoom: View {
    let exit: () -> Void
    @StateObject private var store = BubbleGardenStore()
    @State private var scene: BubbleGardenScene = .meadow
    @State private var choosing = false
    @State private var bubbles: [Bubble] = []
    @State private var sequence = 0
    @State private var target: UUID?
    @State private var motion: BubbleGardenMotion?
    @GestureState private var contactActive = false
    @State private var popMarks: [PopMark] = []
    @State private var freshReveals: [UUID: Date] = [:]
    @State private var feedback = BubbleGardenFeedback()
    @State private var saveNotice = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduced

    private struct Bubble: Identifiable {
        let id = UUID()
        let kind: BubbleGardenKind
        let born = Date()
        let floatPhase: Double
        var point: CGPoint
    }

    private struct PopMark: Identifiable {
        let id = UUID()
        let point: CGPoint
        let when = Date()
        let revealed: BubbleGardenKind?
        let pond: Bool
        let radius: CGFloat
    }

    private let kinds: [BubbleGardenKind] = [.daisy, .butterfly, .tulip, .ladybug, .sunflower, .bunny]

    var body: some View {
        GeometryReader { geometry in
            let size = CGSize(width: geometry.size.width, height: max(1, geometry.size.height - BubbleGardenLayout.rail))
            VStack(spacing: 0) {
                rail(size: size)
                if choosing { picker(size: size) }
                else { garden(size: size) }
            }
            .background(Theme.cream.ignoresSafeArea())
            .onChange(of: size) { next in adapt(to: next) }
        }
        .onAppear { _ = BubbleGardenAudio.shared }
        .onChange(of: phase) { next in
            if next != .active {
                clearContact()
                popMarks = []
                freshReveals = [:]
            }
        }
        .onChange(of: contactActive) { active in
            guard !active, let id = target else { return }
            DispatchQueue.main.async {
                if target == id && !contactActive { clearContact() }
            }
        }
        .onChange(of: scene) { _ in
            bubbles = []
            clearContact()
            sequence = 0
            popMarks = []
            freshReveals = [:]
        }
        .alert("Check saved garden", isPresented: $saveNotice) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("The latest change couldn’t be saved. Your previous garden is still kept. Ask a grown-up to check device space.")
        }
    }

    private func rail(size: CGSize) -> some View {
        HStack(spacing: 9) {
            action("house.fill", label: "Home") { exit(); PlayControlFeedback.turn() }
            action("square.grid.2x2.fill", label: choosing ? "Back to this garden" : "Choose a garden") {
                clearContact()
                choosing.toggle()
                PlayControlFeedback.turn()
            }
            Spacer(minLength: 0)
            if !choosing {
                gardenHistory
                if bubbles.count < BubbleGardenLayout.origins.count {
                    wand(size: size)
                } else {
                    ChromeIcon(name: "hand.tap.fill", size: 24)
                        .foregroundStyle(Theme.ink)
                        .frame(width: 47, height: 47)
                        .accessibilityLabel("Tap one of the bubbles to make space")
                }
            }
        }
        .padding(.horizontal, 8)
        .frame(height: BubbleGardenLayout.rail)
        .background(Theme.cream)
        .overlay(alignment: .bottom) { Rectangle().fill(Theme.ink).frame(height: 2).allowsHitTesting(false) }
    }

    private func wand(size: CGSize) -> some View {
        Group {
            if let wandImg = BubbleGardenRasterArt.wandImage() {
                Image(uiImage: wandImg)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 40, height: 40)
            } else {
                Canvas { ctx, iconSize in BubbleGardenVignette.wand(ctx, size: iconSize) }
                    .frame(width: 42, height: 42)
            }
        }
            .frame(width: 47, height: 47)
            .background(Circle().fill(bubbles.isEmpty ? Theme.eucalyptusWash : Theme.cream))
            .overlay(Circle().strokeBorder(Theme.ink, lineWidth: bubbles.isEmpty ? 3 : 2))
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onEnded { sample in
                blow(in: size, aim: sample.translation)
            })
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Blow a bubble")
            .accessibilityHint("Tap to blow, or sweep to aim into the garden")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { blow(in: size) }
    }

    private var gardenHistory: some View {
        let plot = store.board.plot(for: scene)
        return HStack(spacing: 9) {
            if plot.canUndo {
                action("arrow.uturn.left", label: "Undo the latest reveal") {
                    if target == nil { report(store.undo(scene: scene)) }
                }
            }
            if plot.canRestore {
                action("rectangle.2.swap", label: "Bring back the other saved garden") {
                    if target == nil { report(store.restore(scene: scene)) }
                }
            } else if plot.canRefill {
                action("leaf.fill", label: "Start a new patch and keep this garden", emphasized: !plot.hasRoom) {
                    if target == nil { report(store.refill(scene: scene)) }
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

    private func garden(size: CGSize) -> some View {
        ZStack {
            backdrop(scene)
            creations(size: size)
            ForEach(bubbles) { bubble in
                bubbleControl(bubble, size: size)
                    .position(bubble.point)
                    .zIndex(target == bubble.id ? 2 : 1)
            }
            if !reduced {
                ForEach(popMarks) { mark in
                    burst(mark)
                        .position(mark.point)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .zIndex(3)
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .coordinateSpace(name: "bubble-garden")
    }

    private func creations(size: CGSize) -> some View {
        let planted = store.board.creations(for: scene)
        let baseSide = BubbleGardenLayout.radius(size) * 2.32
        let hasActiveBloom = !freshReveals.isEmpty && !reduced
        return TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !hasActiveBloom)) { timeline in
            Canvas { ctx, _ in
                for item in planted {
                    let saved = BubbleGardenLayout.point(CGPoint(x: item.x, y: item.y), in: size)
                    let center = BubbleGardenLayout.revealCenter(saved, in: size)
                    let bloomScale: CGFloat
                    if let born = freshReveals[item.id], !reduced {
                        let elapsed = max(0, timeline.date.timeIntervalSince(born))
                        let t = min(1, elapsed / 0.36)
                        let easeOut = 1 - pow(1 - t, 3)
                        let overshoot = sin(t * Double.pi) * 0.14 * (1 - t * 0.5)
                        bloomScale = CGFloat(0.35 + 0.65 * easeOut + overshoot)
                    } else {
                        bloomScale = 1
                    }
                    let side = baseSide * bloomScale
                    let anchorY = min(size.height - 6, center.y + baseSide * 0.14)
                    let clampedX = min(size.width - side * 0.5, max(side * 0.5, center.x))
                    let topY = max(4, anchorY - side)
                    let r = CGRect(x: clampedX - side * 0.5, y: topY, width: side, height: side)
                    let shadow = Path(ellipseIn: CGRect(
                        x: clampedX - side * 0.30,
                        y: r.maxY - side * 0.13,
                        width: side * 0.60,
                        height: side * 0.15
                    ))
                    ctx.fill(shadow, with: .color(Color(hex: 0x3F5C44).opacity(0.24)))
                    if !BubbleGardenRasterArt.drawReveal(item.kind.rawValue, variant: item.variant, in: r, ctx: ctx) {
                        BubbleGardenArt.drawReveal(item.artID, in: r, ctx: ctx)
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func bubbleControl(_ bubble: Bubble, size: CGSize) -> some View {
        let radius = BubbleGardenLayout.radius(size)
        let held = target == bubble.id ? motion : nil
        let membrane = held?.membrane(reduceMotion: reduced) ?? .neutral
        let shell = BubbleGlass(
            radius: radius * 1.12,
            born: bubble.born,
            floatPhase: bubble.floatPhase,
            active: phase == .active && !reduced && held == nil
        )
        let contact = shell
            .scaleEffect(x: membrane.axial, y: membrane.across)
            .rotationEffect(.radians(membrane.angle))
            .frame(width: radius * 2.28 + 8, height: radius * 2.28 + 8)
            .contentShape(Rectangle())
            .gesture(bubbleContact(bubble, size: size))
        let labeled = contact
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Bubble")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { pop(bubble.id, in: size) }
        return labeled
            .accessibilityAction(named: Text("Move left")) { nudge(bubble.id, dx: -0.12, dy: 0, size: size) }
            .accessibilityAction(named: Text("Move right")) { nudge(bubble.id, dx: 0.12, dy: 0, size: size) }
            .accessibilityAction(named: Text("Move up")) { nudge(bubble.id, dx: 0, dy: -0.13, size: size) }
            .accessibilityAction(named: Text("Move down")) { nudge(bubble.id, dx: 0, dy: 0.13, size: size) }
    }

    private func bubbleContact(_ bubble: Bubble, size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("bubble-garden"))
            .updating($contactActive) { _, active, _ in active = true }
            .onChanged { sample in
                guard phase == .active, target == nil || target == bubble.id else { return }
                follow(bubble, start: sample.startLocation, point: sample.location, size: size)
            }
            .onEnded { sample in
                guard target == bubble.id else { return }
                follow(bubble, start: sample.startLocation, point: sample.location, size: size)
                let moved = motion?.didDrag == true
                clearContact()
                if !moved { pop(bubble.id, in: size) }
            }
    }

    private func blow(in size: CGSize, aim: CGSize? = nil) {
        guard bubbles.count < BubbleGardenLayout.origins.count, phase == .active, !choosing, target == nil else { return }
        let index = sequence % kinds.count
        let occupied = bubbles.map(\.point)
        let point = aim.flatMap { BubbleGardenLayout.aimedSpawn($0, occupied: occupied, in: size) }
            ?? BubbleGardenLayout.spawn(sequence: sequence, occupied: occupied, in: size)
        let new = Bubble(
            kind: kinds[index],
            floatPhase: Double(sequence) * 1.17,
            point: clamped(point, size: size)
        )
        sequence += 1
        bubbles.append(new)
        feedback.blow(id: new.id)
    }

    private func pop(_ id: UUID, in size: CGSize) {
        guard phase == .active, !choosing, target == nil,
              let bubble = bubbles.first(where: { $0.id == id }), size.width > 0, size.height > 0 else { return }
        guard store.status != .protected else { report(false); return }
        let hasRoom = store.board.plot(for: scene).hasRoom
        if hasRoom {
            let anchor = BubbleGardenLayout.revealCenter(bubble.point, in: size)
            let variant = store.board.creations(for: scene).count % 3
            let saved = store.discover(scene: scene, kind: bubble.kind, variant: variant,
                                       x: Double(anchor.x / size.width),
                                       y: Double(anchor.y / size.height), id: id)
            guard saved else { report(false); return }
            if !reduced {
                freshReveals[id] = Date()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) {
                    freshReveals.removeValue(forKey: id)
                }
            }
        }
        // A full patch still allows a harmless pop without overwriting a creation.
        let overPond = BubbleGardenLayout.isOverPond(bubble.point, in: size)
        bubbles.removeAll { $0.id == id }
        feedback.pop(id: id)
        if overPond { BubbleGardenFeedback.playPondRipple() }
        if !reduced {
            let mark = PopMark(
                point: bubble.point,
                revealed: hasRoom ? bubble.kind : nil,
                pond: overPond,
                radius: BubbleGardenLayout.radius(size)
            )
            popMarks.append(mark)
            if popMarks.count > 8 { popMarks.removeFirst() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.68) {
                popMarks.removeAll { $0.id == mark.id }
            }
        }
    }

    private func move(_ id: UUID, to point: CGPoint, size: CGSize) {
        guard let index = bubbles.firstIndex(where: { $0.id == id }) else { return }
        bubbles[index].point = clamped(point, size: size)
    }

    private func nudge(_ id: UUID, dx: CGFloat, dy: CGFloat, size: CGSize) {
        guard target == nil, let p = bubbles.first(where: { $0.id == id })?.point else { return }
        let next = clamped(CGPoint(x: p.x + dx * size.width, y: p.y + dy * size.height), size: size)
        guard next != p else { return }
        move(id, to: next, size: size)
        feedback.move(contact: UUID())
    }

    private func clamped(_ point: CGPoint, size: CGSize) -> CGPoint {
        let r = BubbleGardenLayout.radius(size)
        return CGPoint(x: min(size.width - r, max(r, point.x)), y: min(size.height - r, max(r, point.y)))
    }

    private func follow(_ bubble: Bubble, start: CGPoint, point: CGPoint, size: CGSize) {
        if target == nil {
            target = bubble.id
            motion = BubbleGardenMotion(start: start, grabbedCenter: bubble.point)
        }
        guard var next = motion, let center = next.follow(point, in: CGRect(origin: .zero, size: size),
                                                         radius: BubbleGardenLayout.radius(size)) else { return }
        if next.didMove && motion?.didMove != true { feedback.move(contact: UUID()) }
        motion = next
        if next.didDrag { move(bubble.id, to: center, size: size) }
    }

    private func clearContact() {
        target = nil
        motion = nil
    }

    private func adapt(to size: CGSize) {
        clearContact()
        for index in bubbles.indices { bubbles[index].point = clamped(bubbles[index].point, size: size) }
    }

    private func report(_ saved: Bool) {
        PlayControlFeedback.history(saved: saved)
        if !saved && (store.status == .writeFailed || store.status == .protected) { saveNotice = true }
    }

    private func burst(_ mark: PopMark) -> some View {
        let span = max(180, mark.radius * 4.4)
        return TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            Canvas { ctx, size in
                let elapsed = max(0, timeline.date.timeIntervalSince(mark.when))
                let t = min(1, elapsed / 0.62)
                let ease = 1 - pow(1 - t, 2.4)
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                let baseR = mark.radius

                // 1. Distinct Pond Water Ripple VFX: 3 staggered concentric expanding water rings + splash crown
                if mark.pond && t < 1 {
                    for ringIdx in 0..<3 {
                        let delay = Double(ringIdx) * 0.13
                        let rt = min(1, max(0, (elapsed - delay) / 0.50))
                        guard rt > 0 && rt < 1 else { continue }
                        let rease = 1 - pow(1 - rt, 2.2)
                        let rx = baseR * (0.45 + 1.65 * rease)
                        let ry = rx * 0.34
                        let rippleY = center.y + baseR * 0.34
                        let oval = CGRect(x: center.x - rx, y: rippleY - ry, width: rx * 2, height: ry * 2)
                        let ringColor = ringIdx == 0 ? Color(hex: 0xEEFCFF) : (ringIdx == 1 ? Color(hex: 0xB8F0FA) : Color(hex: 0x8CDCE8))
                        ctx.stroke(Path(ellipseIn: oval), with: .color(ringColor.opacity(0.92 * (1 - rt))),
                                   lineWidth: CGFloat(3.4 - Double(ringIdx) * 0.6) * CGFloat(1 - rt * 0.65))
                    }
                    // Water crown splash droplets leaping out of pond
                    if t < 0.72 {
                        let st = t / 0.72
                        for i in 0..<6 {
                            let side = (Double(i) / 5.0 - 0.5) * 2.0
                            let dx = side * Double(baseR) * (0.42 + 0.72 * st)
                            let dy = -sin(st * Double.pi) * Double(baseR) * (0.55 + (i.isMultiple(of: 2) ? 0.25 : 0.08))
                            let dr = max(0, CGFloat(5.2 * (1 - st * 0.75)))
                            let pt = CGPoint(x: center.x + dx, y: center.y + baseR * 0.24 + dy)
                            ctx.fill(Path(ellipseIn: CGRect(x: pt.x - dr, y: pt.y - dr, width: dr * 2, height: dr * 2)),
                                     with: .color(Color(hex: 0xE6FAFF).opacity(0.92 * (1 - st))))
                        }
                    }
                }

                // 2. Crisp Iridescent Soap-Film Snap Rings
                if t < 0.76 {
                    let st = t / 0.76
                    let outerR = baseR * CGFloat(0.88 + 1.18 * ease)
                    let innerR = baseR * CGFloat(0.62 + 0.85 * ease)
                    let outerRect = CGRect(x: center.x - outerR, y: center.y - outerR, width: outerR * 2, height: outerR * 2)
                    let innerRect = CGRect(x: center.x - innerR, y: center.y - innerR, width: innerR * 2, height: innerR * 2)
                    ctx.stroke(Path(ellipseIn: outerRect),
                               with: .color(Color(hex: 0x9CE8F4).opacity(0.90 * (1 - st))),
                               lineWidth: CGFloat(4.2 * (1 - st)))
                    ctx.stroke(Path(ellipseIn: innerRect),
                               with: .color(Color(hex: 0xFAD0E2).opacity(0.82 * (1 - st))),
                               lineWidth: CGFloat(2.8 * (1 - st)))
                }

                // 3. 12 Shimmering Soap Mist Droplets + 4 Sparkle Stars
                let accent: Color
                switch mark.revealed {
                case .butterfly?, .ladybug?, .bunny?: accent = Color(hex: 0xF49A8E)
                case .daisy?, .tulip?, .sunflower?: accent = Color(hex: 0xFAD266)
                case nil: accent = Color(hex: 0x8CE2EC)
                }
                let droplets = 12
                for index in 0..<droplets {
                    let angle = Double(index) / Double(droplets) * Double.pi * 2 + 0.22
                    let speed = index.isMultiple(of: 2) ? 1.38 : 1.02
                    let dist = Double(baseR) * (0.68 + speed * ease)
                    let gravity = 14.0 * t * t
                    let px = center.x + cos(angle) * dist
                    let py = center.y + sin(angle) * dist + gravity
                    let r = max(0, CGFloat((index.isMultiple(of: 3) ? 6.2 : 4.2) * (1 - t * 0.88)))
                    let col: Color
                    switch index % 3 {
                    case 0: col = accent
                    case 1: col = Color(hex: 0xB8F2FA)
                    default: col = Theme.cream
                    }
                    ctx.fill(Path(ellipseIn: CGRect(x: px - r, y: py - r, width: r * 2, height: r * 2)),
                             with: .color(col.opacity(0.95 * (1 - t))))
                }
                for starIdx in 0..<4 {
                    let angle = Double(starIdx) * Double.pi * 0.5 + Double.pi * 0.25
                    let dist = Double(baseR) * (0.55 + 1.12 * ease)
                    let sx = center.x + cos(angle) * dist
                    let sy = center.y + sin(angle) * dist
                    let sr = max(0, CGFloat(8.5 * (1 - t)))
                    var star = Path()
                    star.move(to: CGPoint(x: sx, y: sy - sr))
                    star.addQuadCurve(to: CGPoint(x: sx + sr, y: sy), control: CGPoint(x: sx, y: sy))
                    star.addQuadCurve(to: CGPoint(x: sx, y: sy + sr), control: CGPoint(x: sx, y: sy))
                    star.addQuadCurve(to: CGPoint(x: sx - sr, y: sy), control: CGPoint(x: sx, y: sy))
                    star.addQuadCurve(to: CGPoint(x: sx, y: sy - sr), control: CGPoint(x: sx, y: sy))
                    ctx.fill(star, with: .color(Color(hex: 0xFFF2AA).opacity(0.92 * (1 - t))))
                }
            }
        }
        .frame(width: span, height: span)
    }
}

private struct BubbleGlass: View {
    let radius: CGFloat
    let born: Date
    let floatPhase: Double
    let active: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: !active)) { time in
            let elapsed = time.date.timeIntervalSince(born)
            let pose = BubbleGardenMotion.pose(elapsed: elapsed, reduceMotion: !active)
            let inflation = BubbleGardenMotion.inflation(elapsed: elapsed, reduceMotion: !active)
            let drift = BubbleGardenMotion.floatingOffset(elapsed: elapsed, phase: floatPhase, reduceMotion: !active)
            let iridescence = AngularGradient(
                gradient: Gradient(colors: [
                    Color(hex: 0x6FD4E6, alpha: 0.94),
                    Color(hex: 0xF9B8D2, alpha: 0.90),
                    Color(hex: 0xFCE58F, alpha: 0.88),
                    Color(hex: 0xA8C8F5, alpha: 0.92),
                    Color(hex: 0x8CEAD0, alpha: 0.90),
                    Color(hex: 0x6FD4E6, alpha: 0.94),
                ]),
                center: .center,
                angle: .degrees(elapsed * 26)
            )
            ZStack {
                Circle().fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            Color.white.opacity(0.18),
                            Color(hex: 0xC6F4FA, alpha: 0.32),
                            Color(hex: 0xFAD4E6, alpha: 0.44),
                            Color(hex: 0xA6DDF0, alpha: 0.50),
                        ]),
                        center: UnitPoint(x: 0.34, y: 0.30),
                        startRadius: radius * 0.06,
                        endRadius: radius
                    )
                )
                Circle().strokeBorder(iridescence, lineWidth: 4.0)
                Circle().strokeBorder(Color(hex: 0x5696A8, alpha: 0.58), lineWidth: 1.3)
                Circle().strokeBorder(Color.white.opacity(0.86), lineWidth: 1.6).padding(4.0)
                Capsule().fill(.white.opacity(0.96))
                    .frame(width: radius * 0.64, height: radius * 0.19)
                    .rotationEffect(.degrees(-42))
                    .offset(x: -radius * 0.34, y: -radius * 0.46)
                Circle().fill(.white.opacity(0.92))
                    .frame(width: radius * 0.16, height: radius * 0.16)
                    .offset(x: -radius * 0.56, y: -radius * 0.15)
                Ellipse().fill(Color(hex: 0xFFF3B8, alpha: 0.80))
                    .frame(width: radius * 0.34, height: radius * 0.18)
                    .rotationEffect(.degrees(-32))
                    .offset(x: radius * 0.42, y: radius * 0.44)
            }
            .frame(width: radius * 2, height: radius * 2)
            .scaleEffect(x: inflation * CGFloat(1 + pose.angleDegrees / 145),
                         y: inflation * CGFloat(1 - pose.angleDegrees / 145))
            .offset(drift)
        }
    }
}
