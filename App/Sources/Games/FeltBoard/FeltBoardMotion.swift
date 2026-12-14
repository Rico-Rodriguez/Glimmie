import Foundation

/// Input and presentation math only. No placement or reward mutation.
struct FeltBoardMotion {
    struct Pose {
        let angleDegrees: Double
        let scale: CGSize
        /// Strength of a matte crease at the held corner.
        let crease: CGFloat
    }

    static let threshold: CGFloat = 12
    static let detachDistance: CGFloat = 34
    private(set) var excursion: CGFloat = 0
    private let contact: CGPoint
    private let offset: CGSize

    init(contact: CGPoint, center: CGPoint) {
        self.contact = Self.finite(contact) ? contact : .zero
        if Self.finite(contact) && Self.finite(center) {
            let dx = center.x - contact.x, dy = center.y - contact.y
            offset = dx.isFinite && dy.isFinite ? CGSize(width: dx, height: dy) : .zero
        } else { offset = .zero }
    }

    var didDrag: Bool { excursion >= Self.threshold }
    var liftProgress: CGFloat {
        min(1, max(0, (excursion - Self.threshold) / (Self.detachDistance - Self.threshold)))
    }

    /// Exact latest grip point. Only the board boundary constrains the center.
    mutating func follow(_ point: CGPoint, in box: CGRect, radius: CGFloat) -> CGPoint? {
        guard Self.finite(point), box.width > 0, box.height > 0,
              box.minX.isFinite, box.maxX.isFinite, box.minY.isFinite, box.maxY.isFinite else { return nil }
        let x = point.x + offset.width, y = point.y + offset.height
        guard x.isFinite, y.isFinite else { return nil }
        let travel = min(Self.detachDistance, hypot(point.x - contact.x, point.y - contact.y))
        excursion = max(excursion, travel)
        let inset = min(min(box.width, box.height) / 2, radius.isFinite ? max(0, radius) : 0)
        return CGPoint(x: min(box.maxX - inset, max(box.minX + inset, x)),
                       y: min(box.maxY - inset, max(box.minY + inset, y)))
    }

    static func flex(progress: CGFloat, reduceMotion: Bool) -> Pose {
        let t = progress.isFinite ? min(1, max(0, progress)) : 0
        let um = reduceMotion ? 0 : 4 * t * (1 - t)
        return Pose(angleDegrees: Double(-5 * um),
                    scale: CGSize(width: 1 + 0.026 * um, height: 1 - 0.14 * um), crease: um)
    }

    /// Short, monotone fabric compression. Anchor at the seating edge.
    static func settle(elapsed: Double, reduceMotion: Bool) -> CGSize {
        guard elapsed.isFinite, elapsed >= 0, elapsed < 0.24, !reduceMotion else { return CGSize(width: 1, height: 1) }
        let t = CGFloat(1 - elapsed / 0.24)
        return CGSize(width: 1 + 0.04 * t * t, height: 1 - 0.09 * t * t)
    }

    private static func finite(_ p: CGPoint) -> Bool { p.x.isFinite && p.y.isFinite }
}
