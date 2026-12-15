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
        return CGSize(width: 1 + 0.16 * wave, height: 1 - 0.175 * wave)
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
/// cylinder in grip space. Reversed strips show the warm glossy pearl-cream underside,
/// split board shadows separate beneath lifted edges, and the rolling crest gleams.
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
                  let face = context.resolveSymbol(id: 0),
                  let back = context.resolveSymbol(id: 1),
                  let shadowMask = context.resolveSymbol(id: 2) else { return }
            let motion = PuffyStickerMotion(progress: progress)
            let strips = PuffyPeelProfile.strips(motion: motion, grip: grip, pull: pull, side: side)
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.rotate(by: .radians(axis))

            // Pass 1: Per-strip dynamic cast shadow on the sheet/board beneath lifted vinyl
            for s in strips {
                let u = s.u0 * side
                let width = (s.u1 - s.u0) * side
                let a = s.x0 * side
                let b = s.x1 * side
                let liftY = -s.zHeight * side * 0.14
                var shadowCtx = context
                let rect = CGRect(
                    x: min(a, b) + s.shadowOffsetX - s.shadowBlur * 0.35,
                    y: -side + s.shadowOffsetY + liftY,
                    width: abs(b - a) + s.shadowBlur * 0.7 + 0.8,
                    height: 2 * side + s.shadowBlur
                )
                shadowCtx.clip(to: Path(rect))
                let shear = (s.y1 - s.y0) * side / width
                shadowCtx.translateBy(
                    x: a - s.slope * u + s.shadowOffsetX,
                    y: s.y0 * side - shear * u + s.shadowOffsetY
                )
                shadowCtx.concatenate(CGAffineTransform(a: s.slope, b: shear, c: 0, d: 1, tx: 0, ty: 0))
                shadowCtx.rotate(by: .radians(-axis))
                shadowCtx.opacity = s.shadowAlpha
                shadowCtx.draw(shadowMask, at: .zero)
            }

            // Pass 2: 3D curling vinyl face, crease occlusion, bright crest specular & pearl underside
            for s in strips {
                let u = s.u0 * side
                let width = (s.u1 - s.u0) * side
                let a = s.x0 * side
                let b = s.x1 * side
                let liftY = -s.zHeight * side * 0.20
                var strip = context
                let rect = CGRect(x: min(a, b) - 0.45, y: -side + liftY, width: abs(b - a) + 0.9, height: 2 * side)
                strip.clip(to: Path(rect))
                let shear = (s.y1 - s.y0) * side / width
                strip.translateBy(x: a - s.slope * u, y: s.y0 * side - shear * u + liftY)
                strip.concatenate(CGAffineTransform(a: s.slope, b: shear, c: 0, d: s.scaleY, tx: 0, ty: 0))
                strip.rotate(by: .radians(-axis))
                if s.isBackface {
                    let light = 0.08 + 0.14 * min(1, abs(s.slope))
                    strip.addFilter(.brightness(Double(light)))
                    strip.draw(back, at: .zero)
                } else {
                    let light = Double(0.40 * s.ridgeSpecular - s.creaseOcclusion * 0.62)
                    if abs(light) > 0.01 { strip.addFilter(.brightness(light)) }
                    strip.draw(face, at: .zero)
                }
            }

            // Crisp 3D puffy foam rim edge along the lifted fold turnover
            if let crest = strips.first(where: { $0.isBackface }) ?? strips.last(where: { $0.ridgeSpecular > 0.45 }) {
                let cx = max(crest.x0, crest.x1) * side
                let liftY = -crest.zHeight * side * 0.20
                let rimRect = CGRect(x: cx - 1.6, y: -side * 0.42 + liftY, width: 3.2, height: side * 0.84)
                context.fill(
                    Path(roundedRect: rimRect, cornerRadius: 1.6),
                    with: .color(Color.white.opacity(0.68 * Double(sin(.pi * progress))))
                )
            }
        } symbols: {
            PuffyFace(key: key, art: art).frame(width: side, height: side).tag(0)
            PuffyFace(key: key, art: art, adhesiveBack: true).frame(width: side, height: side).tag(1)
            PuffyFace(key: key, silhouette: true, art: art).frame(width: side, height: side).tag(2)
        }
        .frame(width: side * 1.68, height: side * 1.68)
    }
}

/// Renders 5 tapered, glistening hourglass adhesive strands stretching between
/// the sheet/board slot and the trailing edge of a peeling puffy sticker.
struct PuffyStickyStrandsView: View {
    let strands: [PuffyStickyStrand]

    var body: some View {
        Canvas { ctx, _ in
            for strand in strands {
                let dx = strand.tipX - strand.anchorX
                let dy = strand.tipY - strand.anchorY
                let len = hypot(dx, dy)
                guard len > 1 else { continue }
                let ux = dx / len, uy = dy / len
                let nx = -uy, ny = ux
                let endW = max(1.6, strand.endRadius * 1.15)
                let midW = max(0.8, strand.midThickness * 0.55)
                let midX = (strand.anchorX + strand.tipX) * 0.5
                let midY = (strand.anchorY + strand.tipY) * 0.5

                let bodyPath = Path { p in
                    p.move(to: CGPoint(x: strand.anchorX + nx * endW, y: strand.anchorY + ny * endW))
                    p.addQuadCurve(
                        to: CGPoint(x: strand.tipX + nx * endW * 0.85, y: strand.tipY + ny * endW * 0.85),
                        control: CGPoint(x: midX + nx * midW, y: midY + ny * midW)
                    )
                    p.addLine(to: CGPoint(x: strand.tipX - nx * endW * 0.85, y: strand.tipY - ny * endW * 0.85))
                    p.addQuadCurve(
                        to: CGPoint(x: strand.anchorX - nx * endW, y: strand.anchorY - ny * endW),
                        control: CGPoint(x: midX - nx * midW, y: midY - ny * midW)
                    )
                    p.closeSubpath()
                }
                ctx.fill(bodyPath, with: .color(Color(hex: 0xFFFDF7).opacity(strand.opacity * 0.86)))

                var sheen = Path()
                sheen.move(to: CGPoint(x: strand.anchorX, y: strand.anchorY))
                sheen.addLine(to: CGPoint(x: strand.tipX, y: strand.tipY))
                ctx.stroke(
                    sheen,
                    with: .color(.white.opacity(min(1, strand.opacity * 0.92))),
                    style: StrokeStyle(lineWidth: max(0.9, midW * 0.8), lineCap: .round)
                )

                let dotR = strand.endRadius
                ctx.fill(
                    Path(ellipseIn: CGRect(x: strand.anchorX - dotR, y: strand.anchorY - dotR, width: dotR * 2, height: dotR * 2)),
                    with: .color(Color(hex: 0xFFF9EE).opacity(strand.opacity * 0.90))
                )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The same displacement drives both the rendered crease and release cue.
/// A skipped UIKit sample must not leave an already detached face curling.
struct PuffyLift: View {
    let drag: PuffyContact
    let side: CGFloat
    let reduced: Bool
    let art: UIImage?
    var velocity: CGSize = .zero
    var secondsSinceDetach: Double = 0

    var body: some View {
        let p = drag.peel
        let motion = PuffyStickerMotion(progress: p, reduceMotion: reduced)
        let key = PuffyStickerArt.catalog(drag.page.rawValue)[drag.id]
        let extent = CGFloat(drag.scale)
        let pull = drag.localPull(side: side)
        let grip = min(0.48, hypot(drag.grip.width, drag.grip.height) / side / (extent / (1 + drag.expansion)))
        let normal = drag.edgeAngle - drag.rotation * .pi / 180
        let carry = PuffyCarryDynamics.evaluate(
            peel: p,
            velocity: velocity,
            secondsSinceDetach: secondsSinceDetach,
            reduceMotion: reduced
        )
        let stretch = PuffyPeelProfile.stretchScale(motion: motion)
        let strands = PuffyPeelProfile.stickyStrands(
            motion: motion,
            center: drag.point,
            side: side,
            scale: extent,
            axis: drag.edgeAngle,
            pull: drag.translation
        )
        let rise = reduced ? 0 : (p >= 1 ? carry.altitude : min(14, p * side * extent * 0.11))
        let sh = PuffyPeelProfile.dynamicShadow(rise: rise, side: side * extent, pressing: false)
        ZStack {
            if !strands.isEmpty {
                PuffyStickyStrandsView(strands: strands)
            }
            Group {
                if reduced || p >= 1 {
                    PuffyFace(key: key, art: art, glossShift: carry.glossShift).equatable()
                        .frame(width: side, height: side)
                        .scaleEffect(x: carry.recoilScale.width, y: carry.recoilScale.height)
                } else {
                    PuffyRoll(
                        key: key,
                        art: art,
                        progress: p,
                        axis: normal,
                        side: side,
                        pull: CGSize(width: pull.width / side, height: pull.height / side),
                        grip: grip
                    )
                    .rotationEffect(.radians(-normal))
                    .scaleEffect(x: stretch.width, y: stretch.height)
                    .rotationEffect(.radians(normal))
                }
            }
            .rotationEffect(.degrees(drag.rotation + carry.tiltDegrees))
            .scaleEffect(extent)
            .shadow(color: Theme.ink.opacity(sh.opacity), radius: sh.radius, x: sh.dx, y: sh.dy)
            .position(x: drag.point.x, y: drag.point.y - rise * 0.35)
        }
    }
}

struct PuffyGlints: View {
    let side: CGFloat
    @State private var spread = false

    var body: some View {
        ZStack {
            // Soft air-cushion squash puff ring radiating out from sticker edge
            Circle()
                .strokeBorder(
                    Color(hex: 0xFFFDF5).opacity(spread ? 0 : 0.72),
                    lineWidth: spread ? 1.5 : max(3.5, side * 0.055)
                )
                .frame(width: side * (spread ? 1.38 : 0.72), height: side * (spread ? 1.38 : 0.72))

            // Brief glossy dome compression flare
            Circle()
                .fill(Color.white.opacity(spread ? 0 : 0.42))
                .frame(width: side * 0.44, height: side * 0.24)
                .offset(x: -side * 0.12, y: -side * 0.16)
                .blur(radius: 4)

            // 6 joyful storybook sparkle glints
            ForEach(0..<6, id: \.self) { index in
                let angle = Double(index) * 2 * .pi / 6 + 0.18
                let radius = side * (spread ? (index.isMultiple(of: 2) ? 0.72 : 0.62) : 0.34)
                let size = min(22, side * (index.isMultiple(of: 2) ? 0.17 : 0.12))
                Twinkle().fill(index.isMultiple(of: 2) ? Theme.lemon : Theme.cream)
                    .overlay(Twinkle().stroke(Color.white, lineWidth: 1.4))
                    .frame(width: size, height: size)
                    .scaleEffect(spread ? 0.01 : 1)
                    .rotationEffect(.degrees(spread ? 48 : -14))
                    .offset(x: cos(angle) * radius, y: sin(angle) * radius)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { withAnimation(.easeOut(duration: 0.36)) { spread = true } }
    }
}
