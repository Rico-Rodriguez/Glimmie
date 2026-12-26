import UIKit

/// Porcelain service and posted letters share lifecycle, but have separate gestures.
@MainActor enum CorrespondenceMotion {
    static func prepare(_ ink: CALayer, scene: DeckScene) -> [CALayer] {
        (0..<5).map { i in
            DeckMotion.sprite(scene.image(scene == .tea ? "wisp" : "accent"), on: ink,
                at: CGPoint(x: ink.bounds.width * (0.22 + CGFloat(i) * 0.14),
                            y: ink.bounds.height * (scene == .tea ? 0.66 : 0.45)),
                width: ink.bounds.height * (scene == .tea ? 0.07 : 0.13))
        }
    }

    static func reveal(_ part: CALayer, index: Int, tea: Bool) -> CAAnimation {
        let p = part.position, w = part.bounds.width
        let path = tea ? [p, p.offset(-w*0.4,-w), p.offset(w*0.4,-2*w), p.offset(0,-3*w)]
            : [p.offset(-2*w,w), p.offset(-w,-w*0.3), p.offset(w,-w*0.7), p.offset(2*w,-w)]
        return DeckMotion.flight(path, turns: tea ? [0,-0.12,0.12,0] : [-0.4,0.2,-0.1,0.3],
                                 sizes: [0.5,0.9,1,0.7], duration: 0.72 + Double(index)*0.035)
    }

    static func land(_ scene: DeckScene, _ plane: CALayer, _ p: CGPoint, _ r: CGFloat, _ tenth: Bool) {
        let tea = scene == .tea
        for i in 0..<4 {
            let side: CGFloat = i.isMultiple(of: 2) ? -1 : 1
            let part = DeckMotion.sprite(scene.image(tea ? "wisp" : "stop"), on: plane, at: p, width: r*0.32)
            let path = tea ? [p, p.offset(side*r*0.3,-r*0.5), p.offset(side*r*0.6,-r*1.2)]
                : [p.offset(side*r,-r*0.6), p.offset(side*r*0.4,0), p]
            part.add(DeckMotion.flight(path, turns: tea ? [0,0.2,-0.1] : [-0.5,0,0.1],
                sizes: [0.3,1,tea ? 0.6 : 0.9], duration: 0.5+Double(i)*0.04), forKey: "service")
        }
        if tenth {
            let gift = DeckMotion.sprite(scene.image("gift"), on: plane, at: p, width: r*1.25)
            let path = tea ? [p.offset(-r,-r),p.offset(0,-r*0.8),p.offset(r*0.3,-r*0.6),p.offset(r,-r)]
                : [p.offset(-r*1.4,r),p.offset(0,-r),p.offset(r*0.2,-r*0.6),p.offset(r*1.2,-r*1.3)]
            gift.add(DeckMotion.flight(path, turns: tea ? [0,0.4,0.4,0] : [-0.3,0.2,0,0.3],
                sizes: [0.5,1,1,0.6], duration: 0.82), forKey: tea ? "pour" : "dispatch")
        }
    }

    static func finish(_ runner: UIImageView, tea: Bool) {
        let p = runner.center, w = runner.bounds.width
        let path = tea ? [p,p.offset(-w*0.2,-w*0.15),p.offset(w*0.1,-w*0.1),p]
            : [p.offset(-2*w,w*0.3),p.offset(-w,-w*0.6),p.offset(-w*0.2,-w*0.2),p]
        runner.layer.add(DeckMotion.flight(path, turns: tea ? [0,0.35,-0.12,0] : [-0.3,0.2,-0.1,0],
            sizes: [0.8,1.05,1,1], duration: 0.81, transient: false), forKey: tea ? "lastPour" : "delivered")
    }
}
