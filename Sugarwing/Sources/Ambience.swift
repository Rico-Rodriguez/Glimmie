import UIKit

// Per-sheet atmosphere. Data first: a themed sheet is one entry in
// forPage(_:), never a new system. A nil ambience means the sheet keeps
// exactly the behaviour it shipped with, byte for byte.
struct Ambience {
    enum Style { case honey }
    let style: Style
    let moteGold: UIColor
    let puffCream: UIColor
    let poolDeep: UIColor
    let poolLight: UIColor
    let sheenGold: UIColor
    let moteCount: Int

    // The sheet currently on the table. Set by Game.table, cleared on
    // every rebuild, read by the Sparkle router.
    static var current: Ambience?

    static func forPage(_ page: Int) -> Ambience? {
        // Sheet sample, Dec 23 2026 (user ruling): a themed sheet
        // is a sticker sheet lying on a table, not a living scene.
        // No sheet carries a living layer any more: the honey entry
        // is gone, so the motes, drips, pool and bee guide never
        // engage, and Honey Hollow plays with exactly the behaviour
        // every unthemed sheet ships with. The theme lives in the
        // sheet's own art and in the themed table it lies on (see
        // Game.rebuild). The machinery stays compiled for the day
        // a sheet earns it back.
        return nil
    }
}

// Authored art the sheet-on-table presentation loads from Media.
// Files sit next to the other sheet art; a missing file simply
// leaves the shared presentation in place, so the board never
// breaks.
enum AuthoredArt {
    private static func load(_ name: String) -> UIImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png",
                                        subdirectory: "Media") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }
    // The themed wooden table the Honey Hollow sheet lies on
    // (honeycomb and drips at the frame edges, plain wood under
    // the sheet). Game.rebuild uses it as the desk for the honey
    // page only.
    static let tableHoney = load("table_honey")
}

// The living layer of a themed sheet: drifting motes, slow drips on the
// top edge and the pool along the bottom. It sits at board subview index
// 0, above the printed liner and below every sticker, and never takes a
// touch. Everything here is calm on purpose: no flashing, nothing fast.
final class AmbienceLayer: UIView {
    let ambience: Ambience
    private let pool = CAShapeLayer()
    private let poolShine = CAGradientLayer()
    private var progress: CGFloat = 0
    private var started = false

    init(ambience: Ambience, frame: CGRect) {
        self.ambience = ambience
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        pool.fillColor = ambience.poolDeep.cgColor
        pool.anchorPoint = CGPoint(x: 0.5, y: 1)
        pool.bounds = bounds
        pool.position = CGPoint(x: bounds.midX, y: bounds.maxY)
        layer.addSublayer(pool)
        poolShine.colors = [UIColor.white.withAlphaComponent(0).cgColor,
                            UIColor.white.withAlphaComponent(0.28).cgColor,
                            ambience.poolLight.withAlphaComponent(0.12).cgColor]
        poolShine.startPoint = CGPoint(x: 0, y: 0)
        poolShine.endPoint = CGPoint(x: 0, y: 1)
        layer.addSublayer(poolShine)
        layoutPool()
    }
    required init?(coder: NSCoder) { fatalError() }

    private var surfaceY: CGFloat {
        bounds.height * (1 - (0.035 + 0.045 * progress))
    }

    // One fixed sample count, so a level change can animate path to path.
    private func poolPath() -> CGPath {
        let path = UIBezierPath()
        let w = bounds.width, y = surfaceY, samples = 48
        path.move(to: CGPoint(x: 0, y: y))
        for i in 1...samples {
            let x = w * CGFloat(i) / CGFloat(samples)
            let wave = sin(x / w * .pi * 3 + 0.7) * 1.7 + sin(x / w * .pi * 7) * 0.7
            path.addLine(to: CGPoint(x: x, y: y + wave))
        }
        path.addLine(to: CGPoint(x: w, y: bounds.height))
        path.addLine(to: CGPoint(x: 0, y: bounds.height))
        path.close()
        return path.cgPath
    }

    private func layoutPool() {
        pool.path = poolPath()
        let h = bounds.height - surfaceY
        poolShine.frame = CGRect(x: 0, y: surfaceY - 1, width: bounds.width, height: h * 0.55)
    }

    func setProgress(_ value: CGFloat, animated: Bool) {
        let old = poolPath()
        progress = value.clamped(0, 1)
        let new = poolPath()
        if animated && !UIAccessibility.isReduceMotionEnabled {
            let rise = CABasicAnimation(keyPath: "path")
            rise.fromValue = old; rise.toValue = new
            rise.duration = 0.7; rise.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            pool.add(rise, forKey: "rise")
        }
        pool.path = new
        let h = bounds.height - surfaceY
        poolShine.frame = CGRect(x: 0, y: surfaceY - 1, width: bounds.width, height: h * 0.55)
    }

    // A placed sticker plops into the pool: two soft rings on the surface
    // under it, and the level creeps up with the sheet's progress.
    func notePlacement(x: CGFloat, progress: CGFloat) {
        setProgress(progress, animated: true)
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        for i in 0..<2 {
            let ring = CAShapeLayer()
            ring.path = UIBezierPath(ovalIn: CGRect(x: -7, y: -2.5, width: 14, height: 5)).cgPath
            ring.position = CGPoint(x: x.clamped(10, bounds.width - 10), y: surfaceY + 1)
            ring.strokeColor = ambience.poolLight.cgColor
            ring.fillColor = UIColor.clear.cgColor
            ring.lineWidth = 1.6
            ring.opacity = 0
            layer.addSublayer(ring)
            let grow = CABasicAnimation(keyPath: "transform.scale")
            grow.fromValue = 0.4; grow.toValue = 3.4
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0.85, 0]; fade.keyTimes = [0, 0.25, 1]
            for anim in [grow, fade] as [CAAnimation] {
                anim.duration = 0.9; anim.beginTime = CACurrentMediaTime() + Double(i) * 0.18
                anim.isRemovedOnCompletion = true
                ring.add(anim, forKey: nil)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { ring.removeFromSuperlayer() }
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil, !started else { return }
        started = true
        guard !UIAccessibility.isReduceMotionEnabled else { return }
        makeMotes()
        makeDrips()
        // The pool breathes, barely: a slow swell around its bottom edge.
        let swell = CABasicAnimation(keyPath: "transform.scale.y")
        swell.fromValue = 0.985; swell.toValue = 1.025
        swell.duration = 3.6; swell.autoreverses = true
        swell.repeatCount = .infinity
        swell.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        pool.add(swell, forKey: "swell")
    }

    private func makeMotes() {
        for _ in 0..<ambience.moteCount {
            let d = CGFloat.random(in: 3...7)
            let dot = CALayer()
            dot.frame = CGRect(x: 0, y: 0, width: d, height: d)
            dot.cornerRadius = d / 2
            dot.backgroundColor = (Bool.random() ? ambience.moteGold : ambience.poolLight).cgColor
            dot.opacity = Float.random(in: 0.18...0.42)
            let home = CGPoint(x: CGFloat.random(in: 0.04...0.96) * bounds.width,
                               y: CGFloat.random(in: 0.05...0.92) * bounds.height)
            dot.position = home
            layer.addSublayer(dot)
            // A small closed wander around home, paced so no two motes
            // share a rhythm. Slow is the point: pollen on still air.
            let path = UIBezierPath()
            let reach = CGFloat.random(in: 9...20)
            let points = (0..<5).map { i -> CGPoint in
                let a = CGFloat(i) / 5 * 2 * .pi + CGFloat.random(in: -0.4...0.4)
                return home.offset(cos(a) * reach, sin(a) * reach * 0.7)
            }
            path.move(to: points[0])
            for i in 1..<points.count {
                let mid = CGPoint(x: (points[i - 1].x + points[i].x) / 2, y: (points[i - 1].y + points[i].y) / 2)
                path.addQuadCurve(to: mid, controlPoint: points[i - 1])
            }
            path.close()
            let drift = CAKeyframeAnimation(keyPath: "position")
            drift.path = path.cgPath
            drift.calculationMode = .paced
            drift.duration = Double.random(in: 11...19)
            drift.repeatCount = .infinity
            drift.timeOffset = Double.random(in: 0...10)
            dot.add(drift, forKey: "drift")
        }
    }

    private func makeDrips() {
        // Thick honey on the top edge: each drip swells, stretches a short
        // way down, holds, and pulls back. Edge band only, never a rain.
        let spots: [CGFloat] = [0.13, 0.37, 0.62, 0.85]
        for (i, spot) in spots.enumerated() {
            let length = bounds.height * CGFloat.random(in: 0.045...0.085)
            let width = CGFloat.random(in: 9...14)
            let drip = CAShapeLayer()
            let path = UIBezierPath()
            path.move(to: CGPoint(x: -width / 2, y: 0))
            path.addQuadCurve(to: CGPoint(x: 0, y: length), controlPoint: CGPoint(x: -width * 0.62, y: length * 0.55))
            path.addQuadCurve(to: CGPoint(x: width / 2, y: 0), controlPoint: CGPoint(x: width * 0.62, y: length * 0.55))
            path.close()
            drip.path = path.cgPath
            drip.fillColor = ambience.poolLight.withAlphaComponent(0.85).cgColor
            drip.anchorPoint = CGPoint(x: 0.5, y: 0)
            drip.bounds = CGRect(x: -width / 2, y: 0, width: width, height: length)
            drip.position = CGPoint(x: bounds.width * spot + CGFloat.random(in: -8...8), y: 0)
            drip.opacity = 0.9
            layer.addSublayer(drip)
            let cycle = CAKeyframeAnimation(keyPath: "transform.scale.y")
            cycle.values = [0.18, 0.55, 1.0, 1.0, 0.92, 0.18]
            cycle.keyTimes = [0, 0.38, 0.62, 0.8, 0.9, 1]
            cycle.duration = Double.random(in: 13...21)
            cycle.repeatCount = .infinity
            cycle.timeOffset = Double(i) * 4.7 + Double.random(in: 0...3)
            cycle.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            drip.add(cycle, forKey: "grow")
        }
    }
}

// The sheet's bee, given work. It parks at the bottom-right corner, flies
// the hint out to the sticker's home and hovers there waggling, and takes
// a slow patrol around the edges when the table has been idle a while.
// The celebration keeps its own bee; this one rests while it plays.
final class BeeGuide {
    private weak var game: Game?
    private weak var board: UIView?
    private let bee = UIImageView(image: Art.stickers[68])
    private var home: CGPoint = .zero
    private var flying = false
    private var generation = 0

    init(game: Game, board: UIView) {
        self.game = game
        self.board = board
        let side = min(84, board.bounds.width * 0.17)
        bee.frame = CGRect(x: 0, y: 0, width: side, height: side)
        bee.contentMode = .scaleAspectFit
        bee.isUserInteractionEnabled = false
        home = CGPoint(x: board.bounds.maxX - side * 0.58, y: board.bounds.maxY - side * 0.62)
        bee.center = home
        bee.shade(4, 0.35)
        board.addSubview(bee)
        schedulePatrol()
    }

    func rest() {
        generation += 1
        flying = false
        bee.layer.removeAllAnimations()
        bee.isHidden = true
    }

    // The hint job: out to the sticker's home, a two-second waggle over
    // it, then home again. Runs alongside Well.hint, never instead of it.
    func guide(to well: Well) {
        guard let board, bee.superview != nil,
              !UIAccessibility.isReduceMotionEnabled else { return }
        generation += 1
        let gen = generation
        flying = true
        bee.isHidden = false
        bee.layer.removeAllAnimations()
        board.bringSubviewToFront(bee)
        let hover = CGPoint(x: well.frame.midX,
                            y: max(bee.bounds.height * 0.55, well.frame.minY - bee.bounds.height * 0.30))
        fly(to: hover, duration: 1.15) { [weak self] in
            guard let self, self.generation == gen else { return }
            self.waggle { [weak self] in
                guard let self, self.generation == gen else { return }
                self.fly(to: self.home, duration: 1.15) { [weak self] in
                    guard let self, self.generation == gen else { return }
                    self.flying = false
                    self.schedulePatrol()
                }
            }
        }
    }

    private func fly(to target: CGPoint, duration: Double, done: @escaping () -> Void) {
        let from = bee.center
        let path = UIBezierPath()
        path.move(to: from)
        path.addQuadCurve(to: target, controlPoint: CGPoint(x: (from.x + target.x) / 2, y: min(from.y, target.y) - 64))
        let arc = CAKeyframeAnimation(keyPath: "position")
        arc.path = path.cgPath
        arc.duration = duration
        arc.calculationMode = .paced
        arc.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        CATransaction.begin()
        CATransaction.setCompletionBlock(done)
        bee.center = target
        bee.layer.add(arc, forKey: "flight")
        CATransaction.commit()
    }

    private func waggle(done: @escaping () -> Void) {
        let tilt = CABasicAnimation(keyPath: "transform.rotation.z")
        tilt.fromValue = -0.13; tilt.toValue = 0.13
        tilt.duration = 0.17; tilt.autoreverses = true; tilt.repeatCount = 6
        bee.layer.add(tilt, forKey: "waggle")
        let base = bee.center
        let bob = CABasicAnimation(keyPath: "position.y")
        bob.fromValue = base.y - 3; bob.toValue = base.y + 3
        bob.duration = 0.42; bob.autoreverses = true; bob.repeatCount = 2.4
        bee.layer.add(bob, forKey: "bob")
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { done() }
    }

    private func schedulePatrol() {
        let gen = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + Double.random(in: 20...35)) { [weak self] in
            guard let self else { return }
            guard self.generation == gen, !self.flying else { self.schedulePatrol(); return }
            self.patrol()
        }
    }

    private func patrol() {
        guard let game, let board, bee.superview != nil,
              game.grabbed == nil, !game.lock, game.ceremony == nil, !game.book.complete,
              game.view.window != nil, !UIAccessibility.isReduceMotionEnabled
        else { schedulePatrol(); return }
        flying = true
        board.bringSubviewToFront(bee)
        let b = board.bounds, inset = b.width * 0.10, side = bee.bounds.width
        let path = UIBezierPath()
        path.move(to: home)
        path.addCurve(to: CGPoint(x: b.minX + inset, y: b.midY),
                      controlPoint1: CGPoint(x: b.maxX - inset * 2, y: b.maxY - inset * 2.4),
                      controlPoint2: CGPoint(x: b.minX + inset, y: b.maxY - inset * 1.6))
        path.addCurve(to: CGPoint(x: b.midX, y: b.minY + inset * 0.8),
                      controlPoint1: CGPoint(x: b.minX + inset * 0.8, y: b.minY + inset * 1.6),
                      controlPoint2: CGPoint(x: b.midX - inset * 1.6, y: b.minY + inset * 0.55))
        path.addCurve(to: CGPoint(x: b.maxX - inset, y: b.midY),
                      controlPoint1: CGPoint(x: b.midX + inset * 1.6, y: b.minY + inset * 0.55),
                      controlPoint2: CGPoint(x: b.maxX - inset * 0.8, y: b.minY + inset * 1.6))
        // Down to the pool for a sip, then back to the corner.
        path.addCurve(to: CGPoint(x: b.midX, y: b.maxY - side * 0.75),
                      controlPoint1: CGPoint(x: b.maxX - inset * 1.2, y: b.maxY - inset * 1.8),
                      controlPoint2: CGPoint(x: b.midX + inset * 1.8, y: b.maxY - side * 0.55))
        path.addCurve(to: home,
                      controlPoint1: CGPoint(x: b.midX - inset * 1.8, y: b.maxY - side * 0.55),
                      controlPoint2: CGPoint(x: b.maxX - inset * 1.6, y: b.maxY - side * 0.4))
        let loop = CAKeyframeAnimation(keyPath: "position")
        loop.path = path.cgPath
        loop.duration = 7.5
        loop.calculationMode = .paced
        loop.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self] in
            guard let self else { return }
            self.flying = false
            self.schedulePatrol()
        }
        bee.center = home
        bee.layer.add(loop, forKey: "patrol")
        CATransaction.commit()
    }
}
