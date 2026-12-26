import UIKit

/// A single gesture can seat several dies at once. Only the lead plays the accent.
enum DeckMotion {
    static func crossesTenth(placed: Int, landing: Int) -> Bool {
        placed / 10 > (placed - landing) / 10
    }
}

@MainActor extension DeckMotion {
    static func sprite(_ art: UIImage, on parent: CALayer, at center: CGPoint, width: CGFloat) -> CALayer {
        let part = CALayer()
        part.bounds.size = CGSize(width: width, height: width * art.size.height / art.size.width)
        part.position = center
        part.contents = art.cgImage
        part.opacity = 0
        parent.addSublayer(part)
        return part
    }

    static func flight(_ path: [CGPoint], turns: [Double], sizes: [Double],
                       duration: Double, transient: Bool = true) -> CAAnimationGroup {
        let move = CAKeyframeAnimation(keyPath: "position")
        move.values = path
        move.calculationMode = .cubic
        let turn = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        turn.values = turns
        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = sizes
        var steps = [move, turn, scale]
        if transient {
            let glow = CAKeyframeAnimation(keyPath: "opacity")
            glow.values = [0, 1, 1, 0]
            glow.keyTimes = [0, 0.14, 0.72, 1]
            steps.append(glow)
        }
        let group = CAAnimationGroup()
        for step in steps { step.duration = duration }
        group.duration = duration
        group.animations = steps
        return group
    }

    // Model opacity remains zero. Restore, rotation and cancelled animations
    // cannot leave a frame of the accent on the sheet.
    static func land(_ scene: DeckScene, on board: UIView, at seat: CGRect, placed: Int, landing: Int) {
        guard UIView.areAnimationsEnabled, !UIAccessibility.isReduceMotionEnabled else { return }
        let tenth = crossesTenth(placed: placed, landing: landing)
        let center = CGPoint(x: seat.midX, y: seat.midY)
        let radius = min(seat.width, seat.height) * 0.45
        let plane = CALayer()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        CATransaction.setCompletionBlock { plane.removeFromSuperlayer() }
        plane.frame = board.bounds
        board.layer.addSublayer(plane)
        switch scene {
        case .tea, .invitations: CorrespondenceMotion.land(scene, plane, center, radius, tenth)
        case .pearl: PearlParade.bubbles(plane, center, radius, tenth)
        case .express: BerryExpress.deliver(plane, center, radius, tenth)
        case .camp: StarCamp.sparks(plane, center, radius, tenth)
        default: break
        }
        CATransaction.commit()
    }
}
