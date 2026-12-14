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
    @State private var popMark: PopMark?
    @State private var feedback = BubbleGardenFeedback()
    @State private var saveNotice = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduced

    private struct Bubble: Identifiable {
        let id = UUID()
        let kind: BubbleGardenKind
        let born = Date()
        var point: CGPoint
    }

    private struct PopMark: Identifiable {
        let id = UUID()
        let point: CGPoint
        let when = Date()
        let revealed: BubbleGardenKind?
        let pond: Bool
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
        .onChange(of: phase) { next in if next != .active { clearContact(); popMark = nil } }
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
            popMark = nil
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
                    .frame(width: 38, height: 38)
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
            if let mark = popMark, !reduced {
                burst(mark).position(mark.point).allowsHitTesting(false).accessibilityHidden(true)
            }
        }
        .frame(width: size.width, height: size.height)
        .clipped()
        .coordinateSpace(name: "bubble-garden")
    }

    private func creations(size: CGSize) -> some View {
        let planted = store.board.creations(for: scene)
        let side = BubbleGardenLayout.radius(size) * 1.75
        return Canvas { ctx, _ in
            for item in planted {
                let saved = BubbleGardenLayout.point(CGPoint(x: item.x, y: item.y), in: size)
                let center = BubbleGardenLayout.revealCenter(saved, in: size)
                let r = CGRect(x: center.x - side / 2, y: center.y - side * 0.80, width: side, height: side)
                let shadow = Path(ellipseIn: CGRect(x: center.x - side * 0.29, y: r.maxY - side * 0.14,
                                                     width: side * 0.58, height: side * 0.16))
                ctx.fill(shadow, with: .color(Color(hex: 0x47634A).opacity(0.22)))
                if !BubbleGardenRasterArt.drawReveal(item.kind.rawValue, variant: item.variant, in: r, ctx: ctx) {
                    BubbleGardenArt.drawReveal(item.artID, in: r, ctx: ctx)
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
        let shell = BubbleGlass(radius: radius, born: bubble.born, active: phase == .active && !reduced && held == nil)
        let contact = shell
            .scaleEffect(x: membrane.axial, y: membrane.across)
            .rotationEffect(.radians(membrane.angle))
            .frame(width: radius * 2 + 6, height: radius * 2 + 6)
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
        let new = Bubble(kind: kinds[index], point: clamped(point, size: size))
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
        }
        // A full patch still allows a harmless pop without overwriting a creation.
        bubbles.removeAll { $0.id == id }
        feedback.pop(id: id)
        if !reduced {
            let mark = PopMark(point: bubble.point, revealed: hasRoom ? bubble.kind : nil,
                               pond: BubbleGardenLayout.isOverPond(bubble.point, in: size))
            popMark = mark
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                if popMark?.id == mark.id { popMark = nil }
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
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            Canvas { ctx, size in
                let t = min(1, max(0, timeline.date.timeIntervalSince(mark.when) / 0.42))
                let center = CGPoint(x: size.width / 2, y: size.height / 2)
                if mark.pond && t < 1 {
                    let spread = 18 + 23 * t
                    let ripple = CGRect(x: center.x - spread, y: center.y + 12 - spread * 0.30,
                                        width: spread * 2, height: spread * 0.60)
                    ctx.stroke(Path(ellipseIn: ripple), with: .color(Color(hex: 0xD8F6E8)),
                               lineWidth: 2.2 * (1 - t))
                }
                let radius = 17 + 24 * t
                let rim = CGRect(x: center.x - radius, y: center.y - radius,
                                 width: radius * 2, height: radius * 2)
                ctx.stroke(Path(ellipseIn: rim), with: .color(Theme.cream), lineWidth: 2.4 * (1 - t))
                let accent: Color
                switch mark.revealed {
                case .butterfly?, .ladybug?, .bunny?: accent = Color(hex: 0xEF9E96)
                case .daisy?, .tulip?, .sunflower?: accent = Color(hex: 0xF5CE72)
                case nil: accent = Color(hex: 0x97D8DB)
                }
                for index in 0..<5 {
                    let angle = Double(index) / 5 * Double.pi * 2
                    let r = max(0, 3.4 * (1 - t))
                    let p = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
                    ctx.fill(Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2)),
                             with: .color(index.isMultiple(of: 2) ? accent : Theme.cream))
                }
            }
        }
        .frame(width: 96, height: 96)
    }
}

private struct BubbleGlass: View {
    let radius: CGFloat
    let born: Date
    let active: Bool
    @State private var settled = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: !active || settled)) { time in
            let elapsed = time.date.timeIntervalSince(born)
            let pose = BubbleGardenMotion.pose(elapsed: elapsed, reduceMotion: !active || settled)
            let inflation = BubbleGardenMotion.inflation(elapsed: elapsed, reduceMotion: !active || settled)
            let iridescence = AngularGradient(
                gradient: Gradient(colors: [
                    Color(hex: 0x7EC8D6, alpha: 0.88),
                    Color(hex: 0xF5BDD0, alpha: 0.85),
                    Color(hex: 0xFAE29A, alpha: 0.84),
                    Color(hex: 0xB8C4EE, alpha: 0.86),
                    Color(hex: 0x7EC8D6, alpha: 0.88),
                ]),
                center: .center,
                angle: .degrees(elapsed * 22)
            )
            ZStack {
                Circle().fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            Color.white.opacity(0.14),
                            Color(hex: 0xD4F2F6, alpha: 0.34),
                            Color(hex: 0xF8D9E6, alpha: 0.42),
                        ]),
                        center: UnitPoint(x: 0.34, y: 0.30),
                        startRadius: radius * 0.08,
                        endRadius: radius
                    )
                )
                Circle().strokeBorder(iridescence, lineWidth: 3.2)
                Circle().strokeBorder(Color(hex: 0x62A2B0, alpha: 0.65), lineWidth: 1.2)
                Circle().strokeBorder(Theme.cream.opacity(0.88), lineWidth: 1.4).padding(3.5)
                Capsule().fill(.white.opacity(0.95))
                    .frame(width: radius * 0.62, height: radius * 0.17)
                    .rotationEffect(.degrees(-42))
                    .offset(x: -radius * 0.35, y: -radius * 0.47)
                Circle().fill(.white.opacity(0.88))
                    .frame(width: radius * 0.14, height: radius * 0.14)
                    .offset(x: -radius * 0.56, y: -radius * 0.16)
                Circle().fill(Color(hex: 0xFFF2BE, alpha: 0.82))
                    .frame(width: radius * 0.22, height: radius * 0.22)
                    .offset(x: radius * 0.46, y: radius * 0.40)
            }
            .frame(width: radius * 2, height: radius * 2)
            .scaleEffect(x: inflation * CGFloat(1 + pose.angleDegrees / 155),
                         y: inflation * CGFloat(1 - pose.angleDegrees / 155))
        }
        .task {
            try? await Task.sleep(nanoseconds: 1_250_000_000)
            if !Task.isCancelled { settled = true }
        }
    }
}
