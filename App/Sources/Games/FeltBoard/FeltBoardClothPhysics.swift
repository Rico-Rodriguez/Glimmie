import CoreGraphics
import Foundation

/// One horizontal strip of a carried or lifted felt piece.
/// `scaleX` and `scaleY` are strictly positive: felt drapes face-up with soft bend/sag,
/// never peeling, curling over, or showing an adhesive sticker backing.
struct FeltDrapeStrip: Equatable {
    let u0: CGFloat
    let u1: CGFloat
    let offsetX: CGFloat
    let offsetY: CGFloat
    let scaleX: CGFloat
    let scaleY: CGFloat
    let shade: CGFloat
}

/// Supple wool-cloth drape/flop/swing physics while carrying or lifting a felt cutout.
struct FeltClothDrape: Equatable {
    var swingAngle: Double = 0
    var swingVelocity: Double = 0
    var bendX: CGFloat = 0
    var bendY: CGFloat = 0
    var liftAmount: CGFloat = 0
    var pressDepth: CGFloat = 0

    mutating func step(velocity: CGSize, lifted: Bool, dt: Double, reduceMotion: Bool) {
        let clampedDT = dt.isFinite ? max(0.001, min(0.05, dt)) : 0.016
        if reduceMotion {
            swingAngle = 0
            swingVelocity = 0
            bendX = 0
            bendY = 0
            liftAmount = lifted ? 1 : 0
            pressDepth = 0
            return
        }

        let targetLift: CGFloat = lifted ? 1 : 0
        let liftRate = CGFloat(lifted ? min(1.0, clampedDT / 0.14) : min(1.0, clampedDT / 0.20))
        liftAmount += (targetLift - liftAmount) * liftRate

        let vx = velocity.width.isFinite ? Double(velocity.width) : 0
        let clampedVX = max(-950.0, min(950.0, vx))

        // Damped craft-felt pendulum: soft, heavy wool sway (never snappy plastic)
        let targetSwing = lifted ? max(-15.0, min(15.0, -clampedVX * 0.017)) : 0.0
        let stiffness = 36.0
        let damping = 10.5
        let accel = stiffness * (targetSwing - swingAngle) - damping * swingVelocity
        swingVelocity += accel * clampedDT
        swingAngle = max(-16.0, min(16.0, swingAngle + swingVelocity * clampedDT))

        // Soft trailing cloth bend under drag + gentle gravity sag when lifted
        let targetBendX = lifted ? max(-0.14, min(0.14, CGFloat(-clampedVX) * 0.00018)) : 0
        let targetBendY = liftAmount * 0.082
        let bendLerp = CGFloat(min(1.0, clampedDT * 13.0))
        bendX += (targetBendX - bendX) * bendLerp
        bendY += (targetBendY - bendY) * bendLerp
    }

    func strips(count: Int = 12) -> [FeltDrapeStrip] {
        let n = max(2, count)
        var out: [FeltDrapeStrip] = []
        out.reserveCapacity(n)
        for i in 0..<n {
            let u0 = CGFloat(i) / CGFloat(n)
            let u1 = CGFloat(i + 1) / CGFloat(n)
            let um = (u0 + u1) * 0.5
            let curve = um * um
            let ox = bendX * curve
            let oy = bendY * curve
            let sx = max(0.84, 1.0 - abs(bendX) * 0.28 * curve)
            let shade = -min(0.08, (abs(bendX) * 0.35 + max(0, bendY) * 0.45) * um * (1.0 - um) * 2.2)
            out.append(FeltDrapeStrip(u0: u0, u1: u1, offsetX: ox, offsetY: oy, scaleX: sx, scaleY: 1.0, shade: shade))
        }
        return out
    }
}

/// Subtle drifting wool fiber dust wisps and warm restrained storybook seat sparkles.
struct FeltFiberMote: Equatable, Identifiable {
    enum Kind: Equatable { case woolWisp, lintDust, warmSparkle }

    let id: UUID
    let kind: Kind
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
    var angle: Double
    var angularVelocity: Double
    let length: Double
    var age: Double
    let lifetime: Double
    let colorHex: UInt32

    var progress: Double { min(1.0, max(0.0, age / max(0.01, lifetime))) }
}

/// Persistent localized brushed-nap vector per piece, fading gracefully over ~3.2s.
struct FeltBrushedNap: Equatable {
    let pieceID: Int
    var uv: CGPoint
    var angle: Double
    var strength: Double
    var age: Double = 0
}

/// Simulation state for press-and-smooth adhesion, brushed nap memory, and subtle fiber dust VFX.
struct FeltPressSimulation {
    static let maxMotes = 48
    static let napFadeSeconds = 3.2

    private(set) var motes: [FeltFiberMote] = []
    private(set) var naps: [Int: FeltBrushedNap] = [:]
    private var rng: UInt32 = 0x5E17_4B29
    private var rubEmitAccum: Double = 0
    private var rustleAccum: Double = 0

    private mutating func nextUnit() -> Double {
        rng = rng &* 1_664_525 &+ 1_013_904_223
        return Double((rng >> 8) & 0xFFFF) / 65535.0
    }

    mutating func advance(dt: Double, reduceMotion: Bool) {
        let clampedDT = dt.isFinite ? max(0.0, min(0.06, dt)) : 0
        guard clampedDT > 0 else { return }

        if reduceMotion {
            motes.removeAll()
        } else {
            for i in motes.indices {
                motes[i].age += clampedDT
                motes[i].x += motes[i].vx * clampedDT
                motes[i].y += motes[i].vy * clampedDT
                motes[i].vx *= max(0, 1.0 - 2.4 * clampedDT)
                motes[i].vy = motes[i].vy * max(0, 1.0 - 1.8 * clampedDT) + 12.0 * clampedDT
                motes[i].angle += motes[i].angularVelocity * clampedDT
            }
            motes.removeAll { $0.age >= $0.lifetime }
        }

        for key in Array(naps.keys) {
            guard var nap = naps[key] else { continue }
            nap.age += clampedDT
            if nap.age >= Self.napFadeSeconds {
                naps.removeValue(forKey: key)
            } else {
                naps[key] = nap
            }
        }
    }

    @discardableResult
    mutating func applyPressSmooth(
        pieceID: Int,
        finger: CGPoint,
        center: CGPoint,
        side: CGFloat,
        velocity: CGSize,
        dt: Double,
        currentAdhesion: Double,
        tintHex: UInt32,
        reduceMotion: Bool
    ) -> (newAdhesion: Double, didReachFullSeat: Bool, shouldPlayRustle: Bool) {
        let clampedDT = dt.isFinite ? max(0.001, min(0.06, dt)) : 0.016
        let speed = hypot(Double(velocity.width), Double(velocity.height))
        let gain = (0.34 + min(1.05, speed / 260.0)) * clampedDT
        let nextAdhesion = min(1.0, max(0.0, currentAdhesion + gain))
        let reachedFullSeat = currentAdhesion < 0.99 && nextAdhesion >= 0.99

        if let uv = FeltBoardMotion.napPoint(finger: finger, center: center, side: side) {
            let angle = speed >= 18 && velocity.width.isFinite && velocity.height.isFinite
                ? atan2(Double(velocity.height), Double(velocity.width))
                : (naps[pieceID]?.angle ?? 0)
            naps[pieceID] = FeltBrushedNap(
                pieceID: pieceID,
                uv: uv,
                angle: angle,
                strength: min(1.0, 0.45 + nextAdhesion * 0.55),
                age: 0
            )
        }

        var playRustle = false
        if speed >= 22 {
            rustleAccum += clampedDT
            if rustleAccum >= 0.17 {
                rustleAccum = 0
                playRustle = true
            }
        }

        if !reduceMotion {
            if speed >= 28 {
                rubEmitAccum += clampedDT * (1.0 + min(2.0, speed / 220.0))
                if rubEmitAccum >= 0.14 {
                    rubEmitAccum = 0
                    emitMote(
                        kind: nextUnit() > 0.35 ? .woolWisp : .lintDust,
                        around: finger,
                        spread: Double(side) * 0.14,
                        tintHex: nextUnit() > 0.5 ? tintHex : 0xFAF0DC
                    )
                }
            }
            if reachedFullSeat {
                emitSeatCelebration(at: center, side: side, tintHex: tintHex, reduceMotion: reduceMotion)
            }
        }

        return (nextAdhesion, reachedFullSeat, playRustle)
    }

    mutating func emitLandingPuff(at center: CGPoint, side: CGFloat, tintHex: UInt32, reduceMotion: Bool) {
        guard !reduceMotion, center.x.isFinite, center.y.isFinite, side.isFinite, side > 0 else { return }
        for i in 0..<10 {
            let angle = Double(i) / 10.0 * Double.pi * 2.0 + nextUnit() * 0.45
            let r = Double(side) * (0.36 + nextUnit() * 0.14)
            let p = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r)
            let speed = 18.0 + nextUnit() * 26.0
            appendMote(FeltFiberMote(
                id: UUID(),
                kind: i.isMultiple(of: 3) ? .lintDust : .woolWisp,
                x: Double(p.x), y: Double(p.y),
                vx: cos(angle) * speed, vy: sin(angle) * speed - 8.0,
                angle: angle + 0.7, angularVelocity: (nextUnit() - 0.5) * 2.2,
                length: 4.5 + nextUnit() * 4.5,
                age: 0, lifetime: 0.48 + nextUnit() * 0.24,
                colorHex: i.isMultiple(of: 2) ? 0xFAF0DC : tintHex
            ))
        }
    }

    mutating func emitSeatCelebration(at center: CGPoint, side: CGFloat, tintHex: UInt32, reduceMotion: Bool) {
        guard !reduceMotion, center.x.isFinite, center.y.isFinite, side.isFinite, side > 0 else { return }
        for i in 0..<8 {
            let angle = Double(i) / 8.0 * Double.pi * 2.0 + 0.25
            let r = Double(side) * (0.42 + nextUnit() * 0.12)
            let p = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r)
            let kind: FeltFiberMote.Kind = i.isMultiple(of: 2) ? .warmSparkle : .woolWisp
            appendMote(FeltFiberMote(
                id: UUID(),
                kind: kind,
                x: Double(p.x), y: Double(p.y),
                vx: cos(angle) * (14.0 + nextUnit() * 18.0),
                vy: sin(angle) * (14.0 + nextUnit() * 18.0) - 10.0,
                angle: nextUnit() * Double.pi,
                angularVelocity: (nextUnit() - 0.5) * 2.5,
                length: kind == .warmSparkle ? 7.5 + nextUnit() * 3.5 : 5.5 + nextUnit() * 4.0,
                age: 0, lifetime: 0.62 + nextUnit() * 0.22,
                colorHex: kind == .warmSparkle ? (i.isMultiple(of: 4) ? 0xF4CF65 : 0xFDF8EE) : tintHex
            ))
        }
    }

    mutating func clear() {
        motes.removeAll()
        naps.removeAll()
        rubEmitAccum = 0
        rustleAccum = 0
    }

    private mutating func emitMote(kind: FeltFiberMote.Kind, around point: CGPoint, spread: Double, tintHex: UInt32) {
        guard point.x.isFinite, point.y.isFinite else { return }
        let angle = nextUnit() * Double.pi * 2.0
        let dist = nextUnit() * spread
        let speed = 12.0 + nextUnit() * 20.0
        appendMote(FeltFiberMote(
            id: UUID(),
            kind: kind,
            x: Double(point.x) + cos(angle) * dist,
            y: Double(point.y) + sin(angle) * dist,
            vx: cos(angle) * speed,
            vy: sin(angle) * speed - 9.0,
            angle: nextUnit() * Double.pi,
            angularVelocity: (nextUnit() - 0.5) * 2.4,
            length: 4.5 + nextUnit() * 4.0,
            age: 0, lifetime: 0.45 + nextUnit() * 0.25,
            colorHex: tintHex
        ))
    }

    private mutating func appendMote(_ mote: FeltFiberMote) {
        if motes.count >= Self.maxMotes { motes.removeFirst() }
        motes.append(mote)
    }
}

/// Pure classifier separating in-place press-and-smooth rubbing from gentle lift-and-reposition drags.
enum FeltGestureClassifier {
    static let liftThreshold: CGFloat = 26

    static func shouldTransitionToLift(
        start: CGPoint,
        current: CGPoint,
        pieceCenter: CGPoint,
        pieceSide: CGFloat,
        travelDistance: CGFloat,
        maxRadialFromStart: CGFloat
    ) -> Bool {
        guard start.x.isFinite, start.y.isFinite,
              current.x.isFinite, current.y.isFinite,
              pieceCenter.x.isFinite, pieceCenter.y.isFinite,
              pieceSide.isFinite, pieceSide > 0 else { return false }

        let radialFromStart = hypot(current.x - start.x, current.y - start.y)
        let excursion = max(radialFromStart, maxRadialFromStart.isFinite ? maxRadialFromStart : 0)
        let threshold = max(liftThreshold, pieceSide * 0.22)
        if excursion > threshold { return true }

        let distFromCenter = hypot(current.x - pieceCenter.x, current.y - pieceCenter.y)
        return distFromCenter > pieceSide * 0.42 && travelDistance > 16
    }
}
