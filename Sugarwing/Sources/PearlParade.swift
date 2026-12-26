import UIKit

@MainActor enum PearlParade {
    private static let fish = DeckScene.pearl.image("fish")
    private static let bubble = DeckScene.pearl.image("bubble")
    private static let pearl = DeckScene.pearl.image("stop")
    private static let crown = DeckScene.pearl.image("tiara")

    static func school(_ ink: CALayer) -> [CALayer] {
        let w = ink.bounds.width, h = ink.bounds.height
        return (0..<9).map { i in
            let x = w * (0.07 + CGFloat(i % 3) * 0.29)
            let y = h * (0.25 + CGFloat(i / 3) * 0.28)
            let width = h * (i.isMultiple(of: 2) ? 0.12 : 0.084)
            return DeckMotion.sprite(fish, on: ink, at: CGPoint(x: x, y: y), width: width)
        }
    }

    static func reveal(_ part: CALayer, index: Int) -> CAAnimation {
        let p = part.position, w = part.bounds.width
        let rise = index.isMultiple(of: 2) ? -w*0.47 : w*0.47
        let path = [p,p.offset(w,rise),p.offset(2*w,0),p.offset(3*w,rise)]
        return DeckMotion.flight(path, turns: [-0.25,0.18,-0.22,0.16],
                                 sizes: [0.68,1,0.93,0.66], duration: 0.84)
    }

    static func bubbles(_ plane: CALayer, _ p: CGPoint, _ r: CGFloat, _ tenth: Bool) {
        let count = tenth ? 10 : 6
        for i in 0..<count {
            let side: CGFloat = i.isMultiple(of: 2) ? -1 : 1
            let x = r * side * (0.43 + CGFloat(i/2)*0.17)
            let y = -r * (0.68 + 0.23 * CGFloat(i%3))
            let path = [p.offset(0,r*0.31),p.offset(x,0),p.offset(x*0.78,y*0.55),p.offset(x,y)]
            let bead = DeckMotion.sprite(i%3 == 0 ? pearl : bubble, on: plane,
                                         at: p, width: r * (i%3 == 0 ? 0.21 : 0.34))
            bead.add(DeckMotion.flight(path, turns: [0,0.14,0], sizes: [0.15,0.89,1.12,0.67],
                                       duration: 0.44 + 0.06*Double(i%4)), forKey: "foam")
        }
        if tenth {
            let tiara = DeckMotion.sprite(crown, on: plane, at: p, width: r*1.24)
            let path = [p,p.offset(0,-r*1.17),p.offset(0,-r*0.76),p.offset(0,-r*0.84)]
            tiara.add(DeckMotion.flight(path, turns: [-0.27,0.18,-0.08,0],
                                        sizes: [0.27,1.14,1,0.95], duration: 0.78), forKey: "coronation")
        }
    }

    static func finish(_ oyster: UIImageView) {
        let p = oyster.center, w = oyster.bounds.width
        let path = [p.offset(-1.45*w,w),p.offset(-w,-0.35*w),p.offset(-0.56*w,0.13*w),
                    p.offset(-0.13*w,-0.24*w),p]
        oyster.layer.add(DeckMotion.flight(path, turns: [0.38,-0.29,0.23,-0.12,0],
                                           sizes: [0.56,1.12,0.92,1.06,1], duration: 0.81,
                                           transient: false), forKey: "surf")
    }
}
