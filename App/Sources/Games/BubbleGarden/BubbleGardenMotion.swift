import Foundation

/// Presentation-only drag helper + full 2D soap-bubble physics simulation for Bubble Garden.
/// Pure `Foundation` types so portable verification scripts and iOS XCTests share the exact code.
struct BubbleGardenMotion {
    static let dragThreshold: CGFloat = 14
    private(set) var origin: CGPoint?
    private(set) var didDrag = false
    private(set) var didMove = false
    private(set) var pull = CGSize.zero
    private let grabOffset: CGSize
    private let startingCenter: CGPoint?

    init(start: CGPoint, grabbedCenter: CGPoint? = nil) {
        origin = Self.finite(start) ? start : nil
        startingCenter = grabbedCenter.flatMap { Self.finite($0) ? $0 : nil } ?? origin
        if let grabbedCenter, Self.finite(grabbedCenter), Self.finite(start) {
            grabOffset = CGSize(width: grabbedCenter.x - start.x, height: grabbedCenter.y - start.y)
        } else { grabOffset = .zero }
    }

    /// Latest contact position, never interpolated. A curved drag returning to
    /// its origin remains a drag and will not accidentally pop the bubble.
    mutating func follow(_ point: CGPoint, in bounds: CGRect, radius: CGFloat) -> CGPoint? {
        guard Self.finite(point) else { return nil }
        if let origin {
            pull = CGSize(width: point.x - origin.x, height: point.y - origin.y)
            didDrag = didDrag || hypot(pull.width, pull.height) >= Self.dragThreshold
        } else { origin = point }
        let center = Self.center(CGPoint(x: point.x + grabOffset.width, y: point.y + grabOffset.height),
                                 in: bounds, radius: radius)
        if didDrag, let center, let startingCenter,
           center != Self.center(startingCenter, in: bounds, radius: radius) {
            didMove = true
        }
        return center
    }

    static func center(_ point: CGPoint, in bounds: CGRect, radius: CGFloat) -> CGPoint? {
        guard finite(point),
              bounds.minX.isFinite, bounds.minY.isFinite, bounds.maxX.isFinite, bounds.maxY.isFinite,
              bounds.width > 0, bounds.height > 0 else { return nil }
        let rim = min(min(bounds.width, bounds.height) / 2, radius.isFinite ? max(0, radius) : 0)
        return CGPoint(x: min(bounds.maxX - rim, max(bounds.minX + rim, point.x)),
                       y: min(bounds.maxY - rim, max(bounds.minY + rim, point.y)))
    }

    static func inflation(elapsed: Double, reduceMotion: Bool) -> CGFloat {
        guard elapsed.isFinite, !reduceMotion else { return 1 }
        let t = min(1, max(0, elapsed / 0.22))
        return CGFloat(0.62 + 0.38 * t * (2 - t))
    }

    struct Membrane {
        let axial: CGFloat
        let across: CGFloat
        let angle: Double
        static let neutral = Membrane(axial: 1, across: 1, angle: 0)
    }

    func membrane(reduceMotion: Bool) -> Membrane {
        guard !reduceMotion, pull.width.isFinite, pull.height.isFinite else { return .neutral }
        if !didDrag { return Membrane(axial: 0.94, across: 1.045, angle: .pi / 2) }
        let strength = min(1, hypot(pull.width, pull.height) / 64)
        return Membrane(axial: 1 + 0.17 * strength, across: 1 - 0.10 * strength,
                        angle: Double(atan2(pull.height, pull.width)))
    }

    struct Pose {
        let angleDegrees: Double
        let glossOffset: CGSize
    }

    static func pose(elapsed: Double, reduceMotion: Bool) -> Pose {
        guard !reduceMotion, elapsed.isFinite, elapsed >= 0 else { return Pose(angleDegrees: 0, glossOffset: .zero) }
        let t = min(elapsed, 1.2)
        let wave = sin(t * 8) * max(0, 1 - t / 1.2)
        return Pose(angleDegrees: wave * 6, glossOffset: CGSize(width: wave * 2, height: wave))
    }

    static func floatingOffset(elapsed: Double, phase: Double = 0, reduceMotion: Bool) -> CGSize {
        guard !reduceMotion, elapsed.isFinite, elapsed >= 0, phase.isFinite else { return .zero }
        let t = elapsed.truncatingRemainder(dividingBy: 4) * .pi / 2
        let seed = phase.truncatingRemainder(dividingBy: 2 * .pi)
        return CGSize(width: 3 * sin(t + seed), height: 5 * cos(t + seed))
    }

    static func popScale(elapsed: Double, reduceMotion: Bool) -> CGFloat {
        guard elapsed.isFinite, elapsed >= 0, elapsed < 0.32 else { return 0 }
        if reduceMotion { return 1 }
        return 1 - CGFloat(elapsed / 0.32)
    }

    /// Reveal choreography after a pop: the creature bursts big (~1.3x, with a
    /// small bounce overshoot) at the pop point, holds there a beat so a
    /// nonreader connects cause and effect, then glides on a gentle arc to its
    /// seated garden spot at normal size. Reduce Motion is instant.
    struct RevealPose: Equatable {
        /// 0 = at the pop point, 1 = seated.
        let glide: CGFloat
        let scale: CGFloat
        /// Upward arc lift in points while gliding.
        let lift: CGFloat
    }

    static let revealDuration: Double = 0.78
    static let revealBurstDuration: Double = 0.16

    static func revealPose(elapsed: Double, reduceMotion: Bool) -> RevealPose {
        guard !reduceMotion, elapsed.isFinite, elapsed < revealDuration else {
            return RevealPose(glide: 1, scale: 1, lift: 0)
        }
        if elapsed <= 0 {
            return RevealPose(glide: 0, scale: 0.55, lift: 0)
        }
        if elapsed < revealBurstDuration {
            let t = elapsed / revealBurstDuration
            // Ease-out-back: overshoots past 1.3x, then settles back to it.
            let c1 = 1.70158
            let c3 = c1 + 1
            let ease = 1 + c3 * pow(t - 1, 3) + c1 * pow(t - 1, 2)
            return RevealPose(glide: 0, scale: CGFloat(0.55 + 0.75 * ease), lift: 0)
        }
        let u = (elapsed - revealBurstDuration) / (revealDuration - revealBurstDuration)
        let glide = u * u * (3 - 2 * u)
        let scale = 1.30 - 0.30 * glide + sin(u * Double.pi) * 0.04
        return RevealPose(
            glide: CGFloat(glide),
            scale: CGFloat(scale),
            lift: CGFloat(sin(u * Double.pi) * 26)
        )
    }

    private static func finite(_ p: CGPoint) -> Bool { p.x.isFinite && p.y.isFinite }
}

// MARK: - Bubble Garden Physics & Fluid Motion Simulation

struct BubbleGardenMetrics: Equatable {
    let stageSize: CGSize
    let baseRadius: CGFloat
    let bottleFrame: CGRect
    let bottleMouth: CGPoint
    let wandRest: CGPoint
    let wandHoopRadius: CGFloat
    let pondCenter: CGPoint
    let pondRadii: CGSize

    var isValid: Bool {
        stageSize.width > 1 && stageSize.height > 1 && baseRadius > 0
    }

    var bottleDipRadius: CGFloat {
        max(44, max(bottleFrame.width * 0.48, wandHoopRadius * 1.45))
    }

    var tetherSnapDistance: CGFloat {
        max(64, bottleFrame.height * 0.92)
    }

    func isOverPond(_ p: CGPoint) -> Bool {
        guard pondRadii.width > 0, pondRadii.height > 0 else { return false }
        let dx = (p.x - pondCenter.x) / pondRadii.width
        let dy = (p.y - pondCenter.y) / pondRadii.height
        return dx * dx + dy * dy <= 1
    }
}

enum BubbleWindField {
    /// Smooth 2-octave curl air currents + gentle height-modulated buoyancy so bubbles
    /// rise cleanly out of the wand and wander gracefully across the garden canopy.
    static func velocity(at point: CGPoint, time: Double, scene: BubbleGardenScene, in size: CGSize) -> CGPoint {
        guard size.width > 1, size.height > 1, point.x.isFinite, point.y.isFinite, time.isFinite else {
            return .zero
        }
        let u = Double(point.x / size.width)
        let v = Double(point.y / size.height)

        let baseSweepX: Double
        let riseGain: Double
        let swirlAmp: Double
        switch scene {
        case .meadow:
            baseSweepX = 11.0 * sin(time * 0.24) + 7.0
            riseGain = 1.0
            swirlAmp = 18.0
        case .pond:
            baseSweepX = -9.0 * cos(time * 0.22) - 4.0
            riseGain = 1.08
            swirlAmp = 21.0
        case .twilight:
            baseSweepX = 8.0 * sin(time * 0.18 + 0.9)
            riseGain = 0.86
            swirlAmp = 15.0
        }

        let wx = baseSweepX
            + swirlAmp * sin(u * 4.4 + time * 0.55) * cos(v * 3.1 - time * 0.34)
            + 9.0 * sin(v * 6.0 + time * 0.92)

        // Rises gently in lower/mid garden; reverses softly near top canopy (v < 0.17)
        let canopyPush = v < 0.18 ? (0.18 - v) * 140.0 : -15.0 * riseGain
        let pondThermal = (scene == .pond && u > 0.56 && v > 0.52) ? -12.0 : 0.0
        let wy = canopyPush + pondThermal
            + 12.0 * cos(u * 3.7 - time * 0.46) * sin(v * 4.2 + time * 0.28)
        return CGPoint(x: CGFloat(wx), y: CGFloat(wy))
    }
}

enum BubbleContour {
    /// Generates organic wobbly quadrupole + hexapole soap sphere vertices, optionally
    /// stretched into a viscous teardrop neck anchored toward the wand hoop while blowing.
    static func points(
        center: CGPoint,
        radius: CGFloat,
        wobbleAmp: Double,
        wobbleAngle: Double,
        hexAmp: Double,
        hexAngle: Double,
        neckAnchor: CGPoint? = nil,
        neckStretch: Double = 0,
        segments: Int = 40
    ) -> [CGPoint] {
        let count = max(12, segments)
        let safeR = max(CGFloat(2), radius)
        let hasNeck = neckAnchor != nil && neckStretch > 0.005
        let anchorAngle: Double
        if let neckAnchor {
            anchorAngle = Double(atan2(neckAnchor.y - center.y, neckAnchor.x - center.x))
        } else {
            anchorAngle = 0
        }

        var result: [CGPoint] = []
        result.reserveCapacity(count)
        for i in 0..<count {
            let theta = Double(i) / Double(count) * Double.pi * 2.0
            let q = wobbleAmp * cos(2.0 * (theta - wobbleAngle))
            let h = hexAmp * cos(3.0 * (theta - hexAngle))
            var localR = Double(safeR) * max(0.72, 1.0 + q + h)
            if hasNeck {
                let align = max(0.0, cos(theta - anchorAngle))
                let lobe = align * align * align
                localR += Double(safeR) * min(0.65, neckStretch) * 0.54 * lobe
            }
            let px = center.x + CGFloat(cos(theta) * localR)
            let py = center.y + CGFloat(sin(theta) * localR)
            result.append(CGPoint(x: px, y: py))
        }
        return result
    }
}

struct BubbleBody: Identifiable, Equatable {
    let id: UUID
    let kind: BubbleGardenKind
    let variant: Int
    var position: CGPoint
    var velocity: CGPoint
    var radius: CGFloat
    var targetRadius: CGFloat
    var wobbleAmp: Double
    var wobbleVel: Double
    var wobbleAngle: Double
    var wobblePhase: Double
    var hexAmp: Double
    var hexPhase: Double
    var filmAngle: Double
    var filmDrift: Double
    var age: Double
    var mergeGeneration: Int
    var splitCooldown: Double
    var mergeCooldown: Double

    func contour(reduceMotion: Bool, segments: Int = 40) -> [CGPoint] {
        let w = reduceMotion ? 0.0 : wobbleAmp + 0.024 * sin(wobblePhase)
        let h = reduceMotion ? 0.0 : hexAmp * sin(hexPhase)
        return BubbleContour.points(
            center: position,
            radius: radius,
            wobbleAmp: w,
            wobbleAngle: wobbleAngle,
            hexAmp: h,
            hexAngle: wobbleAngle * 0.6 + 0.4,
            segments: segments
        )
    }
}

struct BubbleGrowing: Equatable {
    let id: UUID
    let kind: BubbleGardenKind
    let variant: Int
    var center: CGPoint
    var anchor: CGPoint
    var radius: CGFloat
    var maxRadius: CGFloat
    var wobblePhase: Double
    var wobbleAmp: Double
    var neckStretch: Double
    var filmAngle: Double
    var age: Double

    func contour(reduceMotion: Bool, segments: Int = 40) -> [CGPoint] {
        let w = reduceMotion ? 0.0 : wobbleAmp * sin(wobblePhase)
        let neckAngle = Double(atan2(anchor.y - center.y, anchor.x - center.x))
        return BubbleContour.points(
            center: center,
            radius: radius,
            wobbleAmp: w,
            wobbleAngle: neckAngle,
            hexAmp: reduceMotion ? 0.0 : 0.015 * cos(wobblePhase * 1.4),
            hexAngle: neckAngle + 0.5,
            neckAnchor: anchor,
            neckStretch: reduceMotion ? 0.0 : neckStretch,
            segments: segments
        )
    }
}

struct BubbleWandState: Equatable {
    var position: CGPoint = .zero
    var velocity: CGPoint = .zero
    var angle: Double = 0.24
    var film: Double = 1.0
    var isHeld: Bool = false
    var isDipped: Bool = true
    var stickyTether: Double = 0
    var tetherAnchor: CGPoint = .zero
    var filmShimmerPhase: Double = 0
    var bottleSudsPulse: Double = 0
    var dryPromptPulse: Double = 0
    var hasExitedBottleSinceDip: Bool = false
}

struct BubbleDroplet: Identifiable, Equatable {
    let id = UUID()
    var position: CGPoint
    var velocity: CGPoint
    let radius: CGFloat
    var age: Double = 0
    let lifetime: Double
    let colorIndex: Int
}

struct BubbleSnapArc: Identifiable, Equatable {
    let id = UUID()
    let center: CGPoint
    let radius: CGFloat
    let startAngle: Double
    let sweepAngle: Double
    let colorIndex: Int
    var age: Double = 0
    let lifetime: Double
}

struct BubblePondRipple: Identifiable, Equatable {
    let id = UUID()
    let center: CGPoint
    let baseRadius: CGFloat
    var age: Double = 0
    let lifetime: Double
}

struct BubbleMergeFlash: Identifiable, Equatable {
    let id = UUID()
    let center: CGPoint
    let radius: CGFloat
    let axisAngle: Double
    var age: Double = 0
    let lifetime: Double
}

struct BubbleSplitFilament: Identifiable, Equatable {
    let id = UUID()
    let a: CGPoint
    let b: CGPoint
    var age: Double = 0
    let lifetime: Double
}

struct BubbleAirGust: Identifiable, Equatable {
    let id = UUID()
    var start: CGPoint
    var end: CGPoint
    let direction: CGPoint
    var age: Double = 0
    let lifetime: Double
}

struct BubbleBreezeWisp: Identifiable, Equatable {
    let id = UUID()
    var uv: CGPoint
    var phase: Double
    let speed: Double
    let length: CGFloat
}

enum BubbleSimEvent: Equatable {
    case dip(UUID)
    case dipRelease(UUID, CGPoint)
    case blowStart(UUID)
    case bubbleReleased(id: UUID, position: CGPoint, radius: CGFloat)
    case merge(id: UUID, position: CGPoint, radius: CGFloat)
    case split(id: UUID, position: CGPoint, childRadius: CGFloat)
    case pop(id: UUID, kind: BubbleGardenKind, variant: Int, position: CGPoint, radius: CGFloat, overPond: Bool, merged: Bool)
    case breeze(UUID)
}

final class BubbleGardenSim {
    static let maxBubbles = 11
    static let storyKinds: [BubbleGardenKind] = [.daisy, .butterfly, .tulip, .ladybug, .sunflower, .bunny]

    private(set) var bubbles: [BubbleBody] = []
    private(set) var growing: BubbleGrowing?
    private(set) var wand = BubbleWandState()
    private(set) var droplets: [BubbleDroplet] = []
    private(set) var snapArcs: [BubbleSnapArc] = []
    private(set) var pondRipples: [BubblePondRipple] = []
    private(set) var mergeFlashes: [BubbleMergeFlash] = []
    private(set) var splitFilaments: [BubbleSplitFilament] = []
    private(set) var airGusts: [BubbleAirGust] = []
    private(set) var breezeWisps: [BubbleBreezeWisp] = []
    private(set) var simTime: Double = 0
    private(set) var sequence: Int = 0

    private var wandGrabOffset: CGSize = .zero
    private var wandStartPoint: CGPoint?
    private var wandMaxTravel: CGFloat = 0
    private var lastWandPoint: CGPoint?
    private var airSwipeActive = false
    private var lastAirPoint: CGPoint?
    private var airStartPoint: CGPoint?
    private var airMaxTravel: CGFloat = 0
    /// True only when the contact began on empty sky, so a quick tap blows a
    /// bubble. A contact that began by popping a bubble never blows on release.
    private var airTapCandidate = false
    private var bottleTapStart: CGPoint?
    private var bottleTapTravel: CGFloat = 0
    private var splitInGesture: Set<UUID> = []
    private var didBreezeInGesture = false
    private var initialized = false

    init() {
        seedBreezeWisps()
    }

    private func seedBreezeWisps() {
        var list: [BubbleBreezeWisp] = []
        list.reserveCapacity(7)
        for i in 0..<7 {
            let ux = CGFloat(0.14 + Double(i) * 0.13)
            let uy = CGFloat(0.16 + Double((i * 3) % 5) * 0.13)
            let phase = Double(i) * 1.13
            let speed = 0.032 + Double(i % 3) * 0.011
            let length = CGFloat(42 + (i % 3) * 16)
            list.append(BubbleBreezeWisp(uv: CGPoint(x: ux, y: uy), phase: phase, speed: speed, length: length))
        }
        breezeWisps = list
    }

    func reset(metrics: BubbleGardenMetrics) {
        bubbles.removeAll()
        growing = nil
        droplets.removeAll()
        snapArcs.removeAll()
        pondRipples.removeAll()
        mergeFlashes.removeAll()
        splitFilaments.removeAll()
        airGusts.removeAll()
        airSwipeActive = false
        lastAirPoint = nil
        airStartPoint = nil
        airMaxTravel = 0
        airTapCandidate = false
        bottleTapStart = nil
        bottleTapTravel = 0
        splitInGesture.removeAll()
        sequence = 0
        wand = BubbleWandState(
            position: metrics.wandRest,
            velocity: .zero,
            angle: 0.24,
            film: 1.0,
            isHeld: false,
            isDipped: true,
            stickyTether: 0,
            tetherAnchor: metrics.bottleMouth,
            filmShimmerPhase: 0,
            bottleSudsPulse: 0,
            dryPromptPulse: 0,
            hasExitedBottleSinceDip: false
        )
        initialized = metrics.isValid
        if metrics.isValid {
            seedEntryBubbles(metrics: metrics)
        }
    }

    /// First-touch delight: the garden is never empty on entry or a scene
    /// change. Four large bubbles are already floating, each with its reveal
    /// creature faintly visible inside (drawn by the room), bunny first so a
    /// nonreader can aim at it immediately.
    func seedEntryBubblesIfNeeded(metrics: BubbleGardenMetrics) {
        guard metrics.isValid else { return }
        ensureInitialized(metrics: metrics)
        if bubbles.isEmpty && growing == nil {
            seedEntryBubbles(metrics: metrics)
        }
    }

    private func seedEntryBubbles(metrics: BubbleGardenMetrics) {
        let seeds: [(kind: BubbleGardenKind, variant: Int, uv: CGPoint, radiusFactor: CGFloat, velocity: CGPoint)] = [
            (.bunny, 0, CGPoint(x: 0.34, y: 0.26), 1.28, CGPoint(x: 14, y: -10)),
            (.butterfly, 0, CGPoint(x: 0.58, y: 0.20), 1.12, CGPoint(x: -10, y: -14)),
            (.daisy, 1, CGPoint(x: 0.80, y: 0.34), 1.22, CGPoint(x: -16, y: -8)),
            (.ladybug, 2, CGPoint(x: 0.66, y: 0.54), 1.05, CGPoint(x: 10, y: -12)),
        ]
        for (index, seed) in seeds.enumerated() {
            let r = metrics.baseRadius * seed.radiusFactor
            let pos = clamp(
                CGPoint(x: seed.uv.x * metrics.stageSize.width,
                        y: seed.uv.y * metrics.stageSize.height),
                radius: r,
                in: metrics.stageSize
            )
            bubbles.append(BubbleBody(
                id: UUID(),
                kind: seed.kind,
                variant: seed.variant,
                position: pos,
                velocity: seed.velocity,
                radius: r,
                targetRadius: r,
                wobbleAmp: 0.06,
                wobbleVel: 0,
                wobbleAngle: Double(index) * 0.8,
                wobblePhase: Double(index) * 1.1,
                hexAmp: 0.02,
                hexPhase: Double(index) * 0.6,
                filmAngle: Double(index) * 1.3,
                filmDrift: index.isMultiple(of: 2) ? 0.5 : -0.5,
                age: 0,
                mergeGeneration: 0,
                splitCooldown: 0.4,
                mergeCooldown: 0.9
            ))
        }
        // Next blown bubble continues the story past the seeded four.
        sequence = seeds.count
    }

    func ensureInitialized(metrics: BubbleGardenMetrics) {
        guard metrics.isValid else { return }
        if !initialized {
            reset(metrics: metrics)
        }
    }

    func adapt(to metrics: BubbleGardenMetrics) {
        guard metrics.isValid else { return }
        if !initialized {
            reset(metrics: metrics)
            return
        }
        wand.tetherAnchor = metrics.bottleMouth
        if !wand.isHeld {
            wand.position = metrics.wandRest
        } else {
            wand.position = clamp(wand.position, radius: metrics.wandHoopRadius, in: metrics.stageSize)
        }
        for i in bubbles.indices {
            bubbles[i].position = clamp(bubbles[i].position, radius: bubbles[i].radius, in: metrics.stageSize)
        }
    }

    // MARK: - Touch Interaction

    @discardableResult
    func touchDown(at point: CGPoint, metrics: BubbleGardenMetrics, reduceMotion: Bool) -> [BubbleSimEvent] {
        guard metrics.isValid, Self.finite(point) else { return [] }
        ensureInitialized(metrics: metrics)
        var events: [BubbleSimEvent] = []

        // 1. Wand pickup (generous circular hoop + handle hit region)
        let hoopDist = hypot(point.x - wand.position.x, point.y - wand.position.y)
        let handleOffset = CGPoint(
            x: wand.position.x - CGFloat(sin(wand.angle)) * metrics.wandHoopRadius * 2.1,
            y: wand.position.y + CGFloat(cos(wand.angle)) * metrics.wandHoopRadius * 2.1
        )
        let handleDist = hypot(point.x - handleOffset.x, point.y - handleOffset.y)
        let wandHitRadius = max(48, metrics.wandHoopRadius * 2.05)

        if hoopDist <= wandHitRadius || handleDist <= wandHitRadius * 0.9 {
            clearTapState()
            wand.isHeld = true
            wandGrabOffset = CGSize(width: wand.position.x - point.x, height: wand.position.y - point.y)
            wandStartPoint = point
            wandMaxTravel = 0
            lastWandPoint = point
            wand.tetherAnchor = metrics.bottleMouth
            if wand.isDipped && wand.film >= 0.18 {
                wand.stickyTether = 1.0
                wand.hasExitedBottleSinceDip = false
            }
            return events
        }

        // 2. Bubble contact pops on touch-down, not release: a toddler's first
        // touch on the bunny bubble is the pop. Bubbles draw above the bottle,
        // so they win over it; the wand draws above bubbles, so it wins first.
        // The contact then continues as an air swipe (breeze / split), but its
        // release never also blows a bubble.
        if let idx = nearestBubbleIndex(to: point, margin: 14) {
            let b = bubbles[idx]
            if let popEv = popBubble(id: b.id, metrics: metrics, reduceMotion: reduceMotion) {
                events.append(popEv)
            }
            beginAirContact(at: point, tapCandidate: false)
            return events
        }

        // 3. Soap bottle tap -> instant dip splash + recharge wand film on
        // contact, then a bubble blown from the wand on a quick-tap release.
        let bottleTouchBox = metrics.bottleFrame.insetBy(dx: -16, dy: -16)
        if bottleTouchBox.contains(point) {
            events.append(contentsOf: dipWandInBottle(metrics: metrics, reduceMotion: reduceMotion))
            bottleTapStart = point
            bottleTapTravel = 0
            return events
        }

        // 4. Open garden air -> quick tap blows a bubble from the wand; a drag
        // past the threshold becomes the swipe breeze + swipe-through split.
        beginAirContact(at: point, tapCandidate: true)
        return events
    }

    @discardableResult
    func touchMove(to point: CGPoint, dt rawDt: Double, metrics: BubbleGardenMetrics, reduceMotion: Bool) -> [BubbleSimEvent] {
        guard metrics.isValid, Self.finite(point) else { return [] }
        let dt = min(1.0 / 24.0, max(1.0 / 240.0, rawDt.isFinite ? rawDt : (1.0 / 60.0)))
        var events: [BubbleSimEvent] = []

        if wand.isHeld {
            let prevPos = wand.position
            let targetPos = clamp(
                CGPoint(x: point.x + wandGrabOffset.width, y: point.y + wandGrabOffset.height),
                radius: metrics.wandHoopRadius,
                in: metrics.stageSize
            )
            wand.position = targetPos
            let dx = targetPos.x - prevPos.x
            let dy = targetPos.y - prevPos.y
            let stepDist = hypot(dx, dy)
            let speed = Double(stepDist) / dt
            wand.velocity = CGPoint(x: CGFloat(Double(dx) / dt), y: CGFloat(Double(dy) / dt))
            let targetAngle = max(-0.58, min(0.58, Double(wand.velocity.x) * 0.0014))
            wand.angle += (targetAngle - wand.angle) * min(1.0, dt * 14.0)

            if let start = wandStartPoint {
                wandMaxTravel = max(wandMaxTravel, hypot(point.x - start.x, point.y - start.y))
            }
            lastWandPoint = point

            // Check bottle dipping contact
            let bottleDist = hypot(targetPos.x - metrics.bottleMouth.x, targetPos.y - metrics.bottleMouth.y)
            if bottleDist <= metrics.bottleDipRadius {
                if wand.hasExitedBottleSinceDip || wand.film < 0.92 {
                    events.append(contentsOf: dipWandInBottle(metrics: metrics, reduceMotion: reduceMotion))
                    wand.hasExitedBottleSinceDip = false
                }
                if let g = growing, g.radius < metrics.baseRadius * 0.62 {
                    growing = nil
                }
                wand.stickyTether = 1.0
                wand.tetherAnchor = metrics.bottleMouth
                return events
            }

            // Pulling out of the soap bottle with viscous soap-film tether
            if wand.stickyTether > 0 {
                let ratio = Double(bottleDist / max(1, metrics.tetherSnapDistance))
                wand.stickyTether = max(0.0, 1.0 - ratio)
                if bottleDist >= metrics.tetherSnapDistance {
                    wand.stickyTether = 0
                    wand.hasExitedBottleSinceDip = true
                    spawnStickyReleaseDroplets(at: targetPos, reduceMotion: reduceMotion)
                    events.append(.dipRelease(UUID(), targetPos))
                }
            } else {
                wand.hasExitedBottleSinceDip = true
            }

            // Blow / grow bubble once out of bottle mouth if soap film remains
            if bottleDist > metrics.bottleDipRadius * 0.92 && wand.film >= 0.14 && bubbles.count < Self.maxBubbles {
                if growing == nil {
                    let nextKind = Self.storyKinds[sequence % Self.storyKinds.count]
                    let variant = sequence % 3
                    sequence += 1
                    let g = BubbleGrowing(
                        id: UUID(),
                        kind: nextKind,
                        variant: variant,
                        center: targetPos,
                        anchor: targetPos,
                        radius: metrics.wandHoopRadius * 0.76,
                        maxRadius: metrics.baseRadius * 1.18,
                        wobblePhase: 0,
                        wobbleAmp: 0.08,
                        neckStretch: 0.45,
                        filmAngle: Double(sequence) * 0.9,
                        age: 0
                    )
                    growing = g
                    events.append(.blowStart(g.id))
                }

                if var g = growing {
                    g.anchor = targetPos
                    let trailX = g.center.x + (targetPos.x - g.center.x - wand.velocity.x * 0.028) * CGFloat(min(1.0, dt * 11.0))
                    let trailY = g.center.y + (targetPos.y - g.center.y - wand.velocity.y * 0.028) * CGFloat(min(1.0, dt * 11.0))
                    g.center = CGPoint(x: trailX, y: trailY)
                    g.age += dt
                    g.wobblePhase += dt * 16.0
                    let airGrowth = Double(stepDist) * 0.34 + dt * Double(metrics.baseRadius) * 0.95
                    g.radius = min(g.maxRadius, g.radius + CGFloat(airGrowth))
                    let lag = hypot(g.anchor.x - g.center.x, g.anchor.y - g.center.y)
                    g.neckStretch = min(0.95, 0.28 + Double(lag / max(1, g.radius)) * 0.65)
                    g.wobbleAmp = 0.05 + 0.08 * min(1.0, speed / 320.0)
                    g.filmAngle += dt * 2.1
                    growing = g

                    // Fast wand flick pinches off full wobbly bubble into free flight!
                    if (speed >= 225.0 && g.radius >= metrics.baseRadius * 0.66) || g.radius >= g.maxRadius * 0.98 {
                        if let released = pinchOffGrowing(metrics: metrics, velocityHint: wand.velocity, reduceMotion: reduceMotion) {
                            events.append(.bubbleReleased(id: released.id, position: released.position, radius: released.radius))
                        }
                    }
                }
            } else if wand.film < 0.14 {
                wand.dryPromptPulse = 1.0
            }
            return events
        }

        // Bottle tap: track travel so a drag off the bottle cancels the blow.
        if let start = bottleTapStart {
            bottleTapTravel = max(bottleTapTravel, hypot(point.x - start.x, point.y - start.y))
            if bottleTapTravel >= BubbleGardenMotion.dragThreshold {
                bottleTapStart = nil
            }
            return events
        }

        // Open-air swipe: split big bubbles crossed by fast stroke + emit breeze gust.
        // Until the contact travels past the drag threshold it is still a
        // possible quick tap, so no breeze or split fires yet.
        if airSwipeActive, let prev = lastAirPoint {
            if let start = airStartPoint {
                airMaxTravel = max(airMaxTravel, hypot(point.x - start.x, point.y - start.y))
            }
            if airMaxTravel < BubbleGardenMotion.dragThreshold {
                lastAirPoint = point
                return events
            }
            airTapCandidate = false
            let dx = point.x - prev.x
            let dy = point.y - prev.y
            let segDist = hypot(dx, dy)
            lastAirPoint = point
            guard segDist >= 2 else { return events }
            let speed = Double(segDist) / dt

            if speed >= 135.0 {
                let splitCandidates = bubbles.filter { b in
                    !splitInGesture.contains(b.id)
                        && b.splitCooldown <= 0
                        && b.radius >= metrics.baseRadius * 0.88
                        && Self.segmentIntersectsCircle(a: prev, b: point, center: b.position, radius: b.radius * 0.96)
                }
                for candidate in splitCandidates {
                    if let child = splitBubble(id: candidate.id, swipeVector: CGPoint(x: dx, y: dy), metrics: metrics, reduceMotion: reduceMotion) {
                        splitInGesture.insert(child.0.id)
                        splitInGesture.insert(child.1.id)
                        events.append(.split(id: child.0.id, position: candidate.position, childRadius: child.0.radius))
                    }
                }
            }

            // Gentle breeze push on nearby bubbles
            let dir = CGPoint(x: dx / segDist, y: dy / segDist)
            if segDist >= 10 {
                let impulse = min(140.0, Double(segDist) * 3.8)
                for i in bubbles.indices {
                    let d = hypot(bubbles[i].position.x - point.x, bubbles[i].position.y - point.y)
                    let reach = bubbles[i].radius * 3.2 + 80
                    if d < reach {
                        let falloff = CGFloat(1.0 - d / reach)
                        bubbles[i].velocity.x += dir.x * CGFloat(impulse) * falloff * 0.45
                        bubbles[i].velocity.y += dir.y * CGFloat(impulse) * falloff * 0.45
                        bubbles[i].wobbleAmp = min(0.18, bubbles[i].wobbleAmp + 0.04 * Double(falloff))
                    }
                }
                if !reduceMotion && airGusts.count < 8 && segDist >= 16 {
                    airGusts.append(BubbleAirGust(start: prev, end: point, direction: dir, lifetime: 0.42))
                }
                if !didBreezeInGesture && segDist >= 24 {
                    didBreezeInGesture = true
                    events.append(.breeze(UUID()))
                }
            }
        }

        return events
    }

    @discardableResult
    func touchUp(at point: CGPoint, metrics: BubbleGardenMetrics, reduceMotion: Bool) -> [BubbleSimEvent] {
        guard metrics.isValid else {
            clearGestureState()
            return []
        }
        var events: [BubbleSimEvent] = []

        if wand.isHeld {
            let wasQuickTap = wandMaxTravel < BubbleGardenMotion.dragThreshold
            if let g = growing {
                if g.radius >= metrics.baseRadius * 0.56 {
                    if let released = pinchOffGrowing(metrics: metrics, velocityHint: wand.velocity, reduceMotion: reduceMotion) {
                        events.append(.bubbleReleased(id: released.id, position: released.position, radius: released.radius))
                    }
                } else {
                    growing = nil
                }
            } else if wasQuickTap {
                // Kid-friendly one-tap wand blow.
                events.append(contentsOf: blowBubbleFromWand(metrics: metrics, reduceMotion: reduceMotion))
            }
            wand.isHeld = false
            wand.stickyTether = 0
            wandGrabOffset = .zero
            wandStartPoint = nil
            lastWandPoint = nil
            return events
        }

        // Quick tap on the bottle or empty sky (under the drag threshold)
        // blows a bubble from the wand: first touch anywhere is delightful.
        if let start = bottleTapStart {
            let travel = max(bottleTapTravel, hypot(point.x - start.x, point.y - start.y))
            bottleTapStart = nil
            bottleTapTravel = 0
            if travel < BubbleGardenMotion.dragThreshold {
                events.append(contentsOf: blowBubbleFromWand(metrics: metrics, reduceMotion: reduceMotion))
            }
            return events
        }

        if airSwipeActive && airTapCandidate {
            var travel = airMaxTravel
            if let start = airStartPoint {
                travel = max(travel, hypot(point.x - start.x, point.y - start.y))
            }
            if travel < BubbleGardenMotion.dragThreshold {
                events.append(contentsOf: blowBubbleFromWand(metrics: metrics, reduceMotion: reduceMotion))
            }
        }

        clearGestureState()
        return events
    }

    func cancelTouch() {
        clearGestureState()
    }

    private func clearGestureState() {
        wand.isHeld = false
        wand.stickyTether = 0
        clearTapState()
        splitInGesture.removeAll()
        didBreezeInGesture = false
    }

    private func clearTapState() {
        airSwipeActive = false
        lastAirPoint = nil
        airStartPoint = nil
        airMaxTravel = 0
        airTapCandidate = false
        bottleTapStart = nil
        bottleTapTravel = 0
    }

    private func beginAirContact(at point: CGPoint, tapCandidate: Bool) {
        airSwipeActive = true
        lastAirPoint = point
        airStartPoint = point
        airMaxTravel = 0
        airTapCandidate = tapCandidate
        splitInGesture.removeAll()
        didBreezeInGesture = false
    }

    /// One-tap blow shared by wand, bottle, and empty-sky taps. Auto-dips a
    /// dry wand first so the tap never feels dead.
    private func blowBubbleFromWand(metrics: BubbleGardenMetrics, reduceMotion: Bool) -> [BubbleSimEvent] {
        guard bubbles.count < Self.maxBubbles else { return [] }
        var events: [BubbleSimEvent] = []
        if wand.film < 0.20 {
            events.append(contentsOf: dipWandInBottle(metrics: metrics, reduceMotion: reduceMotion))
        }
        let spawned = spawnTapBubbleFromWand(metrics: metrics)
        events.append(.bubbleReleased(id: spawned.id, position: spawned.position, radius: spawned.radius))
        return events
    }

    // MARK: - Frame Step

    @discardableResult
    func step(dt rawDt: Double, metrics: BubbleGardenMetrics, scene: BubbleGardenScene, reduceMotion: Bool) -> [BubbleSimEvent] {
        guard metrics.isValid, rawDt.isFinite else { return [] }
        ensureInitialized(metrics: metrics)
        let dt = min(1.0 / 24.0, max(0.0, rawDt))
        guard dt > 0 else { return [] }

        simTime += dt
        var events: [BubbleSimEvent] = []

        // Ambient breeze wisps
        if !reduceMotion {
            let windSign: Double = scene == .pond ? -1.0 : 1.0
            for i in breezeWisps.indices {
                breezeWisps[i].uv.x += CGFloat(breezeWisps[i].speed * dt * windSign)
                breezeWisps[i].phase += dt * 1.4
                if breezeWisps[i].uv.x > 1.12 { breezeWisps[i].uv.x = -0.12 }
                if breezeWisps[i].uv.x < -0.12 { breezeWisps[i].uv.x = 1.12 }
            }
        }

        // Wand spring return & film shimmer
        wand.filmShimmerPhase += dt * (wand.film > 0.14 ? 2.4 : 0.8)
        if wand.bottleSudsPulse > 0 { wand.bottleSudsPulse = max(0, wand.bottleSudsPulse - dt * 2.2) }
        if wand.dryPromptPulse > 0 { wand.dryPromptPulse = max(0, wand.dryPromptPulse - dt * 1.6) }

        if !wand.isHeld {
            let target = metrics.wandRest
            let dx = target.x - wand.position.x
            let dy = target.y - wand.position.y
            let k: Double = 14.0
            wand.position.x += dx * CGFloat(min(1.0, dt * k))
            wand.position.y += dy * CGFloat(min(1.0, dt * k))
            wand.angle += (0.24 - wand.angle) * min(1.0, dt * 10.0)
            wand.velocity = CGPoint(x: dx * 4.0, y: dy * 4.0)
            if hypot(wand.position.x - metrics.bottleMouth.x, wand.position.y - metrics.bottleMouth.y) <= metrics.bottleDipRadius * 1.15 && wand.film < 0.85 {
                wand.film = 1.0
                wand.isDipped = true
            }
        }

        // Steadily holding wand out in air inflates current growing bubble smoothly
        if wand.isHeld, var g = growing {
            g.age += dt
            g.wobblePhase += dt * 15.0
            g.filmAngle += dt * 1.9
            g.radius = min(g.maxRadius, g.radius + CGFloat(Double(metrics.baseRadius) * 0.72 * dt))
            let lag = hypot(g.anchor.x - g.center.x, g.anchor.y - g.center.y)
            g.neckStretch = min(0.95, 0.25 + Double(lag / max(1, g.radius)) * 0.55)
            growing = g
            if g.radius >= g.maxRadius * 0.99 {
                if let released = pinchOffGrowing(metrics: metrics, velocityHint: CGPoint(x: 20, y: -48), reduceMotion: reduceMotion) {
                    events.append(.bubbleReleased(id: released.id, position: released.position, radius: released.radius))
                }
            }
        }

        // Integrate free bubbles: air currents, buoyancy, harmonic quadrupole wobble, boundaries
        let bounds = CGRect(origin: .zero, size: metrics.stageSize)
        for i in bubbles.indices {
            bubbles[i].age += dt
            bubbles[i].splitCooldown = max(0, bubbles[i].splitCooldown - dt)
            bubbles[i].mergeCooldown = max(0, bubbles[i].mergeCooldown - dt)
            bubbles[i].filmAngle += bubbles[i].filmDrift * dt

            // Smooth radius relaxation after merge or split
            bubbles[i].radius += (bubbles[i].targetRadius - bubbles[i].radius) * CGFloat(min(1.0, dt * 9.0))

            // Quadrupole wobble damped oscillator (frequency scales inversely to sqrt(radius))
            let sizeFactor = Double(max(CGFloat(0.6), metrics.baseRadius / max(12, bubbles[i].radius)))
            let omega = 12.5 * sqrt(sizeFactor)
            let springK = omega * omega
            let damping = 3.2
            let accelW = -springK * bubbles[i].wobbleAmp - damping * bubbles[i].wobbleVel
            bubbles[i].wobbleVel += accelW * dt
            bubbles[i].wobbleAmp = max(-0.28, min(0.28, bubbles[i].wobbleAmp + bubbles[i].wobbleVel * dt))
            bubbles[i].wobblePhase += dt * (4.6 + 1.8 * sizeFactor)
            bubbles[i].hexPhase += dt * 6.4

            if !reduceMotion {
                let wind = BubbleWindField.velocity(at: bubbles[i].position, time: simTime, scene: scene, in: metrics.stageSize)
                let blend = CGFloat(min(1.0, dt * 2.1))
                bubbles[i].velocity.x += (wind.x - bubbles[i].velocity.x) * blend
                bubbles[i].velocity.y += (wind.y - bubbles[i].velocity.y) * blend
                bubbles[i].position.x += bubbles[i].velocity.x * CGFloat(dt)
                bubbles[i].position.y += bubbles[i].velocity.y * CGFloat(dt)
            }

            // Soft cushioned wall bounce with wobble impulse (never escape off-screen)
            let r = bubbles[i].radius
            let minX = bounds.minX + r + 6
            let maxX = bounds.maxX - r - 6
            let minY = bounds.minY + r + 8
            let maxY = bounds.maxY - r - 8
            if bubbles[i].position.x < minX {
                bubbles[i].position.x = minX
                bubbles[i].velocity.x = abs(bubbles[i].velocity.x) * 0.72 + 12
                bubbles[i].wobbleAmp = max(bubbles[i].wobbleAmp, 0.11)
                bubbles[i].wobbleAngle = 0
            } else if bubbles[i].position.x > maxX {
                bubbles[i].position.x = maxX
                bubbles[i].velocity.x = -abs(bubbles[i].velocity.x) * 0.72 - 12
                bubbles[i].wobbleAmp = max(bubbles[i].wobbleAmp, 0.11)
                bubbles[i].wobbleAngle = 0
            }
            if bubbles[i].position.y < minY {
                bubbles[i].position.y = minY
                bubbles[i].velocity.y = abs(bubbles[i].velocity.y) * 0.65 + 10
                bubbles[i].wobbleAmp = max(bubbles[i].wobbleAmp, 0.11)
                bubbles[i].wobbleAngle = .pi / 2
            } else if bubbles[i].position.y > maxY {
                bubbles[i].position.y = maxY
                bubbles[i].velocity.y = -abs(bubbles[i].velocity.y) * 0.78 - 18
                bubbles[i].wobbleAmp = max(bubbles[i].wobbleAmp, 0.11)
                bubbles[i].wobbleAngle = .pi / 2
            }
        }

        // Resolve bubble-to-bubble coalescence merges & soft balloon bounces
        events.append(contentsOf: resolveBubbleCollisions(metrics: metrics, reduceMotion: reduceMotion))

        // Step VFX & particles
        for i in droplets.indices {
            droplets[i].age += dt
            droplets[i].velocity.y += CGFloat(250.0 * dt)
            droplets[i].velocity.x *= CGFloat(max(0.0, 1.0 - 1.9 * dt))
            droplets[i].position.x += droplets[i].velocity.x * CGFloat(dt)
            droplets[i].position.y += droplets[i].velocity.y * CGFloat(dt)
        }
        droplets.removeAll { $0.age >= $0.lifetime }

        for i in snapArcs.indices { snapArcs[i].age += dt }
        snapArcs.removeAll { $0.age >= $0.lifetime }

        for i in pondRipples.indices { pondRipples[i].age += dt }
        pondRipples.removeAll { $0.age >= $0.lifetime }

        for i in mergeFlashes.indices { mergeFlashes[i].age += dt }
        mergeFlashes.removeAll { $0.age >= $0.lifetime }

        for i in splitFilaments.indices { splitFilaments[i].age += dt }
        splitFilaments.removeAll { $0.age >= $0.lifetime }

        for i in airGusts.indices { airGusts[i].age += dt }
        airGusts.removeAll { $0.age >= $0.lifetime }

        return events
    }

    // MARK: - Actions & Physics Operations

    @discardableResult
    func dipWandInBottle(metrics: BubbleGardenMetrics, reduceMotion: Bool) -> [BubbleSimEvent] {
        ensureInitialized(metrics: metrics)
        wand.film = 1.0
        wand.isDipped = true
        wand.stickyTether = 1.0
        wand.tetherAnchor = metrics.bottleMouth
        wand.bottleSudsPulse = 1.0
        wand.dryPromptPulse = 0

        if !reduceMotion {
            for k in 0..<8 {
                let ang = -Double.pi * 0.85 + Double(k) / 7.0 * Double.pi * 0.70
                let spd = CGFloat(55 + (k % 3) * 26)
                droplets.append(BubbleDroplet(
                    position: metrics.bottleMouth,
                    velocity: CGPoint(x: CGFloat(cos(ang)) * spd, y: CGFloat(sin(ang)) * spd - 24),
                    radius: CGFloat(3.4 + Double(k % 3) * 1.4),
                    lifetime: 0.48,
                    colorIndex: k % 4
                ))
            }
            if droplets.count > 96 { droplets.removeFirst(droplets.count - 96) }
        }
        return [.dip(UUID())]
    }

    private func spawnStickyReleaseDroplets(at point: CGPoint, reduceMotion: Bool) {
        guard !reduceMotion else { return }
        for k in 0..<6 {
            let ang = Double(k) / 6.0 * Double.pi * 2.0 + 0.35
            let spd = CGFloat(42 + (k % 2) * 24)
            droplets.append(BubbleDroplet(
                position: point,
                velocity: CGPoint(x: CGFloat(cos(ang)) * spd, y: CGFloat(sin(ang)) * spd - 12),
                radius: CGFloat(3.0 + Double(k % 2) * 1.1),
                lifetime: 0.42,
                colorIndex: k % 4
            ))
        }
        if droplets.count > 120 { droplets.removeFirst(droplets.count - 120) }
    }

    @discardableResult
    func pinchOffGrowing(metrics: BubbleGardenMetrics, velocityHint: CGPoint, reduceMotion: Bool) -> BubbleBody? {
        guard let g = growing else { return nil }
        growing = nil
        wand.film = max(0.0, wand.film - 0.34)
        if wand.film < 0.14 { wand.isDipped = false }

        let clampedVx = max(-160, min(160, velocityHint.x * 0.45))
        let clampedVy = max(-160, min(-22, velocityHint.y * 0.45 - 26))
        let pos = clamp(g.center, radius: g.radius, in: metrics.stageSize)
        let body = BubbleBody(
            id: g.id,
            kind: g.kind,
            variant: g.variant,
            position: pos,
            velocity: CGPoint(x: clampedVx, y: clampedVy),
            radius: g.radius,
            targetRadius: g.radius,
            wobbleAmp: reduceMotion ? 0 : 0.16,
            wobbleVel: 0,
            wobbleAngle: Double(atan2(g.anchor.y - g.center.y, g.anchor.x - g.center.x)),
            wobblePhase: Double(sequence) * 0.7,
            hexAmp: reduceMotion ? 0 : 0.025,
            hexPhase: 0.3,
            filmAngle: g.filmAngle,
            filmDrift: (sequence.isMultiple(of: 2) ? 0.55 : -0.55),
            age: 0,
            mergeGeneration: 0,
            splitCooldown: 0.25,
            mergeCooldown: 0.30
        )
        bubbles.append(body)
        return body
    }

    @discardableResult
    func spawnTapBubbleFromWand(metrics: BubbleGardenMetrics) -> BubbleBody {
        let kind = Self.storyKinds[sequence % Self.storyKinds.count]
        let variant = sequence % 3
        sequence += 1
        wand.film = max(0.0, wand.film - 0.34)
        if wand.film < 0.14 { wand.isDipped = false }

        let r = metrics.baseRadius * CGFloat(0.98 + Double(sequence % 3) * 0.08)
        let angle = -Double.pi * 0.42 + Double((sequence % 5) - 2) * 0.22
        let offset = CGPoint(x: CGFloat(cos(angle)) * (r + 18), y: CGFloat(sin(angle)) * (r + 22))
        let pos = clamp(CGPoint(x: wand.position.x + offset.x, y: wand.position.y + offset.y), radius: r, in: metrics.stageSize)
        let body = BubbleBody(
            id: UUID(),
            kind: kind,
            variant: variant,
            position: pos,
            velocity: CGPoint(x: CGFloat(cos(angle)) * 68, y: CGFloat(sin(angle)) * 68 - 22),
            radius: r * 0.74,
            targetRadius: r,
            wobbleAmp: 0.17,
            wobbleVel: 0,
            wobbleAngle: angle,
            wobblePhase: Double(sequence) * 0.85,
            hexAmp: 0.028,
            hexPhase: 0.2,
            filmAngle: Double(sequence) * 1.1,
            filmDrift: 0.62,
            age: 0,
            mergeGeneration: 0,
            splitCooldown: 0.25,
            mergeCooldown: 0.30
        )
        bubbles.append(body)
        return body
    }

    @discardableResult
    func spawnAccessibilityBubble(metrics: BubbleGardenMetrics) -> BubbleBody? {
        ensureInitialized(metrics: metrics)
        guard bubbles.count < Self.maxBubbles else { return nil }
        if wand.film < 0.20 { _ = dipWandInBottle(metrics: metrics, reduceMotion: false) }
        return spawnTapBubbleFromWand(metrics: metrics)
    }

    @discardableResult
    func resolveBubbleCollisions(metrics: BubbleGardenMetrics, reduceMotion: Bool) -> [BubbleSimEvent] {
        guard bubbles.count >= 2 else { return [] }
        let maxMergedR = metrics.baseRadius * 1.62
        var events: [BubbleSimEvent] = []
        var mergedAny = true

        while mergedAny && bubbles.count >= 2 {
            mergedAny = false
            outer: for i in 0..<(bubbles.count - 1) {
                for j in (i + 1)..<bubbles.count {
                    let a = bubbles[i]
                    let b = bubbles[j]
                    let dx = b.position.x - a.position.x
                    let dy = b.position.y - a.position.y
                    let dist = hypot(dx, dy)
                    let touchDist = a.radius + b.radius

                    // Coalesce merge when overlapping cleanly & within max bubble size
                    let combinedR = hypot(a.targetRadius, b.targetRadius)
                    if dist < touchDist * 0.86,
                       a.mergeCooldown <= 0, b.mergeCooldown <= 0,
                       combinedR <= maxMergedR {
                        let areaA = a.radius * a.radius
                        let areaB = b.radius * b.radius
                        let totalArea = max(1, areaA + areaB)
                        let newPos = clamp(
                            CGPoint(
                                x: (a.position.x * areaA + b.position.x * areaB) / totalArea,
                                y: (a.position.y * areaA + b.position.y * areaB) / totalArea
                            ),
                            radius: combinedR,
                            in: metrics.stageSize
                        )
                        let newVel = CGPoint(
                            x: (a.velocity.x * areaA + b.velocity.x * areaB) / totalArea,
                            y: (a.velocity.y * areaA + b.velocity.y * areaB) / totalArea
                        )
                        let axis = Double(atan2(dy, dx))
                        let dominant = areaA >= areaB ? a : b
                        let merged = BubbleBody(
                            id: UUID(),
                            kind: dominant.kind,
                            variant: dominant.variant,
                            position: newPos,
                            velocity: newVel,
                            radius: max(a.radius, b.radius),
                            targetRadius: combinedR,
                            wobbleAmp: reduceMotion ? 0 : 0.24,
                            wobbleVel: 0,
                            wobbleAngle: axis,
                            wobblePhase: dominant.wobblePhase,
                            hexAmp: reduceMotion ? 0 : 0.04,
                            hexPhase: 0,
                            filmAngle: dominant.filmAngle,
                            filmDrift: dominant.filmDrift * 1.15,
                            age: 0,
                            mergeGeneration: max(a.mergeGeneration, b.mergeGeneration) + 1,
                            splitCooldown: 0.22,
                            mergeCooldown: 0.42
                        )
                        bubbles.remove(at: j)
                        bubbles.remove(at: i)
                        bubbles.append(merged)

                        if !reduceMotion {
                            mergeFlashes.append(BubbleMergeFlash(center: newPos, radius: combinedR, axisAngle: axis, lifetime: 0.44))
                            for k in 0..<8 {
                                let ang = axis + Double(k) / 8.0 * Double.pi * 2.0
                                let spd = CGFloat(54 + (k % 2) * 32)
                                droplets.append(BubbleDroplet(
                                    position: CGPoint(x: newPos.x + CGFloat(cos(ang)) * combinedR * 0.65,
                                                      y: newPos.y + CGFloat(sin(ang)) * combinedR * 0.65),
                                    velocity: CGPoint(x: CGFloat(cos(ang)) * spd, y: CGFloat(sin(ang)) * spd),
                                    radius: CGFloat(3.4 + Double(k % 2) * 1.3),
                                    lifetime: 0.42,
                                    colorIndex: k % 4
                                ))
                            }
                        }
                        events.append(.merge(id: merged.id, position: newPos, radius: combinedR))
                        mergedAny = true
                        break outer
                    } else if dist < touchDist && dist > 0.001 {
                        // Elastic cushioned bounce between bubbles
                        let nx = dx / dist
                        let ny = dy / dist
                        let overlap = (touchDist - dist) * 0.5
                        bubbles[i].position.x -= nx * overlap
                        bubbles[i].position.y -= ny * overlap
                        bubbles[j].position.x += nx * overlap
                        bubbles[j].position.y += ny * overlap
                        let rvx = bubbles[j].velocity.x - bubbles[i].velocity.x
                        let rvy = bubbles[j].velocity.y - bubbles[i].velocity.y
                        let vn = rvx * nx + rvy * ny
                        if vn < 0 {
                            let imp = -0.82 * vn
                            bubbles[i].velocity.x -= nx * imp
                            bubbles[i].velocity.y -= ny * imp
                            bubbles[j].velocity.x += nx * imp
                            bubbles[j].velocity.y += ny * imp
                            let axis = Double(atan2(dy, dx))
                            bubbles[i].wobbleAmp = min(0.20, bubbles[i].wobbleAmp + 0.08)
                            bubbles[j].wobbleAmp = min(0.20, bubbles[j].wobbleAmp + 0.08)
                            bubbles[i].wobbleAngle = axis
                            bubbles[j].wobbleAngle = axis
                        }
                    }
                }
            }
        }
        return events
    }

    @discardableResult
    func splitBubble(id: UUID, swipeVector: CGPoint, metrics: BubbleGardenMetrics, reduceMotion: Bool) -> (BubbleBody, BubbleBody)? {
        guard bubbles.count < Self.maxBubbles,
              let idx = bubbles.firstIndex(where: { $0.id == id }) else { return nil }
        let parent = bubbles[idx]
        guard parent.radius >= metrics.baseRadius * 0.86 else { return nil }

        let mag = max(1, hypot(swipeVector.x, swipeVector.y))
        // Separate twins perpendicular to the swipe cut line!
        let perp = CGPoint(x: -swipeVector.y / mag, y: swipeVector.x / mag)
        let childR = max(metrics.baseRadius * 0.56, parent.targetRadius * 0.7071)
        let sep = childR * 1.12
        let axis = Double(atan2(perp.y, perp.x))
        let secondKind = Self.storyKinds[(sequence + 1) % Self.storyKinds.count]
        sequence += 1

        let posA = clamp(CGPoint(x: parent.position.x + perp.x * sep, y: parent.position.y + perp.y * sep),
                         radius: childR, in: metrics.stageSize)
        let posB = clamp(CGPoint(x: parent.position.x - perp.x * sep, y: parent.position.y - perp.y * sep),
                         radius: childR, in: metrics.stageSize)

        let childA = BubbleBody(
            id: UUID(),
            kind: parent.kind,
            variant: parent.variant,
            position: posA,
            velocity: CGPoint(x: parent.velocity.x + perp.x * 78, y: parent.velocity.y + perp.y * 78 - 14),
            radius: childR * 1.06,
            targetRadius: childR,
            wobbleAmp: reduceMotion ? 0 : 0.22,
            wobbleVel: 0,
            wobbleAngle: axis,
            wobblePhase: 0,
            hexAmp: reduceMotion ? 0 : 0.03,
            hexPhase: 0,
            filmAngle: parent.filmAngle,
            filmDrift: 0.75,
            age: 0,
            mergeGeneration: max(0, parent.mergeGeneration - 1),
            splitCooldown: 0.58,
            mergeCooldown: 0.72
        )
        let childB = BubbleBody(
            id: UUID(),
            kind: secondKind,
            variant: (parent.variant + 1) % 3,
            position: posB,
            velocity: CGPoint(x: parent.velocity.x - perp.x * 78, y: parent.velocity.y - perp.y * 78 - 14),
            radius: childR * 1.06,
            targetRadius: childR,
            wobbleAmp: reduceMotion ? 0 : 0.22,
            wobbleVel: 0,
            wobbleAngle: axis,
            wobblePhase: 1.5,
            hexAmp: reduceMotion ? 0 : 0.03,
            hexPhase: 0.7,
            filmAngle: parent.filmAngle + 1.2,
            filmDrift: -0.75,
            age: 0,
            mergeGeneration: max(0, parent.mergeGeneration - 1),
            splitCooldown: 0.58,
            mergeCooldown: 0.72
        )

        bubbles.remove(at: idx)
        bubbles.append(childA)
        bubbles.append(childB)

        if !reduceMotion {
            splitFilaments.append(BubbleSplitFilament(a: posA, b: posB, lifetime: 0.36))
            for k in 0..<8 {
                let t = Double(k) / 7.0
                let mx = posA.x + (posB.x - posA.x) * CGFloat(t)
                let my = posA.y + (posB.y - posA.y) * CGFloat(t)
                let ang = Double(atan2(swipeVector.y, swipeVector.x)) + (k.isMultiple(of: 2) ? 0.3 : -0.3)
                droplets.append(BubbleDroplet(
                    position: CGPoint(x: mx, y: my),
                    velocity: CGPoint(x: CGFloat(cos(ang)) * 64, y: CGFloat(sin(ang)) * 64),
                    radius: CGFloat(3.2 + Double(k % 2) * 1.2),
                    lifetime: 0.44,
                    colorIndex: k % 4
                ))
            }
        }

        return (childA, childB)
    }

    @discardableResult
    func popBubble(id: UUID, metrics: BubbleGardenMetrics, reduceMotion: Bool) -> BubbleSimEvent? {
        guard let idx = bubbles.firstIndex(where: { $0.id == id }) else { return nil }
        let b = bubbles.remove(at: idx)
        let overPond = metrics.isOverPond(b.position)

        if !reduceMotion {
            let dropletCount = b.mergeGeneration > 0 ? 22 : 16
            for i in 0..<dropletCount {
                let ang = Double(i) / Double(dropletCount) * Double.pi * 2.0 + 0.18
                let speed = Double(b.radius) * (2.6 + (i.isMultiple(of: 2) ? 1.35 : 0.75))
                let origin = CGPoint(
                    x: b.position.x + CGFloat(cos(ang)) * b.radius * 0.82,
                    y: b.position.y + CGFloat(sin(ang)) * b.radius * 0.82
                )
                droplets.append(BubbleDroplet(
                    position: origin,
                    velocity: CGPoint(x: CGFloat(cos(ang) * speed), y: CGFloat(sin(ang) * speed) - 24),
                    radius: CGFloat(i.isMultiple(of: 3) ? 5.6 : 3.8),
                    lifetime: 0.56,
                    colorIndex: i % 4
                ))
            }
            if droplets.count > 120 { droplets.removeFirst(droplets.count - 120) }

            let arcCount = 6
            for a in 0..<arcCount {
                let start = Double(a) / Double(arcCount) * Double.pi * 2.0 + 0.12
                snapArcs.append(BubbleSnapArc(
                    center: b.position,
                    radius: b.radius,
                    startAngle: start,
                    sweepAngle: Double.pi * 0.24,
                    colorIndex: a % 4,
                    lifetime: 0.34
                ))
            }
            if snapArcs.count > 36 { snapArcs.removeFirst(snapArcs.count - 36) }

            if overPond {
                pondRipples.append(BubblePondRipple(center: b.position, baseRadius: b.radius, lifetime: 0.76))
                if pondRipples.count > 8 { pondRipples.removeFirst() }
            }

        }

        return .pop(
            id: b.id,
            kind: b.kind,
            variant: b.variant,
            position: b.position,
            radius: b.radius,
            overPond: overPond,
            merged: b.mergeGeneration > 0
        )
    }

    @discardableResult
    func nudgeBubble(id: UUID, dx: CGFloat, dy: CGFloat, metrics: BubbleGardenMetrics) -> Bool {
        guard let idx = bubbles.firstIndex(where: { $0.id == id }) else { return false }
        let prev = bubbles[idx].position
        let next = clamp(
            CGPoint(x: prev.x + dx * metrics.stageSize.width, y: prev.y + dy * metrics.stageSize.height),
            radius: bubbles[idx].radius,
            in: metrics.stageSize
        )
        guard next != prev else { return false }
        bubbles[idx].position = next
        bubbles[idx].wobbleAmp = 0.12
        return true
    }

    private func nearestBubbleIndex(to point: CGPoint, margin: CGFloat) -> Int? {
        var bestIdx: Int?
        var bestDist = CGFloat.infinity
        for i in bubbles.indices {
            let b = bubbles[i]
            let d = hypot(point.x - b.position.x, point.y - b.position.y)
            if d <= b.radius * 1.24 + margin && d < bestDist {
                bestDist = d
                bestIdx = i
            }
        }
        return bestIdx
    }

    private func clamp(_ point: CGPoint, radius: CGFloat, in size: CGSize) -> CGPoint {
        let rim = min(min(size.width, size.height) * 0.48, max(0, radius))
        return CGPoint(
            x: min(size.width - rim, max(rim, point.x)),
            y: min(size.height - rim, max(rim, point.y))
        )
    }

    private static func segmentIntersectsCircle(a: CGPoint, b: CGPoint, center: CGPoint, radius: CGFloat) -> Bool {
        let abx = b.x - a.x
        let aby = b.y - a.y
        let lenSq = abx * abx + aby * aby
        guard lenSq > 0.001 else {
            return hypot(center.x - a.x, center.y - a.y) <= radius
        }
        let t = max(0, min(1, ((center.x - a.x) * abx + (center.y - a.y) * aby) / lenSq))
        let cx = a.x + t * abx
        let cy = a.y + t * aby
        return hypot(center.x - cx, center.y - cy) <= radius
    }

    private static func finite(_ p: CGPoint) -> Bool { p.x.isFinite && p.y.isFinite }
}
