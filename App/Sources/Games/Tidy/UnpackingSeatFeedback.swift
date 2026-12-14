import CoreGraphics

/// Render the world's one physical contact response without creating a
/// second animation, particle trail, sound, vibration or reward.
enum UnpackingSeatFeedback {
    enum Surface { case cloth, paper, wood, hard }

    struct Contact {
        let impulse: CGFloat
        let volume: Float
        let rate: Float
        let soft: Bool
        let glints: Int
    }

    /// One quiet confirmation per actual seat; do not call for a lift or miss.
    static func contact(_ surface: Surface, combo: Int) -> Contact {
        let pitch = Float(min(4, max(0, combo))) * 0.022
        switch surface {
        case .cloth: return Contact(impulse: -4.6, volume: 0.49, rate: 0.91 + pitch, soft: true, glints: 3)
        case .paper: return Contact(impulse: -2.9, volume: 0.42, rate: 1.04 + pitch, soft: true, glints: 3)
        case .wood: return Contact(impulse: -3.6, volume: 0.53, rate: 0.96 + pitch, soft: false, glints: 4)
        case .hard: return Contact(impulse: -2.5, volume: 0.48, rate: 1.02 + pitch, soft: false, glints: 4)
        }
    }
    struct Pose {
        let scale: CGSize
        let offsetY: CGFloat
    }

    static func pose(squash: CGFloat, lift: CGFloat, footY: CGFloat, reduceMotion: Bool) -> Pose {
        let safeLift = lift.isFinite ? min(1, max(0, lift)) : 0
        let growth = reduceMotion ? 1 : 1 + 0.1 * safeLift
        let spring = squash.isFinite && !reduceMotion ? max(-0.32, min(0.32, squash)) : 0
        let scale = CGSize(width: (1 - spring * 0.55) * growth, height: (1 + spring) * growth)
        let foot = footY.isFinite ? footY : 0
        return Pose(scale: scale, offsetY: foot * (1 - scale.height))
    }
}
