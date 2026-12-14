import Foundation

/// Presentation only. The room remains the sole owner of a plant, bubble or reward.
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

    /// Show air filling the membrane at its final touch target. It never moves
    /// the contact, and no audio input or simulated delay is needed.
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

    /// Pressure shapes the shell only. Its center, hit target and saved
    /// reveal location never change with this presentational transform.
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

    /// For idle, unattached bubbles only. Clamp the drift with center() when using
    /// tight board bounds. Never apply it to a held or seated bubble.
    static func floatingOffset(elapsed: Double, phase: Double = 0, reduceMotion: Bool) -> CGSize {
        guard !reduceMotion, elapsed.isFinite, elapsed >= 0, phase.isFinite else { return .zero }
        let t = elapsed.truncatingRemainder(dividingBy: 4) * .pi / 2
        let seed = phase.truncatingRemainder(dividingBy: 2 * .pi)
        return CGSize(width: 3 * sin(t + seed), height: 5 * cos(t + seed))
    }

    /// One short sparkle; this value controls only its size, not bubble lifetime.
    static func popScale(elapsed: Double, reduceMotion: Bool) -> CGFloat {
        guard elapsed.isFinite, elapsed >= 0, elapsed < 0.32 else { return 0 }
        if reduceMotion { return 1 }
        return 1 - CGFloat(elapsed / 0.32)
    }

    private static func finite(_ p: CGPoint) -> Bool { p.x.isFinite && p.y.isFinite }
}
