import UIKit

enum PartyParade {
    static func crossesTenth(placed: Int, landing: Int) -> Bool {
        placed / 10 > (placed - landing) / 10
    }
}

@MainActor extension PartyParade {
    private static let notes = (0..<3).map { DeckScene.party.image("note" + String($0)) }
    private static let cake = DeckScene.party.image("cake")

    // The first two layers are tethered balloons. The others carry the
    // response from the band up the street, clipped by the exposed liner.
    static func reveal(_ part: CALayer, index: Int) -> CAAnimation {
        let p = part.position, w = part.bounds.width
        let sway = index.isMultiple(of:2) ? w * 0.16 : -w * 0.16
        let rise = CAKeyframeAnimation(keyPath:"position")
        rise.calculationMode = .cubic
        if index < 2 {
            rise.values = [p, p.offset(sway,-0.53*w), p.offset(-sway,0.08*w), p.offset(0,-0.12*w), p]
            rise.duration = 1.04
            return rise
        }
        rise.values = [p,p.offset(2*sway,-w),p.offset(-2*sway,-2*w),p.offset(0,-3*w)]
        return accent(rise, turns:[-0.18,0.24,-0.1,0], duration:0.68)
    }

    private static func accent(_ move: CAKeyframeAnimation, turns: [Double], duration: Double) -> CAAnimationGroup {
        let tip = CAKeyframeAnimation(keyPath:"transform.rotation.z")
        tip.values = turns
        let scale = CAKeyframeAnimation(keyPath:"transform.scale")
        scale.values = [0.35,1.15,0.94,1]
        let fade = CAKeyframeAnimation(keyPath:"opacity")
        fade.values = [0,1,1,0]
        fade.keyTimes = [0,0.10,0.74,1]
        let group = CAAnimationGroup()
        group.duration = duration
        group.animations = [move,tip,scale,fade]
        for step in [move,tip,scale,fade] { step.duration = duration }
        return group
    }

    // A single fan of notes per drop, even when the lead brings friends.
    static func play(on board: UIView, at seat: CGRect, placed: Int, landing: Int) {
        guard UIView.areAnimationsEnabled, !UIAccessibility.isReduceMotionEnabled else { return }
        let big = crossesTenth(placed:placed, landing:landing)
        let count = big ? 10 : 5
        let center = CGPoint(x:seat.midX, y:seat.midY)
        let r = min(seat.width,seat.height)*0.45
        let plane = CALayer()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        CATransaction.setCompletionBlock { plane.removeFromSuperlayer() }
        plane.frame = board.bounds
        board.layer.addSublayer(plane)
        for i in 0..<(big ? count+1 : count) {
            let badge = i == count
            let image = badge ? cake : notes[i%3]
            let size = r * (badge ? 1.20 : 0.52)
            let sprite = CALayer()
            sprite.bounds.size = CGSize(width:size, height:size*image.size.height/image.size.width)
            sprite.contents = image.cgImage
            sprite.opacity = 0
            plane.addSublayer(sprite)
            let move = CAKeyframeAnimation(keyPath:"position")
            move.calculationMode = .cubic
            let spread = 2*CGFloat(i)/CGFloat(count-1) - 1
            if badge {
                move.values = [center,center.offset(0,-0.64*r),center.offset(0,-0.38*r),center.offset(0,-0.47*r)]
            } else {
                let dx = spread*r*(big ? 1.64 : 1.14)
                let dy = -r*((big ? 1.62 : 1.12) - 0.67*abs(spread))
                move.values = [center,center.offset(dx*0.5,dy*0.83),center.offset(dx,dy),center.offset(dx*1.2,dy+0.53*r)]
            }
            let turns = badge ? [0.14,-0.08,0.06,0] : [-0.3,0.14,0.4,0.65].map { $0*Double(spread) }
            sprite.add(accent(move, turns:turns, duration:big ? 0.74 : 0.42), forKey:"fanfare")
        }
        CATransaction.commit()
    }

    static func finish(_ duck: UIImageView) {
        let p = duck.center, w = duck.bounds.width
        let step = CAKeyframeAnimation(keyPath:"position")
        step.values = [p.offset(-1.8*w,0),p.offset(-1.38*w,-0.3*w),p.offset(-w,0),
                       p.offset(-0.58*w,-0.35*w),p.offset(-0.24*w,0),p.offset(0,-0.46*w),p]
        step.calculationMode = .cubic
        let rock = CAKeyframeAnimation(keyPath:"transform.rotation.z")
        rock.values = [0,-0.23,0.16,-0.23,0.16,-0.14,0]
        let bounce = CAKeyframeAnimation(keyPath:"transform.scale")
        bounce.values = [1,1.03,0.94,1.04,0.92,1.22,1]
        for action in [step,rock,bounce] {
            action.duration = 0.80
            duck.layer.add(action, forKey:action.keyPath)
        }
    }
}
