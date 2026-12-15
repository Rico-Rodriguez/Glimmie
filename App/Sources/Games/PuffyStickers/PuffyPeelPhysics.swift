import CoreGraphics
import Foundation

/// One strip slice of a curling puffy vinyl sticker in grip space.
/// `slope < 0` flips cleanly onto the tacky pearl-cream adhesive underside while
/// keeping stuck trailing strips (`zHeight == 0`) flush on the backing sheet.
struct PuffyCurlStrip: Equatable {
    let u0: CGFloat
    let u1: CGFloat
    let x0: CGFloat
    let x1: CGFloat
    let y0: CGFloat
    let y1: CGFloat
    let zHeight: CGFloat
    let slope: CGFloat
    let isBackface: Bool
    let creaseOcclusion: CGFloat
    let ridgeSpecular: CGFloat
    let shadowOffsetX: CGFloat
    let shadowOffsetY: CGFloat
    let shadowAlpha: Double
    let shadowBlur: CGFloat
    let scaleY: CGFloat
}

/// One glistening hourglass-tapered adhesive strand stretching between the backing
/// die-cut slot and the trailing edge of a peeling puffy sticker.
struct PuffyStickyStrand: Equatable {
    let anchorX: CGFloat
    let anchorY: CGFloat
    let tipX: CGFloat
    let tipY: CGFloat
    let midThickness: CGFloat
    let endRadius: CGFloat
    let opacity: Double
}

/// Live elevated carry dynamics after a sticker pops free of the backing sheet.
struct PuffyCarryDynamics: Equatable {
    var altitude: CGFloat = 0
    var tiltDegrees: Double = 0
    var glossShift: CGSize = .zero
    var recoilScale: CGSize = CGSize(width: 1, height: 1)

    static func evaluate(
        peel: CGFloat,
        velocity: CGSize,
        secondsSinceDetach: Double,
        reduceMotion: Bool
    ) -> PuffyCarryDynamics {
        guard !reduceMotion else {
            return PuffyCarryDynamics(
                altitude: 0,
                tiltDegrees: 0,
                glossShift: .zero,
                recoilScale: CGSize(width: 1, height: 1)
            )
        }
        let p = peel.isFinite ? min(1, max(0, peel)) : 0
        let vx = velocity.width.isFinite ? Double(velocity.width) : 0
        let vy = velocity.height.isFinite ? Double(velocity.height) : 0
        let dt = secondsSinceDetach.isFinite ? max(0, secondsSinceDetach) : 0

        let detachMix = max(0, min(1, (p - 0.72) / 0.28))
        let altitude: CGFloat = p >= 1
            ? CGFloat(11.5 + 4.5 * min(1.0, dt / 0.10))
            : CGFloat(11.5 * detachMix)

        let rawTilt = max(-9.0, min(9.0, -vx * 0.011)) * Double(p >= 1 ? 1 : detachMix)
        let gx = CGFloat(max(-0.28, min(0.28, vx * 0.00024)))
        let gy = CGFloat(max(-0.28, min(0.28, vy * 0.00024)))

        let recoil: CGSize
        if p >= 1 {
            // Elastic post-pop recoil bounce (omega = 28, zeta = 0.46) from (1.10, 0.92) -> (1.05, 1.05) carry
            let omega = 28.0
            let zeta = 0.46
            let omegaD = omega * sqrt(1.0 - zeta * zeta)
            let decay = exp(-zeta * omega * dt)
            let wave = decay * (cos(omegaD * dt) + (zeta / sqrt(1.0 - zeta * zeta)) * sin(omegaD * dt))
            let sx = 1.05 + 0.05 * wave
            let sy = 1.05 - 0.13 * wave
            recoil = CGSize(width: CGFloat(sx), height: CGFloat(sy))
        } else {
            recoil = CGSize(width: 1, height: 1)
        }

        return PuffyCarryDynamics(
            altitude: altitude,
            tiltDegrees: rawTilt,
            glossShift: CGSize(width: gx, height: gy),
            recoilScale: recoil
        )
    }
}

/// Pure 3D cylindrical peel profile, split board shadows, adhesive stretch strands,
/// and foam cushion squash helpers shared by both live SwiftUI rendering and tests.
enum PuffyPeelProfile {
    private static let rollWidth: CGFloat = 0.21

    static func zHeight(at x: CGFloat, progress: CGFloat, reduceMotion: Bool = false) -> CGFloat {
        guard !reduceMotion, progress.isFinite, x.isFinite, progress > 0, progress < 1 else { return 0 }
        let p = min(1, max(0, progress))
        let reveal = p * p * (3 - 2 * p)
        let front = 0.48 - 0.68 * reveal
        let angle = sin(.pi * p) * 2.36
        let distance = x - front
        guard distance > 0, angle > 0.001 else { return 0 }
        let arc = min(distance, rollWidth)
        let bendLift = (1 - cos(angle * arc / rollWidth)) * (rollWidth / angle)
        let lipLift = max(0, distance - rollWidth) * sin(angle)
        return max(0, bendLift + lipLift)
    }

    static func strips(
        motion: PuffyStickerMotion,
        grip: CGFloat,
        pull: CGSize,
        side: CGFloat
    ) -> [PuffyCurlStrip] {
        guard side.isFinite, side > 0 else { return [] }
        let edges = motion.stripEdges()
        let p = motion.progress
        let reveal = motion.reveal
        let front = 0.48 - 0.68 * reveal
        let crestWidth: CGFloat = 0.12

        var out: [PuffyCurlStrip] = []
        out.reserveCapacity(max(0, edges.count - 1))
        for (left, right) in zip(edges, edges.dropFirst()) {
            let width = right - left
            guard width > 0.0001 else { continue }
            let start = motion.surface(left, grip: grip, pull: pull)
            let end = motion.surface(right, grip: grip, pull: pull)
            let slope = (end.x - start.x) / width
            guard abs(slope) > 0.002 else { continue }

            let mid = (left + right) * 0.5
            let z = zHeight(at: mid, progress: p, reduceMotion: motion.reduceMotion)
            let isBack = slope < 0
            let stuck = z <= 0.0005

            // Under-curl crease occlusion just behind the crease front
            let distBehindCrease = max(0, front - mid)
            let creaseOcclusion: CGFloat
            if !motion.reduceMotion && motion.phase == .peeling && mid <= front + 0.03 {
                let band = max(0, 1 - distBehindCrease / 0.24)
                creaseOcclusion = band * band * sin(.pi * p) * 0.42
            } else {
                creaseOcclusion = 0
            }

            // Rolling specular ridge along the tight bend
            let creaseGlow = slope >= 0 ? max(0, 1 - slope) : 0
            let distFromBend = abs(mid - (front + rollWidth * 0.45))
            let ridgeBand = max(0, 1 - distFromBend / crestWidth)
            let ridgeSpecular: CGFloat = motion.reduceMotion || isBack
                ? 0
                : max(creaseGlow * 0.85, ridgeBand * sin(.pi * p) * 0.92)

            let shadowOffsetX: CGFloat = stuck ? 0.6 : 1.5 + z * side * 0.24
            let shadowOffsetY: CGFloat = stuck ? 1.8 : 2.5 + z * side * 0.44
            let shadowAlpha: Double = stuck ? 0.24 : max(0.14, 0.30 - Double(z) * 0.18)
            let shadowBlur: CGFloat = stuck ? 1.6 : 2.0 + z * side * 0.28
            let scaleY: CGFloat = 1.0 + min(0.06, z * 0.09)

            out.append(PuffyCurlStrip(
                u0: left,
                u1: right,
                x0: start.x,
                x1: end.x,
                y0: start.y,
                y1: end.y,
                zHeight: z,
                slope: slope,
                isBackface: isBack,
                creaseOcclusion: creaseOcclusion,
                ridgeSpecular: ridgeSpecular,
                shadowOffsetX: shadowOffsetX,
                shadowOffsetY: shadowOffsetY,
                shadowAlpha: shadowAlpha,
                shadowBlur: shadowBlur,
                scaleY: scaleY
            ))
        }
        return out
    }

    static func stickyStrands(
        motion: PuffyStickerMotion,
        center: CGPoint,
        side: CGFloat,
        scale: CGFloat,
        axis: Double,
        pull: CGSize
    ) -> [PuffyStickyStrand] {
        guard !motion.reduceMotion, motion.tension > 0.02,
              side.isFinite, side > 0, scale.isFinite, scale > 0,
              center.x.isFinite, center.y.isFinite, axis.isFinite else { return [] }

        let offsets: [CGFloat] = [-0.28, -0.14, 0.0, 0.14, 0.28]
        let t = motion.tension
        let ca = CGFloat(cos(axis))
        let sa = CGFloat(sin(axis))
        let pullMag = min(side * scale * 0.34, hypot(pull.width, pull.height) + side * scale * (0.10 + 0.18 * t))
        let edgeR = side * scale * 0.30

        return offsets.enumerated().map { idx, frac in
            let lateral = side * scale * frac
            let weight: CGFloat = idx == 2 ? 1.18 : (abs(idx - 2) == 1 ? 0.96 : 0.78)
            let tipX = center.x - ca * edgeR - sa * lateral
            let tipY = center.y - sa * edgeR + ca * lateral
            let anchorX = tipX - ca * pullMag * weight
            let anchorY = tipY - sa * pullMag * weight
            return PuffyStickyStrand(
                anchorX: anchorX,
                anchorY: anchorY,
                tipX: tipX,
                tipY: tipY,
                midThickness: (1.2 + 2.4 * t) * weight,
                endRadius: (2.2 + 1.8 * t) * weight,
                opacity: Double(min(0.92, (0.45 + 0.55 * t) * weight))
            )
        }
    }

    static func stretchScale(motion: PuffyStickerMotion) -> CGSize {
        guard !motion.reduceMotion, motion.tension > 0 else {
            return CGSize(width: 1, height: 1)
        }
        return CGSize(
            width: 1 + 0.13 * motion.tension,
            height: 1 - 0.055 * motion.tension
        )
    }

    static func seatedPokeScale(pressing: Bool, reduced: Bool) -> CGSize {
        guard pressing, !reduced else { return CGSize(width: 1, height: 1) }
        return CGSize(width: 1.07, height: 0.90)
    }

    static func dynamicShadow(
        rise: CGFloat,
        side: CGFloat,
        pressing: Bool
    ) -> (dx: CGFloat, dy: CGFloat, radius: CGFloat, opacity: Double) {
        if pressing {
            return (dx: 0, dy: 1.2, radius: 1.4, opacity: 0.24)
        }
        let clampedRise = rise.isFinite ? max(0, rise) : 0
        if clampedRise <= 0.1 {
            return (dx: 0, dy: 3.2, radius: 2.6, opacity: 0.28)
        }
        let t = min(1, clampedRise / 16.0)
        return (
            dx: 4.5 * t,
            dy: 3.2 + 11.8 * t,
            radius: 2.6 + 9.9 * t,
            opacity: 0.28 - 0.01 * Double(t)
        )
    }
}
