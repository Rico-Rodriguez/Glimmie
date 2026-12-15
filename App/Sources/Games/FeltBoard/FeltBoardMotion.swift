import Foundation

/// Input and presentation math only. No placement or reward mutation.
struct FeltBoardMotion {
    static let threshold: CGFloat = 12
    private(set) var excursion: CGFloat = 0
    private let contact: CGPoint
    private let offset: CGSize

    init(contact: CGPoint, center: CGPoint) {
        self.contact = Self.finite(contact) ? contact : .zero
        if Self.finite(contact) && Self.finite(center) {
            let dx = center.x - contact.x, dy = center.y - contact.y
            offset = dx.isFinite && dy.isFinite ? CGSize(width: dx, height: dy) : .zero
        } else {
            offset = .zero
        }
    }

    var didDrag: Bool { excursion >= Self.threshold }

    /// Map a live press to the local material, without drifting it to the
    /// center or letting a stroke paint across onto the board.
    static func napPoint(finger: CGPoint, center: CGPoint, side: CGFloat) -> CGPoint? {
        guard finite(finger), finite(center), side.isFinite, side > 0 else { return nil }
        let x = (finger.x - center.x) / side
        let y = (finger.y - center.y) / side
        guard hypot(x, y) <= 0.46 else { return nil }
        return CGPoint(x: 0.5 + x, y: 0.5 + y)
    }

    /// Nap follows the finger's short rub direction. A press stays neutral.
    static func napAngle(from start: CGPoint, to finger: CGPoint) -> Double {
        guard finite(start), finite(finger) else { return 0 }
        let dx = finger.x - start.x, dy = finger.y - start.y
        guard dx.isFinite, dy.isFinite, hypot(dx, dy) >= 7 else { return 0 }
        return atan2(Double(dy), Double(dx))
    }

    /// Exact latest grip point. Only the container box constrains the center.
    mutating func follow(_ point: CGPoint, in box: CGRect, radius: CGFloat) -> CGPoint? {
        guard Self.finite(point), box.width > 0, box.height > 0,
              box.minX.isFinite, box.maxX.isFinite, box.minY.isFinite, box.maxY.isFinite else { return nil }
        let x = point.x + offset.width, y = point.y + offset.height
        guard x.isFinite, y.isFinite else { return nil }
        let travel = min(Self.threshold, hypot(point.x - contact.x, point.y - contact.y))
        excursion = max(excursion, travel)
        let inset = min(min(box.width, box.height) / 2, radius.isFinite ? max(0, radius) : 0)
        return CGPoint(x: min(box.maxX - inset, max(box.minX + inset, x)),
                       y: min(box.maxY - inset, max(box.minY + inset, y)))
    }

    /// Short, monotone cushioned wool compression. Anchor at the seating edge, zero bounce.
    static func settle(elapsed: Double, reduceMotion: Bool) -> CGSize {
        guard elapsed.isFinite, elapsed >= 0, elapsed < 0.24, !reduceMotion else { return CGSize(width: 1, height: 1) }
        let t = CGFloat(1 - elapsed / 0.24)
        return CGSize(width: 1 + 0.036 * t * t, height: 1 - 0.082 * t * t)
    }

    private static func finite(_ p: CGPoint) -> Bool { p.x.isFinite && p.y.isFinite }
}
