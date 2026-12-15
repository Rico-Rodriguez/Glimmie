import SwiftUI

/// Presentation math only. The scene owns persistent position and gesture state.
struct PuffyStickerMotion {
    enum Phase: Equatable { case seated, peeling, released }

    let progress: CGFloat
    let reduceMotion: Bool

    init(progress: CGFloat, reduceMotion: Bool = false) {
        self.progress = Self.unit(progress)
        self.reduceMotion = reduceMotion
    }

    var phase: Phase { progress <= 0 ? .seated : progress >= 1 ? .released : .peeling }

    /// Travel of the crease from the grabbed edge across the die cut.
    var reveal: CGFloat { progress * progress * (3 - 2 * progress) }
    var height: CGFloat { reduceMotion || phase != .peeling ? 0 : sin(.pi * progress) }
    var tension: CGFloat {
        guard !reduceMotion, phase == .peeling else { return 0 }
        let t = Self.unit((progress - 0.55) / 0.45)
        return 4 * t * (1 - t)
    }
    private var front: CGFloat { 0.48 - 0.68 * reveal }
    private var angle: CGFloat { height * 2.36 }
    private let roll: CGFloat = 0.21
    private static let regularStripEdges: [CGFloat] = (0...22).map { -0.72 + CGFloat($0) * 1.44 / 22 }

    /// No one strip should cross a crease or the reversal of the rolled lip.
    /// Its slope picks the visible face, so the turning point must be a vertex
    /// (a fixed-width strip could straddle it and hide the adhesive side).
    func stripEdges() -> [CGFloat] {
        guard angle > 0.001 else { return Self.regularStripEdges }
        var edges = Self.regularStripEdges
        var features = [front, front + roll]
        if angle > .pi / 2 { features.append(front + roll * (.pi / 2) / angle) }
        for edge in features where (-0.72...0.72).contains(edge) {
            edges.removeAll { abs($0 - edge) < 0.0001 && abs($0) < 0.7199 }
            edges.append(edge)
        }
        return edges.sorted()
    }

    /// The back edge stays attached while the lip rolls toward the finger.
    /// Let go progressively so that the last strip stretches, then snaps free.
    func attachment(_ x: CGFloat) -> CGFloat {
        guard !reduceMotion, phase == .peeling else { return 0 }
        let behind = Self.unit((front - x) / 0.38)
        return behind * (1 - Self.unit((progress - 0.55) / 0.40))
    }

    /// Coordinates along the outward normal to the edge under the finger.
    /// Flat backing, circular bend and the turned-over lip meet tangentially.
    func projected(_ x: CGFloat) -> CGFloat {
        let distance = x - front
        guard distance > 0, angle > 0.001 else { return x }
        let arc = min(distance, roll)
        return front + sin(angle * arc / roll) * roll / angle
            + max(0, distance - roll) * cos(angle)
    }

    /// When the grabbed edge turns over, the crest replaces the hidden tip
    /// under the finger. Leave the stuck part still. Units are sticker sides.
    func surface(_ x: CGFloat, grip: CGFloat, pull: CGSize) -> CGPoint {
        let pinned = attachment(x)
        let crest = angle > .pi / 2 ? front + roll / angle : projected(grip)
        let shift = max(0, grip - crest)
        let stretch = tension * max(0, grip - x) * 0.10
        let along = projected(x) + (1 - pinned) * (shift - stretch) - pinned * pull.width
        return CGPoint(x: along, y: -pinned * pull.height)
    }

    static func landingScale(progress: CGFloat, reduceMotion: Bool) -> CGSize {
        let t = unit(progress)
        guard !reduceMotion else { return CGSize(width: 1, height: 1) }
        let wave = cos(t * .pi * 3) * pow(1 - t, 2)
        return CGSize(width: 1 + 0.13 * wave, height: 1 - 0.16 * wave)
    }

    private static func unit(_ v: CGFloat) -> CGFloat { v.isFinite ? min(1, max(0, v)) : 0 }
}

/// A tap has no finger travel. Give it a brief automatic peel, unless a
/// physical lift already happened. A drag always uses its own contact timing.
struct PuffyLanding {
    let peelDuration: TimeInterval
    let travelDuration: TimeInterval
    var departure: TimeInterval { peelDuration + 0.016 }
    var impact: TimeInterval { travelDuration > 0 ? departure + travelDuration : 0 }

    init(automatic: Bool, distance: CGFloat, side: CGFloat, reduced: Bool) {
        peelDuration = automatic && !reduced ? 0.135 : 0
        if reduced { travelDuration = 0 }
        else if automatic { travelDuration = 0.21 }
        else if distance.isFinite && distance > 2 {
            let span = side.isFinite ? max(3, side * 0.85) : 3
            travelDuration = 0.08 + 0.13 * Double(min(1, distance / span))
        } else { travelDuration = 0 }
    }
}

/// One resolved face and one resolved adhesive backing, sampled along a
/// cylinder in grip space. Reversed strips show the warm underside.
struct PuffyRoll: View, Animatable {
    let key: String
    let art: UIImage?
    var progress: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    let axis: Double
    let side: CGFloat
    let pull: CGSize
    let grip: CGFloat

    var body: some View {
        Canvas { context, size in
            guard side.isFinite, side > 0,
                  let face = context.resolveSymbol(id: 0), let back = context.resolveSymbol(id: 1) else { return }
            let motion = PuffyStickerMotion(progress: progress)
            let edges = motion.stripEdges()
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.rotate(by: .radians(axis))
            for (left, right) in zip(edges, edges.dropFirst()) {
                let u = left * side
                let width = (right - left) * side
                guard width > 0.0001 else { continue }
                let start = motion.surface(left, grip: grip, pull: pull)
                let end = motion.surface(right, grip: grip, pull: pull)
                let a = start.x * side, b = end.x * side
                let slope = (b - a) / width
                guard abs(slope) > 0.002 else { continue }
                var strip = context
                let rect = CGRect(x: min(a, b) - 0.35, y: -side, width: abs(b - a) + 0.7, height: 2 * side)
                strip.clip(to: Path(rect))
                let shear = (end.y - start.y) * side / width
                strip.translateBy(x: a - slope * u, y: start.y * side - shear * u)
                strip.concatenate(CGAffineTransform(a: slope, b: shear, c: 0, d: 1, tx: 0, ty: 0))
                strip.rotate(by: .radians(-axis))
                let creaseGlow = slope >= 0 ? max(0, 1 - slope) : 0
                let light: CGFloat
                if slope < 0 {
                    // Bright glossy pearl-vinyl adhesive underside with soft shadow near the fold
                    light = 0.24 + 0.16 * abs(slope)
                } else if creaseGlow > 0.35 {
                    // Gleaming studio specular highlight right along the curved vinyl bend ridge
                    light = 0.42 * creaseGlow
                } else {
                    light = max(-0.08, 0.24 * creaseGlow)
                }
                if abs(light) > 0.01 { strip.addFilter(.brightness(Double(light))) }
                strip.draw(slope < 0 ? back : face, at: .zero)
            }
        } symbols: {
            PuffyFace(key: key, art: art).frame(width: side, height: side).tag(0)
            PuffyFace(key: key, silhouette: true, art: art).frame(width: side, height: side).tag(1)
        }
        .frame(width: side * 1.6, height: side * 1.6)
    }
}

/// The same displacement drives both the rendered crease and release cue.
/// A skipped UIKit sample must not leave an already detached face curling.
struct PuffyLift: View {
    let drag: PuffyContact
    let side: CGFloat
    let reduced: Bool
    let art: UIImage?

    var body: some View {
        let p = drag.peel
        let motion = PuffyStickerMotion(progress: p, reduceMotion: reduced)
        let key = PuffyStickerArt.catalog(drag.page.rawValue)[drag.id]
        let extent = CGFloat(drag.scale)
        let rise = reduced ? 0 : min(18, p * side * extent * 0.13)
        let pull = drag.localPull(side: side)
        let grip = min(0.48, hypot(drag.grip.width, drag.grip.height) / side / (extent / (1 + drag.expansion)))
        let normal = drag.edgeAngle - drag.rotation * .pi / 180
        ZStack {
            if !reduced && motion.tension > 0 {
                // Two short shrinking adhesive bridges on the trailing edge.
                ForEach(0..<2, id: \.self) { index in
                    let delta = drag.translation
                    let angle = atan2(delta.height, delta.width)
                    let r = side * extent * 0.31
                    let distance = min(side * 0.29, hypot(delta.width, delta.height))
                    let gap = side * extent * (index == 0 ? 0.08 : -0.08)
                    let dx = cos(angle) * (r + distance / 2) - sin(angle) * gap
                    let dy = sin(angle) * (r + distance / 2) + cos(angle) * gap
                    Capsule().fill(Theme.cream.opacity(0.84))
                        .frame(width: distance + 4, height: 1 + 2.5 * motion.tension)
                        .rotationEffect(.radians(Double(angle)))
                        .position(x: drag.point.x - dx, y: drag.point.y - dy)
                        .opacity(Double(motion.tension))
                }
            }
            Group {
                if reduced || p >= 1 {
                    PuffyFace(key: key, art: art).equatable().frame(width: side, height: side)
                } else {
                    PuffyRoll(key: key, art: art, progress: p, axis: normal, side: side,
                              pull: CGSize(width: pull.width / side, height: pull.height / side), grip: grip)
                }
            }
            .rotationEffect(.degrees(drag.rotation))
            .scaleEffect(extent)
            .shadow(color: Theme.ink.opacity(0.36), radius: 2 + rise * 0.60, x: rise * 0.2, y: 3 + rise)
            .position(drag.point)
        }
    }
}

struct PuffyGlints: View {
    let side: CGFloat
    @State private var spread = false
    var body: some View {
        ZStack {
            ForEach(0..<5, id: \.self) { index in
                let angle = Double(index) * 2 * .pi / 5 + 0.18
                let radius = side * (spread ? (index.isMultiple(of: 2) ? 0.68 : 0.60) : 0.34)
                let size = min(22, side * (index.isMultiple(of: 3) ? 0.17 : 0.11))
                Twinkle().fill(index.isMultiple(of: 2) ? Theme.lemon : Theme.cream)
                    .overlay(Twinkle().stroke(Color.white, lineWidth: 1.3))
                    .frame(width: size, height: size)
                    .scaleEffect(spread ? 0.01 : 1)
                    .rotationEffect(.degrees(spread ? 42 : -12))
                    .offset(x: cos(angle) * radius, y: sin(angle) * radius)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { withAnimation(.easeOut(duration: 0.35)) { spread = true } }
    }
}
