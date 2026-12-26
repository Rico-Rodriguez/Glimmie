import UIKit

@MainActor enum StarCamp {
    private static let meteor = DeckScene.camp.image("meteor")
    private static let star = DeckScene.camp.image("stop")
    private static let fire = DeckScene.camp.image("fire")

    static func sky(_ ink: CALayer) -> [CALayer] {
        let w = ink.bounds.width, h = ink.bounds.height
        return (0..<6).map { i in
            let x = CGFloat([0.38, 0.88, 0.62, 0.49, 0.92, 0.69][i])
            let y = CGFloat([0.14, 0.25, 0.07, 0.48, 0.55, 0.67][i])
            let width = h * (i.isMultiple(of: 2) ? 0.19 : 0.13)
            return DeckMotion.sprite(meteor, on: ink, at: CGPoint(x: x*w, y: y*h), width: width)
        }
    }

    static func reveal(_ part: CALayer) -> CAAnimation {
        let p = part.position, d = part.bounds.width
        return DeckMotion.flight([p, p.offset(-0.83*d,0.38*d), p.offset(-1.8*d,0.82*d)],
                                 turns: [-0.29,-0.29], sizes: [0.35,1,0.86], duration: 0.66)
    }

    static func sparks(_ plane: CALayer, _ p: CGPoint, _ r: CGFloat, _ tenth: Bool) {
        let count = tenth ? 9 : 5
        for i in 0..<count {
            let dx = (2 * CGFloat(i) / CGFloat(count-1) - 1) * r
            let dy = -r * (i.isMultiple(of: 2) ? 1.12 : 0.81)
            let spark = DeckMotion.sprite(star, on: plane, at: p, width: r * 0.26)
            let path = [p.offset(0,0.24*r), p.offset(dx*0.34,dy*0.35),
                        p.offset(dx*0.78,dy), p.offset(dx,dy-r*0.12)]
            spark.add(DeckMotion.flight(path, turns: [0,0.65,1.24], sizes: [0.18,1.1,0.32],
                                        duration: tenth ? 0.63 : 0.42), forKey: "ember")
        }
        if tenth {
            let flame = DeckMotion.sprite(fire, on: plane, at: p, width: 1.08*r)
            flame.add(DeckMotion.flight([p,p.offset(0,-0.28*r),p.offset(0,-0.2*r)],
                                        turns: [0,-0.12,0.1,0], sizes: [0.1,1.2,0.94,1.1,0.6],
                                        duration: 0.74), forKey: "campfire")
        }
    }

    static func finish(_ kitten: UIImageView) {
        let p = kitten.center, w = kitten.bounds.width
        let arc = [p.offset(-2*w,0), p.offset(-1.44*w,-0.67*w), p.offset(-0.62*w,-0.75*w),
                   p.offset(-0.09*w,-0.1*w), p]
        kitten.layer.add(DeckMotion.flight(arc, turns: [-0.4,-0.16,0.38,-0.16,0],
                                           sizes: [0.48,1,1.08,1], duration: 0.8,
                                           transient: false), forKey: "moonrise")
    }
}
