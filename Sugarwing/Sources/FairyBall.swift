import UIKit

enum FairyBall {
    // A joined landing can jump straight from nine to eleven.
    static func crossesTenth(placed: Int, landing: Int) -> Bool {
        placed / 10 > (placed - landing) / 10
    }
}

@MainActor extension FairyBall {
    private static let petal = DeckScene.ball.image("petal")
    private static let crown = DeckScene.ball.image("crown")

    // Transient art lives on the board above the completed drop. Nothing
    // is drawn into the vinyl, stored in a save or triggered on restore.
    static func dance(on board: UIView, at seat: CGRect, placed: Int, landing: Int) {
        guard UIView.areAnimationsEnabled, !UIAccessibility.isReduceMotionEnabled else { return }
        let royal = crossesTenth(placed: placed, landing: landing)
        let center = CGPoint(x: seat.midX, y: seat.midY)
        let radius = min(seat.width, seat.height) * 0.45
        let plane = CALayer()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        CATransaction.setCompletionBlock { plane.removeFromSuperlayer() }
        plane.frame = board.bounds
        board.layer.addSublayer(plane)
        let count = royal ? 12 : 6
        for i in 0..<count {
            let a = CGFloat(i) * 2 * .pi / CGFloat(count)
            func point(_ turn: CGFloat, _ distance: CGFloat) -> CGPoint {
                center.offset(cos(a+turn)*radius*distance,sin(a+turn)*radius*distance)
            }
            let side = radius * (i.isMultiple(of: 2) ? 0.30 : 0.22)
            let path = [point(0,0.34),point(0.65,0.83),point(1.05,1.04),point(1.34,1.15)]
            flourish(petal, in: plane, path: path, width: side, turn: a, duration: royal ? 0.61 : 0.40)
        }
        if royal {
            let path = [center,center.offset(0,-radius*0.90),center.offset(0,-radius*0.71),
                        center.offset(0,-radius*0.98)]
            flourish(crown, in: plane, path: path, width: radius*1.10, turn: nil, duration: 0.72)
        }
        CATransaction.commit()
    }

    private static func flourish(_ image: UIImage, in plane: CALayer, path: [CGPoint],
                                  width: CGFloat, turn: CGFloat?, duration: Double) {
        let layer = CALayer()
        layer.bounds.size = CGSize(width: width, height: width * image.size.height/image.size.width)
        layer.contents = image.cgImage
        layer.opacity = 0
        plane.addSublayer(layer)
        let move = CAKeyframeAnimation(keyPath: "position")
        move.values = path
        move.calculationMode = .cubic
        let twist = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        if let turn {
            twist.values = [turn,turn+1.1,turn+2.2,turn+3.3]
        } else {
            twist.values = [-0.32,0.15,-0.06,0]
        }
        let scale = CAKeyframeAnimation(keyPath: "transform.scale")
        scale.values = [0.25,1.17,1,0.82]
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0,1,1,0]
        fade.keyTimes = [0,0.12,0.71,1]
        let group = CAAnimationGroup()
        let steps = [move,twist,scale,fade]
        for step in steps { step.duration = duration }
        group.animations = steps
        group.duration = duration
        layer.add(group, forKey: "waltz")
    }

    static func finish(_ dancer: UIImageView) {
        let p = dancer.center, w = dancer.bounds.width
        let glide = CAKeyframeAnimation(keyPath: "position")
        glide.values = [p.offset(-1.7*w,0),p.offset(-1.23*w,-0.47*w),p.offset(-0.70*w,-0.64*w),
                        p.offset(-0.17*w,0),p.offset(-0.06*w,0.08*w),p]
        glide.calculationMode = .cubic
        let turn = CAKeyframeAnimation(keyPath: "transform.rotation.y")
        turn.values = [0,0.8,3.6,2*Double.pi,2*Double.pi,2*Double.pi]
        let bow = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        bow.values = [-0.16,0.10,0,0,-0.37,0]
        for step in [glide,turn,bow] {
            step.duration = 0.80
            step.keyTimes = [0,0.22,0.42,0.67,0.84,1]
            dancer.layer.add(step, forKey: step.keyPath)
        }
    }
}
