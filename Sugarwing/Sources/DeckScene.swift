import UIKit

/// Illustrated stock, furniture and progress trim. No gameplay coordinates live here.
enum DeckScene: String {
    case tour, honey, fair, remix, ball, party, camp, express, tea, invitations
    case pearl = "parade"

    // Pearl Parade and the bonus page share a Sheet, but have distinct art.
    init?(page: Int) {
        switch page {
        case Scrapbook.shellPage: self = .remix
        case Sheet.tour.rawValue: self = .tour
        case Sheet.honey.rawValue: self = .honey
        case Sheet.fair.rawValue: self = .fair
        case Sheet.ballroom.rawValue: self = .ball
        case Sheet.party.rawValue: self = .party
        case Sheet.star.rawValue: self = .camp
        case Sheet.berry.rawValue: self = .express
        case Sheet.pearl.rawValue: self = .pearl
        case Sheet.treats.rawValue: self = .tea
        case Sheet.invitations.rawValue: self = .invitations
        default: return nil
        }
    }

    func image(_ suffix: String) -> UIImage { Art.image(rawValue + "-" + suffix, "png") }
    static let teaGarden = IndexedAssets<UIImage>(2) { DeckScene.tea.image($0 == 0 ? "underlay" : "underlay-wide") }
    static let writingDesk = IndexedAssets<UIImage>(2) { DeckScene.invitations.image($0 == 0 ? "underlay" : "underlay-wide") }
    static let palace = IndexedAssets<UIImage>(2) {
        DeckScene.pearl.image($0 == 0 ? "underlay" : "underlay-wide")
    }

    static let orchard = IndexedAssets<UIImage>(2) {
        DeckScene.express.image($0 == 0 ? "underlay" : "underlay-wide")
    }

    static let campsite = IndexedAssets<UIImage>(2) {
        DeckScene.camp.image($0 == 0 ? "underlay" : "underlay-wide")
    }

    static let garden = IndexedAssets<UIImage>(2) {
        DeckScene.honey.image($0 == 0 ? "underlay" : "underlay-wide")
    }

    static let midway = IndexedAssets<UIImage>(2) {
        DeckScene.fair.image($0 == 0 ? "underlay" : "underlay-wide")
    }

    static let ballroom = IndexedAssets<UIImage>(2) {
        DeckScene.ball.image($0 == 0 ? "underlay" : "underlay-wide")
    }

    static let parade = IndexedAssets<UIImage>(2) {
        DeckScene.party.image($0 == 0 ? "underlay" : "underlay-wide")
    }

    static let reef = IndexedAssets<UIImage>(2) {
        DeckScene.remix.image($0 == 0 ? "underlay" : "underlay-wide")
    }

    private var palette: (enamel: Int, edge: Int, porcelain: Int) {
        switch self {
        case .tour: return (0x433878, 0xffcd72, 0xfff4d9)
        case .fair: return (0x162a4d, 0xffc353, 0xfff2cd)
        case .honey: return (0x27645b, 0xffac34, 0xfff7da)
        case .tea: return (0x336b61, 0xdfaf5b, 0xfff5df)
        case .invitations: return (0x39365f, 0xdfaf5b, 0xfff5df)
        case .pearl: return (0x103b62, 0xffdb80, 0xf2fcff)
        case .express: return (0x7b1c3f, 0xffd465, 0xfff8ef)
        case .camp: return (0x252459, 0xffce66, 0xf6f5ff)
        case .party: return (0x123957, 0xffcf48, 0xfff8dd)
        case .ball: return (0x422052, 0xffcf5c, 0xfff6e1)
        case .remix: return (0x142046, 0x59e6ca, 0xfff2ce)
        }
    }
    var enamel: UIColor { UIColor(hex: palette.enamel) }
    var edge: UIColor { UIColor(hex: palette.edge) }
    var porcelain: UIColor { UIColor(hex: palette.porcelain) }

    @MainActor func table(in parent: UIView, wide: Bool, mirror: Bool) -> UIImageView {
        let w = parent.bounds.width, h = parent.bounds.height
        let stock = max(w,h)/min(w,h) < 1.65 ? "table-pad" : "table"
        let table = UIImageView(image: image(stock + (wide ? "-wide" : "")))
        table.frame = parent.bounds
        if wide && mirror { table.transform = CGAffineTransform(scaleX: -1, y: 1) }
        parent.addSubview(table)
        let runner = UIImageView(image: image("runner"))
        let d = min(84, min(w,h) * 0.17)
        runner.bounds.size = CGSize(width: d, height: d * 0.8)
        runner.center = CGPoint(x: w * (wide ? 0.87 : 0.55),
                                y: self == .tour ? h * 0.923 - d * 0.37 : h * 0.886)
        table.addSubview(runner)
        return runner
    }

    // Install the print below the pickups, including when a parked group returns.
    @MainActor func lineTray(_ plate: CALayer, wide: Bool, mirror: Bool) {
        let panel = CALayer()
        let size = plate.bounds.size
        panel.bounds.size = wide ? CGSize(width: size.height, height: size.width) : size
        panel.position = CGPoint(x: size.width/2, y: size.height/2)
        if wide { panel.setAffineTransform(CGAffineTransform(rotationAngle: mirror ? .pi/2 : -.pi/2)) }
        tile("fabric", on: panel)
        let seam = CALayer()
        seam.frame = CGRect(x: 0, y: 0, width: panel.bounds.width, height: 20)
        tile("trim", on: seam)
        panel.addSublayer(seam)
        plate.addSublayer(panel)
    }

    @MainActor func tile(_ name: String, on layer: CALayer) {
        let tile = UIImage(cgImage: image(name).cgImage!, scale: 3, orientation: .up)
        let texture = UIGraphicsImageRenderer(size: layer.bounds.size).image { _ in
            tile.drawAsPattern(in: layer.bounds)
        }
        layer.contentsScale = texture.scale
        layer.contents = texture.cgImage
    }

    @MainActor func dress(_ button: UIButton) {
        button.backgroundColor = porcelain
        button.layer.borderColor = edge.cgColor
        button.tintColor = enamel
        button.layer.shadowColor = enamel.cgColor
    }

    @MainActor func arrive(_ runner: UIImageView?) {
        guard let runner, !UIAccessibility.isReduceMotionEnabled, UIView.areAnimationsEnabled else { return }
        if self == .tea || self == .invitations { CorrespondenceMotion.finish(runner, tea: self == .tea); return }
        if self == .pearl { PearlParade.finish(runner); return }
        if self == .express { BerryExpress.finish(runner); return }
        if self == .camp { StarCamp.finish(runner); return }
        if self == .party { PartyParade.finish(runner); return }
        if self == .ball { FairyBall.finish(runner); return }
        let w = runner.bounds.width
        let travel = CAKeyframeAnimation(keyPath: "position")
        let p = runner.center
        if self == .remix {
            // Coast in, crouch, then land before the score appears.
            travel.values = [p.offset(-2.4*w,0),p.offset(-1.55*w,0),p.offset(-0.86*w,-0.62*w),
                             p.offset(-0.22*w,0),p]
            travel.keyTimes = [0,0.32,0.59,0.88,1]
            travel.calculationMode = .cubic
            travel.duration = 0.82
            runner.layer.add(travel, forKey: "ollie")
            let pitch = CAKeyframeAnimation(keyPath: "transform.rotation.z")
            pitch.values = [0,0.09,-0.48,0.12,0]
            pitch.keyTimes = travel.keyTimes
            pitch.duration = travel.duration
            runner.layer.add(pitch, forKey: "deck")
            return
        }
        if self == .fair {
            // The carousel horse clears the two rows of marquee lights.
            travel.values = [p.offset(-1.75*w,0),p.offset(-1.32*w,-0.46*w),
                             p.offset(-0.89*w,0),p.offset(-0.42*w,-0.29*w),p]
            travel.calculationMode = .cubic
            travel.duration = 0.78
            runner.layer.add(travel, forKey: "gallop")
            let rock = CAKeyframeAnimation(keyPath: "transform.rotation.z")
            rock.values = [0,-0.24,0.16,-0.19,0]
            rock.duration = travel.duration
            runner.layer.add(rock, forKey: "canter")
            return
        }
        let rise: CGFloat = self == .tour ? 0 : w * 0.22
        travel.values = [p.offset(-w * 0.93, 0), p.offset(-w * 0.55, -rise),
                         p.offset(-w * 0.1, rise * 0.18), p]
        travel.keyTimes = [0, 0.39, 0.78, 1]
        travel.calculationMode = .cubic
        travel.duration = 0.71
        runner.layer.add(travel, forKey: "arrival")
        let bounce = CAKeyframeAnimation(keyPath: self == .tour ? "transform.scale.y" : "transform.rotation.z")
        bounce.values = self == .tour ? [1, 0.97, 1, 0.94, 1] : [0, -0.15, 0.11, -0.05, 0]
        bounce.duration = travel.duration
        runner.layer.add(bounce, forKey: "brake")
    }
}

/// The route belongs to the toolbar, so it fades and restores with the controls.
final class DeckRoute: UIView {
    private let theme: DeckScene
    private let runner: UIImageView
    private let number = UILabel()
    private var stops = [UIImageView]()
    private var last: Int?
    private let span: CGFloat

    init(_ theme: DeckScene, bar: UIView, stage: CGRect) {
        self.theme = theme
        runner = UIImageView(image: theme.image("runner"))
        let width = min(272, bar.bounds.width - 122)
        span = max(0, width - 97)
        super.init(frame: CGRect(x: bar.bounds.midX - width/2, y: 7, width: width, height: 34))
        isUserInteractionEnabled = false
        let canopy = CALayer()
        canopy.frame = CGRect(x: stage.minX - bar.frame.minX, y: -bar.frame.minY,
                              width: stage.width, height: bar.frame.maxY + 1)
        // Register the last row of the tile at the field edge on every device.
        canopy.masksToBounds = true
        let printLayer = CALayer()
        let h = ceil(canopy.bounds.height / 110) * 110
        printLayer.frame = CGRect(x: 0, y: canopy.bounds.height - h, width: stage.width, height: h)
        theme.tile("canopy", on: printLayer)
        canopy.addSublayer(printLayer)
        bar.layer.addSublayer(canopy)
        bar.addSubview(self)
        backgroundColor = theme.enamel
        layer.cornerRadius = 17
        layer.borderColor = theme.edge.cgColor
        layer.borderWidth = 2
        shade(2, 0.32)
        number.frame = CGRect(x: width - 53, y: 0, width: 47, height: 34)
        number.font = .monospacedDigitSystemFont(ofSize: 14, weight: .heavy)
        number.textColor = theme.porcelain
        number.textAlignment = .center
        number.adjustsFontSizeToFitWidth = true
        addSubview(number)
        guard span >= 50 else {
            number.frame = bounds
            return
        }
        let track = UIView(frame: CGRect(x: 21, y: 16, width: span, height: 2))
        track.backgroundColor = theme.edge.withAlphaComponent(0.65)
        addSubview(track)
        let icon = theme.image("stop")
        for i in 0...6 {
            let stop = UIImageView(image: icon)
            stop.bounds.size = CGSize(width: 13, height: 13)
            stop.center = CGPoint(x: 21 + span * CGFloat(i)/6, y: 17)
            addSubview(stop)
            stops.append(stop)
        }
        runner.bounds.size = CGSize(width: 39, height: 31.2)
        addSubview(runner)
    }

    required init?(coder: NSCoder) { fatalError() }

    func update(_ count: Int, total: Int) {
        let fraction = CGFloat(count)/CGFloat(total)
        let animate = last.map { count > $0 } == true && UIView.areAnimationsEnabled && !UIAccessibility.isReduceMotionEnabled
        last = count
        number.text = "\(count)/\(total)"
        number.accessibilityLabel = "\(count) of \(total) stickers placed"
        for (i, stop) in stops.enumerated() {
            let lit = count * 6 >= total * i
            if animate && lit && stop.alpha < 1 {
                let bloom = CAKeyframeAnimation(keyPath: "transform.scale")
                bloom.values = [0.7, 1.42, 1]
                bloom.duration = 0.32
                stop.layer.add(bloom, forKey: "station")
            }
            stop.alpha = lit ? 1 : 0.44
        }
        let end = CGPoint(x: 21 + span * fraction, y: 17)
        let start = runner.center
        runner.center = end
        guard animate else { return }
        let move = CAKeyframeAnimation(keyPath: "position")
        move.values = [start, CGPoint(x: (start.x+end.x)/2, y: theme == .tour ? 15.5 : 11), end]
        if theme == .express {
            move.values = [start,end.offset(1,0),end]
        } else if theme == .party {
            move.values = [start, start.offset(0,-5), CGPoint(x:(start.x+end.x)/2,y:17), end.offset(0,-4), end]
        } else if theme == .ball {
            move.values = [start,start.offset(0,2),CGPoint(x:(start.x+end.x)/2,y:9),end]
        } else if theme == .remix {
            move.values = [start, start.offset(0,2), CGPoint(x:(start.x+end.x)/2,y:7), end]
        } else if theme == .fair {
            move.values = [start, CGPoint(x: (start.x+end.x)/2, y: 8), end, end.offset(0,-2), end]
        }
        move.duration = theme == .fair ? 0.36 : 0.29
        move.calculationMode = .cubic
        runner.layer.add(move, forKey: "hop")
        let tilt = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        tilt.values = (theme == .tour || theme == .express) ? [0, -0.075, 0.035, 0] : [0, -0.21, 0.12, 0]
        tilt.duration = move.duration
        runner.layer.add(tilt, forKey: "tip")
    }
}

/// Moving parts of the liner print, registered to its artboard and clipped
/// to the same recess as the ink. The sails turn about the printed hubs.
@MainActor final class LinerPrint {
    private let theme: DeckScene
    private let ink = CALayer()
    private let cut = CAShapeLayer()
    private var parts: [CALayer] = []

    init(_ theme: DeckScene, paper: ReleasePaper) {
        self.theme = theme
        ink.frame = paper.bounds
        cut.frame = paper.bounds
        cut.fillRule = .evenOdd
        ink.mask = cut
        paper.layer.addSublayer(ink)
        let w = paper.bounds.width, h = paper.bounds.height
        switch theme {
        case .tea, .invitations:
            parts = CorrespondenceMotion.prepare(ink, scene: theme)
        case .pearl:
            parts = PearlParade.school(ink)
        case .express:
            parts = BerryExpress.viaduct(ink)
        case .camp:
            parts = StarCamp.sky(ink)
        case .party:
            let unit = h / 640
            for fraction: CGFloat in [0.24, 0.76] {
                let balloons = CALayer()
                balloons.bounds.size = CGSize(width:100*unit, height:140*unit)
                balloons.position = CGPoint(x:fraction*w, y:161*unit)
                balloons.contents = theme.image("float").cgImage
                ink.addSublayer(balloons)
                parts.append(balloons)
            }
            for i in 0..<6 {
                let note = CALayer()
                note.bounds.size = CGSize(width:38*unit, height:38*unit)
                note.position = CGPoint(x:w*(0.20+0.12*CGFloat(i)), y:535*unit)
                note.contents = theme.image("note" + String(i%3)).cgImage
                note.opacity = 0
                ink.addSublayer(note)
                parts.append(note)
            }
        case .ball:
            let pendant = theme.image("pendant").cgImage
            let unit = h/640
            let scale = unit * (w > h ? 1.04 : 0.84)
            for fraction: CGFloat in [0.25,0.75] {
                let light = CALayer()
                light.bounds.size = CGSize(width:120*scale,height:164*scale)
                light.anchorPoint = CGPoint(x:0.5,y:0)
                light.position = CGPoint(x:fraction*w,y:66*unit)
                light.contents = pendant
                ink.addSublayer(light)
                parts.append(light)
            }
            // A sweep across the parquet remains visible on later hands
            // even when both fixtures are behind placed stickers.
            for i in 0..<9 {
                let star = CAShapeLayer()
                let path = UIBezierPath()
                path.move(to:CGPoint(x:0,y:-14*unit))
                for (x,y): (CGFloat,CGFloat) in [(3,-3),(10,0),(3,3),(0,14),(-3,3),(-10,0),(-3,-3)] {
                    path.addLine(to:CGPoint(x:x*unit,y:y*unit))
                }
                path.close()
                star.path = path.cgPath
                star.position = CGPoint(x:w*(0.18+0.08*CGFloat(i)),y:(555+28*cos(CGFloat(i)*0.78))*unit)
                star.fillColor = UIColor(hex:0xfff5ae).cgColor
                star.opacity = 0
                ink.addSublayer(star)
                parts.append(star)
            }
        case .remix:
            // Three streams at different depths keep the motif visible as
            // the centre of the record disappears beneath seated stickers.
            let unit = h/640
            let note = theme.image("chime").cgImage
            for i in 0..<9 {
                let column = i % 3
                let x: CGFloat = [0.22,0.50,0.78][column]
                let y: CGFloat = [407,280,447][column]
                let bubble = CALayer()
                let size = CGFloat(31 + 7*((i+column)%3))*unit
                bubble.bounds.size = CGSize(width:size,height:size)
                bubble.position = CGPoint(x:x*w + CGFloat(i/3-1)*34*unit, y:y*unit)
                bubble.contents = note
                bubble.opacity = 0
                ink.addSublayer(bubble)
                parts.append(bubble)
            }
        case .fair:
            // One bank per spoke for both wheels. Never draw across placed ink.
            let unit = h/640
            let wheels: [(CGFloat,CGFloat,CGFloat)] = [(0.32,251,114),(0.83,301,67)]
            for index in 0..<12 {
                let lamps = CAShapeLayer()
                let bulbs = UIBezierPath()
                let angle = CGFloat(index)*CGFloat.pi/6
                for (x,y,radius) in wheels {
                    for k in 1...4 {
                        let r = radius * CGFloat(k) * 0.19 * unit
                        let centre = CGPoint(x:x*w+sin(angle)*r, y:y*unit-cos(angle)*r)
                        let size = unit * (k == 4 ? 3.4 : 2.35)
                        bulbs.append(UIBezierPath(ovalIn:CGRect(x:centre.x-size,y:centre.y-size,
                                                                width:size*2,height:size*2)))
                    }
                }
                lamps.frame = ink.bounds
                lamps.path = bulbs.cgPath
                lamps.fillColor = UIColor(hex:0xfff8c7).cgColor
                lamps.opacity = 0
                ink.addSublayer(lamps)
                parts.append(lamps)
            }
        case .honey:
            let sails = theme.image("sails").cgImage
            let mills: [(CGFloat, CGFloat, CGFloat)] = [(0.31,408,1.3), (0.17,450,0.86), (0.81,429,1.16)]
            for (x,y,k) in mills {
                let rotor = CALayer()
                let side = 140 * k * h / 640
                rotor.bounds.size = CGSize(width: side, height: side)
                rotor.position = CGPoint(x: x*w, y: (y-77*k)*h/640)
                rotor.contents = sails
                ink.addSublayer(rotor)
                parts.append(rotor)
            }
        case .tour:
            let unit = h/1000
            for j in (0..<4).reversed() {
                let windows = CAShapeLayer()
                let panes = UIBezierPath()
                for k in 0..<4 {
                    let x = w*0.70 + CGFloat(9+24*k-117*j)*unit
                    let rect = CGRect(x: x, y: 818*unit, width: 16*unit, height: 18*unit)
                    panes.append(UIBezierPath(roundedRect: rect, cornerRadius: 4*unit))
                }
                windows.frame = ink.bounds
                windows.path = panes.cgPath
                windows.fillColor = UIColor(hex: 0xfffce3).cgColor
                windows.opacity = 0
                ink.addSublayer(windows)
                parts.append(windows)
            }
        }
    }

    func expose(_ path: UIBezierPath) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        ink.isHidden = path.isEmpty
        cut.path = path.cgPath
        CATransaction.commit()
    }

    func play() {
        guard !ink.isHidden, !UIAccessibility.isReduceMotionEnabled, UIView.areAnimationsEnabled else { return }
        for (i, part) in parts.enumerated() {
            let motion: CAAnimation
            switch theme {
            case .tea, .invitations:
                motion = CorrespondenceMotion.reveal(part, index: i, tea: theme == .tea)
            case .pearl:
                motion = PearlParade.reveal(part, index:i)
            case .express:
                motion = BerryExpress.reveal(part, index:i)
            case .camp:
                motion = StarCamp.reveal(part)
            case .party:
                motion = PartyParade.reveal(part, index:i)
            case .ball:
                if i < 2 {
                    let swing = CAKeyframeAnimation(keyPath:"transform.rotation.z")
                    let sign: Double = i == 0 ? 1 : -1
                    swing.values = [0,0.23*sign,-0.15*sign,0.08*sign,-0.03*sign,0]
                    swing.calculationMode = .cubic
                    swing.duration = 1.12
                    motion = swing
                } else {
                    let gleam = CAKeyframeAnimation(keyPath:"opacity")
                    gleam.values = [0,1,0.8,0]
                    gleam.duration = 0.38
                    motion = gleam
                }
            case .remix:
                let drift = CAKeyframeAnimation(keyPath:"position")
                let p = part.position, r = part.bounds.width
                let sway = i.isMultiple(of:2) ? r*0.38 : -r*0.38
                drift.values = [p,p.offset(sway,-r),p.offset(-sway,-2*r),p.offset(0,-3*r)]
                drift.calculationMode = .cubic
                let glow = CAKeyframeAnimation(keyPath:"opacity")
                glow.values = [0,1,1,0]
                let size = CAKeyframeAnimation(keyPath:"transform.scale")
                size.values = [0.35,0.92,1,1.24]
                let rise = CAAnimationGroup()
                rise.duration = 0.84
                for step in [drift,glow,size] { step.duration = rise.duration }
                rise.animations = [drift,glow,size]
                motion = rise
            case .fair:
                let chase = CAKeyframeAnimation(keyPath: "opacity")
                chase.values = [0,1,0.7,0]
                chase.duration = 0.34
                motion = chase
            case .honey:
                let turn = CABasicAnimation(keyPath: "transform.rotation.z")
                turn.fromValue = 0
                turn.toValue = Double.pi/2
                turn.duration = 0.86
                motion = turn
            case .tour:
                let glow = CAKeyframeAnimation(keyPath: "opacity")
                glow.values = [0, 0.92, 0]
                glow.duration = 0.31
                motion = glow
            }
            if motion.timingFunction == nil {
                motion.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            }
            let interval = theme == .express ? 0.12 : (theme == .fair ? 0.055 : 0.075)
            motion.beginTime = part.convertTime(CACurrentMediaTime(), from: nil) + Double(i) * interval
            part.add(motion, forKey: "deal")
        }
    }
}
