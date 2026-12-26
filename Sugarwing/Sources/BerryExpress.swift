import UIKit

@MainActor enum BerryExpress {
    private static let engine = DeckScene.express.image("runner")
    private static let steam = DeckScene.express.image("steam")
    private static let letter = DeckScene.express.image("mail")
    private static let fruit = DeckScene.express.image("stop")

    static func viaduct(_ ink: CALayer) -> [CALayer] {
        let w = ink.bounds.width, h = ink.bounds.height
        let side = h * 0.19
        // The wheels sit just above the bottom of the 100 x 80 sprite.
        let y = h * 0.60 - side * 0.43
        let train = DeckMotion.sprite(engine, on: ink, at: CGPoint(x: w/2, y: y), width: side)
        var parts = [train]
        for i in 0..<8 {
            let p = CGPoint(x: w * (0.07 + 0.123 * CGFloat(i)), y: y - side * 0.31)
            parts.append(DeckMotion.sprite(steam, on: ink, at: p, width: side*0.38))
        }
        return parts
    }

    static func reveal(_ part: CALayer, index: Int) -> CAAnimation {
        let p = part.position, w = part.bounds.width
        if index == 0 {
            let run = DeckMotion.flight([CGPoint(x: -w/2, y: p.y), CGPoint(x: 2*p.x+w/2, y: p.y)],
                                        turns: [0,0], sizes: [1,1], duration: 1.19)
            run.timingFunction = CAMediaTimingFunction(name: .linear)
            return run
        }
        return puff(p,w)
    }

    private static func puff(_ p: CGPoint, _ w: CGFloat) -> CAAnimation {
        DeckMotion.flight([p,p.offset(-w*0.26,-w*0.56),p.offset(-w*0.78,-w)],
                          turns: [0,-0.13], sizes: [0.28,0.91,1.28], duration: 0.45)
    }

    static func deliver(_ plane: CALayer, _ p: CGPoint, _ r: CGFloat, _ tenth: Bool) {
        for i in 0..<5 {
            let x = r * CGFloat(i-2) * 0.56
            let start = p.offset(x*0.42,-0.21*r)
            let item = DeckMotion.sprite(i.isMultiple(of: 2) ? steam : fruit, on: plane,
                                         at: start, width: r * (i.isMultiple(of: 2) ? 0.57 : 0.32))
            let path = [start,p.offset(x*0.82,-r),p.offset(x*1.33,-r*0.84),p.offset(x*1.48,-r*0.51)]
            item.add(DeckMotion.flight(path, turns: [0,Double(x/r)*1.4], sizes: [0.3,1,1.13],
                                       duration: 0.46), forKey: "whistle")
        }
        if tenth {
            let mail = DeckMotion.sprite(letter, on: plane, at: p, width: r*1.29)
            let path = [p.offset(-r,0),p.offset(-0.35*r,-r),p.offset(0,-0.66*r),p.offset(r,-0.42*r)]
            mail.add(DeckMotion.flight(path, turns: [-0.36,0.13,-0.12,0.32],
                                       sizes: [0.25,1.08,1,0.68], duration: 0.76), forKey: "airmail")
        }
    }

    static func finish(_ train: UIImageView) {
        let p = train.center, w = train.bounds.width
        let path = [p.offset(-2.8*w,0),p.offset(-1.39*w,0),p.offset(-0.27*w,0),p.offset(w*0.07,0),p]
        train.layer.add(DeckMotion.flight(path, turns: [0,-0.05,0,0.14,0],
                                          sizes: [1,1,1,0.93,1], duration: 0.79,
                                          transient: false), forKey: "local")
        let stack = CGPoint(x: w*0.72, y: w*0.12)
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for i in 0..<3 {
            let cloud = DeckMotion.sprite(steam, on: train.layer, at: stack, width: w*0.42)
            let vapor = puff(stack,w*0.42)
            vapor.beginTime = cloud.convertTime(CACurrentMediaTime(), from:nil) + Double(i)*0.16
            CATransaction.begin()
            CATransaction.setCompletionBlock { cloud.removeFromSuperlayer() }
            cloud.add(vapor, forKey: "steam")
            CATransaction.commit()
        }
        CATransaction.commit()
    }
}
