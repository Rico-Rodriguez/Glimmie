import Foundation

/// A quick gesture can first exceed tap slop in onEnded. It must still
/// land on the same forgiving cup/plate as an already-visible drag.
enum FairyTeaDockContact {
    enum Intent: Equatable { case tap, drop, miss }

    static func resolve(started: Bool, translation: CGSize, finger: CGPoint,
                        lifted: CGPoint, target: CGPoint, reach: CGFloat) -> Intent {
        if !started, hypot(translation.width, translation.height) < 12 { return .tap }
        let fingerDistance = hypot(finger.x - target.x, finger.y - target.y)
        let liftedDistance = hypot(lifted.x - target.x, lifted.y - target.y)
        return min(fingerDistance, liftedDistance) <= reach ? .drop : .miss
    }
}
