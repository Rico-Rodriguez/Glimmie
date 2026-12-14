import CoreGraphics

/// Render the world's one physical contact response without creating a
/// second animation, particle trail, sound, vibration or reward.
enum UnpackingSeatFeedback {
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
