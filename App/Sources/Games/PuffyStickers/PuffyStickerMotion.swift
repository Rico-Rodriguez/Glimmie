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
    /// The back edge stays attached while the lip rolls toward the finger.
    /// Let go progressively so that the last strip stretches, then snaps free.
    func attachment(_ x: CGFloat) -> CGFloat {
        guard !reduceMotion, phase == .peeling else { return 0 }
        let behind = Self.unit((0.52 - 0.80 * reveal - x) / 0.36)
        return behind * (1 - Self.unit((progress - 0.55) / 0.40))
    }

    /// Coordinates along the outward normal to the edge under the finger.
    /// Flat backing, circular bend and the turned-over lip meet tangentially.
    func projected(_ x: CGFloat) -> CGFloat {
        let front = 0.52 - 0.80 * reveal
        let distance = x - front
        let angle = height * 2.68
        guard distance > 0, angle > 0.001 else { return x }
        let roll: CGFloat = 0.29
        let arc = min(distance, roll)
        return front + sin(angle * arc / roll) * roll / angle
            + max(0, distance - roll) * cos(angle)
    }

    static func landingScale(progress: CGFloat, reduceMotion: Bool) -> CGSize {
        let t = unit(progress)
        guard !reduceMotion else { return CGSize(width: 1, height: 1) }
        let wave = cos(t * .pi * 3) * pow(1 - t, 2)
        return CGSize(width: 1 + 0.13 * wave, height: 1 - 0.16 * wave)
    }

    private static func unit(_ v: CGFloat) -> CGFloat { v.isFinite ? min(1, max(0, v)) : 0 }
}

/// One resolved face and one resolved adhesive backing, sampled along a
/// cylinder in grip space. Reversed strips show the warm underside.
struct PuffyRoll: View {
    let key: String
    let progress: CGFloat
    let axis: Double
    let side: CGFloat
    let pull: CGSize

    var body: some View {
        Canvas { context, size in
            guard let face = context.resolveSymbol(id: 0), let back = context.resolveSymbol(id: 1) else { return }
            let motion = PuffyStickerMotion(progress: progress)
            let width = side * 1.44 / 22
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.rotate(by: .radians(axis))
            for i in 0..<22 {
                let u = CGFloat(i - 11) * width
                let attached = motion.attachment(u / side)
                let next = motion.attachment((u + width) / side)
                let a = motion.projected(u / side) * side - attached * pull.width
                let b = motion.projected((u + width) / side) * side - next * pull.width
                let slope = (b - a) / width
                guard abs(slope) > 0.002 else { continue }
                var strip = context
                let rect = CGRect(x: min(a, b) - 0.35, y: -side, width: abs(b - a) + 0.7, height: 2 * side)
                strip.clip(to: Path(rect))
                let shear = (attached - next) * pull.height / width
                strip.translateBy(x: a - slope * u, y: -attached * pull.height - shear * u)
                strip.concatenate(CGAffineTransform(a: slope, b: shear, c: 0, d: 1, tx: 0, ty: 0))
                strip.rotate(by: .radians(-axis))
                let light = slope < 0 ? -0.28 * (1 - abs(slope)) : 0.34 * (1 - slope)
                if abs(light) > 0.01 { strip.addFilter(.brightness(Double(light))) }
                strip.draw(slope < 0 ? back : face, at: .zero)
            }
        } symbols: {
            PuffyFace(key: key).frame(width: side, height: side).tag(0)
            PuffyFace(key: key, silhouette: true).frame(width: side, height: side).tag(1)
        }
        .frame(width: side * 1.6, height: side * 1.6)
    }
}

/// Only this overlay ticks during pickup. Finger coordinates are never
/// interpolated. Even a flick that skips across the thresholds gets a curl.
struct PuffyLift: View {
    let drag: PuffyContact
    let side: CGFloat
    let reduced: Bool
    @State private var limit: CGFloat = 0.17

    var body: some View {
        let p = min(drag.peel, limit)
        let motion = PuffyStickerMotion(progress: p, reduceMotion: reduced)
        let key = PuffyStickerArt.catalog(drag.page.rawValue)[drag.id]
        let extent = CGFloat(drag.scale)
        let rise = reduced ? 0 : p * side * 0.16
        let normal = drag.edgeAngle - drag.rotation * .pi / 180
        ZStack {
            if !reduced && motion.tension > 0 {
                // Two short shrinking adhesive bridges on the trailing edge.
                ForEach(0..<2, id: \.self) { index in
                    let angle = drag.edgeAngle + (index == 0 ? 0.26 : -0.22)
                    let r = side * extent * 0.32
                    let distance = min(side * 0.35, hypot(drag.translation.width, drag.translation.height))
                    Capsule().fill(Theme.cream.opacity(0.88))
                        .frame(width: distance + 4, height: 1.5 + 4 * motion.tension)
                        .rotationEffect(.radians(drag.edgeAngle))
                        .position(x: drag.point.x - cos(angle) * (r + distance / 2),
                                  y: drag.point.y - sin(angle) * (r + distance / 2))
                        .opacity(Double(motion.tension))
                }
            }
            Group {
                if reduced || p >= 1 {
                    PuffyFace(key: key).equatable().frame(width: side, height: side)
                } else {
                    PuffyRoll(key: key, progress: p, axis: normal, side: side, pull: drag.localPull(side: side))
                }
            }
            .rotationEffect(.degrees(drag.rotation))
            .scaleEffect(x: extent * (1 + 0.14 * motion.tension), y: extent * (1 - 0.06 * motion.tension))
            .shadow(color: Theme.ink.opacity(0.36), radius: 2 + rise * 0.60, x: rise * 0.2, y: 3 + rise)
            .position(drag.point)
        }
        .task {
            guard !reduced else { return }
            let start = ProcessInfo.processInfo.systemUptime
            while limit < 1 {
                try? await Task.sleep(nanoseconds: 12_000_000)
                guard !Task.isCancelled else { return }
                limit = min(1, 0.17 + CGFloat(ProcessInfo.processInfo.systemUptime - start) / 0.135)
            }
        }
    }
}

struct PuffyGlints: View {
    let side: CGFloat
    @State private var spread = false
    var body: some View {
        ZStack {
            Circle().stroke(Theme.cream.opacity(spread ? 0 : 0.86), lineWidth: spread ? 0.5 : 3)
                .frame(width: side, height: side)
                .scaleEffect(spread ? 1.36 : 0.54)
            ForEach(0..<9, id: \.self) { index in
                let angle = Double(index) * 2 * .pi / 9 + 0.18
                let radius = side * (spread ? (index.isMultiple(of: 2) ? 0.92 : 0.71) : 0.29)
                let size = side * (index.isMultiple(of: 3) ? 0.27 : 0.16)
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
        .onAppear { withAnimation(.easeOut(duration: 0.49)) { spread = true } }
    }
}
