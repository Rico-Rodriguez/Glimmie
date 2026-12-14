import SwiftUI

/// Presentation math only. The scene owns persistent position and gesture state.
struct PuffyStickerMotion {
    enum Corner { case bottomLeading, bottomTrailing }
    enum Phase: Equatable { case seated, peeling, released }

    let progress: CGFloat
    let corner: Corner
    let reduceMotion: Bool

    init(progress: CGFloat, corner: Corner = .bottomTrailing, reduceMotion: Bool = false) {
        self.progress = Self.unit(progress)
        self.corner = corner
        self.reduceMotion = reduceMotion
    }

    var phase: Phase { progress <= 0 ? .seated : progress >= 1 ? .released : .peeling }

    /// A diagonal peel front crosses the whole tile. The previously uncovered
    /// material curls toward the hinge and stretches slightly near release.
    var reveal: CGFloat { progress * progress * (3 - 2 * progress) }
    var height: CGFloat { reduceMotion || phase != .peeling ? 0 : sin(.pi * progress) }
    var tension: CGFloat {
        guard !reduceMotion, phase == .peeling else { return 0 }
        let t = Self.unit((progress - 0.55) / 0.45)
        return 4 * t * (1 - t)
    }
    var direction: CGFloat { corner == .bottomLeading ? 1 : -1 }
    var lift: CGSize { CGSize(width: direction * 12 * height, height: -20 * height) }
    var hinge: UnitPoint {
        UnitPoint(x: corner == .bottomLeading ? reveal : 1 - reveal, y: 1 - reveal * 0.65)
    }

    static func landingScale(progress: CGFloat, reduceMotion: Bool) -> CGSize {
        let t = unit(progress)
        guard !reduceMotion else { return CGSize(width: 1, height: 1) }
        let wave = cos(t * .pi * 3) * pow(1 - t, 2)
        return CGSize(width: 1 + 0.13 * wave, height: 1 - 0.16 * wave)
    }

    private static func unit(_ v: CGFloat) -> CGFloat { v.isFinite ? min(1, max(0, v)) : 0 }
}

private struct PuffyPeelWindow: Shape {
    let reveal: CGFloat
    let corner: PuffyStickerMotion.Corner
    let lifted: Bool

    func path(in r: CGRect) -> Path {
        guard !r.isEmpty else { return Path() }
        // Clip a unit square with x + y >= 2 * (1 - reveal), or its complement.
        // Compute seam intersections once, so both faces share an exact edge.
        let f = 2 * (1 - reveal)
        let a = CGPoint(x: min(1, f), y: max(0, f - 1))
        let b = CGPoint(x: max(0, f - 1), y: min(1, f))
        let points: [CGPoint]
        if lifted {
            let tip = CGPoint(x: 1, y: 1)
            points = f >= 1 ? [a, tip, b] : [a, CGPoint(x: 1, y: 0), tip, CGPoint(x: 0, y: 1), b]
        } else {
            points = f >= 1 ? [.zero, CGPoint(x: 1, y: 0), a, b, CGPoint(x: 0, y: 1)] : [.zero, a, b]
        }
        func map(_ p: CGPoint) -> CGPoint {
            CGPoint(x: r.minX + r.width * (corner == .bottomLeading ? 1 - p.x : p.x),
                    y: r.minY + r.height * p.y)
        }
        var path = Path()
        path.move(to: map(points[0]))
        for p in points.dropFirst() { path.addLine(to: map(p)) }
        path.closeSubpath()
        return path
    }
}

/// Foreshorten only the surface normal to the crease. Every point along the
/// shared diagonal stays fixed so the curl never breaks off into a second piece.
private struct PuffyFold: GeometryEffect {
    let motion: PuffyStickerMotion

    func effectValue(size: CGSize) -> ProjectionTransform {
        let sign: CGFloat = motion.corner == .bottomTrailing ? 1 : -1
        let seam = 2 * (1 - motion.reveal) - (sign < 0 ? 1 : 0)
        let k = motion.height * 0.35 - motion.tension * 0.055
        let offset = size.width * seam * k
        return ProjectionTransform(CGAffineTransform(a: 1 - k, b: -sign * k,
                                                     c: -sign * k, d: 1 - k,
                                                     tx: sign * offset, ty: offset))
    }
}

/// Use the true sticker silhouette as the content. No backing shape is
/// introduced. Only the transient lifted face needs a second art pass.
struct PuffyStickerPeel<Content: View>: View {
    let motion: PuffyStickerMotion
    @ViewBuilder var content: () -> Content

    var body: some View {
        if motion.phase != .peeling || motion.reduceMotion {
            content()
        } else {
            let lifted = PuffyPeelWindow(reveal: motion.reveal, corner: motion.corner, lifted: true)
            let flat = PuffyPeelWindow(reveal: motion.reveal, corner: motion.corner, lifted: false)
            ZStack {
                content().clipShape(flat)
                content()
                    .overlay {
                        LinearGradient(colors: [.white, Color(red: 0.96, green: 0.85, blue: 0.72), .white],
                                       startPoint: .top, endPoint: .bottom)
                            .opacity(0.88 * Double(motion.height))
                            .mask { content() }
                    }
                    .clipShape(lifted)
                    .modifier(PuffyFold(motion: motion))
                    .shadow(color: Theme.ink.opacity(0.18), radius: 2 + 7 * motion.height,
                            x: -motion.direction * 3, y: 3 + 8 * motion.height)
            }
            .scaleEffect(x: 1 + 0.085 * motion.tension, y: 1 - 0.04 * motion.tension, anchor: motion.hinge)
        }
    }
}
